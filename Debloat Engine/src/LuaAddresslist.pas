unit LuaAddresslist;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, cefuncproc, commonTypeDefs;

procedure initialize_lua_addresslist;

implementation

uses luaclass, memscan, addresslist, MemoryRecordUnit, LuaWinControl;

function addresslist_get_count(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
begin
  addresslist := luaclass_get_class_object(L);
  lua_pushinteger(L, addresslist.Count);
  Result := 1;
end;

function addresslist_get_selected_records(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
  i: integer;
begin
  Result := 0;
  addresslist := luaclass_get_class_object(L);
  if addresslist.SelCount > 0 then
  begin
    lua_newtable(L);
    Result := 1;

    for i := 0 to addresslist.Count - 1 do
    begin
      if addresslist[i].isSelected then
      begin
        lua_pushinteger(L, i + 1);
        luaclass_new_class(L, addresslist[i]);
        lua_settable(L, -3);
      end;
    end;

  end;

end;

function addresslist_get_memory_record(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
  index: integer;
  s: string;
begin
  Result := 0;
  addresslist := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    if lua_isnumber(L, -1) then
    begin
      index := lua_tointeger(L, -1);
      luaclass_new_class(L, addresslist.mem_rec_items[index]);
    end
    else
    begin
      s := Lua_ToString(L, -1);
      luaclass_new_class(L, addresslist.get_record_with_description(s));
    end;
    Result := 1;
  end;
end;

function addresslist_get_memory_record_by_description(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
  description: string;
  param_start, paramcount: integer;
begin
  Result := 0;
  addresslist := luaclass_get_class_object(L, @param_start, @paramcount);
  if paramcount >= 1 then
  begin
    description := Lua_ToString(L, param_start);
    luaclass_new_class(L, addresslist.get_record_with_description(description));
    Result := 1;
  end;
end;

function addresslist_get_memory_record_by_id(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
  id: integer;
begin
  Result := 0;
  addresslist := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    id := lua_tointeger(L, -1);
    luaclass_new_class(L, addresslist.get_record_with_id(id));
    Result := 1;
  end;
end;

function addresslist_create_memory_record(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
begin
  addresslist := luaclass_get_class_object(L);
  luaclass_new_class(L, addresslist.addaddress(rs_plugin_address, '0', [], 0, vt_dword));
  Result := 1;
end;

function addresslist_do_description_change(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TAddresslist(luaclass_get_class_object(L)).do_description_change;

end;

function addresslist_do_address_change(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TAddresslist(luaclass_get_class_object(L)).do_address_change;
end;

function addresslist_do_type_change(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TAddresslist(luaclass_get_class_object(L)).doTypeChange;
end;

function addresslist_disable_all_without_execute(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TAddresslist(luaclass_get_class_object(L)).disable_all_without_execute;
end;

function addresslist_rebuild_description_cache(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TAddresslist(luaclass_get_class_object(L)).rebuild_description_cache;
end;

function addresslist_do_value_change(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TAddresslist(luaclass_get_class_object(L)).do_value_change;
end;

function addresslist_get_selected_record(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
begin
  addresslist := luaclass_get_class_object(L);
  luaclass_new_class(L, addresslist.selected_record);
  Result := 1;
end;

function addresslist_set_selected_record(L: PLua_State): integer; cdecl;
var
  addresslist: TAddresslist;
  r: t_memory_record;
begin
  Result := 0;
  addresslist := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    r := lua_to_ce_user_data(L, -1);
    addresslist.selected_record := r;
  end;
end;

procedure addresslist_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCount', addresslist_get_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMemoryRecord',
    addresslist_get_memory_record);
  luaclass_add_class_function_to_table(L, metatable, userdata,
    'getMemoryRecordByDescription', addresslist_get_memory_record_by_description);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMemoryRecordByID',
    addresslist_get_memory_record_by_id);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'createMemoryRecord',
    addresslist_create_memory_record);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSelectedRecords',
    addresslist_get_selected_records);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'doDescriptionChange',
    addresslist_do_description_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'doAddressChange',
    addresslist_do_address_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'doTypeChange',
    addresslist_do_type_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'doValueChange',
    addresslist_do_value_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSelectedRecord',
    addresslist_get_selected_record);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setSelectedRecord',
    addresslist_set_selected_record);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'disableAllWithoutExecute',
    addresslist_disable_all_without_execute);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'rebuildDescriptionCache',
    addresslist_rebuild_description_cache);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', addresslist_get_count, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'SelectedRecord',
    addresslist_get_selected_record, addresslist_set_selected_record);
  luaclass_add_property_to_table(L, metatable, userdata, 'MemoryRecord',
    addresslist_get_memory_record, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'MemoryRecord',
    addresslist_get_memory_record, nil);
  luaclass_set_default_array_property(L, metatable, userdata, addresslist_get_memory_record, nil);
  luaclass_set_default_string_array_property(L, metatable, userdata,
    addresslist_get_memory_record_by_description, nil);

end;

procedure initialize_lua_addresslist;
begin
  Lua_register(lua_vm, 'addresslist_getCount', addresslist_get_count);
  Lua_register(lua_vm, 'addresslist_getMemoryRecord', addresslist_get_memory_record);
  Lua_register(lua_vm, 'addresslist_getMemoryRecordByDescription',
    addresslist_get_memory_record_by_description);
  Lua_register(lua_vm, 'addresslist_getMemoryRecordByID', addresslist_get_memory_record_by_id);
  Lua_register(lua_vm, 'addresslist_createMemoryRecord', addresslist_create_memory_record);
  Lua_register(lua_vm, 'addresslist_getSelectedRecords', addresslist_get_selected_records);

  Lua_register(lua_vm, 'addresslist_doDescriptionChange', addresslist_do_description_change);
  Lua_register(lua_vm, 'addresslist_doAddressChange', addresslist_do_address_change);
  Lua_register(lua_vm, 'addresslist_doTypeChange', addresslist_do_type_change);
  Lua_register(lua_vm, 'addresslist_doValueChange', addresslist_do_value_change);
  Lua_register(lua_vm, 'addresslist_getSelectedRecord', addresslist_get_selected_record);
  Lua_register(lua_vm, 'addresslist_setSelectedRecord', addresslist_set_selected_record);
end;

initialization
  luaclass_register(TAddresslist, addresslist_add_meta_data);

end.
