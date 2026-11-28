unit LuaBinary;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua;

procedure initialize_lua_binary;

implementation

uses luahandler;

function bOr(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  if lua_gettop(L) = 2 then
    lua_pushinteger(L, lua_tointeger(L, 1) or lua_tointeger(L, 2))
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

function bXor(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  if lua_gettop(L) = 2 then
    lua_pushinteger(L, lua_tointeger(L, 1) xor lua_tointeger(L, 2))
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

function bAnd(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  if lua_gettop(L) = 2 then
    lua_pushinteger(L, lua_tointeger(L, 1) and lua_tointeger(L, 2))
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

function b_shl(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  if lua_gettop(L) = 2 then
    lua_pushinteger(L, lua_tointeger(L, 1) shl lua_tointeger(L, 2))
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

function b_shr(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  if lua_gettop(L) = 2 then
    lua_pushinteger(L, lua_tointeger(L, 1) shr lua_tointeger(L, 2))
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

function bNot(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  if lua_gettop(L) = 1 then
    lua_pushinteger(L, not lua_tointeger(L, 1))
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

procedure initialize_lua_binary;
begin
  lua_register(lua_vm, 'bOr', bOr);
  lua_register(lua_vm, 'bXor', bXor);
  lua_register(lua_vm, 'bAnd', bAnd);
  lua_register(lua_vm, 'bShl', b_shl);
  lua_register(lua_vm, 'bShr', b_shr);
  lua_register(lua_vm, 'bNot', bNot);
end;

end.
