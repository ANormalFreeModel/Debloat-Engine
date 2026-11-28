unit LuaRadioGroup;

{$mode delphi}

interface

uses
  Classes, Controls, ExtCtrls, SysUtils;

procedure initialize_lua_radio_group;

implementation

uses lua, lualib, lauxlib, LuaHandler, ceguicomponents, LuaCaller, LuaGroupbox,
  LuaClass, betterControls;

function create_radio_group(L: Plua_State): integer; cdecl;
var
  RadioGroup: tce_radio_group;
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

  RadioGroup := tce_radio_group.Create(owner);
  if owner <> nil then
    RadioGroup.Parent := owner;

  luaclass_new_class(L, RadioGroup);
  Result := 1;
end;

function radiogroup_get_rows(L: PLua_State): integer; cdecl;
var
  radiogroup: TCustomRadioGroup;
begin
  radiogroup := luaclass_get_class_object(L);
  lua_pushinteger(L, radiogroup.Rows);
  Result := 1;
end;

function radiogroup_get_items(L: PLua_State): integer; cdecl;
var
  radiogroup: TCustomRadioGroup;
begin
  radiogroup := luaclass_get_class_object(L);
  luaclass_new_class(L, radiogroup.items);
  Result := 1;
end;

function radiogroup_get_columns(L: PLua_State): integer; cdecl;
var
  radiogroup: TCustomRadioGroup;
begin
  radiogroup := luaclass_get_class_object(L);
  lua_pushinteger(L, radiogroup.Columns);
  Result := 1;
end;

function radiogroup_set_columns(L: PLua_State): integer; cdecl;
var
  radiogroup: Tcustomradiogroup;
begin
  Result := 0;
  radiogroup := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    radiogroup.Columns := lua_tointeger(L, -1);
end;

function radiogroup_get_item_index(L: PLua_State): integer; cdecl;
var
  radiogroup: TCustomRadioGroup;
begin
  radiogroup := luaclass_get_class_object(L);
  lua_pushinteger(L, radiogroup.ItemIndex);
  Result := 1;
end;

function radiogroup_set_item_index(L: PLua_State): integer; cdecl;
var
  radiogroup: Tcustomradiogroup;
begin
  Result := 0;
  radiogroup := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    radiogroup.ItemIndex := lua_tointeger(L, -1);
end;

function radiogroup_getonclick(L: PLua_State): integer; cdecl;
var
  c: TCustomRadioGroup;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnClick), 'TNotifyEvent');
  Result := 1;
end;

function radiogroup_seton_click(L: PLua_State): integer; cdecl;
var
  control: TCustomRadioGroup;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.onClick));
    control.onClick := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnClick := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnClick := lc.notify_event;
    end;

  end;
end;

procedure radiogroup_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  groupbox_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getRows', radiogroup_get_rows);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItems', radiogroup_get_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getColumns',
    radiogroup_get_columns);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setColumns',
    radiogroup_set_columns);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItemIndex',
    radiogroup_get_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setItemIndex',
    radiogroup_set_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnClick',
    radiogroup_seton_click);

  luaclass_add_property_to_table(L, metatable, userdata, 'Columns',
    radiogroup_get_columns, radiogroup_set_columns);
  luaclass_add_property_to_table(L, metatable, userdata, 'ItemIndex',
    radiogroup_get_item_index, radiogroup_set_item_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnClick',
    radiogroup_getOnClick, radiogroup_seton_click);
  luaclass_add_property_to_table(L, metatable, userdata, 'Items', radiogroup_get_items, nil);

end;

procedure initialize_lua_radio_group;
begin
  lua_register(lua_vm, 'createRadioGroup', create_radio_group);
  lua_register(lua_vm, 'radiogroup_getRows', radiogroup_get_rows);
  lua_register(lua_vm, 'radiogroup_getItems', radiogroup_get_items);
  lua_register(lua_vm, 'radiogroup_getColumns', radiogroup_get_columns);
  lua_register(lua_vm, 'radiogroup_setColumns', radiogroup_set_columns);
  lua_register(lua_vm, 'radiogroup_getItemIndex', radiogroup_get_item_index);
  lua_register(lua_vm, 'radiogroup_setItemIndex', radiogroup_set_item_index);
  lua_register(lua_vm, 'radiogroup_onClick', radiogroup_seton_click);
end;

initialization
  luaclass_register(TCustomRadioGroup, radiogroup_add_meta_data);

end.
