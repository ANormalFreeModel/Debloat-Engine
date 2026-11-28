unit LuaListview;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, ComCtrls, lua, lualib, lauxlib, betterControls;

procedure initialize_lua_listview;

implementation

uses LCLType, luaclass, luahandler, LuaWinControl, ceguicomponents;

function create_list_view(L: Plua_State): integer; cdecl;
var
  ListView: tce_list_view;
  owner: TWincontrol;
begin
  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  ListView := tce_list_view.Create(owner);
  if owner <> nil then
    ListView.Parent := owner;
  ListView.ViewStyle := vsReport;

  luaclass_new_class(L, ListView);
  Result := 1;
end;

function listview_clear(L: Plua_State): integer; cdecl;
var
  listview: TcustomListView;
begin
  Result := 0;
  listview := luaclass_get_class_object(L);
  listview.Clear;
end;

function listview_beginupdate(L: Plua_State): integer; cdecl;
var
  listview: TcustomListView;
begin
  Result := 0;
  listview := luaclass_get_class_object(L);
  listview.BeginUpdate;
end;

function listview_endupdate(L: Plua_State): integer; cdecl;
var
  listview: TcustomListView;
begin
  Result := 0;
  listview := luaclass_get_class_object(L);
  listview.EndUpdate;
end;

function listview_get_columns(L: PLua_State): integer; cdecl;
var
  o: TObject;
  c: TListColumns;
  x: TCustomListView;
begin

  o := luaclass_get_class_object(L);
  c := nil;
  if (o is TListview) then
    c := Tlistview(o).Columns
  else
  if (o is tce_list_view) then
    c := tce_list_view(o).Columns;

  luaclass_new_class(L, c);
  Result := 1;
end;

function listview_get_item_at(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
  x, y: integer;

  i: TListItem;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    listview := luaclass_get_class_object(L);
    x := lua_tointeger(L, 1);
    y := lua_tointeger(L, 2);
    i := listview.GetItemAt(x, y);
    luaclass_new_class(L, i);
    Result := 1;
  end;
end;

function listview_set_items(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    Listview.Items := lua_to_ce_user_data(L, 1);
  Result := 0;
end;

function listview_get_items(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  luaclass_new_class(L, Listview.Items);
  Result := 1;
end;

function listview_get_item_index(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  lua_pushinteger(L, listview.ItemIndex);
  Result := 1;
end;

function listview_set_item_index(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listview.ItemIndex := lua_tointeger(L, -1);

  Result := 0;
end;

function listview_get_selected(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  luaclass_new_class(L, listview.Selected);
  Result := 1;
end;

function listview_set_selected(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listview.Selected := lua_to_ce_user_data(L, 1);

  Result := 0;
end;

function list_view_get_canvas(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  luaclass_new_class(L, Listview.Canvas);
  Result := 1;
end;

function listview_get_top_item(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  if (listview.handle <> 0) and (listview.handle <> HWND(-1)) then
  begin
    luaclass_new_class(L, Listview.TopItem);
    Result := 1;
  end
  else
    Result := 0;

end;

function listview_get_visible_row_count(L: PLua_State): integer; cdecl;
var
  listview: TCustomListView;
begin
  listview := luaclass_get_class_object(L);
  lua_pushinteger(L, Listview.VisibleRowCount);
  Result := 1;
end;

procedure listview_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', listview_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getColumns', listview_get_columns);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItemAt', listview_get_item_at);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItems', listview_get_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setItems', listview_set_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItemIndex',
    listview_get_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setItemIndex',
    listview_set_item_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCanvas', list_view_get_canvas);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginUpdate',
    listview_beginUpdate);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endUpdate', listview_endUpdate);

  luaclass_add_property_to_table(L, metatable, userdata, 'Columns', listview_get_columns, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Items', listview_get_items,
    listview_set_items);
  luaclass_add_property_to_table(L, metatable, userdata, 'ItemIndex',
    listview_get_item_index, listview_set_item_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'Selected',
    listview_get_selected, listview_set_selected);
  luaclass_add_property_to_table(L, metatable, userdata, 'Canvas', list_view_get_canvas, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'TopItem', listview_get_top_item, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'VisibleRowCount',
    listview_get_visible_row_count, nil);

end;

procedure initialize_lua_listview;
begin
  lua_register(lua_vm, 'createListView', create_list_view);
  lua_register(lua_vm, 'createListview', create_list_view);
  lua_register(lua_vm, 'listview_clear', listview_clear);
  lua_register(lua_vm, 'listview_getColumns', listview_get_columns);
  lua_register(lua_vm, 'listview_getItems', listview_get_items);
  lua_register(lua_vm, 'listview_getItemIndex', listview_get_item_index);
  lua_register(lua_vm, 'listview_setItemIndex', listview_set_item_index);
  lua_register(lua_vm, 'listview_getCanvas', list_view_get_canvas);
end;

initialization
  luaclass_register(TCustomListView, listview_add_meta_data);

end.
