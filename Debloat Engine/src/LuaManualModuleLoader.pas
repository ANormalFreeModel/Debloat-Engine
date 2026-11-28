unit LuaManualModuleLoader;

{$mode delphi}

interface

{$IFDEF windows}
uses
  windows, Classes, SysUtils;

procedure initialize_lua_module_loader;
{$ENDIF}

implementation

{$IFDEF windows}
uses ManualModuleLoader, lua, lauxlib, lualib, LuaClass, LuaHandler, LuaObject, luafile;

function moduleloader_create_module_loader(L: PLua_State): integer; cdecl;
var
  ml: TModuleLoader;
  filename: string;
  execute_entry_point: boolean;
  paramlist: integer;
  i: integer;

  usetimeout: boolean=false;
  timeout: integer;

  paramoffset: integer;

  o: TObject;
  ms: tmemorystream absolute o;
begin
  result:=0;
  paramoffset:=0;
  if lua_gettop(L)>=1 then
  begin
    if lua_isstring(L,1) then
    begin
      filename:=Lua_ToString(L,1);
      try
        ml:=TModuleLoader.create(filename);
        ml.create_symbol_list_handler;
      except
        on e: exception do
        begin
          lua_pushnil(L);
          lua_pushstring(L,e.message);
          exit(2);
        end;
      end;
    end
    else
    if lua_isuserdata(L,1) then
    begin
      o:=lua_to_ce_user_data(L, 1);
      if o is t_luafile then
        o:=t_luafile(o).stream;

      if o is TMemoryStream then
      begin
        if lua_gettop(L)>=2 then
          filename:=Lua_ToString(L,2);

        ml:=TModuleLoader.create(ms, filename);
        ml.create_symbol_list_handler;
        paramoffset:=1;
      end;
    end;

    if lua_gettop(L)>=2+paramoffset then
      execute_entry_point:=lua_toboolean(L,2+paramoffset)
    else
      execute_entry_point:=true;

    if lua_gettop(L)>=3+paramoffset then
    begin
      if lua_isnil(L,3+paramoffset) then
        useTimeout:=false
      else
      begin
        useTimeout:=true;
        timeout:=lua_tointeger(L,3+paramoffset);
      end;
    end
    else
      useTimeout:=false;

    if execute_entry_point then
    begin
      lua_getglobal(L,'executeCodeEx');
      if not lua_isfunction(L,-1) then
      begin
        lua_pop(L,lua_gettop(L));
        lua_pushnil(L);
        lua_pushstring(L,'executeCodeEx invalid');
        exit(2);
      end;

      lua_pushinteger(L,0);
      if usetimeout then
        lua_pushinteger(L,timeout)
      else
        lua_pushnil(L);
      lua_pushinteger(L,ml.EntryPoint);

      lua_newtable(L);
      lua_pushstring(L, 'type');
      lua_pushinteger(L,0);
      lua_settable(L,-3);
      lua_pushstring(L, 'value');
      lua_pushinteger(L,ml.BaseAddress);
      lua_settable(L,-3);

      lua_newtable(L);
      lua_pushstring(L, 'type');
      lua_pushinteger(L,0);
      lua_settable(L,-3);
      lua_pushstring(L, 'value');
      lua_pushinteger(L,DLL_PROCESS_ATTACH);
      lua_settable(L,-3);

      lua_newtable(L);
      lua_pushstring(L, 'type');
      lua_pushinteger(L,0);
      lua_settable(L,-3);
      lua_pushstring(L, 'value');
      lua_pushinteger(L,0);
      lua_settable(L,-3);

      lua_pcall(L,6,1,0);
    end;

    luaclass_new_class(L,ml);
    result:=1;
  end;
end;

function moduleloader_get_exports(L: PLua_State): integer; cdecl;
var
  ml: TModuleLoader;
  i: integer;
begin
  ml:=luaclass_get_class_object(L);
  lua_newtable(L);
  for i:=0 to ml.Exporttable.Count-1 do
  begin
    lua_pushstring(L, ml.Exporttable[i]);
    lua_pushinteger(L, ptruint(ml.Exporttable.objects[i]));
    lua_settable(L,-3);
  end;
  result:=1;
end;

procedure moduleloader_add_metadata(L: PLua_state; metatable: integer; userdata: integer );
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'Exports', moduleloader_get_exports, nil);
end;

procedure initialize_lua_module_loader;
begin
  lua_register(lua_vm, 'loadModule', moduleloader_create_module_loader);

end;

initialization
  luaclass_register(TModuleLoader, moduleloader_add_metadata);
{$ENDIF}

end.
