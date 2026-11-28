unit MemoryQuery;

{$mode objfpc}{$H+}

interface

{$ifdef jni}
uses
  Classes, SysUtils, unixporthelper, NewKernelHandler;
{$endif}

{$ifdef windows}
uses
  Classes, SysUtils, windows, CEFuncProc, NewKernelHandler;
{$endif}

{$ifdef darwin}
uses
  Classes, SysUtils, macport, CEFuncProc, NewKernelHandler;
{$endif}

function find_free_block_for_region(base: ptrUint; size: dword): pointer;
function isAddress(address: ptrUint): boolean;
function is_executable_address(address: ptrUint): boolean;

implementation

uses networkInterface, networkInterfaceApi, ProcessHandlerUnit;

{$ifdef jni}
var
  systeminfo:record
    lpMinimumApplicationAddress: ptruint;
    lpMaximumApplicationAddress: ptruint;
    dwAllocationGranularity: ptruint;
  end;
{$endif}

function isAddress(address: ptruint): boolean;
var
  {$ifdef jni}
    x: byte;
    br: ptruint;
  {$endif}
  mbi: TMemoryBasicInformation;
begin
  if address = 0 then exit(False);
  {$ifdef jni}
  exit(ReadProcessMemory(processhandle, pointer(address), @x, 1, br));
  {$endif}

  Result := False;
  if VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi)) > 0 then
    Result := (mbi.State = MEM_COMMIT);
end;

function is_executable_address(address: ptrUint): boolean;
var
  mbi: TMemoryBasicInformation;
begin
  Result := False;
  if VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi)) > 0 then
    Result := (mbi.State = MEM_COMMIT) and (((mbi.Protect and PAGE_EXECUTE) = PAGE_EXECUTE) or
      ((mbi.Protect and PAGE_EXECUTE_READ) = PAGE_EXECUTE_READ) or
      ((mbi.Protect and PAGE_EXECUTE_READWRITE) = PAGE_EXECUTE_READWRITE) or
      ((mbi.Protect and PAGE_EXECUTE_WRITECOPY) = PAGE_EXECUTE_WRITECOPY));
end;

{$ifdef darwin}
function check_if_free(var base: ptruint; neededSize: dword; increasedirection: boolean): boolean;

var
  mbi: TMemoryBasicInformation;
  newbase: ptruint;

  starttime: qword;
  tries: integer;
begin
  if (neededsize and $fff)>0 then
    neededsize:=(neededsize+$1000) and (not $fff);

  ZeroMemory(@mbi,sizeof(mbi));
  starttime:=gettickcount64;
  tries:=0;
  OutputDebugString(format('CheckIfFree(%16x, %x)',[base, neededsize]));

  while VirtualQueryEx(processhandle,pointer(base),mbi,sizeof(mbi))=sizeof(mbi) do
  begin
    if increasedirection then
      OutputDebugString(format('  +inc: %16x %d, %d ',[ptruint(mbi.AllocationBase), mbi.RegionSize, mbi.State]))
    else
      OutputDebugString(format('  -dec: %16x %d, %d',[ptruint(mbi.AllocationBase), mbi.regionsize, mbi.State]));

    if mbi.RegionSize=0 then
    begin
      outputdebugstring('vqe error');
      exit(false);
    end;

    if (mbi.State=MEM_FREE) and (mbi.RegionSize>=neededsize) then
    begin

      if tries=0 then
      begin
        base:=ptruint(mbi.BaseAddress);
        outputdebugstring(format('  match.  Tries =0 so returning baseaddress %16x',[base]));

      end
      else
      begin

        if increasedirection then
          base:=ptruint(mbi.AllocationBase)
        else
          base:=ptruint(mbi.AllocationBase)+mbi.RegionSize-neededsize;

        outputdebugstring(format('    match. Tries=%d. Returning %16x', [tries, base]));
      end;

      exit(true);
    end;

    if increasedirection then
    begin
      newbase:=ptruint(mbi.AllocationBase)+mbi.RegionSize;
      if newbase<base then
      begin
        OutputDebugString('newbase<base');
        exit(false);
      end;
    end
    else
    begin
      newbase:=ptruint(mbi.AllocationBase)-systeminfo.dwAllocationGranularity;
      if newbase>base then
      begin
        outputdebugstring('newbase>base');
        exit(false);
      end;
    end;

    if newbase=base then exit(false);

    base:=newbase;
    ZeroMemory(@mbi,sizeof(mbi));

    if (tries>50) and (gettickcount64>starttime+2000) then
    begin
      outputdebugstring('giving up');
      exit(false);
    end;
    inc(tries);
  end;

end;

function find_free_block_for_region(base: ptrUint; size: dword): pointer;
var
  mbi: TMemoryBasicInformation;
  x: ptrUint;
  offset: ptrUint;

  b,oldb: ptrUint;

  minAddress,maxAddress: ptrUint;

  {$ifdef windows}
  c: tce_connection;
  {$endif}

  found: boolean;
  left, right: ptruint;

  rightok, leftok: boolean;
begin

  OutputDebugString(format('FindFreeBlockForRegion(%16x, %x)',[base,size]));

  result:=nil;

  if base=0 then exit;

  minAddress:=base-$70000000;
  maxAddress:=base+$70000000;

  if processhandler.is64Bit then
  begin
    {$ifdef windows}
    if getConnection<>nil then
    begin
      minAddress:=$8000;
      maxAddress:=$7fffffffffffffff;
    end
    else
    {$endif}
    begin
      if (minAddress>ptrUint(systeminfo.lpMaximumApplicationAddress)) or (minAddress<ptrUint(systeminfo.lpMinimumApplicationAddress)) then
        minAddress:=ptrUint(systeminfo.lpMinimumApplicationAddress);

      if (maxAddress<ptrUint(systeminfo.lpMinimumApplicationAddress)) or (maxAddress>ptrUint(systeminfo.lpMaximumApplicationAddress)) then
        maxAddress:=ptrUint(systeminfo.lpMaximumApplicationAddress);
    end;
  end
  else
  begin
    minaddress:=$10000;
    maxaddress:=$fffffffff;
  end;

  if (systeminfo.dwAllocationGranularity=0) or processhandler.is_network then
    systeminfo.dwAllocationGranularity:=4096;

  b:=minAddress;

  OutputDebugString(format('minaddress=%.16x',[minaddress]));
  OutputDebugString(format('maxaddress=%.16x',[maxaddress]));

  right:=base and (not $fff);
  left:=right-$1000;

  rightok:=check_if_free(right,size,true);
  if rightok and (right>maxaddress) then rightok:=false;

  leftok:=check_if_free(left,size,false);
  if leftok and (left<minaddress) then leftok:=false;

  if leftok then OutputDebugString(format('left=%.16x',[left]));
  if rightok then OutputDebugString(format('right=%.16x',[right]));

  if rightok and leftok then
  begin
    base:=specialize ifthen<ptruint>(((right-base)<(base-left)),right, left);
    OutputDebugString(format('returning %.16x',[base]));
    exit(pointer(base));
  end;

  if rightok then exit(pointer(right));
  if leftok then exit(pointer(left));
  exit(pointer(base));

end;
{$else}

function find_free_block_for_region(base: ptrUint; size: dword): pointer;
var
  mbi: TMemoryBasicInformation;
  x: ptrUint;
  offset: ptrUint;

  b, oldb: ptrUint;

  minAddress, maxAddress: ptrUint;

  {$ifdef windows}
  c: tce_connection;
  {$endif}
begin

  Result := nil;

  if base = 0 then exit;

  if base > $70000000 then
    minAddress := base - $70000000
  else
    minAddress := $10000;

  if base + $70000000 > base then
    maxAddress := base + $70000000
  else
    maxAddress := ptruint($ffffffffffff0000);

  if processhandler.is64Bit then
  begin
    {$ifdef windows}
    if getConnection<>nil then
    begin
      minAddress:=$8000;
      maxAddress:=$7fffffffffffffff;
    end
    else
    {$endif}
    begin
      if (minAddress > ptrUint(systeminfo.lpMaximumApplicationAddress)) or
        (minAddress < ptrUint(systeminfo.lpMinimumApplicationAddress)) then
        minAddress := ptrUint(systeminfo.lpMinimumApplicationAddress);

      if (maxAddress < ptrUint(systeminfo.lpMinimumApplicationAddress)) or
        (maxAddress > ptrUint(systeminfo.lpMaximumApplicationAddress)) then
        maxAddress := ptrUint(systeminfo.lpMaximumApplicationAddress);
    end;
  end
  else
  begin
    minaddress := $10000;
    maxaddress := $fffffffff;
  end;

  if processhandler.is_network then
    systeminfo.dwAllocationGranularity := 4096;

  b := minAddress;

  ZeroMemory(@mbi, sizeof(mbi));
  while VirtualQueryEx(processhandle, pointer(b), mbi, sizeof(mbi)) = sizeof(mbi) do
  begin
    if mbi.BaseAddress > pointer(maxAddress) then exit;

    if (mbi.State = MEM_FREE) and ((mbi.RegionSize) > size) then
    begin
      if (ptrUint(mbi.baseaddress) mod systeminfo.dwAllocationGranularity) > 0 then
      begin

        x := ptrUint(mbi.baseaddress);
        offset := systeminfo.dwAllocationGranularity - (x mod systeminfo.dwAllocationGranularity);

        if (mbi.regionsize - offset) >= size then
        begin

          x := x + offset;

          if x < base then
          begin
            x := x + (mbi.regionsize - offset) - size;
            if x > base then x := base;

            x := x - (x mod systeminfo.dwAllocationGranularity);
          end;

          if Result = nil then
            Result := pointer(x)
          else
          if abs(ptrInt(x - base)) < abs(ptrInt(ptrUint(Result) - base)) then
            Result := pointer(x);
        end;

      end
      else
      begin
        x := ptrUint(mbi.BaseAddress);
        if x < base then
        begin
          x := (x + mbi.RegionSize) - size;
          if x > base then x := base;

          x := x - (x mod systeminfo.dwAllocationGranularity);
        end;

        if Result = nil then
          Result := pointer(x)
        else
        if (abs(ptrInt(x - base)) < abs(ptrInt(ptrUint(Result) - base))) then
          Result := pointer(x);
      end;

    end;

    if (mbi.regionsize mod systeminfo.dwAllocationGranularity) > 0 then
      mbi.RegionSize := mbi.regionsize + (systeminfo.dwAllocationGranularity -
        (mbi.regionsize mod systeminfo.dwAllocationGranularity));

    oldb := b;
    b := ptrUint(mbi.BaseAddress) + mbi.RegionSize;

    if b > maxAddress then exit;
    if oldb > b then exit;
  end;

end;
{$endif}

initialization
  {$ifdef jni}
  systeminfo.lpMinimumApplicationAddress:=$8000;
  systeminfo.lpMaximumApplicationAddress:=$7fffffffffffffff;
  systeminfo.dwAllocationGranularity:=4096;
  {$endif}

end.
