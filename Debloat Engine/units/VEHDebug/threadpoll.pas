unit threadpoll;

{$mode delphi}

interface

uses
  jwawindows, Windows, Classes, SysUtils, init, extcont, simpleThread, VEHDebugSharedMem;

type
  t_thread_poller = class(t_simple_thread)
  private
    threadlist: TList;
    procedure get_current_list(list: TList);
    procedure UpdateList;
    procedure create_thread_event(threadid: dword);
    procedure destroy_thread_event(threadid: dword);
  public
    procedure Execute; override;
  end;

implementation

uses DebugHandler;

procedure t_thread_poller.create_thread_event(threadid: dword);
var
  {$ifdef cpu32}
  c: te_context;
  {$else}
  c: TContext;
  {$endif}

  cp: PContext;
  ep: TEXCEPTIONPOINTERS;
  er: TEXCEPTIONRECORD;

  th: thandle;
  use_valid_context: boolean;
  has_valid_context: boolean;
begin
  OutputDebugString('CreateThreadEvent');

  use_valid_context := ((veh_shared_mem.thread_watch_method_config and
    TPOLL_TCREATEREALCONTEXT) > 0) and (GetCurrentThreadId <> threadid);

  if use_valid_context then
  begin
    cp := @c;
    ep.ContextRecord := cp;

    OutputDebugString('usevalidcontext=true');

    th := OpenThread(THREAD_GET_CONTEXT or THREAD_SET_CONTEXT or THREAD_SUSPEND_RESUME,
      False, threadid);
    if th <> 0 then
    begin
      SuspendThread(th);
      zeromemory(@c, sizeof(c));
      c.ContextFlags := CONTEXT_ALL
      {$ifdef cpu32}
 or CONTEXT_EXTENDED
      {$endif}
      ;

      has_valid_context := GetThreadContext(th, cp^);
      if not has_valid_context then
      begin
        ep.ContextRecord := nil;
        OutputDebugString(PChar(Format('Failure getting context th=%d @c=%p', [th, @c])));
      end;

    end;

  end
  else
  begin
    ep.ContextRecord := nil;
    OutputDebugString('usevalidcontext=false');
  end;

  ep.ExceptionRecord := @er;
  er.NumberParameters := 0;

  er.ExceptionCode := $ce000001;
  er.ExceptionRecord := nil;
  OutputDebugString('Emulating CreateThreadEvent');

  internal_handler(@ep, threadid);

  OutputDebugString('After Emulating CreateThreadEvent');

  if use_valid_context then
  begin
    if (th <> 0) and (has_valid_context) then
    begin

      c.ContextFlags := CONTEXT_ALL
      {$ifdef cpu32}
 or CONTEXT_EXTENDED
      {$endif}
      ;
      SetThreadContext(th, cp^);
      ResumeThread(th);
    end;

    closehandle(th);
  end;

end;

procedure t_thread_poller.destroy_thread_event(threadid: dword);
var
  ep: TEXCEPTIONPOINTERS;
  er: TEXCEPTIONRECORD;
begin
  ep.ContextRecord := nil;
  ep.ExceptionRecord := @er;
  er.NumberParameters := 0;

  er.ExceptionCode := $ce000002;
  internal_handler(@ep, threadid);
end;

procedure t_thread_poller.get_current_list(list: TList);
var
  ths: thandle;
  lpte: TThreadEntry32;
  check: boolean;
  cpi: dword;
begin
  cpi := GetCurrentProcessId();
  ths := CreateToolhelp32Snapshot(TH32CS_SNAPALL, cpi);

  if ths <> INVALID_HANDLE_VALUE then
  begin
    zeromemory(@lpte, sizeof(lpte));
    lpte.dwSize := sizeof(lpte);
    check := Thread32First(ths, lpte);
    while check do
    begin
      if lpte.th32OwnerProcessID = cpi then
        list.add(pointer(lpte.th32ThreadID));

      check := Thread32next(ths, lpte);
    end;

    closehandle(ths);
  end;
end;

procedure t_thread_poller.UpdateList;
var
  newlist: TList;
  i: integer;
begin
  newlist := TList.Create;
  get_current_list(newlist);

  for i := 0 to newlist.Count - 1 do
    if threadlist.IndexOf(newlist[i]) = -1 then
      create_thread_event(Dword(newlist[i]));

  for i := 0 to threadlist.Count - 1 do
    if newlist.IndexOf(threadlist[i]) = -1 then
      destroy_thread_event(Dword(threadlist[i]));

  threadlist.Free;
  threadlist := newlist;
end;

procedure t_thread_poller.Execute;
begin
  threadlist := TList.Create;
  try
    get_current_list(threadlist);

    while not terminated do
    begin
      sleep(500);
      UpdateList;
    end;
  finally
    OutputDebugString('TThreadPoller terminated');
    threadlist.Free;
  end;
end;

end.
