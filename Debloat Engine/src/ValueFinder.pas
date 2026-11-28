unit ValueFinder;

{$MODE Delphi}

interface

{$ifdef windows}
uses windows, LCLIntf, classes, sysutils, symbolhandler, math, cefuncproc,newkernelhandler, commonTypeDefs;
{$endif}

{$ifdef darwin}
uses macport, LCLIntf, classes, sysutils, symbolhandler, math, cefuncproc,newkernelhandler, commonTypeDefs;
{$endif}

type
  t_value_finder = class
  private
    buffer: pointer;
    memregionof_buffer: integer;
    memregions: t_memory_regions;
    stop_address: ptrUint;
    function is_match_to_value(p: pointer): boolean;
    procedure quicksortmemoryregions(lo, hi: integer);
  public
    valuetype: t_variable_type;
    valuescandword: dword;
    valuescansingle: single;
    valuescandouble: double;
    valuescansinglemax: single;
    valuescandoublemax: double;
    alligned: boolean;

    function FindValue(startaddress: ptrUint): ptrUint;
    constructor Create(startaddress, stop_address: ptrUint);
    destructor Destroy; override;
  end;

implementation

uses ProcessHandlerUnit, Globals;

procedure t_value_finder.quicksortmemoryregions(lo, hi: integer);
var
  i, j: integer;
  x, h: TMemoryRegion;
begin
  i := lo;
  j := hi;

  x := memregions[(lo + hi) div 2];

  repeat
    while (memregions[i].BaseAddress < x.BaseAddress) do Inc(i);
    while (memregions[j].BaseAddress > x.BaseAddress) do Dec(j);

    if i <= j then
    begin
      h := memregions[i];
      memregions[i] := memregions[j];
      memregions[j] := h;
      Inc(i);
      Dec(j);
    end;

  until i > j;

  if (lo < j) then quicksortmemoryregions(lo, j);
  if (i < hi) then quicksortmemoryregions(i, hi);
end;

function t_value_finder.is_match_to_value(p: pointer): boolean;
begin
  Result := False;
  case valuetype of
    vt_dword: Result := pdword(p)^ = valuescandword;
    vt_single: Result := (psingle(p)^ >= valuescansingle) and (psingle(p)^ < valuescansinglemax);
    vt_double: Result := (pdouble(p)^ >= valuescandouble) and (pdouble(p)^ < valuescandoublemax);
  end;
end;

function t_value_finder.FindValue(startaddress: ptrUint): ptrUint;
var
  currentaddress: ptrUint;
  i: integer;
  valuesize: integer;
  x: ptruint;
  offset: dword;
begin
  if valuetype = vt_double then valuesize := 8
  else
    valuesize := 4;

  Result := 0;
  if memregionof_buffer = -1 then exit;

  currentaddress := startaddress;
  while currentaddress < stop_address do
  begin
    if currentaddress < memregions[memregionof_buffer].baseaddress then
      currentaddress := memregions[memregionof_buffer].baseaddress;

    if (currentaddress > (memregions[memregionof_buffer].baseaddress +
      memregions[memregionof_buffer].memorysize)) then
    begin
      if memregionof_buffer + 1 >= length(memregions) then exit;

      i := memregionof_buffer + 1;
      while (i < length(memregions)) do
      begin
        if readprocessmemory(processhandle, pointer(memregions[i].baseaddress),
          buffer, memregions[i].MemorySize, x) then
        begin
          memregionof_buffer := i;
          currentaddress := memregions[memregionof_buffer].baseaddress;
          break;
        end
        else
          Inc(i);
      end;

      if i >= length(memregions) then exit;
    end;

    offset := currentaddress - memregions[memregionof_buffer].baseaddress;
    if offset + valuesize < memregions[memregionof_buffer].memorysize then
    begin

      if is_match_to_value(@pbytearray(buffer)[offset]) then
      begin

        Result := currentaddress;
        exit;
      end;
    end;

    if alligned then
      Inc(currentaddress, processhandler.pointersize)
    else
      Inc(currentaddress);
  end;

end;

constructor t_value_finder.Create(startaddress, stop_address: ptrUint);
var
  address: ptrUint;
  i: integer;
  maxsize: dword;
  mbi: MEMORY_BASIC_INFORMATION;
  x: ptruint;
begin
  memregionof_buffer := -1;
  self.stop_address := stop_address;

  address := 0;

  while (Virtualqueryex(processhandle, pointer(address), mbi, sizeof(mbi)) <> 0) and
    ((address + mbi.RegionSize) > address) do
  begin
    if (not symhandler.in_system_module(ptrUint(mbi.baseAddress))) and
      (not (not scan_mem_private and (mbi._type = mem_private))) and
      (not (not scan_mem_image and (mbi._type = mem_image))) and
      (not (not scan_mem_mapped and ((mbi._type and mem_mapped) > 0))) and
      (mbi.State = mem_commit) and ((mbi.Protect and page_guard) = 0) and
      ((mbi.protect and page_noaccess) = 0) then
    begin
      if Skip_PAGE_NOCACHE then
        if (mbi.AllocationProtect and PAGE_NOCACHE) = PAGE_NOCACHE then
        begin
          address := ptrUint(mbi.BaseAddress) + mbi.RegionSize;
          continue;
        end;

      {$ifdef windows}
      if Skip_PAGE_WRITECOMBINE then
        if (mbi.AllocationProtect and PAGE_WRITECOMBINE)=PAGE_WRITECOMBINE then
        begin
          address:=ptrUint(mbi.BaseAddress)+mbi.RegionSize;
          continue;
        end;
      {$endif}

      setlength(memregions, length(memregions) + 1);

      memregions[length(memregions) - 1].BaseAddress := ptrUint(mbi.baseaddress);
      memregions[length(memregions) - 1].MemorySize := mbi.RegionSize;
    end;

    address := ptrUint(mbi.baseaddress) + mbi.RegionSize;
  end;

  i := 0;
  while i < length(memregions) do
  begin
    if memregions[i].MemorySize > 512 * 1024 then
    begin

      setlength(memregions, length(memregions) + 1);
      memregions[length(memregions) - 1].BaseAddress := memregions[i].BaseAddress + 512 * 1024;
      memregions[length(memregions) - 1].MemorySize := memregions[i].MemorySize - 512 * 1024;
      memregions[i].MemorySize := 512 * 1024;

    end;
    Inc(i);
  end;

  quicksortmemoryregions(0, length(memregions) - 1);

  maxsize := 0;
  for i := 0 to length(memregions) - 1 do
    maxsize := max(maxsize, memregions[i].MemorySize);

  getmem(buffer, maxsize);

  i := 0;
  while (i < length(memregions)) and (memregionof_buffer = -1) do
  begin
    if readprocessmemory(processhandle, pointer(memregions[i].baseaddress),
      buffer, memregions[i].MemorySize, x) then
      memregionof_buffer := i
    else
      Inc(i);
  end;
end;

destructor t_value_finder.Destroy;
begin
  if buffer <> nil then
    freememandnil(buffer);
  inherited Destroy;
end;

end.
