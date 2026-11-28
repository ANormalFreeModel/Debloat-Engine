unit LuaGenericHotkey;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, lua, lauxlib, lualib, genericHotkey, CEFuncProc,
  Math, commonTypeDefs;

procedure initialize_lua_generic_hotkey;

implementation

uses luaclass, luaobject, luahandler, luacaller;

function create_hotkey(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  h: t_generic_hotkey;
  routine: string;

  lc: t_lua_caller;

  i: integer;
  keys: t_key_combo;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 2 then
  begin
    lc := t_lua_caller.Create;

    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      lc.luaroutineindex := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
      lc.luaroutine := lua_tostring(L, 1);

    parameters := min(parameters, 6);

    zeromemory(@keys, sizeof(keys));

    if (parameters = 2) and lua_istable(L, 2) then
    begin
      for i := 0 to 4 do
      begin
        lua_pushinteger(L, i + 1);
        lua_gettable(L, 2);
        if lua_isnil(L, -1) then
        begin
          lua_pop(L, 1);
          break;
        end
        else
        begin
          keys[i] := lua_tointeger(L, -1);
          lua_pop(L, 1);
        end;
      end;

    end
    else
    begin
      for i := 2 to parameters do
        keys[i - 2] := lua_tointeger(L, i);
    end;

    h := t_generic_hotkey.Create(lc.notify_event, keys);

    lua_pop(L, lua_gettop(L));

    luaclass_new_class(L, h);
    Result := 1;
  end else
    lua_pop(L, lua_gettop(L));
end;

function generic_hotkey_set_keys(L: PLua_State): integer; cdecl;
var
  GenericHotkey: t_generic_hotkey;
  i: integer;
  param_start, paramcount: integer;
begin

  Result := 0;
  GenericHotkey := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 1 then
  begin
    zeromemory(@GenericHotkey.keys, sizeof(GenericHotkey.keys));
    for i := param_start to param_start + paramcount - 1 do
      GenericHotkey.keys[i - param_start] := lua_tointeger(L, i);
  end;
end;

function generic_hotkey_get_keys(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  GenericHotkey: t_generic_hotkey;
  i: integer;
begin
  GenericHotkey := luaclass_get_class_object(L);

  i := 0;
  while (i < 5) and (Generichotkey.keys[i] <> 0) do
  begin
    lua_pushinteger(L, Generichotkey.keys[i]);
    Inc(i);
  end;

  Result := i;
end;

function generic_hotkey_get_on_hotkey(L: PLua_State): integer; cdecl;
var
  c: t_generic_hotkey;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.onNotify), 'TNotifyEvent');
  Result := 1;
end;

function generic_hotkey_set_on_hotkey(L: PLua_State): integer; cdecl;
var
  c: t_generic_hotkey;
  m: tmethod;
begin
  if lua_gettop(L) >= 1 then
  begin
    c := luaclass_get_class_object(L);
    m := tmethod(c.onNotify);
    lua_caller_set_method_property(L, m, 'TNotifyEvent', lua_gettop(L));
    c.onNotify := TNotifyEvent(m);
  end;
  Result := 0;
end;

procedure generichotkey_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setKeys', generic_hotkey_set_keys);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getKeys', generic_hotkey_get_keys);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnHotkey',
    generic_hotkey_set_on_hotkey);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnHotkey',
    generic_hotkey_get_on_hotkey);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnHotkey',
    generic_hotkey_get_on_hotkey, generic_hotkey_set_on_hotkey);
end;

procedure initialize_lua_generic_hotkey;
begin
  lua_register(lua_vm, 'createHotkey', create_hotkey);
  lua_register(lua_vm, 'generichotkey_setKeys', generic_hotkey_set_keys);
  lua_register(lua_vm, 'generichotkey_getKeys', generic_hotkey_get_keys);
  lua_register(lua_vm, 'generichotkey_onHotkey', generic_hotkey_set_on_hotkey);

end;

initialization
  luaclass_register(t_generic_hotkey, generichotkey_add_meta_data);

end.
