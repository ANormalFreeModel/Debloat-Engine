unit SymbolListHandler;

{$mode objfpc}
{$H+}

interface

uses
  {$ifdef windows}windows, {$endif}
  {$ifdef darwin}macport, {$endif}
  Classes, SysUtils, AvgLvlTree, AVL_Tree, Math, fgl, cvconst,
  syncobjs, symbolhandlerstructs, DOM;

type
  PSYMBOL_INFO = ^TSYMBOL_INFO;

  TSYMBOL_INFO = record
    SizeOfStruct: ULONG;
    TypeIndex: ULONG;
    Reserved: array[0..1] of ULONG64;
    index: ULONG;
    Size: ULONG;
    ModBase: ULONG64;
    Flags: ULONG;
    Value: ULONG64;
    Address: ULONG64;
    Reg: ULONG;
    Scope: ULONG;
    Tag: ULONG;
    NameLen: ULONG;
    MaxNameLen: ULONG;
    Name: array[0..0] of char;
  end;
  SYMBOL_INFO = TSYMBOL_INFO;
  LPSYMBOL_INFO = PSYMBOL_INFO;

type
  t_extra_symbol_data_entry = class
    Name: string;
    vtype: string;
    position: string;
    syminfo: TSYMBOL_INFO;
  end;

  t_extra_symbol_data_entry_list = specialize TFPGList<t_extra_symbol_data_entry>;

  t_extra_symbol_data = class
  private
  public
    symboladdress: ptruint;
    filledin: boolean;

    return: string;
    simpleparameters: string;
    parameters: t_extra_symbol_data_entry_list;
    locals: t_extra_symbol_data_entry_list;

    forwarder: boolean;
    forwards_to: ptruint;
    forwards_to_string: string;

    constructor Create;
    destructor Destroy; override;
  end;

  pce_symbol_info = ^tce_symbol_info;

  tce_symbol_info = record
    s: pchar;
    originalstring: pchar;
    module: pchar;
    address: qword;
    size: integer;
    extra: t_extra_symbol_data;

    previous: pce_symbol_info;
    Next: pce_symbol_info;

    alternative: pce_symbol_info;
  end;

  t_extra_symbol_data_list = TList;

  t_extra_module_info = record
    modulename: string;
    modulepath: string;
    baseaddress: ptrUint;
    modulesize: dword;
    is64bitmodule: boolean;
  end;

  t_extra_module_info_list = array of t_extra_module_info;

  t_symbol_list_handler = class;

  t_symbol_list_handler = class
  private
    cs: TMultiReadExclusiveWriteSynchronizer;

    modulelist: array of t_extra_module_info;

    address_to_string: TAvgLvlTree;
    string_to_address: TAvgLvlTree;

    f_extra_symbol_data_list: t_extra_symbol_data_list;
    fPID: dword;
    fname: string;
    frefcount: integer;
    fInternalName: string;
    function a2s_check(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
    function s2a_check(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
    function getCount: integer;

    procedure init;
  public
    constructor Create;
    constructor Create(_name, _internalname: string);
    destructor Destroy; override;
    procedure add_extra_symbol_data(d: t_extra_symbol_data);
    procedure remove_extra_symbol_data(d: t_extra_symbol_data);
    procedure AddModule(module: string; path: string; base: ptruint; size: dword; is64bit: boolean);
    procedure delete_module(module: string); overload;
    procedure delete_module(base: qword); overload;
    function get_module_by_address(address: ptrUint; var mi: TModuleInfo): boolean;
    function getmodulebyname(modulename: string; var mi: TModuleInfo): boolean;
    procedure get_module_list(var list: t_extra_module_info_list);
    procedure get_symbol_list(list: TStrings);
    function AddSymbol(module: string; searchkey: string; address: qword;
      size: integer; skipaddresstostringlookup: boolean = False; extradata: t_extra_symbol_data = nil;
      skip_duplicate_support: boolean = False): pce_symbol_info;
    function FindAddress(address: qword): pce_symbol_info;
    function FindSymbol(s: string): pce_symbol_info;
    function find_first_symbol_from_base(baseaddress: qword): pce_symbol_info;

    procedure LoadFromXML(e: TDOMElement);
    procedure SaveToXML(e: TDOMElement);
    function sync_symbols(otherlist: t_symbol_list_handler; dontdelete: boolean;
      applychanges: boolean): boolean;

    procedure delete_symbol(searchkey: string); overload;
    procedure delete_symbol(address: qword); overload;
    procedure Clear;
    procedure unregister_list;
  published
    property extra_symbol_data_list: t_extra_symbol_data_list read f_extra_symbol_data_list;
    property PID: dword read fPID write fPID;
    property Count: integer read getCount;
    property Name: string read fName write fName;
    property internalname: string read fInternalName;
    property refcount: integer read frefcount write frefcount;
  end;

  t_symbol_list_handler_array = array of t_symbol_list_handler;

implementation

uses CEFuncProc, symbolhandler, ProcessHandlerUnit;

constructor t_extra_symbol_data.Create;
begin
  parameters := t_extra_symbol_data_entry_list.Create;
  locals := t_extra_symbol_data_entry_list.Create;
end;

destructor t_extra_symbol_data.Destroy;
var
  i: integer;
begin
  for i := 0 to parameters.Count - 1 do
    parameters[i].Free;

  if parameters <> nil then
    parameters.Free;

  for i := 0 to locals.Count - 1 do
    locals[i].Free;

  if locals <> nil then
    locals.Free;

  inherited Destroy;
end;

function t_symbol_list_handler.getCount: integer;
begin
  cs.Beginread;
  Result := string_to_address.Count;
  cs.Endread;
end;

procedure t_symbol_list_handler.AddModule(module: string; path: string;
  base: ptruint; size: dword; is64bit: boolean);
var
  i: integer;
begin
  cs.Beginwrite;
  i := length(modulelist);
  setlength(modulelist, length(modulelist) + 1);
  modulelist[i].modulename := module;
  modulelist[i].modulepath := path;
  modulelist[i].baseaddress := base;
  modulelist[i].modulesize := size;
  modulelist[i].is64bitmodule := is64bit;
  cs.Endwrite;
end;

procedure t_symbol_list_handler.delete_module(module: string);
var
  i, j: integer;
begin
  cs.beginwrite;
  for i := 0 to length(modulelist) - 1 do
  begin
    if modulelist[i].modulename = module then
    begin
      for j := i to length(modulelist) - 2 do
        modulelist[j] := modulelist[j + 1];

      setlength(modulelist, length(modulelist) - 1);
    end;
  end;
  cs.endwrite;
end;

procedure t_symbol_list_handler.delete_module(base: qword);
var
  i, j: integer;
begin
  cs.beginwrite;
  for i := 0 to length(modulelist) - 1 do
  begin
    if modulelist[i].baseaddress = base then
    begin
      for j := i to length(modulelist) - 2 do
        modulelist[j] := modulelist[j + 1];

      setlength(modulelist, length(modulelist) - 1);
    end;
  end;
  cs.endwrite;
end;

function t_symbol_list_handler.get_module_by_address(address: ptrUint;
  var mi: TModuleInfo): boolean;
var
  i: integer;
begin
  Result := False;
  cs.Beginread;
  for i := 0 to length(modulelist) - 1 do
  begin
    if (address >= modulelist[i].baseaddress) and
      (address < modulelist[i].baseaddress + modulelist[i].modulesize) then
    begin
      mi.modulename := modulelist[i].modulename;
      mi.modulepath := modulelist[i].modulepath;
      mi.is_system_module := False;
      mi.baseaddress := modulelist[i].baseaddress;
      mi.basesize := modulelist[i].modulesize;
      mi.is64bitmodule := modulelist[i].is64bitmodule;
      mi.symbols_loaded := True;
      mi.has_struct_info := False;
      mi.database_module_id := 0;
      Result := True;
      break;
    end;
  end;

  cs.endread;
end;

function t_symbol_list_handler.getmodulebyname(modulename: string; var mi: TModuleInfo): boolean;
var
  i: integer;
begin
  Result := False;
  cs.Beginread;
  for i := 0 to length(modulelist) - 1 do
  begin
    if uppercase(modulelist[i].modulename) = modulename then
    begin
      mi.modulename := modulelist[i].modulename;
      mi.modulepath := modulelist[i].modulepath;
      mi.is_system_module := False;
      mi.baseaddress := modulelist[i].baseaddress;
      mi.basesize := modulelist[i].modulesize;
      mi.is64bitmodule := modulelist[i].is64bitmodule;
      mi.symbols_loaded := True;
      mi.has_struct_info := False;
      mi.database_module_id := 0;
      Result := True;
      break;
    end;
  end;
  cs.Endread;
end;

procedure t_symbol_list_handler.get_symbol_list(list: TStrings);
var
  si: pce_symbol_info;
begin
  list.Clear;
  cs.Beginread;
  si := find_first_symbol_from_base(0);

  while si <> nil do
  begin
    list.AddObject(si^.originalstring, TObject(ptruint(si^.address)));
    si := si^.Next;
  end;

  cs.endread;
end;

procedure t_symbol_list_handler.get_module_list(var list: t_extra_module_info_list);
var
  i: integer;
begin
  cs.Beginread;
  setlength(list, length(modulelist));
  for i := 0 to length(list) - 1 do
    list[i] := modulelist[i];

  cs.Endread;
end;

function t_symbol_list_handler.find_first_symbol_from_base(baseaddress: qword): pce_symbol_info;
var
  search: tce_symbol_info;
  x: pce_symbol_info;
  z: TAvgLvlTreeNode;
begin
  Result := nil;
  search.address := baseaddress;

  cs.Beginread;
  try
    z := address_to_string.FindNearest(@search);
    if z <> nil then
    begin
      x := pce_symbol_info(z.Data);

      while (x <> nil) and (x^.address < baseaddress) do
        x := x^.Next;

      Result := x;
    end;

  finally
    cs.Endread;
  end;
end;

function t_symbol_list_handler.FindAddress(address: qword): pce_symbol_info;
var
  search: tce_symbol_info;
  x: pce_symbol_info;
  z: TAvgLvlTreeNode;
begin
  Result := nil;
  search.address := address;
  ;

  cs.Beginread;
  try

    z := address_to_string.FindNearest(@search);

    if z <> nil then
    begin

      x := pce_symbol_info(z.Data);
      if x^.address = address then
      begin
        Result := x;
        exit;
      end
      else
      if x^.address < address then
      begin
        while (x <> nil) and (x^.address <= address) do
        begin
          if in_range_q(address, x^.address, x^.address + x^.size) then
          begin
            Result := x;
            exit;
          end;

          x := x^.Next;
        end;
      end
      else
      begin
        while (x <> nil) and (x^.address + x^.size > address) do
        begin
          if in_range_q(address, x^.address, x^.address + x^.size) then
          begin
            Result := x;
            exit;
          end;

          x := x^.previous;
        end;
      end;

    end;

  finally
    cs.Endread;
  end;
end;

function t_symbol_list_handler.FindSymbol(s: string): pce_symbol_info;
var
  x: tce_symbol_info;
  z: TAvgLvlTreeNode;
begin
  s := lowercase(s);
  x.s := @s[1];

  cs.Beginread;
  try

    z := string_to_address.Find(@x);
    if z <> nil then
      Result := z.Data
    else
      Result := nil;

  finally
    cs.Endread;
  end;
end;

function t_symbol_list_handler.AddSymbol(module: string; searchkey: string;
  address: qword; size: integer; skipaddresstostringlookup: boolean = False;
  extradata: t_extra_symbol_data = nil; skip_duplicate_support: boolean = False): pce_symbol_info;
var
  new: pce_symbol_info;
  n: TAvgLvlTreeNode;
  prev, Next: TAvgLvlTreeNode;
  x: pce_symbol_info;
begin
  new := getmem(sizeof(tce_symbol_info));
  new^.module := strnew(PChar(module));
  new^.originalstring := strnew(PChar(searchkey));
  new^.s := strnew(PChar(lowercase(searchkey)));
  new^.address := address;
  new^.size := size;
  new^.alternative := nil;
  new^.extra := extradata;

  Result := new;

  cs.Beginwrite;
  try
    if not skipaddresstostringlookup then
    begin
      n := address_to_string.Add(new);
      prev := address_to_string.FindPrecessor(n);
      Next := address_to_string.FindSuccessor(n);

      if prev = nil then
        new^.previous := nil
      else
      begin
        new^.previous := prev.Data;
        pce_symbol_info(prev.Data)^.Next := new;
      end;

      if Next = nil then
        new^.Next := nil
      else
      begin
        new^.Next := Next.Data;
        pce_symbol_info(Next.Data)^.previous := new;
      end;
    end;

    if not skip_duplicate_support then
    begin
      n := string_to_address.Find(new);
      if (n <> nil) and (pce_symbol_info(n.Data)^.address <> new^.address) then
      begin
        x := pce_symbol_info(n.Data);
        while x^.alternative <> nil do
        begin
          x := x^.alternative;
          if x^.address = new^.address then exit;
        end;

        x^.alternative := new;
      end
      else
        n := string_to_address.Add(new);
    end
    else
      n := string_to_address.Add(new);

  finally
    cs.Endwrite;
  end;

end;

function t_symbol_list_handler.a2s_check(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
begin
  Result := comparevalue(pce_symbol_info(data1)^.address, pce_symbol_info(data2)^.address);

end;

function t_symbol_list_handler.s2a_check(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
begin
  Result := CompareStr(pce_symbol_info(data1)^.s, pce_symbol_info(data2)^.s);
end;

procedure t_symbol_list_handler.delete_symbol(address: qword);
var
  x: tce_symbol_info;
  z: TAvgLvlTreeNode;
  d: pce_symbol_info;
begin
  x.address := address;

  cs.Beginwrite;
  try

    z := address_to_string.Find(@x);
    if z <> nil then
    begin
      d := pce_symbol_info(z.Data);

      x.s := d^.s;

      d^.address := 0;
      d^.Next := nil;
      d^.previous := nil;

      if d^.originalstring <> nil then
      begin
        StrDispose(d^.originalstring);
        d^.originalstring := nil;
      end;

      if d^.s <> nil then
      begin
        StrDispose(d^.s);
        d^.s := nil;
      end;

      if d^.module <> nil then
      begin
        strDispose(d^.module);
        d^.module := nil;
      end;

      address_to_string.Delete(z);

      z := string_to_address.Find(@x);
      if z <> nil then
      begin
        d := pce_symbol_info(z.Data);

        d^.address := 0;
        d^.Next := nil;
        d^.previous := nil;

        if d^.originalstring <> nil then
        begin
          StrDispose(d^.originalstring);
          d^.originalstring := nil;
        end;

        if d^.s <> nil then
        begin
          StrDispose(d^.s);
          d^.s := nil;
        end;

        if d^.module <> nil then
        begin
          strDispose(d^.module);
          d^.module := nil;
        end;

        string_to_address.Delete(z);
      end;
    end;
  finally
    cs.Endwrite;
  end;

end;

procedure t_symbol_list_handler.delete_symbol(searchkey: string);
var
  x: tce_symbol_info;
  z: TAvgLvlTreeNode;
  d: pce_symbol_info;
  s: string;
begin
  s := lowercase(searchkey);
  x.s := PChar(s);

  cs.Beginwrite;
  try

    z := string_to_address.Find(@x);
    if z <> nil then
    begin
      d := pce_symbol_info(z.Data);

      x.address := d^.address;

      d^.address := 0;
      d^.Next := nil;
      d^.previous := nil;

      if d^.originalstring <> nil then
      begin
        StrDispose(d^.originalstring);
        d^.originalstring := nil;
      end;

      if d^.s <> nil then
      begin
        StrDispose(d^.s);
        d^.s := nil;
      end;

      if d^.module <> nil then
      begin
        strDispose(d^.module);
        d^.module := nil;
      end;

      string_to_address.Delete(z);

      z := address_to_string.Find(@x);
      if z <> nil then
      begin
        d := pce_symbol_info(z.Data);

        d^.address := 0;
        d^.Next := nil;
        d^.previous := nil;

        if d^.originalstring <> nil then
        begin
          StrDispose(d^.originalstring);
          d^.originalstring := nil;
        end;

        if d^.s <> nil then
        begin
          StrDispose(d^.s);
          d^.s := nil;
        end;

        if d^.module <> nil then
        begin
          strDispose(d^.module);
          d^.module := nil;
        end;

        address_to_string.Delete(z);
      end;
    end;

  finally
    cs.Endwrite;
  end;
end;

procedure clean_symbol_info_entry(var d: pce_symbol_info);
begin
  if d^.originalstring <> nil then
    StrDispose(d^.originalstring);

  if d^.s <> nil then
    StrDispose(d^.s);

  if d^.module <> nil then
    strDispose(d^.module);

  if d^.alternative <> nil then
  begin
    clean_symbol_info_entry(d^.alternative);
    freememandnil(d^.alternative);
  end;

  freememandnil(d);
end;

procedure t_symbol_list_handler.Clear;
var
  x: TAvgLvlTreeNode;
  d: pce_symbol_info;
  i: integer;
begin
  cs.Beginwrite;
  try
    if string_to_address <> nil then
    begin
      x := string_to_address.FindLowest;
      while x <> nil do
      begin
        d := pce_symbol_info(x.Data);
        clean_symbol_info_entry(d);
        x.Data := nil;
        x := string_to_address.FindSuccessor(x);
      end;

      string_to_address.Clear;
    end;

    if address_to_string <> nil then
      address_to_string.Clear;

    for i := 0 to extra_symbol_data_list.Count - 1 do
      t_extra_symbol_data(extra_symbol_data_list[i]).Free;

    extra_symbol_data_list.Clear;

  finally
    cs.endwrite;
  end;
end;

procedure t_symbol_list_handler.add_extra_symbol_data(d: t_extra_symbol_data);
begin
  f_extra_symbol_data_list.add(d);
end;

procedure t_symbol_list_handler.remove_extra_symbol_data(d: t_extra_symbol_data);
begin
  f_extra_symbol_data_list.Remove(d);
end;

procedure t_symbol_list_handler.unregister_list;
begin
  if selfsymhandler <> nil then selfsymhandler.remove_symbol_list(self);
  if symhandler <> nil then symhandler.remove_symbol_list(self);
end;

procedure t_symbol_list_handler.LoadFromXML(e: TDOMElement);
var
  i: integer;
  s: TDOMElement;
  sname, saddress, ssize, sis64bit, spath: string;
  smodulename: string;
  address: ptruint;
  size: integer;
  is64bit: boolean;
begin
  for i := 0 to e.ChildNodes.Count - 1 do
  begin
    if e.ChildNodes[i] is TDOMElement then
    begin
      s := TDOMElement(e.ChildNodes[i]);
      if s.NodeName = 'module' then
      begin
        is64bit := processhandler.is64Bit;

        sname := s.AttribStrings['name'];
        saddress := s.AttribStrings['address'];
        ssize := s.AttribStrings['size'];
        sis64bit := s.AttribStrings['is64bit'];
        spath := s.AttribStrings['path'];

        if (sname = '') or (saddress = '') or (ssize = '') then continue;

        try
          address := StrToInt64(saddress);
          size := StrToInt(ssize)
        except
          continue;
        end;

        if sis64bit <> '' then
          is64bit := sis64bit = '1';

        AddModule(sname, spath, address, size, is64bit);
      end
      else if s.NodeName = 'symbol' then
      begin
        sname := s.AttribStrings['name'];
        saddress := s.AttribStrings['address'];
        ssize := s.AttribStrings['size'];
        smodulename := s.AttribStrings['modulename'];

        if (sname = '') or (saddress = '') then continue;

        try
          address := StrToInt64(saddress);

          if ssize <> '' then
            size := ssize.ToInteger
          else
            size := 1;
        except
          continue;
        end;

        AddSymbol(smodulename, sname, address, size);
      end;

    end;
  end;
end;

procedure t_symbol_list_handler.SaveToXML(e: TDOMElement);
var
  e2: TDOMElement;
  enum: TAVLTreeNodeEnumerator;
  si: pce_symbol_info;
  i: integer;
begin
  cs.Beginread;
  for i := 0 to length(modulelist) - 1 do
  begin
    e2 := TDOMElement(e.AppendChild(e.OwnerDocument.CreateElement('module')));

    e2.AttribStrings['name'] := modulelist[i].modulename;
    e2.AttribStrings['address'] := modulelist[i].baseaddress.ToString;
    e2.AttribStrings['size'] := modulelist[i].modulesize.ToString;
    if modulelist[i].is64bitmodule then
      e2.AttribStrings['is64bit'] := '1'
    else
      e2.AttribStrings['is64bit'] := '0';

    if modulelist[i].modulepath <> '' then
      e2.AttribStrings['path'] := modulelist[i].modulepath;
  end;

  enum := address_to_string.GetEnumerator;
  while enum.MoveNext do
  begin
    si := pce_symbol_info(enum.Current.Data);
    e2 := TDOMElement(e.AppendChild(e.OwnerDocument.CreateElement('symbol')));

    e2.AttribStrings['name'] := si^.originalstring;
    e2.AttribStrings['address'] := si^.address.ToString;
    e2.AttribStrings['size'] := si^.size.ToString;
    e2.AttribStrings['modulename'] := si^.module;
  end;
  enum.Free;

  cs.Endread;
end;

function t_symbol_list_handler.sync_symbols(otherlist: t_symbol_list_handler;
  dontdelete: boolean; applychanges: boolean): boolean;
var
  i, j: integer;
  found: boolean;
  e: TAVLTreeNodeEnumerator;
  si, si2: pce_symbol_info;
  sicopy: pce_symbol_info;
  n: TAVLTreeNode;
begin
  Result := False;

  if applychanges then
    cs.Beginwrite
  else
    cs.Beginread;

  try
    if Name <> otherlist.Name then
    begin
      Result := True;
      if applychanges then
        Name := otherlist.Name;
    end;

    for i := 0 to length(modulelist) - 1 do
    begin
      found := False;
      for j := 0 to length(otherlist.modulelist) - 1 do
        if modulelist[i].modulename = otherlist.modulelist[j].modulename then
        begin
          if modulelist[i].baseaddress <> otherlist.modulelist[j].baseaddress then Result := True;
          found := True;
          break;
        end;

      if (not found) and dontdelete then
      begin
        otherlist.AddModule(modulelist[i].modulename, modulelist[i].modulepath,
          modulelist[i].baseaddress, modulelist[i].modulesize, modulelist[i].is64bitmodule);
        Result := True;
      end;
    end;

    e := string_to_address.GetEnumerator;
    while e.MoveNext do
    begin
      si := pce_symbol_info(e.Current.Data);
      n := otherlist.string_to_address.Find(si);
      if n = nil then
      begin
        if dontdelete then
          otherlist.AddSymbol(si^.module, si^.originalstring, si^.address,
            si^.size, False, si^.extra);

        Result := True;
      end
      else
      begin
        si2 := pce_symbol_info(n.Data);
        if (not Result) and ((si^.address <> si2^.address) or
          (string(si^.originalstring) <> string(si2^.originalstring)) or (si^.size <> si2^.size)) then
          Result := True;
      end;
    end;
    e.Free;

    if applychanges then
    begin
      Clear;
      setlength(modulelist, length(otherlist.modulelist));
      for i := 0 to length(modulelist) - 1 do
        modulelist[i] := otherlist.modulelist[i];

      e := otherlist.address_to_string.GetEnumerator;
      while e.MoveNext do
      begin
        si := pce_symbol_info(e.Current.Data);
        AddSymbol(si^.module, si^.originalstring, si^.address, si^.size, False, si^.extra);
      end;
      e.Free;

    end;

  finally
    if applychanges then
      cs.endwrite
    else
      cs.Endread;
  end;

end;

procedure t_symbol_list_handler.init;
begin
  address_to_string := TAvgLvlTree.CreateObjectCompare(@a2s_check);
  string_to_address := TAvgLvlTree.CreateObjectCompare(@s2a_check);
  f_extra_symbol_data_list := t_extra_symbol_data_list.Create;
  cs := TMultiReadExclusiveWriteSynchronizer.Create;
  frefcount := 1;

  fname := 'unnamed';
end;

constructor t_symbol_list_handler.Create;
begin
  inherited Create;
  init;
  fInternalName := TGUID.NewGuid.toString;
end;

constructor t_symbol_list_handler.Create(_name, _internalname: string);
begin
  inherited Create;
  init;

  fname := _name;
  fInternalName := _internalname;
end;

destructor t_symbol_list_handler.Destroy;
var
  i: integer;
begin
  unregister_list;

  Clear;
  if address_to_string <> nil then
    FreeAndNil(address_to_string);

  if string_to_address <> nil then
    FreeAndNil(string_to_address);

  if cs <> nil then
    FreeAndNil(cs);

  for i := 0 to extra_symbol_data_list.Count - 1 do
    t_extra_symbol_data(extra_symbol_data_list[i]).Free;

  extra_symbol_data_list.Clear;
  extra_symbol_data_list.Free;

  inherited Destroy;
end;

end.
