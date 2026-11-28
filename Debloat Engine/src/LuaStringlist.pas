unit LuaStringlist;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib;

procedure initialize_lua_stringlist;
procedure stringlist_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luahandler, luaclass, luastrings;

function create_stringlist(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, TStringList.Create);
  Result := 1;
end;

function stringlist_get_duplicates(L: PLua_State): integer; cdecl;
var
  stringlist: TStringList;
begin
  stringlist := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(stringlist.Duplicates));
  Result := 1;
end;

function stringlist_set_duplicates(L: PLua_State): integer; cdecl;
var
  stringlist: TStringList;
  a: integer;
begin
  Result := 0;
  stringlist := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    stringlist.Duplicates := TDuplicates(lua_tointeger(L, -1));
end;

function stringlist_get_sorted(L: PLua_State): integer; cdecl;
var
  stringlist: TStringList;
begin
  stringlist := luaclass_get_class_object(L);
  lua_pushboolean(L, stringlist.Sorted);
  Result := 1;
end;

function stringlist_set_sorted(L: PLua_State): integer; cdecl;
var
  stringlist: TStringList;
  a: integer;
begin
  Result := 0;
  stringlist := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    stringlist.sorted := lua_toboolean(L, -1);
end;

function stringlist_get_case_sensitive(L: PLua_State): integer; cdecl;
var
  stringlist: TStringList;
begin
  stringlist := luaclass_get_class_object(L);
  lua_pushboolean(L, stringlist.CaseSensitive);
  Result := 1;
end;

function stringlist_set_case_sensitive(L: PLua_State): integer; cdecl;
var
  stringlist: TStringList;
  a: integer;
begin
  Result := 0;
  stringlist := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    stringlist.CaseSensitive := lua_toboolean(L, -1);
end;

procedure stringlist_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  strings_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getDuplicates',
    stringlist_get_duplicates);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setDuplicates',
    stringlist_set_duplicates);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSorted', stringlist_get_sorted);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setSorted', stringlist_set_sorted);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCaseSensitive',
    stringlist_get_case_sensitive);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setCaseSensitive',
    stringlist_set_case_sensitive);

  luaclass_add_property_to_table(L, metatable, userdata, 'Duplicates',
    stringlist_get_duplicates, stringlist_set_duplicates);
  luaclass_add_property_to_table(L, metatable, userdata, 'Sorted',
    stringlist_get_sorted, stringlist_set_sorted);
  luaclass_add_property_to_table(L, metatable, userdata, 'CaseSensitive',
    stringlist_get_case_sensitive, stringlist_set_case_sensitive);
end;

procedure initialize_lua_stringlist;
begin
  lua_register(lua_vm, 'createStringlist', create_stringlist);
  lua_register(lua_vm, 'createStringList', create_stringlist);
  lua_register(lua_vm, 'stringlist_getDuplicates', stringlist_get_duplicates);
  lua_register(lua_vm, 'stringlist_setDuplicates', stringlist_set_duplicates);
  lua_register(lua_vm, 'stringlist_getSorted', stringlist_get_sorted);
  lua_register(lua_vm, 'stringlist_setSorted', stringlist_set_sorted);
  lua_register(lua_vm, 'stringlist_getCaseSensitive', stringlist_get_case_sensitive);
  lua_register(lua_vm, 'stringlist_setCaseSensitive', stringlist_set_case_sensitive);
end;

initialization
  luaclass_register(TStringList, stringlist_add_meta_data);

end.
