unit DebugHandler;

{$mode delphi}

interface

uses
  Windows, Classes, SysUtils, syncobjs, extcont;

function Handler(ExceptionInfo: PEXCEPTION_POINTERS): LONG; stdcall;
function internal_handler(ExceptionInfo: PEXCEPTION_POINTERS; threadid: dword): LONG;
procedure testandfixcs_start;
procedure testandfixcs_final;

var
  handler_cs: TCRITICALSECTION;
  handler_lock: dword;

implementation

uses init;

var
  emergency: THandle;

procedure testandfixcs_start;
begin
  if emergency = 0 then
    OutputDebugString('emergency event not created');

  setevent(emergency);
end;

procedure testandfixcs_final;
begin
  handler_cs.enter;
  handler_cs.leave;
  resetevent(emergency);
end;

function internal_handler(ExceptionInfo: PEXCEPTION_POINTERS; threadid: dword): LONG;
var
  i: integer;
  eventhandles: array [0..1] of THandle;
  wr: dword;
  contextsize: integer = 0;
  heartbeat: DWORD;
begin
  Result := EXCEPTION_CONTINUE_SEARCH;

  if not vehdebugactive then exit(EXCEPTION_CONTINUE_SEARCH);

  while (handler_lock <> 0) and (handler_lock <> GetCurrentThreadId) do sleep(50);

  handler_cs.enter;

  {$ifdef cpu64}
  veh_shared_mem^.Exception64.ExceptionCode:=ExceptionInfo.ExceptionRecord.ExceptionCode;
  veh_shared_mem^.Exception64.ExceptionFlags:=ExceptionInfo.ExceptionRecord.ExceptionFlags;
  veh_shared_mem^.Exception64.ExceptionRecord:=DWORD64(ExceptionInfo.ExceptionRecord.ExceptionRecord);
  veh_shared_mem^.Exception64.NumberParameters:=ExceptionInfo.ExceptionRecord.NumberParameters;
  for i:=0 to ExceptionInfo.ExceptionRecord.NumberParameters-1 do
    veh_shared_mem^.Exception64.ExceptionInformation[i]:=ExceptionInfo.ExceptionRecord.ExceptionInformation[i];
  {$else}
  veh_shared_mem^.Exception32.ExceptionCode := ExceptionInfo.ExceptionRecord.ExceptionCode;
  veh_shared_mem^.Exception32.ExceptionFlags := ExceptionInfo.ExceptionRecord.ExceptionFlags;
  veh_shared_mem^.Exception32.ExceptionRecord :=
    DWORD(ExceptionInfo.ExceptionRecord.ExceptionRecord);
  veh_shared_mem^.Exception32.NumberParameters := ExceptionInfo.ExceptionRecord.NumberParameters;
  for i := 0 to ExceptionInfo.ExceptionRecord.NumberParameters - 1 do
    veh_shared_mem^.Exception32.ExceptionInformation[i] :=
      ExceptionInfo.ExceptionRecord.ExceptionInformation[i];
  {$endif}

  if ExceptionInfo.ContextRecord <> nil then
  begin
    contextsize := sizeof(TContext);
    {$ifdef cpu32}

      if (ExceptionInfo.ContextRecord.ContextFlags and CONTEXT_EXTENDED)=CONTEXT_EXTENDED then
        contextsize:=sizeof(te_context);
    {$endif}

    CopyMemory(@veh_shared_mem^.CurrentContext[0], ExceptionInfo.ContextRecord, contextsize);
  end
  else
    zeromemory(@veh_shared_mem^.CurrentContext[0], sizeof(te_context));

  veh_shared_mem^.ProcessID := GetCurrentProcessId;
  veh_shared_mem^.ThreadID := threadid;

  if SetEvent(veh_shared_mem^.has_debug_event) then
  begin
    eventhandles[0] := veh_shared_mem^.has_handled_debug_event;
    eventhandles[1] := emergency;

    heartbeat := veh_shared_mem^.HeartBeat;
    repeat
      wr := WaitForMultipleObjects(2, @eventhandles, False, 5000);
      if wr = WAIT_TIMEOUT then
      begin
        if heartbeat = veh_shared_mem^.HeartBeat then
        begin

          {$ifndef SKIPCEHEARTBEAT}

          UnloadVEH;

          ResetEvent(veh_shared_mem^.has_debug_event);
          Result := EXCEPTION_CONTINUE_SEARCH;
          handler_cs.Leave;

          OutputDebugString('VEH debug terminated because the heartbeat stopped');

          exit;
          {$endif}
        end;
      end;
    until wr <> WAIT_TIMEOUT;

    i := wr - WAIT_OBJECT_0;
    if i = 0 then
    begin
      if ExceptionInfo.ContextRecord <> nil then
      begin
        CopyMemory(ExceptionInfo.ContextRecord, @veh_shared_mem^.CurrentContext[0], contextsize);

        if veh_shared_mem^.ContinueMethod = DBG_CONTINUE then
        begin
          PContext(@veh_shared_mem^.CurrentContext[0])^.ContextFlags := CONTEXT_DEBUG_REGISTERS;
          SetThreadContext(GetCurrentThread, PContext(@veh_shared_mem^.CurrentContext[0])^);
        end;

      end;
    end
    else
    begin
      MessageBox(0, 'WaitForMultipleObjects failed', 'VEH Debug Error', MB_OK);
      Result := EXCEPTION_CONTINUE_EXECUTION;
      handler_cs.Leave;
      exit;
    end;

    if veh_shared_mem^.ContinueMethod = DBG_CONTINUE then
      Result := EXCEPTION_CONTINUE_EXECUTION
    else
      Result := EXCEPTION_CONTINUE_SEARCH;

  end;

  handler_cs.Leave;

end;

function Handler(ExceptionInfo: PEXCEPTION_POINTERS): LONG; stdcall;
const
  STATUS_WX86_SINGLE_STEP = $4000001E;
var
  i: integer;
  tid: dword;
begin

  tid := GetCurrentThreadId;
  for i := 0 to veh_shared_mem^.no_break_list_size - 1 do
  begin

    if veh_shared_mem^.no_break_list[i] = tid then
    begin
      if (ExceptionInfo.ExceptionRecord.ExceptionCode = EXCEPTION_SINGLE_STEP) or
        (ExceptionInfo.ExceptionRecord.ExceptionCode = STATUS_WX86_SINGLE_STEP) then
      begin
        ExceptionInfo.ContextRecord^.EFlags := ExceptionInfo.ContextRecord^.EFlags or $10000;
        Result := EXCEPTION_CONTINUE_EXECUTION;
        exit;
      end
      else
        break;
    end;
  end;

  Result := internal_handler(ExceptionInfo, getCurrentThreadID);
end;

initialization
  handler_cs := TCriticalSection.Create;
  emergency := CreateEvent(nil, True, False, '');

finalization
  if handler_cs <> nil then
    handler_cs.Free;

end.
