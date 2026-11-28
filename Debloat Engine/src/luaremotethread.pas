unit LuaRemoteThread;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, LCLType;

procedure initialize_lua_remote_thread;

implementation

uses
  {$ifdef darwin}macport,pthreads, macCreateRemoteThread, {$endif}
  {$ifdef windows}windows,{$endif}
  ProcessHandlerUnit, LuaClass, LuaObject, NewKernelHandler;

type
  t_remote_thread = class
  private
    h: THandle;
    tid: dword;
  public
    function getResult: integer;
    function waitForThread(timeout: integer): integer;
    constructor Create(address: ptruint; parameter: ptruint);
  published
    property Result: integer read getResult;
  end;

function t_remote_thread.getResult: integer;
var
  r: dword;
begin

  if GetExitCodeThread(h, r) then
    Result := r
  else
    Result := -1;
end;

function t_remote_thread.waitForThread(timeout: integer): integer;
begin
  Result := -1;
  {$ifdef windows}
  result:=WaitForSingleObject(h,timeout);
  {$endif}

  {$ifdef darwin}
  if macWaitForRemoteThread(h, timeout) then
    result:=WAIT_OBJECT_0
  else
    result:=WAIT_TIMEOUT;

  {$endif}

end;

constructor t_remote_thread.Create(address: ptruint; parameter: ptruint);
begin
  h := CreateRemoteThread(processhandle, nil, 0, pointer(address), pointer(parameter), 0, tid);
end;

function remotethread_wait_for_thread(L: PLua_State): integer; cdecl;
var
  timeout: dword;
  r: integer;
  rt: t_remote_thread;
begin
  Result := 0;
  if lua_Gettop(L) >= 1 then
    timeout := lua_tointeger(L, 1)
  else
    timeout := INFINITE;

  rt := t_remote_thread(luaclass_get_class_object(L));
  r := rt.waitForThread(timeout);
  if r = WAIT_OBJECT_0 then
  begin
    Result := 2;
    lua_pushboolean(L, True);
    lua_pushinteger(L, rt.Result);
  end
  else
  if r = WAIT_TIMEOUT then
  begin
    Result := 2;
    lua_pushboolean(L, False);
    lua_pushinteger(L, lua_integer(-2));
  end
  else
  begin
    Result := 2;
    lua_pushboolean(L, False);
    lua_pushinteger(L, lua_integer(-3));
  end;
end;

function lua_create_remote_thread(L: PLua_State): integer; cdecl;
var
  rt: t_remote_thread;
  address, parameter: ptruint;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_isnil(L, 1) then exit;

    address := lua_toaddress(L, 1);

    if lua_gettop(L) >= 2 then
      parameter := lua_toaddress(L, 2)
    else
      parameter := 0;

    rt := t_remote_thread.Create(address, parameter);

    if rt.h = 0 then
    begin
      rt.Free;
      exit;
    end
    else
    begin
      luaclass_new_class(L, rt);
      Result := 1;
    end;
  end;
end;

procedure remotethread_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'waitForThread',
    remotethread_wait_for_thread);
end;

procedure initialize_lua_remote_thread;
begin
  lua_register(lua_vm, 'createRemoteThread', lua_create_remote_thread);
end;

initialization
  luaclass_register(t_remote_thread, remotethread_add_meta_data);

end.
