unit LuaMemoryRecordHotkey;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, CEFuncProc;

procedure initialize_memory_record_hotkey;

implementation

uses luaclass, luahandler, luacaller, luaobject, MemoryRecordUnit;

function memoryrecordhotkey_get_description(L: PLua_State): integer; cdecl;
var
  memoryrecordhotkey: t_memory_record_hotkey;
begin
  memoryrecordhotkey := luaclass_get_class_object(L);
  lua_pushstring(L, memoryrecordhotkey.description);
  Result := 1;
end;

function memoryrecordhotkey_get_hotkey_string(L: PLua_State): integer; cdecl;
var
  memoryrecordhotkey: t_memory_record_hotkey;
begin
  memoryrecordhotkey := luaclass_get_class_object(L);
  lua_pushstring(L, convert_key_combo_to_string(memoryrecordhotkey.keys));
  Result := 1;
end;

function memoryrecordhotkey_get_keys(L: PLua_State): integer; cdecl;
var
  memoryrecordhotkey: t_memory_record_hotkey;
  t, i: integer;
begin
  memoryrecordhotkey := luaclass_get_class_object(L);
  lua_newtable(L);
  Result := 1;

  t := lua_gettop(L);

  for i := 0 to 4 do
  begin
    if memoryrecordhotkey.keys[i] = 0 then break;
    lua_pushinteger(L, i + 1);
    lua_pushinteger(L, memoryrecordhotkey.keys[i]);
    lua_settable(L, t);
  end;
end;

function memoryrecordhotkey_set_keys(L: PLua_State): integer; cdecl;
var
  memoryrecordhotkey: t_memory_record_hotkey;
  i: integer;
begin
  Result := 0;
  memoryrecordhotkey := luaclass_get_class_object(L);

  if lua_istable(L, 1) then
  begin
    i := 0;
    for i := 0 to 4 do
    begin
      lua_pushinteger(L, i + 1);
      lua_gettable(L, 1);
      memoryrecordhotkey.keys[i] := lua_tointeger(L, -1);
      if memoryrecordhotkey.keys[i] = 0 then exit;
    end;

  end;
end;

function memoryrecordhotkey_get_id(L: PLua_State): integer; cdecl;
var
  memoryrecordhotkey: t_memory_record_hotkey;
begin
  memoryrecordhotkey := luaclass_get_class_object(L);
  lua_pushinteger(L, memoryrecordhotkey.id);
  Result := 1;
end;

function memoryrecordhotkey_set_on_hotkey(L: PLua_State): integer; cdecl;
var
  c: t_memory_record_hotkey;
  m: tmethod;
begin
  if lua_gettop(L) >= 1 then
  begin
    c := luaclass_get_class_object(L);
    m := tmethod(c.on_hotkey);
    lua_caller_set_method_property(L, m, 'TNotifyEvent', lua_gettop(L));
    c.on_hotkey := TNotifyEvent(m);
  end;
  Result := 0;
end;

function memoryrecordhotkey_set_on_post_hotkey(L: PLua_State): integer; cdecl;
var
  c: t_memory_record_hotkey;
  m: tmethod;
begin
  if lua_gettop(L) >= 1 then
  begin
    c := luaclass_get_class_object(L);
    m := tmethod(c.on_post_hotkey);
    lua_caller_set_method_property(L, m, 'TNotifyEvent', lua_gettop(L));
    c.on_post_hotkey := TNotifyEvent(m);
  end;
  Result := 0;
end;

function memoryrecordhotkey_get_owner(L: PLua_State): integer; cdecl;
var
  memoryrecordhotkey: t_memory_record_hotkey;
begin
  memoryrecordhotkey := luaclass_get_class_object(L);
  luaclass_new_class(L, memoryrecordhotkey.owner);
  Result := 1;
end;

function memoryrecordhotkey_do_hotkey(L: PLua_State): integer; cdecl;
var
  memoryrecordhotkey: t_memory_record_hotkey;
begin
  memoryrecordhotkey := luaclass_get_class_object(L);
  memoryrecordhotkey.do_hotkey;
  Result := 0;
end;

procedure memoryrecordhotkey_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'doHotkey',
    memoryrecordhotkey_do_hotkey);
  luaclass_add_property_to_table(L, metatable, userdata, 'HotkeyString',
    memoryrecordhotkey_get_hotkey_string, nil);

  luaclass_add_property_to_table(L, metatable, userdata, 'Keys',
    memoryrecordhotkey_get_keys, memoryrecordhotkey_set_keys);

end;

procedure initialize_memory_record_hotkey;
begin
  Lua_register(lua_vm, 'memoryrecordhotkey_getDescription', memoryrecordhotkey_get_description);
  Lua_register(lua_vm, 'memoryrecordhotkey_getHotkeyString', memoryrecordhotkey_get_hotkey_string);
  Lua_register(lua_vm, 'memoryrecordhotkey_getID', memoryrecordhotkey_get_id);
  Lua_register(lua_vm, 'memoryrecordhotkey_onHotkey', memoryrecordhotkey_set_on_hotkey);
  Lua_register(lua_vm, 'memoryrecordhotkey_onPostHotkey', memoryrecordhotkey_set_on_post_hotkey);
  Lua_register(lua_vm, 'memoryrecordhotkey_getOwner', memoryrecordhotkey_get_owner);
  Lua_register(lua_vm, 'memoryrecordhotkey_doHotkey', memoryrecordhotkey_do_hotkey);
end;

initialization
  luaclass_register(t_memory_record_hotkey, memoryrecordhotkey_add_meta_data);

end.
