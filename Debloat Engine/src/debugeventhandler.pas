unit debugeventhandler;

{$MODE Delphi}

interface

uses

  {$ifdef windows}
  jwawindows, Windows, win32proc,
  {$endif}
  Classes, SysUtils, syncobjs, GuiSafeCriticalSection,
  disassembler, CEFuncProc, newkernelhandler, debuggertypedefinitions, frmTracerUnit,
  DebuggerInterfaceAPIWrapper, lua, lauxlib, lualib,
  tracerIgnore, BreakpointTypeDef, LCLProc,
  contexthandler {$ifdef darwin}
  ,macport, macportdefines
  {$endif};

type
  t_context_fields = (cf_all, cf_debug, cf_registers, cf_float);

  t_debug_thread_handler = class;
  t_handle_break_event = function(Sender: t_debug_thread_handler;
    bp: PBreakpoint): boolean of object;

  t_debug_event_handler = class;

  t_debug_thread_handler = class
  private
    debuggerthread: TObject;
    debugger_cs: t_gui_safe_critical_section;

    on_attach_event: TEvent;
    on_continue_event: TEvent;
    realcontextpointer: pointer;
    threadlist: TList;
    breakpoint_list: TList;
    continue_option: t_continue_option;
    continue_handled: boolean;

    set_int3_back: boolean;
    int3setback_address: ptrUint;
    int3_set_back_bp: PBreakpoint;

    expected_undefined_breakpoint: ptruint;
    set_int1_back: boolean;
    int1_set_back_bp: PBreakpoint;

    singlestepping: boolean;

    is_branch_mapping: boolean;
    branch_mapping_disabled: qword;

    is_tracing: boolean;
    tracecount: integer;
    trace_window: tfrm_tracer;
    trace_quit_condition: string;
    trace_step_over: boolean;
    trace_step_over_rep: boolean;
    trace_last_instruction_was_rep: boolean;
    trace_no_system: boolean;
    trace_stay_inside_module: boolean;
    trace_startmodulebase: ptruint;
    trace_startmodulesize: dword;

    unhandled_exception: boolean;
    unhandled_exception_code: dword;

    waiting_to_continue: boolean;

    debug_event_string: string;
    secondcreateprocesanormalevent: boolean;

    temporary_disabled_exception_breakpoints: TList;
    break_address: ptruint;

    current_bp: PBreakpoint;
    deengvm_current_cr3: qword;

    f_on_handle_break_async: t_handle_break_event;

    last_context: PContext;

    hasiptlog: boolean;
    lastiptlog: pointer;
    lastiptlogsize: integer;

    function check_if_condition_is_met(bp: PBreakpoint; script: string = ''): boolean;
    function in_no_break_list: boolean;

    function handle_access_violation_debug_event(debugEvent: TDEBUGEVENT;
      var dwContinueStatus: dword): boolean;
    function handle_exception_debug_event(debugEvent: TDEBUGEVENT;
      var dwContinueStatus: dword): boolean;
    function CreateThreadDebugEvent(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    function CreateProcessDebugEvent(debugEvent: TDEBUGEVENT;
      var dwContinueStatus: dword): boolean;
    function ExitThreadDebugEvent(debugevent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    function ExitProcessDebugEvent(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    function LoadDLLDebugEvent(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    function UnloadDLLDebugEvent(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    function OutputDebugStringEvent(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    function RipEvent(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    function handle_unknown_event(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;

    function dispatch_breakpoint(address: uint_ptr; debugreg: integer;
      var dwContinueStatus: dword): boolean;
    function singleStep(var dwContinueStatus: dword): boolean;

    procedure modify_registers(bp: PBreakpoint);
    procedure trace_window_add_record;
    procedure remove_all_tracer_step_over_breakpoints;
    procedure handle_trace;
    procedure map_branch;
    procedure HandleBreak(bp: PBreakpoint; var dwContinueStatus: dword);
    procedure continue_from_breakpoint(bp: PBreakpoint; continue_option: t_continue_option;
      is_tracer_step_over: boolean = False);
    function enable_original_breakpoint_after_this_breakpoint_for_this_thread(bp: Pbreakpoint;
      original_breakpoint: PBreakpoint): boolean;

    procedure found_code_dialog_add_record;
    procedure frmchangedaddresses_add_record;

    procedure visualize_break;
    procedure add_debug_event_string;

    function changedcontext: boolean;
  public
    isHandled: boolean;
    needstocleanup: boolean;
    ProcessId: dword;
    ThreadId: dword;
    handle: THandle;

    debug_registers_used_by_ce: byte;
    context: PContext;
    contexthandler: t_context_info;
    context_dr6: p_context_element_register;
    {$ifdef windows}
    _contextsize: integer;
    {$endif}

    fissuspended: boolean;

    procedure update_memory_browser_context;
    procedure start_branch_map;
    procedure stop_branch_map;
    procedure tracer_quit;
    procedure suspend;
    procedure resume;
    procedure fill_context;
    procedure setContext(fields: t_context_fields = cf_all);
    procedure break_thread;
    procedure clear_debug_registers;
    procedure continue_debugging(continue_option: t_continue_option; handled: boolean = True);

    {$IFDEF WINDOWS}
    function get_last_ipt_log(out log: pointer; out size: integer): boolean;
    {$ENDIF}

    constructor Create(debuggerthread: TObject; attachEvent: Tevent;
      continue_event: Tevent; breakpoint_list: TList; threadlist: TList;
      debugger_cs: t_gui_safe_critical_section);
    destructor Destroy; override;

    property is_single_stepping: boolean read singlestepping;
    property is_waiting_to_continue: boolean read waiting_to_continue;
    property is_unhandled_exception: boolean read unhandled_exception;
    property last_unhandled_exception_code: dword read unhandled_exception_code;
    property on_handle_break_async: t_handle_break_event
      read f_on_handle_break_async write f_on_handle_break_async;
    property issuspended: boolean read fissuspended;
  end;

  t_debug_event_handler = class
  private
    debuggerthread: TObject;
    debugger_cs: t_gui_safe_critical_section;
    f_on_attach_event: TEvent;
    f_on_continue_event: TEvent;
    breakpoint_list: TList;
    threadlist: TList;

    currentdebug_event: TDEBUGEVENT;
    procedure updatethreadlist;
    procedure update_debug_event_window;
  public
    function HandleDebugEvent(debugEvent: TDEBUGEVENT; var dwContinueStatus: dword): boolean;
    constructor Create(debuggerthread: TObject; on_attach_event: TEvent;
      on_continue_event: Tevent; breakpoint_list: TList; threadlist: TList;
      debugger_cs: t_gui_safe_critical_section);
  end;

implementation

uses foundcodeunit, DebugHelper, MemoryBrowserFormUnit, frmThreadlistunit,
  NetworkDebuggerInterface,
  frmDebugEventsUnit, formdebugstringsunit, symbolhandler,
  networkInterface, networkInterfaceApi, ProcessHandlerUnit, globals,
  UnexpectedExceptionsHelper, frmcodefilterunit, frmBranchMapperUnit, LuaHandler,
  LazLogger, Dialogs, vmxfunctions, DebuggerInterface, DEENGVMDebuggerInterface,
  anormalusermodedebuggerinterface,
  formChangedAddresses, iptnative, commonTypeDefs, GDBServerDebuggerInterface;

resourcestring
  rs_debug_handle_access_violation_debug_event_now = 'Debug HandleAccessViolationDebugEvent now';
  rs_special_case = 'Special case';

procedure t_debug_thread_handler.frmchangedaddresses_add_record;
var
  address: ptruint;
  haserror: boolean;
  e: t_address_entry;

  s: string;

  f: tfrm_changed_addresses;
begin
  t_debuggerthread(debuggerthread).execlocation := 44;
  {$ifdef darwin}
  outputdebugstring('frmchangedaddresses_AddRecord: Evaluating '+f.equation);
  {$endif}

  f := current_bp^.frm_changed_addresses;
  address := symhandler.get_address_from_name(f.equation, False, haserror, context);

  if not haserror then
  begin
    e := nil;
    {$ifdef cpu64}
    if not processhandler.is64Bit then
      address:=address and $ffffffff;
    {$endif}

    f.address_list_cs.Enter;
    try
      if f.addresslist.GetData(address, e) then
      begin
        Inc(e.Count);
        e.changed := True;
        exit;
      end;

      s := inttohex(address, 8);
      if (f.found_code_dialog = nil) or (f.foundCount < 8) then
      begin
        e := t_address_entry.Create(f);
        e.context := context;
        e.address := address;
        e.Count := 1;
        e.changed := True;
        e.savestack;
        f.addresslist.Add(address, e);
      end;

    finally
      f.address_list_cs.Leave;
    end;

    if e <> nil then
    begin

      {$IFDEF WINDOWS}
      if system_supports_intel_pt and useintelptfordebug and inteliptlogfindwhatroutines then
        hasiptlog:=t_debuggerthread(debuggerthread).get_last_ipt(lastiptlog, lastiptlogsize);

      if hasiptlog then
      begin
        e.ipt.log:=getmem(lastiptlogsize);
        e.ipt.size:=lastiptlogsize;
        CopyMemory(e.ipt.log, lastiptlog, lastiptlogsize);
      end
      else
        e.ipt.log:=nil;
      {$ENDIF}
      f.newRecord := e;

      TThread.Synchronize(TThread.CurrentThread, f.AddRecord);
    end;
  end;
end;

procedure t_debug_thread_handler.found_code_dialog_add_record;
var
  address, address2: ptruint;
  desc: string;
  d: t_disassembler;
  hasAddress: boolean;

  cr: FoundcodeUnit.Tcoderecord;
begin
  if (((current_bp.breakpoint_method = bpm_exception) and not current_bp.markedfordeletion) or
    current_bp.active) and (current_bp.found_code_dialog <> nil) then
  begin
    address := contexthandler.instruction_pointer_register^.getValue(context);
    if current_debugger_interface.watchpoints_trigger_after_execution then
    begin
      if current_bp.breakpoint_method in [bpm_debug_register, bpm_exception, bpm_gdb] then
      begin
        address2 := address;
        d := t_disassembler.Create;
        d.disassemble(address2, desc);
        if processhandler.system_architecture = arch_x86 then
        begin
          if copy(d.LastDisassembleData.opcode, 1, 3) <> 'REP' then
            address := previous_opcode(address, d);
        end
        else
          address := previous_opcode(address, d);

        FreeAndNil(d);
      end;
    end;

    current_bp^.found_code_dialog.seen_address_list_cs.Enter;

    hasAddress := current_bp^.found_code_dialog.seen_address_list.GetData(address, cr);
    if hasAddress then
      cr.hitcount := cr.hitcount + 1;

    current_bp^.found_code_dialog.seen_address_list_cs.Leave;

    if not hasAddress then
    begin
      {$IFDEF WINDOWS}
      if system_supports_intel_pt and useintelptfordebug and inteliptlogfindwhatroutines then
        hasiptlog:=t_debuggerthread(debuggerthread).get_last_ipt(lastiptlog, lastiptlogsize);
      {$ENDIF}

      current_bp^.found_code_dialog.add_record_address := address;
      if hasiptlog then
      begin
        current_bp^.found_code_dialog.iptlog := lastiptlog;
        current_bp^.found_code_dialog.iptlogsize := lastiptlogsize;
      end
      else
        current_bp^.found_code_dialog.iptlog := nil;

      t_debuggerthread(debuggerthread).Synchronize(TThread.CurrentThread,
        current_bp^.found_code_dialog.AddRecord);
    end;
  end;
end;

procedure t_debug_thread_handler.add_debug_event_string;
begin
  t_debuggerthread(debuggerthread).execlocation := 42;

  if form_debug_strings <> nil then
  begin
    form_debug_strings.ListBox1.Items.add(debug_event_string);
    if form_debug_strings.ListBox1.Count > 10000 then
      form_debug_strings.ListBox1.Items.Delete(0);
  end;
end;

procedure t_debug_thread_handler.update_memory_browser_context;
begin
  if memory_browser.Context <> nil then
    freememandnil(memory_browser.context);

  memory_browser.Context := contexthandler.getCopy(context);
end;

procedure t_debug_thread_handler.visualize_break;
begin
  waiting_to_continue := True;

  on_continue_event.ResetEvent;

  t_debuggerthread(debuggerthread).execlocation := 41;
  update_memory_browser_context;

  t_debuggerthread(debuggerthread).execlocation := 411;

  try
    if (current_bp <> nil) and (assigned(current_bp.OnBreakpoint)) then
      waiting_to_continue := current_bp.OnBreakpoint(current_bp, context)
    else
      waiting_to_continue := not lua_on_breakpoint(Self.ThreadId, context);

  except
    on e: Exception do
    begin
      DebugLn('Exception ' + e.Message);

      ShowMessage('Debugger error while handling lua callbacks:' + e.Message);
      DumpExceptionBackTrace;
    end;
  end;

  t_debuggerthread(debuggerthread).execlocation := 412;

  if waiting_to_continue and (t_debuggerthread(debuggerthread).CurrentThread <> nil) then
  begin
    if current_debugger_interface is tdeengvm_debug_interface then
      memory_browser.cr3 := deengvm_current_cr3;

    t_debuggerthread(debuggerthread).execlocation := 413;
    memory_browser.update_debug_context(self.Handle, self.ThreadId, True,
      t_debuggerthread(debuggerthread));
  end;
  t_debuggerthread(debuggerthread).execlocation := 414;

end;

function t_debug_thread_handler.changedcontext: boolean;
begin
  Result := contexthandler.is_different(last_context, context);
end;

procedure t_debug_thread_handler.fill_context;
var
  i: integer;
  c: pointer;

  pb: PByteArray;
begin

  if (handle <> 0) or ((not current_debugger_interface.controls_the_thread_list) and ishandled) then
  begin
    if (handle <> 0) and (not ishandled) and (not fissuspended) then
    begin
      exit;
    end;

    debugger_cs.enter;
    try

      if current_debugger_interface is tgdb_server_debugger_interface then
      begin
        current_debugger_interface.GetThreadContext(handle, PContext(context), isHandled);
        exit;
      end;

      if processhandler.system_architecture = arch_arm then
      begin

        if processhandler.is64Bit then
        begin
          {$ifdef darwin}
          if not processhandler.is_network then
            contexthandler.setcontextflags(context, $ffffffff);

          {$endif}
          DebuggerInterfaceAPIWrapper.get_thread_context_arm64(handle,
            PARM64CONTEXT(context)^, ishandled);
        end
        else
          DebuggerInterfaceAPIWrapper.get_thread_context_arm(handle,
            PARMCONTEXT(context)^, ishandled);
      end
      else
      begin
        contexthandler.setcontextflags(context, CONTEXT_ALL or CONTEXT_EXTENDED_REGISTERS);

        if not DebuggerInterfaceAPIWrapper.getthreadcontext(handle, context^, isHandled) then
        begin
          i := getlasterror;
          outputdebugstring(PChar('getthreadcontext error:' + IntToStr(getlasterror)));
        end;

      end;

      if (current_debugger_interface is t_network_debugger_interface) then
      begin
        if last_context <> nil then
          FreeMemAndNil(last_context);

        last_context := contexthandler.getCopy(context);
      end;

    finally
      debugger_cs.leave;
    end;

  end
  else
    outputdebugstring('fillContext: handle=0');

end;

procedure t_debug_thread_handler.setContext(fields: t_context_fields = cf_all);
var
  i: integer;
begin
  if (handle <> 0) and (not ishandled) and (not fissuspended) then
  begin
    exit;
  end;

  if processhandler.system_architecture = arch_arm then
  begin
    outputdebugstring('TDebugThreadHandler.setThreadContext() for ARM');
    if (handle <> 0) or ((not current_debugger_interface.controls_the_thread_list) and
      ishandled) then
    begin
      debugger_cs.enter;
      if processhandler.is64Bit then
      begin
        {$ifdef darwin}
        PARM64CONTEXT(context)^.ContextFlags:=0;

        if fields in [cf_all, cf_debug] then
          PARM64CONTEXT(context)^.ContextFlags:=PARM64CONTEXT(context)^.ContextFlags or 1;
        {$endif}

        if not DebuggerInterfaceAPIWrapper.set_thread_context_arm64(self.handle,
          PARM64CONTEXT(context)^, isHandled) then
        begin
          outputdebugstring('setthreadcontextarm64 failed');
        end;

      end
      else
      begin
        if not DebuggerInterfaceAPIWrapper.set_thread_context_arm(self.handle,
          PARMCONTEXT(context)^, isHandled) then
        begin

          outputdebugstring('setthreadcontextarm failed');
        end;
      end;
      debugger_cs.leave;
    end;
  end
  else
  begin

    if (handle <> 0) or ((not current_debugger_interface.controls_the_thread_list) and
      ishandled) then
    begin
      debugger_cs.enter;
      try

        {$ifdef windows}
        fields:=cf_all;

        {$endif}
        ;

        case fields of
          cf_all: contexthandler.setcontextflags(context, CONTEXT_ALL or
              CONTEXT_EXTENDED_REGISTERS);
          cf_debug: contexthandler.setcontextflags(context, CONTEXT_DEBUG_REGISTERS);
          cf_float: contexthandler.setcontextflags(context, CONTEXT_FLOATING_POINT or
              CONTEXT_EXTENDED_REGISTERS);
          cf_registers: contexthandler.setcontextflags(context, CONTEXT_INTEGER or
              CONTEXT_CONTROL or CONTEXT_SEGMENTS);
        end;

        if current_debugger_interface is tgdb_server_debugger_interface then
          tgdb_server_debugger_interface(current_debugger_interface).SetThreadContext(
            self.handle, pointer(context), ishandled)
        else
        begin
          if not DebuggerInterfaceAPIWrapper.setthreadcontext(self.handle,
            PCONTEXT(context)^, isHandled) then
          begin
            i := getlasterror;
            outputdebugstring(PChar('setthreadcontext error:' + IntToStr(getlasterror)));
          end;
        end;
      finally
        debugger_cs.leave;
      end;

    end else
      outputdebugstring('fillContext: handle=0');
  end;
end;

procedure t_debug_thread_handler.suspend;
begin
  if handle <> 0 then
  begin
    suspendthread(handle);
    fissuspended := True;
  end;

end;

procedure t_debug_thread_handler.resume;
begin
  if handle <> 0 then
  begin
    resumethread(handle);
    fissuspended := False;
  end;
end;

procedure t_debug_thread_handler.break_thread;
begin
  if dbc_can_use_int1_based_breakpoints in current_debugger_interface.debugger_capabilities then
  begin
    debugger_cs.enter;
    suspend;

    fill_context;
    context^.eflags := eflags_set_tf(context^.eflags, 1);
    SingleStepping := True;

    setContext;
    resume;
    debugger_cs.leave;
  end
  else
    raise Exception.Create('The current debuggerinterface does not support int1 based breakpoints');
end;

procedure t_debug_thread_handler.clear_debug_registers;
begin
  OutputDebugString('clearDebugRegisters');
  if current_debugger_interface.uses_debug_registers then
  begin
    debugger_cs.enter;
    suspend;
    fill_context;
    context^.dr0 := 0;
    context^.dr1 := 0;
    context^.dr2 := 0;
    context^.dr3 := 0;
    context^.dr6 := 0;
    context^.dr7 := 0;
    SingleStepping := True;

    setContext(cf_debug);
    resume;
    debugger_cs.leave;
  end;
end;

function booltoint(b: boolean): integer; inline;
begin
  if b then Result := 1
  else
    Result := 0;
end;

procedure t_debug_thread_handler.modify_registers(bp: PBreakpoint);
var
  fplist: p_register_modification_float_list;
  i, j: integer;
  b: byte;
  n: pointer;

  po, pm, pv: PQWordArray;
  pbo: PQWordArray absolute po;
  pbm: PQWordArray absolute pm;
  pbv: PQWordArray absolute pv;
  contextsize: integer;
  last: integer;
begin
  t_debuggerthread(debuggerthread).execlocation := 36;

  if bp^.breakpoint_action = bo_change_register_ex then
  begin
    contextsize := contexthandler.ContextSize;
    i := 0;

    po := PQWordArray(context);
    pm := bp^.changereg_ex.mask;
    pv := bp^.changereg_ex.context;
    for i := 0 to (contextsize div 8) - 1 do
      po[i] := (po[i] and (not pm[i])) or pv[i];

    last := ((contextsize div 8) - 1) * 8;
    if last < contextsize then
    begin
      for i := last to contextsize - 1 do
        pbo[i] := (pbo[i] and (not pbm[i])) or pbv[i];
    end;
  end
  else
  begin

    if bp.changereg.change_af then
      context^.EFlags := eflags_set_af(context^.Eflags, booltoint(bp.changereg.new_af));
    if bp.changereg.change_cf then
      context^.EFlags := eflags_set_cf(context^.Eflags, booltoint(bp.changereg.new_cf));
    if bp.changereg.change_of then
      context^.EFlags := eflags_set_of(context^.Eflags, booltoint(bp.changereg.new_of));
    if bp.changereg.change_pf then
      context^.EFlags := eflags_set_pf(context^.Eflags, booltoint(bp.changereg.new_pf));
    if bp.changereg.change_sf then
      context^.EFlags := eflags_set_sf(context^.Eflags, booltoint(bp.changereg.new_sf));
    if bp.changereg.change_zf then
      context^.EFlags := eflags_set_zf(context^.Eflags, booltoint(bp.changereg.new_zf));

    if bp.changereg.change_eax then context^.
      {$ifdef cpu64}
rax
      {$else}
        eax
      {$endif}
      := bp.changereg.new_eax;
    if bp.changereg.change_ebx then context^.
      {$ifdef cpu64}
rbx
      {$else}
        ebx
      {$endif}
      := bp.changereg.new_ebx;
    if bp.changereg.change_ecx then context^.
      {$ifdef cpu64}
rcx
      {$else}
        ecx
      {$endif}
      := bp.changereg.new_ecx;
    if bp.changereg.change_edx then context^.
      {$ifdef cpu64}
rdx
      {$else}
        edx
      {$endif}
      := bp.changereg.new_edx;
    if bp.changereg.change_esi then context^.
      {$ifdef cpu64}
rsi
      {$else}
        esi
      {$endif}
      := bp.changereg.new_esi;
    if bp.changereg.change_edi then context^.
      {$ifdef cpu64}
rdi
      {$else}
        edi
      {$endif}
      := bp.changereg.new_edi;
    if bp.changereg.change_esp then context^.
      {$ifdef cpu64}
rsp
      {$else}
        esp
      {$endif}
      := bp.changereg.new_esp;
    if bp.changereg.change_ebp then context^.
      {$ifdef cpu64}
rbp
      {$else}
        ebp
      {$endif}
      := bp.changereg.new_ebp;
    if bp.changereg.change_eip then context^.
      {$ifdef cpu64}
rip
      {$else}
        eip
      {$endif}
      := bp.changereg.new_eip;

    {$ifdef cpu64}
    if bp.changereg.change_r8 then context^.r8:=bp.changereg.new_r8;
    if bp.changereg.change_r9 then context^.r9:=bp.changereg.new_r9;
    if bp.changereg.change_r10 then context^.r10:=bp.changereg.new_r10;
    if bp.changereg.change_r11 then context^.r11:=bp.changereg.new_r11;
    if bp.changereg.change_r12 then context^.r12:=bp.changereg.new_r12;
    if bp.changereg.change_r13 then context^.r13:=bp.changereg.new_r13;
    if bp.changereg.change_r14 then context^.r14:=bp.changereg.new_r14;
    if bp.changereg.change_r15 then context^.r15:=bp.changereg.new_r15;
    {$endif}

    if bp.changereg.change_FP <> 0 then
    begin
      b := bp.changereg.change_FP;
      for i := 0 to 7 do
      begin
        if b and (1 shl i) > 0 then
        begin
          n := pointer(ptruint(@bp.changereg.new_FP0) + 8 * i);
          {$ifdef cpu64}
          copymemory(@context^.FltSave.FloatRegisters[i], n,10);
          {$else}
          copymemory(@context^.ext.FloatRegisters[i], n, 10);
          copymemory(@context^.FloatSave.RegisterArea[10 * i], n, 10);
          {$endif}
        end;
      end;
    end;

    if bp.changereg.change_XMM <> 0 then
    begin
      for i := 0 to
        {$ifdef cpu64}
15
        {$else}
        7
        {$endif}
        do
      begin

        b := (bp.changereg.change_XMM shr (i * 4)) and $f;

        if b > 0 then
        begin
          for j := 0 to 3 do
          begin
            if b and (1 shl j) > 0 then
            begin

              {$ifdef cpu64}
              PXMMFIELDS(@context^.FltSave.XmmRegisters[i])^[j]:=PXMMFIELDS(ptruint(@bp.changereg.new_XMM0)+16*i)^[j];
              {$else}
              PXMMFIELDS(@context^.ext.XMMRegisters[j])^[j] := bp.changereg.new_XMM0[j];
              {$endif}
            end;
          end;
        end;
      end;
    end;
  end;
end;

procedure t_debug_thread_handler.continue_debugging(continue_option: t_continue_option;
  handled: boolean = True);
begin
  if waiting_to_continue then
  begin
    self.continue_option := continue_option;
    self.continue_handled := handled;
    on_continue_event.SetEvent;
  end;

end;

{$IFDEF WINDOWS}
function t_debug_thread_handler.get_last_ipt_log(out log: pointer; out size: integer): boolean;
begin
  result:=false;
  if not hasiptlog then
    hasiptlog:=t_debuggerthread(debuggerthread).get_last_ipt(lastiptlog, lastiptlogsize);

  if hasiptlog then
  begin
    getmem(log, lastiptlogsize);
    size:=lastiptlogsize;
    copymemory(log, lastiptlog,lastiptlogsize);
    result:=true;
  end;
end;
{$ENDIF}

function t_debug_thread_handler.enable_original_breakpoint_after_this_breakpoint_for_this_thread(
  bp: Pbreakpoint; original_breakpoint: PBreakpoint): boolean;
begin
  Result := True;
  t_debuggerthread(debuggerthread).execlocation := 40;
  debugger_cs.enter;
  if bp.active then
  begin
    Dec(original_breakpoint.referencecount);
    Result := t_debuggerthread(debuggerthread).SetBreakpoint(original_breakpoint, self);
  end;
  debugger_cs.leave;
end;

procedure t_debug_thread_handler.continue_from_breakpoint(bp: PBreakpoint;
  continue_option: t_continue_option; is_tracer_step_over: boolean = False);
var
  oldprotect: dword;
  bw: PtrUInt;
  d: t_disassembler = nil;
  nexteip: ptruint;
  t: string;

  b: PBreakpoint = nil;

  pc: ptruint;
  c: tce_connection;
  vpe: boolean;
begin
  t_debuggerthread(debuggerthread).execlocation := 39;
  debugger_cs.enter;

  if (processhandler.system_architecture = arch_x86) and
    current_debugger_interface.uses_debug_registers then
    context^.EFlags := eflags_set_tf(context^.EFlags, 0);

  {$ifdef darwin}
  if (processhandler.system_architecture=arch_arm) and processhandler.is64Bit and (not set_int1_back) then
    parm64context(context)^.debugstate.mdscr_el1:=0;
  {$endif}

  try
    if (bp <> nil) then
    begin

      if (bp.breakpoint_method = bpm_int3) then
      begin

        vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(Processhandle,
          pointer(bp.address), 1, PAGE_EXECUTE_READWRITE, oldprotect);
        WriteProcessMemory(processhandle, pointer(bp.address), @bp.originalbyte, 1, bw);
        if vpe then
          VirtualProtectEx(Processhandle, pointer(bp.address), 1, oldprotect, oldprotect);

        if (not bp.markedfordeletion) and (not bp.one_time_only) then
        begin
          context^.EFlags := eflags_set_tf(context^.EFlags, 1);
          set_int3_back := True;
          int3setback_address := bp.address;
          int3_set_back_bp := bp;

        end;
      end
      else
      begin

        if (current_debugger_interface is t_network_debugger_interface) and
          (processhandler.system_architecture = arch_arm) then
        begin

          if bp.active then
            t_debuggerthread(debuggerthread).unset_breakpoint(bp, nil, ThreadId);

          if not bp.markedfordeletion then
          begin
            set_int1_back := True;
            int1_set_back_bp := bp;
            t_network_debugger_interface(
              current_debugger_interface).single_step_next_continue := True;
          end;
        end;

        {$ifdef cpu32}

        if (WindowsVersion=wvXP) then
        begin
          if not (current_debugger_interface is t_kernel_debug_interface) then
          begin

            if (bp.breakpoint_trigger=bpt_execute) and (not bp.markedfordeletion) then
            begin
              context^.Dr6:=0;
              setContext;
              t_debuggerthread(debuggerthread).unset_breakpoint(bp);

              set_int1_back:=true;
              context^.EFlags:=eflags_set_tf(context^.EFlags,1);
              int1_set_back_bp:=bp;
            end;
          end;
        end;
        {$endif}
      end;

      if (not singlestepping) and ((bp.ThreadID <> 0) and (bp.threadid <> self.ThreadId)) then
      begin

        if dbc_can_use_int1_based_breakpoints in
          current_debugger_interface.debugger_capabilities then
          context^.EFlags := eflags_set_rf(context^.EFlags, 1);

        exit;
      end;
    end;

    case continue_option of
      co_run, co_runtill:
      begin

        singlestepping := False;

        if (bp = nil) or (bp.breakpoint_method = bpm_debug_register) then
        begin

          if dbc_can_use_int1_based_breakpoints in
            current_debugger_interface.debugger_capabilities then
            context^.EFlags := eflags_set_rf(context^.EFlags, 1);
        end
        else
        begin
          OutputDebugString('co_run without breakpoint. (this is ok)');
        end;

      end;

      co_stepinto, co_stepover:
      begin

        if (current_debugger_interface is t_network_debugger_interface) and
          (not (dbc_can_use_int1_based_breakpoints in current_debugger_interface.debugger_capabilities))
        then
          t_network_debugger_interface(current_debugger_interface).single_step_next_continue := True;

        singlestepping := True;

        if ProcessHandler.system_architecture = arch_x86 then
        begin
          if (bp = nil) or (bp.breakpoint_method = bpm_debug_register) then
            if dbc_can_use_int1_based_breakpoints in
              current_debugger_interface.debugger_capabilities then
              context^.EFlags := eflags_set_rf(context^.EFlags, 1);
        end;

        if continue_option = co_stepinto then
        begin
          {$ifdef darwin}
          if (processhandler.system_architecture=arch_arm) and processhandler.is64Bit then
          begin
            parm64context(context)^.debugstate.mdscr_el1:=1;
            setContext;
          end
          else
          {$endif}
          if dbc_can_use_int1_based_breakpoints in
            current_debugger_interface.debugger_capabilities then
            context^.EFlags := eflags_set_tf(context^.EFlags, 1);
        end
        else
        begin

          d := t_disassembler.Create;

          nexteip := contexthandler.instruction_pointer_register^.getValue(context);
          d.disassemble(nexteip, t);
          if d.LastDisassembleData.iscall or d.LastDisassembleData.isrep then
          begin

            if current_debugger_interface.uses_debug_registers then
              setContext;

            b := t_debuggerthread(debuggerthread).set_on_execute_breakpoint(nexteip,
              False, ThreadId);
            if b <> nil then
            begin
              b.one_time_only := True;
              b.is_tracer_step_over := is_tracer_step_over;
            end;

            if (current_debugger_interface is tdeengvm_debug_interface) or
              (current_debugger_interface is tgdb_server_debugger_interface) then
              singlestepping := False;

            if (current_debugger_interface is t_network_debugger_interface) and
              (ProcessHandler.system_architecture = arch_x86) then
              singlestepping := False;

          end
          else
          begin
            {$ifdef darwin}
            if (processhandler.system_architecture=arch_arm) and processhandler.is64Bit then
              parm64context(context)^.debugstate.mdscr_el1:=1
            else
            {$endif}
            if dbc_can_use_int1_based_breakpoints in
              current_debugger_interface.debugger_capabilities then
              context^.EFlags := eflags_set_tf(context^.EFlags, 1);
          end;

          FreeAndNil(d);

        end;
      end;

    end;
  finally
    {$ifdef cpu32}
    if not (current_debugger_interface is t_kernel_debug_interface) then
    begin
      if set_int1_back then
      begin
        eflags_set_tf(context^.Eflags,1);
        eflags_set_rf(context^.Eflags,0);
      end;
    end;
    {$endif}

    if (bp <> nil) and (not bp.active) then
    begin

      if bp.breakpoint_method = bpm_debug_register then
      begin
        if processhandler.system_architecture = arch_x86 then
        begin
          context^.Dr6 := 0;
          setContext(cf_debug);
          t_debuggerthread(debuggerthread).unset_breakpoint(bp, context, threadid);
        end;
      end;
    end;

    debugger_cs.leave;
  end;
end;

procedure t_debug_thread_handler.map_branch;
var
  hasid: boolean;
  b: byte = 0;
begin
  if is_branch_mapping and (frm_branch_mapper <> nil) then
  begin
    frm_branch_mapper.mapmrew.beginread;
    hasid := frm_branch_mapper.map.hasID(context^.
      {$ifdef cpu64}
rip
      {$else}
      eip
      {$endif}
      );
    frm_branch_mapper.mapmrew.endread;

    if branch_mapping_disabled = 0 then
      context^.EFlags := eflags_set_tf(context^.EFlags, 1);

    if hasid then exit;

    frm_branch_mapper.mapmrew.beginwrite;
    if not frm_branch_mapper.map.hasID(context^.
      {$ifdef cpu64}
rip
      {$else}
      eip
      {$endif}
      ) then
      frm_branch_mapper.map.Add(context^.
        {$ifdef cpu64}
rip
        {$else}
        eip
        {$endif}
        , b);

    frm_branch_mapper.mapmrew.endwrite;
  end;
end;

procedure t_debug_thread_handler.start_branch_map;
begin
  if dbc_can_use_int1_based_breakpoints in current_debugger_interface.debugger_capabilities then
  begin
    suspend;
    fill_context;
    context^.Dr7 := context^.Dr7 or $300;
    context^.EFlags := context^.EFlags or EFLAGS_TF;
    setContext;
    is_branch_mapping := True;
    branch_mapping_disabled := 0;
    resume;
  end
  else
    raise Exception.Create('StartBranchMap can not function with this debugger interface');

end;

procedure t_debug_thread_handler.stop_branch_map;
begin
  if dbc_can_use_int1_based_breakpoints in current_debugger_interface.debugger_capabilities then
  begin
    suspend;
    fill_context;
    context^.Dr7 := context^.Dr7 and (not $300);
    context^.EFlags := context^.EFlags and (not EFLAGS_TF);
    setContext;
    branch_mapping_disabled := getTickCount64;
    resume;
  end;
end;

procedure t_debug_thread_handler.tracer_quit;
begin
  trace_window := nil;

  if is_tracing then
  begin
    fill_context;
    if dbc_can_use_int1_based_breakpoints in current_debugger_interface.debugger_capabilities then
      context^.EFlags := eflags_set_tf(context^.EFlags, 0);
  end;

  t_debuggerthread(debuggerthread).execlocation := 45;
end;

procedure t_debug_thread_handler.trace_window_add_record;
begin
  if trace_window <> nil then
  begin
    trace_window.addRecord;
    trace_last_instruction_was_rep := trace_window.LastDisassembleData.isrep;
  end;
end;

procedure t_debug_thread_handler.remove_all_tracer_step_over_breakpoints;
var
  i: integer;
  bpp: PBreakpoint;
begin
  OutputDebugString('Deleting all tracer stepover breakpoints');
  for i := 0 to breakpoint_list.Count - 1 do
  begin
    bpp := breakpoint_list[i];
    if bpp^.is_tracer_step_over then
      t_debuggerthread(debuggerthread).remove_breakpoint(bpp);
  end;
end;

procedure t_debug_thread_handler.handle_trace;
var
  b: PBreakpoint;
  r: ptruint;
  x: PtrUInt;

  ignored: boolean;
begin
  if trace_window = nil then
  begin
    OutputDebugString('Tracewindow closed. Stopping tracer');
    is_tracing := False;

    continue_from_breakpoint(nil, co_run);
    exit;
  end;

  ignored := False;

  t_debuggerthread(debuggerthread).execlocation := 37;

  if ignored_module_list_handler <> nil then
    ignored := ignored_module_list_handler.in_ignored_module_range(
      contexthandler.instruction_pointer_register^.getValue(context));

  if (not ignored) and trace_no_system and symhandler.in_system_module(
    contexthandler.instruction_pointer_register^.getValue(context)) then
    ignored := True;

  if (not ignored) and trace_stay_inside_module and
    (not in_range_q(contexthandler.instruction_pointer_register^.getValue(context),
    trace_startmodulebase, trace_startmodulebase + trace_startmodulesize)) then
    ignored := True;

  t_debuggerthread(debuggerthread).execlocation := 371;
  if (trace_window <> nil) and (not ignored) then
  begin
    t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
      trace_window_add_record);
    t_debuggerthread(debuggerthread).guiupdate := True;
  end;

  t_debuggerthread(debuggerthread).execlocation := 372;

  Dec(tracecount);
  if tracecount > 0 then
  begin
    if trace_quit_condition <> '' then
    begin
      if check_if_condition_is_met(nil, 'return ' + trace_quit_condition) then
      begin
        t_debuggerthread(debuggerthread).execlocation := 373;

        if trace_window <> nil then
          t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
            trace_window.Finish);

        OutputDebugString('CheckIfConditionIsMet=true. Stopping tracer');
        continue_from_breakpoint(nil, co_run);
        is_tracing := False;

        exit;
      end;
    end;

    t_debuggerthread(debuggerthread).execlocation := 374;

    if ignored then
    begin
      t_debuggerthread(debuggerthread).execlocation := 375;
      x := 0;
      r := 0;
      ReadProcessMemory(processhandle,
        pointer(contexthandler.stack_pointer_register^.getValue(context)), @r,
        processhandler.pointersize, x);
      if x = processhandler.pointersize then
      begin
        trace_window.returnfromignore := True;
        try
          b := t_debuggerthread(debuggerthread).set_on_execute_breakpoint(r, False, ThreadId);
          b.one_time_only := True;
          t_debuggerthread(debuggerthread).execlocation := 376;
        except
          OutputDebugString('Trace step out set breakpoint error');
          is_tracing := False;
          t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
            trace_window.Finish);
        end;
      end
      else
      begin

        OutputDebugString('Trace read stack error');
        is_tracing := False;
        t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
          trace_window.Finish);
      end;

      continue_from_breakpoint(nil, co_run);
    end
    else
    begin
      t_debuggerthread(debuggerthread).execlocation := 377;
      if trace_step_over or (trace_step_over_rep and trace_last_instruction_was_rep) then
        continue_from_breakpoint(nil, co_stepover, True)
      else
        continue_from_breakpoint(nil, co_stepinto);
    end;
  end
  else
  begin
    t_debuggerthread(debuggerthread).execlocation := 378;
    outputdebugstring('tracecount=0 stopping tracer');
    if trace_window <> nil then
    begin
      t_debuggerthread(debuggerthread).execlocation := 379;
      t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
        trace_window.Finish);
    end;

    t_debuggerthread(debuggerthread).execlocation := 380;

    continue_from_breakpoint(nil, co_run);
    is_tracing := False;
  end;
end;

procedure t_debug_thread_handler.HandleBreak(bp: PBreakpoint; var dwContinueStatus: dword);
var
  handled_by_on_handle_break_async: boolean;
begin

  t_debuggerthread(debuggerthread).execlocation := 38;

  handled_by_on_handle_break_async := False;
  if assigned(f_on_handle_break_async) then
    handled_by_on_handle_break_async := f_on_handle_break_async(self, bp);

  if not handled_by_on_handle_break_async then
  begin
    t_debuggerthread(debuggerthread).synchronize(t_debuggerthread(debuggerthread),
      visualize_break);

    if waiting_to_continue then
    begin

      on_continue_event.WaitFor(infinite);

    end;
  end;

  if continue_handled then
    dwContinueStatus := DBG_CONTINUE
  else
    dwContinueStatus := DBG_EXCEPTION_NOT_HANDLED;

  waiting_to_continue := False;
  continue_from_breakpoint(bp, continue_option);
end;

function t_debug_thread_handler.singleStep(var dwContinueStatus: dword): boolean;
var
  {$if defined(cpu32) or defined(darwin)}
  has_set_int1_back: boolean;
  {$endif}
  has_set_int3_back: boolean;
  oldprotect: dword;
  bw: PtrUInt;
  vpe: boolean;

  connection: tce_connection;
begin
  t_debuggerthread(debuggerthread).execlocation := 35;
  OutputDebugString('Handling as a single step event');
  Result := True;
  {$if defined(cpu32) or defined(darwin)}
  has_set_int1_back:=false;
  {$endif}

  if (set_int1_back) then
  begin
    connection := getConnection;
    if (connection <> nil)
    {$ifdef darwin}
or ((processhandler.system_architecture=arch_arm) and (processhandler.is64Bit)) 
    {$endif}
    then
    begin
      t_debuggerthread(debuggerthread).setBreakpoint(int1_set_back_bp, self);
      set_int1_back := False;
      {$ifdef darwin}
      has_set_int1_back:=true;
      {$endif}
    end;
  end;

  {$if defined(cpu32) or defined(darwin)}

  {$ifdef windows}
  if not (current_debugger_interface is t_kernel_debug_interface) then
  {$endif}
  begin

    if set_int1_back {$ifdef darwin}and (processhandler.system_architecture=arch_arm){$endif} then
    begin

      t_debuggerthread(debuggerthread).SetBreakpoint(int1_set_back_bp, self);
      set_int1_back:=false;
      has_set_int1_back:=true;
      dwContinueStatus:=DBG_CONTINUE;
    end;
  end;
  {$endif}

  if set_int3_back then
  begin
    if not int3_set_back_bp.markedfordeletion then
    begin
      vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(Processhandle,
        pointer(int3setback_address), 1, PAGE_EXECUTE_READWRITE, oldprotect);
      WriteProcessMemory(processhandle, pointer(int3setback_address), @int3byte, 1, bw);
      if vpe then
        VirtualProtectEx(Processhandle, pointer(int3setback_address), 1, oldprotect, oldprotect);
    end;

    set_int3_back := False;
    has_set_int3_back := True;
    dwContinueStatus := DBG_CONTINUE;
  end else
    has_set_int3_back := False;

  if is_branch_mapping then
  begin
    map_branch;
  end
  else
  if is_tracing then
  begin
    outputdebugstring('Tracing is true so handle as a trace event');
    handle_trace;
    if not is_tracing then
    begin
      outputdebugstring('Tracing has ended');
      remove_all_tracer_step_over_breakpoints;
    end;
  end
  else
  if singlestepping then
  begin
    handlebreak(nil, dwContinueStatus);
  end
  else
  begin

    {$ifdef windows}
    {$endif}

    if (not (has_set_int3_back
      {$if defined(cpu32) or defined(darwin)}
 or has_set_int1_back
      {$endif}
      )) then
    begin
      OutputDebugString('Not handled');
      dwContinuestatus := DBG_EXCEPTION_NOT_HANDLED;
    end;
  end;
end;

function t_debug_thread_handler.in_no_break_list: boolean;
begin
  Result := current_debugger_interface.in_no_break_list(threadid);
end;

function t_debug_thread_handler.check_if_condition_is_met(bp: PBreakpoint;
  script: string = ''): boolean;
var
  i: integer;
begin
  t_debuggerthread(debuggerthread).execlocation := 14;

  Result := True;
  if (script <> '') or (bp <> nil) then
  begin
    if (script <> '') or (bp.conditonalbreakpoint.script <> nil) then
    begin
      if script = '' then
      begin
        script := bp.conditonalbreakpoint.script;
        if bp.conditonalbreakpoint.easymode then script := 'return (' + script + ')';
      end;

      Result := check_if_condition_is_met_context(self.ThreadId, context, script);
    end;
  end;
end;

function t_debug_thread_handler.dispatch_breakpoint(address: uint_ptr;
  debugreg: integer; var dwContinueStatus: dword): boolean;
var
  found: boolean;
  i: integer;

  c: PContext;

  bpp, bpp2: PBreakpoint;

  active: boolean;
  oldprotect: dword;
  bw: PtrUInt;

  connection: tce_connection;
  vpe: boolean;
  match: boolean;
  bpa: qword;
begin
  t_debuggerthread(debuggerthread).execlocation := 26;
  outputdebugstring(format('DispatchBreakpoint(%x)', [address]));
  found := False;

  active := False;
  bpp2 := nil;
  bpp := nil;

  if (debugreg < 0) and (frm_code_filter <> nil) and frm_code_filter.handle_breakpoint(address) then
  begin
    dwContinueStatus := DBG_CONTINUE;
    exit(True);
  end;

  debugger_cs.enter;

  for i := 0 to breakpoint_list.Count - 1 do
  begin
    bpp := PBreakpoint(breakpoint_list.Items[i]);

    if processhandler.system_architecture = arch_x86 then
      match := InRangeX(address, bpp^.address, bpp^.address + bpp^.size - 1)
    else
    begin
      if bpp^.breakpoint_trigger = bpt_execute then
      begin
        bpa := bpp^.address and $fffffffffffffffe;
        match := InRangeX(address, bpa, bpa + bpp^.size - 1);
      end
      else
        match := InRangeX(address, bpp^.address, bpp^.address + bpp^.size - 1);
    end;

    if match then
    begin
      {$ifdef darwin}
      if bpp^.active then
        OutputDebugString('Checking breakpoint '+i.ToString+'Address='+bpp^.address.ToHexString(16)+' Active=true')
      else
        OutputDebugString('Checking breakpoint '+i.ToString+'Address='+bpp^.address.ToHexString(16)+' Active=false');
      {$endif}
      if (current_debugger_interface.can_report_exact_debug_register_trigger) and
        (debugreg in [0..4]) and (bpp.breakpoint_method = bpm_debug_register) and
        (bpp.debug_register <> debugreg) then
        continue;

      found := True;
      bpp2 := bpp;
      active := bpp^.active;

      if active and bpp^.one_time_only then
        t_debuggerthread(debuggerthread).remove_breakpoint(bpp);

      if ((bpp.breakpoint_method = bpm_exception) and (not bpp.markedfordeletion)) or active then
        break;

    end;
  end;

  debugger_cs.leave;

  t_debuggerthread(debuggerthread).execlocation := 27;

  if found then
  begin
    if bpp^.owner <> nil then
      current_bp := bpp^.owner
    else
      current_bp := bpp;

    bpp := bpp2;
    outputdebugstring('Handling breakpoint');

    if set_int3_back then
    begin
      vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(Processhandle,
        pointer(int3setback_address), 1, PAGE_EXECUTE_READWRITE, oldprotect);
      WriteProcessMemory(processhandle, pointer(int3setback_address), @int3byte, 1, bw);
      if vpe then
        VirtualProtectEx(Processhandle, pointer(int3setback_address), 1, oldprotect, oldprotect);

      set_int3_back := False;
    end;

    if is_tracing then
    begin
      outputdebugstring('isTracing');
      handle_trace;
      if not is_tracing then
      begin
        outputdebugstring('trace has ended');
        remove_all_tracer_step_over_breakpoints;
      end;

      dwContinueStatus := DBG_CONTINUE;
      Result := True;
      exit;
    end;

    if current_bp.is_tracer_step_over then
    begin
      outputdebugstring('dangling stepover BP detected');
      t_debuggerthread(debuggerthread).remove_breakpoint(bpp);

      dwContinueStatus := DBG_CONTINUE;
      Result := True;
      exit;
    end;

    if (in_no_break_list) or ((not bpp^.one_time_only) and
      (((bpp^.breakpoint_method <> bpm_exception) and (not active)) or
      (not check_if_condition_is_met(bpp) or (bpp.markedfordeletion)))) then
    begin
      t_debuggerthread(debuggerthread).execlocation := 28;
      OutputDebugString('bp was disabled or Condition was not met');
      debugger_cs.enter;

      if bpp.markedfordeletion then
      begin
        bpp.deletecountdown := 10;
        bpp.active := False;
      end;

      if not bpp.active then
      begin
        t_debuggerthread(debuggerthread).unset_breakpoint(bpp, context);
        setcontext(cf_debug);
      end;

      needstocleanup := True;

      continue_from_breakpoint(bpp, co_run);
      dwContinueStatus := DBG_CONTINUE;
      Result := True;

      debugger_cs.leave;
      exit;
    end;

    {$ifdef darwin}
    if (processhandler.system_architecture=arch_arm) and (processhandler.is64Bit) then
    begin
      if bpp^.breakpoint_trigger=bpt_execute then
        parm64context(context)^.debugstate.bcr[bpp^.debug_register].bits.enabled:=0
      else
        parm64context(context)^.debugstate.wcr[bpp^.debug_register].bits.enabled:=0;

      parm64context(context)^.debugstate.mdscr_el1:=parm64context(context)^.debugstate.mdscr_el1 or 1;
      setcontext(cf_debug);
      set_int1_back:=true;
      int1_set_back_bp:=bpp;

    end;
    {$endif}

    case bpp.breakpoint_action of
      bo_Break:
      begin
        t_debuggerthread(debuggerthread).execlocation := 29;

        debugger_cs.enter;
        for i := 0 to breakpoint_list.Count - 1 do
        begin
          bpp2 := PBreakpoint(breakpoint_list.Items[i]);
          if (((bpp2.breakpoint_method = bpm_exception) and not bpp2.markedfordeletion) or
            bpp2.active) and (bpp2.step_over_bp) and (not bpp2.markedfordeletion) then
            t_debuggerthread(debuggerthread).remove_breakpoint(bpp2);
        end;

        debugger_cs.leave;

        HandleBreak(bpp, dwContinueStatus);
      end;

      bo_BreakAndTrace:
      begin
        t_debuggerthread(debuggerthread).execlocation := 30;

        if not is_tracing then
        begin
          debugger_cs.enter;

          if bpp.active then
          begin
            is_tracing := True;
            tracecount := bpp.TraceCount;
            trace_window := bpp.frm_tracer;
            trace_step_over := bpp.trace_step_over;
            trace_step_over_rep := bpp.trace_step_over_rep;
            trace_no_system := bpp.trace_no_system;
            trace_stay_inside_module := bpp.trace_stay_inside_module;
            trace_startmodulebase := bpp.trace_startmodulebase;
            trace_startmodulesize := bpp.trace_startmodulesize;

            if bpp.traceendcondition <> nil then
              trace_quit_condition := bpp.traceendcondition
            else
              trace_quit_condition := '';
          end;

          debugger_cs.leave;
        end;

        t_debuggerthread(debuggerthread).remove_breakpoint(bpp);

        if is_tracing then
          handle_trace;
      end;

      bo_ChangeRegister, bo_change_register_ex:
      begin
        t_debuggerthread(debuggerthread).execlocation := 31;

        modify_registers(bpp);

        if current_debugger_interface is tdeengvm_debug_interface then
          setContext;

        continue_from_breakpoint(bpp, co_run);
      end;

      bo_find_code:
      begin
        t_debuggerthread(debuggerthread).execlocation := 32;

        if ((bpp.breakpoint_method = bpm_exception) and (not bpp.markedfordeletion)) or
          bpp.active then
        begin

          found_code_dialog_add_record;
          if current_debugger_interface is t_network_debugger_interface then
            continue_from_breakpoint(bpp, co_run);
        end;

      end;

      bo_find_what_code_accesses:
      begin
        t_debuggerthread(debuggerthread).execlocation := 33;
        frmchangedaddresses_add_record;

        continue_from_breakpoint(bpp, co_run);
      end;

    end;

    dwContinueStatus := DBG_CONTINUE;
  end else
  begin
    OutputDebugString('Not a specified breakpoint');
    t_debuggerthread(debuggerthread).execlocation := 34;
    if (set_int1_back) and (address <> 0) then
    begin
      connection := getConnection;
      if (connection <> nil)
      {$ifdef darwin}
or ((processhandler.system_architecture=arch_arm) and (processhandler.is64Bit)) 
      {$endif}
      then
      begin
        t_debuggerthread(debuggerthread).setBreakpoint(int1_set_back_bp, self);

        set_int1_back := False;

        dwContinueStatus := DBG_CONTINUE;
        Result := True;
        exit;
      end;
    end;

    OutputDebugString('Unexpected breakpoint');
    {$ifdef windows}
    if not (current_debugger_interface is t_kernel_debug_interface) then
    {$endif}
    begin

      dwContinueStatus := DBG_EXCEPTION_NOT_HANDLED;

      if not t_debuggerthread(debuggerthread).initial_breakpoint_triggered then
      begin

        {$ifdef windows}
        if (current_debugger_interface is t_anormal_usermode_debugger_interface) then
        begin

          if (contexthandler.instruction_pointer_register^.getValue(context)=$ffffffce) then
          begin
            dwContinueStatus:=DBG_CONTINUE;
            t_debuggerthread(debuggerthread).initial_breakpoint_triggered:=true;

            result:=false;
            on_attach_event.SetEvent;
            exit;
          end;
        end
        else
        {$endif}
        begin
          dwContinueStatus := DBG_CONTINUE;
          t_debuggerthread(debuggerthread).initial_breakpoint_triggered := True;

          Result := False;
          on_attach_event.SetEvent;
          exit;
        end;

      end;

    end
    {$ifdef windows}
    else dwContinueStatus:=DBG_EXCEPTION_NOT_HANDLED;
    {$endif}
  end;

  Result := True;
end;

function t_debug_thread_handler.handle_access_violation_debug_event(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  address: ptruint;

  bp: PBreakpoint;
  i: integer;
begin
  t_debuggerthread(debuggerthread).execlocation := 15;

  Result := True;
  dwContinueStatus := DBG_EXCEPTION_NOT_HANDLED;

  if debugevent.Exception.ExceptionRecord.NumberParameters >= 2 then
  begin

    address := debugevent.Exception.ExceptionRecord.ExceptionInformation[1];

    if temporary_disabled_exception_breakpoints <> nil then
    begin

      {$ifdef DEBUG}
      Messagebox(0,rs_debug_handle_access_violation_debug_event_now,rs_special_case,0);
      {$endif}
      for i := 0 to temporary_disabled_exception_breakpoints.Count - 1 do
      begin

        bp := PBreakpoint(temporary_disabled_exception_breakpoints[i]);
        if not bp^.markedfordeletion then
          t_debuggerthread(debuggerthread).setBreakpoint(bp);

        Dec(bp^.referencecount);
      end;

      FreeAndNil(temporary_disabled_exception_breakpoints);
      exit;
    end
    else
      temporary_disabled_exception_breakpoints := TList.Create;

    debugger_cs.enter;
    for i := 0 to breakpoint_list.Count - 1 do
    begin
      bp := breakpoint_list[i];
      if (bp.breakpoint_method = bpm_exception) then
      begin

        if InRangeX(address, get_page_base(bp.address), get_page_base(bp.address + bp.size) + $fff) or
          InRangeX(address + $1000, get_page_base(bp.address),
          get_page_base(bp.address + bp.size) + $fff) then
        begin
          t_debuggerthread(debuggerthread).unset_breakpoint(bp);
          Inc(bp.referencecount);
          temporary_disabled_exception_breakpoints.Add(bp);
        end;
      end;
    end;

    debugger_cs.leave;

    if temporary_disabled_exception_breakpoints.Count = 0 then
    begin

      FreeAndNil(temporary_disabled_exception_breakpoints);
      exit;
    end;

    break_address := address;

    context^.EFlags := eflags_set_tf(context^.EFlags, 1);
    setContext;

    {$ifdef darwin}
    task_suspend(processhandle);
    {$endif}
    {$ifdef windows}
    NtSuspendProcess(processhandle);
    {$endif}

    ResumeThread(self.Handle);

    dwContinueStatus := DBG_CONTINUE;

  end
  else
    dwContinueStatus := DBG_EXCEPTION_NOT_HANDLED;
end;

function t_debug_thread_handler.handle_exception_debug_event(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  exceptionAddress: ptrUint;
  i: integer;
  bp: PBreakpoint;
  found: boolean;
begin
  t_debuggerthread(debuggerthread).execlocation := 16;
  unhandled_exception := False;
  bp := nil;

  OutputDebugString(inttohex(ThreadId, 1) + '(' + inttohex(
    contexthandler.instruction_pointer_register^.getvalue(context), 8) + ')' +
    ':HandleExceptionDebugEvent:' + inttohex(debugEvent.Exception.ExceptionRecord.ExceptionCode, 8));
  exceptionAddress := ptrUint(debugEvent.Exception.ExceptionRecord.ExceptionAddress);

  case debugEvent.Exception.ExceptionRecord.ExceptionCode of
    EXCEPTION_GDB_BREAKPOINT:
    begin
      outputdebugstring('EXCEPTION_GDB_BREAKPOINT');

      if debugEvent.Exception.ExceptionRecord.ExceptionFlags = dword(-1) then
        Result := singleStep(dwContinueStatus)
      else
      begin
        found := False;
        debugger_cs.enter;
        for i := 0 to breakpoint_list.Count - 1 do
        begin
          bp := PBreakpoint(breakpoint_list.Items[i]);
          if bp^.active and (bp^.breakpoint_method = bpm_gdb) and
            (bp^.debuggerinterfacewatchid =
            debugEvent.Exception.ExceptionRecord.ExceptionFlags) then
          begin
            found := True;
            break;
          end;
        end;
        debugger_cs.leave;

        if found then
        begin
          dispatch_breakpoint(bp^.address, -2, dwContinueStatus);

        end
        else
        begin
          dwContinueStatus := DBG_CONTINUE;
          exit(True);
        end;
      end;

      if singlestepping then
        dwContinueStatus := DBG_CONTINUE_SINGLESTEP
      else
        dwContinueStatus := DBG_CONTINUE;

      setContext;
    end;

    EXCEPTION_DEENGVM_BREAKPOINT:
    begin
      outputdebugstring('EXCEPTION_DEENGVM_BREAKPOINT');

      if (debugevent.Exception.ExceptionRecord.NumberParameters >= 6) and
        (debugevent.Exception.ExceptionRecord.ExceptionInformation[5] = 1) then
        deengvm_current_cr3 := debugevent.Exception.ExceptionRecord.ExceptionInformation[1] and
          MAXPHYADDRMASKPB
      else
        deengvm_current_cr3 := 0;

      if debugEvent.Exception.ExceptionRecord.ExceptionFlags = dword(-1) then
        Result := singleStep(dwContinueStatus)
      else
      begin
        found := False;
        debugger_cs.enter;
        for i := 0 to breakpoint_list.Count - 1 do
        begin
          bp := PBreakpoint(breakpoint_list.Items[i]);
          if bp^.active and (bp^.breakpoint_method = bpm_deengvm_native) and
            (bp^.debuggerinterfacewatchid =
            debugEvent.Exception.ExceptionRecord.ExceptionFlags) then
          begin
            found := True;
            break;
          end;
        end;
        debugger_cs.leave;

        if found then
          Result := dispatch_breakpoint(bp^.address, -2, dwContinueStatus)
        else
          Result := dispatch_breakpoint(context^.
            {$ifdef cpu64}
Rip
            {$else}
            eip
            {$endif}
            , -2, dwContinueStatus);
      end;

      if singlestepping then
        dwContinueStatus := DBG_CONTINUE_SINGLESTEP
      else
        dwContinueStatus := DBG_CONTINUE;

      setcontext;
    end;

    EXCEPTION_BREAKPOINT, STATUS_WX86_BREAKPOINT:
    begin
      if processhandler.system_architecture = arch_x86 then
      begin
        OutputDebugString('EXCEPTION_BREAKPOINT:' + inttohex(context^.
          {$ifdef cpu64}
rip
          {$else}
          eip
          {$endif}
          , 8));

        if t_debuggerthread(debuggerthread).needs_to_set_entry_point_breakpoint then
        begin
          OutputDebugString('Calling SetEntryPointBreakpoint');
          t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
            t_debuggerthread(debuggerthread).set_entry_point_breakpoint);
          OutputDebugString('After synchronize for SetEntryPointBreakpoint');
        end;

        Dec(context^.
          {$ifdef cpu64}
rip
          {$else}
          eip
          {$endif}
          );
        setContext;

        Result := dispatch_breakpoint(context^.
          {$ifdef cpu64}
Rip
          {$else}
          eip
          {$endif}
          , -1, dwContinueStatus);

        if dwContinueStatus = DBG_CONTINUE then
        begin
          if not Result then
          begin

            Inc(context^.
              {$ifdef cpu64}
rip
              {$else}
              eip
              {$endif}
              );
            Result := True;
          end;
          context^.dr6 := 0;
          setContext;

        end
        else
        begin

          Inc(context^.
            {$ifdef cpu64}
rip
            {$else}
            eip
            {$endif}
            );
          setContext;
        end;
      end
      else
      begin

        Result := dispatch_breakpoint(exceptionAddress, -1, dwContinueStatus);
      end;
    end;

    EXCEPTION_SINGLE_STEP, STATUS_WX86_SINGLE_STEP:
    begin
      if processhandler.system_architecture = arch_arm then
      begin
        OutputDebugString('EXCEPTION_SINGLE_STEP. Exception address = ' + inttohex(
          exceptionaddress, 8));

      end
      else
      begin
        OutputDebugString('EXCEPTION_SINGLE_STEP. Dr6=' + inttohex(context^.dr6, 8) +
          ' Dr7=' + inttohex(context^.dr7, 8) + ' RIP=' + inttohex(context^.
          {$ifdef cpu32}
eip
          {$else}
          rip
          {$endif}
          , 8));

        if context^.dr6 = 0 then
          asm
            NOP
          end;
      end;

      if temporary_disabled_exception_breakpoints <> nil then
      begin

        context^.EFlags := eflags_set_tf(context^.EFlags, 0);
        setContext;

        if singlestepping then
          Result := SingleStep(dwContinueStatus)
        else
          Result := dispatch_breakpoint(break_address, -1, dwContinueStatus);

        for i := 0 to temporary_disabled_exception_breakpoints.Count - 1 do
        begin

          bp := PBreakpoint(temporary_disabled_exception_breakpoints[i]);
          if not bp^.markedfordeletion then
            t_debuggerthread(debuggerthread).setBreakpoint(bp);

          Dec(bp^.referencecount);
        end;

        context^.EFlags := eflags_set_rf(context^.EFlags, 0);
        setContext;

        SuspendThread(handle);

        {$ifdef darwin}
        task_resume(processhandle);
        {$endif}
        {$ifdef windows}
        NtResumeProcess(processhandle);
        {$endif}
        dwContinueStatus := DBG_CONTINUE;
        FreeAndNil(temporary_disabled_exception_breakpoints);
        exit;
      end;

      if (current_debugger_interface is t_network_debugger_interface) then
      begin

        if (singlestepping or (uint_ptr(debugEvent.Exception.ExceptionRecord.ExceptionAddress) = 1))
        then
          Result := SingleStep(dwContinueStatus)
        else
          dispatch_breakpoint(uint_ptr(debugEvent.Exception.ExceptionRecord.ExceptionAddress),
            -1, dwContinueStatus);

        if changedcontext then
          setContext;
      end
      else
      begin

        if processhandler.system_architecture = arch_arm then
        begin
          if exceptionAddress = QWORD(-1) then
            Result := SingleStep(dwContinueStatus)
          else
            Result := dispatch_breakpoint(exceptionAddress, -1, dwContinueStatus);
        end
        else
        begin

          if (context^.Dr6 and 1) = 1 then
          begin
            log('caused by DR0: Context.DR0=' + inttohex(context^.DR0, 8));
            Result := dispatch_breakpoint(context^.dr0, 0, dwContinueStatus);
          end
          else
          if ((context^.Dr6 shr 1) and 1) = 1 then
          begin
            log('caused by DR1: Context.DR1=' + inttohex(context^.DR1, 8));
            Result := dispatch_breakpoint(context.dr1, 1, dwContinueStatus);
          end
          else
          if ((context^.Dr6 shr 2) and 1) = 1 then
          begin
            log('caused by DR2: Context.DR2=' + inttohex(context^.DR2, 8));
            Result := dispatch_breakpoint(context.dr2, 2, dwContinueStatus);
          end
          else
          if ((context^.Dr6 shr 3) and 1) = 1 then
          begin
            log('caused by DR3: Context.DR3=' + inttohex(context^.DR3, 8));
            Result := dispatch_breakpoint(context.dr3, 3, dwContinueStatus);
          end
          else
          begin
            log('Not caused by a debugreg');
            Result := SingleStep(dwContinueStatus);
          end;

          if dwContinueStatus = DBG_CONTINUE then
          begin
            context^.dr6 := 0;
            setContext;
          end;
        end;
      end;
    end;

    EXCEPTION_ACCESS_VIOLATION:
    begin

      Result := handle_access_violation_debug_event(debugEvent, dwContinueStatus);

    end

    else
      dwContinueStatus := DBG_EXCEPTION_NOT_HANDLED;
  end;

  if dwContinueStatus = DBG_EXCEPTION_NOT_HANDLED then
  begin
    if (unexpected_exception_action = uea_break) or
      ((unexpected_exception_action = uea_break_if_in_region) and
      (is_in_unexpected_exception_region(context^.
      {$ifdef cpu64}
Rip
      {$else}
      Eip
      {$endif}
      ))) then
    begin
      if not is_ignored_exception_code(debugEvent.Exception.ExceptionRecord.ExceptionCode) then
      begin
        unhandled_exception := True;

        unhandled_exception_code := debugEvent.Exception.ExceptionRecord.ExceptionCode;
        handleBreak(nil, dwContinueStatus);
        unhandled_exception := False;
      end;
    end;

  end;

  Result := True;
end;

function t_debug_thread_handler.CreateThreadDebugEvent(debugevent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  i: integer;
begin
  t_debuggerthread(debuggerthread).execlocation := 17;
  OutputDebugString(format('CreateThreadDebugEvent processid=0x%x threadid=0x%x',
    [debugevent.dwProcessId, debugevent.dwThreadId]));
  processid := debugevent.dwProcessId;
  threadid := debugevent.dwThreadId;

  if handle = 0 then
  begin
    OutputDebugString('old Handle is 0');
    if current_debugger_interface is t_network_debugger_interface then
      handle := debugevent.CreateThread.hThread
    else
    if current_debugger_interface is tgdb_server_debugger_interface then
      handle := debugevent.dwThreadId
    else
    begin
      if current_debugger_interface.controls_the_thread_list then
        handle := OpenThread(THREAD_ALL_ACCESS, False, threadid)
      else
        handle := 0;
    end;

    OutputDebugString('old Handle is now ' + handle.ToHexString);
  end;

  Result := True;

  dwContinueStatus := DBG_CONTINUE;
end;

function t_debug_thread_handler.CreateProcessDebugEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  i: integer;
begin
  t_debuggerthread(debuggerthread).execlocation := 18;
  OutputDebugString('CreateProcessDebugEvent');

  if not secondcreateprocesanormalevent then
  begin

    handle := debugevent.CreateProcessInfo.hThread;

    processid := debugevent.dwProcessId;
    threadid := debugevent.dwThreadId;

    if ProcessHandler.processid <> debugevent.dwProcessId then
    begin
      ProcessHandler.ProcessHandle := debugEvent.CreateProcessInfo.hProcess;
      ProcessHandler.processid := debugEvent.dwProcessId;

      Open_Process;
      symhandler.reinitialize(True);
    end;

    if
    {$ifdef windows}
 (current_debugger_interface is t_kernel_debug_interface) or 
    {$endif}
    (current_debugger_interface is t_network_debugger_interface) then
      on_attach_event.SetEvent;

    {$ifdef windows}
    if (current_debugger_interface is t_anormal_usermode_debugger_interface) and (debugEvent.CreateProcessInfo.hFile<>0) then
      closeHandle(debugEvent.CreateProcessInfo.hFile);
    {$endif}

    secondcreateprocesanormalevent := True;
  end;
  Result := True;
  dwContinueStatus := DBG_CONTINUE;
end;

function t_debug_thread_handler.ExitThreadDebugEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  i: integer;
begin
  t_debuggerthread(debuggerthread).execlocation := 19;
  Outputdebugstring(format('ExitThreadDebugEvent %x', [debugevent.dwThreadId]));
  t_debuggerthread(debuggerthread).CurrentThread := nil;
  Result := True;
  dwContinueStatus := DBG_CONTINUE;
end;

function t_debug_thread_handler.ExitProcessDebugEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
begin
  t_debuggerthread(debuggerthread).execlocation := 20;
  outputdebugstring('ExitProcessDebugEvent');
  dwContinueStatus := DBG_CONTINUE;
  Result := False;
end;

function t_debug_thread_handler.LoadDLLDebugEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  m: string;
  mw: widestring;
  x: pchar;
  xw: pwidechar absolute x;
  br: PtrUInt;

  p: pointer;
begin
  t_debuggerthread(debuggerthread).execlocation := 21;
  outputdebugstring('LoadDLLDebugEvent');

  getmem(x, 512);
  br := 0;

  m := '';
  p := nil;
  readprocessmemory(processhandle, debugEvent.LoadDll.lpImageName, @p,
    processhandler.pointersize, br);
  if br > 0 then
  begin
    br := 0;
    readprocessmemory(processhandle, p, x, 512, br);
    if br > 0 then
    begin
      x[511] := #0;
      x[510] := #0;

      if debugEvent.LoadDll.fUnicode <> 0 then
      begin
        mw := xw;
        m := mw;
      end
      else
        m := x;

      if LUA_functioncall('debugger_onModuleLoad', [m,
        ptruint(debugevent.LoadDll.lpBaseOfDll)]) = 1 then
      begin

        HandleBreak(nil, dwContinueStatus);

      end;

    end;
  end;

  if (debugEvent.LoadDll.hFile <> 0) and (debugEvent.LoadDll.hFile <> INVALID_HANDLE_VALUE) then
    closehandle(debugEvent.LoadDll.hFile);

  Result := True;
  dwContinueStatus := DBG_CONTINUE;
end;

function t_debug_thread_handler.UnloadDLLDebugEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
begin
  t_debuggerthread(debuggerthread).execlocation := 22;
  outputdebugstring('UnloadDLLDebugEvent');
  Result := True;
  dwContinueStatus := DBG_CONTINUE;
end;

function t_debug_thread_handler.OutputDebugStringEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  s: pchar;
  ws: pwidechar;
  x: PtrUInt;
begin
  t_debuggerthread(debuggerthread).execlocation := 23;
  outputdebugstring('OutputDebugStringEvent');

  if form_debug_strings <> nil then
  begin
    if debugEvent.DebugString.fUnicode > 0 then
    begin
      ws := getmem(debugEvent.DebugString.nDebugStringLength * 2 + 2);
      try
        ReadProcessMemory(processhandle, debugEvent.DebugString.lpDebugStringData,
          ws, debugEvent.DebugString.nDebugStringLength * 2, x);
        ws[debugEvent.DebugString.nDebugStringLength] := #0;
        ws[x div 2] := #0;

        debug_event_string := ws;

        t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
          add_debug_event_string);
      finally
        freememandnil(ws);
      end;
    end
    else
    begin
      s := getmem(debugEvent.DebugString.nDebugStringLength + 2);
      try
        ReadProcessMemory(processhandle, debugEvent.DebugString.lpDebugStringData,
          s, debugEvent.DebugString.nDebugStringLength, x);
        s[debugEvent.DebugString.nDebugStringLength] := #0;
        s[x] := #0;

        debug_event_string := s;

        t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
          add_debug_event_string);
      finally
        freememandnil(s);
      end;
    end;

  end;

  Result := True;
  dwContinueStatus := DBG_EXCEPTION_NOT_HANDLED;
end;

function t_debug_thread_handler.RipEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
begin
  t_debuggerthread(debuggerthread).execlocation := 24;
  outputdebugstring('RipEvent');
  Result := True;
  dwContinueStatus := DBG_CONTINUE;

end;

function t_debug_thread_handler.handle_unknown_event(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
begin
  t_debuggerthread(debuggerthread).execlocation := 25;
  OutputDebugString('Unknown event');
  Result := True;
  dwContinueStatus := DBG_CONTINUE;
end;

destructor t_debug_thread_handler.Destroy;
begin
  freememandnil(realcontextpointer);

  if lastiptlog <> nil then
    freememandnil(lastiptlog);

  inherited Destroy;
end;

constructor t_debug_thread_handler.Create(debuggerthread: TObject; attachEvent: Tevent;
  continue_event: TEvent; breakpoint_list: TList; threadlist: TList;
  debugger_cs: t_gui_safe_critical_section);
var
  initialize_context: function(buffer: pointer; contextflags: DWORD;
    outputcontext: pointer; var length: word): BOOL; stdcall;
  k: HModule;

  contextsize: word;
  e: integer;
  es: string;
begin

  contexthandler := get_best_context_handler;
  contextsize := contexthandler.ContextSize + 4096;

  getmem(realcontextpointer, ContextSize);
  zeromemory(realcontextpointer, ContextSize);

  {$ifdef windows}
  if processhandler.system_architecture=arch_x86 then
  begin
    k:=GetModuleHandle('kernel32.dll');
    initialize_context:=getprocaddress(k, 'InitializeContext');
    if assigned(initialize_context) then
    begin
      contextsize:=sizeof(TCONTEXT)+4096;
      if not initialize_context(realcontextpointer, CONTEXT_ALL or CONTEXT_EXTENDED_REGISTERS {$ifdef cpu64}or CONTEXT_XSTATE{$endif}, @context, contextsize) then
      begin
        if getlasterror=ERROR_INSUFFICIENT_BUFFER then
        begin
          freememandnil(realcontextpointer);
          getmem(realcontextpointer, contextsize+1024);
          contextsize:=contextsize+1024;
          initialize_context(realcontextpointer, CONTEXT_ALL or CONTEXT_EXTENDED_REGISTERS {$ifdef cpu64}or CONTEXT_XSTATE{$endif}, @context, contextsize);
        end
        else
        begin
          e:=GetLastError;
          es:=GetLastErrorText(e);
          OutputDebugString(es);
        end;
      end;
    end;

    _contextsize:=contextsize;
  end;
  {$endif}

  context := Align(realcontextpointer, 16);
  contexthandler.setcontextflags(context, CONTEXT_ALL or CONTEXT_EXTENDED_REGISTERS);

  context_dr6 := contexthandler.getRegister('dr6');

  self.debuggerthread := debuggerthread;
  on_attach_event := attachEvent;
  on_continue_event := continue_event;
  self.breakpoint_list := breakpoint_list;
  self.threadlist := threadlist;
  self.debugger_cs := debugger_cs;
end;

function t_debug_event_handler.HandleDebugEvent(debugEvent: TDEBUGEVENT;
  var dwContinueStatus: dword): boolean;
var
  currentThread: t_debug_thread_handler;

  newthread: boolean;
  i: integer;
  active_bp_list: TList;
begin

  debugger_cs.enter;
  try
    t_debuggerthread(debuggerthread).execlocation := 10;

    currentThread := nil;

    for i := 0 to ThreadList.Count - 1 do
    begin
      if t_debug_thread_handler(ThreadList.Items[i]).threadid = debugEvent.dwThreadId then
      begin
        currentThread := ThreadList.Items[i];
        break;
      end;
    end;

    if debugEvent.dwDebugEventCode = EXIT_THREAD_DEBUG_EVENT then
    begin

      if currentThread <> nil then
      begin
        Result := currentThread.ExitThreadDebugEvent(debugEvent, dwContinueStatus);
        ThreadList.Remove(currentThread);
        currentThread.Free;
        currentthread := nil;
      end;
      if frm_threadlist <> nil then
        t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
          updatethreadlist);

      exit(True);
    end;

    if currentThread = nil then
    begin

      newthread := True;
      currentThread := t_debug_thread_handler.Create(debuggerthread,
        f_on_attach_event, f_on_continue_event, breakpoint_list, threadlist, debugger_cs);
      currentThread.processid := debugevent.dwProcessId;
      currentThread.threadid := debugevent.dwThreadId;
      currentThread.CreateThreadDebugEvent(debugevent, dwContinueStatus);

      ThreadList.Add(currentThread);
    end
    else
      newthread := False;

    currentthread.hasiptlog := False;
    currentthread.isHandled := current_debugger_interface.is_injected_event = False;
    currentThread.current_bp := nil;

    currentthread.fill_context;
    t_debuggerthread(debuggerthread).currentThread := currentThread;

    if currentthread.context_dr6 <> nil then
    begin
      outputdebugstring(format('DE - %x: %.8x', [currentThread.ThreadId,
        currentthread.context_dr6^.getValue(currentThread.context)]));
    end
    else
      outputdebugstring(format('DE - %x', [currentThread.ThreadId]));
  finally
    debugger_cs.leave;
  end;

  currentdebug_event := debugEvent;

  if newthread and (frm_threadlist <> nil) then
    t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
      updatethreadlist);

  if frm_debug_events <> nil then
    t_debuggerthread(debuggerthread).Synchronize(t_debuggerthread(debuggerthread),
      update_debug_event_window);

  t_debuggerthread(debuggerthread).execlocation := 11;

  case debugEvent.dwDebugEventCode of
    EXCEPTION_DEBUG_EVENT: Result :=
        currentThread.handle_exception_debug_event(debugevent, dwContinueStatus);
    CREATE_THREAD_DEBUG_EVENT: Result :=
        currentThread.CreateThreadDebugEvent(debugEvent, dwContinueStatus);
    CREATE_PROCESS_DEBUG_EVENT: Result :=
        currentThread.CreateProcessDebugEvent(debugEvent, dwContinueStatus);

    EXIT_PROCESS_DEBUG_EVENT: Result :=
        currentThread.ExitProcessDebugEvent(debugEvent, dwContinueStatus);
    LOAD_DLL_DEBUG_EVENT: Result :=
        currentThread.LoadDLLDebugEvent(debugEvent, dwContinueStatus);
    UNLOAD_DLL_DEBUG_EVENT: Result :=
        currentThread.UnloadDLLDebugEvent(debugEvent, dwContinueStatus);
    OUTPUT_DEBUG_STRING_EVENT: Result :=
        currentThread.OutputDebugStringEvent(debugEvent, dwContinueStatus);
    RIP_EVENT: Result := currentThread.RipEvent(debugEvent, dwContinueStatus);
    else
      Result :=
        currentThread.handle_unknown_event(debugEvent, dwContinueStatus);
  end;

  t_debuggerthread(debuggerthread).execlocation := 12;

  if (currentthread <> nil) and current_debugger_interface.uses_debug_registers then
  begin
    debugger_cs.enter;
    try

      currentthread.fill_context;

      if (not t_debuggerthread(debuggerthread).uses_global_debug) and
        (processhandler.system_architecture = arch_x86) and ((dwContinueStatus = DBG_CONTINUE) or
        (currentThread.context^.Dr6 = 0) or (word(currentThread.context^.dr6) = $0ff0)) then
      begin

        if (processhandler.system_architecture = arch_x86) and (currentthread.context_dr6 <> nil) then
          currentthread.context_dr6^.setValue(currentthread.context, 0);

        active_bp_list := TList.Create;
        for i := 0 to breakpoint_list.Count - 1 do
        begin
          if PBreakpoint(breakpoint_list[i])^.active and
            (PBreakpoint(breakpoint_list[i])^.breakpoint_method = bpm_debug_register) and
            ((PBreakpoint(breakpoint_list[i])^.ThreadID = 0) or
            (PBreakpoint(breakpoint_list[i])^.ThreadID = currentthread.ThreadId)) and
            (not (currentthread.set_int1_back and
            (currentthread.int1_set_back_bp = PBreakpoint(breakpoint_list[i])))) then
            active_bp_list.add(breakpoint_list[i]);

        end;

        if bp_override then
        begin
          if processhandler.system_architecture = arch_x86 then
          begin

            currentthread.context^.dr0 := 0;
            currentthread.context^.dr1 := 0;
            currentthread.context^.dr2 := 0;
            currentthread.context^.dr3 := 0;
            currentthread.context^.dr7 := $400;

            currentThread.setContext(cf_debug);
          end;
        end
        else
        begin

          for i := 0 to active_bp_list.Count - 1 do
            t_debuggerthread(debuggerthread).unset_breakpoint(breakpoint_list[i],
              currentthread.context);

          currentthread.setContext(cf_debug);
        end;

        for i := 0 to active_bp_list.Count - 1 do
          t_debuggerthread(debuggerthread).SetBreakpoint(active_bp_list[i], currentthread);

        active_bp_list.Free;

        currentthread.needstocleanup := False;
        t_debuggerthread(debuggerthread).cleanup_deleted_breakpoints(False);
      end;

      currentthread.isHandled := False;

    finally
      debugger_cs.leave;
    end;
  end;

  t_debuggerthread(debuggerthread).execlocation := 13;

  OutputDebugString('Returned from HandleDebugEvent');

end;

procedure t_debug_event_handler.updatethreadlist;
begin

  if frm_threadlist <> nil then
    frm_threadlist.fill_threadlist;
end;

procedure t_debug_event_handler.update_debug_event_window;
var
  eventtext: string;

  eventdata: p_debug_event_data;
begin
  if frm_debug_events <> nil then
  begin
    eventtext := inttohex(currentdebug_event.dwDebugEventCode, 1);
    case currentdebug_event.dwDebugEventCode of
      CREATE_PROCESS_DEBUG_EVENT: eventtext := 'CREATE_PROCESS_DEBUG_EVENT';
      CREATE_THREAD_DEBUG_EVENT: eventtext := 'CREATE_THREAD_DEBUG_EVENT';
      EXCEPTION_DEBUG_EVENT: eventtext :=
          'EXCEPTION_DEBUG_EVENT(' + IntToStr(currentdebug_event.Exception.dwFirstChance) + ')';
      EXIT_PROCESS_DEBUG_EVENT: eventtext := 'EXIT_PROCESS_DEBUG_EVENT';
      EXIT_THREAD_DEBUG_EVENT: eventtext := 'EXIT_THREAD_DEBUG_EVENT';
      LOAD_DLL_DEBUG_EVENT: eventtext := 'LOAD_DLL_DEBUG_EVENT';
      OUTPUT_DEBUG_STRING_EVENT: eventtext := 'OUTPUT_DEBUG_STRING_EVENT';
      RIP_EVENT: eventtext := 'RIP_EVENT';
      UNLOAD_DLL_DEBUG_EVENT: eventtext := 'UNLOAD_DLL_DEBUG_EVENT';
      else
        eventtext := 'Unknown event ' + IntToStr(currentdebug_event.dwDebugEventCode);
    end;

    eventtext := format('pid:%x tid:%x - %s (eip:%x)', [currentdebug_event.dwProcessId,
      currentdebug_event.dwThreadId, eventtext, t_debuggerthread(debuggerthread).currentThread.context^.
      {$ifdef cpu64}
Rip
      {$else}
      eip
      {$endif}
      ]);

    getmem(eventdata, sizeof(t_debug_event_data));
    eventdata.context := t_debuggerthread(debuggerthread).currentThread.context^;
    frm_debug_events.lb_debug_events.Items.AddObject(eventtext, TObject(eventdata));

    frm_debug_events.lb_debug_events.TopIndex := frm_debug_events.lb_debug_events.items.Count - 1;
  end;

end;

constructor t_debug_event_handler.Create(debuggerthread: TObject; on_attach_event: TEvent;
  on_continue_event: TEvent; breakpoint_list: TList; threadlist: TList;
  debugger_cs: t_gui_safe_critical_section);
begin
  self.debuggerthread := debuggerthread;
  f_on_attach_event := on_attach_event;
  f_on_continue_event := on_continue_event;
  self.breakpoint_list := breakpoint_list;
  self.threadlist := threadlist;
  self.debugger_cs := debugger_cs;
  inherited Create;
end;

end.
