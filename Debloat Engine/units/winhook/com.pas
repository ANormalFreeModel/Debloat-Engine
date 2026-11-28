unit com;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, syncobjs, Math;

type
  t_server = class(TThread)
  private
    pipe: THandle;
  protected
    procedure Execute; override;
  public
  end;

  tce_connection = class
  private
    cs: TCriticalSection;
    pipe: THandle;
    connected: boolean;
  public
    function DoCommand(s: string): qword;
    procedure do_command_mr(async: boolean; s: string; returncount: integer; results: PQword);
    constructor Create;
    destructor Destroy; override;
  end;

var
  ce_connection: tce_connection;
  server: t_server;

procedure execute2(p: pointer); stdcall;

implementation

uses proc;

var
  terminated: boolean;

procedure execute2(p: pointer); stdcall;
var
  command: byte;
  x: DWORD;
  hwnd: qword;
  pa: qword;
  pipe: THandle;
begin
  while not terminated do
  begin
    pipe := CreateNamedPipe(PChar('\\.\pipe\CEWINHOOKC' + IntToStr(GetProcessID)),
      PIPE_ACCESS_DUPLEX, PIPE_TYPE_BYTE or PIPE_READMODE_BYTE or PIPE_WAIT, 255, 16, 8192, 0, nil);

    if ConnectNamedPipe(pipe, nil) or (GetLastError = ERROR_PIPE_CONNECTED) then
    begin

      while not terminated do
      begin
        command := 0;
        readfile(pipe, command, sizeof(command), x, nil);
        case command of
          1:
          begin
            readfile(pipe, hwnd, sizeof(hwnd), x, nil);
            pa := GetWindowLongPtr(hwnd, GWL_WNDPROC);
            writeFile(pipe, pa, sizeof(pa), x, nil);
          end;

          2:
          begin
            readfile(pipe, hwnd, sizeof(hwnd), x, nil);
            SetWindowLongPtrA(hwnd, GWL_WNDPROC, qword(@wp));
            pa := 1;
            WriteFile(pipe, pa, 1, x, nil);
          end;

          3:
          begin
            readfile(pipe, hwnd, sizeof(hwnd), x, nil);
            readfile(pipe, pa, sizeof(pa), x, nil);
            SetWindowLongPtrA(hwnd, GWL_WNDPROC, pa);
            pa := 1;
            WriteFile(pipe, pa, 1, x, nil);
          end;

          4:
          begin
            async := False;
            readfile(pipe, async, 1, x, nil);
            WriteFile(pipe, async, 1, x, nil);
          end

          else
          begin
            closeHandle(pipe);
            break;
          end;
        end;
      end;

    end
    else
    begin
      CloseHandle(pipe);
    end;
  end;
end;

procedure t_server.Execute;
begin
  execute2(nil);
end;

constructor tce_connection.Create;
var
  pipename: string;
  starttime: qword;
begin
  cs := TCriticalSection.Create;
  pipename := 'CEWINHOOK' + IntToStr(GetProcessID);
  starttime := GetTickCount64;
  while GetTickCount64 < starttime + 5000 do
  begin
    pipe := CreateFile(PChar('\\.\pipe\' + pipename), GENERIC_READ or GENERIC_WRITE,
      FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING, 0, 0);
    if (pipe <> INVALID_HANDLE_VALUE) then
    begin
      Connected := True;
      break;
    end
    else
      sleep(100);
  end;
end;

destructor tce_connection.Destroy;
begin
  closehandle(pipe);
  inherited Destroy;
end;

procedure tce_connection.do_command_mr(async: boolean; s: string; returncount: integer;
  results: PQword);
var
  m: tmemorystream;
  r: qword = 0;
  x: dword = 0;
  i: integer;
begin
  if not connected then exit;

  m := TMemoryStream.Create;
  m.writebyte(2);
  m.writebyte(ifthen(async, 1, 0));
  m.WriteDWord(length(s));
  m.WriteBuffer(s[1], length(s));
  m.writeQword(0);
  m.writeByte(returncount);

  cs.Enter;
  WriteFile(pipe, m.Memory^, m.Size, x, nil);
  for i := 0 to returncount - 1 do
    ReadFile(pipe, results[i], sizeof(QWORD), x, nil);

  cs.Leave;

  m.Free;

end;

function tce_connection.DoCommand(s: string): qword;
var
  m: tmemorystream;
  r: qword = 0;
  x: dword = 0;
begin
  if not connected then exit(0);

  m := TMemoryStream.Create;
  m.writebyte(1);
  m.WriteDWord(length(s));
  m.WriteBuffer(s[1], length(s));
  m.writeQword(0);

  cs.Enter;
  WriteFile(pipe, m.Memory^, m.Size, x, nil);
  ReadFile(pipe, r, sizeof(r), x, nil);
  cs.Leave;
  Result := r;

  m.Free;
end;

finalization

  terminated := True;

end.
