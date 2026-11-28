unit LuaPipeClient;

{$mode delphi}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}
  {$ifdef darwin}
  macport, macpipe,
  {$endif}
  Classes, SysUtils, LuaPipe, lua, LuaClass;

procedure initialize_lua_pipe_client;

type
  t_lua_pipe_client = class(t_pipe_connection)
  private
  public
    constructor Create(pipename: string; timeout: integer = 0);
  end;

implementation

uses LuaHandler, networkInterface, networkInterfaceApi;

constructor t_lua_pipe_client.Create(pipename: string; timeout: integer = 0);
var
  c: tce_connection;
begin
  inherited Create;

  ftimeout := timeout;
  fOverLapped := True;

  pipe := INVALID_HANDLE_VALUE;

  c := getconnection;
  if c = nil then
  begin
    {$ifdef windows}
    if foverlapped then
      pipe:=CreateFile(pchar('\\.\pipe\'+pipename), GENERIC_READ or GENERIC_WRITE, FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING,  FILE_FLAG_OVERLAPPED, 0)
    else
      pipe:=CreateFile(pchar('\\.\pipe\'+pipename), GENERIC_READ or GENERIC_WRITE, FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING,  0, 0);
    {$endif}

    {$ifdef darwin}
    pipe:=connectNamedPipe(pipename, timeout);
    outputdebugstring('pipe='+inttohex(THANDLE(pipe),1));
    outputdebugstring('INVALID_HANDLE_VALUE='+inttohex(THANDLE(INVALID_HANDLE_VALUE),1));
    {$endif}
  end
  else
    pipe := c.connectNamedPipe(pipename, timeout);

  fConnected := THANDLE(pipe) <> THANDLE(INVALID_HANDLE_VALUE);

  if fConnected then
    outputdebugstring('pipe is valid')
  else
    outputdebugstring('pipe is invalid');

end;

function luapipeclient_connect_to_pipe(L: PLua_state): integer; cdecl;
var
  pipename: string;

  p: t_lua_pipe_client;
  timeout: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    pipename := lua_tostring(L, 1);

    if pipename = '' then exit(0);

    if lua_gettop(L) >= 2 then
      timeout := lua_tointeger(L, 2)
    else
      timeout := 0;

    p := t_lua_pipe_client.Create(pipename, timeout);
    if p.connected then
    begin
      outputdebugstring('Returning pipe object');
      luaclass_new_class(L, p);
      Result := 1;
    end
    else
    begin
      p.Free;
      outputdebugstring('Returning nil');
    end;
  end;
end;

procedure initialize_lua_pipe_client;
begin
  lua_register(lua_vm, 'connectToPipe', luapipeclient_connect_to_pipe);
end;

end.
