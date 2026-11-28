unit LuaListItems;

{$mode delphi}

interface

uses
  Classes, SysUtils, ComCtrls, lua, lualib, lauxlib;

procedure initialize_lua_list_items;

implementation

uses luaclass, luahandler, LuaObject;

function listitems_begin_update(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  Tlistitems(luaclass_get_class_object(L)).BeginUpdate;
end;

function listitems_end_update(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  Tlistitems(luaclass_get_class_object(L)).EndUpdate;
end;

function listitems_clear(L: Plua_State): integer; cdecl;
var
  listitems: Tlistitems;
begin
  Result := 0;
  listitems := luaclass_get_class_object(L);
  listitems.Clear;
end;

function listitems_get_item(L: PLua_State): integer; cdecl;
var
  listitems: Tlistitems;
  index: integer;
begin
  Result := 0;
  listitems := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    luaclass_new_class(L, listitems.Item[index]);
    Result := 1;
  end;
end;

function listitems_set_item(L: PLua_State): integer; cdecl;
var
  listitems: Tlistitems;
  index: integer;
  item: TListItem;
begin
  Result := 0;
  listitems := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    index := lua_tointeger(L, -2);
    item := lua_to_ce_user_data(L, -1);
    listitems.Item[index] := item;
  end;
end;

function listitems_set_count(L: PLua_State): integer; cdecl;
var
  listitems: Tlistitems;
begin
  Result := 0;
  listitems := luaclass_get_class_object(L);
  listitems.Count := lua_tovariant(L, 1);
end;

function listitems_get_count(L: PLua_State): integer; cdecl;
var
  listitems: Tlistitems;
begin
  listitems := luaclass_get_class_object(L);
  lua_pushvariant(L, listitems.Count);
  Result := 1;

end;

function listitems_add(L: PLua_State): integer; cdecl;
var
  listitems: Tlistitems;
begin
  listitems := luaclass_get_class_object(L);
  luaclass_new_class(L, listitems.add);
  Result := 1;
end;

procedure list_items_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', listitems_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCount', listitems_get_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItem', listitems_get_item);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setItem', listitems_set_item);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', listitems_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginUpdate',
    listitems_begin_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endUpdate', listitems_end_update);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', listitems_get_count,
    listitems_set_count);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Item', listitems_get_item);
  luaclass_set_default_array_property(L, metatable, userdata, listitems_get_item,
    listitems_set_item);

end;

procedure initialize_lua_list_items;
begin
  lua_register(lua_vm, 'listitems_clear', listitems_clear);
  lua_register(lua_vm, 'listitems_getCount', listitems_get_count);
  lua_register(lua_vm, 'listitems_getItem', listitems_get_item);
  lua_register(lua_vm, 'listitems_add', listitems_add);
end;

initialization
  luaclass_register(TListItems, list_items_add_meta_data);

end.
