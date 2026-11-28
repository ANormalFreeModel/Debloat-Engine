unit LuaListItem;

{$mode delphi}

interface

uses
  Classes, SysUtils, ComCtrls, lua, lualib, lauxlib, typinfo;

procedure initialize_lua_list_item;

implementation

uses luaclass, luahandler, LuaObject;

function listitem_delete(L: Plua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  Result := 0;
  listitem := luaclass_get_class_object(L);
  listitem.Delete;
end;

function listitem_get_index(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  lua_pushvariant(L, listitem.Index);
  Result := 1;
end;

function listitem_get_image_index(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, Tlistitem(luaclass_get_class_object(L)).ImageIndex);
  Result := 1;
end;

function listitem_set_image_index(L: PLua_State): integer; cdecl;
begin
  Tlistitem(luaclass_get_class_object(L)).ImageIndex := lua_tointeger(L, 1);
  Result := 0;
end;

function listitem_get_state_index(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, Tlistitem(luaclass_get_class_object(L)).StateIndex);
  Result := 1;
end;

function listitem_set_state_index(L: PLua_State): integer; cdecl;
begin
  Tlistitem(luaclass_get_class_object(L)).StateIndex := lua_tointeger(L, 1);
  Result := 0;
end;

function listitem_get_selected(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  lua_pushvariant(L, listitem.Selected);
  Result := 1;
end;

function listitem_set_selected(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listitem.Selected := lua_tovariant(L, -1);

  Result := 0;
end;

function listitem_get_data(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  lua_pushinteger(L, ptruint(listitem.Data));
  Result := 1;
end;

function listitem_set_data(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listitem.Data := pointer(lua_tointeger(L, -1));

  Result := 0;
end;

function listitem_get_owner(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  luaclass_new_class(L, listitem.Owner);
  Result := 1;
end;

function listitem_get_caption(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  lua_pushvariant(L, listitem.Caption);
  Result := 1;
end;

function listitem_set_caption(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listitem.Caption := lua_tovariant(L, -1);

  Result := 0;
end;

function listitem_get_checked(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  lua_pushvariant(L, listitem.Checked);
  Result := 1;
end;

function listitem_set_checked(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listitem.Checked := lua_tovariant(L, -1);

  Result := 0;
end;

function listitem_set_sub_items(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    listitem.SubItems := lua_to_ce_user_data(L, 1);

  Result := 1;
end;

function listitem_get_sub_items(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
begin
  listitem := luaclass_get_class_object(L);
  luaclass_new_class(L, listitem.SubItems);
  Result := 1;
end;

function listitem_display_rect(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
  r: trect;
begin
  Result := 0;
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    if lua_isnumber(L, 2) then
      r := listitem.displayrect(TDisplayCode(lua_tointeger(L, 1)))
    else
      r := listitem.displayrect(TDisplayCode(
        GetEnumValue(typeinfo(TDisplayCode), Lua_ToString(L, 1))));

    lua_pushrect(L, r);
    Result := 1;
  end;
end;

function listitem_display_rect_sub_item(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
  r: trect;
begin
  Result := 0;
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    if lua_isnumber(L, 2) then
      r := listitem.DisplayRectSubItem(lua_tointeger(L, 1), TDisplayCode(lua_tointeger(L, 2)))
    else
      r := listitem.displayrectSubItem(lua_tointeger(L, 1),
        TDisplayCode(GetEnumValue(typeinfo(TDisplayCode), Lua_ToString(L, 2))));

    lua_pushrect(L, r);
    Result := 1;
  end;
end;

function listitem_make_visible(L: PLua_State): integer; cdecl;
var
  listitem: Tlistitem;
  partialok: boolean = False;
begin
  listitem := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    partialok := lua_toboolean(L, 1);

  listitem.MakeVisible(partialok);

  Result := 0;
end;

procedure listitem_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCaption', listitem_get_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setCaption', listitem_set_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getChecked', listitem_get_checked);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setChecked', listitem_set_checked);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setSubItems',
    listitem_set_sub_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSubItems',
    listitem_get_sub_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'makeVisible',
    listitem_make_visible);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', listitem_delete);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'displayRect',
    listitem_display_rect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'displayRectSubItem',
    listitem_display_rect_sub_item);

  luaclass_add_property_to_table(L, metatable, userdata, 'Caption',
    listitem_get_caption, listitem_set_caption);
  luaclass_add_property_to_table(L, metatable, userdata, 'Checked',
    listitem_get_checked, listitem_set_checked);
  luaclass_add_property_to_table(L, metatable, userdata, 'SubItems',
    listitem_get_sub_items, listitem_set_sub_items);
  luaclass_add_property_to_table(L, metatable, userdata, 'Index', listitem_get_index, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'ImageIndex',
    listitem_get_image_index, listitem_set_image_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'StateIndex',
    listitem_get_state_index, listitem_set_state_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'Selected',
    listitem_get_selected, listitem_set_selected);
  luaclass_add_property_to_table(L, metatable, userdata, 'Owner', listitem_get_owner, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Data', listitem_get_data,
    listitem_set_data);

end;

procedure initialize_lua_list_item;
begin
  lua_register(lua_vm, 'listitem_delete', listitem_delete);
  lua_register(lua_vm, 'listitem_getCaption', listitem_get_caption);
  lua_register(lua_vm, 'listitem_setCaption', listitem_set_caption);
  lua_register(lua_vm, 'listitem_getChecked', listitem_get_checked);
  lua_register(lua_vm, 'listitem_setChecked', listitem_set_checked);
  lua_register(lua_vm, 'listitem_getSubItems', listitem_get_sub_items);
end;

initialization
  luaclass_register(TListItem, listitem_add_meta_data);

end.
