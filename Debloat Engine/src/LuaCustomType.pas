unit LuaCustomType;

{$mode delphi}

interface

uses
  Classes, SysUtils;

procedure initialize_lua_custom_type;

implementation

uses CustomTypeHandler, lua, LuaClass, LuaObject, luahandler, LuaByteTable;

function get_custom_type(L: Plua_State): integer; cdecl;
var
  s: string;
  ct: t_custom_type;
begin
  Result := 0;
  if lua_gettop(L) = 0 then exit;

  ct := get_custom_type_from_name(Lua_ToString(L, 1));
  if ct <> nil then
  begin
    luaclass_new_class(L, ct);
    Result := 1;
  end;
end;

function customtype_byte_table_to_value(L: Plua_State): integer; cdecl;
var
  ct: t_custom_type;
  a: ptruint;
  o: pointer;
begin
  Result := 0;
  if (lua_gettop(L) = 0) or (not lua_istable(L, 1)) then exit;

  ct := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
    a := lua_tointeger(L, 2)
  else
    a := 0;

  getmem(o, ct.bytesize);
  try
    read_bytes_from_table(L, 1, o, ct.bytesize);

    if ct.script_uses_string then
    begin
      lua_pushstring(L, PChar(ct.convert_data_to_string(o, a)));
      Result := 1;
    end
    else
    if ct.script_uses_float then
    begin
      lua_pushnumber(L, ct.convert_data_to_float(o, a));
      Result := 1;
    end
    else
    begin
      lua_pushinteger(L, ct.convert_data_to_integer(o, a));
      Result := 1;
    end;
  finally
    FreeMemAndNil(o);
  end;
end;

function customtype_value_to_byte_table(L: Plua_State): integer; cdecl;
var
  ct: t_custom_type;
  s: string;
  f: single;
  i: integer absolute f;
  a: ptruint;

  o: pointer;
begin
  Result := 0;
  if lua_gettop(L) = 0 then exit;

  ct := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
    a := lua_tointeger(L, 2)
  else
    a := 0;

  getmem(o, ct.bytesize);
  try
    if ct.script_uses_string then
    begin
      s := Lua_ToString(L, 1);
      ct.convert_string_to_data(PChar(s), o, a);
    end
    else
    if ct.script_uses_float then
    begin
      f := lua_tonumber(L, 1);
      ct.convert_float_to_data(f, o, a);
    end
    else
    begin
      i := lua_tointeger(L, 1);
      ct.convert_integer_to_data(i, o, a);
    end;

    create_byte_table_from_pointer(L, o, ct.bytesize);
    Result := 1;
  finally
    FreeMemAndNil(o);
  end;
end;

procedure customtype_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'byteTableToValue',
    customtype_byte_table_to_value);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'valueToByteTable',
    customtype_value_to_byte_table);
end;

procedure initialize_lua_custom_type;
begin
  lua_register(lua_vm, 'getCustomType', get_custom_type);
  lua_register(lua_vm, 'registerCustomTypeLua', register_custom_type_lua);
  lua_register(lua_vm, 'registerCustomTypeAutoAssembler', register_custom_type_auto_assembler);

end;

initialization
  luaclass_register(t_custom_type, customtype_add_meta_data);

end.
