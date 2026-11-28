unit rescanhelper;

{$MODE Delphi}

interface

{$ifdef darwin}

uses macport, LCLIntf, classes, symbolhandler, CEFuncProc,NewKernelHandler, maps,
  sysutils, syncobjs, pagemap, Sockets,
  zstream, commonTypeDefs;
{$endif}

{$ifdef windows}

uses windows, LCLIntf, classes, symbolhandler, CEFuncProc,NewKernelHandler, maps,
  sysutils, syncobjs, pagemap, Sockets, CELazySocket, PointerscanNetworkCommands,
  zstream, commonTypeDefs;
{$endif}

type

  t_rescan_helper = class
  private
    pagemap: t_page_map;
    pagemapcs: TCriticalsection;

    memoryregion: t_memory_regions;

    function bin_search_mem_regions(address: ptrUint): integer;
    procedure quicksortmemoryregions(lo, hi: integer);
  public
    function is_pointer(address: ptrUint): boolean;
    function get_memory_region(Address: ptruint): TMemoryRegion;

    function find_page(index: ptruint): TPageInfo;

    function get_memory_regions: t_memory_regions;

    constructor Create;
    destructor Destroy; override;
  end;

implementation

uses ProcessHandlerUnit, Globals;

function t_rescan_helper.bin_search_mem_regions(address: ptrUint): integer;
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

function t_rescan_helper.is_pointer(address: ptrUint): boolean;
begin
  Result := bin_search_mem_regions(address) <> -1;
end;

function t_rescan_helper.get_memory_region(Address: ptruint): TMemoryRegion;
var
  i: integer;
begin
  i := bin_search_mem_regions(address);
  if i <> -1 then
    Result := memoryregion[bin_search_mem_regions(address)]
  else
    Result.BaseAddress := 0;
end;

function t_rescan_helper.find_page(Index: ptrUint): TPageInfo;
var
  pi: TPageInfo;
  x: ptruint;

  r: PPageInfo;
begin

  r := pagemap.GetPageInfo(index);

  if r = nil then
  begin

    pi.Data := nil;
    if is_pointer(index shl 12) then
    begin

      begin
        getmem(pi.Data, 4096);
        if not ReadProcessMemory(ProcessHandle, pointer(index shl 12), pi.Data, 4096, x) then
        begin

          freememandnil(pi.Data);

        end;
      end;
    end;

    pagemapcs.enter;

    r := pagemap.GetPageInfo(index);
    if r = nil then
    begin

      pagemap.Add(index, pi.Data);

      Result := pi;
    end
    else
    begin

      if pi.Data <> nil then
        freememandnil(pi.Data);

      Result := r^;
    end;

    pagemapcs.Leave;

  end
  else
    Result := r^;
end;

function t_rescan_helper.get_memory_regions: t_memory_regions;
begin
  Result := memoryregion;
end;

procedure t_rescan_helper.quicksortmemoryregions(lo, hi: integer);
var
  i, j: integer;
  x, h: TMemoryRegion;
begin
  i := lo;
  j := hi;

  if hi < 0 then exit;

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

constructor t_rescan_helper.Create;
var
  mbi: _MEMORY_BASIC_INFORMATION;
  address: ptrUint;
  i: integer;
begin

  pagemap := t_page_map.Create;
  pagemapcs := TCriticalSection.Create;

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

      setlength(memoryregion, length(memoryregion) + 1);

      memoryregion[length(memoryregion) - 1].BaseAddress := ptrUint(mbi.baseaddress);
      memoryregion[length(memoryregion) - 1].MemorySize := mbi.RegionSize;
    end;

    address := ptrUint(mbi.baseaddress) + mbi.RegionSize;
  end;

  quicksortmemoryregions(0, length(memoryregion) - 1);

end;

destructor t_rescan_helper.Destroy;
var
  i: integer;
  Data: PByteArray;
begin
  setlength(memoryregion, 0);

  pagemapcs.Free;
  pagemap.Free;

  inherited Destroy;
end;

end.
