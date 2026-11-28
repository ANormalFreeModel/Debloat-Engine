unit CEDebugger;

{$MODE Delphi}

interface

uses {$ifdef darwin}
     macport, macportdefines,
  {$endif}
  {$ifdef windows}
     windows,
  {$endif}
  Classes, LCLIntf, SysUtils, CEFuncProc, Messages, Forms, SyncObjs,
  Dialogs, Controls, Graphics, NewKernelHandler, symbolhandler, StrUtils,
  ComCtrls, Assemblerunit, addressparser, vmxfunctions;

type
  TReadonly = record
    pagebase: uint_ptr;
    pagesize: uint_ptr;
    Address: uint_ptr;
    size: integer;
    originalprotection: dword;
  end;

type
  tThreadEntry = record
    threadHandle: thandle;
    address: uint_ptr;
  end;

type
  Process = record
    ProcessID: dword;
    running: boolean;
  end;

type
  t_dbg_ui_debug_active_process = function(processhandle: THandle): boolean; stdcall;

type
  t_debug_break_process = function(processhandle: THandle): boolean; stdcall;

type
  t_debug_active_process_stop = function(pid: dword): boolean; stdcall;

type
  t_debug_set_process_kill_on_exit = function(KillOnExit: boolean): boolean; stdcall;

type
  t_is_debugger_present = function: boolean; stdcall;

type
  tnt_suspend_process = function(ProcessID: HANDLE): DWORD; stdcall;

type
  tnt_resume_process = function(ProcessID: HANDLE): DWORD; stdcall;

type
  SYSTEM_HANDLE_TABLE_ENTRY_INFO = record
    ProcessId: DWORD;
    object_type_index: UCHAR;
    handle_attributes: UCHAR;
    handle_value: USHORT;
    obj: pointer;
    GrantedAccess: DWORD;
  end;

  SYSTEM_HANDLE_INFORMATION = record
    HandleCount: DWORD;
    list: array [0..0] of SYSTEM_HANDLE_TABLE_ENTRY_INFO;
  end;
  PSYSTEM_HANDLE_INFORMATION = ^SYSTEM_HANDLE_INFORMATION;

  TProcessBasicInformation = record
    ExitStatus: longint;
    PebBaseAddress: Pointer;
    AffinityMask: DWORD;
    BasePriority: longint;
    UniqueProcessId: DWORD;
    inherited_from_unique_process_id: DWORD
  end;

  NTSTATUS = LONG;

  KPRIORITY = LONG;
  KAFFINITY = ULONG_PTR;

  _THREAD_BASIC_INFORMATION = record
    ExitStatus: NTSTATUS;
    TebBaseAddress: pointer;
    ClientId: CLIENT_ID;
    AffinityMask: KAFFINITY;
    Priority: KPRIORITY;
    BasePriority: KPRIORITY;
  end;
  THREAD_BASIC_INFORMATION = _THREAD_BASIC_INFORMATION;
  PTHREAD_BASIC_INFORMATION = ^THREAD_BASIC_INFORMATION;
  TThreadBasicInformation = THREAD_BASIC_INFORMATION;
  PThreadBasicInformation = ^TThreadBasicInformation;

  TProcessInfoClass = (
    ProcessBasicInformation, ProcessQuotaLimits, ProcessIoCounters, ProcessVmCounters, ProcessTimes,
    ProcessBasePriority, ProcessRaisePriority, ProcessDebugPort, ProcessExceptionPort,
    ProcessAccessToken,
    ProcessLdtInformation, ProcessLdtSize, ProcessDefaultHardErrorMode, ProcessIoPortHandlers,
    ProcessPooledUsageAndLimits, ProcessWorkingSetWatch, ProcessUserModeIOPL,
    ProcessEnableAlignmentFaultFixup,
    ProcessPriorityClass, ProcessWx86Information, ProcessHandleCount, ProcessAffinityMask,
    ProcessPriorityBoost,
    ProcessDeviceMap, ProcessSessionInformation, ProcessForegroundInformation, ProcessWow64Information,
    MaxProcessInfoClass);

  _THREADINFOCLASS = (
    ThreadBasicInformation,
    ThreadTimes,
    ThreadPriority,
    ThreadBasePriority,
    ThreadAffinityMask,
    ThreadImpersonationToken,
    ThreadDescriptorTableEntry,
    ThreadEnableAlignmentFaultFixup,
    ThreadEventPair_Reusable,
    ThreadQuerySetWin32StartAddress,
    ThreadZeroTlsCell,
    ThreadPerformanceCount,
    ThreadAmILastThread,
    ThreadIdealProcessor,
    ThreadPriorityBoost,
    ThreadSetTlsArrayAddress,
    ThreadIsIoPending,
    ThreadHideFromDebugger,
    ThreadBreakOnTermination,
    MaxThreadInfoClass);
  THREADINFOCLASS = _THREADINFOCLASS;
  THREAD_INFORMATION_CLASS = THREADINFOCLASS;

  TThreadInfoClass = THREADINFOCLASS;

const
  SystemHandleInformation = 16;

type
  t_nt_query_system_information = function(infoClass: dword; systemInformation: Pointer;
    SystemInformationLength: ULONG; returnLength: PULONG): DWORD; stdcall;

type
  t_nt_query_information_process = function(Handle: THandle; infoClass: TProcessInfoClass;
    processInformation: Pointer; processInformationLength: ULONG;
    returnLength: PULONG): DWORD; stdcall;

type
  t_nt_query_information_thread = function(Handle: THandle; infoClass: TThreadinfoClass;
    ThreadInformation: pointer; processInformationLength: ULONG;
    returnLength: PULONG): DWORD; stdcall;

var
  {$ifdef windows}

    dbg_ui_debug_active_process:t_dbg_ui_debug_active_process;
    DebugBreakProcess:t_debug_break_process;
    DebugActiveProcessStop:t_debug_active_process_stop;
    DebugSetProcessKillOnExit:t_debug_set_process_kill_on_exit;
    IsDebuggerPresent:t_is_debugger_present;
    ntSuspendProcess: tnt_suspend_process;
    ntResumeProcess: tnt_resume_process;

    NtQuerySystemInformation: t_nt_query_system_information;
    NtQueryInformationProcess: t_nt_query_information_process;
    NtQueryInformationThread: t_nt_query_information_thread;
    dbg_break_point_location:ptrUint;

    krn: thandle;
    ntdlllib: thandle;
  {$endif}
  cr_debugging: TCriticalSection;

function startdebuggerifneeded: boolean; overload;
function startdebuggerifneeded(ask: boolean): boolean; overload;
function debug_active_process_stop_prostitute(x: dword): boolean;

implementation

uses debughelper, debuggertypedefinitions, debugeventhandler, MainUnit, frmFloatingPointPanelUnit,
  Memorybrowserformunit, disassembler, frmTracerUnit, foundcodeunit,
  advancedoptionsunit, formChangedAddresses, frmstacktraceunit, frmThreadlistunit,
  formdebugstringsunit, formsettingsunit, processwindowunit, plugin, processhandlerunit, mainunit2;

resourcestring
  rs_please_target_another_process = 'Please target another process';
  rs_you_must_first_open_a_process = 'You must first open a process';
  rs_this_will_attach_the_debugger_of_debloat_engine_to_the_current =
    'This will attach the debugger of ' + strDebloatEngine + ' to the current process.';
  rs_do_not_close_ce = 'If you close ' + strDebloatEngine +
    ' while the game is running, the game will close too. Are you sure you want to do this?';
  rs_continue = 'Continue?';
  rs_debug_error =
    'I couldn''t attach the debugger to this process! You could try to open the process using the processpicker and try that! If that also doesn''t work check if ' + 'you have debugging rights.';

function debug_break_prostitute(x: Thandle): boolean;
begin
  Result := False;
end;

function debug_set_process_kill_on_exit_protitute(x: boolean): boolean;
begin
  Result := False;
end;

function debug_active_process_stop_prostitute(x: dword): boolean;
begin
  Result := False;
end;

function startdebuggerifneeded(ask: boolean): boolean; overload;
var
  mes: string;
  reS: boolean;
  i: integer;
begin
  Result := False;
  if processid = GetCurrentProcessId then
  begin
    if MainThreadID = GetCurrentThreadId then
      MessageDlg(rs_please_target_another_process, mtError, [mbOK], 0);

    exit(False);
  end;

  if processhandle = 0 then
  begin
    if MainThreadID = GetCurrentThreadId then
      MessageDlg(rs_you_must_first_open_a_process, mtError, [mbOK], 0);

    exit(False);
  end;

  if (debuggerthread = nil) then
  begin
    {$ifdef windows}
    if @DebugActiveProcessStop=@debug_active_process_stop_prostitute then
      mes:=rs_this_will_attach_the_debugger_of_debloat_engine_to_the_current+' '+rs_do_not_close_ce
    else
    {$endif}
    mes := rs_this_will_attach_the_debugger_of_debloat_engine_to_the_current + ' ' + rs_continue;

    if ask then
      res := Messagedlg(mes, mtConfirmation, [mbYes, mbNo], 0) = mrYes
    else
      res := True;

    if res then
    begin

      try
        Debuggerthread := t_debuggerthread.my_create2(processid);
      except
        raise e_debugger_attach_exception.Create(rs_debug_error);
      end;

      Result := True;
      exit;
    end
    else
    begin
      Result := False;
      exit;
    end;
  end;
  Result := True;

end;

function startdebuggerifneeded: boolean; overload;
begin
  Result := startdebuggerifneeded(True);
end;

initialization
  {$ifdef windows}
  cr_debugging:=TCriticalSection.Create;

  krn := LoadLibrary('Kernel32.dll');
  if krn <> 0 then
  begin

    @DebugBreakProcess := GetProcAddress(krn, 'DebugBreakProcess');
    @DebugSetProcessKillOnExit :=GetProcAddress(krn,'DebugSetProcessKillOnExit');
    @DebugActiveProcessStop :=GetProcAddress(krn,'DebugActiveProcessStop');
    @IsDebuggerPresent:=GetProcAddress(krn,'IsDebuggerPresent');

    if @DebugBreakProcess=nil then
      @DebugBreakProcess:=@debug_break_prostitute;

    if @DebugSetProcessKillOnExit=nil then
      @DebugSetProcessKillOnExit:=@debug_set_process_kill_on_exit_protitute;

    if @DebugActiveProcessStop=nil then
      @DebugActiveProcessStop:=@debug_active_process_stop_prostitute;

  end;

  ntdlllib:=LoadLibrary('ntdll.dll');
  if ntdlllib<>0 then
  begin
    dbg_ui_debug_active_process:=getprocaddress(ntdlllib,'DbgUiDebugActiveProcess');
    dbg_break_point_location:=ptrUint(getprocaddress(ntdlllib,'DbgBreakPoint'));

    NtQueryInformationProcess:=nil;
    NtQueryInformationProcess:=GetProcAddress(ntdlllib,'NtQueryInformationProcess');

    NtQueryInformationThread:=nil;
    NtQueryInformationThread:=GetProcAddress(ntdlllib,'NtQueryInformationThread');

    NtQuerySystemInformation:=nil;
    NtQuerySystemInformation:=GetProcAddress(ntdlllib,'NtQuerySystemInformation');

    ntsuspendprocess:=nil;
    ntsuspendprocess:=GetProcAddress(ntdlllib,'NtSuspendProcess');
    ntresumeprocess:=GetProcAddress(ntdlllib,'NtResumeProcess');
    freelibrary(ntdlllib);
  end;

  {$endif}

finalization
  if cr_debugging <> nil then
    cr_debugging.Free;

end.
