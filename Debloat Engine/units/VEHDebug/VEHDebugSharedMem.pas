unit VEHDebugSharedMem;

{$mode delphi}

interface

{$IFDEF windows}
uses
  windows, Classes, SysUtils;

const
  TPOLL_TCREATEREALCONTEXT=$00000001;
  VEHVERSION=4;

type tveh_debug_shared_mem=packed record
  CurrentContext: array [0..8191] of byte;

  has_debug_event: QWORD;
  has_handled_debug_event: QWORD;
  ContinueMethod: QWORD;
  ProcessID: DWORD;
  ThreadID: DWORD;
  thread_watch_method: QWORD;
  thread_watch_method_config: QWORD;
  VEHVersion: DWORD;
  HeartBeat: DWORD;

  no_break_list_size: QWORD;
  no_break_list: array [0..63] of QWORD;

  case integer of
    1: (Exception32: EXCEPTION_RECORD32);
    2: (Exception64: EXCEPTION_RECORD64);

end;
type pveh_debug_shared_mem=^tveh_debug_shared_mem;
{$ENDIF}

implementation

end.
