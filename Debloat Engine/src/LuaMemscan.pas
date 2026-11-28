unit LuaMemscan;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, symbolhandler, LuaHandler, cefuncproc,
  memscan, foundlisthelper, Forms, commonTypeDefs;

procedure initialize_memscan;

implementation

uses luaclass, LuaObject, savedscanhandler;

resourcestring
  rs_not_all_parameters_have_been_provided = 'Not all parameters have been provided';

function memscan_new_scan(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
begin
  memscan := luaclass_get_class_object(L);
  memscan.newscan;
  Result := 0;

end;

function memscan_first_scan(L: Plua_State): integer; cdecl;
var
  param_start, paramcount: integer;
  memscan: t_mem_scan;
  scan_option: t_scan_option;
  vartype: t_variable_type;
  roundingtype: t_rounding_type;
  input1: string;
  input2: string;
  startaddress: ptruint;
  stop_address: ptruint;
  protectionflags: string;
  alignmenttype: t_fast_scan_method;
  alignmentparam: string;
  is_hexadecimal_input, is_not_a_binary_string, isunicodescan, iscasesensitive,
  ispercentagescan: boolean;
begin
  Result := 0;
  memscan := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 14 then
  begin
    scan_option := t_scan_option(lua_tointeger(L, param_start));
    vartype := t_variable_type(lua_tointeger(L, param_start + 1));
    roundingtype := t_rounding_type(lua_tointeger(L, param_start + 2));
    input1 := Lua_ToString(L, param_start + 3);
    input2 := Lua_ToString(L, param_start + 4);

    if lua_type(L, param_start + 5) = LUA_TSTRING then
      startaddress := symhandler.get_address_from_name_l(Lua_ToString(L, param_start + 5))
    else
      startaddress := lua_tointeger(L, param_start + 5);

    if lua_type(L, param_start + 6) = LUA_TSTRING then
      stop_address := symhandler.get_address_from_name_l(Lua_ToString(L, param_start + 6))
    else
      stop_address := lua_tointeger(L, param_start + 6);

    protectionflags := Lua_ToString(L, param_start + 7);
    alignmenttype := t_fast_scan_method(lua_tointeger(L, param_start + 8));
    alignmentparam := lua_tostring(L, param_start + 9);

    is_hexadecimal_input := lua_toboolean(L, param_start + 10);
    is_not_a_binary_string := lua_toboolean(L, param_start + 11);
    isunicodescan := lua_toboolean(L, param_start + 12);
    iscasesensitive := lua_toboolean(L, param_start + 13);

    lua_pop(L, lua_gettop(L));

    memscan.parse_protectionflags(protectionflags);

    memscan.first_scan(scan_option, vartype, roundingtype, input1, input2,
      startaddress, stop_address, is_hexadecimal_input, is_not_a_binary_string,
      isunicodescan, iscasesensitive, alignmenttype, alignmentparam, nil);
  end
  else
    memscan.first_scan;
end;

function memscan_next_scan(L: Plua_State): integer; cdecl;
var
  paramcount, param_start: integer;
  memscan: t_mem_scan;
  scan_option: t_scan_option;
  roundingtype: t_rounding_type;
  input1: string;
  input2: string;
  is_hexadecimal_input, is_not_a_binary_string, isunicodescan, iscasesensitive,
  ispercentagescan: boolean;
  saved_scan_name: string;
begin
  Result := 0;
  memscan := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 9 then
  begin
    scan_option := t_scan_option(lua_tointeger(L, param_start + 0));
    roundingtype := t_rounding_type(lua_tointeger(L, param_start + 1));
    input1 := Lua_ToString(L, param_start + 2);
    input2 := Lua_ToString(L, param_start + 3);

    is_hexadecimal_input := lua_toboolean(L, param_start + 4);
    is_not_a_binary_string := lua_toboolean(L, param_start + 5);
    isunicodescan := lua_toboolean(L, param_start + 6);
    iscasesensitive := lua_toboolean(L, param_start + 7);
    ispercentagescan := lua_toboolean(L, param_start + 8);

    if paramcount > 9 then
      saved_scan_name := Lua_ToString(L, param_start + 9)
    else
      saved_scan_name := '';

    lua_pop(L, lua_gettop(L));

    memscan.next_scan(scan_option, roundingtype, input1, input2, is_hexadecimal_input,
      is_not_a_binary_string, isunicodescan, iscasesensitive, ispercentagescan,
      saved_scan_name <> '', saved_scan_name);
  end
  else
    memscan.next_scan;
end;

function memscan_scan(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
begin
  Result := 0;
  lua_pop(L, lua_gettop(L));
  memscan := luaclass_get_class_object(L);
  if memscan.last_scan_type = st_new_scan then
    memscan.first_scan
  else
    memscan.next_scan;
end;

function memscan_wait_till_done(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
begin
  Result := 0;
  memscan := luaclass_get_class_object(L);
  if GetCurrentThreadId = MainThreadID then
  begin
    while not memscan.waittillreallydone(100) do
      CheckSynchronize();
  end
  else
    memscan.waittillreallydone();

end;

function memscan_get_attached_foundlist(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
begin
  memscan := luaclass_get_class_object(L);
  luaclass_new_class(L, memscan.attached_foundlist);
  Result := 1;
end;

function memscan_get_saved_result_handler(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
  Name: string;
  ssh: t_saved_scan_handler;
begin
  Result := 0;
  memscan := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Name := Lua_ToString(L, -1);
    try
      ssh := t_saved_scan_handler.Create(memscan.get_scan_folder, Name);
      ssh.allow_not_found := True;
      ssh.allow_random_access := True;
      ssh.memscan := memscan;
      luaclass_new_class(L, ssh);
      exit(1);
    except
      on e: Exception do
      begin
        lua_pushnil(L);
        lua_pushstring(L, e.message);
        exit(2);
      end;
    end;
  end;
end;

function memscan_get_saved_result_list(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
  r: TStringList;
  i: integer;
begin
  memscan := luaclass_get_class_object(L);
  r := TStringList.Create;
  memscan.getsavedresults(r);
  lua_createtable(L, r.Count, 0);

  for i := 0 to r.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_pushstring(L, r[i]);
    lua_settable(L, -3);
  end;

  Result := 1;

  r.Free;
end;

function memscan_save_current_results(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  memscan: t_mem_scan;
  Name: string;
begin
  Result := 0;
  memscan := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Name := Lua_ToString(L, -1);
    memscan.saveresults(Name);
  end;
end;

function memscan_getreturn_only_one_result(L: PLua_State): integer; cdecl;
var
  memscan: t_mem_scan;
begin
  memscan := luaclass_get_class_object(L);
  lua_pushboolean(L, memscan.OnlyOne);
  Result := 1;
end;

function memscan_setreturn_only_one_result(L: PLua_State): integer; cdecl;
var
  memscan: t_mem_scan;
begin
  Result := 0;
  memscan := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    memscan.OnlyOne := lua_toboolean(L, 1);
end;

function memscan_get_only_result(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
  address: ptruint;
begin
  Result := 0;
  memscan := luaclass_get_class_object(L);

  if memscan.get_only_one_result(address) then
  begin
    Result := 1;
    lua_pushinteger(L, address);
  end;
end;

function memscan_get_progress(L: Plua_State): integer; cdecl;
var
  memscan: t_mem_scan;
  total_addresses_to_scan, currently_scanned, results_found: qword;
begin
  memscan := luaclass_get_class_object(L);

  memscan.GetProgress(total_addresses_to_scan, currently_scanned, results_found);
  lua_newtable(L);
  lua_pushstring(L, 'TotalAddressesToScan');
  lua_pushinteger(L, total_addresses_to_scan);
  lua_settable(L, -3);

  lua_pushstring(L, 'CurrentlyScanned');
  lua_pushinteger(L, currently_scanned);
  lua_settable(L, -3);

  lua_pushstring(L, 'ResultsFound');
  lua_pushinteger(L, results_found);
  lua_settable(L, -3);
  Result := 1;
end;

procedure memscan_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'scan', memscan_scan);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'firstScan', memscan_first_scan);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'nextScan', memscan_next_scan);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'newScan', memscan_new_scan);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'waitTillDone',
    memscan_wait_till_done);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getProgress',
    memscan_get_progress);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveCurrentResults',
    memscan_save_current_results);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSavedResultList',
    memscan_get_saved_result_list);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSavedResultHandler',
    memscan_get_saved_result_handler);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAttachedFoundlist',
    memscan_get_attached_foundlist);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnlyOneResult',
    memscan_setreturn_only_one_result);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnlyResult',
    memscan_get_only_result);

  luaclass_add_property_to_table(L, metatable, userdata, 'FoundList',
    memscan_get_attached_foundlist, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnlyOneResult',
    memscan_getreturn_only_one_result, memscan_setreturn_only_one_result);
  luaclass_add_property_to_table(L, metatable, userdata, 'Result', memscan_get_only_result, nil);
end;

procedure initialize_memscan;
begin
  Lua_register(lua_vm, 'memscan_firstScan', memscan_first_scan);
  Lua_register(lua_vm, 'memscan_nextScan', memscan_next_scan);
  Lua_register(lua_vm, 'memscan_waitTillDone', memscan_wait_till_done);
  Lua_register(lua_vm, 'memscan_saveCurrentResults', memscan_save_current_results);
  Lua_register(lua_vm, 'memscan_getAttachedFoundlist', memscan_get_attached_foundlist);
  Lua_register(lua_vm, 'memscan_returnOnlyOneResult', memscan_setreturn_only_one_result);
  Lua_register(lua_vm, 'memscan_getOnlyResult', memscan_get_only_result);
end;

initialization
  luaclass_register(t_mem_scan, memscan_add_meta_data);

end.
