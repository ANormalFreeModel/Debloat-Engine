unit DEENGVMDebuggerInterface;

{$mode delphi}

interface

{$ifdef windows}

uses
  jwawindows, windows, Classes, SysUtils,cefuncproc, newkernelhandler,
  DebuggerInterface,contnrs, vmxfunctions;
{$else}

uses Classes, DebuggerInterface;
{$endif}

type
  tdeengvm_resumer_thread = class(TThread)
  public
    {$ifdef windows}
    procedure Execute; override;
    {$endif}
  end;

  tdeengvm_debug_interface = class(t_debugger_interface)
  private
    {$ifdef windows}
    lastfrozen_id: integer;
    current_frozen_id: integer;
    current_frozen_state: TPageEventExtended;

    last_continue_was_a_step: boolean;

    resumer_thread: tdeengvm_resumer_thread;

    process_cr3: qword;

    procedure stepping_thread_lost;

    function set_break_event(var lpDebugEvent: TDebugEvent; frozen_thread_id: integer): boolean;

    {$endif}
  public
    {$ifdef windows}
    usermodeloopint3: qword;
    kernelmodeloopint3: qword; static;
    on_steppingthread_loss: TNotifyEvent;
    constructor create;
    destructor destroy; override;
    function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL; override;
    function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL; override;
    function SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean=false): BOOL; override;
    function GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean=false):  BOOL; override;

    function DebugActiveProcess(dwProcessId: DWORD): BOOL; override;
    function needs_to_attach: boolean; override;
    function controls_the_thread_list: boolean; override;
    function uses_debug_registers: boolean; override;
    {$endif}

  end;

var
  deengvm_bp_unfreezeselfcounter: integer;

implementation

{$ifdef windows}
uses DBK32functions, ProcessHandlerUnit, symbolhandler, simpleaobscanner,
  commonTypeDefs, symbolhandlerstructs, globals;

resourcestring
  rs_deengvm_level_not_for32_bit = 'DEENGVM level debug does not work on the 32-bit CE';
  rs_deengvm_function_needs_deengvm = 'Sorry, but you need DEENGVM for DEENGVM level debugging';

procedure tdeengvm_resumer_thread.Execute;
var
  shortstate: TDEENGVMBPShortState;
  listsize: integer;
  sleeptime: integer;
  i: integer;

  inuse: byte;
  continueMethod: byte;
  cid: TClientID;
  thisprocess: dword;
  had_to_unfreeze: boolean;
begin
  thisprocess:=GetCurrentProcessId;

  sleeptime:=1000;
  while not terminated do
  begin
    had_to_unfreeze:=false;
    listsize:=deengvm_bp_getBrokenThreadListSize;

    for i:=0 to listsize-1 do
    begin
      if deengvm_bp_getBrokenThreadEventShort(i,shortstate)=0 then
      begin
        inuse:=shortstate.status and $ff;
        continueMethod:=shortstate.status shl 8;
        if (inuse=1) and (continueMethod=0) then
        begin
          if getClientIDFromDEENGVMBPShortState(shortstate, cid) then
          begin
            if cid.UniqueProcess=thisprocess then
            begin

              had_to_unfreeze:=true;
              deengvm_bp_resumeBrokenThread(i,2);
              inc(deengvm_bp_unfreezeselfcounter);
            end;
          end;
        end;
      end;
    end;

    if had_to_unfreeze then
      sleeptime:=sleeptime div 2
    else
      sleeptime:=min(1000, sleeptime*2+1);

    if sleeptime=0 then
    asm
     pause
    end;
    sleep(sleeptime);
  end;
end;

function tdeengvm_debug_interface.set_break_event(var lpDebugEvent: TDebugEvent; frozen_thread_id: integer):boolean;
var
  watchid, status: integer;
  clientid: TClientID;
begin
  result:=false;
  if deengvm_bp_getBrokenThreadEventFull(frozen_thread_id, watchid, status, current_frozen_state)=0 then
  begin
    result:=true;
    current_frozen_id:=frozen_thread_id;
    lpDebugEvent.dwDebugEventCode:=EXCEPTION_DEBUG_EVENT;
    lpDebugEvent.Exception.dwFirstChance:=1;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionAddress:=pointer(current_frozen_state.basic.RIP);
    lpDebugEvent.Exception.ExceptionRecord.ExceptionCode:=EXCEPTION_DEENGVM_BREAKPOINT;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionFlags:=watchid;
    lpDebugEvent.Exception.ExceptionRecord.NumberParameters:=6;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[0]:=frozen_thread_id;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[1]:=current_frozen_state.basic.CR3;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[2]:=current_frozen_state.basic.FSBASE;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[3]:=current_frozen_state.basic.GSBASE;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[4]:=current_frozen_state.basic.GSBASE_KERNEL;
    lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[5]:=ifthen<ULONG_PTR>(process_cr3<>current_frozen_state.basic.CR3,1,0);

    if getClientIDFromDEENGVMBPState(current_frozen_state, clientID) then
    begin
      lpDebugEvent.dwProcessId:=clientID.UniqueProcess;
      lpDebugEvent.dwThreadId:=clientID.UniqueThread;

      if lpDebugEvent.dwProcessId=GetCurrentProcessId then exit(false);
    end
    else
    begin

      lpDebugEvent.dwProcessId:=current_frozen_state.basic.CR3 or (1 shl 31);
      lpDebugEvent.dwThreadId:=current_frozen_state.basic.GSBASE;
      if lpDebugEvent.dwThreadId=0 then
        lpDebugEvent.dwThreadId:=current_frozen_state.basic.FSBASE;

      if lpDebugEvent.dwThreadId=0 then
        lpDebugEvent.dwThreadId:=current_frozen_state.basic.GSBASE_KERNEL;

      lpDebugEvent.dwThreadId:=lpDebugEvent.dwThreadId or (1 shl 31);
    end;

  end;
end;

procedure tdeengvm_debug_interface.stepping_thread_lost;
begin
  if assigned(on_steppingthread_loss) then
    on_steppingthread_loss(self);
end;

function tdeengvm_debug_interface.WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
var
  starttime: qword;
  listsize: integer;
  i: integer;
  shortstate: TDEENGVMBPShortState;

  inuse: byte;
  continueMethod: byte;
  cid: TClientID;
begin
  starttime:=GetTickCount64;

  result:=false;

  repeat
    listsize:=deengvm_bp_getBrokenThreadListSize;

    if last_continue_was_a_step then
    begin
      last_continue_was_a_step:=false;

      while gettickcount64<starttime+5000 do
      begin
        if deengvm_bp_getBrokenThreadEventShort(lastfrozen_id, shortstate)=0 then
        begin
          if (shortstate.status and $ff)=2 then
          begin
            tthread.Queue(TThread.CurrentThread, stepping_thread_lost);
            break;
          end;

          if (shortstate.status shr 8)=0 then
          begin

            exit(set_break_event(lpDebugEvent, lastfrozen_id));
          end;

          asm
          pause
          end;
          sleep(0);
        end
        else
          break;
      end;
    end;

    for i:=0 to listsize-1 do
    begin
      if deengvm_bp_getBrokenThreadEventShort(i,shortstate)=0 then
      begin
        inuse:=shortstate.status and $ff;
        continueMethod:=shortstate.status shr 8;

        if inuse=1 then
        begin
          if continueMethod=0 then
          begin
            cid.UniqueProcess:=0;
            if getClientIDFromDEENGVMBPShortState(shortstate,cid) then
            begin
              if cid.UniqueProcess=GetCurrentProcessId then continue;
            end;

            if deengvmbp_options.targeted_process_only then
            begin

              if cid.UniqueProcess<>0 then
              begin
                if cid.UniqueProcess<>processid then
                begin
                  deengvm_bp_resumeBrokenThread(i,2);
                  continue;
                end;
              end
              else
              begin

                if process_cr3<>shortstate.cr3 then
                begin
                  deengvm_bp_resumeBrokenThread(i,2);
                  continue;
                end;
              end;
            end;

            exit(set_break_event(lpDebugEvent, i));
          end;
        end
        else
        begin

          deengvm_bp_resumeBrokenThread(i,2);
        end;
      end;
    end;
    asm
    pause
    end;
    sleep(0);
  until (dwMilliseconds=0) or (dword(gettickcount64-starttime)>dwMilliseconds);

end;

function tdeengvm_debug_interface.ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
var step: boolean;
begin
  try
    lastfrozen_id:=current_frozen_id;
    if dwContinueStatus=DBG_CONTINUE_SINGLESTEP then
    begin
      OutputDebugString('TDEENGVMDebugInterface.ContinueDebugEvent returning single step');

      last_continue_was_a_step:=true;
      deengvm_bp_resumeBrokenThread(current_frozen_id, 1);
    end
    else
    begin

      OutputDebugString('TDEENGVMDebugInterface.ContinueDebugEvent returning normal run');
      last_continue_was_a_step:=false;
      deengvm_bp_resumeBrokenThread(current_frozen_id, 2);
    end;

    result:=true;
  except
    result:=false;
  end;

end;

function tdeengvm_debug_interface.needs_to_attach: boolean;
begin
  result:=false;
end;

function tdeengvm_debug_interface.controls_the_thread_list: boolean;
begin
  result:=false;
end;

function tdeengvm_debug_interface.uses_debug_registers: boolean;
begin
  result:=false;
end;

function tdeengvm_debug_interface.SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean=false): BOOL;
var f: dword;
begin
  OutputDebugString('TDEENGVMDebugInterface.SetThreadContext');

  if is_frozen_thread then
  begin
    OutputDebugString('Is frozen');
    current_frozen_state.basic.FLAGS:=lpContext.EFlags;

    current_frozen_state.fpudata.MXCSR:={$ifdef cpu32}lpContext.FloatSave.ControlWord{$else}lpContext.MxCsr{$endif};

    current_frozen_state.basic.DR0:=lpContext.Dr0;
    current_frozen_state.basic.DR1:=lpContext.Dr1;
    current_frozen_state.basic.DR2:=lpContext.Dr2;
    current_frozen_state.basic.DR3:=lpContext.Dr3;
    current_frozen_state.basic.DR6:=lpContext.Dr6;
    current_frozen_state.basic.DR7:=lpContext.Dr7;

    current_frozen_state.basic.RAX:=lpContext.{$ifdef cpu32}Eax{$else}Rax{$endif};
    current_frozen_state.basic.RCX:=lpContext.{$ifdef cpu32}Ecx{$else}Rcx{$endif};
    current_frozen_state.basic.Rdx:=lpContext.{$ifdef cpu32}Edx{$else}Rdx{$endif};
    current_frozen_state.basic.Rbx:=lpContext.{$ifdef cpu32}Ebx{$else}Rbx{$endif};
    current_frozen_state.basic.Rsp:=lpContext.{$ifdef cpu32}Esp{$else}Rsp{$endif};
    current_frozen_state.basic.Rbp:=lpContext.{$ifdef cpu32}Ebp{$else}Rbp{$endif};
    current_frozen_state.basic.Rsi:=lpContext.{$ifdef cpu32}Esi{$else}Rsi{$endif};
    current_frozen_state.basic.Rdi:=lpContext.{$ifdef cpu32}Edi{$else}Rdi{$endif};
    {$ifdef cpu64}
    current_frozen_state.basic.R8:=lpContext.R8;
    current_frozen_state.basic.R9:=lpContext.R9;
    current_frozen_state.basic.R10:=lpContext.R10;
    current_frozen_state.basic.R11:=lpContext.R11;
    current_frozen_state.basic.R12:=lpContext.R12;
    current_frozen_state.basic.R13:=lpContext.R13;
    current_frozen_state.basic.R14:=lpContext.R14;
    current_frozen_state.basic.R15:=lpContext.R15;
    CopyMemory(@current_frozen_state.fpudata, @lpContext.FltSave,512);
    {$else}
    CopyMemory(@current_frozen_state.fpudata, @lpContext.ext,512);
    {$endif}

    current_frozen_state.basic.Rip:=lpContext.{$ifdef cpu32}eip{$else}Rip{$endif};
    deengvm_bp_setBrokenThreadEventFull(current_frozen_id, current_frozen_state);

    result:=true;
  end
  else
    result:=false;
end;

function tdeengvm_debug_interface.GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean=false):  BOOL;
begin
  if is_frozen_thread then
  begin

    lpContext.SegCs:=current_frozen_state.basic.CS;
    lpContext.SegDs:=current_frozen_state.basic.DS;
    lpContext.SegEs:=current_frozen_state.basic.ES;
    lpContext.SegFs:=current_frozen_state.basic.FS;
    lpContext.SegGs:=current_frozen_state.basic.GS;

    lpContext.EFlags:=current_frozen_state.basic.FLAGS;
    {$ifdef cpu32}lpContext.FloatSave.ControlWord{$else}lpContext.MxCsr{$endif}:=current_frozen_state.fpudata.MXCSR;

    lpContext.Dr0:=current_frozen_state.basic.DR0;
    lpContext.Dr1:=current_frozen_state.basic.DR1;
    lpContext.Dr2:=current_frozen_state.basic.DR2;
    lpContext.Dr3:=current_frozen_state.basic.DR3;
    lpContext.Dr6:=current_frozen_state.basic.DR6;
    lpContext.Dr7:=current_frozen_state.basic.DR7;

    lpContext.{$ifdef cpu32}Eax{$else}Rax{$endif}:=current_frozen_state.basic.RAX;
    lpContext.{$ifdef cpu32}Ecx{$else}Rcx{$endif}:=current_frozen_state.basic.RCX;
    lpContext.{$ifdef cpu32}Edx{$else}Rdx{$endif}:=current_frozen_state.basic.RDX;
    lpContext.{$ifdef cpu32}Ebx{$else}Rbx{$endif}:=current_frozen_state.basic.RBX;
    lpContext.{$ifdef cpu32}Esp{$else}Rsp{$endif}:=current_frozen_state.basic.RSP;
    lpContext.{$ifdef cpu32}Ebp{$else}Rbp{$endif}:=current_frozen_state.basic.RBP;
    lpContext.{$ifdef cpu32}Esi{$else}Rsi{$endif}:=current_frozen_state.basic.RSI;
    lpContext.{$ifdef cpu32}Edi{$else}Rdi{$endif}:=current_frozen_state.basic.RDI;
    {$ifdef cpu64}
    lpContext.R8:=current_frozen_state.basic.R8;
    lpContext.R9:=current_frozen_state.basic.R9;
    lpContext.R10:=current_frozen_state.basic.R10;
    lpContext.R11:=current_frozen_state.basic.R11;
    lpContext.R12:=current_frozen_state.basic.R12;
    lpContext.R13:=current_frozen_state.basic.R13;
    lpContext.R14:=current_frozen_state.basic.R14;
    lpContext.R15:=current_frozen_state.basic.R15;

    lpContext.P1Home:=current_frozen_state.basic.Count;
    if process_cr3<>current_frozen_state.basic.CR3 then
      lpContext.P2Home:=current_frozen_state.basic.CR3
    else
      lpContext.P2Home:=0;

    CopyMemory(@lpContext.FltSave, @current_frozen_state.fpudata,512);
    {$else}
    CopyMemory(@lpContext.ext, @current_frozen_state.fpudata,512);

    {$endif}
    lpContext.{$ifdef cpu32}Eip{$else}Rip{$endif}:=current_frozen_state.basic.Rip;

    result:=true;
  end
  else
    result:=newkernelhandler.GetThreadContext(hthread, lpContext);
end;

function tdeengvm_debug_interface.DebugActiveProcess(dwProcessId: DWORD): BOOL;
var
  mi: TModuleInfo;
  buffer: array [0..4095] of byte;
  ka:ptruint;
  br: ptruint;
  i,j: integer;

  cr3log: array [0..512] of qword;
  mbi: TMEMORYBASICINFORMATION;

  oldforce: boolean;

  s: string;
begin
  zeromemory(@cr3log[0], 513*sizeof(qword));
  debugger_attach_status:='Attach started';

  if (dwprocessid=0) or (dwProcessID=$ffffffff) then dwProcessId:=GetCurrentProcessId;

  if (processhandler.processid=0) or (processhandler.processid<>dwProcessId) then
  begin
    debugger_attach_status:='Opening process';
    processhandler.processid:=dwProcessID;
    Open_Process;
    symhandler.kernelsymbols:=true;
    symhandler.reinitialize;
  end
  else
  begin
    debugger_attach_status:='Using opened process';
    if not symhandler.kernelsymbols then
    begin
      debugger_attach_status:='Activating kernelsymbols';
      symhandler.kernelsymbols:=true;
      symhandler.reinitialize;
    end;
  end;

  debugger_attach_status:='obtaining CR3';
  GetCR3(processhandle, process_cr3);
  cr3log[0]:=process_cr3;

  debugger_attach_status:='Scanning int3 executable memory in target process';

  oldforce:=force_cr3_virtual_query_ex;
  try
    if usedbkquery then
      force_cr3_virtual_query_ex:=true;

    usermodeloopint3:=findaob('cc','+X',fsm_not_aligned,'',true);
  except
    on e:exception do
    begin
      f_error_string:=e.message;
      exit(false);
    end;
  end;

  force_cr3_virtual_query_ex:=oldforce;

  if deengvmbp_options.kernelmode_breaks then
  begin

    if kernelmodeloopint3=0 then
    begin
      debugger_attach_status:='Scanning int3 executable memory in kernel. Step 1: Waiting for symbols';
      symhandler.waitforsymbolsloaded(true);
      debugger_attach_status:='Scanning int3 executable memory in kernel. Step 2: Scanning';
      if symhandler.getmodulebyname('ntoskrnl.exe',mi) then
      begin
        for i:=0 to 512 do
        begin
          if cr3log[i]=0 then break;
          if ((cr3log[i] and 1)=0) then
          begin
            debugger_attach_status:=format('Scanning int3 executable memory in kernel CR3=%8x (index %d)',[cr3log[i],i]);

            ka:=mi.baseaddress;
            while (kernelmodeloopint3=0) and (ka<mi.baseaddress+mi.basesize) do
            begin
              if get_page_info_cr3(cr3log[i],ka,mbi) then
              begin
                if mbi.Protect in [PAGE_EXECUTE_READ,PAGE_EXECUTE_READWRITE] then
                begin
                  while (kernelmodeloopint3=0) and (ka<ptruint(mbi.BaseAddress)+mbi.RegionSize) do
                  begin
                    if ReadProcessMemoryCR3(cr3log[i],pointer(ka),@buffer,4096,br) then
                    begin
                      for j:=0 to 4095 do
                        if buffer[j]=$cc then
                        begin
                          kernelmodeloopint3:=ka+j;
                          break;
                        end;
                    end;
                    inc(ka,4096);
                  end;
                end else ka:=ptruint(mbi.BaseAddress)+mbi.RegionSize;
              end else inc(ka,4096);
            end;

            if kernelmodeloopint3=0 then
            begin
              debugger_attach_status:='Failure finding int3 bp code inside kernelmode executable memory';
              break;
            end;

          end;

          if kernelmodeloopint3<>0 then break;

          if (i=0) then
          begin

            debugger_attach_status:='Getting other CR3 values';
            if deengvm_log_cr3values_start then
            begin
              ReadProcessMemory(processhandle,nil,@br, 1,br);
              sleep(2000);
              if not deengvm_log_cr3values_stop(@cr3log[1]) then break;
            end
            else break;

          end;
        end;
      end;
    end;
  end
  else
    kernelmodeloopint3:=0;

  result:=(usermodeloopint3<>0) or (kernelmodeloopint3<>0);
end;

constructor tdeengvm_debug_interface.create;
begin
  inherited create;

  if not loaddeengvmifneeded then
      raise exception.create(rs_deengvm_function_needs_deengvm);

  f_debugger_capabilities:=f_debugger_capabilities-[dbc_can_use_int1_based_breakpoints];

  resumer_thread:=tdeengvm_resumer_thread.Create(false);
end;

destructor tdeengvm_debug_interface.destroy;
begin
  resumer_thread.terminate;
  freeandnil(resumer_thread);
  inherited destroy;
end;

{$endif}

end.
