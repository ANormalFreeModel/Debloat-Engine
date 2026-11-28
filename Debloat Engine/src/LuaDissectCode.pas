unit LuaDissectCode;

{$mode delphi}

interface

uses
  {$ifdef darwin}MacPort,{$endif}Classes, SysUtils, lua, lauxlib, lualib;

procedure initialize_lua_dissect_code;

implementation

uses DissectCodeThread, luahandler, LuaClass, LuaObject, symbolhandler, symbolhandlerstructs,
  newkernelhandler, ProcessHandlerUnit;

resourcestring
  rs_the_module_named = 'The module named ';
  rs_could_not_be_found = ' could not be found';
  rs_invalid_parameters_for_dissect = 'Invalid parameters for dissect';

function get_dissect_code(L: PLua_State): integer; cdecl;
begin
  if dissectcode = nil then
    dissectcode := t_dissect_code_thread.Create(False);

  luaclass_new_class(L, dissectcode);
  Result := 1;
end;

function dissectcode_dissect(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
  start: ptruint;
  size: integer;
  mi: TModuleInfo;
  modulename: string;
begin

  Result := 0;
  dc := luaclass_get_class_object(L);
  dc.wait_till_done;

  if lua_gettop(L) = 1 then
  begin

    modulename := Lua_ToString(L, 1);
    if symhandler.getmodulebyname(modulename, mi) then
    begin
      start := mi.baseaddress;
      size := mi.basesize;
    end
    else
      raise Exception.Create(rs_the_module_named + modulename + rs_could_not_be_found);

  end
  else
  if lua_gettop(L) = 2 then
  begin
    if lua_type(L, 1) = LUA_TSTRING then
      start := symhandler.get_address_from_name(Lua_ToString(L, 1))
    else
      start := lua_tointeger(L, 1);

    size := lua_tointeger(L, 2);

  end
  else
    raise Exception.Create(rs_invalid_parameters_for_dissect);

  setlength(dissectcode.memoryregion, 1);
  dissectcode.memoryregion[0].BaseAddress := start;
  dissectcode.memoryregion[0].MemorySize := size;

  dc.dowork;
  dc.wait_till_done;
  Result := 0;
end;

function dissectcode_clear(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
begin
  dc := luaclass_get_class_object(L);
  dc.Clear;
  Result := 0;
end;

function dissectcode_add_reference(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
  from_address, to_address: ptruint;
  reftype: tjumptype;
  isstring: boolean;
begin
  dc := luaclass_get_class_object(L);
  if lua_type(L, 1) = LUA_TSTRING then
    from_address := symhandler.get_address_from_name(Lua_ToString(L, 1))
  else
    from_address := lua_tointeger(L, 1);

  if lua_type(L, 2) = LUA_TSTRING then
    to_address := symhandler.get_address_from_name(Lua_ToString(L, 2))
  else
    to_address := lua_tointeger(L, 2);

  reftype := tjumptype(lua_tointeger(L, 3));

  if lua_gettop(L) = 4 then
    isstring := lua_toboolean(L, 4)
  else
    isstring := False;

  dc.addReference(from_address, to_address, reftype, isstring);
  Result := 0;
end;

function dissectcode_delete_reference(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
  from_address, to_address: ptruint;
begin
  dc := luaclass_get_class_object(L);
  if lua_type(L, 1) = LUA_TSTRING then
    from_address := symhandler.get_address_from_name(Lua_ToString(L, 1))
  else
    from_address := lua_tointeger(L, 1);

  if lua_type(L, 2) = LUA_TSTRING then
    to_address := symhandler.get_address_from_name(Lua_ToString(L, 2))
  else
    to_address := lua_tointeger(L, 2);

  dc.removeReference(from_address, to_address);
  Result := 0;
end;

function dissectcode_get_references(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
  address: ptruint;

  da: tdissectarray;
  i, t: integer;
begin
  Result := 1;
  dc := luaclass_get_class_object(L);
  if lua_type(L, 1) = LUA_TSTRING then
    address := symhandler.get_address_from_name(Lua_ToString(L, 1))
  else
    address := lua_tointeger(L, 1);

  setlength(da, 0);

  if dc.check_address(address, da) then
  begin
    lua_newtable(L);
    t := lua_gettop(L);

    for i := 0 to length(da) - 1 do
    begin
      lua_pushinteger(L, da[i].address);
      lua_pushinteger(L, integer(da[i].jumptype));
      lua_settable(L, t);
    end;

  end
  else
    lua_pushnil(L);

end;

function dissectcode_get_referenced_strings(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
  s: TStringList;

  i, t: integer;

  sr: t_string_reference;

  str: pchar;
  strw: pwidechar absolute str;

  x: ptruint;

  temps: string;
begin
  Result := 1;
  dc := luaclass_get_class_object(L);

  s := TStringList.Create;
  dc.getstringlist(s);

  if s.Count > 0 then
  begin

    lua_newtable(L);
    t := lua_gettop(L);

    getmem(str, 512);

    for i := 0 to s.Count - 1 do
    begin
      sr := t_string_reference(s.Objects[i]);

      if readprocessmemory(processhandle, pointer(sr.address), str, 512, x) then
      begin
        str[511] := #0;
        str[510] := #0;
        if strlen(str) > strlen(strw) then
          temps := str
        else
          temps := strw;
      end
      else
        temps := '';

      lua_pushinteger(L, sr.address);
      lua_pushstring(L, temps);
      lua_settable(L, t);

      FreeAndNil(sr);
    end;

    FreeMemAndNil(str);

  end
  else
    lua_pushnil(L);

  s.Free;

end;

function dissectcode_get_referenced_functions(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
  callList: TList;
  i: integer;
begin
  Result := 1;
  dc := luaclass_get_class_object(L);
  lua_pop(L, lua_gettop(L));

  callList := TList.Create;
  dc.get_call_list(callList);

  if callList.Count > 0 then
  begin
    lua_newtable(L);

    for i := 0 to callList.Count - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_pushinteger(L, t_dissect_reference(callList[i]).address);
      lua_settable(L, -3);
      t_dissect_reference(callList[i]).Free;
    end;

  end
  else
    lua_pushnil(L);

  callList.Free;
end;

function dissectcode_save_to_file(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
begin
  Result := 0;
  dc := luaclass_get_class_object(L);
  try
    if lua_gettop(L) = 1 then
      dc.saveToFile(Lua_ToString(L, 1));

    lua_pushboolean(L, True);
    Result := 1;
  except
    on e: Exception do
    begin
      lua_pushboolean(L, False);
      lua_pushstring(L, e.Message);
      Result := 2;
    end;
  end;
end;

function dissectcode_load_from_file(L: PLua_State): integer; cdecl;
var
  dc: t_dissect_code_thread;
begin
  Result := 0;
  dc := luaclass_get_class_object(L);
  try
    if lua_gettop(L) = 1 then
      dc.loadFromFile(Lua_ToString(L, 1));

    lua_pushboolean(L, True);
    Result := 1;
  except
    on e: Exception do
    begin
      lua_pushboolean(L, False);
      lua_pushstring(L, e.Message);
      Result := 2;
    end;
  end;
end;

procedure dissectcode_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'dissect', dissectcode_dissect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', dissectcode_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addReference',
    dissectcode_add_reference);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteReference',
    dissectcode_delete_reference);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getReferences',
    dissectcode_get_references);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getReferencedStrings',
    dissectcode_get_referenced_strings);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getReferencedFunctions',
    dissectcode_get_referenced_functions);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile',
    dissectcode_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromFile',
    dissectcode_load_from_file);

end;

procedure initialize_lua_dissect_code;
begin
  lua_register(lua_vm, 'getDissectCode', get_dissect_code);
end;

initialization
  luaclass_register(t_dissect_code_thread, dissectcode_add_meta_data);

end.
