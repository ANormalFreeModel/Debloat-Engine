unit LuaNetworkInterface;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib;

procedure initialize_lua_network_interface(L: Plua_State);

implementation

uses LuaClass, luahandler, networkInterface, networkInterfaceApi, LuaObject;

function ceconnection_get_option(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
  optname: string;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit;

  if lua_gettop(L) = 1 then
  begin
    optname := lua_tostring(L, 1);
    lua_pushstring(L, c.getOption(optname));
    Result := 1;
  end;
end;

function ceconnection_set_option(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
  optname: string;
  v: string;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit;

  if lua_gettop(L) = 2 then
  begin
    optname := lua_tostring(L, 1);
    v := Lua_ToString(L, 2);
    c.setOption(optname, v);
  end;
end;

function ceconnection_get_option_list(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
  o: tce_server_options;
  i: integer;
begin
  Result := 0;
  o := [];
  c := getconnection;
  if c = nil then exit;

  if c.connected then
  begin
    lua_createtable(L, length(o), 0);
    Result := 1;

    c.getOptions(o);
    for i := 0 to length(o) - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_createtable(L, 0, 6);

      lua_pushstring(L, 'optname');
      lua_pushstring(L, o[i].optname);
      lua_settable(L, -3);

      lua_pushstring(L, 'parentoptname');
      lua_pushstring(L, o[i].parentoptname);
      lua_settable(L, -3);

      lua_pushstring(L, 'optdescription');
      lua_pushstring(L, o[i].optdescription);
      lua_settable(L, -3);

      lua_pushstring(L, 'acceptablevalues');
      lua_pushstring(L, o[i].acceptablevalues);
      lua_settable(L, -3);

      lua_pushstring(L, 'currentvalue');
      lua_pushstring(L, o[i].currentvalue);
      lua_settable(L, -3);

      lua_pushstring(L, 'optiontype');
      lua_pushinteger(L, Ord(o[i].optiontype));
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;

  end;

end;

function ceconnection_set_current_path(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
begin
  c := getconnection;
  if c = nil then exit(0);

  if lua_gettop(L) = 1 then
  begin
    lua_pushboolean(L, c.set_current_path(Lua_ToString(L, 1)));
    exit(1);
  end;
end;

function ceconnection_get_current_path(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
begin
  c := getconnection;
  if c = nil then exit(0);

  lua_pushstring(L, c.get_current_path);
  exit(1);
end;

function ceconnection_enum_files(L: PLua_State): integer; cdecl;
var
  path: string;
  c: tce_connection;
  filelist: TStringList;
  i: integer;
begin
  c := getconnection;
  if c = nil then exit(0);

  if lua_gettop(L) >= 1 then
    path := Lua_ToString(L, 1)
  else
    path := c.get_current_path;

  filelist := TStringList.Create;
  c.enumfiles(path, filelist);

  lua_createtable(L, filelist.Count, 0);

  for i := 0 to filelist.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_newtable(L);
    lua_pushstring(L, 'name');
    lua_pushstring(L, filelist[i]);
    lua_settable(L, -3);

    lua_pushstring(L, 'type');
    lua_pushinteger(L, ptruint(filelist.Objects[i]));
    lua_settable(L, -3);

    lua_settable(L, -3);
  end;

  Result := 1;
end;

function ceconnection_create_dir(L: PLua_State): integer; cdecl;
var
  path: string;
  c: tce_connection;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit(0);

  if lua_gettop(L) >= 1 then
  begin
    path := Lua_ToString(L, 1);
    lua_pushboolean(L, c.createdir(path));
    Result := 1;
  end;
end;

function ceconnection_delete_file(L: PLua_State): integer; cdecl;
var
  path: string;
  c: tce_connection;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit(0);

  if lua_gettop(L) >= 1 then
  begin
    path := Lua_ToString(L, 1);
    lua_pushboolean(L, c.deletefile(path));
    Result := 1;
  end;
end;

function ceconnection_get_file_permission(L: PLua_State): integer; cdecl;
var
  path: string;
  c: tce_connection;
  perm: uint32;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit(0);

  if lua_gettop(L) >= 1 then
  begin
    path := Lua_ToString(L, 1);
    if c.get_file_permissions(path, perm) then
    begin
      lua_pushinteger(L, perm);
      Result := 1;
    end;
  end;
end;

function ceconnection_set_file_permission(L: PLua_State): integer; cdecl;
var
  path: string;
  c: tce_connection;
  perm: uint32;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit(0);

  if lua_gettop(L) >= 2 then
  begin
    path := Lua_ToString(L, 1);
    perm := lua_tointeger(L, 2);
    Result := 1;

    lua_pushboolean(L, c.set_file_permissions(path, perm));
  end;
end;

function ceconnection_get_file(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
  path: string;
  s: tstream;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit(0);
  if lua_gettop(L) >= 2 then
  begin
    path := Lua_ToString(L, 1);
    s := lua_to_ce_user_data(L, 2);

    lua_pushboolean(L, c.getfile(path, s));
  end;
end;

function ceconnection_put_file(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
  path: string;
  s: tstream;
begin
  Result := 0;
  c := getconnection;
  if c = nil then exit(0);
  if lua_gettop(L) >= 2 then
  begin
    path := Lua_ToString(L, 1);
    s := lua_to_ce_user_data(L, 2);

    lua_pushboolean(L, c.put_file(path, s));
  end;
end;

function get_ce_server_interface(L: PLua_State): integer; cdecl;
var
  c: tce_connection;
begin
  Result := 0;
  c := getconnection;
  if c <> nil then
  begin
    luaclass_new_class(L, c);
    exit(1);
  end;
end;

procedure ceconnection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOptionList',
    ceconnection_get_option_list);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setCurrentPath',
    ceconnection_set_current_path);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCurrentPath',
    ceconnection_get_current_path);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumFiles',
    ceconnection_enum_files);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'createDir',
    ceconnection_create_dir);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'removeDir',
    ceconnection_delete_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteFile',
    ceconnection_delete_file);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getFilePermission',
    ceconnection_get_file_permission);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setFilePermission',
    ceconnection_set_file_permission);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getFile', ceconnection_get_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'putFile', ceconnection_put_file);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Option',
    ceconnection_get_option, ceconnection_set_option);
end;

procedure initialize_lua_network_interface(L: Plua_State);
begin
  lua_register(L, 'getCEServerInterface', get_ce_server_interface);
end;

initialization
  luaclass_register(tce_connection, ceconnection_add_meta_data);

end.
