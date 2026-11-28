unit LuaPipeServer;

{$mode delphi}

interface

{$ifdef windows}
uses
  jwawindows, windows, Classes, SysUtils, lua, luaclass, luapipe;

procedure initialize_lua_pipe_server;
{$endif}

implementation

{$ifdef windows}
uses LuaHandler;

type
  t_lua_pipe_server=class(t_pipe_connection)
  private
    function is_valid_pipe: boolean;
  public
    function wait_for_client_connection: boolean;
    constructor create(pipename: string; inputsize, outputsize: integer);
  published
    property valid: boolean read is_valid_pipe;
  end;

function t_lua_pipe_server.is_valid_pipe;
begin
  result:=pipe<>INVALID_HANDLE_VALUE;
end;

function t_lua_pipe_server.wait_for_client_connection;
begin
  fconnected:=ConnectNamedPipe(pipe, nil);

  if not fconnected then
    fconnected:=getlasterror()=ERROR_PIPE_CONNECTED;

  result:=fConnected;
end;

constructor t_lua_pipe_server.create(pipename: string; inputsize, outputsize: integer);
var
  a: SECURITY_ATTRIBUTES;
begin
  inherited create;

  a.nLength:=sizeof(a);
  a.bInheritHandle:=TRUE;
  ConvertStringSecurityDescriptorToSecurityDescriptor('D:(D;;FA;;;NU)(A;;0x12019f;;;WD)(A;;0x12019f;;;CO)', SDDL_REVISION_1, a.lpSecurityDescriptor, nil);

  pipe:=CreateNamedPipe(pchar('\\.\pipe\'+pipename), PIPE_ACCESS_DUPLEX, PIPE_TYPE_BYTE or PIPE_READMODE_BYTE or PIPE_WAIT, 1,inputsize, outputsize, INFINITE, @a);

  LocalFree(HLOCAL(a.lpSecurityDescriptor));
end;

function luapipeserver_create_named_pipee(L: PLua_state): integer; cdecl;
var
  pipename: string;
  inputsize: integer;
  outputsize: integer;
  paramcount: integer;
begin
  result:=0;
  paramcount:=lua_gettop(L);
  if paramcount>=1 then
  begin
    inputsize:=4096;
    outputsize:=4096;

    if paramcount>=2 then
      inputsize:=lua_tointeger(L, 2);

    if paramcount>=3 then
      outputsize:=lua_tointeger(L, 3);

    pipename:=lua_tostring(L, 1);
    luaclass_new_class(L, t_lua_pipe_server.create(pipename, inputsize, outputsize));
    result:=1;
  end;
end;

function luapipeserver_wait_for_client_connection(L: Plua_State): integer; cdecl;
var p: t_lua_pipe_server;
begin
  p:=luaclass_get_class_object(L);
  p.wait_for_client_connection;

  result:=0;
end;

procedure luapipeserver_add_meta_data(L: PLua_state; metatable: integer; userdata: integer );
begin
  pipecontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'acceptConnection', luapipeserver_wait_for_client_connection);

end;

procedure initialize_lua_pipe_server;
begin
  lua_register(lua_vm, 'createPipe', luapipeserver_create_named_pipee);
end;

initialization
  luaclass_register(t_lua_pipe_server, luapipeserver_add_meta_data );

{$endif}

end.
