unit LuaSymbolListHandler;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, LuaClass, SymbolListHandler;

procedure initialize_lua_symbol_list_handler;

procedure push_symbol(L: PLua_state; si: pce_symbol_info);

implementation

uses LuaHandler, LuaObject, symbolhandler, ProcessHandlerUnit, NewKernelHandler;

function get_main_symbol_list(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  luaclass_new_class(L, symhandler.get_main_symbol_list);
end;

function enum_registered_symbol_lists(L: Plua_State): integer; cdecl;
var
  list: TList;
  i: integer;
begin
  Result := 1;
  list := TList.Create;
  symhandler.get_symbol_lists(list);
  lua_createtable(L, list.Count, 0);

  for i := 0 to list.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    luaclass_new_class(L, list[i]);
    lua_settable(L, -3);
  end;
  exit(1);
end;

function create_symbol_list(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  sname: string;
  address: qword;
begin
  Result := 1;
  sl := t_symbol_list_handler.Create;
  luaclass_new_class(L, sl);
  if lua_gettop(L) >= 1 then
  begin

    if lua_istable(L, 1) then
    begin
      lua_pushnil(L);
      while lua_next(L, 1) <> 0 do
      begin
        sl.AddSymbol('', Lua_ToString(L, -2), lua_tointeger(L, -1), 1);

        lua_pop(L, 1);
      end;

      if lua_gettop(L) >= 2 then
      begin
        sl.Name := Lua_ToString(L, 2);
        symhandler.add_symbol_list(sl);
      end;
    end
    else
    if lua_isstring(L, 1) then
    begin
      sl.Name := Lua_ToString(L, 1);
      sl.unregister_list;
      symhandler.add_symbol_list(sl);
    end;
  end;
end;

function symbol_list_clear(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
begin
  sl := luaclass_get_class_object(L);
  sl.Clear;
  Result := 0;
end;

function symbol_list_register(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
begin
  sl := luaclass_get_class_object(L);
  symhandler.add_symbol_list(sl);
  Result := 0;
end;

function symbol_list_unregister(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
begin
  sl := luaclass_get_class_object(L);
  symhandler.remove_symbol_list(sl);
  Result := 0;
end;

function symbol_list_get_module_list(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  list: t_extra_module_info_list;
  i: integer;
begin
  sl := luaclass_get_class_object(L);
  sl.get_module_list(list);

  lua_createtable(L, length(list), 0);
  for i := 0 to length(list) - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_createtable(L, 0, 5);

    lua_pushstring(L, 'modulename');
    lua_pushstring(L, PChar(list[i].modulename));
    lua_settable(L, -3);

    lua_pushstring(L, 'modulepath');
    lua_pushstring(L, PChar(list[i].modulepath));
    lua_settable(L, -3);

    lua_pushstring(L, 'baseaddress');
    lua_pushinteger(L, list[i].baseaddress);
    lua_settable(L, -3);

    lua_pushstring(L, 'modulesize');
    lua_pushinteger(L, list[i].modulesize);
    lua_settable(L, -3);

    lua_pushstring(L, 'is64bitmodule');
    lua_pushboolean(L, list[i].is64bitmodule);
    lua_settable(L, -3);

    lua_settable(L, -3);
  end;

  Result := 1;
end;

function symbol_list_get_symbol_list(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  list: TStringList;
  i: integer;
begin
  sl := luaclass_get_class_object(L);

  list := TStringList.Create;
  sl.get_symbol_list(list);

  lua_createtable(L, 0, list.Count);
  for i := 0 to list.Count - 1 do
  begin
    lua_pushstring(L, PChar(list[i]));
    lua_pushinteger(L, ptruint(list.Objects[i]));
    lua_settable(L, -3);
  end;

  Result := 1;

  list.Free;
end;

procedure push_symbol(L: PLua_state; si: pce_symbol_info);
var
  tableindex: integer;
begin
  lua_newtable(L);
  tableindex := lua_gettop(L);

  lua_pushstring(L, 'modulename');
  lua_pushstring(L, si.module);
  lua_settable(L, tableindex);

  lua_pushstring(L, 'searchkey');
  lua_pushstring(L, si.originalstring);
  lua_settable(L, tableindex);

  lua_pushstring(L, 'address');
  lua_pushinteger(L, si.address);
  lua_settable(L, tableindex);

  lua_pushstring(L, 'symbolsize');
  lua_pushinteger(L, si.size);
  lua_settable(L, tableindex);
end;

function symbol_list_get_symbol_from_address(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  si: pce_symbol_info;
begin
  Result := 0;
  sl := luaclass_get_class_object(L);

  si := sl.FindAddress(lua_tointeger(L, 1));
  if si <> nil then
  begin
    push_symbol(L, si);
    Result := 1;
  end;
end;

function symbol_list_get_symbol_from_string(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  si: pce_symbol_info;
begin
  Result := 0;
  sl := luaclass_get_class_object(L);

  si := sl.FindSymbol(lua_tostring(L, 1));
  if si <> nil then
  begin
    push_symbol(L, si);
    Result := 1;
  end;
end;

function symbol_list_delete_module(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  s: string;
begin
  Result := 0;
  sl := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    if lua_isnumber(L, 1) then
      sl.delete_module(qword(lua_tointeger(L, 1)))
    else
    begin
      s := Lua_ToString(L, 1);
      sl.delete_module(s);
    end;
  end;
end;

function symbol_list_add_module(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  modulename: string;
  modulepath: string;
  base: ptruint;
  size: integer;
  is64bit: boolean;
begin
  Result := 0;
  sl := luaclass_get_class_object(L);

  if lua_gettop(L) >= 4 then
  begin
    modulename := Lua_ToString(L, 1);
    modulepath := Lua_ToString(L, 2);
    base := lua_tointeger(L, 3);
    size := lua_tointeger(L, 4);
    if lua_gettop(L) >= 5 then
      is64bit := lua_toboolean(L, 5)
    else
      is64bit := processhandler.is64bit;

    sl.AddModule(modulename, modulepath, base, size, is64bit);
  end;
end;

function symbol_list_add_symbol(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  si: pce_symbol_info;

  modulename: string;
  searchkey: string;
  address: qword;
  size: integer;
  skip_address_to_symbol: boolean;

  esd: t_extra_symbol_data;
  returntype: string;
  parameters: string;
begin
  Result := 0;
  sl := luaclass_get_class_object(L);
  esd := nil;

  if lua_gettop(L) >= 4 then
  begin
    modulename := lua_tostring(L, 1);
    searchkey := lua_tostring(L, 2);
    address := lua_tointeger(L, 3);
    size := lua_tointeger(L, 4);

    if lua_gettop(L) >= 5 then
      skip_address_to_symbol := lua_toboolean(L, 5)
    else
      skip_address_to_symbol := False;

    if lua_gettop(L) >= 6 then
    begin
      if lua_istable(L, 6) then
      begin
        lua_pushstring(L, 'returntype');
        lua_gettable(L, 6);

        returntype := Lua_ToString(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'parameters');
        lua_gettable(L, 6);

        parameters := Lua_ToString(L, -1);
        lua_pop(L, 1);

        if (returntype <> '') or (parameters <> '') then
        begin
          esd := t_extra_symbol_data.Create;
          esd.return := returntype;
          esd.simpleparameters := parameters;

          esd.filledin := True;

          sl.add_extra_symbol_data(esd);
        end;

      end;

    end
    else
      parameters := '';

    si := sl.AddSymbol(modulename, searchkey, address, size, skip_address_to_symbol, esd, True);

    if esd <> nil then
      esd.Free;

    if si = nil then
    begin

      exit(0);
    end;

    push_symbol(L, si);
    Result := 1;
  end;
end;

function symbol_list_delete_symbol(L: Plua_State): integer; cdecl;
var
  sl: t_symbol_list_handler;
  si: pce_symbol_info;
begin
  Result := 0;
  sl := luaclass_get_class_object(L);

  if lua_type(L, 1) = LUA_TNUMBER then
  begin
    si := sl.FindAddress(lua_tointeger(L, 1));
    if si <> nil then
    begin
      if si.extra <> nil then
      begin
        sl.remove_extra_symbol_data(si.extra);
        si.extra.Free;
      end;

      sl.delete_symbol(lua_tointeger(L, 1));
    end;
  end
  else
  begin
    si := sl.FindSymbol(lua_tostring(L, 1));
    if si <> nil then
    begin
      if si.extra <> nil then
      begin
        sl.remove_extra_symbol_data(si.extra);
        si.extra.Free;
      end;

      sl.delete_symbol(lua_tostring(L, 1));
    end;

  end;
end;

procedure symbol_list_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', symbol_list_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSymbolFromAddress',
    symbol_list_get_symbol_from_address);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSymbolFromString',
    symbol_list_get_symbol_from_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addSymbol',
    symbol_list_add_symbol);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteSymbol',
    symbol_list_delete_symbol);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addModule',
    symbol_list_add_module);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteModule',
    symbol_list_delete_module);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'register', symbol_list_register);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'unregister',
    symbol_list_unregister);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getModuleList',
    symbol_list_get_module_list);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSymbolList',
    symbol_list_get_symbol_list);
end;

procedure initialize_lua_symbol_list_handler;
begin
  lua_register(lua_vm, 'createSymbolList', create_symbol_list);
  lua_register(lua_vm, 'getMainSymbolList', get_main_symbol_list);
  lua_register(lua_vm, 'enumRegisteredSymbolLists', enum_registered_symbol_lists);
end;

initialization
  luaclass_register(t_symbol_list_handler, symbol_list_add_meta_data);

end.
