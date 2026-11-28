unit LuaClassArray;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib;

function luaclassarray_create_meta_table(L: Plua_State; userdata: integer;
  get_array_function: lua_CFunction; set_array_function: lua_CFunction = nil): integer;

implementation

function luaclassarray_newindex(L: PLua_State): integer; cdecl;
var
  s: string;
  cf: lua_CFunction;
begin
  s := lua_tostring(L, 2);
  if s = '__set' then
  begin
    lua_pushvalue(L, 1);
    exit(1);
  end;

  cf := lua_tocfunction(L, lua_upvalueindex(2));
  lua_pushvalue(L, lua_upvalueindex(1));
  lua_pushcclosure(L, cf, 1);
  lua_pushvalue(L, 2);
  lua_pushvalue(L, 3);
  lua_call(L, 2, 0);
  Result := 1;

end;

function luaclassarray_index(L: PLua_State): integer; cdecl;
var
  s: string;

  cf: lua_CFunction;
begin
  s := lua_tostring(L, 2);
  if s = '__get' then
  begin

    lua_pushvalue(L, 1);
    exit(1);
  end;

  cf := lua_tocfunction(L, lua_upvalueindex(2));
  lua_pushvalue(L, lua_upvalueindex(1));
  lua_pushcclosure(L, cf, 1);
  lua_pushvalue(L, 2);
  lua_call(L, 1, 1);
  Result := 1;
end;

function luaclassarray_create_meta_table(L: Plua_State; userdata: integer;
  get_array_function: lua_CFunction; set_array_function: lua_CFunction = nil): integer;
begin
  lua_newtable(L);
  Result := lua_gettop(L);

  lua_pushstring(L, '__index');
  lua_pushvalue(L, userdata);
  lua_pushcfunction(L, get_array_function);
  lua_pushcclosure(L, luaclassarray_index, 2);
  lua_settable(L, Result);

  if assigned(set_array_function) then
  begin
    lua_pushstring(L, '__newindex');
    lua_pushvalue(L, userdata);
    lua_pushcfunction(L, set_array_function);
    lua_pushcclosure(L, luaclassarray_newindex, 2);
    lua_settable(L, Result);
  end;
end;

end.
