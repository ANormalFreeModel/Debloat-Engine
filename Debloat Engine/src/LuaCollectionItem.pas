unit LuaCollectionItem;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lauxlib, lualib;

procedure collection_item_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luahandler, LuaClass, LuaObject;

function collection_item_get_id(L: PLua_state): integer; cdecl;
var
  ci: TCollectionItem;
begin
  ci := luaclass_get_class_object(L);
  lua_pushinteger(L, ci.ID);
  Result := 1;
end;

function collection_item_get_index(L: PLua_state): integer; cdecl;
var
  ci: TCollectionItem;
begin
  ci := luaclass_get_class_object(L);
  lua_pushinteger(L, ci.Index);
  Result := 1;
end;

function collection_item_set_index(L: PLua_state): integer; cdecl;
var
  ci: TCollectionItem;
begin
  ci := luaclass_get_class_object(L);
  if lua_gettop(l) = 1 then
    ci.index := lua_tointeger(L, 1);

  Result := 0;
end;

function collection_item_get_display_name(L: PLua_state): integer; cdecl;
var
  ci: TCollectionItem;
begin
  ci := luaclass_get_class_object(L);
  lua_pushstring(L, ci.DisplayName);
  Result := 1;
end;

function collection_item_set_display_name(L: PLua_state): integer; cdecl;
var
  ci: TCollectionItem;
begin
  ci := luaclass_get_class_object(L);
  if lua_gettop(l) = 1 then
    ci.DisplayName := Lua_ToString(L, 1);

  Result := 0;
end;

procedure collection_item_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getID', collection_item_get_id);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getIndex',
    collection_item_get_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setIndex',
    collection_item_set_index);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getDisplayName',
    collection_item_get_display_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setDisplayName',
    collection_item_set_display_name);

  luaclass_add_property_to_table(L, metatable, userdata, 'ID', collection_item_get_id, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Index',
    collection_item_get_index, collection_item_set_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'DisplayName',
    collection_item_get_display_name, collection_item_set_display_name);
end;

initialization
  luaclass_register(TCollectionItem, collection_item_add_meta_data);

end.
