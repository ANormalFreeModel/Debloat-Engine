unit LuaCollection;

{$mode delphi}

interface

uses
  Classes, SysUtils, Lua, Lualib, lauxlib;

procedure collection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
procedure initialize_lua_collection;

implementation

uses luaclass, luahandler, LuaObject;

function collection_clear(L: Plua_State): integer; cdecl;
var
  collection: TCollection;
begin
  collection := luaclass_get_class_object(L);
  collection.Clear;
  Result := 0;
end;

function collection_get_count(L: PLua_State): integer; cdecl;
var
  collection: TCollection;
begin
  collection := luaclass_get_class_object(L);
  lua_pushinteger(L, collection.Count);
  Result := 1;
end;

function collection_delete(L: Plua_State): integer; cdecl;
var
  collection: TCollection;
begin
  collection := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    collection.Delete(lua_tointeger(L, -1));

  Result := 0;
end;

function collection_get_item(L: Plua_State): integer; cdecl;
var
  collection: TCollection;
begin
  Result := 0;
  collection := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    luaclass_new_class(L, collection.Items[lua_tointeger(L, 1)]);
    exit(1);
  end;

end;

procedure collection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', collection_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCount', collection_get_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', collection_delete);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', collection_get_count, nil);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Items', collection_get_item, nil);
  luaclass_set_default_array_property(L, metatable, userdata, collection_get_item, nil);
end;

procedure initialize_lua_collection;
begin
  lua_register(lua_vm, 'collection_clear', collection_clear);
  lua_register(lua_vm, 'collection_getCount', collection_get_count);
  lua_register(lua_vm, 'collection_delete', collection_delete);
end;

initialization
  luaclass_register(Tcollection, collection_add_meta_data);

end.
