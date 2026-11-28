unit LuaDebloatComponent;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, LuaCaller,
  ExtCtrls, StdCtrls, ExtraTrainerComponents;

procedure initialize_lua_debloat_component;

implementation

uses LuaClass, LuaWinControl;

function cheatcomponent_get_active(L: PLua_State): integer; cdecl;
var
  cheatcomponent: TCheat;
begin
  cheatcomponent := luaclass_get_class_object(L);
  lua_pushboolean(L, cheatcomponent.activated);
  Result := 1;
end;

function cheatcomponent_set_active(L: PLua_State): integer; cdecl;
var
  param_start, paramcount: integer;
  cheatcomponent: TCheat;

  deactivatetime: integer;
  t: TTimer;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 1 then
  begin
    cheatcomponent.activated := lua_toboolean(L, param_start);

    if paramcount = 2 then
    begin
      deactivatetime := lua_tointeger(L, param_start + 1);
      if cheatcomponent.activated then
        cheatcomponent.set_deactivate_timer(deactivatetime);

    end;
  end;
end;

function cheatcomponent_get_description(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  cheatcomponent: TCheat;
begin
  cheatcomponent := luaclass_get_class_object(L);
  lua_pushstring(L, cheatcomponent.Description);
  Result := 1;
end;

function cheatcomponent_set_description(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  cheatcomponent: TCheat;

  deactivatetime: integer;
  t: TTimer;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    cheatcomponent.Description := Lua_ToString(L, -1);
end;

function cheatcomponent_get_hotkey(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  cheatcomponent: TCheat;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L);
  lua_pushstring(L, cheatcomponent.Hotkey);
  Result := 1;
end;

function cheatcomponent_set_hotkey(L: PLua_State): integer; cdecl;
var
  cheatcomponent: TCheat;

  deactivatetime: integer;
  t: TTimer;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    cheatcomponent.Hotkey := Lua_ToString(L, -1);
end;

function cheatcomponent_get_description_left(L: PLua_State): integer; cdecl;
var
  cheatcomponent: TCheat;
begin
  cheatcomponent := luaclass_get_class_object(L);
  lua_pushinteger(L, cheatcomponent.DescriptionLeft);
  Result := 1;
end;

function cheatcomponent_set_description_left(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  cheatcomponent: TCheat;

  deactivatetime: integer;
  t: TTimer;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    cheatcomponent.Descriptionleft := lua_tointeger(L, -1);
end;

function cheatcomponent_get_hotkey_left(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  cheatcomponent: TCheat;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L);
  lua_pushinteger(L, cheatcomponent.Hotkeyleft);
  Result := 1;
end;

function cheatcomponent_set_hotkey_left(L: PLua_State): integer; cdecl;
var
  cheatcomponent: TCheat;

  deactivatetime: integer;
  t: TTimer;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    cheatcomponent.Hotkeyleft := lua_tointeger(L, -1);
end;

function cheatcomponent_get_edit_value(L: PLua_State): integer; cdecl;
var
  cheatcomponent: TCheat;
begin
  cheatcomponent := luaclass_get_class_object(L);
  lua_pushstring(L, cheatcomponent.EditValue);
  Result := 1;
end;

function cheatcomponent_set_edit_value(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  cheatcomponent: TCheat;

  deactivatetime: integer;
  t: TTimer;
begin
  Result := 0;
  cheatcomponent := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    cheatcomponent.EditValue := Lua_ToString(L, -1);
end;

procedure cheatcomponent_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setActive',
    cheatcomponent_set_active);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getActive',
    cheatcomponent_get_active);
end;

procedure initialize_lua_debloat_component;
begin
  Lua_register(lua_vm, 'cheatcomponent_setActive', cheatcomponent_set_active);
  Lua_register(lua_vm, 'cheatcomponent_getActive', cheatcomponent_get_active);
  Lua_register(lua_vm, 'cheatcomponent_setDescription', cheatcomponent_set_description);
  Lua_register(lua_vm, 'cheatcomponent_getDescription', cheatcomponent_get_description);
  Lua_register(lua_vm, 'cheatcomponent_setHotkey', cheatcomponent_set_hotkey);
  Lua_register(lua_vm, 'cheatcomponent_getHotkey', cheatcomponent_get_hotkey);
  Lua_register(lua_vm, 'cheatcomponent_setDescriptionLeft', cheatcomponent_set_description_left);
  Lua_register(lua_vm, 'cheatcomponent_getDescriptionLeft', cheatcomponent_get_description_left);
  Lua_register(lua_vm, 'cheatcomponent_setHotkeyLeft', cheatcomponent_set_hotkey_left);
  Lua_register(lua_vm, 'cheatcomponent_getHotkeyLeft', cheatcomponent_get_hotkey_left);
  Lua_register(lua_vm, 'cheatcomponent_setEditValue', cheatcomponent_set_edit_value);
  Lua_register(lua_vm, 'cheatcomponent_getEditValue', cheatcomponent_get_edit_value);
end;

initialization
  luaclass_register(TCheat, cheatcomponent_add_meta_data);

end.
