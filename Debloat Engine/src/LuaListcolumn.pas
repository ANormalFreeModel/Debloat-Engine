unit LuaListcolumn;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lauxlib, lualib, ComCtrls;

procedure initialize_lua_listcolumn;

implementation

uses luahandler, LuaClass, LuaCollectionItem;

function listcolumn_get_autosize(L: PLua_State): integer; cdecl;
var
  listcolumn: TListColumn;
begin
  listcolumn := luaclass_get_class_object(L);
  lua_pushboolean(L, listcolumn.AutoSize);
  Result := 1;
end;

function listcolumn_set_autosize(L: PLua_State): integer; cdecl;
var
  listcolumn: TListColumn;
begin
  Result := 0;
  listcolumn := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    listcolumn.AutoSize := lua_toboolean(L, -1);
end;

function listcolumn_get_caption(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  listcolumn := luaclass_get_class_object(L);
  lua_pushstring(L, listcolumn.Caption);
  Result := 1;
end;

function listcolumn_set_caption(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  Result := 0;
  listcolumn := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listcolumn.Caption := Lua_ToString(L, -1);
end;

function listcolumn_get_max_width(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  listcolumn := luaclass_get_class_object(L);
  lua_pushinteger(L, listcolumn.MaxWidth);
  Result := 1;
end;

function listcolumn_set_max_width(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  Result := 0;
  listcolumn := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listcolumn.MaxWidth := lua_tointeger(L, -1);
end;

function listcolumn_get_min_width(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  listcolumn := luaclass_get_class_object(L);
  lua_pushinteger(L, listcolumn.MinWidth);
  Result := 1;
end;

function listcolumn_set_min_width(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  Result := 0;
  listcolumn := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listcolumn.MinWidth := lua_tointeger(L, -1);
end;

function listcolumn_get_width(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  listcolumn := luaclass_get_class_object(L);
  lua_pushinteger(L, listcolumn.Width);
  Result := 1;
end;

function listcolumn_set_width(L: PLua_State): integer; cdecl;
var
  listcolumn: Tlistcolumn;
begin
  Result := 0;
  listcolumn := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    listcolumn.Width := lua_tointeger(L, -1);
end;

procedure listcolumn_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  collection_item_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAutosize',
    listcolumn_get_autosize);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setAutosize',
    listcolumn_set_autosize);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCaption',
    listcolumn_get_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setCaption',
    listcolumn_set_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMaxWidth',
    listcolumn_get_max_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setMaxWidth',
    listcolumn_set_max_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMinWidth',
    listcolumn_get_min_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setMinWidth',
    listcolumn_set_min_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWidth', listcolumn_get_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setWidth', listcolumn_set_width);

  luaclass_add_property_to_table(L, metatable, userdata, 'Autosize',
    listcolumn_get_autosize, listcolumn_set_autosize);
  luaclass_add_property_to_table(L, metatable, userdata, 'Caption',
    listcolumn_get_caption, listcolumn_set_caption);
  luaclass_add_property_to_table(L, metatable, userdata, 'MaxWidth',
    listcolumn_get_max_width, listcolumn_set_max_width);
  luaclass_add_property_to_table(L, metatable, userdata, 'MinWidth',
    listcolumn_get_min_width, listcolumn_set_min_width);
  luaclass_add_property_to_table(L, metatable, userdata, 'Width', listcolumn_get_width,
    listcolumn_set_width);
end;

procedure initialize_lua_listcolumn;
begin
  lua_register(lua_vm, 'listcolumn_setAutosize', listcolumn_set_autosize);
  lua_register(lua_vm, 'listcolumn_getCaption', listcolumn_get_caption);
  lua_register(lua_vm, 'listcolumn_setCaption', listcolumn_set_caption);
  lua_register(lua_vm, 'listcolumn_getMaxWidth', listcolumn_get_max_width);
  lua_register(lua_vm, 'listcolumn_setMaxWidth', listcolumn_set_max_width);
  lua_register(lua_vm, 'listcolumn_getMinWidth', listcolumn_get_min_width);
  lua_register(lua_vm, 'listcolumn_setMinWidth', listcolumn_set_min_width);
  lua_register(lua_vm, 'listcolumn_getWidth', listcolumn_get_width);
  lua_register(lua_vm, 'listcolumn_setWidth', listcolumn_set_width);
end;

end.
