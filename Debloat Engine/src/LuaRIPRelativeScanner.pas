unit LuaRIPRelativeScanner;

{$mode delphi}

interface

uses
  Classes, SysUtils, RipRelativeScanner;

procedure initialize_lua_rip_relative_scanner;

implementation

uses lua, LuaClass, LuaObject, LuaHandler, symbolhandler;

function create_rip_relative_scanner(L: PLua_State): integer; cdecl;
var
  modulename: string;

  startaddress, stop_address: ptruint;
  includelongjumps: boolean;
begin
  Result := 0;
  includelongjumps := False;
  startaddress := 0;
  stop_address := 0;

  if lua_gettop(L) = 1 then
  begin
    modulename := Lua_ToString(L, 1);
    luaclass_new_class(L, trip_relative_scanner.Create(modulename, False));
    Result := 1;
    exit;
  end;

  if lua_gettop(L) = 2 then
  begin
    if lua_isboolean(L, 2) then
    begin
      modulename := Lua_ToString(L, 1);
      includelongjumps := lua_toboolean(L, 2);
      luaclass_new_class(L, trip_relative_scanner.Create(modulename, includelongjumps));
      Result := 1;
      exit;
    end
    else
    begin
      if lua_type(L, 1) = LUA_TSTRING then
        startaddress := symhandler.get_address_from_name(Lua_ToString(L, 1))
      else
        startaddress := lua_tointeger(L, 1);

      if lua_type(L, 2) = LUA_TSTRING then
        stop_address := symhandler.get_address_from_name(Lua_ToString(L, 2))
      else
        stop_address := lua_tointeger(L, 2);

      luaclass_new_class(L, trip_relative_scanner.Create(startaddress, stop_address, False));
      Result := 1;
      exit;
    end;
  end;

  if lua_gettop(L) = 3 then
  begin
    if lua_type(L, 1) = LUA_TSTRING then
      startaddress := symhandler.get_address_from_name(Lua_ToString(L, 1))
    else
      startaddress := lua_tointeger(L, 1);

    if lua_type(L, 2) = LUA_TSTRING then
      stop_address := symhandler.get_address_from_name(Lua_ToString(L, 2))
    else
      stop_address := lua_tointeger(L, 2);

    includelongjumps := lua_toboolean(L, 3);
    luaclass_new_class(L, trip_relative_scanner.Create(startaddress, stop_address,
      includelongjumps));
    Result := 1;
    exit;
  end;
end;

function rip_relative_scanner_get_address(L: PLua_State): integer; cdecl;
var
  rrs: trip_relative_scanner;
  index: integer;
begin
  Result := 0;
  rrs := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    lua_pushinteger(l, rrs.Address[index]);
    Result := 1;
  end;
end;

procedure rip_relative_scanner_add_meta_data(L: PLua_state; metatable: integer;
  userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Address',
    rip_relative_scanner_get_address, nil);
end;

procedure initialize_lua_rip_relative_scanner;
begin
  Lua_register(lua_vm, 'createRipRelativeScanner', create_rip_relative_scanner);
end;

initialization
  luaclass_register(trip_relative_scanner, rip_relative_scanner_add_meta_data);

end.
