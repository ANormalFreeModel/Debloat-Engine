unit LuaDotNetPipe;

{$mode delphi}

interface

uses
  Classes, SysUtils;

procedure initialize_lua_dot_net_pipe;

implementation

uses luahandler, lua, lauxlib, lualib, luaclass, LuaObject, symbolhandler, dotnetpipe, Maps;

function dotnetpipe_enum_domains(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  domains: t_dot_net_domain_array;
  i: integer;
  arraytable: integer;
begin
  dnp := luaclass_get_class_object(L);

  setlength(domains, 0);
  dnp.enum_domains(domains);
  lua_createtable(L, length(domains), 0);

  for i := 0 to length(domains) - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_createtable(L, 0, 2);

    lua_pushstring(L, 'DomainHandle');
    lua_pushinteger(L, domains[i].h_domain);
    lua_settable(L, -3);

    lua_pushstring(L, 'Name');
    lua_pushstring(L, domains[i].Name);
    lua_settable(L, -3);

    lua_settable(L, -3);
  end;

  Result := 1;

end;

function dotnetpipe_enum_module_list(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  domain: uint64;
  modules: t_dot_net_module_array;
  i: integer;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    domain := lua_tointeger(L, 1);

    setlength(modules, 0);
    dnp.enum_module_list(domain, modules);

    lua_createtable(L, length(modules), 0);

    for i := 0 to length(modules) - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_createtable(L, 0, 3);

      lua_pushstring(L, 'ModuleHandle');
      lua_pushinteger(L, modules[i].hModule);
      lua_settable(L, -3);

      lua_pushstring(L, 'BaseAddress');
      lua_pushinteger(L, modules[i].baseaddress);
      lua_settable(L, -3);

      lua_pushstring(L, 'Name');
      lua_pushstring(L, modules[i].Name);
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;

    Result := 1;
  end;
end;

function dotnetpipe_enum_type_defs(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  modulehandle: uint64;
  type_defs: t_dot_net_type_def_array;
  i: integer;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    modulehandle := lua_tointeger(L, 1);

    setlength(type_defs, 0);
    dnp.enum_type_defs(modulehandle, type_defs);

    lua_createtable(L, length(type_defs), 0);

    for i := 0 to length(type_defs) - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_createtable(L, 0, 4);

      lua_pushstring(L, 'TypeDefToken');
      lua_pushinteger(L, type_defs[i].token);
      lua_settable(L, -3);

      lua_pushstring(L, 'Name');
      lua_pushstring(L, type_defs[i].Name);
      lua_settable(L, -3);

      lua_pushstring(L, 'Flags');
      lua_pushinteger(L, type_defs[i].flags);
      lua_settable(L, -3);

      lua_pushstring(L, 'Extends');
      lua_pushinteger(L, type_defs[i].extends);
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;

    Result := 1;
  end;
end;

function dotnetpipe_get_type_def_methods(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  modulehandle: uint64;
  typedeftoken: uint64;
  methods: t_dot_net_method_array;
  i, j: integer;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    modulehandle := lua_tointeger(L, 1);
    typedeftoken := lua_tointeger(L, 2);

    lua_pop(L, lua_gettop(L));

    setlength(methods, 0);

    dnp.get_type_def_methods(modulehandle, typedeftoken, methods);
    lua_createtable(L, length(methods), 0);

    for i := 0 to length(methods) - 1 do
    begin

      lua_pushinteger(L, i + 1);
      lua_createtable(L, 0, 7);

      lua_pushstring(L, 'MethodToken');
      lua_pushinteger(L, methods[i].token);
      lua_settable(L, -3);

      lua_pushstring(L, 'Name');
      lua_pushstring(L, methods[i].Name);
      lua_settable(L, -3);

      lua_pushstring(L, 'Attributes');
      lua_pushinteger(L, methods[i].Attributes);
      lua_settable(L, -3);

      lua_pushstring(L, 'ImplementationFlags');
      lua_pushinteger(L, methods[i].implflags);
      lua_settable(L, -3);

      lua_pushstring(L, 'ILCode');
      lua_pushinteger(L, methods[i].ilc_ode);
      lua_settable(L, -3);

      lua_pushstring(L, 'NativeCode');
      lua_pushinteger(L, methods[i].native_code);
      lua_settable(L, -3);

      lua_pushstring(L, 'SecondaryNativeCode');
      lua_createtable(L, length(methods[i].secondary_native_code), 0);

      for j := 0 to length(methods[i].secondary_native_code) - 1 do
      begin
        lua_pushinteger(L, j + 1);
        lua_pushinteger(L, methods[i].secondary_native_code[j].address);
        lua_settable(L, -3);
      end;
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;

    Result := 1;
  end;
end;

function dotnetpipe_get_method_parameters(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  modulehandle: uint64;
  methoddef: dword;
  method_parameters: t_dot_net_method_parameters;
  i: integer;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    modulehandle := lua_tointeger(L, 1);
    methoddef := lua_tointeger(L, 2);
    dnp.get_method_parameters(modulehandle, methoddef, method_parameters);

    lua_createtable(L, length(method_parameters), 0);
    for i := 0 to length(method_parameters) - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_createtable(L, 0, 2);

      lua_pushString(L, 'Name');
      lua_pushString(L, method_parameters[i].Name);
      lua_settable(L, -3);

      lua_pushString(L, 'CType');
      lua_pushinteger(L, method_parameters[i].ctype);
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;

    Result := 1;
  end;
end;

function dotnetpipe_get_type_def_parent(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  module: QWORD;
  typedef: dword;
  tdpi: t_type_def_info;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    module := lua_tointeger(L, 1);
    typedef := lua_tointeger(L, 2);
    dnp.get_type_def_parent(module, typedef, tdpi);
    if tdpi.module = 0 then exit(0);

    lua_pop(L, lua_gettop(L));

    lua_createtable(L, 0, 2);
    lua_pushstring(L, 'ModuleHandle');
    lua_pushinteger(L, tdpi.module);
    lua_settable(L, -3);

    lua_pushstring(L, 'TypedefToken');
    lua_pushinteger(L, tdpi.token);
    lua_settable(L, -3);
    exit(1);
  end;

end;

function dotnetpipe_get_type_def_data(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  module: QWORD;
  typedef: dword;
  typedata: TTypeData;
  i: integer;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    module := lua_tointeger(L, 1);
    typedef := lua_tointeger(L, 2);

    FillByte(typedata, sizeof(typedata), 0);

    dnp.get_type_def_data(module, typedef, typedata);

    if typedata.ClassName = '' then exit(0);

    lua_createtable(L, 0, 7);
    lua_pushstring(L, 'ObjectType');
    lua_pushinteger(L, typedata.ObjectType);
    lua_settable(L, -3);

    lua_pushstring(L, 'ElementType');
    lua_pushinteger(L, typedata.ElementType);
    lua_settable(L, -3);

    lua_pushstring(L, 'CountOffset');
    lua_pushinteger(L, typedata.CountOffset);
    lua_settable(L, -3);

    lua_pushstring(L, 'ElementSize');
    lua_pushinteger(L, typedata.ElementSize);
    lua_settable(L, -3);

    lua_pushstring(L, 'FirstElementOffset');
    lua_pushinteger(L, typedata.FirstElementOffset);
    lua_settable(L, -3);

    lua_pushstring(L, 'ClassName');
    lua_pushstring(L, typedata.ClassName);
    lua_settable(L, -3);

    lua_pushstring(L, 'Fields');
    lua_createtable(L, length(typedata.fields), 0);
    for i := 0 to length(typedata.Fields) - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_createtable(L, 0, 7);

      lua_pushstring(L, 'Token');
      lua_pushinteger(L, typedata.fields[i].Token);
      lua_settable(L, -3);

      lua_pushstring(L, 'Offset');
      lua_pushinteger(L, typedata.fields[i].offset);
      lua_settable(L, -3);

      lua_pushstring(L, 'FieldType');
      lua_pushinteger(L, typedata.fields[i].fieldtype);
      lua_settable(L, -3);

      lua_pushstring(L, 'Name');
      lua_pushstring(L, typedata.fields[i].Name);
      lua_settable(L, -3);

      lua_pushstring(L, 'FieldTypeClassName');
      lua_pushstring(L, typedata.fields[i].field_type_class_name);
      lua_settable(L, -3);

      lua_pushstring(L, 'IsStatic');
      lua_pushboolean(L, typedata.fields[i].IsStatic);
      lua_settable(L, -3);

      lua_pushstring(L, 'Attribs');
      lua_pushinteger(L, typedata.fields[i].attribs);
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;
    lua_settable(L, -3);

    Result := 1;

  end;
end;

function dotnetpipe_get_address_data(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  address: uint64;
  addressData: t_address_data;
  i: integer;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    address := lua_tointeger(L, 1);

    FillByte(addressData, sizeof(addressData), 0);
    dnp.get_address_data(address, addressData);

    if addressdata.startaddress = 0 then exit(0);

    lua_createtable(L, 0, 8);
    lua_pushstring(L, 'StartAddress');
    lua_pushinteger(L, addressData.startaddress);
    lua_settable(L, -3);

    lua_pushstring(L, 'ObjectType');
    lua_pushinteger(L, addressData.typedata.ObjectType);
    lua_settable(L, -3);

    lua_pushstring(L, 'ElementType');
    lua_pushinteger(L, addressData.typedata.ElementType);
    lua_settable(L, -3);

    lua_pushstring(L, 'CountOffset');
    lua_pushinteger(L, addressData.typedata.CountOffset);
    lua_settable(L, -3);

    lua_pushstring(L, 'ElementSize');
    lua_pushinteger(L, addressData.typedata.ElementSize);
    lua_settable(L, -3);

    lua_pushstring(L, 'FirstElementOffset');
    lua_pushinteger(L, addressData.typedata.FirstElementOffset);
    lua_settable(L, -3);

    lua_pushstring(L, 'ClassName');
    lua_pushstring(L, addressData.typedata.ClassName);
    lua_settable(L, -3);

    lua_pushstring(L, 'Fields');
    lua_createtable(L, length(addressData.typedata.fields), 0);
    for i := 0 to length(addressData.typedata.Fields) - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_createtable(L, 0, 4);

      lua_pushstring(L, 'Token');
      lua_pushinteger(L, addressData.typedata.fields[i].token);
      lua_settable(L, -3);

      lua_pushstring(L, 'Offset');
      lua_pushinteger(L, addressData.typedata.fields[i].offset);
      lua_settable(L, -3);

      lua_pushstring(L, 'FieldType');
      lua_pushinteger(L, addressData.typedata.fields[i].fieldtype);
      lua_settable(L, -3);

      lua_pushstring(L, 'Name');
      lua_pushstring(L, addressData.typedata.fields[i].Name);
      lua_settable(L, -3);

      lua_pushstring(L, 'FieldTypeClassName');
      lua_pushstring(L, addressData.typedata.fields[i].field_type_class_name);
      lua_settable(L, -3);

      lua_pushstring(L, 'IsStatic');
      lua_pushboolean(L, addressData.typedata.fields[i].IsStatic);
      lua_settable(L, -3);

      lua_settable(L, -3);
    end;
    lua_settable(L, -3);

    Result := 1;
  end;
end;

function dotnetpipe_enum_all_objects_of_type(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  module: QWORD;
  typedef: dword;
  list: TList;
  i: integer;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    module := lua_tointeger(L, 1);
    typedef := lua_tointeger(L, 2);

    list := TList.Create;
    dnp.enum_all_objects_of_type(module, typedef, list);

    lua_createtable(L, list.Count, 0);
    for i := 0 to list.Count - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_pushinteger(L, qword(list[i]));
      lua_settable(L, -3);
    end;

    list.Free;

    Result := 1;
  end;
end;

function dotnetpipe_enum_all_objects(L: PLua_state): integer; cdecl;
var
  dnp: t_dot_net_pipe;
  address: uint64;
  addressData: t_address_data;
  i: integer;

  map: tdotnet_object_list;
  mi: TMapIterator = nil;

  dno: p_dot_net_object;
begin
  Result := 0;
  dnp := luaclass_get_class_object(L);

  map := dnp.enum_all_objects;
  mi := TMapIterator.Create(map);
  try
    lua_createtable(L, map.Count, 0);

    i := 1;
    mi.First;
    while not mi.EOM do
    begin
      dno := mi.DataPtr;

      lua_pushinteger(L, i);
      lua_createtable(L, 4, 0);

      lua_pushstring(L, 'StartAddress');
      lua_pushinteger(L, dno^.startaddress);
      lua_settable(L, -3);

      lua_pushstring(L, 'Size');
      lua_pushinteger(L, dno^.size);
      lua_settable(L, -3);

      lua_pushstring(L, 'TypeID');
      lua_createtable(L, 0, 2);

      lua_pushstring(L, 'token1');
      lua_pushinteger(L, dno^.typeid.token1);
      lua_settable(L, -3);

      lua_pushstring(L, 'token2');
      lua_pushinteger(L, dno^.typeid.token2);
      lua_settable(L, -3);

      lua_settable(L, -3);

      lua_pushstring(L, 'ClassName');
      lua_pushstring(L, dno^.ClassName);
      lua_settable(L, -3);

      lua_settable(L, -3);

      mi.Next;
      Inc(i);
    end;

    Result := 1;
  finally
    mi.Free;
    dnp.free_net_object_list(map);
  end;

end;

function lua_get_dot_net_data_collector(L: PLua_state): integer; cdecl;
begin
  luaclass_new_class(L, symhandler.get_dot_net_data_collector);
  Result := 1;
end;

procedure dotnetpipe_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumDomains',
    dotnetpipe_enum_domains);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumModuleList',
    dotnetpipe_enum_module_list);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumTypeDefs',
    dotnetpipe_enum_type_defs);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTypeDefMethods',
    dotnetpipe_get_type_def_methods);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTypeDefData',
    dotnetpipe_get_type_def_data);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTypeDefParent',
    dotnetpipe_get_type_def_parent);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMethodParameters',
    dotnetpipe_get_method_parameters);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAddressData',
    dotnetpipe_get_address_data);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumAllObjects',
    dotnetpipe_enum_all_objects);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumAllObjectsOfType',
    dotnetpipe_enum_all_objects_of_type);

end;

procedure initialize_lua_dot_net_pipe;
begin
  lua_register(lua_vm, 'getDotNetDataCollector', lua_get_dot_net_data_collector);
end;

initialization
  luaclass_register(t_dot_net_pipe, dotnetpipe_add_meta_data);

end.
