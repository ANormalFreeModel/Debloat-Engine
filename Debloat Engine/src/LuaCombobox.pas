unit LuaCombobox;

{$mode delphi}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, lua, lualib, lauxlib, Controls, StdCtrls, ExtCtrls,
  LuaWinControl, betterControls;

procedure initialize_lua_combobox;

implementation

uses luahandler, luaclass;

function createComboBox(L: Plua_State): integer; cdecl;
var
  ComboBox: TComboBox;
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

  ComboBox := TComboBox.Create(owner);
  if owner <> nil then
    ComboBox.Parent := owner;

  luaclass_new_class(L, ComboBox);
  Result := 1;
end;

function combobox_clear(L: Plua_State): integer; cdecl;
var
  combobox: tcustomcombobox;
begin
  combobox := luaclass_get_class_object(L);
  combobox.Clear;
  Result := 0;
end;

function combobox_get_items(L: PLua_State): integer; cdecl;
var
  combobox: TCustomcombobox;
begin
  combobox := luaclass_get_class_object(L);
  luaclass_new_class(L, combobox.items);
  Result := 1;
end;

function combobox_set_items(L: PLua_State): integer; cdecl;
var
  combobox: TCustomcombobox;
begin
  Result := 0;
  combobox := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    combobox.Items := TStrings(lua_to_ce_user_data(L, 1));
end;

function combobox_get_item_index(L: PLua_State): integer; cdecl;
var
  combobox: TCustomcombobox;
begin
  combobox := luaclass_get_class_object(L);
  lua_pushinteger(L, combobox.ItemIndex);
  Result := 1;
end;

function combobox_set_item_index(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  combobox: Tcustomcombobox;
  a: integer;
begin
  Result := 0;
  combobox := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    combobox.ItemIndex := lua_tointeger(L, -1);
end;

function combo_box_get_canvas(L: PLua_State): integer; cdecl;
var
  combobox: TCustomcombobox;
begin
  combobox := luaclass_get_class_object(L);
  luaclass_new_class(L, combobox.canvas);
  Result := 1;
end;

function combobox_get_dropped_down(L: PLua_State): integer; cdecl;
var
  combobox: TCustomcombobox;
begin
  combobox := luaclass_get_class_object(L);
  lua_pushboolean(L, combobox.DroppedDown);
  Result := 1;
end;

function combobox_set_dropped_down(L: PLua_State): integer; cdecl;
var
  combobox: TCustomcombobox;
  state: boolean;
begin
  Result := 0;
  combobox := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    combobox.DroppedDown := lua_toboolean(L, 1);
end;

function combobox_get_extra_width(L: PLua_State): integer; cdecl;
var
  combobox: TCustomcombobox;
  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
  extrasize: integer;
begin
  combobox := luaclass_get_class_object(L);

  {$ifdef windows}
  zeromemory(@cbi,sizeof(cbi));
  cbi.cbSize:=sizeof(cbi);
  if GetComboBoxInfo(combobox.handle, @cbi) then
    extrasize:=cbi.rcButton.Right-cbi.rcButton.Left+cbi.rcItem.Left
  else
  {$endif}
  extrasize := 16;

  lua_pushinteger(L, extrasize);
  Result := 1;
end;

procedure combo_box_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', combobox_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setItems', combobox_set_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItems', combobox_get_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItemIndex',
    combobox_get_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setItemIndex',
    combobox_set_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCanvas', combo_box_get_canvas);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getExtraWidth',
    combobox_get_extra_width);

  luaclass_add_property_to_table(L, metatable, userdata, 'Items', combobox_get_items,
    combobox_set_items);
  luaclass_add_property_to_table(L, metatable, userdata, 'ItemIndex',
    combobox_get_item_index, combobox_set_item_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'Canvas', combo_box_get_canvas, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'DroppedDown',
    combobox_get_dropped_down, combobox_set_dropped_down);
end;

procedure initialize_lua_combobox;
begin
  lua_register(lua_vm, 'createComboBox', createComboBox);
  lua_register(lua_vm, 'combobox_clear', combobox_clear);
  lua_register(lua_vm, 'combobox_getItems', combobox_get_items);
  lua_register(lua_vm, 'combobox_getItemIndex', combobox_get_item_index);
  lua_register(lua_vm, 'combobox_setItemIndex', combobox_set_item_index);
  lua_register(lua_vm, 'combobox_getCanvas', combo_box_get_canvas);
end;

initialization
  luaclass_register(tcustomcombobox, combo_box_add_meta_data);
end.
