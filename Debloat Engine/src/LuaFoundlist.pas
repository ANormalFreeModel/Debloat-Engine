unit LuaFoundlist;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, symbolhandler, LuaHandler, cefuncproc,
  memscan, foundlisthelper, betterControls;

procedure initialize_foundlist;

implementation

uses luaclass, luaobject;

resourcestring
  rs_createfoundlist_needs_a_memscan_object_as_parameter =
    'createfoundlist needs a memscan object as parameter';

function create_found_list(L: Plua_State): integer; cdecl;
var
  foundlist: t_found_list;
  memscan: t_mem_scan;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
    memscan := lua_to_ce_user_data(L, -1)
  else
    raise Exception.Create(rs_createfoundlist_needs_a_memscan_object_as_parameter);

  foundlist := t_found_list.Create(nil, memscan);

  luaclass_new_class(L, foundlist);
  Result := 1;
end;

function foundlist_initialize(L: Plua_State): integer; cdecl;
var
  foundlist: t_found_list;
begin
  Result := 0;
  foundlist := luaclass_get_class_object(L);
  foundlist.Initialize;
end;

function foundlist_deinitialize(L: Plua_State): integer; cdecl;
var
  foundlist: t_found_list;
begin
  Result := 0;
  foundlist := luaclass_get_class_object(L);
  foundlist.Deinitialize;
end;

function foundlist_get_count(L: PLua_State): integer; cdecl;
var
  foundlist: t_found_list;
begin
  foundlist := luaclass_get_class_object(L);
  lua_pushinteger(L, foundlist.Count);
  Result := 1;
end;

function foundlist_get_address(L: PLua_State): integer; cdecl;
var
  foundlist: t_found_list;
  index: integer;
begin
  Result := 0;
  foundlist := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    lua_pushstring(L, inttohex(foundlist.GetAddress(index), 8));
    Result := 1;
  end;
end;

function foundlist_get_value(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  foundlist: t_found_list;
  b: dword;
  Value: string;
  index: integer;
begin
  Result := 0;
  foundlist := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    foundlist.GetAddress(index, b, Value);
    lua_pushstring(L, Value);
    Result := 1;
  end;
end;

procedure foundlist_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'initialize', foundlist_initialize);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deinitialize',
    foundlist_deinitialize);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCount', foundlist_get_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAddress',
    foundlist_get_address);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getValue', foundlist_get_value);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', foundlist_get_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Address',
    foundlist_get_address, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Value', foundlist_get_value, nil);

  luaclass_set_default_array_property(L, metatable, userdata, foundlist_get_address, nil);
end;

procedure initialize_foundlist;
begin
  Lua_register(lua_vm, 'createFoundList', create_found_list);
  Lua_register(lua_vm, 'foundlist_initialize', foundlist_initialize);
  Lua_register(lua_vm, 'foundlist_deinitialize', foundlist_deinitialize);
  Lua_register(lua_vm, 'foundlist_getCount', foundlist_get_count);
  Lua_register(lua_vm, 'foundlist_getAddress', foundlist_get_address);
  Lua_register(lua_vm, 'foundlist_getValue', foundlist_get_value);
end;

initialization
  luaclass_register(t_found_list, foundlist_add_meta_data);

end.
