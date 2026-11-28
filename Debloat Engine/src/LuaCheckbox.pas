unit LuaCheckbox;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, Controls, StdCtrls, betterControls;

procedure initialize_lua_checkbox;

implementation

uses luahandler, luacaller, luaclass, LuaWinControl, ceguicomponents;

function createCheckBox(L: Plua_State): integer; cdecl;
var
  CheckBox: tce_check_box;
  parameters: integer;
  owner: TWincontrol;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    owner := lua_to_ce_user_data(L, -parameters)
  else
    owner := nil;

  lua_pop(L, lua_gettop(L));

  CheckBox := tce_check_box.Create(owner);
  if owner <> nil then
    CheckBox.Parent := owner;

  luaclass_new_class(L, CheckBox);
  Result := 1;
end;

function checkbox_get_allow_grayed(L: PLua_State): integer; cdecl;
var
  checkbox: Tcustomcheckbox;
begin
  checkbox := luaclass_get_class_object(L);
  lua_pushboolean(L, checkbox.AllowGrayed);
  Result := 1;
end;

function checkbox_set_allow_grayed(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  checkbox: Tcustomcheckbox;
begin
  Result := 0;
  checkbox := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    checkbox.AllowGrayed := lua_toboolean(L, -1);
end;

function checkbox_get_state(L: PLua_State): integer; cdecl;
var
  checkbox: Tcustomcheckbox;
begin
  checkbox := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(checkbox.state));
  Result := 1;
end;

function checkbox_set_state(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  checkbox: Tcustomcheckbox;
  param_start, paramcount: integer;
begin
  Result := 0;
  checkbox := luaclass_get_class_object(L, @param_start, @paramcount);
  if paramcount >= 1 then
    checkbox.state := tcheckboxstate(lua_tointeger(L, param_start));
end;

function checkbox_geton_change(L: PLua_State): integer; cdecl;
var
  c: TCustomCheckBox;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnChange), 'TNotifyEvent');
  Result := 1;
end;

function checkbox_seton_change(L: PLua_State): integer; cdecl;
var
  control: TCustomCheckBox;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin

    cleanup_lua_call(tmethod(control.onChange));
    control.onChange := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnChange := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnChange := lc.notify_event;
    end;

  end;
end;

procedure checkbox_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAllowGrayed',
    checkbox_get_allow_grayed);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setAllowGrayed',
    checkbox_set_allow_grayed);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getState', checkbox_get_state);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setState', checkbox_set_state);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnChange',
    checkbox_seton_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnChange',
    checkbox_geton_change);

  luaclass_add_property_to_table(L, metatable, userdata, 'AllowGrayed',
    checkbox_get_allow_grayed, checkbox_set_allow_grayed);
  luaclass_add_property_to_table(L, metatable, userdata, 'State', checkbox_get_state,
    checkbox_set_state);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnChange',
    checkbox_geton_change, checkbox_seton_change);

end;

procedure initialize_lua_checkbox;
begin
  lua_register(lua_vm, 'createCheckBox', createCheckBox);
  lua_register(lua_vm, 'checkbox_getAllowGrayed', checkbox_get_allow_grayed);
  lua_register(lua_vm, 'checkbox_setAllowGrayed', checkbox_set_allow_grayed);
  lua_register(lua_vm, 'checkbox_getState', checkbox_get_state);
  lua_register(lua_vm, 'checkbox_setState', checkbox_set_state);
  lua_register(lua_vm, 'checkbox_onChange', checkbox_seton_change);
end;

initialization
  luaclass_register(TCustomCheckbox, checkbox_add_meta_data);

end.
