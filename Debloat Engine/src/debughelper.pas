unit DebugHelper;

{$mode DELPHI}

interface

uses
  {$ifdef darwin}
  macport, macexceptiondebuggerinterface, LCLIntf,LCLType,
  {$endif}
  {$ifdef windows}
  Windows,  WindowsDebugger, VEHDebugger, anormalusermodedebuggerinterface,
  {$endif}
  Classes, SysUtils, Controls, Forms, syncobjs, guisafecriticalsection, Dialogs,
  foundcodeunit, debugeventhandler, CEFuncProc, newkernelhandler, ComCtrls,
  debuggertypedefinitions, formChangedAddresses, frmTracerUnit,
  DebuggerInterfaceAPIWrapper, DebuggerInterface, symbolhandler,
  fgl, disassembler, NetworkDebuggerInterface, Clipbrd, commonTypeDefs,
  BreakpointTypeDef, iptnative{$ifdef darwin},  macportdefines{$endif};

  {$warn 4056 off}

type

  e_debugger_attach_exception = class(Exception);

  t_debuggerthread = class(TThread)
  private
    eventhandler: t_debug_event_handler;
    ThreadList: TList;
    breakpoint_list: TList;

    debugger_cs: t_gui_safe_critical_section;

    on_attach_event: Tevent;
    on_continue_event: TEvent;

    handle_breakpoints: boolean;
    hide_debugger: boolean;
    can_use_debug_regs: boolean;

    createProcess: boolean;

    f_needs_to_set_entry_point_breakpoint: boolean;
    filename, parameters: string;

    fcurrentThread: t_debug_thread_handler;
    hasfetchediptlog: boolean;

    global_debug: boolean;

    fRunning: boolean;

    resume_process_when_idle_counter: dword;

    has_set_dep_policy: boolean;

    neverstarted: boolean;
    pid: THandle;

    gui_object_to_free: TObject;

    {$ifdef windows}
    fetchediptlog: boolean;

    fulliptlog: PIPT_TRACE_DATA;
    fulliptlogsize: dword;
    {$endif}

    launchanyhow: boolean;
    {$ifdef windows}
    usesipt: boolean;
    {$endif}
    errormessage: string;
    procedure sync_free_gui_object;
    procedure vmware_running_ask_launch;

    procedure deengvm_stepping_lost(Sender: TObject);
    function get_debug_thread_hander_from_thread_id(tid: dword): t_debug_thread_handler;

    procedure get_breakpoint_list(address: uint_ptr; size: integer;
      var bplist: t_breakpoint_split_array);
    procedure default_constructorcode;
    procedure lock_settings;
    procedure wait_till_attached_or_error;
    procedure set_current_thread(x: t_debug_thread_handler);
    function getCurrentThread: t_debug_thread_handler;
    procedure find_code_by_bp(address: uint_ptr; size: integer; bpt: t_breakpoint_trigger;
      breakpoint_method: t_breakpoint_method); overload;
    procedure find_code_by_bp(address: uint_ptr; size: integer; bpt: t_breakpoint_trigger);
      overload;

    function AddBreakpoint(owner: PBreakpoint; address: uint_ptr; size: integer;
      bpt: t_breakpoint_trigger; bpm: t_breakpoint_method; bpa: t_break_point_action;
      debug_register: integer = -1; found_code_dialog: t_found_code_dialog = nil;
      threadID: dword = 0; frm_changed_addresses: tfrm_changed_addresses = nil;
      frm_tracer: tfrm_tracer = nil; tcount: integer = 0; changereg: pointer = nil;
      OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;

    function adjust_access_rights_with_active_breakpoints(ar: t_access_rights;
      base: ptruint; size: integer): t_access_rights;
    function get_best_protection_for_exception_breakpoint(breakpoint_trigger: t_breakpoint_trigger;
      base: ptruint; size: integer): t_access_rights;
    function get_original_protect_for_exception_breakpoint(base: ptruint;
      size: integer): t_access_rights;
    procedure set_dep_policy;
  public
    initial_breakpoint_triggered: boolean;
    temporary_disabled_exception_breakpoints: TList;

    execlocation: integer;
    guiupdate: boolean;

    procedure cleanup_deleted_breakpoints(Idle: boolean = True; timeoutonly: boolean = True);

    function SetBreakpoint(breakpoint: PBreakpoint;
      update_for_one_thread: t_debug_thread_handler = nil): boolean;
    procedure unset_breakpoint(breakpoint: PBreakpoint; specific_context: PContext = nil;
      threadid: integer = -1);

    procedure lock_debugger;
    procedure unlock_debugger;

    function lock_threadlist: TList;
    procedure unlock_threadlist;

    procedure lock_bp_list;
    procedure unlock_bp_list;

    procedure updatebplist(lv: TListview; showshadow: boolean);
    procedure setbreakpointcondition(bp: PBreakpoint; easymode: boolean; script: string);
    function getbreakpointcondition(bp: PBreakpoint; var easymode: boolean): pchar;

    procedure get_breakpoint_addresses(var AddressList: TAddressArray);
    function is_breakpoint(address: uint_ptr; address2: uint_ptr = 0;
      includeinactive: boolean = False): PBreakpoint;
    function code_finder_stop(code_finder: t_found_code_dialog): boolean;
    function set_change_reg_breakpoint(regmod: p_register_modification_bp): PBreakpoint;
    function set_change_reg_breakpoint_ex(regmod: p_register_modification_bp_ex): PBreakpoint;
    procedure set_break_and_trace_breakpoint(frm_tracer: tfrm_tracer;
      address: ptrUint; breakpoint_trigger: t_breakpoint_trigger;
      breakpoint_method: t_breakpoint_method; bpsize: integer; Count: integer;
      startcondition: string = ''; stopcondition: string = ''; stepover: boolean = False;
      stepoverrep: boolean = False; nosystem: boolean = False; stay_inside_module: boolean = False);
    function stop_break_and_trace(frm_tracer: tfrm_tracer): boolean;
    function find_what_code_accesses(address: uint_ptr;
      found_code_dialog: t_found_code_dialog = nil): tfrm_changed_addresses;
    function find_what_code_accesses_stop(frm_changed_addresses: tfrm_changed_addresses): boolean;
    procedure find_what_accesses(address: uint_ptr; size: integer;
      breakpoint_method: t_breakpoint_method); overload;
    procedure find_what_accesses(address: uint_ptr; size: integer); overload;
    procedure find_what_writes(address: uint_ptr; size: integer;
      breakpoint_method: t_breakpoint_method); overload;
    procedure find_what_writes(address: uint_ptr; size: integer); overload;
    function set_on_write_breakpoint(address: ptrUint; size: integer;
      bpm: t_breakpoint_method; tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
      overload;
    function set_on_write_breakpoint(address: ptrUint; size: integer;
      tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint; overload;
    function set_on_access_breakpoint(address: ptrUint; size: integer;
      bpm: t_breakpoint_method; tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
      overload;
    function set_on_access_breakpoint(address: ptrUint; size: integer;
      tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint; overload;
    function set_on_execute_breakpoint(address: ptrUint; bpm: t_breakpoint_method;
      askforsoftwarebp: boolean = False; tid: dword = 0;
      OnBreakpoint: t_breakpoint_event = nil): PBreakpoint; overload;
    function set_on_execute_breakpoint(address: ptrUint; askforsoftwarebp: boolean = False;
      tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint; overload;
    function toggle_on_execute_breakpoint(address: ptrUint;
      breakpoint_method: t_breakpoint_method; tid: dword = 0): PBreakpoint;

    procedure update_debug_register_breakpoints_for_thread(t: t_debug_thread_handler);
    procedure remove_breakpoint(breakpoint: PBreakpoint);
    function get_usable_debug_register(breakpoint_trigger: t_breakpoint_trigger): integer;
    function get_max_breakpoint_count_for_this_type(breakpoint_trigger:
      t_breakpoint_trigger): integer;
    function do_breakpoint_triggers_use_same_debug_register_kind(bpt1: t_breakpoint_trigger;
      bpt2: t_breakpoint_trigger): boolean;

    procedure continue_debugging(continue_option: t_continue_option;
      runtill_address: ptrUint = 0; handled: boolean = True);

    procedure set_entry_point_breakpoint;

    constructor my_create2(filename: string; parameters: string;
      breakonentry: boolean = True); overload;
    constructor my_create2(processID: THandle); overload;
    destructor Destroy; override;

    function is_waiting_to_continue: boolean;

    function getrealbyte(address: ptrUint): byte;

    procedure start_branch_mapper(tidlist: TList = nil);
    procedure stop_branch_mapper;

    {$ifdef windows}
    function init_intel_pt_tracing: boolean;
    procedure stop_intel_pt_tracing;

    function get_last_ipt(var log: pointer; var size: integer): boolean;
    {$else}
    procedure showerror;
    {$endif}
    property CurrentThread: t_debug_thread_handler read getCurrentThread write set_current_thread;
    property needs_to_set_entry_point_breakpoint: boolean
      read f_needs_to_set_entry_point_breakpoint;
    property running: boolean read fRunning;

    property uses_global_debug: boolean read global_debug;
    {$ifdef windows}
    property using_ipt: boolean read usesipt;
    {$endif}

    procedure Terminate;
    procedure Execute; override;
  end;

var
  debuggerthread: t_debuggerthread = nil;

  prevent_debugger_detection: boolean = False;
  prefered_breakpoint_method: t_breakpoint_method;
  bp_override: boolean = True;

resourcestring
  rs_the_following_opcodes_accessed = 'The following opcodes accessed %s';
  rs_the_following_opcodes_write_to = 'The following opcodes write to %s';
  rs_the_following_addresses_execute = 'The following codes execute %s';

implementation

uses CEDebugger, formsettingsunit, FormDebugStringsUnit,
  frmBreakpointlistunit, plugin, memorybrowserformunit, autoassembler,
  pluginexports, networkInterfaceApi, ProcessHandlerUnit, Globals, LuaCaller,
  vmxfunctions, LuaHandler, frmDebuggerAttachTimeoutUnit, DEENGVMDebuggerInterface,
  symbolhandlerstructs, contexthandler, GDBServerDebuggerInterface,
  gdbserverconnectdialog, LazLogger;

resourcestring
  rs_debugger_crash = 'Debugger Crash';
  rs_create_process_failed = 'CreateProcess failed:%s';

  rs_only_the_debugger_thread_is_allowed_to_set_the_current_thread =
    'Only the debugger ' + 'thread is allowed to set the current thread';
  rs_unreadable_address = 'Unreadable address';
  rs_debugger_interface_does_not_support_software_breakpoints =
    'Debugger interface %s' + ' does not support software breakpoints';
  rs_debugger_interface_does_not_support_deengvm_breakpoints =
    'Debugger interface %s' + ' does not support DEENGVM breakpoints';
  rs_add_breakpoint_an_invalid_debug_register_is_used =
    'AddBreakpoint: An invalid ' + 'debug register is used';
  rs_all4_debug_registers_are_currently_used_up_free_one_and_try_a =
    'All debug ' + 'registers are currently used up. Free one and try again';

  rs_all_debug_registers_are_used_up_do_you_want_to_use_a_software_bp =
    'All debug ' + 'registers are used up. Do you want to use a software breakpoint?';
  rs_all_debug_registers_are_used_up = 'All debug registers are used up';
  rs_yes = 'Yes';
  rs_no = 'No';
  rs_out_of_hw_breakpoints = 'All debug registers are used up and this debugger '
    + 'interface does not support software Breakpoints. Remove some and try ' + 'again';
  rs_unreadable_memory_unable_to_set_software_breakpoint =
    'Unreadable memory. ' + 'Unable to set software breakpoint';
  rs_debugger_failed_to_attach = 'Debugger failed to attach';
  rs_this_debugger_interface_doesn_t_support_break_on_entry_yet =
    'This debugger ' + 'interface :''%s'' doesn''t support Break On Entry yet';
  rs_last_location = ' (Last location:';
  rs_called_from_main_thread = 'Called from main thread';
  rs_called_from_debugger_thread = 'Called from debugger thread';
  rs_called_from_an_unexpected_thread = 'Called from an unexpected thread';
  rs_debuggerthread_is_at_point = 'debuggerthread is at point ';
  rs_breakpoint_error = 'Breakpoint error:';
  rs_no_form = 'No form';
  rs_debugger_attach_timeout = 'Debugger attach timeout';
  rs_the_debugger_attach_has_timed_out =
    'The debugger attach is taking a while. This is normal when there are many symbols or the system is slow so please be patient. But if you don''t have the time to wait or the program has crashes to desktop, then you can cancel this wait. Beware though that you may have to restart the target process if you do wish to debug anyhow.'#13#10'Do you wish to wait longer?';
  rs_no_execute_page_exceptions_for_you =
    'Execute page exception breakpoints are ' + 'not possible on your system';
  rs_failure_getting_dep_information =
    'Failure getting DEP information for this ' + 'process. No Execute Breakpoint support';
  rs_cant_enable_dep = 'Data execution prevention is not enabled in this process '
    + 'and can not be enabled';
  rs_ask_to_enable_nx = 'For execute page exceptions the target process must '
    + 'support No-Execute page support. Currently this process doesn''t have '
    + 'this enabled, but if you think the process itself does support it you '
    + 'can enable it.'#13#10'Do you wish to enable No-Execute support for this process?';
  rs_process_sucks_no_dep_support =
    'Ooops, looks like the process does not support' + ' No Execute';
  rs_failed_dep_permanently = 'Failed enabling No Execute AND blocked it from '
    + 'every changing. Fuck';
  rs_failed_dep = 'Failed enabling No Execute';
  rs_dep_setting_timeout = 'Timeout while trying to set DEP policy. Continue with'
    + ' the breakpoint?';
  rs_debugger_attach_aborted = 'Debugger attach aborted';
  rs_vm_ware_is_running_iptbad =
    'VMWare seems to be running. It''s known that some' +
    ' versions of vmware will cause a BSOD in combination with intel IPT. Do '
    + 'you still want to use intel IPT?';

{$ifndef windows}
procedure t_debuggerthread.showerror;
begin
  ShowMessage(errormessage);
end;
{$endif}

procedure t_debuggerthread.Execute;
var
  debugEvent: _Debug_EVENT;
  debugging: boolean;
  currentprocesid: dword;
  continue_status: dword;
  {$ifdef windows}
  startupinfo: windows.STARTUPINFO;
  processinfo: windows.PROCESS_INFORMATION;
  {$endif}
  dwCreationFlags: dword;
  error: integer;

  code, Data: ptrUint;
  s: TStringList;
  allocs: tce_alloc_array;
  has_set_attached: boolean;
begin
  self.NameThreadForDebugging('Debugger thread', GetCurrentThreadId);

  if terminated then exit;

  execlocation := 0;

  try
    try
      currentprocesid := 0;
      {$ifdef windows}
      DebugSetProcessKillOnExit(False);
      {$endif}

      if createprocess then
      begin
        {$ifdef windows}
        dwCreationFlags:=DEBUG_PROCESS or DEBUG_ONLY_THIS_PROCESS;

        zeromemory(@startupinfo,sizeof(startupinfo));
        zeromemory(@processinfo,sizeof(processinfo));

        GetStartupInfo(@startupinfo);

        if not windows.CreateProcess(
          pchar(filename),
          pchar('"'+filename+'" '+parameters),
          nil,
          nil,
          false,
          dwCreationFlags,
          nil,
          pchar(extractfilepath(filename)),
          @startupinfo,
          @processinfo
) then
        begin
          error:=getlasterror;
          MessageBox(0, pchar(Format(utf8toansi(rs_create_process_failed), [inttostr(error)])
), pchar(utf8toansi(rs_debugger_crash)), MB_ICONERROR or mb_ok);
          exit;
        end;

        processhandler.processid:=processinfo.dwProcessId;
        Open_Process;
        symhandler.reinitialize(true);

        closehandle(processinfo.hProcess);
        {$else}
        raise Exception.Create('Process creation with debugger is not yet supported');
        {$endif}

      end else
      begin
        f_needs_to_set_entry_point_breakpoint := False;
        if not DebugActiveProcess(pid) then
        begin
          OutputDebugString('DebugActiveProcess failed');
          exit;
        end;
      end;

      currentprocesid := processid;

      debugging := True;

      {$IFDEF WINDOWS}
      if system_supports_intel_pt and useintelptfordebug then
        init_intel_pt_tracing;
      {$ENDIF}

      has_set_attached := False;
      while (not terminated) and debugging do
      begin

        execlocation := 1;

        if (not current_debugger_interface.needs_to_attach) and (not has_set_attached) then
        begin
          on_attach_event.SetEvent;
          has_set_attached := True;
        end;
        {$IFDEF WINDOWS}
        fetchediptlog:=false;
        {$ENDIF}

        if WaitForDebugEvent(debugEvent, 100) then
        begin
          continue_status := DBG_CONTINUE;
          execlocation := 2;

          if (pluginhandler <> nil) and (pluginhandler.handledebuggerplugins(@debugEvent) = 1) then
            continue;

          debugging := eventhandler.HandleDebugEvent(debugEvent, continue_status);

          if debugging then
          begin
            execlocation := 4;
            if continue_status = DBG_EXCEPTION_NOT_HANDLED then
              cleanup_deleted_breakpoints(True, True);

            ContinueDebugEvent(debugEvent.dwProcessId, debugevent.dwThreadId, continue_status);
          end;

          if waitafterguiupdate and guiupdate then
          begin
            guiupdate := False;
            sleep(1);
          end;
        end
        else
        begin

          execlocation := 5;
          cleanup_deleted_breakpoints;
        end;

      end;

    except
      on e: Exception do
      begin
        errormessage := utf8toansi(rs_debugger_crash) + ':' + e.message + rs_last_location +
          IntToStr(execlocation) + ')';
        if cedebugsymbolspresent then
        begin
          DebugLn('-----------------');
          DebugLn(errormessage);
          lazlogger.DumpExceptionBackTrace;

          errormessage := errormessage + #13#10'Please send the cedebug.txt file to Dark Byte. Thanks';
        end;

        {$ifdef windows}
        messagebox(0, pchar(errormessage), '', 0);
        {$else}
        errormessage := utf8toansi(rs_debugger_crash) + ':' + e.message + rs_last_location +
          IntToStr(execlocation) + ')';
        synchronize(showerror);
        {$endif}
      end;
    end;

  finally
    outputdebugstring('End of debugger');

    {$IFDEF WINDOWS}
    if usesipt then
      stop_process_ipt_tracing(processhandle);
    {$ENDIF}

    if currentprocesid <> 0 then
    begin
      outputdebugstring('calling DebugActiveProcessStop');
      debuggerinterfaceAPIWrapper.DebugActiveProcessStop(currentprocesid);
    end
    else
      outputdebugstring('currentprocesid==0');

    terminate;
    on_attach_event.SetEvent;
  end;

end;

procedure t_debuggerthread.terminate;
var
  i: integer;
begin

  for i := 0 to breakpoint_list.Count - 1 do
    remove_breakpoint(PBreakpoint(breakpoint_list[i]));

  continue_debugging(co_run);

  fRunning := False;
  inherited terminate;

end;

procedure t_debuggerthread.cleanup_deleted_breakpoints(Idle: boolean = True;
  timeoutonly: boolean = True);
var
  i, j: integer;
  bp: PBreakpoint;
  deleted: boolean;
  updated: boolean;
begin
  execlocation := 500;
  i := 0;
  updated := False;
  debugger_cs.enter;
  try
    execlocation := 501;
    while i < breakpoint_list.Count do
    begin
      execlocation := 502;
      deleted := False;

      bp := PBreakpoint(breakpoint_list[i]);
      if bp^.markedfordeletion then
      begin
        execlocation := 5021;
        if bp^.referencecount = 0 then
        begin
          if not bp^.active then
          begin
            execlocation := 5022;
            if (bp^.deletecountdown = 0) or ((CurrentThread <> nil) and
              (currentthread.ThreadId = bp^.threadid)) then
            begin
              outputdebugstring('cleanupDeletedBreakpoints: deleting bp');
              breakpoint_list.Delete(i);

              if (bp^.owner = nil) then
              begin
                if (bp^.found_code_dialog <> nil) then
                begin

                  gui_object_to_free := bp^.found_code_dialog;
                  Synchronize(sync_free_gui_object);

                  bp^.found_code_dialog := nil;
                end;

                if (bp^.frm_changed_addresses <> nil) then
                begin
                  gui_object_to_free := bp^.frm_changed_addresses;
                  Synchronize(sync_free_gui_object);
                  bp^.frm_changed_addresses := nil;
                end;
              end;

              if bp^.conditonalbreakpoint.script <> nil then
                StrDispose(bp^.conditonalbreakpoint.script);

              if bp^.traceendcondition <> nil then
                Strdispose(bp^.traceendcondition);

              if assigned(bp^.OnBreakpoint) then
                LuaCaller.cleanup_lua_call(TMethod(bp^.OnBreakpoint));

              execlocation := 5023;
              if bp^.changereg_ex.context <> nil then
                freememandnil(bp^.changereg_ex.context);

              if bp^.changereg_ex.mask <> nil then
                freememandnil(bp^.changereg_ex.mask);

              execlocation := 5024;

              freememandnil(bp);

              deleted := True;
              updated := True;
            end
            else
            begin
              if idle then
              begin
                if (not timeoutonly) or (gettickcount > (bp^.deletetickcount + 3000)) then
                  Dec(bp^.deletecountdown);
              end;
            end;
          end
          else
          begin

            unset_breakpoint(bp);

            bp^.deletecountdown := 10;

          end;
        end;
      end;

      if not deleted then Inc(i);

    end;
  finally
    debugger_cs.leave;
  end;

  if idle and updated and (frmBreakpointlist <> nil) then
    queue(tthread.CurrentThread, frmBreakpointlist.updatebplist);
end;

procedure t_debuggerthread.set_current_thread(x: t_debug_thread_handler);
begin

  if GetCurrentThreadId <> self.ThreadID then
    raise Exception.Create(rs_only_the_debugger_thread_is_allowed_to_set_the_current_thread);

  fCurrentthread := x;
end;

function t_debuggerthread.getCurrentThread: t_debug_thread_handler;
begin
  Result := fcurrentThread;
end;

function t_debuggerthread.is_waiting_to_continue: boolean;
begin
  Result := (CurrentThread <> nil) and (currentthread.is_waiting_to_continue);
end;

procedure t_debuggerthread.lock_bp_list;
begin
  lock_debugger;
end;

procedure t_debuggerthread.unlock_bp_list;
begin
  unlock_debugger;
end;

function t_debuggerthread.lock_threadlist: TList;
begin
  lock_debugger;
  Result := threadlist;
end;

procedure t_debuggerthread.unlock_threadlist;
begin
  unlock_debugger;
end;

procedure t_debuggerthread.lock_debugger;
begin
  debugger_cs.enter;
end;

procedure t_debuggerthread.unlock_debugger;
begin
  debugger_cs.leave;
end;

function t_debuggerthread.get_debug_thread_hander_from_thread_id(tid: dword):
t_debug_thread_handler;
var
  i: integer;
begin
  Result := nil;
  debugger_cs.Enter;
  try
    for i := 0 to threadlist.Count - 1 do
      if t_debug_thread_handler(threadlist.items[i]).ThreadId = tid then
      begin
        Result := t_debug_thread_handler(threadlist.items[i]);
        break;
      end;

  finally
    debugger_cs.Leave;
  end;
end;

procedure t_debuggerthread.update_debug_register_breakpoints_for_thread(t: t_debug_thread_handler);
var
  i: integer;
begin
  debugger_cs.enter;
  try
    t.fill_context;

    for i := 0 to breakpoint_list.Count - 1 do
      if (PBreakpoint(breakpoint_list[i])^.active) and
        (PBreakpoint(breakpoint_list[i])^.breakpoint_method = bpm_debug_register) then
        SetBreakpoint(PBreakpoint(breakpoint_list[i]), t);
  finally
    debugger_cs.Leave;
  end;
end;

function t_debuggerthread.get_original_protect_for_exception_breakpoint(base: ptruint;
  size: integer): t_access_rights;
var
  bp: PBreakpoint;
  a: ptruint;

  pbase: ptruint;
  totalsize: integer;

  pbase2: ptruint;
  totalsize2: integer;
  mbi: TMEMORYBASICINFORMATION;
  i: integer;
begin
  pbase := get_page_base(base);
  totalsize := (get_page_base(base + size) - pbase) + $fff;

  a := pbase;
  Result := [];
  while (a < pbase + totalsize) and (VirtualQueryEx(processhandle, pointer(a),
      mbi, sizeof(mbi)) = sizeof(mbi)) do
  begin
    Result := Result + allocation_protect_to_access_rights(mbi.Protect);
    Inc(a, mbi.RegionSize);
  end;

  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
    begin
      bp := PBreakpoint(breakpoint_list[i]);
      if (bp^.active) and (bp^.breakpoint_method = bpm_exception) then
      begin

        pbase2 := get_page_base(bp^.address);
        totalsize2 := (get_page_base(bp^.address + size) - pbase) + $fff;
        if InRangeX(pbase, pbase2, pbase2 + totalsize2) or InRangeX(
          pbase + totalsize2, pbase2, pbase2 + totalsize2) then
          Result := Result + bp^.originalaccessrights;
      end;

    end;
  finally
    debugger_cs.leave;
  end;
end;

function t_debuggerthread.adjust_access_rights_with_active_breakpoints(ar: t_access_rights;
  base: ptruint; size: integer): t_access_rights;
var
  i: integer;
  bp: PBreakpoint;
  pbase: ptruint;
  totalsize: integer;

  pbase2: ptruint;
  totalsize2: integer;
begin
  pbase := get_page_base(base);
  totalsize := (get_page_base(base + size) - pbase) + $fff;
  Result := ar;

  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
    begin
      bp := PBreakpoint(breakpoint_list[i]);
      if (bp^.active) and (bp^.breakpoint_method = bpm_exception) then
      begin

        pbase2 := get_page_base(bp^.address);
        totalsize2 := (get_page_base(bp^.address + size) - pbase) + $fff;
        if InRangeX(pbase, pbase2, pbase2 + totalsize2) or InRangeX(
          pbase + totalsize2, pbase2, pbase2 + totalsize2) then
        begin
          case bp^.breakpoint_trigger of
            bpt_execute: Result := Result - [ar_execute];
            bpt_write: Result := Result - [arWrite];
            bpt_access:
            begin
              Result := [];
              exit;
            end;
          end;
        end;
      end;

    end;

  finally
    debugger_cs.leave;
  end;
end;

function t_debuggerthread.get_best_protection_for_exception_breakpoint(
  breakpoint_trigger: t_breakpoint_trigger; base: ptruint; size: integer): t_access_rights;
begin
  Result := [ar_execute, arWrite, arRead];

  case breakpoint_trigger of
    bpt_execute: Result := Result - [ar_execute];
    bpt_write: Result := Result - [arWrite];
    bpt_access:
    begin
      Result := [];
      exit;
    end;
  end;

  Result := adjust_access_rights_with_active_breakpoints(Result, base, size);
end;

function t_debuggerthread.SetBreakpoint(breakpoint: PBreakpoint;
  update_for_one_thread: t_debug_thread_handler = nil): boolean;
var
  Debugregistermask: dword;
  {$ifdef darwin}
  wcr: parm_watchpoint_control_register64_t;
  wvr: pqword;
  bcr: parm_breakpoint_control_register64_t;
  bvr: pqword;
  {$endif}
  ClearMask: dword;
  newprotect, oldprotect: dword;
  bw: ptruint;
  currentthread: t_debug_thread_handler;
  i: integer;
  all_threads_are_set: boolean;

  tid, bptype: integer;
  vpe: boolean;

  PA: qword;

  newdr7: qword;
  old: byte;

  procedure display_debug_info(reason: string);
  var
    debuginfo: TStringList;
  begin
    beep;
    debuginfo := TStringList.Create;

    if GetCurrentThreadId = MainThreadID then
      debuginfo.Add(rs_called_from_main_thread);

    if getCurrentThreadId = debuggerthread.ThreadID then
      debuginfo.Add(rs_called_from_debugger_thread);

    if getCurrentThreadId = debuggerthread.ThreadID then
      debuginfo.Add(rs_called_from_an_unexpected_thread);

    debuginfo.add('action=' + breakpoint_action_to_string(breakpoint.breakpoint_action));
    debuginfo.add('method=' + breakpoint_method_to_string(breakpoint.breakpoint_method));
    debuginfo.add('trigger=' + breakpoint_trigger_to_string(breakpoint.breakpoint_trigger));
    debuginfo.add('debugreg=' + IntToStr(breakpoint.debug_register));

    debuginfo.add(rs_debuggerthread_is_at_point + IntToStr(debuggerthread.execlocation));

    Clipboard.AsText := debuginfo.Text;

    MessageBox(0, PChar(rs_breakpoint_error + reason), PChar(debuginfo.Text), MB_OK);

    debuginfo.Free;
  end;

begin

  if breakpoint^.markedfordeletion then exit;

  if current_debugger_interface is tdeengvm_debug_interface then
    breakpoint^.breakpoint_method := bpm_deengvm_native;

  if current_debugger_interface is tgdb_server_debugger_interface then
    breakpoint^.breakpoint_method := bpm_gdb;

  all_threads_are_set := True;

  if (breakpoint^.breakpoint_action = bo_find_code) and (breakpoint^.found_code_dialog = nil) then
  begin
    display_debug_info(rs_no_form);
    Result := False;
    exit;
  end;

  if (breakpoint^.breakpoint_action = bo_find_what_code_accesses) and
    (breakpoint^.frm_changed_addresses = nil) then
  begin
    display_debug_info(rs_no_form);
    Result := False;
    exit;
  end;

  case breakpoint^.breakpoint_method of
    bpm_debug_register:
    begin

      if current_debugger_interface is t_network_debugger_interface then
      begin

        if update_for_one_thread = nil then
          tid := -1
        else
          tid := update_for_one_thread.ThreadId;

        case breakpoint.breakpoint_trigger of
          bpt_execute: bptype := 0;
          bpt_write: bptype := 1;
          bpt_access: bptype := 3;
        end;

        Result := network_set_breakpoint(processhandle, tid, breakpoint.debug_register,
          breakpoint.address, bptype, breakpoint.size);
        if Result then
          breakpoint^.active := True;
        exit;
      end;

      {$ifdef darwin}
      if processhandler.system_architecture=arch_arm then
      begin
        debugger_cs.enter;
        breakpoint^.active := True;
        try
          for i := 0 to ThreadList.Count - 1 do
          begin
            currentthread := threadlist.items[i];

            if (breakpoint^.ThreadID <> 0) and (currentthread.ThreadId<>breakpoint^.ThreadID) then continue;
            if (update_for_one_thread<>nil) and (currentthread<>update_for_one_thread) then continue;

            currentthread.suspend;
            currentthread.fill_context;

            case breakpoint.breakpoint_trigger of
              bpt_execute:
              begin

                bcr:=@PARM64CONTEXT(currentthread.context)^.debugstate.bcr[breakpoint^.debug_register];
                bvr:=@PARM64CONTEXT(currentthread.context)^.debugstate.bvr[breakpoint^.debug_register];

                bvr^:=breakpoint^.address;
                bcr^.bits.enabled:=1;
                bcr^.bits.privilege_access_control:=2;
                bcr^.bits.reserved:=0;
                bcr^.bits.byte_address_select:=15;
                bcr^.bits.reserved2:=0;
                bcr^.bits.secure_world_control:=0;
                bcr^.bits.linked_BRP_number:=0;
                bcr^.bits.BVR_Meaning:=0;
                bcr^.bits.reserved3:=0;
                bcr^.bits.address_mask:=0;
              end;

              bpt_access, bpt_write:
              begin
                wcr:=@PARM64CONTEXT(currentthread.context)^.debugstate.wcr[breakpoint^.debug_register];
                wvr:=@PARM64CONTEXT(currentthread.context)^.debugstate.wvr[breakpoint^.debug_register];

                wvr^:=breakpoint^.address;
                wcr^.bits.enabled:=1;
                wcr^.bits.privilege_access_control:=2;

                if breakpoint^.breakpoint_trigger=bpt_access then
                  wcr^.bits.loadstore_access_control:=3
                else
                  wcr^.bits.loadstore_access_control:=2;

                case breakpoint.size of
                  1: wcr^.bits.watchSize:=ARM_WATCHSIZE_1;
                  2: wcr^.bits.watchSize:=ARM_WATCHSIZE_2;
                  4: wcr^.bits.watchSize:=ARM_WATCHSIZE_4;
                  8: wcr^.bits.watchSize:=ARM_WATCHSIZE_8;
                  else
                     wcr^.bits.watchSize:=ARM_WATCHSIZE_4;
                end;
                wcr^.bits.reserved:=0;
                wcr^.bits.secure_world_control:=0;
                wcr^.bits.linked_BRP_number:=0;
                wcr^.bits.enable_BP_linking:=0;
                wcr^.bits.reserved2:=0;
                wcr^.bits.address_mask:=0;
              end;
            end;

            currentthread.setContext(cf_debug);
            currentthread.resume;

          end;
        finally
          debugger_cs.leave;
        end;
      end
      else 
      {$endif}
      begin
        Debugregistermask := 0;

        case breakpoint.breakpoint_trigger of
          bpt_write: Debugregistermask := $1 or Debugregistermask;
          bpt_access: Debugregistermask := $3 or Debugregistermask;
        end;

        case breakpoint.size of
          2: Debugregistermask := $4 or Debugregistermask;
          4: Debugregistermask := $c or Debugregistermask;
          8: Debugregistermask := $8 or Debugregistermask;
        end;

        Debugregistermask := (Debugregistermask shl (16 + 4 * breakpoint.debug_register));

        Debugregistermask := Debugregistermask or (1 shl (breakpoint.debug_register * 2));

        Debugregistermask := Debugregistermask or (1 shl 10);

        clearmask := (($F shl (16 + 4 * breakpoint.debug_register)) or
          (1 shl (breakpoint.debug_register * 2))) xor $FFFFFFFF;

        breakpoint^.active := True;

        {$ifdef windows}
        if (current_debugger_interface is t_kernel_debug_interface) and global_debug then
        begin

          DBKDebug_GD_SetBreakpoint(true, breakpoint.debug_register, breakpoint.address, break_point_trigger_to_break_type(breakpoint.breakpoint_trigger), size_to_break_length(breakpoint.size));
        end
        else
        {$endif}
        begin
          if (breakpoint.ThreadID <> 0) or (update_for_one_thread <> nil) then
          begin

            if update_for_one_thread = nil then
              currentthread := get_debug_thread_hander_from_thread_id(breakpoint.ThreadID)
            else
              currentthread := update_for_one_thread;

            if currentthread = nil then
              exit;

            currentthread.suspend;
            currentthread.fill_context;

            {$ifdef windows}
            if current_debugger_interface is t_windows_debugger_interface then
            begin
              if (currentthread.context.Dr6<>0) and (word(currentthread.context.dr6)<>$0ff0) then
              begin

                currentthread.needstocleanup:=true;
                currentthread.resume;

                exit;
              end;
            end;
            {$endif}

            if bp_override or ((byte(currentthread.context.Dr7) and
              byte(Debugregistermask)) = 0) then
            begin
              case breakpoint.debug_register of
                0: currentthread.context.Dr0 := breakpoint.address;
                1: currentthread.context.Dr1 := breakpoint.address;
                2: currentthread.context.Dr2 := breakpoint.address;
                3: currentthread.context.Dr3 := breakpoint.address;
              end;
              currentthread.debug_registers_used_by_ce :=
                currentthread.debug_registers_used_by_ce or (1 shl breakpoint.debug_register);
              currentthread.context.Dr7 :=
                (currentthread.context.Dr7 and clearmask) or Debugregistermask;
              currentthread.setContext(cf_debug);
            end
            else
              all_threads_are_set := False;

            currentthread.resume;
          end
          else
          begin

            debugger_cs.enter;
            try
              for i := 0 to ThreadList.Count - 1 do
              begin
                currentthread := threadlist.items[i];
                currentthread.suspend;
                currentthread.fill_context;

                {$ifdef windows}
                if current_debugger_interface is t_windows_debugger_interface then
                begin
                  if (currentthread.context.Dr6<>0) and (word(currentthread.context.dr6)<>$0ff0) then
                  begin

                    currentthread.needstocleanup:=true;
                    currentthread.resume;

                    continue;

                  end;
                end;
                {$endif}

                if bp_override or ((byte(currentthread.context.Dr7) and
                  byte(Debugregistermask)) = 0) then
                begin

                  case breakpoint.debug_register of
                    0: currentthread.context.Dr0 := breakpoint.address;
                    1: currentthread.context.Dr1 := breakpoint.address;
                    2: currentthread.context.Dr2 := breakpoint.address;
                    3: currentthread.context.Dr3 := breakpoint.address;
                  end;

                  currentthread.debug_registers_used_by_ce :=
                    currentthread.debug_registers_used_by_ce or (1 shl breakpoint.debug_register);
                  newdr7 := (currentthread.context.Dr7 and clearmask) or Debugregistermask;
                  ;

                  currentthread.context.Dr7 := newdr7;
                  currentthread.setContext(cf_debug);
                  currentthread.fill_context;
                  if currentthread.context.Dr7 <> newdr7 then
                  begin
                    asm
                      NOP
                    end;
                  end;
                end
                else
                  all_threads_are_set := False;

                currentthread.resume;
              end;

            finally
              debugger_cs.leave;
            end;

          end;

        end;
      end;
    end;

    bpm_int3:
    begin

      breakpoint^.active := True;
      vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
        pointer(breakpoint.address), 1, PAGE_EXECUTE_READWRITE, oldprotect);
      WriteProcessMemory(processhandle, pointer(breakpoint.address), @int3byte, 1, bw);
      if vpe then
        VirtualProtectEx(processhandle, pointer(breakpoint.address), 1, oldprotect, oldprotect);
    end;

    bpm_exception:
    begin

      {$ifdef darwin}
      task_suspend(processhandle);
      {$endif}
      {$ifdef windows}
      if assigned(ntsuspendprocess) then
        ntSuspendProcess(processhandle);
      {$endif}

      breakpoint^.originalaccessrights :=
        get_original_protect_for_exception_breakpoint(breakpoint.address, breakpoint.size);
      newProtect := access_rights_to_allocation_protect(
        get_best_protection_for_exception_breakpoint(breakpoint.breakpoint_trigger,
        breakpoint.address, breakpoint.size));

      breakpoint^.active := True;

      VirtualProtectEx(processhandle, pointer(breakpoint.address),
        breakpoint.size, newprotect, oldprotect);

      {$ifdef darwin}
      task_resume(processhandle);
      {$endif}

      {$ifdef windows}
      if assigned(ntResumeProcess) then
        ntResumeProcess(processhandle);
      {$endif}
    end;

    bpm_deengvm:
    begin
      Log('Setting DEENGVM Watch Breakpoint');
      {$ifdef windows}
      loaddeengvmifneeded;

      if GetPhysicalAddress(processhandle,pointer(breakpoint^.address),pa) then
      begin
        case breakpoint^.breakpoint_trigger of
          bpt_execute: breakpoint^.debuggerinterfacewatchid:=deengvm_watch_executes(PA,1,EPTO_INTERRUPT,0);
          bpt_access: breakpoint^.debuggerinterfacewatchid:=deengvm_watch_reads(PA,1,EPTO_INTERRUPT,0);
          bpt_write: breakpoint^.debuggerinterfacewatchid:=deengvm_watch_writes(PA,1,EPTO_INTERRUPT,0);
        end;

        if breakpoint^.debuggerinterfacewatchid=-1 then
          raise exception.create('Failure setting a memory watch')
        else
          breakpoint^.active:=true;
      end
      else
        raise exception.create(format('Failure obtaining physical address for %8x',[breakpoint^.address]));
      {$endif}
    end;

    bpm_deengvm_native:
    begin
      Log('Setting DEENGVM Native Breakpoint');
      if not (current_debugger_interface is tdeengvm_debug_interface) then
        raise Exception.Create('Only the DEENGVM debugger can set DEENGVMNative breakpoints');

      {$ifdef windows}
      loaddeengvmifneeded;

      if deengvmbp_options.trigger_cow and (breakpoint^.breakpoint_trigger=bpt_execute) then
      begin

        if ReadProcessMemory(processhandle, pointer(breakpoint^.address), @old,1,bw) then
        begin
          vpe:=(not skip_virtual_protect_ex) and VirtualProtectEx(processhandle, pointer(breakpoint^.address), 1, PAGE_EXECUTE_READWRITE, oldprotect);
          write_process_memory_actual(processhandle, pointer(breakpoint^.address), @old, 1, bw);
          if vpe then
            VirtualProtectEx(processhandle, pointer(breakpoint^.address), 1, oldprotect, oldprotect);
        end;
      end;

      if GetPhysicalAddress(processhandle,pointer(breakpoint^.address),pa) then
      begin
        deengvm_watch_bp_active:=true;

        case breakpoint^.breakpoint_trigger of
          bpt_execute:breakpoint^.debuggerinterfacewatchid:=deengvm_watch_executes(PA,breakpoint^.size,EPTO_DEENGVMBP,0, tdeengvm_debug_interface(current_debugger_interface).usermodeloopint3, tdeengvm_debug_interface(current_debugger_interface).kernelmodeloopint3);
          bpt_access: breakpoint^.debuggerinterfacewatchid:=deengvm_watch_reads(PA,breakpoint^.size,EPTO_DEENGVMBP,0, tdeengvm_debug_interface(current_debugger_interface).usermodeloopint3, tdeengvm_debug_interface(current_debugger_interface).kernelmodeloopint3);
          bpt_write: breakpoint^.debuggerinterfacewatchid:=deengvm_watch_writes(PA,breakpoint^.size,EPTO_DEENGVMBP,0, tdeengvm_debug_interface(current_debugger_interface).usermodeloopint3, tdeengvm_debug_interface(current_debugger_interface).kernelmodeloopint3);
        end;

        if breakpoint^.debuggerinterfacewatchid=-1 then
          raise exception.create('Failure setting a memory watch')
        else
          breakpoint^.active:=true;
      end
      else
        raise exception.create(format('Failure obtaining physical address for %8x',[breakpoint^.address]));
      {$endif}
    end;

    bpm_gdb:
    begin
      Log('Setting GDB Breakpoint');
      if not (current_debugger_interface is tgdb_server_debugger_interface) then
        raise Exception.Create('Only the GDB server debugger can set GDB breakpoints');

      case breakpoint^.breakpoint_trigger of
        bpt_execute: breakpoint^.debuggerinterfacewatchid :=
            tgdb_server_debugger_interface(current_debugger_interface).set_execute_bp(breakpoint^.address, 0);
        bpt_access: breakpoint^.debuggerinterfacewatchid :=
            tgdb_server_debugger_interface(current_debugger_interface).set_access_bp(
            breakpoint^.address, breakpoint^.size);
        bpt_write: breakpoint^.debuggerinterfacewatchid :=
            tgdb_server_debugger_interface(current_debugger_interface).set_write_bp(
            breakpoint^.address, breakpoint^.size);
      end;

      if breakpoint^.debuggerinterfacewatchid <> -1 then
        breakpoint^.active := True;
    end;
  end;

  Result := all_threads_are_set;

end;

procedure t_debuggerthread.unset_breakpoint(breakpoint: PBreakpoint;
  specific_context: PContext = nil; threadid: integer = -1);
var
  Debugregistermask: dword;
  oldprotect: dword;
  bw: PtrUInt;
  ClearMask: dword;
  currentthread: t_debug_thread_handler;
  i: integer;

  hasoldbp: boolean;

  ar: t_access_rights;

  tid: integer;
  vpe: boolean;
begin

  if breakpoint^.breakpoint_method = bpm_debug_register then
  begin

    if current_debugger_interface is t_network_debugger_interface then
    begin

      network_remove_breakpoint(processhandle, threadid, breakpoint.debug_register,
        break_point_trigger_is_watchpoint(breakpoint.breakpoint_trigger));
      if threadid = -1 then
        breakpoint.active := False;

      exit;
    end;

    Debugregistermask := $F shl (16 + 4 * breakpoint.debug_register) +
      (3 shl (breakpoint.debug_register * 2));
    Debugregistermask := not Debugregistermask;

    {$ifdef windows}
    if (current_debugger_interface is t_kernel_debug_interface) and global_debug then
    begin
      DBKDebug_GD_SetBreakpoint(false, breakpoint.debug_register, breakpoint.address, break_point_trigger_to_break_type(breakpoint.breakpoint_trigger), size_to_break_length(breakpoint.size));
    end
    else
    {$endif}
    begin
      if (specific_context <> nil) then
      begin

        case breakpoint.debug_register of
          0: specific_context.Dr0 := 0;
          1: specific_context.Dr1 := 0;
          2: specific_context.Dr2 := 0;
          3: specific_context.Dr3 := 0;
        end;
        specific_context.Dr7 := (specific_context.Dr7 and Debugregistermask);
      end
      else
      if breakpoint.ThreadID <> 0 then
      begin

        breakpoint.active := False;

        currentthread := get_debug_thread_hander_from_thread_id(breakpoint.ThreadID);
        if currentthread = nil then
          exit;

        currentthread.suspend;
        currentthread.fill_context;

        {$ifdef windows}
        if current_debugger_interface is t_windows_debugger_interface then
        begin
          if (currentthread.context.Dr6<>0) and (word(currentthread.context.dr6)<>$0ff0) then
          begin

            currentthread.needstocleanup:=true;
            currentthread.resume;

            exit;
          end;
        end;
        {$endif}

        {$ifdef darwin}
        if (processhandler.system_architecture=arch_arm) then
        begin
          if processhandler.is64Bit then
          begin
            case breakpoint.breakpoint_trigger of
              bpt_execute: PARM64CONTEXT(currentthread.context)^.debugstate.bcr[breakpoint^.debug_register].bits.enabled:=0;
              bpt_access, bpt_write: PARM64CONTEXT(currentthread.context)^.debugstate.wcr[breakpoint^.debug_register].bits.enabled:=0;
            end;
          end;
          currentthread.setContext(cf_debug);
        end
        else
        {$endif}
        begin

          if (bp_override) or ((currentthread.debug_registers_used_by_ce and
            (1 shl breakpoint.debug_register)) > 0) then
          begin
            currentthread.debug_registers_used_by_ce :=
              currentthread.debug_registers_used_by_ce and (not (1 shl breakpoint.debug_register));

            case breakpoint.debug_register of
              0: currentthread.context.Dr0 := 0;
              1: currentthread.context.Dr1 := 0;
              2: currentthread.context.Dr2 := 0;
              3: currentthread.context.Dr3 := 0;
            end;
            currentthread.context.Dr7 := (currentthread.context.Dr7 and Debugregistermask);
            currentthread.setContext(cf_debug);
          end;
        end;
        currentthread.resume;
      end
      else
      begin

        begin
          for i := 0 to ThreadList.Count - 1 do
          begin
            currentthread := threadlist.items[i];
            currentthread.suspend;
            currentthread.fill_context;

            {$ifdef windows}
            if current_debugger_interface is t_windows_debugger_interface then
            begin
              if (currentthread.context.Dr6<>0) and (word(currentthread.context.dr6)<>$0ff0) then
              begin

                currentthread.needstocleanup:=true;
                currentthread.resume;
                continue;

              end;
            end;
            {$endif}

            {$ifdef darwin}
            if (processhandler.system_architecture=arch_arm) then
            begin
              if processhandler.is64Bit then
              begin
                case breakpoint.breakpoint_trigger of
                  bpt_execute: PARM64CONTEXT(currentthread.context)^.debugstate.bcr[breakpoint^.debug_register].bits.enabled:=0;
                  bpt_access, bpt_write: PARM64CONTEXT(currentthread.context)^.debugstate.wcr[breakpoint^.debug_register].bits.enabled:=0;
                end;
              end;
              currentthread.setContext(cf_debug);
            end;

            {$endif}

            if processhandler.system_architecture = arch_x86 then
            begin
              hasoldbp := False;

              if (bp_override) or ((currentthread.debug_registers_used_by_ce and
                (1 shl breakpoint.debug_register)) > 0) then
              begin
                currentthread.debug_registers_used_by_ce :=
                  currentthread.debug_registers_used_by_ce and (not (1 shl breakpoint.debug_register));

                case breakpoint.debug_register of
                  0:
                  begin
                    hasoldbp := currentthread.context.Dr0 = breakpoint.address;
                    if hasoldbp then
                      currentthread.context.Dr0 := 0;
                  end;

                  1:
                  begin
                    hasoldbp := currentthread.context.Dr1 = breakpoint.address;
                    if hasoldbp then
                      currentthread.context.Dr1 := 0;
                  end;

                  2:
                  begin
                    hasoldbp := currentthread.context.Dr2 = breakpoint.address;
                    if hasoldbp then
                      currentthread.context.Dr2 := 0;
                  end;

                  3:
                  begin
                    hasoldbp := currentthread.context.Dr3 = breakpoint.address;
                    if hasoldbp then
                      currentthread.context.Dr3 := 0;
                  end;
                end;

                if hasoldbp then
                begin
                  currentthread.context.Dr7 := (currentthread.context.Dr7 and Debugregistermask);
                  currentthread.setcontext(cf_debug);
                end;

              end;
            end;
            currentthread.resume;
          end;

        end;
      end;

    end;

  end
  else
  if breakpoint^.breakpoint_method = bpm_int3 then
  begin
    vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
      pointer(breakpoint.address), 1, PAGE_EXECUTE_READWRITE, oldprotect);
    WriteProcessMemory(processhandle, pointer(breakpoint.address),
      @breakpoint.originalbyte, 1, bw);
    if vpe then
      VirtualProtectEx(processhandle, pointer(breakpoint.address), 1, oldprotect, oldprotect);
  end
  else
  if breakpoint^.breakpoint_method = bpm_exception then
  begin

    {$ifdef darwin}
    task_suspend(processhandle);
    {$endif}
    {$ifdef windows}
    if assigned(ntsuspendProcess) then
      ntSuspendProcess(ProcessHandle);
    {$endif}

    breakpoint^.active := False;

    ar := [ar_execute, arRead, arWrite];
    ar := adjust_access_rights_with_active_breakpoints(ar, breakpoint^.address, breakpoint^.size);
    if ar = [ar_execute, arRead, arWrite] then
      ar := breakpoint^.originalaccessrights;

    VirtualProtectEx(processhandle, pointer(breakpoint^.address), breakpoint^.size,
      access_rights_to_allocation_protect(ar), oldprotect);

    {$ifdef darwin}
    task_resume(processhandle);
    {$endif}
    {$ifdef windows}
    if assigned(ntResumeProcess) then
      ntResumeProcess(ProcessHandle);
    {$endif}

  end
  else
  if (breakpoint^.breakpoint_method = bpm_deengvm) or
    (breakpoint^.breakpoint_method = bpm_deengvm_native) then
    deengvm_watch_delete(breakpoint^.debuggerinterfacewatchid)
  else
  if breakpoint^.breakpoint_method = bpm_gdb then
    tgdb_server_debugger_interface(current_debugger_interface).delete_breakpoint(
      breakpoint^.debuggerinterfacewatchid);

  breakpoint^.active := False;

end;

procedure t_debuggerthread.remove_breakpoint(breakpoint: PBreakpoint);
var
  i, j: integer;
  bp: PBreakpoint;
  state: boolean;
begin
  debugger_cs.enter;
  try

    while breakpoint.owner <> nil do
      breakpoint := breakpoint.owner;

    for j := 0 to breakpoint_list.Count - 1 do
    begin
      BP := breakpoint_list.items[j];
      if bp^.owner = breakpoint then
      begin
        unset_breakpoint(bp);
        bp^.deletecountdown := 10;
        bp^.markedfordeletion := True;
        bp^.deletetickcount := GetTickCount;

        bp^.found_code_dialog := nil;
        bp^.frm_tracer := nil;
        bp^.frm_changed_addresses := nil;

      end;
    end;

    unset_breakpoint(breakpoint);

    breakpoint^.deletecountdown := 10;
    breakpoint^.markedfordeletion := True;
    breakpoint^.deletetickcount := GetTickCount;

    state := False;
    for j := 0 to breakpoint_list.Count - 1 do
    begin
      BP := breakpoint_list.items[j];
      if bp^.active and (bp^.breakpoint_method = bpm_deengvm_native) then
      begin
        state := True;
        break;
      end;
    end;

    deengvm_watch_bp_active := state;

  finally
    debugger_cs.leave;
  end;

  if frmBreakpointlist <> nil then
    queue(tthread.CurrentThread, frmBreakpointlist.updatebplist);
end;

function t_debuggerthread.AddBreakpoint(owner: PBreakpoint; address: uint_ptr;
  size: integer; bpt: t_breakpoint_trigger; bpm: t_breakpoint_method;
  bpa: t_break_point_action; debug_register: integer = -1; found_code_dialog: t_found_code_dialog = nil;
  threadID: dword = 0; frm_changed_addresses: tfrm_changed_addresses = nil;
  frm_tracer: tfrm_tracer = nil; tcount: integer = 0; changereg: pointer = nil;
  OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
var
  newbp: PBreakpoint;
  originalbyte: byte;
  x: PtrUInt;
  i: integer;
  Count: integer;
begin
  originalbyte := 0;
  if current_debugger_interface is tdeengvm_debug_interface then
    bpm := bpm_deengvm_native;

  if current_debugger_interface is tgdb_server_debugger_interface then
    bpm := bpm_gdb;

  if (bpm in [bpm_int3, bpm_gdb]) and (bpt = bpt_execute) then
  begin
    if dbc_software_breakpoint in current_debugger_interface.debugger_capabilities then
    begin
      if not ReadProcessMemory(processhandle, pointer(address), @originalbyte, 1, x) then
        raise Exception.Create(rs_unreadable_address);
    end
    else
      raise Exception.Create(Format(rs_debugger_interface_does_not_support_software_breakpoints,
        [current_debugger_interface.Name]));

  end
  else
  if bpm = bpm_debug_register then
  begin

    if (debug_register < 0) or (debug_register >= get_max_breakpoint_count_for_this_type(bpt)) then
      raise Exception.Create(rs_add_breakpoint_an_invalid_debug_register_is_used);
  end
  else
  if bpm = bpm_deengvm then
  begin
    if dbc_deengvm_breakpoint in current_debugger_interface.debugger_capabilities then
    begin
      if not ReadProcessMemory(processhandle, pointer(address), @originalbyte, 1, x) then
        raise Exception.Create(rs_unreadable_address);
    end else
      raise Exception.Create(Format(rs_debugger_interface_does_not_support_deengvm_breakpoints,
        [current_debugger_interface.Name]));

  end;

  getmem(newbp, sizeof(TBreakPoint));
  ZeroMemory(newbp, sizeof(TBreakPoint));
  newbp^.owner := owner;
  newbp^.address := address;
  newbp^.size := size;
  newbp^.originalbyte := originalbyte;
  newbp^.breakpoint_trigger := bpt;
  newbp^.breakpoint_method := bpm;
  newbp^.breakpoint_action := bpa;
  newbp^.debug_register := debug_register;

  newbp^.found_code_dialog := found_code_dialog;
  newbp^.ThreadID := threadID;
  newbp^.frm_changed_addresses := frm_changed_addresses;
  newbp^.frm_tracer := frm_tracer;
  newbp^.tracecount := tcount;
  newbp^.OnBreakpoint := OnBreakpoint;
  if changereg <> nil then
  begin
    if bpa = bo_ChangeRegister then
      newbp^.changereg := p_register_modification_bp(changereg)^
    else
    begin

      i := get_best_context_handler.ContextSize;
      newbp^.changereg_ex.context := getmem(i);
      newbp^.changereg_ex.mask := getmem(i);

      copymemory(newbp^.changereg_ex.mask, p_register_modification_bp_ex(changereg)^.mask, i);
      copymemory(newbp^.changereg_ex.context, p_register_modification_bp_ex(changereg)^.context, i);
    end;

  end;

  debugger_cs.enter;
  try

    breakpoint_list.Add(newbp);

    SetBreakpoint(newbp);
  finally
    debugger_cs.leave;
  end;

  Result := newbp;

  if frmBreakpointlist <> nil then
    queue(tthread.CurrentThread, frmBreakpointlist.updatebplist);
end;

procedure t_debuggerthread.get_breakpoint_list(address: uint_ptr; size: integer;
  var bplist: t_breakpoint_split_array);
var
  i: integer;
begin
  while size > 0 do
  begin
    if (processhandler.is64bit) and (size >= 8) then
    begin
      if (address mod 8) = 0 then
      begin
        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 8;
        Inc(address, 8);
        Dec(size, 8);
      end
      else
      if (address mod 4) = 0 then
      begin
        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 4;
        Inc(address, 4);
        Dec(size, 4);
      end
      else
      if (address mod 2) = 0 then
      begin
        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 2;
        Inc(address, 2);
        Dec(size, 2);
      end
      else
      begin
        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 1;
        Inc(address);
        Dec(size);
      end;

    end
    else
    if size >= 4 then
    begin
      if (address mod 4) = 0 then
      begin
        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 4;
        Inc(address, 4);
        Dec(size, 4);
      end
      else
      if (address mod 2) = 0 then
      begin
        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 2;
        Inc(address, 2);
        Dec(size, 2);
      end
      else
      begin

        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 1;
        Inc(address);
        Dec(size);
      end;
    end
    else
    if size >= 2 then
    begin
      if (address mod 2) = 0 then
      begin
        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 2;
        Inc(address, 2);
        Dec(size, 2);
      end
      else
      begin

        setlength(bplist, length(bplist) + 1);
        bplist[length(bplist) - 1].address := address;
        bplist[length(bplist) - 1].size := 1;
        Inc(address);
        Dec(size);
      end;
    end
    else
    if size >= 1 then
    begin
      setlength(bplist, length(bplist) + 1);
      bplist[length(bplist) - 1].address := address;
      bplist[length(bplist) - 1].size := 1;
      Inc(address);
      Dec(size);
    end;
  end;
end;

function t_debuggerthread.do_breakpoint_triggers_use_same_debug_register_kind(
  bpt1: t_breakpoint_trigger; bpt2: t_breakpoint_trigger): boolean;
begin
  if current_debugger_interface.max_shared_breakpoint_count > 0 then
    Result := True
  else
    Result := break_point_trigger_is_watchpoint(bpt1) = break_point_trigger_is_watchpoint(bpt2);
end;

function t_debuggerthread.get_max_breakpoint_count_for_this_type(
  breakpoint_trigger: t_breakpoint_trigger): integer;
begin
  if current_debugger_interface.max_shared_breakpoint_count > 0 then
    Result := current_debugger_interface.max_shared_breakpoint_count
  else
  begin
    if breakpoint_trigger = bpt_execute then
      Result := current_debugger_interface.max_instruction_breakpoint_count
    else
      Result := current_debugger_interface.max_watchpoint_breakpoint_count;
  end;
end;

function t_debuggerthread.get_usable_debug_register(breakpoint_trigger:
  t_breakpoint_trigger): integer;
var
  i: integer;
  available: array of boolean;

  max_breakpoint_count_for_this_type: integer;
begin
  Result := -1;
  max_breakpoint_count_for_this_type := get_max_breakpoint_count_for_this_type(breakpoint_trigger);
  if max_breakpoint_count_for_this_type <= 0 then
    exit;

  setlength(available, max_breakpoint_count_for_this_type);
  for i := 0 to max_breakpoint_count_for_this_type - 1 do
    available[i] := True;

  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
    begin
      if (pbreakpoint(breakpoint_list.Items[i])^.breakpoint_method = bpm_debug_register) and
        (pbreakpoint(breakpoint_list.Items[i])^.active) and
        (pbreakpoint(breakpoint_list.Items[i])^.ThreadID = 0) and
        (do_breakpoint_triggers_use_same_debug_register_kind(
        pbreakpoint(breakpoint_list.Items[i])^.breakpoint_trigger, breakpoint_trigger)) then
        available[pbreakpoint(breakpoint_list.Items[i])^.debug_register] := False;

    end;

    for i := 0 to max_breakpoint_count_for_this_type - 1 do
      if available[i] then
      begin
        Result := i;
        break;
      end;

  finally
    debugger_cs.leave;
  end;

end;

procedure t_debuggerthread.find_what_writes(address: uint_ptr; size: integer;
  breakpoint_method: t_breakpoint_method);
begin
  if size > 0 then
    find_code_by_bp(address, size, bpt_write, breakpoint_method);
end;

procedure t_debuggerthread.find_what_writes(address: uint_ptr; size: integer);
begin
  if size > 0 then
    find_code_by_bp(address, size, bpt_write, prefered_breakpoint_method);
end;

procedure t_debuggerthread.find_what_accesses(address: uint_ptr; size: integer;
  breakpoint_method: t_breakpoint_method);
begin
  if size > 0 then
    find_code_by_bp(address, size, bpt_access, breakpoint_method);
end;

procedure t_debuggerthread.find_what_accesses(address: uint_ptr; size: integer);
begin
  if size > 0 then
    find_code_by_bp(address, size, bpt_access, prefered_breakpoint_method);
end;

procedure t_debuggerthread.find_code_by_bp(address: uint_ptr; size: integer;
  bpt: t_breakpoint_trigger; breakpoint_method: t_breakpoint_method);
var
  used_debug_register: integer;
  bplist: array of t_breakpoint_split;
  newbp: PBreakpoint;
  i: integer;

  found_code_dialog: t_found_code_dialog;
begin
  if size = 0 then exit;

  if current_debugger_interface is tdeengvm_debug_interface then
    breakpoint_method := bpm_deengvm_native;

  if current_debugger_interface is tgdb_server_debugger_interface then
    breakpoint_method := bpm_gdb;

  if breakpoint_method = bpm_int3 then
    breakpoint_method := bpm_debug_register;

  if (current_debugger_interface is t_anormal_usermode_debugger_interface) and
    t_anormal_usermode_debugger_interface(current_debugger_interface).stealth_mode then
  begin
    found_code_dialog := t_found_code_dialog.Create(application);
    case bpt of
      bpt_access: found_code_dialog.Caption :=
          Format(rs_the_following_opcodes_accessed, [inttohex(address, 8)]);
      bpt_write: found_code_dialog.Caption :=
          Format(rs_the_following_opcodes_write_to, [inttohex(address, 8)]);
    end;
    found_code_dialog.addresswatched := address;
    found_code_dialog.breakpoint := nil;
    found_code_dialog.Show;
    t_anormal_usermode_debugger_interface(current_debugger_interface)
      .stealth_find_what_writes(address, found_code_dialog);
    exit;
  end;

  bplist := [];
  used_debug_register := -1;
  if breakpoint_method = bpm_debug_register then
  begin
    get_breakpoint_list(address, size, bplist);

    used_debug_register := get_usable_debug_register(bpt);
    outputdebugstring('picked debug register ' + used_debug_register.ToString);
    if used_debug_register = -1 then
      raise Exception.Create(
        rs_all4_debug_registers_are_currently_used_up_free_one_and_try_a);

    address := bplist[0].address;
    size := bplist[0].size;
  end;

  found_code_dialog := t_found_code_dialog.Create(application);
  case bpt of
    bpt_access: found_code_dialog.Caption :=
        Format(rs_the_following_opcodes_accessed, [inttohex(address, 8)]);
    bpt_write: found_code_dialog.Caption :=
        Format(rs_the_following_opcodes_write_to, [inttohex(address, 8)]);
  end;

  found_code_dialog.addresswatched := address;
  found_code_dialog.Show;

  newbp := AddBreakpoint(nil, address, size, bpt, breakpoint_method, bo_find_code,
    used_debug_register, found_code_dialog, 0);

  found_code_dialog.breakpoint := newbp;
  Inc(newbp.referencecount);

  if length(bplist) > 1 then
  begin
    for i := 1 to length(bplist) - 1 do
    begin
      used_debug_register := get_usable_debug_register(bpt);
      if used_debug_register = -1 then
        exit;

      AddBreakpoint(newbp, bplist[i].address, bplist[i].size, bpt, breakpoint_method,
        bo_find_code, used_debug_register, found_code_dialog, 0);
    end;
  end;
end;

procedure t_debuggerthread.find_code_by_bp(address: uint_ptr; size: integer;
  bpt: t_breakpoint_trigger);
var
  method: t_breakpoint_method;
begin
  method := prefered_breakpoint_method;

  find_code_by_bp(address, size, bpt, method);
end;

function t_debuggerthread.stop_break_and_trace(frm_tracer: tfrm_tracer): boolean;
var
  i: integer;
  bp: PBreakpoint;
begin
  Result := False;
  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
      if (not PBreakpoint(breakpoint_list[i]).markedfordeletion) and
        (PBreakpoint(breakpoint_list[i]).frm_tracer = frm_tracer) then
      begin
        bp := PBreakpoint(breakpoint_list[i]);
        Result := True;
        break;
      end;

    if Result then
      remove_breakpoint(bp);

    for i := 0 to breakpoint_list.Count - 1 do
      if (not PBreakpoint(breakpoint_list[i]).markedfordeletion) and
        (PBreakpoint(breakpoint_list[i]).is_tracer_step_over) then
        remove_breakpoint(PBreakpoint(breakpoint_list[i]));

    for i := 0 to ThreadList.Count - 1 do
      t_debug_thread_handler(ThreadList[i]).tracer_quit;

  finally
    debugger_cs.leave;
  end;

end;

{$ifdef windows}
function t_debuggerthread.init_intel_pt_tracing: boolean;
var
  options: IPT_OPTIONS;
  size: dword;
  sizeadjust: integer;
begin
  result:=false;
  if hideiptcapability then exit;

  if useintelptfordebug then
  begin
    if not requiresAdmin('IPT Trace') then exit;

    if ce_get_process_id_from_process_name('vmware-vmx.exe')<>0 then
    begin
      launchanyhow:=false;
      if MainThreadID=GetCurrentThreadId then
        vmware_running_ask_launch
      else
        synchronize(vmware_running_ask_launch);

      if not launchanyhow then exit;
    end;

    sizeadjust:=0;

    options.as_ulong_long:=0;
    options.flags.OptionVersion:=1;

    repeat
      stop_process_ipt_tracing(processhandle);
      options.flags.topa_pages_pow2:=maxiptconfigsize-sizeadjust;
      if start_process_ipt_tracing(processhandle, options) then
      begin
        if get_process_ipt_trace_size(processhandle, size) then
        begin
          usesipt:=true;
          exit(true);
        end;

        inc(sizeadjust);

      end
      else exit(false);
    until (sizeadjust>maxiptconfigsize);
  end;
end;

procedure t_debuggerthread.stop_intel_pt_tracing;
begin
  stop_process_ipt_tracing(processhandle);
end;

function t_debuggerthread.get_last_ipt(var log: pointer; var size: integer): boolean;

var
  tracesize: dword;
  h: PIPT_TRACE_HEADER;
  last: qword;
  i: integer;
  loopcount: integer;
begin
  result:=false;

  if not usesipt then exit;

  if fcurrentThread<>nil then
  begin
    if not fetchediptlog then
    begin
      loopcount:=0;
      while not fetchediptlog do
      begin
        if not get_process_ipt_trace_size(processhandle, tracesize) then
        begin
          init_intel_pt_tracing;
          exit;
        end;

        if (fulliptlog=nil) or (tracesize>fulliptlogsize) then
        begin
          if (fulliptlog<>nil) then
            FreeMemAndNil(fulliptlog);

          getmem(fulliptlog, tracesize);
          if fulliptlog=nil then exit;

          fulliptlogsize:=tracesize;
        end;

        fetchediptlog:=get_process_ipt_trace(processhandle, fulliptlog, tracesize);

        if not fetchediptlog then
        begin
          inc(loopcount);
          if loopcount>10 then exit;
        end;
      end;
    end;

    h:=@fulliptlog^.trace_data[0];
    last:=ptruint(@fulliptlog^.trace_data[0])+fulliptlog^.TraceSize;

    while ptruint(h)<last do
    begin
      if h^.ThreadId=fcurrentthread.ThreadId then
      begin
        if (log=nil) or (memsize(log)<h^.tracesize) then
        begin
          if log<>nil then
            freemem(log);

          getmem(log, h^.TraceSize);
        end;

        size:=h^.tracesize;
        copymemory(log, @h^.Trace[h^.ring_buffer_offset], size-h^.ring_buffer_offset);
        copymemory(log+(size-h^.ring_buffer_offset), @h^.Trace[0], h^.ring_buffer_offset);
        exit(True);
      end;

      if h^.tracesize=0 then break;
      h:=PIPT_TRACE_HEADER(ptruint(@h^.Trace[0])+h^.tracesize);
    end;

  end
  else
    exit;

end;

{$endif}

procedure t_debuggerthread.start_branch_mapper(tidlist: TList = nil);
var
  i, j: integer;
  currentthread: t_debug_thread_handler;
  tl: TList;
  pid: dword;
begin
  debugger_cs.enter;
  try
    if tidlist <> nil then
    begin
      for i := 0 to tidlist.Count - 1 do
      begin
        pid := dword(tidlist.items[i]);
        currentthread := get_debug_thread_hander_from_thread_id(pid);
        if currentthread <> nil then
          currentthread.start_branch_map;
      end;
    end
    else
    begin
      for i := 0 to ThreadList.Count - 1 do
        t_debug_thread_handler(threadlist[i]).start_branch_map;
    end;

  finally
    debugger_cs.leave;
  end;
end;

procedure t_debuggerthread.stop_branch_mapper;
var
  i: integer;
begin
  for i := 0 to ThreadList.Count - 1 do
    t_debug_thread_handler(threadlist[i]).stop_branch_map;
end;

function t_debuggerthread.code_finder_stop(code_finder: t_found_code_dialog): boolean;
var
  i: integer;
  bp: PBreakpoint;
begin
  Result := False;

  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
      if (not PBreakpoint(breakpoint_list[i]).markedfordeletion) and
        (PBreakpoint(breakpoint_list[i]).found_code_dialog = code_finder) then
      begin
        bp := PBreakpoint(breakpoint_list[i]);

        Result := True;
        break;
      end;

    if Result then
    begin
      remove_breakpoint(bp);
    end;

  finally
    debugger_cs.leave;
  end;
end;

function t_debuggerthread.find_what_code_accesses_stop(frm_changed_addresses:
  tfrm_changed_addresses): boolean;
var
  i: integer;
  bp: PBreakpoint;
begin
  if self = nil then exit;

  Result := False;
  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
      if (not PBreakpoint(breakpoint_list[i]).markedfordeletion) and
        (PBreakpoint(breakpoint_list[i]).frm_changed_addresses = frm_changed_addresses) then
      begin
        bp := PBreakpoint(breakpoint_list[i]);
        Result := True;
        break;
      end;

    if Result then
      remove_breakpoint(bp);

  finally
    debugger_cs.leave;
  end;
end;

function t_debuggerthread.set_change_reg_breakpoint_ex(regmod: p_register_modification_bp_ex):
PBreakpoint;
var
  method: t_breakpoint_method;
  used_debug_register: integer;
  address: ptruint;
  bp: pbreakpoint;
begin
  Result := nil;

  address := regmod^.address;
  bp := is_breakpoint(address);

  if bp <> nil then
    remove_breakpoint(bp);

  if current_debugger_interface is tdeengvm_debug_interface then
    method := bpm_deengvm_native
  else
    method := prefered_breakpoint_method;

  used_debug_register := -1;
  if method = bpm_debug_register then
  begin
    used_debug_register := get_usable_debug_register(bpt_execute);
    if used_debug_register = -1 then
    begin
      if MessageDlg(rs_all_debug_registers_are_used_up_do_you_want_to_use_a_software_bp,
        mtConfirmation, [mbNo, mbYes], 0) = mrYes then
        method := bpm_int3
      else
        exit;

    end;
  end;

  Result := AddBreakpoint(nil, regmod.address, 1, bpt_execute, method,
    bo_change_register_ex, used_debug_register, nil, 0, nil, nil, 0, regmod);
end;

function t_debuggerthread.set_change_reg_breakpoint(regmod: p_register_modification_bp):
PBreakpoint;
var
  method: t_breakpoint_method;
  used_debug_register: integer;
  address: ptruint;
  bp: pbreakpoint;
begin
  Result := nil;

  address := regmod^.address;
  bp := is_breakpoint(address);

  if bp <> nil then
    remove_breakpoint(bp);

  if current_debugger_interface is tdeengvm_debug_interface then
    method := bpm_deengvm_native
  else
    method := prefered_breakpoint_method;

  used_debug_register := -1;
  if method = bpm_debug_register then
  begin
    used_debug_register := get_usable_debug_register(bpt_execute);
    if used_debug_register = -1 then
    begin
      if MessageDlg(rs_all_debug_registers_are_used_up_do_you_want_to_use_a_software_bp,
        mtConfirmation, [mbNo, mbYes], 0) = mrYes then
        method := bpm_int3
      else
        exit;

    end;
  end;

  Result := AddBreakpoint(nil, regmod.address, 1, bpt_execute, method,
    bo_ChangeRegister, used_debug_register, nil, 0, nil, nil, 0, regmod);
end;

procedure t_debuggerthread.set_break_and_trace_breakpoint(frm_tracer: tfrm_tracer;
  address: ptrUint; breakpoint_trigger: t_breakpoint_trigger;
  breakpoint_method: t_breakpoint_method; bpsize: integer; Count: integer;
  startcondition: string = ''; stopcondition: string = ''; stepover: boolean = False;
  stepoverrep: boolean = False; nosystem: boolean = False; stay_inside_module: boolean = False);
var
  used_debug_register: integer;
  bp, bpsecondary: PBreakpoint;
  bplist: t_breakpoint_split_array;
  i: integer;

  mi: tmoduleinfo;
  start_module_base: ptruint;
  start_module_size: dword;
begin
  debugger_cs.enter;
  try
    setlength(bplist, 0);

    if current_debugger_interface is tgdb_server_debugger_interface then
      breakpoint_method := bpm_gdb;

    if breakpoint_method = bpm_debug_register then
    begin
      get_breakpoint_list(address, bpsize, bplist);

      address := bplist[0].address;
      bpsize := bplist[0].size;

      used_debug_register := get_usable_debug_register(breakpoint_trigger);
      if used_debug_register = -1 then
      begin
        if (breakpoint_trigger = bpt_execute) then
        begin
          if MessageDlg(
            rs_all_debug_registers_are_used_up_do_you_want_to_use_a_software_bp,
            mtConfirmation, [mbNo, mbYes], 0) = mrYes then
            breakpoint_method := bpm_int3
          else
            exit;
        end
        else
          messagedlg(rs_all_debug_registers_are_used_up, mtError, [mbOK], 0);

      end;
    end;

    if startcondition <> '' then
    begin
      {$ifdef darwin}
      task_suspend(processhandle);
      {$endif}
      {$ifdef windows}
      if assigned(ntSuspendProcess) then
        ntSuspendProcess(processhandle);
      {$endif}
    end;

    if stay_inside_module then
    begin
      if symhandler.get_module_by_address(address, mi) then
      begin
        start_module_base := mi.baseaddress;
        start_module_size := mi.basesize;
      end
      else
        stay_inside_module := False;
    end;

    bp := AddBreakpoint(nil, address, bpsize, breakpoint_trigger, breakpoint_method,
      bo_BreakAndTrace, used_debug_register, nil, 0, nil, frm_tracer, Count);

    if startcondition <> '' then
    begin
      if bp <> nil then
        setbreakpointcondition(bp, True, startcondition);

      {$ifdef darwin}
      task_resume(processhandle);
      {$endif}
      {$ifdef windows}
      if assigned(ntResumeProcess) then
        ntResumeProcess(processhandle);
      {$endif}
    end;

    if bp <> nil then
    begin
      bp^.traceendcondition := strnew(PChar(stopcondition));
      bp^.trace_step_over := stepover;
      bp^.trace_step_over_rep := stepoverrep;
      bp^.trace_no_system := nosystem;
      bp^.trace_stay_inside_module := stay_inside_module;
      if stay_inside_module then
      begin
        bp^.trace_startmodulebase := start_module_base;
        bp^.trace_startmodulesize := start_module_size;
      end;
    end;

    for i := 1 to length(bplist) - 1 do
    begin
      used_debug_register := get_usable_debug_register(breakpoint_trigger);
      if used_debug_register = -1 then exit;

      bpsecondary := AddBreakpoint(bp, bplist[i].address, bplist[i].size,
        breakpoint_trigger, breakpoint_method, bo_BreakAndTrace, used_debug_register,
        nil, 0, nil, frm_tracer, Count);
      bpsecondary.traceendcondition := strnew(PChar(stopcondition));
      bpsecondary.trace_step_over := stepover;
      bpsecondary.trace_no_system := nosystem;
      bpsecondary.trace_stay_inside_module := stay_inside_module;
      if stay_inside_module then
      begin
        bpsecondary.trace_startmodulebase := start_module_base;
        bpsecondary.trace_startmodulesize := start_module_size;
      end;
    end;

  finally
    debugger_cs.leave;
  end;
end;

function t_debuggerthread.find_what_code_accesses(address: uint_ptr;
  found_code_dialog: t_found_code_dialog = nil): tfrm_changed_addresses;
var
  method: t_breakpoint_method;
  frm_changed_addresses: tfrm_changed_addresses;
  used_debug_register: integer;
  i: integer;
  s: string;
  tempaddress: ptruint;
  bp: PBreakpoint;
begin
  Result := nil;
  if found_code_dialog <> nil then
    method := bpm_int3
  else
    method := prefered_breakpoint_method;

  if current_debugger_interface is tdeengvm_debug_interface then
    method := bpm_deengvm_native;

  if current_debugger_interface is tgdb_server_debugger_interface then
    method := bpm_gdb;

  used_debug_register := -1;
  if method = bpm_debug_register then
  begin
    used_debug_register := get_usable_debug_register(bpt_execute);
    if used_debug_register = -1 then
    begin
      if MessageDlg(rs_all_debug_registers_are_used_up_do_you_want_to_use_a_software_bp,
        mtConfirmation, [mbNo, mbYes], 0) = mrYes then
        method := bpm_int3
      else
        exit;
    end;
  end;

  frm_changed_addresses := tfrm_changed_addresses.Create(application);
  frm_changed_addresses.address := address;

  tempaddress := address;
  s := disassemble(tempaddress);

  if default_disassembler.LastDisassembleData.isfloat then
    frm_changed_addresses.cb_display_type.ItemIndex := 4
  else
  if default_disassembler.LastDisassembleData.isfloat64 then
    frm_changed_addresses.cb_display_type.ItemIndex := 5
  else
  begin
    case default_disassembler.LastDisassembleData.datasize of
      1: frm_changed_addresses.cb_display_type.ItemIndex := 0;
      2: frm_changed_addresses.cb_display_type.ItemIndex := 1;
      4: frm_changed_addresses.cb_display_type.ItemIndex := 2;
      8: frm_changed_addresses.cb_display_type.ItemIndex := 3;
    end;
  end;

  if (processhandler.system_architecture = arch_x86) and
    (uppercase(default_disassembler.LastDisassembleData.opcode) = 'RET') then
  begin
    if processhandler.is64Bit then
      s := '[RSP]'
    else
      s := '[ESP]';
  end
  else
  begin
    i := pos('[', s) + 1;
    if i <> 0 then
      s := copy(s, i, pos(']', s) - i)
    else
    begin

      if processhandler.system_architecture = arch_x86 then
      begin
        if processhandler.is64Bit then
          s := 'RDI'
        else
          s := 'EDI';
      end;
    end;
  end;

  if processhandler.system_architecture = arch_arm then
  begin

    if pos('-', s) > 0 then
      s := StringReplace(s, ',', '', [rfReplaceAll])
    else
      s := StringReplace(s, ',', '+', [rfReplaceAll]);

    s := StringReplace(s, '#', '', [rfReplaceAll]);
  end;

  frm_changed_addresses.equation := s;
  frm_changed_addresses.found_code_dialog := found_code_dialog;

  if found_code_dialog = nil then
    frm_changed_addresses.Show;

  bp := AddBreakpoint(nil, address, 1, bpt_execute, method, bo_find_what_code_accesses,
    used_debug_register, nil, 0, frm_changed_addresses);
  if bp <> nil then
  begin
    Inc(bp^.referencecount);
    frm_changed_addresses.breakpoint := bp;
  end;

  Result := frm_changed_addresses;
end;

procedure t_debuggerthread.setbreakpointcondition(bp: PBreakpoint; easymode: boolean;
  script: string);
begin
  debugger_cs.enter;

  try
    if bp^.conditonalbreakpoint.script <> nil then
      StrDispose(bp^.conditonalbreakpoint.script);

    bp^.conditonalbreakpoint.script := strnew(PChar(script));
    bp^.conditonalbreakpoint.easymode := easymode;
  finally
    debugger_cs.leave;
  end;

end;

function t_debuggerthread.getbreakpointcondition(bp: PBreakpoint; var easymode: boolean): pchar;
begin
  debugger_cs.enter;
  Result := bp^.conditonalbreakpoint.script;
  easymode := bp^.conditonalbreakpoint.easymode;
  debugger_cs.leave;
end;

procedure t_debuggerthread.get_breakpoint_addresses(var AddressList: TAddressArray);
var
  i: integer;
begin
  setlength(AddressList, 0);
  debugger_cs.enter;
  setlength(addresslist, breakpoint_list.Count);
  for i := 0 to breakpoint_list.Count - 1 do
    addresslist[i] := PBreakpoint(breakpoint_list[i])^.address;

  debugger_cs.leave;
end;

procedure t_debuggerthread.updatebplist(lv: TListview; showshadow: boolean);
var
  i: integer;
  li: TListitem;
  bp: PBreakpoint;
  s: string;

  showcount: integer;
  selindex: integer;
begin
  if lv.Selected <> nil then
    selindex := lv.selected.index
  else
    selindex := -1;

  lv.items.Clear;

  debugger_cs.enter;

  showcount := 0;
  for i := 0 to breakpoint_list.Count - 1 do
  begin
    bp := PBreakpoint(breakpoint_list[i]);

    if bp^.active or showshadow then
    begin
      Inc(showcount);

      if i < lv.Items.Count then
        li := lv.items[i]
      else
        li := lv.items.add;

      li.Data := bp;
      li.Caption := inttohex(bp^.address, 8);
      li.SubItems.Clear;

      li.SubItems.add(IntToStr(bp^.size));
      li.SubItems.Add(breakpoint_trigger_to_string(bp^.breakpoint_trigger));
      s := breakpoint_method_to_string(bp^.breakpoint_method);
      if bp^.breakpoint_method = bpm_debug_register then
        s := s + ' (' + IntToStr(bp^.debug_register) + ')';

      li.SubItems.Add(s);

      li.SubItems.Add(breakpoint_action_to_string(bp^.breakpoint_action));
      li.SubItems.Add(BoolToStr(bp^.active, rs_yes, rs_no));
      if bp^.markedfordeletion then
        li.SubItems.Add(rs_yes + ' (' + IntToStr(bp^.deletecountdown) + ')');
    end;
  end;

  if selindex >= lv.items.Count then
    selindex := lv.items.Count - 1;

  if (selindex <> -1) then
    lv.Selected := lv.Items[selindex]
  else
    lv.selected := nil;

  if lv.selected <> nil then
    lv.Selected.MakeVisible(False);

  debugger_cs.leave;
end;

procedure t_debuggerthread.set_entry_point_breakpoint;
var
  code, Data: ptruint;
  bp: PBreakpoint;
  oldstate: t_breakpoint_method;
begin
  OutputDebugString('SetEntryPointBreakpoint called');
  if f_needs_to_set_entry_point_breakpoint then
  begin
    f_needs_to_set_entry_point_breakpoint := False;

    OutputDebugString('Initializing symbol handler');
    symhandler.reinitialize(True);

    OutputDebugString('Waiting for symbols loaded');
    symhandler.waitforsymbolsloaded(True);

    OutputDebugString('Fetching entrypoint');
    memory_browser.get_entry_point_and_data_base(code, Data);

    oldstate := prefered_breakpoint_method;
    prefered_breakpoint_method := bpm_int3;

    OutputDebugString('Going to toggle bp');

    try
      bp := toggle_on_execute_breakpoint(code, bpm_int3);

      if bp <> nil then
        bp^.one_time_only := True;
    finally
      prefered_breakpoint_method := oldstate;
    end;

  end;
end;

function t_debuggerthread.set_on_execute_breakpoint(address: ptrUint;
  askforsoftwarebp: boolean = False; tid: dword = 0;
  OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
begin
  Result := set_on_execute_breakpoint(address, prefered_breakpoint_method,
    askforsoftwarebp, tid, OnBreakpoint);
end;

procedure t_debuggerthread.set_dep_policy;
begin
  lua_do_script('executeCodeEx(0,nil,''SetProcessDEPPolicy'',3)');
  has_set_dep_policy := True;
end;

function t_debuggerthread.set_on_execute_breakpoint(address: ptrUint;
  bpm: t_breakpoint_method; askforsoftwarebp: boolean = False; tid: dword = 0;
  OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
var
  i: integer;
  found: boolean;
  originalbyte: byte;
  oldprotect: dword;
  bw, br: PtrUInt;

  usable_debug_reg: integer;

  depflags: dword;
  perm: BOOL;

  timeout: qword;

  ph: THandle;
begin
  if current_debugger_interface is tdeengvm_debug_interface then
    bpm := bpm_deengvm_native;

  found := False;

  Result := nil;
  if bpm = bpm_exception then
  begin
    {$ifdef windows}
    if not processhandler.is64Bit then
    begin

      if assigned(get_process_dep_policy) and assigned(set_process_dep_policy) then
      begin
        ph:=OpenProcess(ifthen<dword>(GetSystemType<=6,$1f0fff, process_all_access),false,processid);
        try
          if get_process_dep_policy(ph, @depflags, @perm) then
          begin
            if (depflags and 1=0) then
            begin

              if perm then raise exception.create(rs_cant_enable_dep);
              depflags:=depflags or 3;

              if MessageDlg(rs_ask_to_enable_nx, mtConfirmation, [mbYes, mbNo], 0)=mrno then exit;

              has_set_dep_policy:=false;
              ExecuteInThread(set_dep_policy);

              timeout:=GetTickCount64+5000;
              while (not has_set_dep_policy) and (gettickcount64<timeout) do
              begin
                if GetCurrentThreadId=MainThreadID then
                  CheckSynchronize(50)
                else
                  sleep(50);
              end;

              if (not has_set_dep_policy) and (messagedlg(rs_dep_setting_timeout, mtWarning, [mbyes, mbno], 0, mbno)=mrno) then exit;

              if get_process_dep_policy(ph, @depflags, @perm) then
              begin
                if (depflags and 1=0) then
                begin
                  if perm then
                    raise exception.create(rs_failed_dep_permanently)
                  else
                    raise exception.create(rs_failed_dep);
                end;
              end
              else raise exception.create(rs_process_sucks_no_dep_support);
            end;
          end
          else
            raise exception.create(rs_failure_getting_dep_information);

        finally
          if (ph<>0) and (ph<>INVALID_HANDLE_VALUE) then
            closehandle(ph);
        end;
      end
      else
        raise exception.create(rs_no_execute_page_exceptions_for_you);
    end;
    {$endif}
  end;

  debugger_cs.enter;
  try

    if bpm = bpm_debug_register then
    begin
      usable_debug_reg := get_usable_debug_register(bpt_execute);

      if usable_debug_reg = -1 then
      begin
        if askforsoftwarebp then
        begin
          if not (dbc_software_breakpoint in current_debugger_interface.debugger_capabilities) then
          begin
            MessageDlg(rs_out_of_hw_breakpoints, mtError, [mbOK], 0);
            exit;
          end
          else
          begin
            if MessageDlg(
              rs_all_debug_registers_are_used_up_do_you_want_to_use_a_software_bp,
              mtConfirmation, [mbNo, mbYes], 0) = mrYes then
            begin
              if readProcessMemory(processhandle, pointer(address), @originalbyte, 1, br) then
                bpm := bpm_int3
              else
                raise Exception.Create(
                  rs_unreadable_memory_unable_to_set_software_breakpoint);
            end
            else
              exit;
          end;

        end
        else
        begin
          if not (dbc_software_breakpoint in current_debugger_interface.debugger_capabilities) then
            exit;
          bpm := bpm_int3;
        end;
      end;
    end;

    Result := AddBreakpoint(nil, address, 1, bpt_execute, bpm, bo_Break,
      usable_debug_reg, nil, tid, nil, nil, 0, nil, OnBreakpoint);
  finally
    debugger_cs.leave;
  end;
end;

function t_debuggerthread.set_on_write_breakpoint(address: ptrUint; size: integer;
  tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
begin
  Result := set_on_write_breakpoint(address, size, prefered_breakpoint_method, tid, OnBreakpoint);
end;

function t_debuggerthread.set_on_write_breakpoint(address: ptrUint; size: integer;
  bpm: t_breakpoint_method; tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
var
  i: integer;
  found: boolean;
  originalbyte: byte;
  oldprotect, bw, br: dword;

  usable_debug_reg: integer;
  bplist: t_breakpoint_split_array;
begin
  if current_debugger_interface is tdeengvm_debug_interface then
    bpm := bpm_deengvm_native;

  found := False;

  Result := nil;

  debugger_cs.enter;
  try

    if bpm = bpm_int3 then
      bpm := bpm_debug_register;

    if bpm = bpm_debug_register then
    begin
      usable_debug_reg := get_usable_debug_register(bpt_write);

      if usable_debug_reg = -1 then
        raise Exception.Create(rs_all_debug_registers_are_used_up);

      setlength(bplist, 0);
      get_breakpoint_list(address, size, bplist);

      Result := AddBreakpoint(nil, bplist[0].address, bplist[0].size, bpt_write,
        bpm, bo_Break, usable_debug_reg, nil, tid, nil, nil, 0, nil, OnBreakpoint);
      for i := 1 to length(bplist) - 1 do
      begin
        usable_debug_reg := get_usable_debug_register(bpt_write);
        if usable_debug_reg = -1 then exit;
        AddBreakpoint(Result, bplist[i].address, bplist[i].size, bpt_write,
          bpm, bo_Break, usable_debug_reg, nil, tid, nil, nil, 0, nil, OnBreakpoint);
      end;
    end
    else
      Result := AddBreakpoint(nil, address, size, bpt_write, bpm, bo_Break, -1,
        nil, 0, nil, nil, 0, nil, OnBreakpoint);

  finally
    debugger_cs.leave;
  end;

end;

function t_debuggerthread.set_on_access_breakpoint(address: ptrUint; size: integer;
  tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
begin
  Result := set_on_access_breakpoint(address, size, prefered_breakpoint_method, tid, OnBreakpoint);
end;

function t_debuggerthread.set_on_access_breakpoint(address: ptrUint; size: integer;
  bpm: t_breakpoint_method; tid: dword = 0; OnBreakpoint: t_breakpoint_event = nil): PBreakpoint;
var
  i: integer;
  found: boolean;
  originalbyte: byte;
  oldprotect, bw, br: dword;

  usable_debug_reg: integer;
  bplist: t_breakpoint_split_array;
begin
  if current_debugger_interface is tdeengvm_debug_interface then
    bpm := bpm_deengvm_native;

  found := False;

  Result := nil;

  debugger_cs.enter;
  try

    setlength(bplist, 0);
    if bpm = bpm_int3 then
      bpm := bpm_debug_register;

    if bpm = bpm_debug_register then
    begin
      usable_debug_reg := get_usable_debug_register(bpt_access);
      if usable_debug_reg = -1 then
        raise Exception.Create(rs_all_debug_registers_are_used_up);

      get_breakpoint_list(address, size, bplist);

      Result := AddBreakpoint(nil, bplist[0].address, bplist[0].size, bpt_access,
        bpm_debug_register, bo_Break, usable_debug_reg, nil, tid, nil, nil, 0, nil, OnBreakpoint);
      for i := 1 to length(bplist) - 1 do
      begin
        usable_debug_reg := get_usable_debug_register(bpt_access);
        if usable_debug_reg = -1 then exit;
        AddBreakpoint(Result, bplist[i].address, bplist[i].size, bpt_access,
          bpm_debug_register, bo_Break, usable_debug_reg, nil, tid, nil, nil, 0, nil, OnBreakpoint);
      end;
    end
    else
      Result := AddBreakpoint(nil, address, size, bpt_access, bpm,
        bo_Break, -1, nil, 0, nil, nil, 0, nil, OnBreakpoint);

  finally
    debugger_cs.leave;
  end;

end;

function t_debuggerthread.toggle_on_execute_breakpoint(address: ptrUint;
  breakpoint_method: t_breakpoint_method; tid: dword = 0): PBreakpoint;
var
  i: integer;
  found: boolean;
  originalbyte: byte;
  oldprotect: dword;
  bw, br: PtrUInt;

  usable_debug_reg: integer;
  method: t_breakpoint_method;
begin
  if current_debugger_interface is tdeengvm_debug_interface then
    breakpoint_method := bpm_deengvm_native;

  if current_debugger_interface is tgdb_server_debugger_interface then
    breakpoint_method := bpm_gdb;

  found := False;

  Result := nil;

  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
      if (PBreakpoint(breakpoint_list[i])^.address = address) and
        (PBreakpoint(breakpoint_list[i])^.breakpoint_trigger = bpt_execute) and
        ((PBreakpoint(breakpoint_list[i])^.breakpoint_action = bo_break) or
        (PBreakpoint(breakpoint_list[i])^.breakpoint_action = bo_ChangeRegister) or
        (PBreakpoint(breakpoint_list[i])^.breakpoint_action = bo_change_register_ex)) and
        (PBreakpoint(breakpoint_list[i])^.active) then
      begin
        found := True;
        remove_breakpoint(PBreakpoint(breakpoint_list[i]));

      end;

    if not found then
    begin
      method := breakpoint_method;

      if method = bpm_debug_register then
      begin
        usable_debug_reg := get_usable_debug_register(bpt_execute);

        if usable_debug_reg = -1 then
        begin

          if not (dbc_software_breakpoint in current_debugger_interface.debugger_capabilities) then
          begin
            MessageDlg(rs_out_of_hw_breakpoints, mtError, [mbOK], 0);
            exit;
          end
          else
          begin
            if MessageDlg(rs_all_debug_registers_are_used_up_do_you_want_to_use_a_software_bp,
              mtConfirmation, [mbNo, mbYes], 0) = mrYes then
            begin
              if readProcessMemory(processhandle, pointer(address), @originalbyte, 1, br) then
                method := bpm_int3
              else
                raise Exception.Create(rs_unreadable_memory_unable_to_set_software_breakpoint);
            end
            else
              exit;
          end;

        end;
      end;

      Result := AddBreakpoint(nil, address, 1, bpt_execute, method, bo_Break,
        usable_debug_reg, nil, tid);
    end;

  finally
    debugger_cs.leave;
  end;
end;

function t_debuggerthread.getrealbyte(address: ptrUint): byte;
var
  bp: PBreakpoint;
begin
  Result := $cc;

  bp := is_breakpoint(address);
  if bp <> nil then
  begin
    if bp^.breakpoint_method = bpm_int3 then
      Result := bp^.originalbyte;
  end;
end;

function t_debuggerthread.is_breakpoint(address: uint_ptr; address2: uint_ptr = 0;
  includeinactive: boolean = False): PBreakpoint;
var
  i, j, k: integer;
begin
  Result := nil;

  if address2 = 0 then
    j := 0
  else
    j := address2 - address;

  debugger_cs.enter;
  try
    for i := 0 to breakpoint_list.Count - 1 do
    begin
      if PBreakpoint(breakpoint_list[i])^.markedfordeletion then continue;

      for k := 0 to j do
      begin
        if (InRangeX(address + k, PBreakpoint(breakpoint_list[i])^.address,
          PBreakpoint(breakpoint_list[i])^.address + PBreakpoint(breakpoint_list[i])^.size - 1)) and
          (includeinactive or (PBreakpoint(breakpoint_list[i])^.active)) then
        begin
          Result := PBreakpoint(breakpoint_list[i]);
          exit;
        end;

      end;
    end;
  finally
    debugger_cs.leave;
  end;
end;

procedure t_debuggerthread.continue_debugging(continue_option: t_continue_option;
  runtill_address: ptrUint = 0; handled: boolean = True);
var
  bp: PBreakpoint;
  ct: t_debug_thread_handler;
begin

  ct := fcurrentThread;
  if ct <> nil then
  begin

    if ct.is_waiting_to_continue then
    begin
      fcurrentThread := nil;

      case continue_option of
        co_run, co_stepinto, co_stepover: ct.continue_debugging(continue_option, handled);
        co_runtill:
        begin

          debugger_cs.enter;
          try
            bp := is_breakpoint(runtill_address);
            if bp <> nil then
            begin
              if bp^.breakpoint_trigger = bpt_execute then
              begin
                if (bp^.ThreadID <> 0) and (bp^.ThreadID <> ct.ThreadId) then
                  bp^.ThreadId := 0;
              end
              else
                bp := nil;
            end;

            if bp = nil then
            begin
              bp := set_on_execute_breakpoint(runtill_address, False, ct.threadid);

              if bp = nil then
                exit;

              bp^.one_time_only := True;
              bp^.step_over_bp := True;
            end;

          finally
            debugger_cs.leave;

          end;
          ct.continue_debugging(co_run);
        end;

        else
          ct.continue_debugging(continue_option);
      end;

    end;
  end;
end;

procedure t_debuggerthread.wait_till_attached_or_error;
var
  i: integer;
  Result: TWaitResult;
  mresult: TModalResult;
  starttime: qword;
  currentloopstarttime: qword;
  timeout: dword;

  user_wants_to_attach: boolean;

  frm_debugger_attach_timeout: tfrm_debugger_attach_timeout;

  seconds: dword;

  currenttime: qword;
begin

  {$ifdef DEBUGDEBUGGER}
    timeout:=$FFFFFFFF;
  {$else}
  timeout := 5000;
  {$endif}

  OutputDebugString('WaitTillAttachedOrError');
  Result := wrTimeout;

  user_wants_to_attach := True;
  while user_wants_to_attach do
  begin
    starttime := GetTickCount64;

    while (gettickcount64 - starttime) <= timeout do
    begin

      currentloopstarttime := GetTickCount64;
      while CheckSynchronize and ((GetTickCount64 - currentloopstarttime) < 50) do
      begin
        OutputDebugString('After CheckSynchronize');

      end;

      Result := on_attach_event.WaitFor(50);

      if Result = wrSignaled then break;
    end;

    currenttime := GetTickCount64;

    if (currenttime - starttime) < timeout then
      asm
        NOP
      end;

    if Result <> wrSignaled then
    begin
      frm_debugger_attach_timeout := tfrm_debugger_attach_timeout.Create(application);
      frm_debugger_attach_timeout.event := on_attach_event;

      mresult := frm_debugger_attach_timeout.ShowModal;
      frm_debugger_attach_timeout.Free;

      if mresult = mrAbort then
        raise e_debugger_attach_exception.Create(rs_debugger_attach_aborted);

      if mresult = mrOk then break;

      user_wants_to_attach := mresult <> mrCancel;
    end
    else
      break;

  end;

  Result := on_attach_event.WaitFor(50);
  if Result <> wrSignaled then
  begin
    raise Exception.Create(rs_debugger_failed_to_attach);
  end;

  if delay_after_debugger_attach > 0 then
  begin
    starttime := gettickcount;
    seconds := starttime;
    while gettickcount < starttime + delay_after_debugger_attach do
    begin
      CheckSynchronize(100);

      if gettickcount > seconds + 1000 then
      begin
        seconds := seconds + 1000;
        beep;
      end;
    end;
    beep;
  end;

  OutputDebugString(format('WaitTillAttachedOrError exit. Took %.2f seconds',
    [(gettickcount64 - starttime) / 1000]));

  if terminated then
  begin
    OutputDebugString('debuggerthread was terminated. Reason: ' +
      current_debugger_interface.errorstring);

    if current_debugger_interface.errorstring = '' then
      raise Exception.Create(rs_debugger_failed_to_attach)
    else
      raise Exception.Create(current_debugger_interface.errorstring);

  end;
end;

procedure t_debuggerthread.lock_settings;
begin
  form_settings.set_note_about_debugger_interfaces;
end;

procedure t_debuggerthread.deengvm_stepping_lost(Sender: TObject);
begin

end;

procedure t_debuggerthread.sync_free_gui_object;
begin
  gui_object_to_free.Free;
  gui_object_to_free := nil;
end;

procedure t_debuggerthread.vmware_running_ask_launch;
begin
  launchanyhow := MessageDlg(rs_vm_ware_is_running_iptbad, mtWarning, [mbYes, mbNo], 0) = mrYes;
end;

procedure t_debuggerthread.default_constructorcode;
var
  host: string;
  port: word;
begin
  debugger_cs := t_gui_safe_critical_section.Create;
  on_attach_event := TEvent.Create(nil, True, False, '');
  on_continue_event := Tevent.Create(nil, True, False, '');
  threadlist := TList.Create;
  breakpoint_list := TList.Create;
  eventhandler := t_debug_event_handler.Create(self, on_attach_event,
    on_continue_event, breakpoint_list, threadlist, debugger_cs);

  handle_breakpoints := form_settings.cb_handle_breakpoints.Checked;
  hide_debugger := form_settings.checkbox1.Checked;

  anormalusermodedebuggerinterface.anormal_hide_debugger := hide_debugger;
  can_use_debug_regs := form_settings.rb_debug_as_breakpoint.Checked;

  try
    if getconnection <> nil then
      current_debugger_interface := t_network_debugger_interface.Create
    else
    begin

      {$ifdef windows}
      if anormal_stealth_mode then
        current_debugger_interface:=t_anormal_usermode_debugger_interface.create
      else if form_settings.cb_use_anormal_debugger.checked then
        current_debugger_interface:=t_anormal_usermode_debugger_interface.create
      else if form_settings.cb_use_windows_debugger.checked then
        current_debugger_interface:=t_windows_debugger_interface.create
      else if form_settings.cb_use_veh_debugger.checked then
        current_debugger_interface:=tveh_debug_interface.create
      else if False then
      begin

        if not dbk_loaded then
          current_debugger_interface:=t_anormal_usermode_debugger_interface.create
        else
        begin
          global_debug:=form_settings.cb_global_debug.checked;
          current_debugger_interface:=t_kernel_debug_interface.create;
        end;
      end
      else if form_settings.cb_use_deengvm_debugger.checked then
      begin

        if not dbk_loaded then
          current_debugger_interface:=t_anormal_usermode_debugger_interface.create
        else
        begin
          current_debugger_interface:=tdeengvm_debug_interface.create;
          tdeengvm_debug_interface(current_debugger_interface).on_steppingthread_loss:=deengvm_stepping_lost;
        end;
      end
      else
      {$endif}
      if form_settings.cb_use_gdb_server.Checked then
      begin

        if (current_debugger_interface = nil) or
          (not (current_debugger_interface is tgdb_server_debugger_interface)) then
        begin
          outputdebugstring('Using GDBServer debugger interface');
          if form_settings.cb_launch_gdb_server.Checked then
          begin
            port := StrToInt(form_settings.edt_gdb_port.Text);
            current_debugger_interface :=
              tgdb_server_debugger_interface.create_and_connect(form_settings.edt_gdb_server_command.Text,
              'localhost', port);
          end
          else
          begin

            if get_gdb_host_and_port(host, port) then
              current_debugger_interface :=
                tgdb_server_debugger_interface.connect_to_existing_server(host, port)
            else
              raise Exception.Create('Connect canceled');

          end;
        end;
      end
      {$ifdef darwin}
      else
      begin
        if (form_settings.cb_use_rosetta_debugserver.checked) and isProcessTranslated(processid) then
        begin
          processhandler.system_architecture:=arch_x86;

          skip_virtual_protect_ex:=true;
          gdb_write_process_memory_code_only:=true;
          port:=strtoint(form_settings.edt_rosetta_debugserver_port.Text);
          current_debugger_interface:=tgdb_server_debugger_interface.create_and_connect(form_settings.edt_rosetta_debugserver_launch_command.Text, 'localhost', port);
        end
        else
        begin
          outputdebugstring('Setting the CurrentDebuggerInterface to the MacException Debug interface');
          current_debugger_interface:=TMacExceptionDebugInterface.create;
        end;
      end;
      {$endif}
    end;
  except
    neverstarted := True;
    raise;
  end;

  if form_debug_strings = nil then
    form_debug_strings := t_form_debug_strings.Create(application);

  form_debug_strings.listbox1.Clear;
end;

constructor t_debuggerthread.my_create2(filename: string; parameters: string;
  breakonentry: boolean = True); overload;
begin
  inherited Create(True);
  default_constructorcode;

  if not (dbc_break_on_entry in current_debugger_interface.debugger_capabilities) then
  begin
    MessageDlg(Format(rs_this_debugger_interface_doesn_t_support_break_on_entry_yet,
      [current_debugger_interface.Name]), mtError, [mbOK], 0);
    terminate;
    start;
    exit;
  end;

  fRunning := True;

  createProcess := True;
  self.filename := filename;
  self.parameters := parameters;
  self.f_needs_to_set_entry_point_breakpoint := breakonentry;

  start;
  wait_till_attached_or_error;

  if not terminated then
  begin
    processhandler.Open;
    lock_settings;
  end;
end;

constructor t_debuggerthread.my_create2(processID: THandle);
begin
  pid := processID;
  default_constructorcode;

  createProcess := False;
  fRunning := True;
  lock_settings;

  inherited Create(True);

  Start;
  wait_till_attached_or_error;

  if not terminated then lock_settings;
end;

destructor t_debuggerthread.Destroy;
var
  i: integer;
begin
  if not neverstarted then
  begin
    terminate;
    waitfor;
  end;

  {$IFDEF WINDOWS}
  if fulliptlog<>nil then
    freememandnil(fulliptlog);
  {$ENDIF}

  if on_attach_event <> nil then
  begin
    on_attach_event.SetEvent;
    FreeAndNil(on_attach_event);
  end;

  if threadlist <> nil then
  begin
    for i := 0 to threadlist.Count - 1 do
      t_debug_thread_handler(threadlist.Items[i]).Free;
    FreeAndNil(threadlist);
  end;

  if breakpoint_list <> nil then
  begin
    for i := 0 to breakpoint_list.Count - 1 do
      freemem(breakpoint_list.Items[i]);

    FreeAndNil(breakpoint_list);
  end;

  if debugger_cs <> nil then
    FreeAndNil(debugger_cs);

  if eventhandler <> nil then
    FreeAndNil(eventhandler);

  inherited Destroy;
end;

end.
