unit VirtualMemory;

{$MODE Delphi}

interface

{$ifdef darwin}
uses macport, SysUtils,LCLIntf,NewKernelHandler,CEFuncProc,ComCtrls, symbolhandler, commonTypeDefs;
{$endif}

{$ifdef windows}
uses windows, SysUtils,LCLIntf,NewKernelHandler,CEFuncProc,ComCtrls, symbolhandler, commonTypeDefs;
{$endif}

type
  t_memory_region2 = record
    Address: ptrUint;
    Size: ptrUint;
    Protect: dword;
  end;

type
  t_virtual_memory = class(TObject)
  private
    buffer: pointer;
    buffersize: ptrUint;
    memoryregion: array of TMemoryRegion;
    memoryregion2: array of t_memory_region2;
    procedure quicksortmemoryregions(lo, hi: integer);
  public
    function address_to_pointer(address: ptrUint): pointer;
    function pointer_to_address(p: pointer): ptrUint;
    function isvalid(address: ptrUint): boolean;
    function IsBadReadPtr(x: pointer; size: integer): boolean;
    function IsBadWritePtr(x: pointer; size: integer): boolean;
    function GetBuffer: pointer;
    function GetBufferSize: ptrUint;
    constructor Create(Start, Stop: ptrUint; progressbar: tprogressbar);
    destructor Destroy; override;
  end;

implementation

uses ProcessHandlerUnit, Globals;

resourcestring
  rs_no_memory_found_in_the_specified_region = 'No memory found in the specified ' + 'region';
  rs_not_enough_memory_free_to_scan = 'Not enough memory free to scan';

function t_virtual_memory.GetBuffer: pointer;
begin
  Result := buffer;
end;

function t_virtual_memory.GetBufferSize: ptrUint;
begin
  Result := self.buffersize;
end;

function t_virtual_memory.isvalid(address: ptrUint): boolean;
begin
  Result := address_to_pointer(address) <> nil;
end;

function t_virtual_memory.IsBadReadPtr(x: pointer; size: integer): boolean;
begin
  Result := address_to_pointer(ptrUint(x)) = nil;
end;

function t_virtual_memory.IsBadWritePtr(x: pointer; size: integer): boolean;
var
  i: integer;
  address: ptrUint;
begin
  Result := True;
  address := ptrUint(x);

  for i := 0 to length(memoryregion2) - 1 do
  begin
    if memoryregion2[i].Address > address then exit;
    if (memoryregion2[i].Address + memoryregion2[i].Size) > address then
    begin
      if ((memoryregion2[i].Protect and PAGE_READWRITE) = PAGE_READWRITE) or
        ((memoryregion2[i].Protect and PAGE_EXECUTE_READWRITE) = PAGE_EXECUTE_READWRITE) then Result := False;
      exit;
    end;
  end;
end;

function t_virtual_memory.pointer_to_address(p: pointer): ptrUint;
var
  offset: ptrUint;
  i: integer;
begin
  Result := 0;
  offset := ptrUint(p) - ptrUint(buffer);
  for i := 0 to length(memoryregion) - 1 do
  begin
    if ptrUint(memoryregion[i].startaddress) > (ptrUint(memoryregion[0].startaddress) + offset) then
    begin

      exit;
    end;

    if ((ptrUint(p) >= ptrUint(memoryregion[i].startaddress)) and
      (ptrUint(p) < (ptrUint(memoryregion[i].startaddress) +
      memoryregion[i].MemorySize)))
    then
    begin
      Result := memoryregion[i].BaseAddress + (ptrUint(p) - ptrUint(memoryregion[i].startaddress));
      exit;
    end;

  end;
end;

function t_virtual_memory.address_to_pointer(address: ptrUint): pointer;
var
  i: integer;
begin
  Result := nil;
  try

    for i := 0 to length(memoryregion) - 1 do
    begin
      if memoryregion[i].BaseAddress > address then exit;
      if (memoryregion[i].BaseAddress + memoryregion[i].MemorySize) > address then
      begin
        Result := pointer(ptrUint(memoryregion[i].startaddress) +
          (address - memoryregion[i].BaseAddress));
        exit;
      end;
    end;

  except

  end;

end;

procedure t_virtual_memory.quicksortmemoryregions(lo, hi: integer);
var
  i, j: integer;
  x, h: TMemoryRegion;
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

constructor t_virtual_memory.Create(Start, Stop: ptrUint; progressbar: tprogressbar);
var
  rm_pointer: ^byte;

  mbi: _MEMORY_BASIC_INFORMATION;
  address: ptrUint;
  size: ptrUint;

  i: integer;
  j: integer;

  actualread: ptruint;
  total_to_read: ptrUint;
begin
  address := start;

  while (Virtualqueryex(processhandle, pointer(address), mbi, sizeof(mbi)) <> 0) and
    (address < stop) and ((address + mbi.RegionSize) > address) do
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

  setlength(memoryregion2, length(memoryregion));
  for i := 0 to length(memoryregion2) - 1 do
  begin
    memoryregion2[i].Address := memoryregion[i].BaseAddress;
    memoryregion2[i].Size := memoryregion[i].MemorySize;

    if Virtualqueryex(processhandle, pointer(memoryregion2[i].Address), mbi, sizeof(mbi)) <> 0 then
      memoryregion2[i].Protect := mbi.Protect
    else
      memoryregion2[i].Protect := page_readonly;
  end;

  if length(memoryregion) = 0 then
    raise Exception.Create(rs_no_memory_found_in_the_specified_region);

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

  for i := 1 to length(memoryregion) - 1 do
  begin
    if memoryregion[i].BaseAddress = address + size then
      Inc(size, memoryregion[i].MemorySize)
    else
    begin
      memoryregion[j].BaseAddress := address;
      memoryregion[j].MemorySize := size;

      address := memoryregion[i].BaseAddress;
      size := memoryregion[i].MemorySize;
      Inc(j);
    end;
  end;

  memoryregion[j].BaseAddress := address;
  memoryregion[j].MemorySize := size;
  setlength(memoryregion, j + 1);

  quicksortmemoryregions(0, length(memoryregion) - 1);

  total_to_read := 0;
  for i := 0 to length(memoryregion) - 1 do
    Inc(total_to_read, Memoryregion[i].MemorySize);

  progressbar.Min := 0;
  progressbar.Step := 1;
  progressbar.Position := 0;
  progressbar.max := length(memoryregion) + 1;

  try
    getmem(buffer, total_to_read);
  except
    raise Exception.Create(rs_not_enough_memory_free_to_scan);
  end;

  self.buffersize := total_to_read;

  rm_pointer := pointer(buffer);

  for i := 0 to length(memoryregion) - 1 do
  begin
    actualread := 0;
    readprocessmemory(processhandle, pointer(Memoryregion[i].BaseAddress),
      rm_pointer, Memoryregion[i].MemorySize, actualread);

    Memoryregion[i].MemorySize := actualread;
    Memoryregion[i].startaddress := rm_pointer;
    Inc(rm_pointer, actualread);

    progressbar.StepIt;
  end;
end;

destructor t_virtual_memory.Destroy;
begin
  if buffer <> nil then freememandnil(buffer);
  setlength(memoryregion, 0);
  setlength(memoryregion2, 0);
  inherited Destroy;
end;

end.
