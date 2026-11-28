unit init;

{$mode DELPHI}

interface

uses
  jwaWindows, Windows, Classes, SysUtils, VEHDebugSharedMem;

var
  ConfigName: array [0..255] of byte;
  fm: thandle;
  veh_shared_mem: pveh_debug_shared_mem;

procedure InitializeVEH;
procedure UnloadVEH;

var
  AddVectoredExceptionHandler: function(FirstHandler: cardinal;
  VectoredHandler: PVECTORED_EXCEPTION_HANDLER): pointer; stdcall;
  RemoveVectoredExceptionHandler: function(VectoredHandlerHandle: PVOID): ULONG; stdcall;
  CreateToolhelp32Snapshot: function(dwFlags, th32ProcessID: DWORD): HANDLE; stdcall;
  Thread32First: function(hSnapshot: HANDLE; var lpte: THREADENTRY32): BOOL; stdcall;
  Thread32Next: function(hSnapshot: HANDLE; var lpte: THREADENTRY32): BOOL; stdcall;

var
  old_exception_handler: pointer = nil;
  vehdebugactive: boolean;

implementation

uses DebugHandler, threadpoll;

procedure emulate_initialize_events;
var
  ep: TEXCEPTIONPOINTERS;
  er: TEXCEPTIONRECORD;

  ths: THandle;
  lpte: TThreadEntry32;
  check: boolean;
  cpid: dword;
  isfirst: boolean;

  bpc: TContext;
begin

  cpid := GetCurrentProcessId;
  ep.ContextRecord := nil;
  ep.ExceptionRecord := @er;
  er.NumberParameters := 0;

  handler_cs.Enter;

  ths := CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
  if ths <> INVALID_HANDLE_VALUE then
  begin
    zeromemory(@lpte, sizeof(lpte));
    lpte.dwSize := sizeof(lpte);

    isfirst := True;
    check := Thread32First(ths, lpte);
    while check do
    begin
      if lpte.th32OwnerProcessID = cpid then
      begin
        if isfirst then
        begin

          er.ExceptionCode := $ce000000;

          internal_handler(@ep, lpte.th32ThreadID);
          isfirst := False;
        end else
        begin

          er.ExceptionCode := $ce000001;
          internal_handler(@ep, lpte.th32ThreadID);
        end;
      end;

      check := Thread32Next(ths, lpte);
    end;

    CloseHandle(ths);
  end;

  er.ExceptionCode := EXCEPTION_BREAKPOINT;
  ep.ContextRecord := @bpc;
  zeromemory(@bpc, sizeof(bpc));
  bpc.
  {$ifdef cpu64}
rip
  {$else}
    eip
  {$endif}
  := $ffffffce;

  Handler(@ep);

  handler_cs.Leave;
end;

procedure InitializeVEH;
var
  k: THandle;
  m: pchar;
begin
  k := LoadLibrary('kernel32.dll');
  AddVectoredExceptionHandler := GetProcAddress(k, 'AddVectoredExceptionHandler');
  RemoveVectoredExceptionHandler := GetProcAddress(k, 'RemoveVectoredExceptionHandler');
  CreateToolhelp32Snapshot := GetProcAddress(k, 'CreateToolhelp32Snapshot');
  Thread32First := GetProcAddress(k, 'Thread32First');
  Thread32Next := GetProcAddress(k, 'Thread32Next');

  UnloadVEH;

  testandfixcs_start;

  OutputDebugString('VEHDebug init');

  testandfixcs_final;

  m := PChar(@ConfigName[0]);
  outputDebugstring(PChar('ConfigName=' + m));

  if fm = 0 then
    fm := OpenFileMapping(FILE_MAP_ALL_ACCESS, False, m);

  OutputDebugString(PChar('fm=' + inttohex(fm, 8)));

  if (fm = 0) then
  begin
    OutputDebugString(PChar('GetLastError=' + IntToStr(getlasterror)));
    exit;
  end;

  veh_shared_mem := MapViewOfFile(fm, FILE_MAP_ALL_ACCESS, 0, 0, 0);
  OutputDebugString(PChar('VEHSharedMem=' + inttohex(ptruint(veh_shared_mem), 8)));

  if veh_shared_mem = nil then
  begin
    OutputDebugString(PChar('GetLastError=' + IntToStr(getlasterror)));
    exit;
  end;

  veh_shared_mem.VEHVersion := $cece0000 + VEHVERSION;

  OutputDebugString(PChar('HasDebugEvent=' + inttohex(veh_shared_mem.has_debug_event, 8)));
  OutputDebugString(PChar('HasHandledDebugEvent=' + inttohex(
    veh_shared_mem.has_handled_debug_event, 8)));

  OutputDebugString(PChar('@HasDebugEvent=' + inttohex(ptruint(@veh_shared_mem.has_debug_event), 8)));
  OutputDebugString(PChar('@HasHandledDebugEvent=' + inttohex(
    ptruint(@veh_shared_mem.has_handled_debug_event), 8)));

  if assigned(AddVectoredExceptionHandler) then
  begin

    OutputDebugString('Testing if it handles normal debug events');
    OutputDebugString('1');
    OutputDebugString('2');
    OutputDebugString('3');

    OutputDebugString('Calling EmulateInitializeEvents');

    handler_lock := GetCurrentThreadId;
    handler_cs.enter;

    OutputDebugString('Registering exception handler');
    vehdebugactive := True;
    if old_exception_handler = nil then
      old_exception_handler := AddVectoredExceptionHandler(1, @Handler);

    if old_exception_handler = nil then
    begin
      vehdebugactive := False;
      handler_cs.leave;
      exit;
    end;

    emulate_initialize_events;

    handler_cs.leave;
    handler_lock := 0;

    OutputDebugString('returned from EmulateInitializeEvents');

    if old_exception_handler <> nil then
      OutPutDebugString(PChar('Created exception handler:' + inttohex(
        ptrUint(old_exception_handler), 8)))
    else
      outputdebugstring('Failed creating exception handler');

  end;

end;

procedure UnloadVEH;
begin
  vehdebugactive := False;
end;

end.
