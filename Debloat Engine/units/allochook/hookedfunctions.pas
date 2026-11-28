unit hookedfunctions;

{$mode delphi}

interface

uses SysUtils, Windows, Messages, syncobjs;

type
  t_nt_allocate_virtual_memory = function(processHandle: THandle; BaseAddress: PPtrUint;
    ZeroBits: DWORD; RegionSize: PDWORD; AllocationType: DWORD; Protect: DWORD): DWORD; stdcall;

type
  t_nt_free_virtual_memory = function(processHandle: THandle; BaseAddress: PPtrUint;
    RegionSize: PDWORD; FreeType: DWORD): DWORD; stdcall;

type
  t_rtl_allocate_heap = function(HeapHandle: pointer; Flags: DWORD; size: integer): pointer; stdcall;

type
  t_rtl_free_heap = function(HeapHandle: pointer; Flags: DWORD; HeapBase: pointer): BOOL; stdcall;

type
  t_rtl_destroy_heap = function(HeapHandle: pointer): pointer; stdcall;

function CeAllocateVirtualMemory(processHandle: THandle; BaseAddress: PPtrUint;
  ZeroBits: DWORD; RegionSize: PDWORD; AllocationType: DWORD; Protect: DWORD): DWORD; stdcall;
function CeFreeVirtualMemory(processHandle: THandle; BaseAddress: PPtrUint;
  RegionSize: PDWORD; FreeType: DWORD): DWORD; stdcall;

function CeRtlAllocateHeap(HeapHandle: pointer; Flags: DWORD; size: integer): pointer; stdcall;
function CeRtlFreeHeap(HeapHandle: pointer; Flags: DWORD; HeapBase: pointer): BOOL; stdcall;
function CeRtlDestroyHeap(HeapHandle: pointer): pointer; stdcall;

function CeInitializeAllocHook: BOOL; stdcall;

var
  NtAllocateVirtualMemoryOrig: t_nt_allocate_virtual_memory;
  NtFreeVirtualMemoryOrig: t_nt_free_virtual_memory;
  RtlAllocateHeapOrig: t_rtl_allocate_heap;
  RtlFreeHeapOrig: t_rtl_free_heap;
  RtlDestroyHeapOrig: t_rtl_destroy_heap;

const
  HOOKEVENT_ALLOC = 0;
  HOOKEVENT_FREE = 1;
  HOOKEVENT_HEAPALLOC = 2;
  HOOKEVENT_HEAPFREE = 3;
  HOOKEVENT_HEAPDESTROY = 4;

type
  t_alloc_data = record
    handle: qword;
    baseaddress: qword;
    allocationType: dword;
    protect: dword;
    size: dword;
    esp: qword;
  end;

  t_free_data = record
    handle: qword;
    baseaddress: qword;
    size: dword;
    FreeType: dword;
  end;

  t_heap_alloc_data = record
    HeapHandle: qword;
    Flags: DWORD;
    Size: dword;
    esp: qword;
    address: qword;
  end;

  t_heap_free_data = record
    HeapHandle: qword;
    Flags: dword;
    HeapBase: qword;
  end;

  t_heap_destroy_data = record
    HeapHandle: qword;
  end;

  t_hook_event = record
    eventtype: integer;
    case integer of
      HOOKEVENT_ALLOC: (alloc_event: t_alloc_data);
      HOOKEVENT_FREE: (free_event: t_free_data);
      HOOKEVENT_HEAPALLOC: (heap_alloc_event: t_heap_alloc_data);
      HOOKEVENT_HEAPFREE: (heap_free_event: t_heap_free_data);
      HOOKEVENT_HEAPDESTROY: (heap_destroy_event: t_heap_destroy_data);
  end;

var
  HookEventData: t_hook_event;

var
  HasSetupDataEvent: qword;

var
  CEHasHandledItEvent: qword;

var
  CEInitializationFinished: qword;

implementation

var
  alloc_cs: TCriticalSection;

function CeInitializeAllocHook: BOOL; stdcall;
var
  heaphandles: array of thandle;
  size: integer;
  h: THandle;
  i: integer;
  phe: TProcessHeapEntry;
begin

  ResetEvent(CEInitializationFinished);

  h := 0;
  size := GetProcessHeaps(0, h);

  if size > 0 then
  begin
    setlength(heaphandles, size);
    size := GetProcessHeaps(size, heaphandles[0]);

    if size > 0 then
    begin
      for i := 0 to size - 1 do
      begin
        heaplock(heaphandles[i]);
        try
          ZeroMemory(@phe, sizeof(phe));

          while HeapWalk(heaphandles[i], phe) do
          begin
            if phe.wFlags = PROCESS_HEAP_ENTRY_BUSY then
            begin
              alloc_cs.Enter;
              try
                HookEventData.eventtype := HOOKEVENT_HEAPALLOC;
                HookEventData.heap_alloc_event.HeapHandle := heaphandles[i];
                HookEventData.heap_alloc_event.flags := 0;
                HookEventData.heap_alloc_event.size := phe.cbData;
                HookEventData.heap_alloc_event.esp := 0;
                HookEventData.heap_alloc_event.address := qword(phe.lpData);

                SetEvent(HasSetupDataEvent);

                if waitforsingleobject(CEHasHandledItEvent, 5000) <> WAIT_OBJECT_0 then
                  outputdebugstring('CeRtlAllocateHeap:timeout on CEHasHandledItEvent');
              finally
                alloc_cs.Leave;
              end;
            end;
          end;
        finally
          heapunlock(heaphandles[i]);
        end;
      end;
    end;
  end;

  Result := True;
  setevent(CEInitializationFinished);
end;

function CeRtlAllocateHeap(HeapHandle: pointer; Flags: DWORD; size: integer): pointer; stdcall;
var
  stack: dword;
begin
  Result := RtlAllocateHeapOrig(heapHandle, flags, size);

  if Result <> nil then
  begin
    alloc_cs.Enter;

    HookEventData.eventtype := HOOKEVENT_HEAPALLOC;
    HookEventData.heap_alloc_event.HeapHandle := qword(HeapHandle);
    HookEventData.heap_alloc_event.flags := flags;
    HookEventData.heap_alloc_event.size := size;

    HookEventData.heap_alloc_event.address := qword(Result);

    SetEvent(HasSetupDataEvent);

    if waitforsingleobject(CEHasHandledItEvent, 5000) <> WAIT_OBJECT_0 then
      outputdebugstring('CeRtlAllocateHeap:timeout on CEHasHandledItEvent');

    alloc_cs.Leave;
  end;
end;

function CeRtlFreeHeap(HeapHandle: pointer; Flags: DWORD; HeapBase: pointer): BOOL; stdcall;
begin
  Result := RtlFreeHeapOrig(heapHandle, Flags, HeapBase);

  if Result then
  begin
    alloc_cs.Enter;

    HookEventData.eventtype := HOOKEVENT_HEAPFREE;
    HookEventData.heap_free_event.HeapHandle := qword(HeapHandle);
    HookEventData.heap_free_event.Flags := flags;
    HookEventData.heap_free_event.HeapBase := qword(HeapBase);

    SetEvent(HasSetupDataEvent);

    if waitforsingleobject(CEHasHandledItEvent, 5000) <> WAIT_OBJECT_0 then
      outputdebugstring('CeRtlFreeHeap:timeout on CEHasHandledItEvent');

    alloc_cs.Leave;

  end;
end;

function CeRtlDestroyHeap(HeapHandle: pointer): pointer; stdcall;
begin
  Result := RtlDestroyHeapOrig(heaphandle);

  if Result = nil then
  begin
    alloc_cs.Enter;

    HookEventData.eventtype := HOOKEVENT_HEAPDESTROY;
    HookEventData.heap_destroy_event.HeapHandle := qword(HeapHandle);

    SetEvent(HasSetupDataEvent);

    if waitforsingleobject(CEHasHandledItEvent, 5000) <> WAIT_OBJECT_0 then
      outputdebugstring('CeRtlDestroyHeap:timeout on CEHasHandledItEvent');

    alloc_cs.Leave;

  end;
end;

function CeAllocateVirtualMemory(processHandle: THandle; BaseAddress: PPtrUint;
  ZeroBits: DWORD; RegionSize: PDWORD; AllocationType: DWORD; Protect: DWORD): DWORD; stdcall;
var
  stack: dword;
begin

  Result := NtAllocateVirtualMemoryOrig(processHandle, BaseAddress, ZeroBits,
    RegionSize, AllocationType, Protect);

  if Result = 0 then
  begin
    alloc_cs.Enter;

    HookEventData.eventtype := HOOKEVENT_ALLOC;
    HookEventData.alloc_event.handle := processHandle;

    if baseaddress <> nil then
      HookEventData.alloc_event.baseaddress := BaseAddress^
    else
      HookEventData.alloc_event.baseaddress := 0;

    HookEventData.alloc_event.allocationType := AllocationType;
    HookEventData.alloc_event.protect := protect;

    if regionsize <> nil then
      HookEventData.alloc_event.size := regionsize^
    else
      HookEventData.alloc_event.size := 0;

    SetEvent(HasSetupDataEvent);

    if waitforsingleobject(CEHasHandledItEvent, 5000) <> WAIT_OBJECT_0 then
      outputdebugstring('Alloc:timeout on CEHasHandledItEvent');

    alloc_cs.Leave;

  end;
end;

function CeFreeVirtualMemory(processHandle: THandle; BaseAddress: PPtrUint;
  RegionSize: PDWORD; FreeType: DWORD): DWORD; stdcall;
begin
  Result := NtFreeVirtualMemoryOrig(processHandle, BaseAddress, RegionSize, FreeType);

  if Result = 0 then
  begin
    alloc_cs.Enter;

    HookEventData.eventtype := HOOKEVENT_FREE;
    HookEventData.free_event.handle := processHandle;
    if baseaddress <> nil then
      HookEventData.free_event.baseaddress := baseaddress^
    else
      HookEventData.free_event.baseaddress := 0;

    if regionsize <> nil then
      HookEventData.free_event.size := regionSize^
    else
      HookEventData.free_event.size := 0;

    HookEventData.free_event.FreeType := FreeType;

    SetEvent(HasSetupDataEvent);

    if waitforsingleobject(CEHasHandledItEvent, 5000) <> WAIT_OBJECT_0 then
      outputdebugstring('Free:timeout on CEHasHandledItEvent');

    alloc_cs.Leave;

  end;
end;

initialization
  alloc_cs := TCriticalSection.Create;

end.
