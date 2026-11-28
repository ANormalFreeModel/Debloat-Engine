unit VEHDebugger;

{$mode delphi}

interface

{$ifdef windows}
uses

  jwaNtStatus, Windows,
  Classes, SysUtils,symbolhandler, symbolhandlerstructs,
  VEHDebugSharedMem,cefuncproc, autoassembler,newkernelhandler,DebuggerInterface,
  Clipbrd,maps;

type

  tveh_debug_interface=class(t_debugger_interface)
  private
    guid: TGUID;
    guidstring: string;

    has_debug_event: THandle;
    has_handled_debug_event: THandle;

    config_file_mapping: THandle;
    veh_debug_view: pveh_debug_shared_mem;

    active: boolean;
    is64bit: boolean;
    has_paused_process: boolean;

    fis_injected_event: boolean;
    was_injected_event: boolean;
    injected_events: TList;

    lastthreadlist: TStringList;
    lastthreadpoll: qword;

    Heartbeat: TThread;

    CurrentThread: THandle;

    threads: TMap;

    procedure synchronize_no_break_list;
    procedure do_thread_poll;
  public
    function is_injected_event: boolean; override;
    function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL; override;
    function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL; override;
    function SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean=false): BOOL; override;
    function GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean=false):  BOOL; override;

    function can_use_ipt: boolean; override;

    function DebugActiveProcess(dwProcessId: DWORD): WINBOOL; override;
    function DebugActiveProcessStop(dwProcessID: DWORD): WINBOOL; override;
    procedure add_to_no_break_list(threadid: integer); override;
    procedure remove_from_no_break_list(threadid: integer); override;
    destructor destroy; override;
    constructor create;
  end;

{$endif}

implementation

{$ifdef windows}
uses ProcessHandlerUnit, Globals, dialogs, mainunit2;

resourcestring
  rs_error_while_trying_to_create_the_configuration_structure = 'Error while trying '
    +'to create the configuration structure! (Which effectively renders this '
    +'whole feature useless) Errorcode=%s';
  rs_debloat_engine_failed_to_get_into_the_config = strDebloatEngine+' failed to get into '
    +'the config of the selected program. (Error=%s)';
  rs_failure_duplicating_the_event_handles_to_the_other_process = 'Failure duplicating '
    +'the event handles to the other process';
  rs_veh_debug_error = 'VEH Debug error';
  rs_failure_duplicating_the_filemapping = 'Failure duplicating the filemapping';
  rs_the_veh_dll_seems_to_have_failed_to_load = 'The VEH dll seems to have failed to load';
  rs_wrong_veh_dll_version = 'The version of the VEH dll inside the target process (%x) does not match what was expected %x';

type
  t_injected_event=class
  public
    eventtype: (et_thread_create,etThreadDestroy);
    threadid: integer;
  end;

  t_heart_beat=class(TThread)
  private
    owner: tveh_debug_interface;
    do_version_check: boolean;
    procedure invalid_version_message;
    procedure start_version_check;
  protected
    procedure execute; override;
  end;

procedure t_heart_beat.start_version_check;
begin
  do_version_check:=true;
end;

procedure t_heart_beat.invalid_version_message;
begin
  if owner.veh_debug_view.VEHVersion=0 then
    MessageDlg(rs_the_veh_dll_seems_to_have_failed_to_load, mtError, [mbok], 0)
  else
    MessageDlg(format(rs_wrong_veh_dll_version, [owner.veh_debug_view.VEHVersion, DWORD($cece0000+VEHVERSION)]), mtWarning, [mbok], 0);
end;

procedure t_heart_beat.execute;
var invalidversion: integer;
begin
  invalidversion:=0;
  while not terminated do
  begin
    inc(owner.veh_debug_view.heartbeat);
    sleep(250);

    if do_version_check and (owner.veh_debug_view.VEHVersion<>$cece0000+VEHVERSION) then
    begin
      inc(invalidversion);
      if invalidversion=10 then
        queue(invalid_version_message);
    end;
  end;
end;

constructor tveh_debug_interface.create;
begin
  inherited create;
  f_debugger_capabilities:=f_debugger_capabilities+[dbc_software_breakpoint,dbc_hardware_breakpoint, dbc_exception_breakpoint];
  name:='VEH Debugger';

  fmax_shared_breakpoint_count:=4;

  injected_events:=Tlist.create;
  LastThreadList:=TStringList.create;

  lastthreadlist.Sorted:=true;
  lastthreadlist.Duplicates:=dupIgnore;

  threads:=tmap.Create(ituPtrSize,sizeof(THandle));
end;

destructor tveh_debug_interface.destroy;
begin
  if heartbeat<>nil then
  begin
    heartbeat.Terminate;
    heartbeat.WaitFor;
    freeandnil(heartbeat);
  end;

  if has_debug_event<>0 then
    closehandle(has_debug_event);

  if has_handled_debug_event<>0 then
    closehandle(has_handled_debug_event);

  if injected_events<>nil then
    freeandnil(injected_events);

  if threads<>nil then
    freeandnil(threads);

  inherited destroy;
end;

function tveh_debug_interface.SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean=false): BOOL;
var c: PContext;
{$ifdef cpu64}
    c32: PContext32 absolute c;
    i: integer;
{$endif}
begin

  if (not was_injected_event) and is_frozen_thread then
  begin
    result:=true;

    c:=@veh_debug_view.CurrentContext[0];
    {$ifdef cpu64}
    if not is64bit then
    begin

      c32.Dr0:=lpcontext.Dr0;
      c32.Dr1:=lpcontext.Dr1;
      c32.Dr2:=lpcontext.Dr2;
      c32.Dr3:=lpcontext.Dr3;
      c32.Dr6:=lpcontext.Dr6;
      c32.Dr7:=lpcontext.Dr7;

      c32.SegGs:=lpcontext.SegGs;
      c32.SegFs:=lpcontext.SegFs;
      c32.SegEs:=lpcontext.SegEs;
      c32.SegDs:=lpcontext.SegDs;

      c32.edi:=lpcontext.rdi;
      c32.esi:=lpcontext.rsi;
      c32.ebx:=lpcontext.rbx;
      c32.edx:=lpcontext.rdx;
      c32.ecx:=lpcontext.rcx;
      c32.eax:=lpcontext.rax;
      c32.ebp:=lpcontext.rbp;
      c32.eip:=lpcontext.rip;
      c32.SegCs:=lpcontext.SegCs;
      c32.EFlags:=lpcontext.EFlags;
      c32.esp:=lpcontext.rsp;
      c32.SegSs:=lpcontext.SegSs;

      CopyMemory(@c32.ext, @lpContext.fltsave,sizeof(c32.ext));

      for i:=0 to 7 do
        CopyMemory(@c32.FloatSave.RegisterArea[i*10], @lpContext.fltsave.FloatRegisters[i], 10);

    end else c^:=lpContext;

    {$else}
    c^:=lpContext;
    {$endif}

  end
  else
    result:=NewKernelHandler.SetThreadContext(hThread,lpContext);
end;

function tveh_debug_interface.GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean=false):  BOOL;
var c: PContext;
{$ifdef cpu64}
    c32: PContext32 absolute c;
    i: integer;
{$endif}

begin
  if (not was_injected_event) and is_frozen_thread then
  begin

    result:=true;
    c:=@veh_debug_view.CurrentContext[0];
    {$ifdef cpu64}
    if not is64bit then
    begin
      ZeroMemory(@lpContext,sizeof(TContext));
      lpContext.ContextFlags:=c32.ContextFlags;
      lpContext.Dr0:=c32.Dr0;
      lpContext.Dr1:=c32.Dr1;
      lpContext.Dr2:=c32.Dr2;
      lpContext.Dr3:=c32.Dr3;
      lpContext.Dr6:=c32.Dr6;
      lpContext.Dr7:=c32.Dr7;

      lpContext.SegGs:=c32.SegGs;
      lpContext.SegFs:=c32.SegFs;
      lpContext.SegEs:=c32.SegEs;
      lpContext.SegDs:=c32.SegDs;

      lpContext.Rdi:=c32.Edi;
      lpContext.Rsi:=c32.Esi;
      lpContext.Rbx:=c32.Ebx;
      lpContext.Rdx:=c32.Edx;
      lpContext.Rcx:=c32.Ecx;
      lpContext.Rax:=c32.Eax;
      lpContext.Rbp:=c32.Ebp;
      lpContext.Rip:=c32.Eip;
      lpContext.SegCs:=c32.SegCs;
      lpContext.EFlags:=c32.EFlags;
      lpContext.Rsp:=c32.Esp;
      lpContext.SegSs:=c32.SegSs;

      CopyMemory(@lpcontext.FltSave, @c32.ext,sizeof(c32.ext));
    end else lpContext:=c^;
    {$else}
    lpContext:=c^;
    {$endif}

  end
  else
  begin

    result:=NewKernelHandler.GetThreadContext(hThread,lpContext);
  end;
end;

function tveh_debug_interface.is_injected_event: boolean;
begin
  result:=fis_injected_event;
end;

function tveh_debug_interface.WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
var i: integer;
    c: PContext;
{$ifdef cpu64}
    c32: PContext32 absolute c;
{$endif}
    inj: t_injected_event;
    h: THandle;

    r:dword;
begin
  currentThread:=0;

  fis_injected_event:=false;
  was_injected_event:=false;
  if injected_events.count>0 then
  begin
    was_injected_event:=true;

    inj:=t_injected_event(injected_events[0]);
    lpDebugEvent.dwProcessId:=processid;
    lpDebugEvent.dwThreadId:=inj.ThreadId;
    lpDebugEvent.Exception.dwFirstChance:=1;
    if inj.eventtype=et_thread_create then
    begin

      lpDebugEvent.dwDebugEventCode:=CREATE_THREAD_DEBUG_EVENT;
      lpDebugEvent.CreateThread.hThread:=OpenThread(THREAD_ALL_ACCESS,false, inj.ThreadId);

      lpDebugEvent.CreateThread.lpStartAddress:=nil;
      lpDebugEvent.CreateThread.lpThreadLocalBase:=nil;

      if not threads.GetData(lpDebugEvent.dwThreadId,currentthread) then
      begin
        CurrentThread:=OpenThread(THREAD_ALL_ACCESS,false, lpDebugEvent.dwThreadId);
        threads.Add(lpDebugEvent.dwThreadId, currentthread);
      end;

      if CurrentThread<>0 then
      begin
        suspendThread(CurrentThread);
      end;
    end
    else
    begin

      lpDebugEvent.dwDebugEventCode:=EXIT_THREAD_DEBUG_EVENT;
      lpDebugEvent.ExitThread.dwExitCode:=0;

      if threads.GetData(lpDebugEvent.dwThreadId,h) then
      begin
        if h<>0 then
          closehandle(h);
        threads.Delete(lpDebugEvent.dwThreadId);
      end;
    end;

    inj.free;

    injected_events.Delete(0);
    exit(true);
  end;

  r:=waitforsingleobject(has_debug_event, dwMilliseconds);
  result:=r=WAIT_OBJECT_0;
  if result then
  begin
    ZeroMemory(@lpDebugEvent, sizeof(TdebugEvent));

    lpDebugEvent.dwProcessId:=veh_debug_view.ProcessID;
    lpDebugEvent.dwThreadId:=veh_debug_view.ThreadID;
    lpDebugEvent.Exception.dwFirstChance:=1;

    case veh_debug_view.Exception64.ExceptionCode of
      $ce000000:
      begin
        lpDebugEvent.dwDebugEventCode:=CREATE_PROCESS_DEBUG_EVENT;
        lpDebugEvent.CreateProcessInfo.hFile:=0;
        lpDebugEvent.CreateProcessInfo.hProcess:=processhandle;

        if not threads.GetData(lpDebugEvent.dwThreadId,lpDebugEvent.CreateProcessInfo.hThread) then
        begin
          lpDebugEvent.CreateProcessInfo.hThread:=OpenThread(THREAD_ALL_ACCESS,false, lpDebugEvent.dwThreadId);
          threads.Add(lpDebugEvent.dwThreadId,lpDebugEvent.CreateProcessInfo.hThread);
        end;

        currentthread:=lpDebugEvent.CreateProcessInfo.hThread;
        suspendthread(CurrentThread);
      end;

      $ce000001:
      begin
        lpDebugEvent.dwDebugEventCode:=CREATE_THREAD_DEBUG_EVENT;
        if not threads.GetData(lpDebugEvent.dwThreadId,lpDebugEvent.CreateThread.hThread) then
        begin
          lpDebugEvent.CreateThread.hThread:=OpenThread(THREAD_ALL_ACCESS,false, lpDebugEvent.dwThreadId);
          threads.Add(lpDebugEvent.dwThreadId, lpDebugEvent.CreateThread.hThread);
        end;
        lpDebugEvent.CreateThread.lpStartAddress:=nil;
        lpDebugEvent.CreateThread.lpThreadLocalBase:=nil;
        lastthreadlist.Add(inttohex(lpDebugEvent.dwThreadId,1));
        lastthreadpoll:=GetTickCount64;

        currentthread:=lpDebugEvent.CreateThread.hThread;
        suspendthread(CurrentThread);

      end;

      $ce000002:
      begin
        lpDebugEvent.dwDebugEventCode:=EXIT_THREAD_DEBUG_EVENT;
        lpDebugEvent.ExitThread.dwExitCode:=0;

        if threads.GetData(lpDebugEvent.dwThreadId,h) then
        begin
          closehandle(h);
          threads.Delete(lpDebugEvent.dwThreadId);
        end;

        i:=lastthreadlist.indexof(inttohex(lpDebugEvent.dwThreadId,1));
        if i<>-1 then
          lastthreadlist.Delete(i);
      end;

      DBG_PRINTEXCEPTION_C:
      begin
        lpDebugEvent.dwDebugEventCode:=OUTPUT_DEBUG_STRING_EVENT;
        lpDebugEvent.DebugString.fUnicode:=0;
        if is64bit then
        begin
          lpDebugEvent.DebugString.nDebugStringLength:=veh_debug_view.Exception64.ExceptionInformation[0];
          lpDebugEvent.DebugString.lpDebugStringData:=pointer(ptrUint(veh_debug_view.Exception64.ExceptionInformation[1]));
        end
        else
        begin
          lpDebugEvent.DebugString.nDebugStringLength:=veh_debug_view.Exception32.ExceptionInformation[0];
          lpDebugEvent.DebugString.lpDebugStringData:=pointer(ptrUint(veh_debug_view.Exception32.ExceptionInformation[1]));
        end;
      end;

      else
      begin

        lpDebugEvent.dwDebugEventCode:=EXCEPTION_DEBUG_EVENT;
        lpDebugEvent.Exception.ExceptionRecord.ExceptionRecord:=nil;
        {$ifdef cpu64}
        if is64bit then
        begin
          lpDebugEvent.Exception.ExceptionRecord.ExceptionCode:=veh_debug_view.Exception64.ExceptionCode;
          lpDebugEvent.Exception.ExceptionRecord.ExceptionFlags:=veh_debug_view.Exception64.ExceptionFlags;
          lpDebugEvent.Exception.ExceptionRecord.ExceptionRecord:=pointer(veh_debug_view.Exception64.ExceptionRecord);
          lpDebugEvent.Exception.ExceptionRecord.ExceptionAddress:=pointer(veh_debug_view.Exception64.ExceptionAddress);
          lpDebugEvent.Exception.ExceptionRecord.NumberParameters:=veh_debug_view.Exception64.NumberParameters;

          for i:=0 to veh_debug_view.Exception64.NumberParameters-1 do
            lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[i]:=veh_debug_view.Exception64.ExceptionInformation[i];
        end
        else
        {$endif}
        begin
          lpDebugEvent.Exception.ExceptionRecord.ExceptionCode:=veh_debug_view.Exception32.ExceptionCode;
          lpDebugEvent.Exception.ExceptionRecord.ExceptionFlags:=veh_debug_view.Exception32.ExceptionFlags;
          lpDebugEvent.Exception.ExceptionRecord.ExceptionRecord:=pointer(ptrUint(veh_debug_view.Exception32.ExceptionRecord));
          lpDebugEvent.Exception.ExceptionRecord.ExceptionAddress:=pointer(ptrUint(veh_debug_view.Exception32.ExceptionAddress));
          lpDebugEvent.Exception.ExceptionRecord.NumberParameters:=veh_debug_view.Exception32.NumberParameters;

          for i:=0 to veh_debug_view.Exception32.NumberParameters-1 do
            lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[i]:=veh_debug_view.Exception32.ExceptionInformation[i];
        end;

        if lpdebugEvent.Exception.ExceptionRecord.ExceptionCode=EXCEPTION_BREAKPOINT then
        begin
          c:=@veh_debug_view.CurrentContext[0];
          {$ifdef cpu64}
          if is64bit then
            c.Rip:=c.rip+1
          else
            c32.Eip:=c32.eip+1;
          {$else}
            c.eip:=c.eip+1
          {$endif}

        end;

      end;
    end;

    has_paused_process:=true;

  end;

  if (lastthreadpoll>0) and (gettickcount64>lastthreadpoll+500) then
    do_thread_poll;
end;

function tveh_debug_interface.ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
begin
  has_paused_process:=false;

  if currentthread<>0 then
  begin
    resumeThread(currentThread);
    currentThread:=0;
  end;

  if not was_injected_event then
  begin
    veh_debug_view^.ContinueMethod:=dwContinueStatus;
    SetEvent(has_handled_debug_event);
  end;

  result:=true;
end;

function tveh_debug_interface.DebugActiveProcess(dwProcessId: DWORD): WINBOOL;
var
  s: tstringlist;
  e: integer;
  prefix: string;
  test_ptr: ptruint;
  mi: tmoduleinfo;
  cfm: THandle;
  err: boolean;
begin
  try
    debugger_attach_status:='Attaching VEH Debug';
    if dwProcessID<>processhandler.processid then
    begin
      processhandler.processid:=dwProcessID;

      Open_Process;
      symhandler.reinitialize;
    end;

    is64bit:=processhandler.is64Bit;
    if is64bit then
      prefix:='-x86_64'
    else
      prefix:='-i386';

    result:=false;

    CreateGUID(guid);
    guidstring:='"'+GUIDToString(guid)+'"';

    OutputDebugString('Creating filemap with name '+pchar(guidstring));
    debugger_attach_status:='Creating filemap';
    config_file_mapping:=CreateFileMapping(INVALID_HANDLE_VALUE,nil,PAGE_READWRITE,0,sizeof(tveh_debug_shared_mem),pchar(guidstring));

    if config_file_mapping=0 then
    begin
      e:=getlasterror;
      OutPutDebugString('Failed:'+inttostr(e));
      raise exception.Create(Format(
        rs_error_while_trying_to_create_the_configuration_structure, [inttostr(e)]));
    end;

    OutPutDebugString('Created the filemap');

    veh_debug_view:=MapViewOfFile(config_file_mapping,FILE_MAP_READ or FILE_MAP_WRITE,0,0,sizeof(tveh_debug_shared_mem));
    if (veh_debug_view=nil) then
    begin
      e:=GetLastError;
      closehandle(config_file_mapping);

      OutputDebugString('MapViewOfFile failed: '+inttostr(e));

      raise exception.Create(Format(rs_debloat_engine_failed_to_get_into_the_config, [
        inttostr(e)]));
    end;

    ZeroMemory(veh_debug_view,sizeof(tveh_debug_shared_mem));

    Heartbeat:=t_heart_beat.Create(true);
    t_heart_beat(Heartbeat).owner:=self;
    HeartBeat.Priority:=tpHighest;
    HeartBeat.Start;

    debugger_attach_status:='Started hearbeat';

    veh_debug_view.thread_watch_method:=0;
    if veh_real_context_on_thread_creation then
      veh_debug_view.thread_watch_method_config:=TPOLL_TCREATEREALCONTEXT
    else
      veh_debug_view.thread_watch_method_config:=0;;

    has_debug_event:=CreateEvent(nil, false, false, nil);
    has_handled_debug_event:=CreateEvent(nil, false, false, nil);

    debugger_attach_status:='Duplicating handles';

    if not DuplicateHandle(GetCurrentProcess, has_debug_event, processhandle, @veh_debug_view^.has_debug_event, 0, false, DUPLICATE_SAME_ACCESS) then
      raise exception.Create(
        rs_failure_duplicating_the_event_handles_to_the_other_process);

    if not DuplicateHandle(GetCurrentProcess, has_handled_debug_event, processhandle, @veh_debug_view^.has_handled_debug_event, 0, false, DUPLICATE_SAME_ACCESS) then
      raise exception.Create(
        rs_failure_duplicating_the_event_handles_to_the_other_process);

    if not DuplicateHandle(GetCurrentProcess, config_file_mapping, processhandle, @cfm, 0, false, DUPLICATE_SAME_ACCESS) then
      raise exception.Create(rs_failure_duplicating_the_filemapping);

    debugger_attach_status:='Waiting for kernel32';
    symhandler.waitforsymbolsloaded(true,'kernel32.dll');

    debugger_attach_status:='fetching InitializeVEH symbol';
    test_ptr:=symhandler.get_address_from_name('"vehdebug'+prefix+'.InitializeVEH"',false,err);
    if err or (test_ptr=0) then
    begin
      try
        debugger_attach_status:='Injecting vehdebug'+prefix+'.dll';
        inject_dll(debloat_engine_dir+'vehdebug'+prefix+'.dll');
      except
      end;
    end;

    debugger_attach_status:='reloading symbols';
    symhandler.reinitialize;
    debugger_attach_status:='waiting for symbols from vehdebug'+prefix+'.dll';
    symhandler.waitforsymbolsloaded(true,'vehdebug'+prefix+'.dll');

    test_ptr:=symhandler.get_address_from_name('"vehdebug'+prefix+'.InitializeVEH"');

    s:=tstringlist.Create;
    try
      s.Clear;
      s.Add('"vehdebug'+prefix+'.ConfigName":');
      s.add('db '''+guidstring+''',0');

      s.Add('"vehdebug'+prefix+'.fm":');
      if processhandler.is64Bit then
        s.add('dq '+inttohex(cfm,8))
      else
        s.add('dd '+inttohex(cfm,8));

      s.Add('CreateThread("vehdebug'+prefix+'.InitializeVEH")');

      debugger_attach_status:='Assembling VEH injection script';

      if auto_assemble(s,false) then
      begin

        active:=true;
        t_heart_beat(Heartbeat).start_version_check;
        debugger_attach_status:='VEH injection script assembled succesful';
      end
      else
      begin
        debugger_attach_status:='VEH injection script failed';

      end;

      result:=true;
    finally
      s.free;
    end;

    debugger_attach_status:='Ready';
  except
    on e: exception do
    begin
      debugger_attach_status:='Exception: '+e.message;
      messagebox(0, pchar(e.message), pchar(utf8toansi(rs_veh_debug_error)), MB_OK or MB_ICONERROR);
      result:=false;
    end;
  end;
end;

function tveh_debug_interface.DebugActiveProcessStop(dwProcessID: DWORD): WINBOOL;
var
  prefix: string;
  s: Tstringlist;
begin
  result:=false;

  if active and (processhandler.processid=processhandler.processid) then
  begin
    try
      if is64Bit then
        prefix:='-x86_64'
      else
        prefix:='-i386';

      s:=tstringlist.Create;
      try
        s.Add('CreateThread("vehdebug'+prefix+'.UnloadVEH")');
        if auto_assemble(s,false) then
        begin
          active:=false;
          result:=true;
        end;
      finally
        s.free;
      end;
    except
    end;
  end;

  if heartbeat<>nil then
  begin
    heartbeat.Terminate;
    heartbeat.WaitFor;
    freeandnil(heartbeat);
  end;
end;

procedure tveh_debug_interface.synchronize_no_break_list;
var i: integer;
begin
  for i:=0 to min(63, length(no_break_list)-1) do
    veh_debug_view.no_break_list[i]:=no_break_list[i];

  veh_debug_view.no_break_list_size:=min(63, length(no_break_list)-1);
end;

procedure tveh_debug_interface.add_to_no_break_list(threadid: integer);
begin
  inherited add_to_no_break_list(threadid);
  synchronize_no_break_list;
end;

procedure tveh_debug_interface.remove_from_no_break_list(threadid: integer);
begin
  inherited remove_from_no_break_list(threadid);
  synchronize_no_break_list;
end;

procedure tveh_debug_interface.do_thread_poll;
var
  currentlist: tstringlist;
  i: integer;

  inj: t_injected_event;
begin
  currentlist:=tstringlist.create;

  get_thread_list(currentlist);

  for i:=0 to currentlist.count-1 do
  begin
    if lastthreadlist.IndexOf(currentlist[i])=-1 then
    begin

      inj:=t_injected_event.create;
      inj.eventtype:=et_thread_create;
      inj.threadid:=strtoint('$'+currentlist[i]);

      injected_events.Add(inj);
      lastthreadlist.Add(currentlist[i]);
    end;
  end;

  i:=0;
  while i<=lastthreadlist.count-1 do
  begin
    if currentlist.IndexOf(lastthreadlist[i])=-1 then
    begin

      inj:=t_injected_event.create;
      inj.eventtype:=etThreadDestroy;
      inj.threadid:=strtoint('$'+lastthreadlist[i]);

      injected_events.Add(inj);
      lastthreadlist.Delete(i);
    end
    else
      inc(i);
  end;

  currentlist.free;

  lastthreadpoll:=GetTickCount64;
end;

function tveh_debug_interface.can_use_ipt: boolean;
begin
  can_use_ipt:=true;
end;

{$endif}

end.
