unit NetworkDebuggerInterface;

{$mode delphi}

interface

uses

  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  Classes, SysUtils, cefuncproc, newkernelhandler,
  DebuggerInterface, networkInterface, networkInterfaceApi,
  contnrs{$ifdef darwin},macport, macportdefines{$endif};

type
  t_network_debugger_interface = class(t_debugger_interface)
  private
    handle: THandle;
    lastevent: t_network_debug_event;
    fsinglestep_next_continue: boolean;

  public
    function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
      override;
    function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD;
      dwContinueStatus: DWORD): BOOL; override;
    function SetThreadContext(hThread: THandle; const lpContext: TContext;
      is_frozen_thread: boolean = False): BOOL; override;
    function GetThreadContext(hThread: THandle; var lpContext: TContext;
      is_frozen_thread: boolean = False): BOOL; override;

    function set_thread_context_arm(hThread: THandle; const lpContext: TArmContext;
      is_frozen_thread: boolean = False): BOOL; override;
    function get_thread_context_arm(hThread: THandle; var lpContext: TArmContext;
      is_frozen_thread: boolean = False): BOOL; override;
    function get_thread_context_arm64(hThread: THandle; var lpContext: TArm64Context;
      is_frozen_thread: boolean = False): BOOL; override;
    function set_thread_context_arm64(hThread: THandle; const lpContext: TArm64Context;
      is_frozen_thread: boolean = False): BOOL; override;

    function get_last_branch_records(lbr: pointer): integer; override;
    function can_report_exact_debug_register_trigger: boolean; override;

    function DebugActiveProcess(dwProcessId: DWORD): WINBOOL; override;
    property single_step_next_continue: boolean read fsinglestep_next_continue
      write fsinglestep_next_continue;

    destructor Destroy; override;
    constructor Create;
  end;

function SetThreadContext(hThread: THandle; const lpContext: TContext): BOOL;
function GetThreadContext(hThread: THandle; var lpContext: TContext): BOOL;
function set_thread_context_arm(hThread: THandle; const lpContext: TArmContext): BOOL;
function get_thread_context_arm(hThread: THandle; var lpContext: TArmContext): BOOL;
function get_thread_context_arm64(hThread: THandle; var lpContext: TArm64Context): BOOL;
function set_thread_context_arm64(hThread: THandle; const lpContext: TArm64Context): BOOL;

implementation

uses debuggertypedefinitions, ProcessHandlerUnit;

const
  network_context_type_x86 = 0;
  network_context_type_x86_64 = 1;
  network_context_type_arm = 2;
  network_context_type_arm64 = 3;

type
  t_network_x86_32_context = packed record
    ebx: dword;
    ecx: dword;
    edx: dword;
    esi: dword;
    edi: dword;
    ebp: dword;
    eax: dword;
    ds: integer;
    es: integer;
    fs: integer;
    gs: integer;
    orig_eax: dword;
    eip: dword;
    cs: integer;
    eflags: dword;
    esp: dword;
    ss: integer;

    fp: TXmmSaveArea;
  end;

  p_network_x86_32_context = ^t_network_x86_32_context;

  t_network_x86_64_context = packed record
    r15: qword;
    r14: qword;
    r13: qword;
    r12: qword;
    rbp: qword;
    rbx: qword;
    r11: qword;
    r10: qword;
    r9: qword;
    r8: qword;
    rax: qword;
    rcx: qword;
    rdx: qword;
    rsi: qword;
    rdi: qword;
    orig_rax: qword;
    rip: qword;
    cs: qword;
    eflags: qword;
    rsp: qword;
    ss: qword;
    fs_base: qword;
    gs_base: qword;
    ds: qword;
    es: qword;
    fs: qword;
    gs: qword;
    fp: TXmmSaveArea;
  end;
  p_network_x86_64_context = ^t_network_x86_64_context;

  t_network_arm_32_context = packed record
    R0: DWORD;
    R1: DWORD;
    R2: DWORD;
    R3: DWORD;
    R4: DWORD;
    R5: DWORD;
    R6: DWORD;
    R7: DWORD;
    R8: DWORD;
    R9: DWORD;
    R10: DWORD;
    FP: DWORD;
    IP: DWORD;
    SP: DWORD;
    LR: DWORD;
    PC: DWORD;
    CPSR: DWORD;
    ORIG_R0: DWORD;

    fpu: record
      regs: array [0..31] of QWORD;
      control: DWORD;
      end;
  end;

  t_network_arm_64_context = record
    regs: TARM64CONTEXT_REGISTERS;
    SP: QWORD;
    PC: QWORD;
    PSTATE: QWORD;

    fp: record
      vregs: array [0..31] of m128a;
      fpsr: uint32;
      fpcr: uint32;
      reserved: array [0..1] of uint32;
      end;
  end;

  t_network_context = packed record
    contextsize: uint32;
    contexttype: uint32;
    case integer of
      0: (contextx86: t_network_x86_32_context);
      1: (contextx86_64: t_network_x86_64_context);
      2: (contextarm32: t_network_arm_32_context);
      3: (contextarm64: t_network_arm_64_context);
  end;
  p_network_context = ^t_network_context;

function SetThreadContext(hThread: THandle; const lpContext: TContext): bool;
var
  context: t_network_context;
  c: tce_connection = nil;
begin
  Result := False;
  c := getConnection;
  if c <> nil then
  begin
    {$ifdef cpu64}
    if processhandler.is64Bit then
    begin
      context.contextsize:=sizeof(t_network_x86_64_context)+8;
      context.contexttype:=1;

      context.contextx86_64.r15:=lpcontext.r15;
      context.contextx86_64.r14:=lpcontext.r14;
      context.contextx86_64.r13:=lpcontext.r13;
      context.contextx86_64.r12:=lpcontext.r12;
      context.contextx86_64.rbp:=lpcontext.rbp;
      context.contextx86_64.rbx:=lpcontext.Rbx;
      context.contextx86_64.r11:=lpcontext.R11;
      context.contextx86_64.r10:=lpcontext.R10;
      context.contextx86_64.r9:= lpcontext.R9;
      context.contextx86_64.r8:= lpcontext.R8;
      context.contextx86_64.rax:=lpcontext.Rax;
      context.contextx86_64.rcx:=lpcontext.Rcx;
      context.contextx86_64.rdx:=lpcontext.Rdx;
      context.contextx86_64.rsi:=lpcontext.Rsi;
      context.contextx86_64.rdi:=lpcontext.Rdi;

      context.contextx86_64.orig_rax:=lpcontext.P1Home;
      context.contextx86_64.rip:=lpcontext.rip;
      context.contextx86_64.cs:=lpcontext.SegCs;
      context.contextx86_64.eflags:=lpcontext.EFlags;
      context.contextx86_64.rsp:=lpcontext.rsp;
      context.contextx86_64.ss:=lpcontext.Segss;
      context.contextx86_64.fs_base:=lpcontext.P2Home;
      context.contextx86_64.gs_base:=lpcontext.P3Home;
      context.contextx86_64.ds:=lpcontext.Segds;
      context.contextx86_64.es:=lpcontext.Seges;
      context.contextx86_64.fs:=lpcontext.Segfs;
      context.contextx86_64.gs:=lpcontext.Seggs;
      context.contextx86_64.fp:=lpcontext.FltSave;
    end
    else
    {$endif}
    begin
      context.contextsize := sizeof(t_network_x86_64_context) + 8;
      context.contexttype := 0;

      context.contextx86.ebx := lpcontext.
      {$ifdef cpu64}
rbx
        {$else}
        ebx
      {$endif}
      ;
      context.contextx86.ecx := lpcontext.
      {$ifdef cpu64}
rcx
        {$else}
        ecx
      {$endif}
      ;
      context.contextx86.edx := lpcontext.
      {$ifdef cpu64}
rdx
        {$else}
        edx
      {$endif}
      ;
      context.contextx86.esi := lpcontext.
      {$ifdef cpu64}
rsi
        {$else}
        esi
      {$endif}
      ;
      context.contextx86.edi := lpcontext.
      {$ifdef cpu64}
rdi
        {$else}
        edi
      {$endif}
      ;
      context.contextx86.ebp := lpcontext.
      {$ifdef cpu64}
rbp
        {$else}
        ebp
      {$endif}
      ;
      context.contextx86.eax := lpcontext.
      {$ifdef cpu64}
rax
        {$else}
        eax
      {$endif}
      ;
      context.contextx86.ds := lpcontext.segds;
      context.contextx86.es := lpcontext.seges;
      context.contextx86.fs := lpcontext.segfs;
      context.contextx86.gs := lpcontext.seggs;
      context.contextx86.eip := lpcontext.
      {$ifdef cpu64}
rip
        {$else}
        eip
      {$endif}
      ;
      context.contextx86.cs := lpcontext.segcs;
      context.contextx86.eflags := lpcontext.EFlags;
      context.contextx86.esp := lpcontext.
      {$ifdef cpu64}
rsp
        {$else}
        esp
      {$endif}
      ;
      context.contextx86.ss := lpcontext.segss;
      context.contextx86.fp := lpcontext.
      {$ifdef cpu64}
FltSave
        {$else}
        ext
      {$endif}
      ;
    end;

    Result := c.setContext(processhandle, hThread, @context, context.contextsize);
  end;
end;

function GetThreadContext(hThread: THandle; var lpContext: TContext): BOOL;
var
  context: p_network_context = nil;
  c: tce_connection = nil;
begin
  Result := False;

  zeromemory(@lpContext, sizeof(TContext));

  c := getConnection;
  if c <> nil then
  begin
    context := c.allocate_and_get_context(processhandle, hThread);
    try
      if (context <> nil) and (processhandler.system_architecture = arch_x86) then
      begin
        {$ifdef cpu64}
        if processhandler.is64Bit then
        begin
          if context^.contexttype<>network_context_type_x86_64 then
          begin
            OutputDebugString('Expected X86_64 context, received type '+context^.contexttype.ToString);
            exit(false);
          end;
          lpcontext.r15:=context^.contextx86_64.r15;
          lpcontext.r14:=context^.contextx86_64.r14;
          lpcontext.r13:=context^.contextx86_64.r13;
          lpcontext.r12:=context^.contextx86_64.r12;
          lpcontext.rbp:=context^.contextx86_64.rbp;
          lpcontext.Rbx:=context^.contextx86_64.rbx;
          lpcontext.R11:=context^.contextx86_64.r11;
          lpcontext.R10:=context^.contextx86_64.r10;
          lpcontext.R9:=context^.contextx86_64.r9;
          lpcontext.R8:=context^.contextx86_64.r8;
          lpcontext.Rax:=context^.contextx86_64.rax;
          lpcontext.Rcx:=context^.contextx86_64.rcx;
          lpcontext.Rdx:=context^.contextx86_64.rdx;
          lpcontext.Rsi:=context^.contextx86_64.rsi;
          lpcontext.Rdi:=context^.contextx86_64.rdi;

          lpcontext.P1Home:=context^.contextx86_64.orig_rax;
          lpcontext.rip:=context^.contextx86_64.rip;
          lpcontext.SegCs:=context^.contextx86_64.cs;
          lpcontext.EFlags:=context^.contextx86_64.eflags;
          lpcontext.rsp:=context^.contextx86_64.rsp;
          lpcontext.Segss:=context^.contextx86_64.ss;
          lpcontext.P2Home:=context^.contextx86_64.fs_base;
          lpcontext.P3Home:=context^.contextx86_64.gs_base;
          lpcontext.Segds:=context^.contextx86_64.ds;
          lpcontext.Seges:=context^.contextx86_64.es;
          lpcontext.Segfs:=context^.contextx86_64.fs;
          lpcontext.Seggs:=context^.contextx86_64.gs;
          lpcontext.FltSave:=context^.contextx86_64.fp;
        end
        else
        {$endif}
        begin
          if context^.contexttype <> network_context_type_x86 then
          begin
            OutputDebugString('Expected X86_32 context, received type ' +
              context^.contexttype.ToString);
            exit(False);
          end;

          lpcontext.
          {$ifdef cpu64}
rbx
          {$else}
            ebx
          {$endif}
          := context^.contextx86.ebx;
          lpcontext.
          {$ifdef cpu64}
rcx
          {$else}
            ecx
          {$endif}
          := context^.contextx86.ecx;
          lpcontext.
          {$ifdef cpu64}
rdx
          {$else}
            edx
          {$endif}
          := context^.contextx86.edx;
          lpcontext.
          {$ifdef cpu64}
rsi
          {$else}
            esi
          {$endif}
          := context^.contextx86.esi;
          lpcontext.
          {$ifdef cpu64}
rdi
          {$else}
            edi
          {$endif}
          := context^.contextx86.edi;
          lpcontext.
          {$ifdef cpu64}
rbp
          {$else}
            ebp
          {$endif}
          := context^.contextx86.ebp;
          lpcontext.
          {$ifdef cpu64}
rax
          {$else}
            eax
          {$endif}
          := context^.contextx86.eax;
          lpcontext.segds := context^.contextx86.ds;
          lpcontext.seges := context^.contextx86.es;
          lpcontext.segfs := context^.contextx86.fs;
          lpcontext.seggs := context^.contextx86.gs;

          lpcontext.
          {$ifdef cpu64}
rip
          {$else}
            eip
          {$endif}
          := context^.contextx86.eip;
          lpcontext.segcs := context^.contextx86.cs;
          lpcontext.EFlags := context^.contextx86.eflags;
          lpcontext.
          {$ifdef cpu64}
rsp
          {$else}
            esp
          {$endif}
          := context^.contextx86.esp;
          lpcontext.segss := context^.contextx86.ss;
          lpcontext.
          {$ifdef cpu64}
FltSave
          {$else}
            ext
          {$endif}
          := context^.contextx86.fp;
        end;
      end;
    finally
      if context <> nil then
        FreeMemAndNil(context);
    end;
  end;

  Result := lpContext.
    {$ifdef cpu64}
rip
    {$else}
    eip
    {$endif}
    <> 0;
end;

function set_thread_context_arm(hThread: THandle; const lpContext: TArmContext): BOOL;
var
  carm: t_network_context;
  c: tce_connection = nil;
begin
  Result := False;
  c := getConnection;
  if c <> nil then
  begin
    carm.contextsize := sizeof(t_network_arm_32_context) + 8;
    carm.contexttype := 2;

    carm.contextarm32.R0 := lpContext.R0;
    carm.contextarm32.R1 := lpContext.R1;
    carm.contextarm32.R2 := lpContext.R2;
    carm.contextarm32.R3 := lpContext.R3;
    carm.contextarm32.R4 := lpContext.R4;
    carm.contextarm32.R5 := lpContext.R5;
    carm.contextarm32.R6 := lpContext.R6;
    carm.contextarm32.R7 := lpContext.R7;
    carm.contextarm32.R8 := lpContext.R8;
    carm.contextarm32.R9 := lpContext.R9;
    carm.contextarm32.R10 := lpContext.R10;
    carm.contextarm32.FP := lpContext.FP;
    carm.contextarm32.IP := lpContext.IP;
    carm.contextarm32.SP := lpContext.SP;
    carm.contextarm32.LR := lpContext.LR;
    carm.contextarm32.PC := lpContext.PC and $fffffffe;
    carm.contextarm32.CPSR := lpContext.CPSR;
    carm.contextarm32.ORIG_R0 := lpContext.ORIG_R0;

    CopyMemory(@carm.contextarm32.fpu.regs[0], @lpContext.fpu[0], 32 * sizeof(qword));
    carm.contextarm32.fpu.control := lpContext.fpureg;

    Result := c.setContext(processhandle, hThread, @carm, carm.contextsize);
  end;
end;

function get_thread_context_arm(hThread: THandle; var lpContext: TArmContext): BOOL;
var
  carm: p_network_context = nil;
  c: tce_connection = nil;
begin
  Result := False;

  c := getConnection;
  if c <> nil then
  begin
    carm := c.allocate_and_get_context(processhandle, hThread);
    try
      if (carm <> nil) and (processhandler.system_architecture = arch_arm) then
      begin
        if processhandler.is64Bit then
        begin
          lpContext.PC := $64646464;
        end
        else
        begin
          if carm^.contexttype <> network_context_type_arm then
          begin
            OutputDebugString('Expected ARM context, received type ' + carm^.contexttype.ToString);
            exit(False);
          end;

          lpContext.R0 := carm^.contextarm32.R0;
          lpContext.R1 := carm^.contextarm32.R1;
          lpContext.R2 := carm^.contextarm32.R2;
          lpContext.R3 := carm^.contextarm32.R3;
          lpContext.R4 := carm^.contextarm32.R4;
          lpContext.R5 := carm^.contextarm32.R5;
          lpContext.R6 := carm^.contextarm32.R6;
          lpContext.R7 := carm^.contextarm32.R7;
          lpContext.R8 := carm^.contextarm32.R8;
          lpContext.R9 := carm^.contextarm32.R9;
          lpContext.R10 := carm^.contextarm32.R10;
          lpContext.FP := carm^.contextarm32.FP;
          lpContext.IP := carm^.contextarm32.IP;
          lpContext.SP := carm^.contextarm32.SP;
          lpContext.LR := carm^.contextarm32.LR;
          lpContext.PC := carm^.contextarm32.PC;
          lpContext.CPSR := carm^.contextarm32.CPSR;
          lpContext.ORIG_R0 := carm^.contextarm32.ORIG_R0;

          if (lpContext.CPSR and (1 shl 5)) <> 0 then
            lpContext.PC := lpContext.PC or 1;

          CopyMemory(@lpContext.fpu[0], @carm^.contextarm32.fpu.regs[0], 32 * sizeof(qword));
          lpcontext.fpureg := carm^.contextarm32.fpu.control;

          Result := True;
        end;
      end;
    finally
      if (carm <> nil) then
        FreeMemAndNil(carm);
    end;
  end;
end;

function get_thread_context_arm64(hThread: THandle; var lpContext: TArm64Context): BOOL;
var
  carm64: p_network_context = nil;
  c: tce_connection = nil;
begin
  Result := False;

  c := getConnection;
  if c <> nil then
  begin
    carm64 := c.allocate_and_get_context(processhandle, hThread);
    try

      if (carm64 <> nil) and (processhandler.system_architecture = arch_arm) then
      begin
        if processhandler.is64Bit then
        begin
          if carm64^.contexttype <> network_context_type_arm64 then
          begin
            OutputDebugString('Expected ARM64 context, received type ' +
              carm64^.contexttype.ToString);
            exit(False);
          end;

          lpContext.regs := carm64^.contextarm64.regs;
          lpContext.SP := carm64^.contextarm64.SP;
          lpContext.PC := carm64^.contextarm64.PC;
          lpContext.PSTATE := carm64^.contextarm64.PSTATE;
          copymemory(@lpContext.fp.vregs[0], @carm64^.contextarm64.fp.vregs[0], 32 * 16);
          lpContext.fp.fpsr := carm64^.contextarm64.fp.fpsr;
          {$ifdef darwin}
          lpContext.fp.fpcs:=carm64^.contextarm64.fp.fpcr;
          {$else}
          lpContext.fp.fpcr := carm64^.contextarm64.fp.fpcr;
          {$endif}

          Result := True;
        end;
      end;
    finally
      if (carm64 <> nil) then
        FreeMemAndNil(carm64);
    end;
  end;
end;

function set_thread_context_arm64(hThread: THandle; const lpContext: TArm64Context): BOOL;
var
  carm64: t_network_context;
  c: tce_connection = nil;
begin
  Result := False;
  c := getConnection;
  if c <> nil then
  begin
    carm64.contextsize := sizeof(t_network_arm_64_context) + 8;
    carm64.contexttype := 3;

    carm64.contextarm64.regs := lpcontext.regs;
    carm64.contextarm64.SP := lpcontext.SP;
    carm64.contextarm64.PC := lpcontext.PC;
    carm64.contextarm64.PSTATE := lpcontext.PSTATE;
    copymemory(@carm64.contextarm64.fp.vregs[0], @lpcontext.fp.vregs[0], 32 * 16);
    carm64.contextarm64.fp.fpsr := lpcontext.fp.fpsr;
    {$ifdef darwin}
    carm64.contextarm64.fp.fpcr:=lpcontext.fp.fpcs;
    {$else}
    carm64.contextarm64.fp.fpcr := lpcontext.fp.fpcr;
    {$endif}

    Result := c.setContext(processhandle, hThread, @carm64, carm64.contextsize);
  end;
end;

function t_network_debugger_interface.WaitForDebugEvent(var lpDebugEvent: TDebugEvent;
  dwMilliseconds: DWORD): BOOL;
var
  c: tce_connection;
begin

  Result := False;
  c := getConnection;
  if c <> nil then
  begin
    lastevent.signal := 5;

    Result := c.WaitForDebugEvent(handle, dwMilliseconds * 5, lastevent);

    if Result then
    begin

      lpDebugEvent.dwThreadId := lastevent.threadid;
      lpDebugEvent.dwProcessId := processid;

      case lastevent.signal of
        -1:
        begin
          lpDebugEvent.dwDebugEventCode := CREATE_THREAD_DEBUG_EVENT;
          lpDebugEvent.CreateThread.hThread := lastevent.threadid;
        end;
        -2:
        begin
          lpDebugEvent.dwDebugEventCode := CREATE_PROCESS_DEBUG_EVENT;
          lpDebugEvent.CreateProcessInfo.hProcess := handle;
          lpDebugEvent.CreateProcessInfo.hThread := lastevent.threadid;

          fmax_instruction_breakpoint_count := lastevent.createProcess.maxBreakpointCount;
          fmax_watchpoint_breakpoint_count := lastevent.createProcess.max_watchpoint_count;
          fmax_shared_breakpoint_count := lastevent.createProcess.max_shared_breakpoints;
        end;

        5:
        begin
          lpDebugEvent.dwDebugEventCode := EXCEPTION_DEBUG_EVENT;
          lpDebugEvent.Exception.dwFirstChance := 1;
          lpDebugEvent.Exception.ExceptionRecord.NumberParameters := 0;

          lpDebugEvent.Exception.ExceptionRecord.ExceptionCode := EXCEPTION_SINGLE_STEP;
          lpDebugEvent.Exception.ExceptionRecord.ExceptionAddress := pointer(lastevent.address);

        end;

        19:
        begin

          ContinueDebugEvent(handle, lastevent.threadid, DBG_CONTINUE);
          Result := False;
        end;

        else
        begin

          ContinueDebugEvent(handle, lastevent.threadid, DBG_EXCEPTION_NOT_HANDLED);
          Result := False;
        end;
      end;
    end;
  end;

end;

function t_network_debugger_interface.ContinueDebugEvent(dwProcessId: DWORD;
  dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
var
  c: tce_connection;
begin

  Result := False;
  c := getConnection;
  if c <> nil then
  begin
    if dwContinueStatus = DBG_CONTINUE then
    begin
      if fsinglestep_next_continue then
        Result := c.ContinueDebugEvent(handle, dwThreadID, 2)
      else
        Result := c.ContinueDebugEvent(handle, dwThreadID, 1);

      fsinglestep_next_continue := False;
    end
    else
      Result := c.ContinueDebugEvent(handle, dwThreadID, 0);
  end;

end;

function t_network_debugger_interface.set_thread_context_arm(hThread: THandle;
  const lpContext: TArmContext; is_frozen_thread: boolean = False): BOOL;
begin
  exit(NetworkDebuggerInterface.set_thread_context_arm(hThread, lpContext));
end;

function t_network_debugger_interface.set_thread_context_arm64(hThread: THandle;
  const lpContext: TArm64Context; is_frozen_thread: boolean = False): BOOL;
begin
  exit(NetworkDebuggerInterface.set_thread_context_arm64(hThread, lpContext));
end;

function t_network_debugger_interface.get_thread_context_arm64(hThread: THandle;
  var lpContext: TArm64Context; is_frozen_thread: boolean = False): BOOL;
begin
  exit(NetworkDebuggerInterface.get_thread_context_arm64(hThread, lpContext));
end;

function t_network_debugger_interface.get_thread_context_arm(hThread: THandle;
  var lpContext: TArmContext; is_frozen_thread: boolean = False): BOOL;
begin
  exit(NetworkDebuggerInterface.get_thread_context_arm(hthread, lpcontext));
end;

function t_network_debugger_interface.SetThreadContext(hThread: THandle;
  const lpContext: TContext; is_frozen_thread: boolean = False): BOOL;
begin
  exit(NetworkDebuggerInterface.SetThreadContext(hthread, lpcontext));
end;

function t_network_debugger_interface.GetThreadContext(hThread: THandle;
  var lpContext: TContext; is_frozen_thread: boolean = False): BOOL;
begin
  exit(NetworkDebuggerInterface.GetThreadContext(hthread, lpcontext));
end;

function t_network_debugger_interface.get_last_branch_records(lbr: pointer): integer;
begin
  Result := 0;
end;

function t_network_debugger_interface.DebugActiveProcess(dwProcessId: DWORD): WINBOOL;
var
  c: tce_connection;
begin
  Result := False;
  processhandler.processid := dwProcessID;
  Open_Process;

  handle := ProcessHandle;

  if (handle <> 0) then
  begin
    c := getConnection;
    if c <> nil then
      Result := c.start_debug(handle);

  end;

end;

function t_network_debugger_interface.can_report_exact_debug_register_trigger: boolean;
begin
  Result := False;
end;

destructor t_network_debugger_interface.Destroy;
begin

  inherited Destroy;
end;

constructor t_network_debugger_interface.Create;
begin
  inherited Create;

  f_debugger_capabilities := [dbc_hardware_breakpoint];

  if processhandler.system_architecture = arch_x86 then
    f_debugger_capabilities := f_debugger_capabilities + [dbc_can_use_int1_based_breakpoints];

end;

end.
