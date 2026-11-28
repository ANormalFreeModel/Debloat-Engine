unit LuaListColumns;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, ComCtrls;

procedure initialize_lua_list_columns;

implementation

uses luaclass, luahandler, LuaCollection;

function listcolumns_add(L: PLua_State): integer; cdecl;
var
  listcolumns: TListColumns;
begin
  listcolumns := luaclass_get_class_object(L);
  luaclass_new_class(L, listcolumns.add);
  Result := 1;
end;

function listcolumns_get_column(L: PLua_State): integer; cdecl;
var
  listcolumns: TListcolumns;
  index: integer;
begin
  Result := 0;
  listcolumns := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    index := lua_toInteger(L, -1);
    luaclass_new_class(L, listcolumns[index]);
    Result := 1;
  end;
end;

function listcolumns_set_column(L: PLua_State): integer; cdecl;
var
  listcolumns: TListcolumns;
  index: integer;
  li: TListColumn;
begin
  Result := 0;
  listcolumns := luaclass_get_class_object(L);

  if lua_gettop(L) = 2 then
  begin
    index := lua_toInteger(L, 1);
    li := lua_to_ce_user_data(L, 2);
    listcolumns[index] := li;
  end;
end;

procedure listcolumns_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  collection_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', listcolumns_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getColumn',
    listcolumns_get_column);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setColumn',
    listcolumns_set_column);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Column', listcolumns_get_column);
  luaclass_set_default_array_property(L, metatable, userdata, listcolumns_get_column,
    listcolumns_set_column);
end;

procedure initialize_lua_list_columns;
begin
  lua_register(lua_vm, 'listcolumns_add', listcolumns_add);
  lua_register(lua_vm, 'listcolumns_getColumn', listcolumns_get_column);
end;

initialization
  luaclass_register(TListColumns, listcolumns_add_meta_data);

end.
