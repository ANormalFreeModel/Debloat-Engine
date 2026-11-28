unit olddebugger;

{$mode delphi}

interface

uses Windows, Classes, LCLIntf, SysUtils, CEFuncProc, Messages, Forms, SyncObjs,
  Dialogs, Controls, Graphics, NewKernelHandler, symbolhandler, StrUtils,
  ComCtrls, Assemblerunit, addressparser, debughelper;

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
  t_debugger = class(TThread)
  private
    originalbyte: byte;
    filename: string;
    parameters: string;
    create_a_process: boolean;
    open_process_id: Thandle;

    address_found: Dword;
    hide_debugger: boolean;
    handle_breakpoints: boolean;

    can_use_debug_regs: boolean;
    createdusingprocesswindow: boolean;

    CurrentProcess: integer;

    {$ifdef netserver}
    code_records: array of dword;
{$endif}

    procedure addtochangeslist;

    procedure restore_nt_open_process;

    procedure reset_breakpoint;
    procedure set_single_stepping(Threadid: dword);
    procedure add_debug_string;
    function injectcode(AddressOfEntryPoint: dword; processhandle: thandle): dword;
    function handledebuggerplugins(devent: PDebugEvent): integer;

    procedure tracersync;
    function tracer(devent: _Debug_EVENT): boolean;
  public
    Processes: array of process;
    Newprocesses: array of t_new_procedure_data;

    pausedthreadhandle: thandle;

    running: boolean;
    continueprocess: boolean;
    continuehow: integer;

    dr_regs: _CONTEXT;

    find_writer2: boolean;

    attached: boolean;
    attachedevent: Tevent;

    context: _CONTEXT;
    debugging: boolean;
    stepping: boolean;
    how_to_continue: integer;
    removed: boolean;

    ReadOnly: TReadonly;
    readonlyset: boolean;
    readonlyremoved: boolean;

    findreaderset: boolean;
    findreader: TReadOnly;
    findreaderremoved: boolean;

    alsowrites: boolean;

    breakpointset: boolean;
    breakpointaddress: dword;
    lastbreakpoint: dword;
    temps: string;

    whattodo: integer;

    userisdebugging: boolean;
    userbreakpoints: array of dword;
    registermodification_b_ps: array of t_register_modification_bp;

    int3userbreakpoints: array of tbreakpoint;
    int3ce_breakpoint: TBreakpoint;

    threadlist: array of array [0..4] of dword;
    threadinfo: array of dword;

    testje: string;

    breakpointlistsection: TCriticalSection;
    threadentrys: array of tThreadEntry;

    traceaddress: dword;
    tracecount: integer;
    constructor my_create(filenm: string);
    constructor my_create2(processID: THandle);
    destructor Destroy; override;
    procedure Execute; override;
    procedure Debuginfo;
    procedure waitforattach;

    procedure update_registers;
    procedure found_one;
    procedure remove_breakpoint;

    procedure suspendallthreads;
    procedure resumeallthreads;

    procedure process_created;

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
  tnt_suspend_process = function(ProcessID: Dword): DWORD; stdcall;

type
  tnt_resume_process = function(ProcessID: Dword): DWORD; stdcall;

type
  TProcessBasicInformation = record
    ExitStatus: longint;
    PebBaseAddress: Pointer;
    AffinityMask: DWORD;
    BasePriority: longint;
    UniqueProcessId: DWORD;
    inherited_from_unique_process_id: DWORD
  end;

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

type
  t_nt_query_information_process = function(Handle: THandle; infoClass: TProcessInfoClass;
    processInformation: Pointer; processInformationLength: ULONG; returnLength: PULONG): DWORD;
    stdcall;

var

  dbg_ui_debug_active_process: t_dbg_ui_debug_active_process;
  DebugBreakProcess: t_debug_break_process;
  DebugActiveProcessStop: t_debug_active_process_stop;
  DebugSetProcessKillOnExit: t_debug_set_process_kill_on_exit;
  IsDebuggerPresent: t_is_debugger_present;
  ntSuspendProcess: tnt_suspend_process;
  ntResumeProcess: tnt_resume_process;

  NtQueryInformationProcess: t_nt_query_information_process;
  is_debugger_present_location: dword;
  dbg_break_point_location: dword;

  krn: thandle;
  ntdlllib: thandle;

  cr_debugging: TCriticalSection;

function startdebuggerifneeded: boolean; overload;
function startdebuggerifneeded(ask: boolean): boolean; overload;
function break_thread(threadhandle: thandle): boolean;
function debug_active_process_stop_prostitute(x: dword): boolean;
function toggle_breakpoint(address: dword): boolean;

implementation

uses debugeventhandler, MainUnit, frmFloatingPointPanelUnit, Memorybrowserformunit,
  disassembler, frmTracerUnit, foundcodeunit, debugger2, advancedoptionsunit,
  formChangedAddresses, frmstacktraceunit, frmThreadlistunit, formdebugstringsunit,
  formsettingsunit, processwindowunit, plugin, frmCreatedProcessListUnit;

function toggle_breakpoint(address: dword): boolean;

  procedure setbreakpoints;
  var
    i: integer;
  begin

  end;

var
  i, j, k: integer;
  a, original, written: dword;

  int3: byte;
begin

  Result := False;

  if debuggerthread2 <> nil then
  begin
    for i := 0 to 3 do
    begin
      if debuggerthread2.breakpoints[i] = address then
      begin
        outputdebugstring('Going to disable this changereg breakpoint');

        if debuggerthread2.breakpointchanges[i].address <> 0 then
        begin
          stop_register_change(i);
          debuggerthread2.breakpointchanges[i].address := 0;
        end;

        debuggerthread2.breakpoints[i] := 0;
        debuggerthread2.setbreakpoints;
        memory_browser.updatebplist;

        Result := False;
        for j := 0 to 3 do
          if debuggerthread2.breakpoints[j] <> 0 then
          begin
            Result := True;
            break;
          end;

        if not Result then FreeAndNil(debuggerthread2);

        exit;
      end;
    end;
  end;

  if not startdebuggerifneeded then exit;
  int3 := $cc;

end;

procedure remove_debugger_detection(processhandle: thandle);
var
  Newfunction: array [0..2] of byte;
  original, written: dword;
begin
  if is_debugger_present_location = 0 then exit;
  Newfunction[0] := $31;
  NewFunction[1] := $c0;
  NewFunction[2] := $c3;

  RewriteCode(processhandle, is_debugger_present_location, @newfunction[0], 3);
end;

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
  if processhandle = 0 then raise Exception.Create('You must first open a process');

  if debuggerthread2 <> nil then
  begin
    if messagedlg(
      'The kerneldebugger is currently active. Enabling the default windows debugger will cause the kernel debugger to terminate itself. Continue?',
      mtWarning, [mbYes, mbNo], 0) = mrNo then exit;
    FreeAndNil(debuggerthread2);
  end;

  if (debuggerthread = nil) then
  begin
    if @DebugActiveProcessStop = @debug_active_process_stop_prostitute then
      mes :=
        'This will attach the debugger of Debloat Engine to the current process. If you close Debloat Engine while the game is running, the game will close too. Are you sure you want to do this?'
    else
      mes := 'This will attach the debugger of Debloat Engine to the current process. Continue?';

    {$ifndef net}
    if ask then
      res := Messagedlg(mes, mtConfirmation, [mbYes, mbNo], 0) = mrYes
    else
      res := True;

    if res then
    {$endif}
    begin
      {$ifndef net}
      if not advanced_options.Pausebutton.Down then @ntsuspendprocess := nil;
      {$endif}

      try
        Debuggerthread := t_debuggerthread.my_create2(processid);
      except
        raise Exception.Create(
          'I couldn''t attach the debugger to this process! You could try to open the process using the processpicker and try that! If that also doesn''t work check if you have debugging rights.');
      end;

      {$ifndef netserver}
      memory_browser.splitter1.Visible := True;
      memory_browser.panel1.Visible := True;

      memory_browser.view1.Visible := True;
      memory_browser.Debug1.Visible := True;
      memory_browser.Splitter2.Visible := True;
      memory_browser.register_view.Visible := True;

      memory_browser.UpdateRegisterview;
      {$endif}

      Result := True;
      exit;
    end
    {$ifndef net}
    else
    begin
      Result := False;
      exit;
    end;
    {$endif}
  end;
  Result := True;

end;

function startdebuggerifneeded: boolean; overload;
begin
  Result := startdebuggerifneeded(True);
end;

function break_thread(threadhandle: thandle): boolean;
var
  c: _context;
begin
  if GetSystemType < 3 then raise Exception.Create(
      'You can''t break on this OS. Windows ME or later is required. (You CAN set breakpoints at key locations)');

  zeromemory(@c, sizeof(c));

  c.ContextFlags := CONTEXT_FULL or CONTEXT_FLOATING_POINT or CONTEXT_DEBUG_REGISTERS;

  debuggerthread.suspend;
  suspendthread(threadhandle);
  if not getthreadcontext(threadhandle, @c) then exit;

  resumethread(threadhandle);
  debuggerthread.Resume;
end;

procedure t_debugger.waitforattach;
var
  i: integer;
  wr: TWaitresult;
begin
  i := 0;
  while i <= 90 do
  begin
    wr := attachedevent.WaitFor(100);
    if wr = wrSignaled then break;
    if wr <> wrTimeout then exit;

    if i = 100 then exit;
    Inc(i);
  end;
  if not attached then terminate;
  WaitFor;
end;

constructor t_debugger.my_create(filenm: string);
begin
  attachedevent := tevent.Create(nil, True, False, '');

  {$ifndef netserver}
  if debuggerthread2 <> nil then
    raise Exception.Create(
      'Please stop the kernelmode debugging routines and breakpoints before starting this debugger');

  if form_settings.cbUndoMemoryChanges.Checked then CheckForChanges;

  if form_settings.cbBreakOnAttach.Checked and (ProcessWindow <> nil) then
    createdusingprocesswindow := True;
  {$endif}

  userisdebugging := False;
  {$ifndef netserver}
  handle_breakpoints := form_settings.CheckBox1.Checked;
  hide_debugger := form_settings.checkbox1.Checked;
  can_use_debug_regs := form_settings.rb_debug_as_breakpoint.Checked;
  form_debug_strings.listbox1.Clear;
  {$endif}

  filename := filenm;
  Inputquery(filename, 'Parameters:', parameters);

  debugging := True;
  ProcessHandler.ProcessHandle := 2;
  how_to_continue := 0;
  create_a_process := True;

  inherited Create(False);

  waitforattach;
end;

constructor t_debugger.my_create2(processID: THandle);
var
  debugportoffset: dword;
  debugport: dword;
  ar: dword;
  peprocess: dword;
begin
  attachedevent := tevent.Create(nil, True, False, '');

  {$ifndef netserver}
  if debuggerthread2 <> nil then
  begin
    if messagedlg(
      'The kerneldebugger is currently active. Enabling the default windows debugger will cause the kernel debugger to terminate itself. Continue?',
      mtWarning, [mbYes, mbNo], 0) = mrNo then exit;
    FreeAndNil(debuggerthread2);
  end;

  if form_settings.cbUndoMemoryChanges.Checked then CheckForChanges;

  if form_settings.cbBreakOnAttach.Checked and (ProcessWindow <> nil) then
    createdusingprocesswindow := True;
  {$endif}

  userisdebugging := False;

  {$ifndef netserver}
  handle_breakpoints := form_settings.cb_handle_breakpoints.Checked;
  hide_debugger := form_settings.checkbox1.Checked;
  can_use_debug_regs := form_settings.rb_debug_as_breakpoint.Checked;
  form_debug_strings.listbox1.Clear;
  {$endif}

  debugging := True;
  how_to_continue := 0;
  create_a_process := False;
  open_process_id := processid;

  ProcessHandler.ProcessHandle := OpenProcess(process_all_access, False, processid);

  {$ifndef net}

  if (GetSystemType > 5) and (form_settings.cb_kernel_open_process.Checked) then
  begin
    debugportoffset := GetDebugportOffset;

    if debugportoffset <> 0 then
    begin
      peprocess := getpeprocess(processid);
      if peprocess <> 0 then
      begin
        debugport := 0;
        if kernel_read_process_memory(processhandle, pointer(peprocess + debugportoffset),
          @debugport, 4, ar) then
        begin
          if (debugport <> 0) and (messagedlg(
            'There is already a debugger attached to this process. Do you want to override it ? (Only works in winxp+)',
            mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
          begin
            debugport := 0;
            kernel_write_process_memory(processhandle, pointer(peprocess + debugportoffset),
              @debugport, 4, ar);
          end;
        end;
      end;
    end;
  end;

  {$endif}

  inherited Create(False);
  waitforattach;
end;

destructor t_debugger.Destroy;
begin
  remove_breakpoint;
  attachedevent.Free;

  inherited Destroy;
end;

procedure t_debugger.tracersync;
{$ifndef net}
var
  s: string;
  i: integer;
  d: t_trace_debug_info;

{$endif}
begin
  {$ifndef net}
  if frm_tracer <> nil then
  begin
    s := disassemble(context.
      {$ifdef CPU64}
rip
      {$else}
      eip
      {$endif}
      );
    i := posex('-', s);
    i := posex('-', s, i + 1);
    s := copy(s, i + 2, length(s));
    s := inttohex(context.
      {$ifdef CPU64}
rip
      {$else}
      eip
      {$endif}
      , 8) + ' - ' + s;

    d := t_trace_debug_info.Create;
    d.c := context;
    frm_tracer.ListBox1.Items.AddObject(s, d);
  end;
  {$endif}
end;

function t_debugger.tracer(devent: _Debug_EVENT): boolean;
var
  i, c: integer;
  b: boolean;
  h: thandle;
  hid: dword;
begin
  c := 0;
  b := True;
  Result := False;

  hid := devent.dwThreadId;
  for i := 0 to length(threadlist) - 1 do
  begin
    if threadlist[i, 0] = devent.dwThreadId then
    begin
      h := threadlist[i, 1];
      break;
    end;
  end;

  while b and (c < tracecount) do
  begin
    for i := 0 to length(threadlist) - 1 do
    begin
      if threadlist[i, 0] = devent.dwThreadId then
      begin
        context.ContextFlags := CONTEXT_FULL or CONTEXT_FLOATING_POINT;
        getthreadcontext(threadlist[i, 1], @context);
        break;
      end;
    end;

    if devent.dwThreadId = hid then
      synchronize(tracersync);

    Inc(c);
    if c < tracecount then
    begin
      if devent.dwThreadId = hid then
        set_single_stepping(hid);

      b := ContinueDebugEvent(devent.dwProcessId, devent.dwThreadId, DBG_CONTINUE);
      if b then b := waitfordebugevent(devent, 4000);
    end;
  end;

  if b then
    Result := ContinueDebugEvent(devent.dwProcessId, devent.dwThreadId, DBG_CONTINUE);
end;

procedure t_debugger.restore_nt_open_process;
var
  nt_open_process_pos: dword;
  my_nt_open_process_pos: dword;
  x: dword;
  y: array [0..4] of byte;
  mykernel: thandle;
begin
  nt_open_process_pos := dword(getprocaddress(ntdlllib, 'NtOpenProcess'));

  LoadDBK32;
  if GetLoadedState then
  begin
    my_nt_open_process_pos := dword(getprocaddress(DarkByteKernel, 'NOP'));

    if my_nt_open_process_pos <> 0 then
    begin
      if VirtualProtect(pointer(nt_open_process_pos - 50), 55, PAGE_EXECUTE_READWRITE, x) then
      begin
        y[0] := $e9;
        pdword(@y[1])^ := my_nt_open_process_pos - nt_open_process_pos - 5;

        try
          asm
            PUSH EDI
            PUSH ESI
            LEA ESI,y[0]
            MOV EDI,nt_open_process_pos
            MOVSD
            MOVSB
            POP ESI
            POP EDI
          end;
        except

        end;
      end;
    end;
  end;
end;

procedure t_debugger.add_debug_string;
begin
  {$ifndef netserver}
  form_debug_strings.listbox1.Items.add(temps);
  {$endif}
end;

procedure t_debugger.addtochangeslist;
var
  i: integer;
  lbs: string;
  newitem: TListItem;
  x: pointer;
begin
  {$ifndef netserver}

  with memory_browser do
  begin
    EAXv := context.
    {$ifdef CPU64}
Rax
      {$else}
      Eax
    {$endif}
    ;
    EBXv := context.
    {$ifdef CPU64}
Rbp
      {$else}
      Ebx
    {$endif}
    ;
    ECXv := context.
    {$ifdef CPU64}
Rcx
      {$else}
      Ecx
    {$endif}
    ;
    EDXv := context.
    {$ifdef CPU64}
Rdx
      {$else}
      Edx
    {$endif}
    ;
    ESIv := context.
    {$ifdef CPU64}
Rsi
      {$else}
      Esi
    {$endif}
    ;
    EDIv := context.
    {$ifdef CPU64}
Rdi
      {$else}
      Edi
    {$endif}
    ;
    EBPv := context.
    {$ifdef CPU64}
Rbp
      {$else}
      Ebp
    {$endif}
    ;
    ESPv := context.
    {$ifdef CPU64}
Rsp
      {$else}
      Esp
    {$endif}
    ;
    EIPv := context.
    {$ifdef CPU64}
Rip
      {$else}
      Eip
    {$endif}
    ;
  end;

  try
    lastbreakpoint := getaddress(temps);
  except
  end;

  lbs := inttohex(lastbreakpoint, 8);
  for i := 0 to frm_changed_addresses.Changedlist.Items.Count - 1 do
    if frm_changed_addresses.Changedlist.Items[i].Caption = lbs then exit;

  newitem := frm_changed_addresses.Changedlist.Items.Add;
  getmem(x, sizeof(_CONTEXT));
  CopyMemory(x, @context, sizeof(_CONTEXT));
  newitem.Data := x;
  newitem.Caption := lbs;

  if not frm_changed_addresses.Timer1.Enabled then
    frm_changed_addresses.Timer1.Enabled := True;

  {$endif}
end;

procedure t_debugger.debuginfo;
begin

end;

procedure t_debugger.process_created;
begin
  {$ifndef netserver}

  if frmCreatedProcessList = nil then
  begin
    frmCreatedProcesslist := tfrmcreatedprocesslist.Create(nil);
    frmCreatedProcesslist.Show;
  end;

  frmcreatedprocesslist.ListBox1.Items.Add(IntToHex(newprocesses[currentprocess].processid, 8));

  {$endif}

end;

procedure t_debugger.found_one;
var
  desc, opcode: string;
  address: uint_ptr;

  {$ifdef netserver}
    i: integer;
    threadlist: tlist;
    output: array [0..41] of byte;
{$endif}
begin
  {$ifndef netserver}

  {$endif}
end;

procedure t_debugger.suspendallthreads;
var
  i: integer;
begin
  for i := 0 to length(threadlist) - 1 do
    suspendthread(threadlist[i, 1]);
end;

procedure t_debugger.resumeallthreads;
var
  i: integer;
begin
  for i := 0 to length(threadlist) - 1 do
    resumethread(threadlist[i, 1]);
end;

procedure t_debugger.update_registers;
var
  temp: string;
  i: integer;
begin
  {$ifndef netserver}

  with memory_browser do
  begin
    run1.Enabled := True;
    step1.Enabled := True;
    stepover1.Enabled := True;
    runtill1.Enabled := True;
    stacktrace1.Enabled := True;

    for i := 0 to length(threadlist) - 1 do
    begin
      if threadlist[i, 1] = pausedthreadhandle then
      begin
        Caption := 'Memory Viewer - Currently debugging thread ' + inttohex(threadlist[i, 0], 8);
        break;
      end;
    end;

    if frm_stacktrace <> nil then
    begin
    end;

    Disassembleraddress := context.
    {$ifdef CPU64}
rip
      {$else}
      eip
    {$endif}
    ;
    dselected := context.
    {$ifdef CPU64}
rip
      {$else}
      eip
    {$endif}
    ;

    temp := 'EAX ' + IntToHex(context.
      {$ifdef CPU64}
rax
      {$else}
      eax
      {$endif}
      , 8);
    if temp <> eax_label.Caption then
    begin
      eax_label.Font.Color := clred;
      eax_label.Caption := temp;
    end else
      eax_label.Font.Color := clWindowText;

    temp := 'EBX ' + IntToHex(context.
      {$ifdef CPU64}
rbx
      {$else}
      ebx
      {$endif}
      , 8);
    if temp <> ebx_label.Caption then
    begin
      ebx_label.Font.Color := clred;
      ebx_label.Caption := temp;
    end else
      ebx_label.Font.Color := clWindowText;

    temp := 'ECX ' + IntToHex(context.
      {$ifdef CPU64}
rcx
      {$else}
      ecx
      {$endif}
      , 8);
    if temp <> ecx_label.Caption then
    begin
      ecx_label.Font.Color := clred;
      ecx_label.Caption := temp;
    end else
      ecx_label.Font.Color := clWindowText;

    temp := 'EDX ' + IntToHex(context.
      {$ifdef CPU64}
rdx
      {$else}
      edx
      {$endif}
      , 8);
    if temp <> edx_label.Caption then
    begin
      edx_label.Font.Color := clred;
      edx_label.Caption := temp;
    end else
      edx_label.Font.Color := clWindowText;

    temp := 'ESI ' + IntToHex(context.
      {$ifdef CPU64}
rsi
      {$else}
      esi
      {$endif}
      , 8);
    if temp <> esi_label.Caption then
    begin
      esi_label.Font.Color := clred;
      esi_label.Caption := temp;
    end else
      esi_label.Font.Color := clWindowText;

    temp := 'EDI ' + IntToHex(context.
      {$ifdef CPU64}
rdi
      {$else}
      edi
      {$endif}
      , 8);
    if temp <> edi_label.Caption then
    begin
      edi_label.Font.Color := clred;
      edi_label.Caption := temp;
    end else
      edi_label.Font.Color := clWindowText;

    temp := 'EBP ' + IntToHex(context.
      {$ifdef CPU64}
rbp
      {$else}
      ebp
      {$endif}
      , 8);
    if temp <> ebp_label.Caption then
    begin
      ebp_label.Font.Color := clred;
      ebp_label.Caption := temp;
    end else
      ebp_label.Font.Color := clWindowText;

    temp := 'ESP ' + IntToHex(context.
      {$ifdef CPU64}
rsp
      {$else}
      esp
      {$endif}
      , 8);
    if temp <> esp_label.Caption then
    begin
      esp_label.Font.Color := clred;
      esp_label.Caption := temp;
    end else
      esp_label.Font.Color := clWindowText;

    temp := 'EIP ' + IntToHex(context.
      {$ifdef CPU64}
rip
      {$else}
      eip
      {$endif}
      , 8);
    if temp <> eip_label.Caption then
    begin
      eip_label.Font.Color := clred;
      eip_label.Caption := temp;
    end else
      eip_label.Font.Color := clWindowText;

    temp := 'CS ' + IntToHex(context.SEGCS, 4);
    if temp <> cs_label.Caption then
    begin
      cs_label.Font.Color := clred;
      cs_label.Caption := temp;
    end else
      cs_label.Font.Color := clWindowText;

    temp := 'DS ' + IntToHex(context.SEGDS, 4);
    if temp <> ds_label.Caption then
    begin
      ds_label.Font.Color := clred;
      ds_label.Caption := temp;
    end else
      ds_label.Font.Color := clWindowText;

    temp := 'SS ' + IntToHex(context.SEGSS, 4);
    if temp <> ss_label.Caption then
    begin
      ss_label.Font.Color := clred;
      ss_label.Caption := temp;
    end else
      ss_label.Font.Color := clWindowText;

    temp := 'ES ' + IntToHex(context.SEGES, 4);
    if temp <> es_label.Caption then
    begin
      es_label.Font.Color := clred;
      es_label.Caption := temp;
    end else
      es_label.Font.Color := clWindowText;

    temp := 'FS ' + IntToHex(context.SEGFS, 4);
    if temp <> fs_label.Caption then
    begin
      fs_label.Font.Color := clred;
      fs_label.Caption := temp;
    end else
      fs_label.Font.Color := clWindowText;

    temp := 'GS ' + IntToHex(context.SEGGS, 4);
    if temp <> gs_label.Caption then
    begin
      gs_label.Font.Color := clred;
      gs_label.Caption := temp;
    end else
      gs_label.Font.Color := clWindowText;

    temp := 'CF ' + IntToStr(get_bit_of(context.EFLAgs, 0));
    if temp <> cflabel.Caption then
    begin
      CFlabel.Font.Color := clred;
      CFlabel.Caption := temp;
    end else
      cflabel.Font.Color := clWindowText;

    temp := 'PF ' + IntToStr(get_bit_of(context.EFlags, 2));
    if temp <> Pflabel.Caption then
    begin
      Pflabel.Font.Color := clred;
      Pflabel.Caption := temp;
    end else
      Pflabel.Font.Color := clWindowText;

    temp := 'AF ' + IntToStr(get_bit_of(context.EFlags, 4));
    if temp <> Aflabel.Caption then
    begin
      Aflabel.Font.Color := clred;
      Aflabel.Caption := temp;
    end else
      Aflabel.Font.Color := clWindowText;

    temp := 'ZF ' + IntToStr(get_bit_of(context.EFlags, 6));
    if temp <> Zflabel.Caption then
    begin
      Zflabel.Font.Color := clred;
      Zflabel.Caption := temp;
    end else
      Zflabel.Font.Color := clWindowText;

    temp := 'SF ' + IntToStr(get_bit_of(context.EFlags, 7));
    if temp <> Sflabel.Caption then
    begin
      Sflabel.Font.Color := clred;
      Sflabel.Caption := temp;
    end else
      Sflabel.Font.Color := clWindowText;

    temp := 'DF ' + IntToStr(get_bit_of(context.EFlags, 10));
    if temp <> Dflabel.Caption then
    begin
      Dflabel.Font.Color := clred;
      Dflabel.Caption := temp;
    end else
      Dflabel.Font.Color := clWindowText;

    temp := 'OF ' + IntToStr(get_bit_of(context.EFlags, 11));
    if temp <> Oflabel.Caption then
    begin
      Oflabel.Font.Color := clred;
      Oflabel.Caption := temp;
    end else
      Oflabel.Font.Color := clWindowText;

    EAXv := context.
    {$ifdef CPU64}
rax
      {$else}
      eax
    {$endif}
    ;
    EBXv := context.
    {$ifdef CPU64}
rbx
      {$else}
      ebx
    {$endif}
    ;
    ECXv := context.
    {$ifdef CPU64}
rcx
      {$else}
      ecx
    {$endif}
    ;
    EDXv := context.
    {$ifdef CPU64}
rdx
      {$else}
      edx
    {$endif}
    ;
    ESIv := context.
    {$ifdef CPU64}
rsi
      {$else}
      esi
    {$endif}
    ;
    EDIv := context.
    {$ifdef CPU64}
rdi
      {$else}
      edi
    {$endif}
    ;
    EBPv := context.
    {$ifdef CPU64}
rbp
      {$else}
      ebp
    {$endif}
    ;
    ESPv := context.
    {$ifdef CPU64}
rsp
      {$else}
      esp
    {$endif}
    ;
    EIPv := context.
    {$ifdef CPU64}
rip
      {$else}
      eip
    {$endif}
    ;

    if frm_floating_point_panel <> nil then
    begin
      frm_floating_point_panel.set_context_pointer(@context);
      frm_floating_point_panel.updated_context;
    end;

    updatedisassemblerview;
  end;

  {$endif}

end;

procedure t_debugger.set_single_stepping(Threadid: dword);
var
  i: integer;
begin
  for i := 0 to length(threadlist) - 1 do
    if threadlist[i, 0] = ThreadId then
    begin
      context.ContextFlags := CONTEXT_FULL or CONTEXT_FLOATING_POINT;
      getthreadcontext(threadlist[i, 1], @context);

      context.ContextFlags := CONTEXT_FULL;
      context.EFlags := context.EFlags or $100;
      setthreadcontext(threadlist[i, 1], @context);
      break;
    end;
end;

procedure t_debugger.reset_breakpoint;
var
  zerobreak: _context;
  i: integer;
  int3: byte;
  original, a, written: dword;
begin
  if can_use_debug_regs then
    for i := 0 to length(threadlist) - 1 do
    begin
      suspendthread(threadlist[i, 1]);
      setthreadcontext(threadlist[i, 1], @dr_regs);
      resumethread(threadlist[i, 1]);
    end
  else
  begin
    int3 := $cc;
    for i := 0 to length(int3userbreakpoints) - 1 do
      RewriteCode(processhandle, int3userbreakpoints[i].address, @int3, 1);

    if int3ce_breakpoint.address > 0 then
      RewriteCode(processhandle, int3ce_breakpoint.address, @int3, 1);

  end;
end;

procedure t_debugger.remove_breakpoint;
var
  zerobreak: _context;
  i: integer;
  original, written, a: dword;
begin

end;

function t_debugger.handledebuggerplugins(devent: PDebugEvent): integer;
begin
  {$ifndef net}
  Result := pluginhandler.handledebuggerplugins(devent);
  {$endif}
end;

function t_debugger.injectcode(AddressOfEntryPoint: dword; processhandle: thandle): dword;
  {$ifndef net}
var
  load_library_ptr: pointer;
  get_proc_address_ptr: Pointer;

  injectedlocation: pointer;
  h: Thandle;

  inject: array [0..255] of byte;
  x: dword;

  outp: t_assembler_bytes;
  position, position2: dword;

  dll_location: string;
  startaddresS: dword;
  ihwc_iloc: dword;
  {$endif}
begin
  {$ifndef net}
  h := LoadLibrary('Kernel32.dll');
  if h = 0 then raise Exception.Create('No kernel32.dll loaded');

  try
    get_proc_address_ptr := GetProcAddress(h, 'GetProcAddress');
    if get_proc_address_ptr = nil then raise Exception.Create('GetProcAddress not found');

    load_library_ptr := GetProcAddress(h, 'LoadLibraryA');
    if load_library_ptr = nil then raise Exception.Create('LoadLibraryA not found');

    injectedlocation := VirtualAllocEx(processhandle, nil, 4096, MEM_COMMIT, PAGE_EXECUTE_READWRITE);

    if injectedlocation = nil then raise Exception.Create('Failed to allocate memory');

    dll_location := extractfilepath(application.exename) + 'CEHOOK.DLL';

    position := dword(injectedlocation);
    position2 := 0;
    copymemory(@inject[0], PChar(dll_location + #0), length(dll_location) + 1);
    Inc(position, length(dll_location) + 1);
    Inc(position2, length(dll_location) + 1);

    ihwc_iloc := position;
    copymemory(@inject[position2], PChar('IHWCI'#0), 6);
    Inc(position, 6);
    Inc(position2, 6);
    startaddress := position;

    assemble('PUSHAD', position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('PUSH ' + IntToHex(dword(injectedlocation), 8), position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('CALL ' + IntToHex(dword(load_library_ptr), 8), position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('PUSH ' + IntToHex(ihwc_iloc, 8), position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('PUSH EAX', position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('CALL ' + IntToHex(dword(get_proc_address_ptr), 8), position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('CALL EAX', position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('POPAD', position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    assemble('JMP ' + IntToHex(AddressOfEntryPoint, 8), position, outp);
    copymemory(@inject[position2], outp, length(outp));
    Inc(position, length(outp));
    Inc(position2, length(outp));

    writeprocessmemory(processhandle, injectedlocation, @inject[0], position2, x);
    Result := startaddress;
  finally
    FreeLibrary(h);
  end;

  {$endif}
end;

procedure t_debugger.Execute;
var
  startupinfo: TSTARTUPINFO;
  int3: byte;
  devent: _Debug_EVENT;
  processinfo: _Process_information;
  i, j: integer;
  original: dword;
  tobefrozen: integer;
  notinlist: boolean;
  tid, thnd: dword;

  temp: dword;
  desc, opcode: string;

  seperator: integer;
  fb: integer;
  nb: integer;
  address: string;
  offset: uint_ptr;

  errorlog: textfile;
  times: integer;
  debugpatch: integer;
  previousexception: dword;
  mbi: _MEMORY_BASIC_INFORMATION;

  hthr: thandle;

  asciistring: pansichar;
  unicodestring: pwidechar;
  bytesread: dword;
  err: string;

  found: boolean;

  a, b, c: dword;
  ab: byte;
  selector_entry: _LDT_ENTRY;

  oldcontext: _CONTEXT;

  exefile: file;
  dosheader: ^IMAGE_DOS_HEADER;
  Optionalheader: ^IMAGE_OPTIONAL_HEADER;
  ExeHeader: array [0..4095] of byte;
  AddressOfEntryPoint: dword;

  dot_net: boolean;
  first_break: boolean;
  creationhandle_d: boolean;
begin

  AddressOfEntryPoint := 0;
  setlength(processes, 0);
  creationhandle_d := False;

  zeromemory(@dr_regs, sizeof(dr_regs));
  dr_regs.ContextFlags := CONTEXT_DEBUG_REGISTERS;

  previousexception := 0;
  times := 0;
  debugpatch := 0;

  int3 := $cc;
  breakpointset := False;
  readonlyset := False;

  ProcessHandler.ProcessHandle := 0;

  tobefrozen := -1;
  FillMemory(@STARTUPINFO, sizeof(STARTUPINFO), 0);
  STARTUPINFO.cb := sizeof(STARTUPINFO);

  try

    if create_a_process then
    begin
      filemode := 0;
      assignfile(exefile, filename);
      try
        reset(exefile, 1);
      except
        attachedevent.SetEvent;
        err := 'The file can''t be opened!';
        messagebox(0, PChar(err), 'Create failure', mb_ok);
        exit;
      end;

      try
        temp := 0;
        blockread(exefile, exeheader[0], 4096, temp);
        if temp > 0 then
        begin
          dosheader := @exeheader[0];
          optionalheader := pointer(dword(dosheader) + dosheader._lfanew + 24);

          AddressOfEntryPoint := optionalheader.ImageBase + optionalheader.AddressOfEntryPoint;
        end;
      finally
        closefile(exefile);
      end;

      if not Createprocess(nil, PChar(filename + ' ' + parameters), nil, nil, False,
        (CREATE_SUSPENDED or DEBUG_PROCESS or NORMAL_PRIORITY_CLASS), nil, nil, Startupinfo, processinfo) then
      begin
        attachedevent.SetEvent;

        err := 'Debloat Engine failed to create the process. (Error=' + PChar(
          IntToStr(GetLastError)) + ')';
        messagebox(0, PChar(err), 'Create failure', mb_ok);

        {$ifndef net}
        postmessage(mainform.Handle, WM_USER + 1, 0, 0);
        {$endif}
        exit;
      end;

      readprocessmemory(processinfo.hProcess, pointer(addressofentrypoint), @originalbyte, 1, temp);

      resumethread(processinfo.hThread);
    end
    else
    begin

      {$ifdef netserver}
      restore_nt_open_process;
{$else}
      if form_settings.cb_kernel_open_process.Checked then
        restore_nt_open_process;
      {$endif}

      if not DebugActiveProcess(open_process_id) then
      begin
        attachedevent.SetEvent;

        {$ifndef net}
        err := 'Debloat Engine failed to attach to the process. (Error=' + IntToStr(GetLastError) + ')';
        messagebox(0, PChar(err), 'Attach failure', mb_ok);
        postmessage(mainform.Handle, WM_USER + 1, 0, 0);
        {$endif}
        exit;
      end;

    end;

    DebugSetProcessKillOnExit(True);
    running := True;

    while not terminated and debugging do
    begin

      if WaitForDebugEvent(devent, 4000) then
      begin
        {$ifndef net}
        if handledebuggerplugins(@devent) = 1 then
          continue;
        {$endif}

        continue;

      end;

    end;

  except
    messagebox(0, 'Debugger crash', 'CE Debugger', mb_ok);
  end;

  OutputDebugString('End of debuggerthread');

  setlength(userbreakpoints, 0);
  setlength(int3userbreakpoints, 0);

  for i := 0 to length(processes) - 1 do
    if processes[i].running then DebugActiveProcessStop(processes[i].ProcessID);

  attached := False;
  attachedevent.SetEvent;

  setlength(threadlist, 0);
  {$ifndef net}
  postmessage(mainform.Handle, WM_USER + 1, 0, 0);
  {$endif}
end;

initialization
  cr_debugging := TCriticalSection.Create;

  krn := LoadLibrary('Kernel32.dll');
  if krn <> 0 then
  begin
    @DebugBreakProcess := GetProcAddress(krn, 'DebugBreakProcess');
    @DebugSetProcessKillOnExit := GetProcAddress(krn, 'DebugSetProcessKillOnExit');
    @DebugActiveProcessStop := GetProcAddress(krn, 'DebugActiveProcessStop');
    @IsDebuggerPresent := GetProcAddress(krn, 'IsDebuggerPresent');
    is_debugger_present_location := DworD(GetProcAddress(krn, 'IsDebuggerPresent'));

    if @DebugBreakProcess = nil then @DebugBreakProcess := @debug_break_prostitute;

    if @DebugSetProcessKillOnExit = nil then
      @DebugSetProcessKillOnExit := @debug_set_process_kill_on_exit_protitute;

    if @DebugActiveProcessStop = nil then
      @DebugActiveProcessStop := @debug_active_process_stop_prostitute;

  end;

  ntdlllib := LoadLibrary('ntdll.dll');
  if ntdlllib <> 0 then
  begin
    dbg_ui_debug_active_process := getprocaddress(ntdlllib, 'DbgUiDebugActiveProcess');
    dbg_break_point_location := dword(getprocaddress(ntdlllib, 'DbgBreakPoint'));

    NtQueryInformationProcess := nil;
    NtQueryInformationProcess := GetProcAddress(ntdlllib, 'NtQueryInformationProcess');

    ntsuspendprocess := nil;
    ntsuspendprocess := GetProcAddress(ntdlllib, 'NtSuspendProcess');
    ntresumeprocess := GetProcAddress(ntdlllib, 'NtResumeProcess');
    freelibrary(ntdlllib);
  end;

finalization
  if cr_debugging <> nil then
    cr_debugging.Free;

end.
