unit foundlisthelper;

{$MODE Delphi}

interface

uses

  {$ifdef darwin}macport,{$endif}
  SysUtils, Classes, ComCtrls, StdCtrls, symbolhandlerstructs,
  NewKernelHandler, memscan, CustomTypeHandler, byteinterpreter,
  groupscancommandparser, Math, AvgLvlTree, commonTypeDefs, parsers;

type
  t_scan_type = (fs_advanced, fs_addresslist);

type
  t_found_list = class;

  t_rebase_again = class(tthread)
  private
    procedure rerebase;
  public
    foundlist_class: t_found_list;
    procedure Execute; override;
  end;

  t_found_list = class
  private
    fmemscan: t_mem_scan;

    foundlist: TListView;

    address_file: tfilestream;
    scantype: t_scan_type;
    fvartype: t_variable_type;
    f_custom_type: t_custom_type;
    varlength: integer;
    hexadecimal: boolean;
    signed: boolean;
    unicode: boolean;
    codepage: boolean;
    binaryasdecimal: boolean;

    lastrebase: integer;
    addresslist: array [0..1023] of ptruint;
    addresslistb: array [0..1023] of t_bit_address;
    addresslistg: PByteArray;
    addresslistfirst: qword;

    valuelist: array [0..1023] of string;
    rebase_again_thread: t_rebase_again;
    created_foundlist: boolean;
    fis_unknown_initial_value: boolean;

    f_list_name: string;

    fCount: uint64;

    gcp: t_groupscan_command_parser;
    group_element_size: integer;

    lookup_tree: TAvgLvlTree;

  public
    function get_gcp: t_groupscan_command_parser;
    function GetVarLength: integer;
    procedure delete_address(i: integer);
    procedure Clear;
    procedure refetch_value_list;
    function Initialize: int64; overload;
    function Initialize(vartype: t_variable_type; customtype: t_custom_type = nil): int64; overload;
    function Initialize(vartype: t_variable_type; varlength: integer;
      hexadecimal, signed, binaryasdecimal, unicode: boolean; customtype: t_custom_type = nil): int64;
      overload;
    function Reinitialize: int64;
    procedure Deinitialize;
    function get_start_bit(i: integer): dword;
    function get_group_address(i: qword): p_group_address;
    function get_address_only(i: qword; var extra: dword;
      groupdata: pp_group_address = nil): ptruint;
    function GetAddress(i: qword; var extra: dword; var Value: string): ptruint; overload;
    function GetAddress(i: qword): ptruint; overload;
    function find_closest_address(address: ptruint): qword;
    function in_module(i: integer): boolean;
    function get_module_name_plus_offset(i: integer): string;
    procedure rebase_addresslist(i: integer);
    procedure rebase_addresslist_again;
    procedure set_list_name(listname: string);
    constructor Create(foundlist: tlistview; memscan: t_mem_scan; listname: string = '');
    destructor Destroy; override;
  published
    property memscan: t_mem_scan read fmemscan;
    property vartype: t_variable_type read fvartype;
    property CustomType: t_custom_type read f_custom_type;
    property is_hexadecimal: boolean read hexadecimal;
    property isSigned: boolean read signed;
    property isUnicode: boolean read unicode;
    property is_code_page: boolean read codepage;
    property is_unknown_initial_value: boolean read fis_unknown_initial_value;
    property Count: uint64 read fCount;
    property listName: string read f_list_name write set_list_name;
  end;

type
  Tscandisplayroutine = procedure(Value: pointer; output: pchar);

implementation

{$ifndef jni}
uses CEFuncProc, LCLIntf, mainunit, processhandlerunit, symbolhandler;
{$endif}

resourcestring
  rs_undefined_error = 'Undefined error';
  rsError = 'Error';

type
  t_lookup_record = class(TObject)
    index: integer;
    address: ptruint;
    constructor Create(index: integer; address: ptruint);
  end;

  p_lookuprecord = ^t_lookup_record;

constructor t_lookup_record.Create(index: integer; address: ptruint);
begin
  self.index := index;
  self.address := address;
end;

procedure t_rebase_again.rerebase;
begin
  foundlist_class.rebase_again_thread := nil;
  foundlist_class.rebase_addresslist_again;
  {$ifdef windows}
  foundlist_class.foundlist.items[-1];
  foundlist_class.foundlist.Refresh;
  foundlist_class.foundlist.Refresh;
{$endif}
end;

procedure t_rebase_again.Execute;
begin

  freeonterminate := True;
  sleep(1000);
  synchronize(rerebase);

end;

procedure t_found_list.Clear;
begin
  if self.foundlist <> nil then
  begin

    self.foundlist.items.Count := 0;
    self.foundlist.Clear;
  end;
end;

function t_found_list.in_module(i: integer): boolean;
var
  mi: tmoduleinfo;
begin
  Result := symhandler.get_module_by_address(getaddress(i), mi);
end;

function t_found_list.get_module_name_plus_offset(i: integer): string;
var
  mi: tmoduleinfo;
  x: ptrUint;
begin
  x := getaddress(i);

  if symhandler.get_module_by_address(x, mi) then
  begin
    if (pos(' ', mi.modulename) > 0) or (pos('+', mi.modulename) > 0) or
      (pos('-', mi.modulename) > 0) or (pos('[', mi.modulename) > 0) or (pos(']', mi.modulename) > 0) then
      mi.modulename := '"' + mi.modulename + '"';

    Result := mi.modulename + '+' + inttohex(x - mi.baseaddress, 1);
  end
  else
    Result := inttohex(x, 8);
end;

function t_found_list.GetVarLength: integer;
begin
  Result := varlength;
end;

function t_found_list.get_gcp: t_groupscan_command_parser;
begin
  Result := gcp;
end;

procedure t_found_list.delete_address(i: integer);
var
  memory_file: tfilestream;
  outaddress: tfilestream;
  outmemory: tfilestream;

  addresspos: int64;
  memorypos: int64;

  j, k: integer;
  buf: pointer;

  entrysize: integer = 0;
begin
  if address_file = nil then exit;

  try
    memory_file := tfilestream.Create(fmemscan.scanresult_folder + 'MEMORY.' + f_list_name, fmOpenRead or
      fmShareDenyNone);
    outaddress := tfilestream.Create(fmemscan.scanresult_folder + 'ADDRESSES.NEW', fmCreate or
      fmShareDenyNone);
    outmemory := tfilestream.Create(fmemscan.scanresult_folder + 'MEMORY.NEW', fmCreate or
      fmShareDenyNone);
  except
    exit;
  end;

  getmem(buf, 512 * 1024);
  try

    if vartype in [vt_binary, vt_all] then
      addresspos := 7 + sizeof(sizeof(t_bit_address)) * i
    else
    if vartype = vt_grouped then
      addresspos := 7 + sizeof(dword) + group_element_size * i
    else
      addresspos := 7 + sizeof(sizeof(ptruint)) * i;

    case vartype of
      vt_byte: entrysize := sizeof(byte);
      vt_word: entrysize := sizeof(word);
      vt_dword: entrysize := sizeof(dword);
      vt_single: entrysize := sizeof(single);
      vt_double: entrysize := sizeof(double);
      vtQword: entrysize := sizeof(int64);
    end;

    memorypos := entrysize * i;

    address_file.Position := 0;
    memory_file.Position := 0;

    outaddress.CopyFrom(address_file, addresspos);
    if vartype in [vt_binary, vt_all] then
      address_file.Position := addresspos + sizeof(t_bit_address)
    else
    if vartype = vt_grouped then
      address_file.position := addresspos + group_element_size
    else
      address_file.Position := addresspos + sizeof(ptruint);

    if address_file.Size - address_file.Position > 0 then
      outaddress.CopyFrom(address_file, address_file.Size - address_file.Position);

    if not (vartype in [vt_binary, vt_all, vt_grouped]) then
    begin
      if memorypos > 0 then
        outmemory.CopyFrom(memory_file, memorypos);

      memory_file.Position := memorypos + entrysize;

      if memory_file.Size - memory_file.Position > 0 then
        outmemory.CopyFrom(memory_file, memory_file.Size - memory_file.Position);
    end;

  finally
    FreeAndNil(memory_file);
    FreeAndNil(outaddress);
    FreeAndNil(outmemory);
    freememandnil(buf);

  end;

  deinitialize;

  deletefile(fmemscan.scanresult_folder + 'MEMORY.' + f_list_name);
  deletefile(fmemscan.scanresult_folder + 'ADDRESSES.' + f_list_name);
  renamefile(fmemscan.scanresult_folder + 'MEMORY.NEW', memscan.scanresult_folder +
    'MEMORY.' + f_list_name);
  renamefile(fmemscan.scanresult_folder + 'ADDRESSES.NEW', memscan.scanresult_folder +
    'ADDRESSES.' + f_list_name);

  Reinitialize;
end;

procedure t_found_list.rebase_addresslist_again;
begin
  rebase_addresslist(lastrebase);

end;

procedure t_found_list.rebase_addresslist(i: integer);
var
  j, k: dword;
begin

  if address_file = nil then exit;

  lastrebase := i;

  if i > 512 then
    j := i - 512
  else
    j := 0;

  k := foundlist.Items.Count - j;
  if k > 1024 then k := 1024;

  if vartype in [vt_binary, vt_all] then
  begin
    address_file.Position := 7 + j * sizeof(t_bit_address);

    k := sizeof(t_bit_address) * k;
    address_file.ReadBuffer(addresslistb[0], k);
    addresslistfirst := j;
  end
  else
  if vartype = vt_grouped then
  begin
    address_file.Position := 7 + sizeof(dword) + j * group_element_size;
    k := group_element_size * k;
    address_file.ReadBuffer(addresslistG[0], k);
    addresslistfirst := j;
  end
  else
  begin
    address_file.Position := 7 + j * sizeof(ptruint);

    k := sizeof(ptruint) * k;
    address_file.ReadBuffer(addresslist[0], k);

    if (k > 8) and (addresslist[0] = addresslist[1]) then
    begin
      if rebase_again_thread = nil then
      begin
        rebase_again_thread := t_rebase_again.Create(True);
        rebase_again_thread.foundlist_class := self;
        rebase_again_thread.start;
      end;
    end;

    addresslistfirst := j;
  end;

  for i := 0 to 1023 do
    if valuelist[i] <> '' then
      valuelist[i] := '';
end;

procedure t_found_list.refetch_value_list;
var
  i, j: integer;
  oldvalues: array of string;
  si, l: integer;
  x: dword;
  temp: string;

  li: Tlistitem;
  r: trect;
begin
  setlength(oldvalues, 0);

  if address_file = nil then exit;

  si := -1;
  l := foundlist.VisibleRowCount;

  if foundlist.TopItem <> nil then
  begin
    si := foundlist.TopItem.index;
    if si >= 0 then
    begin
      setlength(oldvalues, l);
      j := 0;
      for i := si to si + l - 1 do
      begin
        GetAddress(i, x, oldvalues[j]);
        Inc(j);
      end;
    end;
  end;

  for i := 0 to 1023 do
    if valuelist[i] <> '' then
      valuelist[i] := '';

  if si >= 0 then
  begin
    j := 0;
    for i := si to si + l - 1 do
    begin
      getaddress(i, x, temp);
      if temp <> oldvalues[j] then
      begin
        li := foundlist.items[-1];
        foundlist.Invalidate;
        exit;
      end;
      Inc(j);
    end;
  end;
end;

function t_found_list.get_start_bit(i: integer): dword;
var
  extra: dword;
begin
  get_address_only(i, extra);
  Result := extra;
end;

function t_found_list.get_group_address(i: qword): p_group_address;
var
  extra: dword;
  ga: p_group_address;
begin
  ga := nil;
  get_address_only(i, extra, @ga);
  Result := ga;
end;

function address_lookup_compare(Item1, Item2: Pointer): integer;
begin
  Result := comparevalue(t_lookup_record(Item1).address, t_lookup_record(Item2).address);
end;

function t_found_list.find_closest_address(address: ptruint): qword;
var
  last: integer;
  step: integer;
  i: qword;
  n: TAvgLvlTreeNode;
  lr: t_lookup_record;
begin
  Result := qword(-1);
  if lookup_tree = nil then
  begin
    lookup_tree := TAvgLvlTree.Create(address_lookup_compare);

    if fcount > 100 then
      step := fcount div 100
    else
      step := 1;

    i := 0;
    while i < fCount do
    begin
      lookup_tree.Add(t_lookup_record.Create(i, GetAddress(i)));
      Inc(i, step);
    end;
  end;

  lr := t_lookup_record.Create(-1, address);
  n := lookup_tree.FindNearest(lr);
  lr.Free;

  if n <> nil then
  begin
    i := t_lookup_record(n.Data).index;

    while (i < fcount - 1) and (GetAddress(i) < address) do
      Inc(i);

    Result := i;
  end;
end;

function t_found_list.get_address_only(i: qword; var extra: dword;
  groupdata: pp_group_address = nil): ptruint;
var
  j: qword;
begin
  extra := 0;
  Result := 0;

  if i = qword(-1) then exit;
  if i >= foundlist.Items.Count then exit;

  if address_file = nil then exit;
  if scantype = fs_advanced then exit;

  if not in_range_q(i, addresslistfirst, addresslistfirst + 1023) then
    rebase_addresslist(i);

  j := i - addresslistfirst;

  if vartype in [vt_all, vt_binary] then
  begin
    Result := addresslistb[j].address;
    extra := addresslistb[j].bit;
  end
  else
  if vartype = vt_grouped then
  begin
    Result := p_group_address(ptruint(addresslistg) + j * group_element_size)^.address;
    if groupdata <> nil then
      groupdata^ := p_group_address(ptruint(addresslistg) + j * group_element_size);
  end
  else
  begin
    Result := addresslist[j];

  end;

  if Result = 0 then
  begin
    if rebase_again_thread = nil then
    begin
      rebase_again_thread := t_rebase_again.Create(True);
      rebase_again_thread.foundlist_class := self;
      rebase_again_thread.start;
    end;
  end;

end;

function t_found_list.GetAddress(i: qword): ptruint;
var
  a: dword;
  b: string;
begin
  Result := getaddress(i, a, b);
end;

function t_found_list.GetAddress(i: qword; var extra: dword; var Value: string): ptruint;
var
  j, k, l: integer;
  currentaddress: ptrUint;
  read1: byte;
  read2: word;
  read3: dword;
  read4: single;
  read5: double;
  read6: uint64;
  read7: pchar;
  read72: pwidechar;
  read8: array of byte;
  read9: pbyte;
  Count: ptrUint;
  nrofbytes: integer;
  temp, temp2: string;
  tempbuf: pointer;
  resultstring: pchar;
  vtype: t_variable_type;

  groupdata: p_group_address;
begin
  extra := 0;
  Value := '';
  Result := 0;
  groupdata := nil;

  if i = qword(-1) then exit;

  currentaddress := get_address_only(i, extra, @groupdata);

  Result := currentaddress;
  j := i - addresslistfirst;
  if j < 0 then exit(0);

  if valuelist[j] = '' then
  begin
    if vartype = vt_all then
    begin
      {$ifndef jni}
      if extra >= $1000 then
      begin
        f_custom_type := t_custom_type(custom_types[extra - $1000]);
        vtype := vt_custom;
      end
      else
      {$endif}
        vtype := t_variable_type(extra);

    end else
      vtype := vartype;

    case vtype of
      vt_binary:
      begin

        nrofbytes := 1 + ((addresslistb[j].bit + varlength) div 8);
        setlength(read8, nrofbytes);

        if readprocessmemory(processhandle, pointer(addresslistb[j].address),
          @read8[0], nrofbytes, Count) then
        begin
          temp := '';
          l := addresslistb[j].bit;
          read9 := @read8[0];
          for k := 1 to varlength do
          begin
            temp := temp + IntToStr(getbit(l, read9^));
            Inc(l);
            if l >= 8 then
            begin
              l := 0;
              Inc(read9);
            end;
          end;

          temp2 := '';
          for k := length(temp) downto 1 do
            temp2 := temp2 + temp[k];

          if binaryasdecimal then
          begin
            try
              valuelist[j] := IntToStr(bin_to_int(temp2));
            except
              valuelist[j] := '...';
            end;
          end else
            valuelist[j] := temp2;
        end
        else
          valuelist[j] := '??';
      end;

      vtString:
      begin
        if unicode then
        begin
          vtype := vtUnicodeString;
          nrofbytes := varlength * 2;
        end
        else
        begin
          if fmemscan <> nil then
            if fmemscan.codePage then
              vtype := vt_code_page_string;

          nrofbytes := varlength;
        end;

      end;

      vt_byte_array: nrofbytes := varlength;

      vt_grouped:
      begin

        if groupdata <> nil then
        begin
          valuelist[j] := '';
          for k := 0 to length(gcp.elements) - 1 do
          begin
            valuelist[j] := valuelist[j] + gcp.elements[k].command + '[' + inttohex(
              groupdata^.offsets[k], 1) + ']:';

            valuelist[j] := valuelist[j] + read_and_parse_address(
              currentaddress + groupdata^.offsets[k], gcp.elements[k].vartype, gcp.elements[k].customtype,
              False, False, gcp.elements[k].bytesize);

            if k <> length(gcp.elements) - 1 then
              valuelist[j] := valuelist[j] + ' ';

          end;
        end;

      end;

    end;

    if not (vtype in [vt_binary, vt_grouped]) then
      valuelist[j] := read_and_parse_address(currentaddress, vtype, f_custom_type,
        hexadecimal, signed, nrofbytes);

  end;
  Value := valuelist[j];
end;

function t_found_list.Initialize(vartype: t_variable_type; customtype: t_custom_type = nil): int64;
var
  dataType: string[6];
  i: uint64;
begin
  Result := 0;
  Deinitialize;

  foundlist.ItemIndex := -1;
  foundlist.items.Count := 0;

  fvartype := vartype;
  f_custom_type := customtype;

  if fileexists(fmemscan.scanresult_folder + 'ADDRESSES.' + f_list_name) then
  begin

    try
      self.address_file := tfilestream.Create(fmemscan.scanresult_folder +
        'ADDRESSES.' + f_list_name, fmOpenRead or fmShareDenyNone);
    except
      foundlist.Items.Count := 0;
      scantype := fs_advanced;
      exit;
    end;

    try
      address_file.ReadBuffer(dataType, 7);

      if datatype = 'REGION' then
      begin
        foundlist.Items.Count := 0;
        scantype := fs_advanced;
        fis_unknown_initial_value := True;
      end
      else
      begin
        fis_unknown_initial_value := False;
        scantype := fs_addresslist;

        if vartype in [vt_binary, vt_all] then
        begin
          Result := (address_file.Size - sizeof(datatype)) div sizeof(t_bit_address);

        end
        else
        if vartype = vt_grouped then
        begin
          gcp := t_groupscan_command_parser.Create(fmemscan.last_scan_value);

          group_element_size := sizeof(ptruint) + sizeof(dword) * length(gcp.elements);

          if addresslistg <> nil then
            freememandnil(addresslistg);

          addresslistg := getmem(1024 * group_element_size);

          Result := (address_file.Size - sizeof(datatype)) div group_element_size;
        end
        else
        begin
          Result := (address_file.Size - sizeof(datatype)) div sizeof(ptruint);

        end;

        i := min(Result, 10000000);
        foundlist.Items.Count := i;
        while foundlist.Items.Count = 0 do
        begin
          i := i div 10;
          foundlist.Items.Count := i;

          if i = 0 then break;
        end;

        rebase_addresslist(0);
      end;
    except
      foundlist.Items.Count := 0;
      scantype := fs_advanced;
    end;
  end
  else
  begin

    foundlist.Items.Count := 0;
    scantype := fs_advanced;
  end;

  if (not created_foundlist) and (Result > 0) and (foundlist.Items.Count > 0) then
    foundlist.Items[0].MakeVisible(False);

  fCount := Result;

  if fmemscan <> nil then
  begin
    self.hexadecimal := memscan.is_hexadecimal;
    self.varlength := memscan.Getbinarysize div 8;

    self.unicode := memscan.isUnicode;
    self.codepage := memscan.codePage;
  end
  else
    OutputDebugString('no fmemscan');

end;

function t_found_list.Reinitialize: int64;
begin
  Deinitialize;
  Result := Initialize(fvartype, varlength, hexadecimal, signed, binaryasdecimal,
    unicode, f_custom_type);
end;

function t_found_list.Initialize(vartype: t_variable_type; varlength: integer;
  hexadecimal, signed, binaryasdecimal, unicode: boolean; customtype: t_custom_type = nil): int64;
begin
  Result := Initialize(vartype, customtype);

  if scantype = fs_addresslist then
  begin
    self.fvartype := vartype;
    self.hexadecimal := hexadecimal;
    self.signed := signed;
    self.varlength := varlength;
    self.binaryasdecimal := binaryasdecimal;
    self.unicode := unicode;
  end;
end;

function t_found_list.Initialize: int64;
begin
  Result := Initialize(fmemscan.vartype, fmemscan.CustomType);
end;

procedure t_found_list.Deinitialize;
begin
  fcount := 0;

  Clear;

  if address_file <> nil then
    FreeAndNil(address_file);

  if lookup_tree <> nil then
    lookup_tree.FreeAndClear;

end;

procedure t_found_list.set_list_name(listname: string);
begin
  f_list_name := listname;
  Deinitialize;
  Initialize;
end;

destructor t_found_list.Destroy;
begin
  if rebase_again_thread <> nil then
    rebase_again_thread.WaitFor;

  if created_foundlist then
    foundlist.Free;

  if addresslistg <> nil then
    freememandnil(addresslistg);
end;

constructor t_found_list.Create(foundlist: tlistview; memscan: t_mem_scan; listname: string = '');
begin
  if foundlist = nil then
  begin
    created_foundlist := True;
    self.foundlist := Tlistview.Create(nil);
    self.foundlist.OwnerData := True;
  end
  else
    self.foundlist := foundlist;

  fmemscan := memscan;
  fmemscan.attached_foundlist := self;

  f_list_name := listname;
  if f_list_name = '' then
    f_list_name := 'TMP';
end;

end.
