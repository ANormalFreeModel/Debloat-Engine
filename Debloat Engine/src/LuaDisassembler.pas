unit LuaDisassembler;

{$mode delphi}

interface

uses
  Classes, SysUtils, disassembler, lua, lauxlib, lualib, symbolhandler, LastDisassembleData;

procedure initialize_lua_disassembler(L: PLua_state);

procedure last_disassembler_data_to_table(L: PLua_State; t: integer;
  const ldd: t_last_disassemble_data);
procedure last_disassembler_data_from_table(L: PLua_State; t: integer;
  var ldd: t_last_disassemble_data);

implementation

uses LuaHandler, LuaClass, LuaObject;

function disassembler_disassemble(L: PLua_State): integer; cdecl;
var
  d: t_disassembler;
  s, desc: string;
  address: ptruint;
begin
  Result := 0;
  d := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    if lua_type(L, 1) = LUA_TSTRING then
      address := symhandler.get_address_from_name_l(Lua_ToString(L, 1))
    else
      address := lua_tointeger(L, 1);

    s := d.disassemble(address, desc);
    lua_pushstring(L, s);

    Result := 1;
  end;

end;

function disassembler_decode_last_parameters_to_string(L: PLua_State): integer; cdecl;
var
  d: t_disassembler;
begin
  d := luaclass_get_class_object(L);
  lua_pushstring(L, d.decode_last_parameters_to_string);
  Result := 1;
end;

procedure last_disassembler_data_from_table(L: PLua_State; t: integer;
  var ldd: t_last_disassemble_data);
var
  bytestable: integer;
  i, size: integer;
begin
  lua_pushstring(L, 'address');
  lua_gettable(L, t);
  ldd.address := lua_tointeger(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'opcode');
  lua_gettable(L, t);
  ldd.opcode := Lua_ToString(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'parameters');
  lua_gettable(L, t);
  ldd.parameters := Lua_ToString(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'description');
  lua_gettable(L, t);
  ldd.description := Lua_ToString(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'commentsoverride');
  lua_gettable(L, t);
  ldd.commentsoverride := Lua_ToString(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'bytes');
  lua_gettable(L, t);
  bytestable := lua_gettop(L);

  size := lua_objlen(L, bytestable);
  setlength(ldd.Bytes, size);

  for i := 1 to size do
  begin
    lua_pushinteger(L, i);
    lua_gettable(L, bytestable);
    ldd.bytes[i - 1] := lua_tointeger(L, -1);
    lua_pop(L, 1);
  end;

  lua_pop(L, 1);

  lua_pushstring(L, 'modrmValueType');
  lua_gettable(L, t);
  ldd.modrm_value_type := t_dis_assembler_value_type(lua_tointeger(L, -1));
  lua_pop(L, 1);

  lua_pushstring(L, 'modrmValue');
  lua_gettable(L, t);
  ldd.modrm_value := lua_tointeger(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'parameterValueType');
  lua_gettable(L, t);
  ldd.parameter_value_type := t_dis_assembler_value_type(lua_tointeger(L, -1));
  lua_pop(L, 1);

  lua_pushstring(L, 'parameterValue');
  lua_gettable(L, t);
  ldd.parameterValue := lua_tointeger(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'isJump');
  lua_gettable(L, t);
  ldd.isjump := lua_toboolean(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'isCall');
  lua_gettable(L, t);
  ldd.isCall := lua_toboolean(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'isRet');
  lua_gettable(L, t);
  ldd.isRet := lua_toboolean(L, -1);
  lua_pop(L, 1);

  lua_pushstring(L, 'isConditionalJump');
  lua_gettable(L, t);
  ldd.isconditionaljump := lua_toboolean(L, -1);
  lua_pop(L, 1);

end;

procedure last_disassembler_data_to_table(L: PLua_State; t: integer;
  const ldd: t_last_disassemble_data);
var
  temptable: integer;
  i: integer;
begin

  lua_pushstring(L, 'address');
  lua_pushinteger(L, ldd.address);
  lua_settable(L, t);

  lua_pushstring(L, 'opcode');
  lua_pushstring(L, ldd.opcode);
  lua_settable(L, t);

  lua_pushstring(L, 'parameters');
  lua_pushstring(L, ldd.parameters);
  lua_settable(L, t);

  lua_pushstring(L, 'description');
  lua_pushstring(L, ldd.description);
  lua_settable(L, t);

  lua_pushstring(L, 'commentsoverride');
  lua_pushstring(L, ldd.commentsoverride);
  lua_settable(L, t);

  lua_pushstring(L, 'bytes');
  lua_newtable(L);
  temptable := lua_gettop(L);
  for i := 0 to length(ldd.Bytes) - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_pushinteger(L, ldd.Bytes[i]);
    lua_settable(L, temptable);
  end;
  lua_settable(L, t);

  lua_pushstring(L, 'modrmValueType');
  lua_pushinteger(L, integer(ldd.modrm_value_type));
  lua_settable(L, t);

  lua_pushstring(L, 'modrmValue');
  lua_pushinteger(L, ldd.modrm_value);
  lua_settable(L, t);

  lua_pushstring(L, 'parameterValueType');
  lua_pushinteger(L, integer(ldd.parameter_value_type));
  lua_settable(L, t);

  lua_pushstring(L, 'parameterValue');
  lua_pushinteger(L, ldd.parameterValue);
  lua_settable(L, t);

  lua_pushstring(L, 'isJump');
  lua_pushboolean(L, ldd.isJump);
  lua_settable(L, t);

  lua_pushstring(L, 'isCall');
  lua_pushboolean(L, ldd.isCall);
  lua_settable(L, t);

  lua_pushstring(L, 'isRet');
  lua_pushboolean(L, ldd.isret);
  lua_settable(L, t);

  lua_pushstring(L, 'isRep');
  lua_pushboolean(L, ldd.isrep);
  lua_settable(L, t);

  lua_pushstring(L, 'isConditionalJump');
  lua_pushboolean(L, ldd.isConditionalJump);
  lua_settable(L, t);
end;

function disassembler_get_last_disassemble_data(L: PLua_State): integer; cdecl;
var
  d: t_disassembler;
  t: integer;

  i: integer;
begin
  Result := 1;
  d := luaclass_get_class_object(L);

  lua_newtable(L);
  t := lua_gettop(L);
  last_disassembler_data_to_table(L, t, d.LastDisassembleData);
end;

function createDisassembler(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, t_disassembler.Create);
  Result := 1;
end;

function create_cr3_disassembler(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  {$ifdef windows}
  luaclass_new_class(L, TCR3Disassembler.Create);
  result:=1;
{$endif}
end;

function get_default_disassembler(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, default_disassembler);
  Result := 1;
end;

function get_visible_disassembler(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, visible_disassembler);
  Result := 1;
end;

procedure disassembler_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'disassemble',
    disassembler_disassemble);
  luaclass_add_class_function_to_table(L, metatable, userdata,
    'decodeLastParametersToString', disassembler_decode_last_parameters_to_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getLastDisassembleData',
    disassembler_get_last_disassemble_data);
  luaclass_add_property_to_table(L, metatable, userdata, 'LastDisassembleData',
    disassembler_get_last_disassemble_data, nil);

end;

procedure initialize_lua_disassembler(L: PLua_state);
begin
  lua_register(L, 'createDisassembler', createDisassembler);
  lua_register(L, 'createCR3Disassembler', create_cr3_disassembler);

  lua_register(L, 'getDefaultDisassembler', get_default_disassembler);
  lua_register(L, 'getVisibleDisassembler', get_visible_disassembler);
end;

initialization
  luaclass_register(t_disassembler, disassembler_add_meta_data);

end.
