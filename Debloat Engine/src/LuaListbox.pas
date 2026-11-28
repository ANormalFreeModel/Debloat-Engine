unit LuaListbox;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, StdCtrls, Controls, betterControls;

procedure initialize_lua_listbox;
procedure listbox_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luahandler, luaclass, LuaWinControl;

function createListBox(L: Plua_State): integer; cdecl;
var
  ListBox: TListBox;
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

  ListBox := TListBox.Create(owner);
  if owner <> nil then
    ListBox.Parent := owner;

  luaclass_new_class(L, ListBox);
  Result := 1;
end;

function listbox_clear(L: Plua_State): integer; cdecl;
var
  listbox: tcustomlistbox;
begin
  listbox := luaclass_get_class_object(L);
  listbox.Clear;
  Result := 0;
end;

function listbox_clear_selection(L: Plua_State): integer; cdecl;
var
  listbox: tcustomlistbox;
begin
  listbox := luaclass_get_class_object(L);
  listbox.ClearSelection;
  Result := 0;
end;

function listbox_select_all(L: Plua_State): integer; cdecl;
var
  listbox: tcustomlistbox;
begin
  listbox := luaclass_get_class_object(L);
  listbox.SelectAll;
  Result := 0;
end;

function listbox_get_items(L: PLua_State): integer; cdecl;
var
  listbox: TCustomlistbox;
begin
  listbox := luaclass_get_class_object(L);
  luaclass_new_class(L, listbox.Items);
  Result := 1;
end;

function listbox_set_items(L: PLua_State): integer; cdecl;
var
  listbox: TCustomlistbox;
begin
  listbox := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    listbox.Items := TStrings(lua_to_ce_user_data(L, 1));

  Result := 1;
end;

function listbox_get_item_index(L: PLua_State): integer; cdecl;
var
  listbox: TCustomlistbox;
begin
  listbox := luaclass_get_class_object(L);
  lua_pushinteger(L, listbox.ItemIndex);
  Result := 1;

end;

function listbox_set_item_index(L: PLua_State): integer; cdecl;
var
  listbox: Tcustomlistbox;
begin
  Result := 0;
  listbox := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listbox.ItemIndex := lua_tointeger(L, -1);
end;

function listbox_get_canvas(L: PLua_State): integer; cdecl;
var
  listbox: TCustomlistbox;
begin
  listbox := luaclass_get_class_object(L);
  luaclass_new_class(L, listbox.Canvas);
  Result := 1;
end;

function listbox_get_selected(L: PLua_State): integer; cdecl;
var
  listbox: Tcustomlistbox;
  index: integer;
begin
  Result := 0;
  listbox := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    index := lua_toInteger(L, 1);
    lua_pushboolean(L, listbox.Selected[index]);
    Result := 1;
  end;
end;

function listbox_set_selected(L: PLua_State): integer; cdecl;
var
  listbox: Tcustomlistbox;
  index: integer;
begin
  Result := 0;
  listbox := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    index := lua_toInteger(L, 1);
    listbox.selected[index] := lua_toboolean(L, 2);
  end;
end;

procedure listbox_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', listbox_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clearSelection',
    listbox_clear_selection);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'selectAll', listbox_select_all);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItems', listbox_get_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItemIndex',
    listbox_get_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setItemIndex',
    listbox_set_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCanvas', listbox_get_canvas);

  luaclass_add_property_to_table(L, metatable, userdata, 'Items', listbox_get_items,
    listbox_set_items);
  luaclass_add_property_to_table(L, metatable, userdata, 'ItemIndex',
    listbox_get_item_index, listbox_set_item_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'Canvas', listbox_get_canvas, nil);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Selected',
    listbox_get_selected, listbox_set_selected);
end;

procedure initialize_lua_listbox;
begin
  lua_register(lua_vm, 'createListBox', createListBox);
  lua_register(lua_vm, 'listbox_clear', listbox_clear);
  lua_register(lua_vm, 'listbox_getItems', listbox_get_items);
  lua_register(lua_vm, 'listbox_getItemIndex', listbox_get_item_index);
  lua_register(lua_vm, 'listbox_setItemIndex', listbox_set_item_index);
  lua_register(lua_vm, 'listbox_getCanvas', listbox_get_canvas);
end;

initialization
  luaclass_register(TCustomListBox, listbox_add_meta_data);

end.
