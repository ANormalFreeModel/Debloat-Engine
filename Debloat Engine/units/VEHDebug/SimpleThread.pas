unit SimpleThread;

{$mode delphi}

interface

uses
  Windows, Classes, SysUtils;

type
  t_simple_thread = class
  private
    threadid: dword;
    handle: thandle;
    fTerminated: boolean;

    procedure suspend;
    procedure resume;
  protected
    procedure Execute; virtual; abstract;
  public
    constructor Create(suspended: boolean);
    function waitfor(timeout: dword = INFINITE): boolean;
    procedure terminate;
    property terminated: boolean read fTerminated;
  end;

implementation

function threadstart(self: t_simple_thread): dword; stdcall;
begin

  try
    self.Execute;
    Result := 0;
  except
    OutputDebugString('A thread has crashed');
    Result := 1;
  end;
end;

procedure t_simple_thread.suspend;
begin
  SuspendThread(handle);
end;

procedure t_simple_thread.resume;
begin
  ResumeThread(handle);
end;

function t_simple_thread.waitfor(timeout: DWORD = INFINITE): boolean;
begin
  if WaitForSingleObject(handle, timeout) = WAIT_TIMEOUT then
    Result := False
  else
    Result := True;
end;

procedure t_simple_thread.terminate;
begin
  fterminated := True;
end;

constructor t_simple_thread.Create(suspended: boolean);
begin
  handle := CreateThread(nil, 0, @threadstart, self, CREATE_SUSPENDED, threadid);

  if handle <> 0 then
  begin
    if not suspended then
      resume;
  end
  else
    OutputDebugString('CreateThread failure');
end;

end.
