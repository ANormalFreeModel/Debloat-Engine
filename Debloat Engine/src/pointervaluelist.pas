unit pointervaluelist;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, macportdefines,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Dialogs, SysUtils, Classes, ComCtrls, CEFuncProc,
  NewKernelHandler, symbolhandler, symbolhandlerstructs, Math,
  bigmemallochandler, maps, luahandler, lua, lauxlib, lualib, LuaClass,
  LuaObject, zstream, commonTypeDefs, AvgLvlTree, AVL_Tree;

const
  scandataversion = 1;

type
  p_static_data = ^t_static_data;

  t_static_data = record
    moduleindex: dword;
    offset: PtrInt;
  end;

  t_pointer_data_array = array [0..0] of record
    address: ptrUint;
    staticdata: p_static_data;
    end;

  p_pointer_data_array = ^t_pointer_data_array;

  t_memory_region2 = record
    BaseAddress: ptrUint;
    MemorySize: size_t;
    in_module: boolean;
    valid_pointer_range: boolean;
  end;

  PPointerList = ^TPointerList;

  TPointerlist = record
    maxsize: integer;
    expectedsize: integer;
    pos: integer;
    list: p_pointer_data_array;

    PointerValue: ptrUint;
    Previous: PPointerList;
    Next: PPointerList;
  end;

  p_reverse_pointer_table = ^t_reverse_pointer_table;
  p_reverse_pointer_list_array = ^t_reverse_pointer_list_array;
  t_reverse_pointer_table = record
    case integer of
      1: (pointerlist: PPointerList);
      2: (reverse_pointerlist_array: p_reverse_pointer_list_array);
  end;
  t_reverse_pointer_list_array = array [0..15] of t_reverse_pointer_table;

  t_memrectablearraylist = array [0..15] of record
    arr: p_reverse_pointer_list_array;
    entrynr: ValUInt;
    end;

  p_memrectablearraylist = ^t_memrectablearraylist;

  t_reverse_pointer_list_handler = class
  private
    memoryregion: array of t_memory_region2;
    level0list: p_reverse_pointer_list_array;
    maxlevel: ValUInt;

    first_pointer_value: PPointerList;
    last_pointer_value: PPointerList;

    bigalloc: t_big_memory_alloc_handler;

    specific_base_as_static_only: boolean;
    start, stop: ptruint;
    basestart: ptruint;
    base_stop: ptruint;

    include_system_modules: boolean;
    no_read_only: boolean;

    use_stacks: boolean;
    stacks_as_static_only: boolean;
    {$ifdef windows}
    thread_stacks: integer;

    stacksize: integer;

    stacklist: array of ptruint;
    {$endif}

    scannable_pages: TMap;

    progressbar: TProgressbar;
    progressbarmax: integer;

    vqevalidcache: TAvgLvlTree;
    function is_validregion(address: ptruint): boolean;

    function bin_search_mem_regions(address: ptrUint): integer;
    function is_module_pointer(address: ptrUint): boolean;
    function is_pointer(address: ptrUint): boolean;
    function isStatic(address: ptruint; var mi: TModuleInfo; var moduleindex: integer): boolean;
    function is_static2(address: ptruint; var mi: TModuleInfo; var moduleindex: integer): boolean;
    procedure quicksortmemoryregions(lo, hi: integer);

    procedure addpointer(pointervalue: ptrUint; pointerwiththisvalue: ptrUint; add: boolean);
    function findoraddpointervalue(pointervalue: ptrUint): PPointerList;
    procedure DeletePath(addresslist: p_reverse_pointer_list_array; level: integer);

    function find_max_of_path(lvl: p_memrectablearraylist; a: p_reverse_pointer_list_array;
      level: ValUInt): PPointerList;
    function findprevious(lvl: p_memrectablearraylist; level: ValUInt): PPointerList;
    function find_closest_pointer(addresslist: p_reverse_pointer_list_array;
      entrynr: integer; level: integer; MaxValue: ptrUint): PPointerList;

    procedure fillList(addresslist: p_reverse_pointer_list_array; level: integer;
      var prev: PPointerList);
    procedure fill_linked_list;

    procedure load_module_list(s: TStream);
    function load_header(s: TStream): qword;

    procedure progressbarinit;
    procedure progressbarstep;
  public
    Count: qword;

    ModuleList: TStringList;

    function is64bit: boolean;
    procedure exportToStream(s: TStream; pb: TProgressbar = nil);

    procedure save_module_list_to_results(s: TStream);

    function find_pointer_value(startvalue: ptrUint; var stopvalue: ptrUint): PPointerList;
    constructor Create(start, stop: ptrUint; alligned: boolean; _progressbar: tprogressbar;
      scan_paged_memory_only: boolean; no_read_only: boolean;
      must_be_class_pointers, allow_non_module_pointers: boolean; use_stacks: boolean;
      stacks_as_static_only: boolean; thread_stacks: integer; stacksize: integer;
      specific_base_as_static_only: boolean; baseStart: ptruint; base_stop: ptruint;
      include_system_modules: boolean = False; region_filename: string = ''; should_quit: pboolean = nil);
    constructor createFromStream(s: TStream; progressbar: tprogressbar = nil);
    constructor create_from_stream_header_only(s: TStream);
    destructor Destroy; override;

    property can_have_static: boolean read specific_base_as_static_only;
  end;

procedure initialize_lua_pointer_value_list;

var
  on_pointer_map_generation_start: TNotifyEvent;
  on_pointer_map_generation_finish: TNotifyEvent;

implementation

uses ProcessHandlerUnit, globals, DBK32functions;

resourcestring
  rs_pointer_value_setup_error = 'Pointer value setup error';
  rs_no_memory_found_in_the_specified_region = 'No memory found in the specified ' + 'region';
  rs_allocating_bytes_to_buffer = 'Allocating %s bytes to ''buffer''';
  rs_pv_invalid_scandata_file = 'Invalid scandata file';
  rs_pv_invalid_scandata_version = 'Invalid scandata version';
  rs_pv_not_enough_memory_free_to_scan = 'Not enough memory free to scan';

procedure t_reverse_pointer_list_handler.progressbarinit;
begin
  progressbar.Min := 0;
  progressbar.Step := 1;
  progressbar.Position := 0;
  progressbar.max := progressbarmax;
end;

procedure t_reverse_pointer_list_handler.progressbarstep;
begin
  progressbar.StepIt;
end;

function t_reverse_pointer_list_handler.bin_search_mem_regions(address: ptrUint): integer;
var
  First: integer;
  Last: integer;
  Found: boolean;
  Pivot: integer;
begin

  First := 0;
  Last := length(memoryregion) - 1;
  Found := False;
  Result := -1;

  while (First <= Last) and (not Found) do
  begin

    Pivot := (First + Last) div 2;

    if (address >= memoryregion[Pivot].BaseAddress) and
      (address < memoryregion[Pivot].BaseAddress + memoryregion[Pivot].MemorySize) then
    begin
      Found := True;
      Result := Pivot;
    end

    else if memoryregion[Pivot].BaseAddress > address then
      Last := Pivot - 1

    else
      First := Pivot + 1;
  end;
end;

function t_reverse_pointer_list_handler.is_module_pointer(address: ptrUint): boolean;
var
  i: integer;
begin
  i := bin_search_mem_regions(address);
  Result := (i <> -1) and (memoryregion[i].in_module);
end;

function t_reverse_pointer_list_handler.is_pointer(address: ptrUint): boolean;
var
  i: integer;
  pfn: ptruint;
begin
  if address = 0 then exit(False);

  i := bin_search_mem_regions(address);
  Result := (i <> -1) and (memoryregion[i].valid_pointer_range);

  if Result and (scannable_pages <> nil) then
  begin
    pfn := address shr 12;
    Result := scannable_pages.HasId(pfn);
  end;
end;

procedure t_reverse_pointer_list_handler.quicksortmemoryregions(lo, hi: integer);
var
  i, j: integer;
  x, h: t_memory_region2;
begin
  i := lo;
  j := hi;

  x := memoryregion[(lo + hi) div 2];

  repeat
    while (memoryregion[i].BaseAddress < x.BaseAddress) do Inc(i);
    while (memoryregion[j].BaseAddress > x.BaseAddress) do Dec(j);

    if i <= j then
    begin
      h := memoryregion[i];
      memoryregion[i] := memoryregion[j];
      memoryregion[j] := h;
      Inc(i);
      Dec(j);
    end;

  until i > j;

  if (lo < j) then quicksortmemoryregions(lo, j);
  if (i < hi) then quicksortmemoryregions(i, hi);
end;

function t_reverse_pointer_list_handler.is_static2(address: ptruint;
  var mi: TModuleInfo; var moduleindex: integer): boolean;
var
  i: integer;
begin
  Result := False;
  {$ifdef windows}
  if use_stacks then
  begin
    for i:=0 to thread_stacks-1 do
    begin
      if in_range_q(address, stacklist[i]-stacksize, stacklist[i]) then
      begin
        mi.baseaddress:=stacklist[i];
        result:=true;
      end;
    end;
  end;
  {$endif}

  if (not Result) and (not stacks_as_static_only) then
    Result := symhandler.get_module_by_address(address, mi);

  if Result then
  begin
    for i := 0 to ModuleList.Count - 1 do
    begin
      if ptruint(ModuleList.Objects[i]) = mi.baseaddress then
      begin
        moduleindex := i;
        exit;
      end;
    end;
  end;
end;

function t_reverse_pointer_list_handler.isStatic(address: ptruint; var mi: TModuleInfo;
  var moduleindex: integer): boolean;
begin
  if specific_base_as_static_only then
  begin
    Result := (address >= basestart) and (address <= base_stop);
    if Result then
    begin

      moduleindex := -1;
      mi.baseaddress := 0;

      is_static2(address, mi, moduleindex);
    end;
  end
  else
    Result := is_static2(address, mi, moduleindex);
end;

function t_reverse_pointer_list_handler.findoraddpointervalue(pointervalue: ptrUint): PPointerList;
var
  level: integer;
  entrynr: integer;
  temp, currentarray: p_reverse_pointer_list_array;
  plist: PPointerList;

  size: integer;
begin
  currentarray := level0list;

  level := 0;

  while level < maxlevel do
  begin

    entrynr := pointervalue shr ((maxlevel - level) * 4) and $f;
    if currentarray[entrynr].reverse_pointerlist_array = nil then
    begin
      size := sizeof(t_reverse_pointer_list_array);

      temp := bigalloc.alloc(size);
      ZeroMemory(temp, size);
      currentarray[entrynr].reverse_pointerlist_array := temp;
    end;

    currentarray := currentarray[entrynr].reverse_pointerlist_array;
    Inc(level);
  end;

  entrynr := pointervalue shr ((maxlevel - level) * 4) and $f;
  plist := currentarray[entrynr].pointerlist;

  if plist = nil then
  begin
    currentarray[entrynr].pointerlist := bigalloc.alloc(sizeof(TPointerlist));
    plist := currentarray[entrynr].pointerlist;
    plist.PointerValue := pointervalue;

    plist.list := nil;
    plist.pos := 0;
    plist.maxsize := 0;

    plist.expectedsize := 1;

    if pointervalue mod $10 = 0 then
    begin
      plist.expectedsize := 5;
      if pointervalue mod $100 = 0 then
      begin
        plist.expectedsize := 10;
        if pointervalue mod $1000 = 0 then
        begin
          plist.expectedsize := 20;
          if pointervalue mod $10000 = 0 then
            plist.expectedsize := 50;
        end;
      end;

    end;

  end;

  Result := plist;
end;

procedure t_reverse_pointer_list_handler.addpointer(pointervalue: ptrUint;
  pointerwiththisvalue: ptrUint; add: boolean);
var
  mi: Tmoduleinfo;

  plist: PPointerList;

  size: integer;
  moduleindex: integer;
begin

  plist := findoraddpointervalue(pointervalue);

  if not add then
    Inc(plist.expectedsize)
  else
  begin

    if plist.list = nil then
    begin
      plist.list := bigalloc.alloc(plist.expectedsize * sizeof(t_pointer_data_array));
      ZeroMemory(plist.list, plist.expectedsize * sizeof(t_pointer_data_array));

      plist.maxsize := plist.expectedsize;
    end;

    if plist.pos >= plist.maxsize then
    begin

      plist.list := bigalloc.realloc(plist.list, plist.maxsize * sizeof(t_pointer_data_array),
        plist.maxsize * sizeof(t_pointer_data_array) * 4);
      plist.maxsize := plist.maxsize * 4;
    end;

    plist.list[plist.pos].address := pointerwiththisvalue;

    if isStatic(pointerwiththisvalue, mi, moduleindex) then
    begin

      plist^.list[plist.pos].staticdata := bigalloc.alloc(sizeof(t_static_data));
      plist^.list[plist.pos].staticdata.moduleindex := moduleindex;
      plist^.list[plist.pos].staticdata.offset := pointerwiththisvalue - mi.baseaddress;
    end
    else
      plist.list[plist.pos].staticdata := nil;

    Inc(plist.pos);
  end;
end;

procedure t_reverse_pointer_list_handler.save_module_list_to_results(s: TStream);
var
  i: integer;
begin

  s.WriteDWord(ModuleList.Count);

  for i := 0 to ModuleList.Count - 1 do
  begin

    s.WriteDWord(length(ModuleList[i]));

    s.Write(ModuleList[i][1], length(ModuleList[i]));

    s.WriteQWord(qword(ModuleList.Objects[i]));
  end;
end;

function t_reverse_pointer_list_handler.find_max_of_path(lvl: p_memrectablearraylist;
  a: p_reverse_pointer_list_array; level: ValUInt): PPointerList;
var
  i: ValSInt;
begin
  Result := nil;
  if level < maxlevel then
  begin

    for i := $F downto 0 do
    begin
      if a[i].reverse_pointerlist_array <> nil then
      begin
        lvl[level].entrynr := i;
        lvl[level + 1].arr := a[i].reverse_pointerlist_array;
        Result := find_max_of_path(lvl, a[i].reverse_pointerlist_array, level + 1);
        if Result <> nil then exit;
      end;
    end;
  end
  else
  begin

    for i := $F downto 0 do
    begin
      if a[i].pointerlist <> nil then
      begin
        lvl[level].entrynr := i;
        Result := a[i].pointerlist;
        exit;
      end;
    end;
  end;

end;

function t_reverse_pointer_list_handler.findprevious(lvl: p_memrectablearraylist;
  level: ValUInt): PPointerList;
var
  i: ValSInt;
  currentarray: p_reverse_pointer_list_array;
begin
  Result := nil;

  if level < maxlevel then
  begin
    currentarray := lvl[level].arr;
    for i := lvl[level].entrynr - 1 downto 0 do
    begin
      if currentarray[i].reverse_pointerlist_array <> nil then
      begin
        lvl[level].entrynr := i;
        lvl[level + 1].arr := currentarray[i].reverse_pointerlist_array;
        Result := find_max_of_path(lvl, currentarray[i].reverse_pointerlist_array, level + 1);
        if Result <> nil then exit;
      end;
    end;
  end
  else
  begin

    currentarray := lvl[level].arr;
    for i := lvl[level].entrynr - 1 downto 0 do
    begin
      if currentarray[i].pointerlist <> nil then
      begin
        lvl[level].entrynr := i;
        Result := currentarray[i].pointerlist;
        exit;
      end;
    end;
  end;

  if level > 0 then
  begin
    lvl[level].entrynr := $f;
    Result := findprevious(lvl, level - 1);
  end;
end;

function t_reverse_pointer_list_handler.find_closest_pointer(addresslist:
  p_reverse_pointer_list_array; entrynr: integer; level: integer; MaxValue: ptrUint): PPointerList;
var
  i: integer;
begin

  Result := nil;

  for i := entrynr + 1 to $F do
  begin
    if addresslist[i].reverse_pointerlist_array <> nil then
    begin
      if level = maxlevel then
      begin
        Result := addresslist[i].pointerlist;
        while (Result <> nil) and (Result.pointervalue > MaxValue) do
          Result := Result.previous;

        if Result = nil then
          Result := first_pointer_value;

        exit;
      end
      else
      begin
        Result := find_closest_pointer(addresslist[i].reverse_pointerlist_array,
          -1, level + 1, MaxValue);
        if Result <> nil then exit;
      end;
    end;
  end;

  for i := entrynr - 1 downto 0 do
  begin
    if addresslist[i].reverse_pointerlist_array <> nil then
    begin
      if level = maxlevel then
      begin
        Result := addresslist[i].pointerlist;
        while (Result <> nil) and (Result.pointervalue > MaxValue) do
          Result := Result.previous;

        if Result = nil then
          Result := first_pointer_value;

        exit;
      end
      else
      begin
        Result := find_closest_pointer(addresslist[i].reverse_pointerlist_array,
          $10, level + 1, MaxValue);
        if Result <> nil then exit;
      end;
    end;
  end;
end;

function t_reverse_pointer_list_handler.find_pointer_value(startvalue: ptrUint;
  var stopvalue: ptrUint): PPointerList;
var
  _maxlevel: ValSInt;
  level: ValSInt;
  currentarray: p_reverse_pointer_list_array;
  entrynr: ValSInt;

  _stopvalue: ptrUint;
begin
  Result := nil;

  _maxlevel := maxlevel;
  _stopvalue := stopvalue;
  currentarray := level0list;

  for level := 0 to _maxlevel do
  begin
    entrynr := _stopvalue shr ((maxlevel - level) * 4) and $f;
    if currentarray[entrynr].reverse_pointerlist_array = nil then
    begin
      Result := find_closest_pointer(currentarray, entrynr, level, _stopvalue);
      break;
    end
    else
    begin
      if level = _maxlevel then
      begin
        Result := currentarray[entrynr].pointerlist;
        break;
      end;
    end;
    currentarray := currentarray[entrynr].reverse_pointerlist_array;
  end;

  stopvalue := Result.pointervalue;

  if (Result.pointerValue < startvalue) then
    Result := nil;
end;

procedure t_reverse_pointer_list_handler.DeletePath(addresslist: p_reverse_pointer_list_array;
  level: integer);
begin

end;

destructor t_reverse_pointer_list_handler.Destroy;
begin
  setlength(memoryregion, 0);
  deletepath(level0list, 0);

  if bigalloc <> nil then
    bigalloc.Free;

  if scannable_pages <> nil then
    FreeAndNil(scannable_pages);

  inherited Destroy;
end;

procedure t_reverse_pointer_list_handler.fillList(addresslist: p_reverse_pointer_list_array;
  level: integer; var prev: PPointerList);
var
  i: integer;
begin
  if level = maxlevel then
  begin
    for i := 0 to $f do
    begin
      if addresslist[i].pointerlist <> nil then
      begin
        if prev <> nil then
          prev.Next := addresslist[i].pointerlist
        else
          first_pointer_value := addresslist[i].pointerlist;

        addresslist[i].pointerlist.previous := prev;
        prev := addresslist[i].pointerlist;

      end;
    end;
  end
  else
  begin
    for i := 0 to $F do
    begin
      if addresslist[i].reverse_pointerlist_array <> nil then
        fillList(addresslist[i].reverse_pointerlist_array, level + 1, prev);
    end;
  end;
end;

procedure t_reverse_pointer_list_handler.fill_linked_list;
var
  current: PPointerList;
begin
  current := nil;
  fillList(level0list, 0, current);

  last_pointer_value := current;

  if last_pointer_value = nil then
    raise Exception.Create(rs_pointer_value_setup_error);
end;

procedure t_reverse_pointer_list_handler.exportToStream(s: TStream; pb: TProgressbar = nil);
var
  i, c: integer;

  pv: PPointerList;
  lastupdate: qword;
begin
  s.WriteByte($ce);
  s.WriteByte(ScanDataVersion);

  save_module_list_to_results(s);

  if specific_base_as_static_only then
  begin
    s.WriteByte(1);
    s.WriteQWord(basestart);
    s.WriteQWord(base_stop);
  end
  else
  begin
    s.WriteByte(0);
  end;

  s.WriteDWord(maxlevel);
  s.WriteQWord(Count);

  lastupdate := GetTickCount64;
  if pb <> nil then
    pb.position := 0;

  c := 0;

  pv := first_pointer_value;
  while (pv <> nil) do
  begin
    if (pv^.list <> nil) then
    begin
      s.writeQword(pv^.PointerValue);
      s.WriteDWord(pv^.pos);

      for i := 0 to pv^.pos - 1 do
      begin
        s.writeQword(pv^.list[i].address);

        if pv^.list[i].staticdata = nil then
          s.WriteByte(0)
        else
        begin
          s.WriteByte(1);
          s.WriteDWord(pv^.list[i].staticdata.moduleindex);
          s.WriteDWord(pv^.list[i].staticdata.offset);
        end;

        c := c + 1;
      end;

    end;

    pv := pv^.Next;

    if (pb <> nil) and (gettickcount64 > lastupdate + 1000) then
    begin
      pb.position := ceil((c / Count) * 100);
      lastupdate := GetTickCount64;
    end;

  end;

  if pb <> nil then
    pb.position := 100;

end;

procedure t_reverse_pointer_list_handler.load_module_list(s: TStream);
var
  i: integer;
  x: integer;
  mname: pchar;
  mbase: qword;
  mlistlength: integer;
begin
  ModuleList := TStringList.Create;
  mlistlength := s.ReadDWord;
  for i := 0 to mlistlength - 1 do
  begin
    x := s.ReadDWord;
    getmem(mname, x + 1);
    s.ReadBuffer(mname^, x);
    mname[x] := #0;
    mbase := s.ReadQWord;

    ModuleList.AddObject(mname, TObject(mbase));
    freememandnil(mname);
  end;
end;

function t_reverse_pointer_list_handler.load_header(s: TStream): qword;
begin

  if s.ReadByte <> $ce then
    raise Exception.Create(rs_pv_invalid_scandata_file);

  if s.Readbyte <> ScanDataVersion then
    raise Exception.Create(rs_pv_invalid_scandata_version);

  load_module_list(s);

  specific_base_as_static_only := s.ReadByte = 1;
  if specific_base_as_static_only then
  begin
    basestart := s.ReadQWord;
    base_stop := s.ReadQWord;
  end;

  maxlevel := s.ReadDWord;
  Result := s.ReadQWord;
end;

function t_reverse_pointer_list_handler.is64bit: boolean;
begin
  Result := maxlevel = 15;
end;

constructor t_reverse_pointer_list_handler.create_from_stream_header_only(s: TStream);
begin

  load_header(s);
end;

constructor t_reverse_pointer_list_handler.createFromStream(s: Tstream;
  progressbar: tprogressbar = nil);
var
  i: integer;
  numberofpointers: integer;
  plist: PPointerList;
  address: ptruint;

  lastcountupdate: qword;

  pvalue: qword;
  totalcount: qword;
begin
  OutputDebugString('TReversePointerListHandler.createFromStream');

  totalcount := load_header(s);

  bigalloc := t_big_memory_alloc_handler.Create;

  if progressbar <> nil then
  begin
    progressbar.Min := 0;
    progressbar.Position := 0;
    progressbar.max := 100;
  end;

  level0list := bigalloc.alloc(sizeof(t_reverse_pointer_list_array));
  ZeroMemory(level0list, sizeof(t_reverse_pointer_list_array));

  Count := 0;
  lastcountupdate := 0;

  while (Count < totalcount) do
  begin
    pvalue := s.ReadQWord;
    plist := findoraddpointervalue(pvalue);

    if plist <> nil then
    begin
      numberofpointers := s.ReadDWord;

      plist.pos := numberofpointers;
      plist.list := bigalloc.alloc(numberofpointers * sizeof(t_pointer_data_array));

      for i := 0 to numberofpointers - 1 do
      begin
        plist.list[i].address := s.ReadQWord;
        if s.ReadByte = 1 then
        begin
          plist.list[i].staticdata := bigalloc.alloc(sizeof(t_static_data));
          plist.list[i].staticdata.moduleindex := s.ReadDWord;
          plist.list[i].staticdata.offset := s.readDword;
        end
        else
          plist.list[i].staticdata := nil;
      end;
      Inc(Count, numberofpointers);

      if (progressbar <> nil) and ((Count - lastcountupdate) > 1000) then
      begin
        progressbar.position := trunc(Count / totalcount * 100);
        lastcountupdate := Count;
      end;
    end;
  end;

  fill_linked_list;

end;

type
  tvqe_valid_cache_entry = class
    address: ptruint;
    size: size_t;
    valid: boolean;
  end;

function vqecachecompare(Item1, Item2: Pointer): integer;
begin
  if InRangeX(tvqe_valid_cache_entry(Item1).address, tvqe_valid_cache_entry(Item2).address,
    tvqe_valid_cache_entry(Item2).address + tvqe_valid_cache_entry(Item2).size - 1) then
    exit(0)
  else
    Result := CompareValue(tvqe_valid_cache_entry(Item1).address,
      tvqe_valid_cache_entry(Item2).address);
end;

function t_reverse_pointer_list_handler.is_validregion(address: ptruint): boolean;
var
  mbi: _MEMORY_BASIC_INFORMATION;
  e: tvqe_valid_cache_entry;
  n: TAVLTreeNode;
begin
  Result := False;

  if address < start then exit(False);
  if address > stop then exit(False);

  e := tvqe_valid_cache_entry.Create;
  e.address := address;
  n := vqevalidcache.Find(e);

  e.Free;

  if n <> nil then
    exit(tvqe_valid_cache_entry(n.Data).valid);

  if VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi)) <> 0 then
  begin
    e := tvqe_valid_cache_entry.Create;
    e.address := ptruint(mbi.BaseAddress);
    e.size := mbi.RegionSize;

    if (mbi.State = mem_commit) and (include_system_modules or
      (not symhandler.in_system_module(ptrUint(mbi.baseAddress)))) and
      (not (not scan_mem_private and (mbi._type = mem_private))) and
      (not (not scan_mem_image and (mbi._type = mem_image))) and
      (not (not scan_mem_mapped and ((mbi._type and mem_mapped) > 0))) and
      (mbi.State = mem_commit) and ((mbi.Protect and page_guard) = 0) and
      ((mbi.protect and page_noaccess) = 0) then
    begin
      if (Skip_PAGE_NOCACHE and ((mbi.AllocationProtect and PAGE_NOCACHE) = PAGE_NOCACHE)) or
        {$ifdef windows}
(Skip_PAGE_WRITECOMBINE and ((mbi.AllocationProtect and PAGE_WRITECOMBINE)=PAGE_WRITECOMBINE)) or
        {$endif}
        (no_read_only and (mbi.protect in [PAGE_READONLY, PAGE_EXECUTE, PAGE_EXECUTE_READ])) then
        Result := False
      else
        Result := True;
    end;

    e.valid := Result;
    vqevalidcache.Add(e);
  end;
end;

constructor t_reverse_pointer_list_handler.Create(start, stop: ptrUint;
  alligned: boolean; _progressbar: tprogressbar; scan_paged_memory_only: boolean;
  no_read_only: boolean; must_be_class_pointers, allow_non_module_pointers: boolean;
  use_stacks: boolean; stacks_as_static_only: boolean; thread_stacks: integer;
  stacksize: integer; specific_base_as_static_only: boolean; baseStart: ptruint;
  base_stop: ptruint; include_system_modules: boolean = False; region_filename: string = '';
  should_quit: pboolean = nil);
var
  bytepointer: pbyte;
  dwordpointer: PDword absolute bytepointer;
  qwordpointer: PQword absolute bytepointer;

  tempqword: qword;
  tempdword: dword;

  mbi: _MEMORY_BASIC_INFORMATION;
  address: ptrUint;
  pfn: ptruint;
  size: qword;

  i: integer;
  j: integer;

  actualread: ptruint;
  total_to_read: qword;

  maxsize: dword;

  buffer: pointer;

  last_address: ptrUint;

  in_module: boolean;
  valid: boolean;
  in_module_pointer_map: TMap;

  regionfile: TFilestream;
  prangelist: TPRangeDynArray;
  {$ifdef windows}
    wsisize: dword;
    wsi: PPSAPI_WORKING_SET_INFORMATION;
  {$endif}
begin
  LUA_functioncall('onPointerMapGenerationStart', [self]);

  self.progressbar := _progressbar;
  OutputDebugString('TReversePointerListHandler.create');
  try
    bigalloc := t_big_memory_alloc_handler.Create;

    ModuleList := TStringList.Create;
    symhandler.get_module_list(ModuleList);

    self.use_stacks := use_stacks;
    {$ifdef windows}
    self.use_stacks:=use_stacks;
    self.thread_stacks:=thread_stacks;
    self.stacks_as_static_only:=stacks_as_static_only;
    self.stacksize:=stacksize;
    {$else}
    self.use_stacks := False;
    self.stacks_as_static_only := False;
    {$endif}

    self.specific_base_as_static_only := specific_base_as_static_only;
    self.start := start;
    self.stop := stop;
    self.baseStart := baseStart;
    self.base_stop := base_stop;

    self.include_system_modules := include_system_modules;
    self.no_read_only := no_read_only;

    {$ifdef windows}
    if use_stacks then
    begin
      setlength(stacklist, thread_stacks);
      for i:=0 to thread_stacks-1 do
      begin
        stacklist[i]:=get_stack_start(i);
        if stacklist[i]=0 then
        begin
          self.thread_stacks:=i;
          break;
        end;
        ModuleList.AddObject('THREADSTACK'+inttostr(i), pointer(stacklist[i]));
      end;

    end;
    {$endif}

    if processhandler.is64Bit then
    begin
      maxlevel := 15;

    end
    else
    begin
      maxlevel := 7;

    end;

    Count := 0;

    size := sizeof(t_reverse_pointer_list_array);

    level0list := bigalloc.alloc(size);
    ZeroMemory(level0list, size);

    OutputDebugString('Querying memoryregions');

    if region_filename <> '' then
    begin

      regionfile := tfilestream.Create(region_filename, fmOpenRead);
      setlength(prangelist, regionfile.Size div sizeof(TPRange));
      regionfile.ReadBuffer(prangelist[0], regionfile.Size);
      regionfile.Free;

      valid := True;
      scannable_pages := TMap.Create(ituPtrSize, 0);

      for i := 0 to length(prangelist) - 1 do
      begin
        address := prangelist[i].startAddress;

        while address < prangelist[i].endaddress do
        begin
          pfn := address shr 12;
          scannable_pages.Add(pfn, valid);
          Inc(address, 4096);
        end;
      end;
    end;

    address := start;

    {$ifdef windows}
    if scan_paged_memory_only and assigned(QueryWorkingSet) then
    begin
      vqevalidcache:=TAvgLvlTree.Create(@vqecachecompare);

      wsisize:=sizeof(PSAPI_WORKING_SET_INFORMATION);
      getmem(wsi, sizeof(PSAPI_WORKING_SET_INFORMATION));
      while (not QueryWorkingSet(processhandle, wsi, wsisize)) do
      begin
        if GetLastError<>ERROR_BAD_LENGTH then
          raise exception.create('Failure querying present memory: unexpected error');

        wsisize:=(wsi^.NumberOfEntries+(wsi^.NumberOfEntries shr 1))*sizeof(ptruint);
        freemem(wsi);
        if wsisize=0 then raise exception.create('Failure querying present memory: invalid size');
        getmem(wsi, wsisize);
      end;

      valid:=false;
      for i:=0 to wsi^.NumberOfEntries-1 do
      begin
        if (not valid) or ((wsi^.working_set_info[i-1] and $fff)<>(wsi^.working_set_info[i] and $fff)) or ((wsi^.working_set_info[i-1] shr 12)+1<>(wsi^.working_set_info[i-1] shr 12)) then
        begin

          if is_validregion(wsi^.working_set_info[i] and qword($fffffffffffff000)) then
          begin
            j:=length(memoryregion);
            setlength(memoryregion,length(memoryregion)+1);
            memoryregion[j].BaseAddress:=wsi^.working_set_info[i] and qword($fffffffffffff000);
            memoryregion[j].MemorySize:=4096;
            memoryregion[j].in_module:=symhandler.in_module(memoryregion[j].BaseAddress);

            memoryregion[j].valid_pointer_range:=true;

            valid:=true;
          end
          else
            valid:=false;
        end
        else
        begin
          if valid then
            inc(memoryregion[length(memoryregion)-1].MemorySize,4096);
        end;
      end;

      vqevalidcache.FreeAndClear;
      vqevalidcache.free;
    end
    else
    {$endif}
    while (Virtualqueryex(processhandle, pointer(address), mbi, sizeof(mbi)) <> 0) and
      (address < stop) and ((address + mbi.RegionSize) > address) do
    begin
      if (include_system_modules or
        (not symhandler.in_system_module(ptrUint(mbi.baseAddress)))) and
        (not (not scan_mem_private and (mbi._type = mem_private))) and
        (not (not scan_mem_image and (mbi._type = mem_image))) and
        (not (not scan_mem_mapped and ((mbi._type and mem_mapped) > 0))) and
        (mbi.State = mem_commit) and ((mbi.Protect and page_guard) = 0) and
        ((mbi.protect and page_noaccess) = 0) then
      begin
        if (Skip_PAGE_NOCACHE and ((mbi.AllocationProtect and PAGE_NOCACHE) = PAGE_NOCACHE)) or
          {$ifdef windows}
(Skip_PAGE_WRITECOMBINE and ((mbi.AllocationProtect and PAGE_WRITECOMBINE)=PAGE_WRITECOMBINE)) or
          {$endif}
          (no_read_only and (mbi.protect in [PAGE_READONLY, PAGE_EXECUTE,
          PAGE_EXECUTE_READ])) then
          valid := False
        else
          valid := True;

        i := length(memoryregion);
        setlength(memoryregion, length(memoryregion) + 1);

        memoryregion[i].BaseAddress := ptrUint(mbi.baseaddress);
        memoryregion[i].MemorySize := mbi.RegionSize;
        memoryregion[i].in_module := symhandler.in_module(ptrUint(mbi.baseaddress));

        memoryregion[i].valid_pointer_range := valid;

      end;

      address := ptrUint(mbi.baseaddress) + mbi.RegionSize;
    end;

    if length(memoryregion) = 0 then
    begin
      OutputDebugString('No memory found in the specified region');
      raise Exception.Create(rs_no_memory_found_in_the_specified_region);
    end;

    if (memoryregion[0].BaseAddress < start) and (memoryregion[0].MemorySize -
      (start - memoryregion[0].BaseAddress) > 0) then
    begin
      memoryregion[0].MemorySize := memoryregion[0].MemorySize - (start - memoryregion[0].BaseAddress);
      memoryregion[0].BaseAddress := start;
    end;

    if (memoryregion[length(memoryregion) - 1].BaseAddress + memoryregion[length(
      memoryregion) - 1].MemorySize) > stop then
      Dec(memoryregion[length(memoryregion) - 1].MemorySize,
        (memoryregion[length(memoryregion) - 1].BaseAddress + memoryregion[length(
        memoryregion) - 1].MemorySize) - stop - 1);

    j := 0;
    address := memoryregion[0].BaseAddress;
    size := memoryregion[0].MemorySize;
    in_module := memoryregion[0].in_module;
    valid := memoryregion[0].valid_pointer_range;

    for i := 1 to length(memoryregion) - 1 do
    begin

      if (memoryregion[i].BaseAddress = address + size) and
        (memoryregion[i].valid_pointer_range = valid) and ((not must_be_class_pointers) or
        (memoryregion[i].in_module = in_module)) then
        Inc(size, memoryregion[i].MemorySize)
      else
      begin
        memoryregion[j].BaseAddress := address;
        memoryregion[j].MemorySize := size;
        memoryregion[j].in_module := in_module;
        memoryregion[j].valid_pointer_range := valid;

        address := memoryregion[i].BaseAddress;
        size := memoryregion[i].MemorySize;
        in_module := memoryregion[i].in_module;
        valid := memoryregion[i].valid_pointer_range;
        Inc(j);
      end;
    end;

    memoryregion[j].BaseAddress := address;
    memoryregion[j].MemorySize := size;
    memoryregion[j].in_module := in_module;
    memoryregion[j].valid_pointer_range := valid;
    setlength(memoryregion, j + 1);

    i := 0;
    while i < length(memoryregion) do
    begin
      if memoryregion[i].MemorySize > 512 * 1024 then
      begin

        setlength(memoryregion, length(memoryregion) + 1);
        memoryregion[length(memoryregion) - 1].BaseAddress := memoryregion[i].BaseAddress + 512 * 1024;
        memoryregion[length(memoryregion) - 1].MemorySize := memoryregion[i].MemorySize - 512 * 1024;
        memoryregion[length(memoryregion) - 1].in_module := memoryregion[i].in_module;
        memoryregion[length(memoryregion) - 1].valid_pointer_range :=
          memoryregion[i].valid_pointer_range;
        memoryregion[i].MemorySize := 512 * 1024;

      end;
      Inc(i);
    end;

    OutputDebugString('After split:');
    quicksortmemoryregions(0, length(memoryregion) - 1);

    total_to_read := 0;
    for i := 0 to length(memoryregion) - 1 do
      Inc(total_to_read, Memoryregion[i].MemorySize);

    progressbarmax := length(memoryregion) * 2 + 1;

    TThread.Queue(nil, progressbarinit);

    maxsize := 0;
    for i := 0 to length(memoryregion) - 1 do
      maxsize := max(maxsize, memoryregion[i].MemorySize);

    outputdebugstring(Format(rs_allocating_bytes_to_buffer, [IntToStr(maxsize)]));

    buffer := nil;
    try
      getmem(buffer, maxsize);
    except
      outputdebugstring('Not enough memory free to scan');
      raise Exception.Create(rs_pv_not_enough_memory_free_to_scan);
    end;

    if must_be_class_pointers then
    begin

      if processhandler.is64bit then
        in_module_pointer_map := TMap.Create(itu8, sizeof(valid))
      else
        in_module_pointer_map := TMap.Create(itu4, sizeof(valid));
    end
    else
      in_module_pointer_map := nil;

    try

      outputdebugstring('Initial scan to determine the memory needed');

      for i := 0 to length(memoryregion) - 1 do
      begin
        actualread := 0;
        if Memoryregion[i].valid_pointer_range and
          readprocessmemory(processhandle, pointer(Memoryregion[i].BaseAddress), buffer,
          Memoryregion[i].MemorySize, actualread) then
        begin
          bytepointer := buffer;

          last_address := ptrUint(buffer) + Memoryregion[i].MemorySize - processhandler.pointersize;

          if processhandler.is64Bit then
          begin
            while ptrUint(bytepointer) <= last_address do
            begin
              if (alligned and ((qwordpointer^ mod 4) = 0) and is_pointer(qwordpointer^)) or
                ((not alligned) and is_pointer(qwordpointer^)) then
              begin
                if (should_quit <> nil) and should_quit^ then exit;

                valid := True;

                if must_be_class_pointers then
                begin

                  if not in_module_pointer_map.GetData(qwordpointer^, valid) then
                  begin

                    if ReadProcessMemory(processhandle, pointer(qwordpointer^),
                      @tempqword, 8, actualread) then
                      valid := (allow_non_module_pointers and
                        (ReadProcessMemory(processhandle, pointer(tempqword), @tempqword, 8, actualread))) or
                        is_module_pointer(tempqword)
                    else
                      valid := False;

                    in_module_pointer_map.Add(qwordpointer^, valid);
                  end;
                end;

                if valid and (scannable_pages <> nil) then
                begin
                  pfn := (Memoryregion[i].BaseAddress +
                    (ptrUint(qwordpointer) - ptrUint(buffer))) shr 12;
                  valid := scannable_pages.HasId(pfn);
                end;

                if valid then
                  addpointer(qwordpointer^, Memoryregion[i].BaseAddress +
                    (ptrUint(qwordpointer) - ptrUint(buffer)), False);
              end;

              if alligned then
                Inc(dwordpointer)
              else
                Inc(bytepointer);
            end;
          end
          else
          begin
            while ptrUint(bytepointer) <= last_address do
            begin

              if (alligned and ((dwordpointer^ mod 4) = 0) and is_pointer(dwordpointer^)) or
                ((not alligned) and is_pointer(dwordpointer^)) then
              begin

                if (should_quit <> nil) and should_quit^ then exit;
                valid := True;

                if must_be_class_pointers then
                begin

                  if not in_module_pointer_map.GetData(dwordpointer^, valid) then
                  begin

                    if ReadProcessMemory(processhandle, pointer(ptruint(dwordpointer^)),
                      @tempdword, 4, actualread) then
                      valid := (allow_non_module_pointers and
                        (ReadProcessMemory(processhandle, pointer(ptruint(tempdword)), @tempdword, 4, actualread))) or
                        is_module_pointer(tempdword)
                    else
                      valid := False;

                    in_module_pointer_map.Add(dwordpointer^, valid);
                  end;
                end;

                if valid and (scannable_pages <> nil) then
                begin
                  pfn := (Memoryregion[i].BaseAddress +
                    (ptrUint(dwordpointer) - ptrUint(buffer))) shr 12;
                  valid := scannable_pages.HasId(pfn);
                end;

                if valid then
                  addpointer(dwordpointer^, Memoryregion[i].BaseAddress +
                    (ptrUint(dwordpointer) - ptrUint(buffer)), False);
              end;

              if alligned then
                Inc(dwordpointer)
              else
                Inc(bytepointer);
            end;
          end;

        end;

        TThread.Queue(nil, progressbarstep);

      end;

      OutputDebugString('Secondary scan actually allocating the memory and filling in the data');

      for i := 0 to length(memoryregion) - 1 do
      begin
        actualread := 0;
        if readprocessmemory(processhandle, pointer(Memoryregion[i].BaseAddress),
          buffer, Memoryregion[i].MemorySize, actualread) then
        begin
          bytepointer := buffer;
          last_address := ptrUint(buffer) + Memoryregion[i].MemorySize;

          if processhandler.is64Bit then
          begin
            while ptrUint(bytepointer) < last_address do
            begin

              if (alligned and ((qwordpointer^ mod 4) = 0) and is_pointer(qwordpointer^)) or
                ((not alligned) and is_pointer(qwordpointer^)) then
              begin

                if (should_quit <> nil) and should_quit^ then exit;
                valid := True;

                if must_be_class_pointers then
                begin

                  if not in_module_pointer_map.GetData(qwordpointer^, valid) then
                  begin

                    if ReadProcessMemory(processhandle, pointer(qwordpointer^),
                      @tempqword, 8, actualread) then
                      valid := (allow_non_module_pointers and
                        (ReadProcessMemory(processhandle, pointer(tempqword), @tempqword, 8, actualread))) or
                        is_module_pointer(tempqword)
                    else
                      valid := False;

                    in_module_pointer_map.Add(qwordpointer^, valid);
                  end;
                end;

                if valid and (scannable_pages <> nil) then
                begin
                  pfn := (Memoryregion[i].BaseAddress +
                    (ptrUint(qwordpointer) - ptrUint(buffer))) shr 12;
                  valid := scannable_pages.HasId(pfn);
                end;

                if valid then
                begin
                  addpointer(qwordpointer^, Memoryregion[i].BaseAddress +
                    (ptrUint(qwordpointer) - ptrUint(buffer)), True);
                  Inc(Count);
                end;
              end;

              if alligned then
                Inc(dwordpointer)
              else
                Inc(bytepointer);
            end;
          end
          else
          begin
            while ptrUint(bytepointer) < last_address do
            begin

              if (alligned and ((dwordpointer^ mod 4) = 0) and is_pointer(dwordpointer^)) or
                ((not alligned) and is_pointer(dwordpointer^)) then
              begin

                if (should_quit <> nil) and should_quit^ then exit;
                valid := True;

                if must_be_class_pointers then
                begin

                  if not in_module_pointer_map.GetData(dwordpointer^, valid) then
                  begin

                    if ReadProcessMemory(processhandle, pointer(ptruint(dwordpointer^)),
                      @tempdword, 4, actualread) then
                      valid := (allow_non_module_pointers and
                        (ReadProcessMemory(processhandle, pointer(ptruint(tempdword)), @tempdword, 4, actualread))) or
                        is_module_pointer(tempdword)
                    else
                      valid := False;

                    in_module_pointer_map.Add(dwordpointer^, valid);
                  end;
                end;

                if valid and (scannable_pages <> nil) then
                begin
                  pfn := (Memoryregion[i].BaseAddress +
                    (ptrUint(dwordpointer) - ptrUint(buffer))) shr 12;
                  valid := scannable_pages.HasId(pfn);
                end;

                if valid then
                begin
                  addpointer(dwordpointer^, Memoryregion[i].BaseAddress +
                    (ptrUint(dwordpointer) - ptrUint(buffer)), True);
                  Inc(Count);
                end;
              end;

              if alligned then
                Inc(dwordpointer)
              else
                Inc(bytepointer);
            end;

          end;
        end;

        TThread.Queue(nil, progressbarstep);

      end;

      OutputDebugString('filling linked list');
      fill_linked_list;

      TThread.Queue(nil, progressbarinit);
    finally

      if buffer <> nil then
        freememandnil(buffer);

      if in_module_pointer_map <> nil then
      begin
        in_module_pointer_map.Clear;
        FreeAndNil(in_module_pointer_map);
      end;

    end;

  except
    on e: Exception do
    begin
      outputdebugstring('TReversePointerListHandler.create: Exception:' +
        e.message + '  (count=' + IntToStr(Count) + ')');
      raise Exception.Create(e.message);
    end;
  end;

  LUA_functioncall('onPointerMapGenerationFinish', [self]);
end;

function lua_create_reverse_pointer_list_handler_from_file(L: PLua_State): integer; cdecl;
var
  filename: string = '';
  progressbar: tprogressbar = nil;
  fs: tfilestream = nil;
  ds: Tdecompressionstream = nil;
  rplh: t_reverse_pointer_list_handler;
begin
  if lua_gettop(L) < 0 then exit(0);
  filename := lua_tostring(L, 1);

  try
    try
      fs := tfilestream.Create(filename, fmOpenRead);
      ds := Tdecompressionstream.Create(fs);

      if lua_gettop(L) >= 2 then
        progressbar := tprogressbar(lua_touserdata(L, 2));

      rplh := t_reverse_pointer_list_handler.createFromStream(ds, progressbar);
      luaclass_new_class(L, rplh);
      Result := 1;
    finally
      if ds <> nil then
        FreeAndNil(ds);

      if fs <> nil then
        FreeAndNil(fs);
    end;
  except
    on e: Exception do
    begin
      lua_pushnil(L);
      lua_pushstring(L, e.message);
      exit(2);
    end;
  end;
end;

function reverse_pointer_list_handler_enum_memory_regions(L: PLua_State): integer; cdecl;
var
  list: t_reverse_pointer_list_handler;
  i: integer;
begin
  list := luaclass_get_class_object(L);
  lua_createtable(L, length(list.memoryregion), 0);

  for i := 0 to length(list.memoryregion) - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_createtable(L, 0, 4);

    lua_pushstring(L, 'BaseAddress');
    lua_pushinteger(L, list.memoryregion[i].BaseAddress);
    lua_settable(L, -3);

    lua_pushstring(L, 'MemorySize');
    lua_pushinteger(L, list.memoryregion[i].MemorySize);
    lua_settable(L, -3);

    lua_pushstring(L, 'InModule');
    lua_pushboolean(L, list.memoryregion[i].in_module);
    lua_settable(L, -3);

    lua_pushstring(L, 'ValidPointerRange');
    lua_pushboolean(L, list.memoryregion[i].valid_pointer_range);
    lua_settable(L, -3);

    lua_settable(L, -3);
  end;

  Result := 1;
end;

function reverse_pointer_list_handler_enum_modules(L: PLua_State): integer; cdecl;
var
  list: t_reverse_pointer_list_handler;
  i: integer;
begin
  list := luaclass_get_class_object(L);

  lua_createtable(L, 0, list.Count);

  for i := 0 to list.ModuleList.Count - 1 do
  begin
    lua_pushstring(L, list.ModuleList[i]);
    lua_pushinteger(L, ptruint(list.ModuleList.Objects[i]));
    lua_settable(L, -3);
  end;

  Result := 1;
end;

function reverse_pointer_list_handler_find_pointer_value(L: PLua_State): integer; cdecl;
var
  startvalue, stopvalue: ptruint;
  list: t_reverse_pointer_list_handler;
  pl: PPointerList;
  pli: integer;
  i: integer;
begin
  list := luaclass_get_class_object(L);

  Result := 0;

  if lua_gettop(L) >= 1 then
  begin
    startvalue := lua_tointeger(L, 1);

    if lua_gettop(L) >= 2 then
      stopvalue := lua_tointeger(L, 2)
    else
      stopvalue := startvalue;

    pl := list.find_pointer_value(startvalue, stopvalue);
    if pl <> nil then
    begin
      lua_newtable(L);
      pli := lua_gettop(L);

      for i := 0 to pl^.pos - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushinteger(L, pl^.list[i].address);
        lua_settable(L, pli);
      end;

      pl := pl^.previous;
      if pl <> nil then
      begin
        stopvalue := pl^.pointervalue;
        lua_pushinteger(L, stopvalue);
      end
      else
        lua_pushnil(L);

      Result := 2;
    end;
  end;

end;

procedure reverse_pointer_list_handler_add_meta_data(L: PLua_state;
  metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'findPointerValue',
    reverse_pointer_list_handler_find_pointer_value);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumModules',
    reverse_pointer_list_handler_enum_modules);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumMemoryRegions',
    reverse_pointer_list_handler_enum_memory_regions);
end;

procedure initialize_lua_pointer_value_list;
begin
  Lua_register(lua_vm, 'createReversePointerListHandlerFromFile',
    lua_create_reverse_pointer_list_handler_from_file);
end;

initialization

  luaclass_register(t_reverse_pointer_list_handler, reverse_pointer_list_handler_add_meta_data);

end.
