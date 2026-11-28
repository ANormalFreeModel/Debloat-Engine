unit DissectCodeThread;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, SysUtils, syncobjs, Classes, disassembler, NewKernelHandler, Math,
  MemoryQuery, CEFuncProc, maps, LastDisassembleData, commonTypeDefs, AvgLvlTree;

type
  TAddresslist = record
    pos: integer;
    maxsize: integer;
    a: PPtrUintArray;
    isstring: boolean;
    pointsto: ptruint;
    pointstostring: boolean;
  end;
  p_addresslist = ^TAddresslist;

type
  tjumptype = (jt_call = 0, jt_unconditional = 1, jt_conditional = 2, jt_memory = 3);

type
  tdissectarray = array of record
    address: ptrUint;
    jumptype: tjumptype;
    end;

type
  tjumpdata = record
    address: ptrUint;
    codes: integer;
    code: array[0..7] of ptrUint;

    nrofextracodes: integer;
    extracodes: array of ptrUint;
  end;

type
  tjumparray = array of tjumpdata;

type
  t_string_reference = class(TObject)
    address: ptrUint;
    s: string;
    references: array of ptrUint;
    isUnicode: boolean;
  end;

type
  t_dissect_reference = class(TObject)
    address: ptruint;
    addressname: string;
    references: array of record
      address: ptruint;
      addressname: string;
      end;
  end;

type
  t_on_call_list_entry = procedure(address: ptruint);

type

  t_dissect_code_thread = class(TThread)
  private
    calllist: TMap;
    unconditionaljumplist: TMap;
    conditionaljumplist: TMap;
    memorylist: TMap;

    cs: TCriticalSection;

    haswork: TEvent;
    ready: TEvent;

    canceled: boolean;

    old_address_to_new_address_tree: TAvgLvlTree;

    used_module_list: TStringList;

    function isstring(address: ptrUint; v: pqword = nil): boolean;
    function findaddress(list: TMap; address: ptrUint): p_addresslist;
    procedure clearList(list: Tmap);

    function old_address_to_new_address_lookup(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
    procedure save_module_list_to_stream(s: TStream);
    procedure load_module_list_from_stream(s: TStream);
    function convert_old_address_to_new(address: ptruint): ptruint;
    procedure clean_module_list_relocator;

    procedure save_list_to_stream(list: TMap; s: TStream);
    procedure load_list_from_stream(list: TMap; s: TStream);
  public
    percentagedone: dword;
    processid: dword;

    done: boolean;
    currentaddress: ptrUint;
    memoryregion: t_memory_regions;

    totalmemory: ptrUint;
    totalread: ptrUint;

    nrofunconditionaljumps: integer;
    nrofconditionaljumps: integer;
    nrofcalls: integer;
    nrofdata: integer;
    nrofstring: integer;
    maxoffset: integer;

    function find_offset(s: string): ptrUint;
    function check_address(address: ptrUint; var aresult: tdissectarray): boolean;
    procedure addReference(from_address, to_address: ptruint; reftype: tjumptype;
      isstring: boolean = False);
    procedure removeReference(from_address, to_address: ptruint);

    procedure addAddress(list: TMap; address: ptrUint; referenced_by: ptruint;
      couldbestring: boolean = False);
    procedure removeAddress(list: TMap; address: ptruint; referenced_by: ptruint);
    procedure Clear;

    procedure dowork;

    procedure wait_till_done;
    procedure cancelScan;

    procedure saveTofile(filename: string);
    procedure loadFromFile(filename: string);

    procedure getstringlist(s: TStrings);
    procedure get_call_list(s: TList);

    constructor Create(suspended: boolean);
  protected
    procedure Execute; override;
  end;

var
  dissectcode: t_dissect_code_thread;

implementation

uses ProcessHandlerUnit, parsers, symbolhandler, symbolhandlerstructs, AVL_Tree;

resourcestring
  rs_invalid_dissect_code_file = 'Invalid dissect code file';
  rs_t_dissect_code_threadget_call_list_called_with_a_non_empty_list =
    'TDissectCodeThread.getCallList called with a non empty list';

procedure t_dissect_code_thread.save_module_list_to_stream(s: TStream);
var
  i: integer;
begin

  s.WriteDWord(used_module_list.Count);
  for i := 0 to used_module_list.Count - 1 do
  begin
    s.WriteQWord(ptruint(used_module_list.Objects[i]));
    s.WriteAnsiString(used_module_list[i]);
  end;
end;

type
  t_address_to_new_address_entry = record
    baseaddress: qword;
    size: dword;
    relocated_to: qword;
  end;
  p_address_to_new_address_entry = ^t_address_to_new_address_entry;

function t_dissect_code_thread.old_address_to_new_address_lookup(Tree: TAvgLvlTree;
  Data1, Data2: pointer): integer;
var
  d1, d2: p_address_to_new_address_entry;
begin
  d1 := data1;
  d2 := data2;

  if in_range_q(d1.baseaddress, d2.baseaddress, d2.baseaddress + d2.size) or
    in_range_q(d2.baseaddress, d1.baseaddress, d1.baseaddress + d1.size) then exit(0);

  if d1.baseaddress < d2.baseaddress then exit(-1)
  else
    exit(1);
end;

procedure t_dissect_code_thread.clean_module_list_relocator;
var
  n: TAVLTreeNode;
  enum: TAVLTreeNodeEnumerator;
begin
  enum := old_address_to_new_address_tree.GetEnumerator;

  while enum.MoveNext do
  begin
    n := enum.Current;
    if n <> nil then
      freemem(n.Data);
  end;

  FreeAndNil(enum);
  FreeAndNil(old_address_to_new_address_tree);
end;

procedure t_dissect_code_thread.load_module_list_from_stream(s: TStream);
var
  i: integer;
  list: TList;
  nr: dword;

  baseaddress: qword;
  modulename: string;

  Data: p_address_to_new_address_entry;
  mi: TModuleInfo;
begin
  old_address_to_new_address_tree :=
    TAvgLvlTree.CreateObjectCompare(old_address_to_new_address_lookup);

  nr := s.ReadDWord;

  for i := 0 to nr - 1 do
  begin
    baseaddress := s.ReadQWord;
    modulename := s.ReadAnsiString;

    if symhandler.getmodulebyname(modulename, mi) then
    begin
      getmem(Data, sizeof(t_address_to_new_address_entry));
      Data.baseaddress := baseaddress;
      Data.size := mi.basesize;
      Data.relocated_to := mi.baseaddress;
      old_address_to_new_address_tree.Add(Data);
    end;
  end;
end;

function t_dissect_code_thread.convert_old_address_to_new(address: ptruint): ptruint;
var
  searcher: t_address_to_new_address_entry;
  n: TAvlTreeNode;
begin
  Result := address;
  if old_address_to_new_address_tree <> nil then
  begin
    searcher.size := 4;
    searcher.baseaddress := address;
    n := old_address_to_new_address_tree.Find(@searcher);
    if n <> nil then
      Result := p_address_to_new_address_entry(n.Data)^.relocated_to +
        (address - p_address_to_new_address_entry(n.Data)^.baseaddress);
  end;
end;

procedure t_dissect_code_thread.save_list_to_stream(list: TMap; s: TStream);
var
  mi: TMapIterator;
  id: ptruint;
  al: p_addresslist;
  Count: dword;

  i: integer;
begin
  mi := TMapIterator.Create(list);
  try
    Count := 0;
    mi.First;
    while not mi.EOM do
    begin
      Inc(Count);

      mi.Next;
    end;

    s.WriteDWord(Count);

    mi.First;
    while not mi.EOM do
    begin
      mi.GetID(id);
      mi.GetData(al);

      s.WriteQWord(id);
      s.WriteDWord(ifthen(al.isstring, 1, 0));
      s.WriteDWord(al.pos);

      for i := 0 to al.pos - 1 do
        s.writeQword(al.a[i]);

      mi.Next;
    end;

  finally
    mi.Free;
  end;
end;

procedure t_dissect_code_thread.saveTofile(filename: string);
var
  fs: Tfilestream;
begin
  fs := tfilestream.Create(filename, fmCreate);

  try
    fs.WriteDWord($ce00dc02);
    save_module_list_to_stream(fs);
    save_list_to_stream(calllist, fs);
    save_list_to_stream(unconditionaljumplist, fs);
    save_list_to_stream(conditionaljumplist, fs);
    save_list_to_stream(memorylist, fs);
  finally
    fs.Free;
  end;
end;

procedure t_dissect_code_thread.load_list_from_stream(list: TMap; s: TStream);
var
  Count: dword;
  i, j: integer;
  id: ptruint;

  pos: integer;

  al: p_addresslist;
begin
  clearList(list);

  Count := s.ReadDWord;
  for i := 0 to Count - 1 do
  begin
    getmem(al, sizeof(TAddresslist));

    id := convert_old_address_to_new(s.ReadQword);
    al.isstring := s.ReadDword = 1;
    al.maxsize := s.ReadDWord;
    al.pos := al.maxsize;

    if al.isstring then
      Inc(nrofstring);

    if al.pos > 0 then
    begin
      getmem(al.a, al.pos * sizeof(PtrUInt));
      for j := 0 to al.pos - 1 do
        al.a[j] := convert_old_address_to_new(s.ReadQWord);

      list.Add(id, al);
    end;
  end;
end;

procedure t_dissect_code_thread.loadFromFile(filename: string);
var
  fs: Tfilestream;
  version: dword;
begin
  fs := tfilestream.Create(filename, fmOpenRead);

  Clear;
  nrofstring := 0;
  nrofconditionaljumps := 0;
  nrofunconditionaljumps := 0;
  nrofcalls := 0;

  try
    version := fs.ReadDWord;
    if version < $ce00dc01 then
      raise Exception.Create(rs_invalid_dissect_code_file);

    if version >= $ce00dc02 then
      load_module_list_from_stream(fs);

    load_list_from_stream(calllist, fs);
    nrofcalls := calllist.Count;

    load_list_from_stream(unconditionaljumplist, fs);
    nrofunconditionaljumps := unconditionaljumplist.Count;

    load_list_from_stream(conditionaljumplist, fs);
    nrofconditionaljumps := conditionaljumplist.Count;

    nrofstring := 0;
    load_list_from_stream(memorylist, fs);
    nrofdata := memorylist.Count;

    clean_module_list_relocator;

    symhandler.get_module_list(used_module_list);
  finally
    fs.Free;
  end;

end;

procedure t_dissect_code_thread.cancelScan;
begin
  canceled := True;
  wait_till_done;
  canceled := False;
end;

procedure t_dissect_code_thread.wait_till_done;
begin
  while not done do
    ready.WaitFor(INFINITE);
end;

procedure t_dissect_code_thread.dowork;
begin

  done := False;
  haswork.SetEvent;
end;

procedure t_dissect_code_thread.clearList(list: Tmap);
var
  mi: TMapIterator;
  al: p_addresslist;
begin
  cs.enter;
  mi := TMapIterator.Create(list);
  mi.First;
  while not mi.EOM do
  begin
    mi.GetData(al);
    if al <> nil then
    begin
      if al.a <> nil then
        freememandnil(al.a);

      freememandnil(al);
    end;
    mi.Next;
  end;

  list.Clear;
  cs.leave;
end;

procedure t_dissect_code_thread.Clear;
begin
  used_module_list.Clear;
  clearList(calllist);
  clearList(unconditionaljumplist);
  clearList(conditionaljumplist);
  clearList(memorylist);

  totalmemory := 0;
  totalread := 0;

  nrofunconditionaljumps := 0;
  nrofconditionaljumps := 0;
  nrofcalls := 0;
  nrofdata := 0;
  nrofstring := 0;
  maxoffset := 0;

end;

function t_dissect_code_thread.findaddress(list: TMap; address: ptrUint): p_addresslist;
begin
  cs.enter;
  try
    if not list.GetData(address, Result) then
      Result := nil;
  finally
    cs.leave;
  end;

end;

function t_dissect_code_thread.check_address(address: ptrUint; var aresult: tdissectarray): boolean;
var
  i, j: integer;
  totalsize: integer;

  unclist, condlist, clist, mlist: p_addresslist;
begin
  totalsize := 0;

  cs.Enter;
  try
    unclist := findaddress(unconditionaljumplist, address);
    if unclist <> nil then
      Inc(totalsize, unclist.pos);

    condlist := findaddress(conditionaljumplist, address);
    if condlist <> nil then
      Inc(totalsize, condlist.pos);

    clist := findaddress(calllist, address);
    if clist <> nil then
      Inc(totalsize, clist.pos);

    mlist := findaddress(memorylist, address);
    if mlist <> nil then
      Inc(totalsize, mlist.pos);

    if totalsize > 0 then
    begin

      setlength(aresult, totalsize);
      j := 0;
      if condlist <> nil then
      begin
        for i := 0 to condlist.pos - 1 do
        begin
          aresult[j].address := condlist.a[i];
          aresult[j].jumptype := jt_conditional;
          Inc(j);
        end;

      end;

      if unclist <> nil then
      begin
        for i := 0 to unclist.pos - 1 do
        begin
          aresult[j].address := unclist.a[i];
          aresult[j].jumptype := jt_unconditional;
          Inc(j);
        end;

      end;

      if clist <> nil then
      begin
        for i := 0 to clist.pos - 1 do
        begin
          aresult[j].address := clist.a[i];
          aresult[j].jumptype := jt_call;
          Inc(j);
        end;
      end;

      if mlist <> nil then
      begin
        for i := 0 to mlist.pos - 1 do
        begin
          aresult[j].address := mlist.a[i];
          aresult[j].jumptype := jt_memory;
          Inc(j);
        end;
      end;

      Result := True;
    end
    else
      Result := False;

  finally
    cs.leave;
  end;

end;

procedure addaddresstostringlist(al: p_addresslist; address: ptrUint; s: TStrings);
var
  o: t_string_reference;
begin
  o := t_string_reference.Create;
  o.address := address;
  setlength(o.references, al.pos);
  CopyMemory(@o.references[0], al.a, al.pos * sizeof(ptrUint));

  s.AddObject(IntToHex(address, 8), o);
end;

procedure t_dissect_code_thread.get_call_list(s: TList);
var
  mi: TMapIterator;
  al: p_addresslist;
  address: ptruint;

  t: t_dissect_reference;
  i: integer;
begin
  if s.Count > 0 then
    raise Exception.Create(rs_t_dissect_code_threadget_call_list_called_with_a_non_empty_list);

  cs.enter;
  mi := TMapIterator.Create(calllist);
  try
    while not mi.EOM do
    begin
      mi.GetData(al);
      mi.GetID(address);

      t := t_dissect_reference.Create;
      t.address := address;
      t.addressname := '';
      setlength(t.references, al.pos);
      for i := 0 to al.pos - 1 do
      begin
        t.references[i].address := al.a[i];
        t.references[i].addressname := '';
      end;

      s.Add(t);
      mi.Next;
    end;
  finally
    cs.leave;
  end;

  mi.Free;

end;

procedure t_dissect_code_thread.getstringlist(s: TStrings);
var
  mi: TMapIterator;
  al: p_addresslist;
  address: ptruint;
begin
  s.Clear;

  cs.enter;
  mi := TMapIterator.Create(memorylist);

  mi.First;
  try
    while not mi.EOM do
    begin
      mi.GetData(al);
      if al.isstring then
      begin
        mi.GetID(address);
        addaddresstostringlist(al, address, s);
      end;
      mi.Next;
    end;

  finally
    cs.leave;
  end;

  mi.Free;
end;

procedure t_dissect_code_thread.addReference(from_address, to_address: ptruint;
  reftype: tjumptype; isstring: boolean = False);
begin
  case reftype of
    jt_call: addAddress(calllist, to_address, from_address, isstring);
    jt_unconditional: addAddress(unconditionaljumplist, to_address, from_address, isstring);
    jt_conditional: addAddress(conditionaljumplist, to_address, from_address, isstring);
    jt_memory: addAddress(memorylist, to_address, from_address, isstring);
  end;
end;

procedure t_dissect_code_thread.removeReference(from_address, to_address: ptruint);
begin

  removeAddress(calllist, to_address, from_address);
  removeAddress(unconditionaljumplist, to_address, from_address);
  removeAddress(conditionaljumplist, to_address, from_address);
  removeAddress(memorylist, to_address, from_address);
end;

procedure t_dissect_code_thread.removeAddress(list: TMap; address: ptruint;
  referenced_by: ptruint);
var
  al: p_addresslist;
  i, j: integer;
begin
  cs.Enter;
  try
    if list.GetData(address, al) then
    begin

      for i := 0 to al.pos - 1 do
      begin
        if al.a[i] = referenced_by then
        begin

          for j := i to al.pos - 2 do
            al.a[j] := al.a[j + 1];

          Dec(al.pos);

          if al.pos <= 0 then
            list.Delete(address);

          exit;
        end;
      end;
    end;

  finally
    cs.leave;
  end;
end;

procedure t_dissect_code_thread.addAddress(list: TMap; address: ptrUint;
  referenced_by: ptruint; couldbestring: boolean = False);
var
  al: p_addresslist;
  v: qword;
begin

  cs.enter;
  try
    if not list.GetData(address, al) then
    begin

      getmem(al, sizeof(TAddresslist));
      ZeroMemory(al, sizeof(TAddresslist));
      if couldbestring then
      begin
        v := 0;
        al.isstring := isString(address, @v);

        if (not al.isstring) and (v <> 0) then
        begin
          if isAddress(v) then
          begin
            al.pointsto := v;
            al.pointstostring := isString(v, nil);
          end;
        end;
      end;

      al.maxsize := 2;
      getmem(al.a, 2 * sizeof(pointer));

      list.Add(address, al);
    end;

    if (couldbestring) and (not al.isstring) and (al.pointstostring) then
      addAddress(list, al.pointsto, referenced_by, couldbestring);

    if al.pos >= al.maxsize then
    begin
      ReallocMem(al.a, al.maxsize * 2 * sizeof(pointer));
      al.maxsize := al.maxsize * 2;
    end;

    al.a[al.pos] := referenced_by;
    Inc(al.pos);

    if couldbestring and al.isstring then Inc(nrofstring);

  finally
    cs.leave;
  end;

end;

function t_dissect_code_thread.isstring(address: ptrUint; v: pqword = nil): boolean;
var
  p: qword;
  tempbuf: array [0..7] of byte absolute p;
  x: ptruint;
  i: integer;
begin
  Result := False;
  if readprocessmemory(processhandle, pointer(address), @tempbuf[0], 8, x) then
  begin

    Result := True;
    for i := 0 to 4 do
    begin
      if not (tempbuf[i] in [32..127]) then
      begin
        Result := False;
        break;
      end;
    end;

    if Result then exit;

    i := 0;
    Result := True;
    while i < 8 do
    begin
      if not ((tempbuf[i] in [32..127]) and (tempbuf[i + 1] = 0)) then
      begin
        Result := False;
        break;
      end;
      Inc(i, 2);
    end;

    if v <> nil then
    begin
      if processhandler.is64Bit then
        p := p and $ffffffff;

      v^ := p;
    end;
  end;

end;

function t_dissect_code_thread.find_offset(s: string): ptrUint;
var
  i: integer;
  First: integer;
  o: string;
begin
  Result := 0;
  First := 0;
  for i := 1 to length(s) do
  begin
    if First = 0 then
    begin
      if s[i] in ['0'..'9', 'A'..'F', 'a'..'f'] then
        First := i;
    end else
    begin
      if not (s[i] in ['0'..'9', 'A'..'F', 'a'..'f']) then
      begin
        o := copy(s, First, i - First);

        Result := str_to_q_word_ex('$' + o);

        if Result >= $10000 then Result := 0;
        if isAddress(Result) then Result := 0;

        First := 0;
      end;
    end;
  end;

end;

procedure t_dissect_code_thread.Execute;
var
  i, j: integer;
  d: t_disassembler;
  currentAddress: ptrUint;
  old_address: ptrUint;
  x: string;
  s: string;
  tempaddress, tempaddress2: ptrUint;

  Value: ptruint;

  a, b, o, special: string;

  br: ptruint;
begin
  used_module_list.Clear;

  d := t_disassembler.Create;
  try
    d.showsymbols := False;
    d.showmodules := False;
    d.showsections := False;
    d.aggressivealignment := True;

    while not terminated do
    begin

      if haswork.WaitFor(INFINITE) = wrSignaled then
      begin

        symhandler.get_module_list(used_module_list);

        ready.ResetEvent;

        totalmemory := 0;
        for i := 0 to length(memoryregion) - 1 do
          Inc(totalmemory, memoryregion[i].MemorySize);

        totalread := 0;
        for i := 0 to length(memoryregion) - 1 do
        begin
          currentAddress := memoryregion[i].BaseAddress;

          while (not canceled) and
            (currentaddress < memoryregion[i].BaseAddress + memoryregion[i].MemorySize) do
          begin
            old_address := currentaddress;
            s := d.disassemble(currentaddress, x);
            Inc(totalread, currentaddress - old_address);
            percentagedone := (totalread * 100) div totalmemory;

            split_disassembled_string(s, False, a, b, o, special);
            if hasAddress(o, tempaddress) then
            begin

              tempaddress2 := 0;

              if readprocessmemory(processhandle, pointer(tempaddress),
                @tempaddress2, processhandler.pointersize, br) then
              begin
                if ((tempaddress2 and $ffff) = $25ff) then
                begin
                  Value := 0;
                  if readprocessmemory(processhandle, pointer(tempaddress + 2), @Value, 4, br) then
                  begin
                    if processhandler.is64bit then
                      Value := tempaddress2 + 6 + Value;

                    if readprocessmemory(processhandle, pointer(Value), @Value,
                      processhandler.Pointersize, br) then
                      tempaddress := Value;
                  end;

                end
                else
                begin

                  if (d.LastDisassembleData.isjump or d.LastDisassembleData.isret) and
                    (d.LastDisassembleData.modrm_value_type = dvt_address) then
                    tempaddress := tempaddress2;
                end;

              end;

              case o[1] of
                'c':
                begin
                  if (o[2] = 'a') and (o[3] = 'l') then
                  begin
                    addAddress(calllist, tempaddress, old_address);
                    Inc(nrofcalls);
                  end;
                end;

                'j':
                begin

                  if o[2] = 'm' then
                  begin

                    addAddress(unconditionaljumplist, tempaddress, old_address);
                    Inc(nrofunconditionaljumps);
                  end
                  else
                  begin

                    addAddress(conditionaljumplist, tempaddress, old_address);
                    Inc(nrofconditionaljumps);
                  end;
                end;

                else
                begin

                  addAddress(memorylist, tempaddress, old_address, True);
                  Inc(nrofdata);
                end;

              end;

            end else
            begin

              j := pos('[', o);
              if j > 0 then
              begin

              end;
            end;
          end;
        end;
      end;

      done := True;
      ready.SetEvent;
    end;

  finally

    d.Free;
  end;
end;

constructor t_dissect_code_thread.Create(suspended: boolean);
begin
  done := True;
  calllist := TMap.Create(ituPtrSize, sizeof(p_addresslist));
  unconditionaljumplist := TMap.Create(ituPtrSize, sizeof(p_addresslist));
  conditionaljumplist := TMap.Create(ituPtrSize, sizeof(p_addresslist));
  memorylist := TMap.Create(ituPtrSize, sizeof(p_addresslist));
  cs := TCriticalSection.Create;

  haswork := TEvent.Create(nil, False, False, '');
  ready := TEvent.Create(nil, False, True, '');
  used_module_list := TStringList.Create;

  inherited Create(suspended);

end;

end.
