unit DebuggerInterface;

{$mode delphi}

interface

uses
  Classes, SysUtils{$ifdef windows},windows{$endif}{$ifndef STANDALONEDEBUG}, NewKernelHandler, debuggertypedefinitions{$endif}{$ifdef darwin}, macport, macportdefines{$endif};

type
  t_debugger_capabilities = (dbc_hardware_breakpoint, dbc_software_breakpoint,
    dbc_exception_breakpoint, dbc_deengvm_breakpoint, dbc_break_on_entry,
    dbc_can_use_int1_based_breakpoints, dbc_deals_with_breakpoints_internally);
  t_debugger_capabilities_set = set of t_debugger_capabilities;

  t_debugger_interface = class
  private
    status: string;
    statusmrew: TMultiReadExclusiveWriteSynchronizer;
    function get_current_debuggger_attach_status: string;
    procedure set_current_debugger_attach_status(newstatus: string);
  protected
    fwatchpoints_trigger_after_execution: boolean;
    fmax_instruction_breakpoint_count: integer;
    fmax_watchpoint_breakpoint_count: integer;
    fmax_shared_breakpoint_count: integer;

    f_debugger_capabilities: t_debugger_capabilities_set;
    f_error_string: string;
    no_break_list: array of thandle;
  public
    Name: string;

    constructor Create;
    destructor Destroy; override;

    function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
      virtual; abstract;
    function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD;
      dwContinueStatus: DWORD): BOOL; virtual; abstract;
    function SetThreadContext(hThread: THandle; const lpContext: TContext;
      is_frozen_thread: boolean = False): BOOL; overload; virtual;
    function SetThreadContext(hThread: THandle; lpContext: pointer;
      is_frozen_thread: boolean = False): BOOL; overload; virtual;
    {$ifndef STANDALONEDEBUG}
    function set_thread_context_arm(hThread: THandle; const lpContext: TARMCONTEXT;
      is_frozen_thread: boolean = False): BOOL; virtual;
    function set_thread_context_arm64(hThread: THandle; const lpContext: TARM64CONTEXT;
      is_frozen_thread: boolean = False): BOOL; virtual;
    {$endif}
    function GetThreadContext(hThread: THandle; var lpContext: TContext;
      is_frozen_thread: boolean = False): BOOL; overload; virtual;
    function GetThreadContext(hThread: THandle; lpContext: pointer;
      is_frozen_thread: boolean = False): BOOL; overload; virtual;
    {$ifndef STANDALONEDEBUG}
    function get_thread_context_arm(hThread: THandle; var lpContext: TARMCONTEXT;
      is_frozen_thread: boolean = False): BOOL; virtual;
    function get_thread_context_arm64(hThread: THandle; var lpContext: TARM64CONTEXT;
      is_frozen_thread: boolean = False): BOOL; virtual;
    {$endif}
    function DebugActiveProcess(dwProcessId: DWORD): BOOL; virtual; abstract;
    function DebugActiveProcessStop(dwProcessID: DWORD): BOOL; virtual;
    function get_last_branch_records(lbr: pointer): integer; virtual;
    function is_injected_event: boolean; virtual;
    function uses_debug_registers: boolean; virtual;

    function in_no_break_list(threadid: integer): boolean; virtual;
    procedure add_to_no_break_list(threadid: integer); virtual;
    procedure remove_from_no_break_list(threadid: integer); virtual;

    function can_use_ipt: boolean; virtual;
    function can_report_exact_debug_register_trigger: boolean; virtual;
    function needs_to_attach: boolean; virtual;
    function controls_the_thread_list: boolean; virtual;

    property debugger_capabilities: t_debugger_capabilities_set read f_debugger_capabilities;
    property errorstring: string read f_error_string;

    property max_instruction_breakpoint_count: integer read fmax_instruction_breakpoint_count;
    property max_watchpoint_breakpoint_count: integer read fmax_watchpoint_breakpoint_count;
    property max_shared_breakpoint_count: integer read fmax_shared_breakpoint_count;
    property watchpoints_trigger_after_execution: boolean
      read fwatchpoints_trigger_after_execution;

    property debugger_attach_status: string read get_current_debuggger_attach_status
      write set_current_debugger_attach_status;
  end;

  t_kernel_debug_interface = class(t_debugger_interface);

const
  DBG_CONTINUE_SINGLESTEP = $00010003;
  DBG_CONTINUE_SINGLESTEP_UNHANDLED = $00010004;

implementation

function t_debugger_interface.get_current_debuggger_attach_status: string;
begin
  if statusmrew <> nil then
  begin
    statusmrew.Beginread;
    Result := status;
    statusmrew.Endread;
  end;
end;

procedure t_debugger_interface.set_current_debugger_attach_status(newstatus: string);
begin
  if statusmrew <> nil then
  begin
    statusmrew.Beginwrite;
    status := newstatus;
    statusmrew.Endwrite;
  end;
end;

function t_debugger_interface.SetThreadContext(hThread: THandle; const lpContext: TContext;
  is_frozen_thread: boolean = False): BOOL;
begin
  Result := False;
end;

function t_debugger_interface.SetThreadContext(hThread: THandle; lpContext: pointer;
  is_frozen_thread: boolean = False): BOOL;
begin
  Result := SetThreadContext(hThread, PContext(lpContext)^, is_frozen_thread);
end;

{$ifndef STANDALONEDEBUG}
function t_debugger_interface.set_thread_context_arm(hThread: THandle;
  const lpContext: TARMCONTEXT; is_frozen_thread: boolean = False): BOOL;
begin
  Result := False;
end;

function t_debugger_interface.set_thread_context_arm64(hThread: THandle;
  const lpContext: TARM64CONTEXT; is_frozen_thread: boolean = False): BOOL;
begin
  Result := False;
end;

function t_debugger_interface.get_thread_context_arm(hThread: THandle;
  var lpContext: TARMCONTEXT; is_frozen_thread: boolean = False): BOOL;
begin
  Result := False;
end;

function t_debugger_interface.get_thread_context_arm64(hThread: THandle;
  var lpContext: TARM64CONTEXT; is_frozen_thread: boolean = False): BOOL;
begin
  Result := False;
end;
{$endif}

function t_debugger_interface.GetThreadContext(hThread: THandle;
  var lpContext: TContext; is_frozen_thread: boolean = False): BOOL;
begin
  Result := False;
end;

function t_debugger_interface.GetThreadContext(hThread: THandle; lpContext: pointer;
  is_frozen_thread: boolean = False): BOOL;
begin
  Result := GetThreadContext(hthread, PContext(lpContext)^, is_frozen_thread);
end;

function t_debugger_interface.DebugActiveProcessStop(dwProcessID: DWORD): BOOL;
begin

  Result := True;
end;

function t_debugger_interface.get_last_branch_records(lbr: pointer): integer;
begin

  Result := -1;
end;

function t_debugger_interface.is_injected_event: boolean;
begin
  Result := False;
end;

function t_debugger_interface.in_no_break_list(threadid: integer): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to length(no_break_list) - 1 do
    if no_break_list[i] = threadid then
    begin
      Result := True;
      exit;
    end;
end;

procedure t_debugger_interface.add_to_no_break_list(threadid: integer);
begin
  if in_no_break_list(threadid) then exit;

  setlength(no_break_list, length(no_break_list) + 1);
  no_break_list[length(no_break_list) - 1] := threadid;
end;

procedure t_debugger_interface.remove_from_no_break_list(threadid: integer);
var
  i, j: integer;
begin
  for i := 0 to length(no_break_list) - 1 do
  begin
    if no_break_list[i] = threadid then
    begin
      for j := i to length(no_break_list) - 2 do
        no_break_list[j] := no_break_list[j + 1];

      setlength(no_break_list, length(no_break_list) - 1);
    end;
  end;
end;

function t_debugger_interface.can_use_ipt: boolean;
begin
  Result := False;
end;

function t_debugger_interface.can_report_exact_debug_register_trigger: boolean;
begin
  Result := True;
end;

function t_debugger_interface.needs_to_attach: boolean;
begin
  Result := True;
end;

function t_debugger_interface.controls_the_thread_list: boolean;
begin
  Result := True;
end;

function t_debugger_interface.uses_debug_registers: boolean;
begin
  Result := True;
end;

constructor t_debugger_interface.Create;
begin
  fwatchpoints_trigger_after_execution := True;
  f_debugger_capabilities := [dbc_can_use_int1_based_breakpoints];

  status := 'Before attach';

  statusmrew := TMultiReadExclusiveWriteSynchronizer.Create;
end;

destructor t_debugger_interface.Destroy;
begin
  FreeAndNil(statusmrew);
end;

end.
