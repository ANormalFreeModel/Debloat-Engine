unit LuaStructure;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, LuaCaller, symbolhandler,
  cefuncproc, newkernelhandler, Dialogs, LuaClass, LuaClassArray, commonTypeDefs;

procedure initialize_lua_structure;

procedure structure_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
procedure structure_element_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses StructuresFrm2, LuaObject, DotNetPipe, symbolhandlerstructs;

resourcestring
  rs_invalid_index = 'Invalid index';

function get_structure_count(L: PLua_State): integer; cdecl;
begin
  Result := 1;
  lua_pushinteger(L, dissected_structs.Count);
end;

function get_structure(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  i: integer;
  userdata, metatable: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    i := lua_tointeger(L, 1);
    lua_pop(L, parameters);

    if (i < 0) or (i >= dissected_structs.Count) then
    begin
      lua_pushnil(L);
      lua_pushstring(L, rs_invalid_index);
      exit(2);
    end;

    luaclass_new_class(L, dissected_structs[i]);

    Result := 1;
  end else
    lua_pop(L, parameters);
end;

function structure_get_name(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  struct := luaclass_get_class_object(L);
  lua_pushstring(L, struct.Name);
  Result := 1;
end;

function structure_set_name(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  Result := 0;

  struct := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    struct.Name := Lua_ToString(L, 1);
end;

function structure_get_size(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  struct := luaclass_get_class_object(L);
  lua_pushinteger(L, struct.structuresize);
  Result := 1;
end;

function structure_get_element_count(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  struct := luaclass_get_class_object(L);
  lua_pushinteger(L, struct.Count);
  Result := 1;
end;

function structure_get_element(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  struct: t_dissected_struct;
  index: integer;
begin
  Result := 0;
  struct := luaclass_get_class_object(L);

  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    index := lua_tointeger(L, 1);
    if (index >= 0) and (index < struct.Count) then
    begin
      luaclass_new_class(L, struct.element[index]);
      Result := 1;
    end;
  end;
end;

function structure_get_element_by_offset(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  struct: t_dissected_struct;
  offset: integer;
begin
  Result := 0;
  struct := luaclass_get_class_object(L);

  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    offset := lua_tointeger(L, 1);
    luaclass_new_class(L, struct.element[struct.get_index_of_offset(offset)]);
    Result := 1;
  end else
    lua_pop(L, parameters);
end;

function structure_add_element(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  struct: t_dissected_struct;
begin
  Result := 0;
  parameters := lua_gettop(L);

  struct := luaclass_get_class_object(L);

  luaclass_new_class(L, struct.addElement);
  Result := 1;
end;

function structure_fill_from_dot_net_address(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  struct: t_dissected_struct;
  address: ptruint;
  changename: boolean;

  al: t_address_data;
begin
  struct := luaclass_get_class_object(L);
  Result := 0;
  parameters := lua_gettop(L);

  changename := False;
  if parameters >= 1 then
  begin
    if lua_isnumber(L, 1) then
      address := lua_tointeger(L, 1)
    else
      address := symhandler.get_address_from_name_l(lua_tostring(L, 1));

    if (parameters >= 2) then
      changename := lua_toboolean(L, 2);

    if symhandler.get_layout_from_address(address, al) then
    begin
      struct.fill_from_dot_net_address_data(al);

      if changename then
        struct.setName(al.typedata.ClassName);
    end;

  end;
end;

function structure_auto_guess(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  struct: t_dissected_struct;
  base: ptruint;
  offset: integer;
  size: integer;
begin

  struct := luaclass_get_class_object(L);

  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 3 then
  begin
    if lua_isstring(L, 1) then
      base := symhandler.get_address_from_name_l(lua_tostring(L, 1))
    else
      base := lua_tointeger(L, 1);

    offset := lua_tointeger(L, 2);
    size := lua_tointeger(L, 3);
    struct.auto_guess_struct(base, offset, size);
    Result := 0;
  end;
end;

function structure_begin_update(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  Result := 0;
  struct := luaclass_get_class_object(L);

  struct.beginUpdate;
end;

function structure_end_update(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  Result := 0;
  struct := luaclass_get_class_object(L);

  struct.endUpdate;
end;

function structure_add_to_global_structure_list(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  Result := 0;
  struct := luaclass_get_class_object(L);

  struct.add_to_global_struct_list;
end;

function structure_remove_from_global_structure_list(L: PLua_State): integer; cdecl;
var
  struct: t_dissected_struct;
begin
  Result := 0;
  struct := luaclass_get_class_object(L);

  struct.remove_from_global_struct_list;
end;

procedure structure_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
var
  i: integer;
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setName', structure_set_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getName', structure_get_name);

  luaclass_add_property_to_table(L, metatable, userdata, 'Name', structure_get_name,
    structure_set_name);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSize', structure_get_size);
  luaclass_add_property_to_table(L, metatable, userdata, 'Size', structure_get_size, nil);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getElementCount',
    structure_get_element_count);
  luaclass_add_property_to_table(L, metatable, userdata, 'Count',
    structure_get_element_count, nil);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getElement',
    structure_get_element);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Element', structure_get_element);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getElementByOffset',
    structure_get_element_by_offset);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addElement',
    structure_add_element);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'autoGuess', structure_auto_guess);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'fillFromDotNetAddress',
    structure_fill_from_dot_net_address);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginUpdate',
    structure_begin_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endUpdate', structure_end_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addToGlobalStructureList',
    structure_add_to_global_structure_list);
  luaclass_add_class_function_to_table(L, metatable, userdata,
    'removeFromGlobalStructureList', structure_remove_from_global_structure_list);

  luaclass_set_default_array_property(L, metatable, userdata, structure_get_element, nil);
end;

function create_structure_from_name(L: PLua_State): integer; cdecl;
var
  Name: string;
  i: integer;
  el: TStringList;
  e: tdb_element_info;
  struct: t_dissected_struct;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    Name := Lua_ToString(L, 1);

    el := TStringList.Create;
    try
      symhandler.get_structure_elements_from_name(Name, el);
      if el.Count > 0 then
      begin
        struct := t_dissected_struct.Create(Name);

        for i := 0 to el.Count - 1 do
        begin
          e := tdb_element_info(el.Objects[i]);

          struct.addElement(el[i], e.offset, e.vartype);

          e.Free;
        end;

        luaclass_new_class(L, struct, structure_add_meta_data);
        Result := 1;
      end;
    finally
      el.Free;
    end;
  end;
end;

function createStructure(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  Name: string;
  struct: t_dissected_struct;

  metatable: integer;
  m: tmethod;
  i: integer;
  userdata: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    Name := Lua_ToString(L, -parameters);
    lua_pop(L, parameters);

    struct := t_dissected_struct.Create(Name);
    luaclass_new_class(L, struct, structure_add_meta_data);
    Result := 1;
  end else
    lua_pop(L, parameters);
end;

function structure_element_get_owner_structure(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  se := luaclass_get_class_object(L);
  luaclass_new_class(L, se.parent, structure_add_meta_data);
  Result := 1;
end;

function structure_element_get_offset(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  se := luaclass_get_class_object(L);
  lua_pushinteger(L, se.Offset);
  Result := 1;
end;

function structure_element_set_offset(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
  offset: integer;
begin
  Result := 0;
  se := luaclass_get_class_object(L);

  offset := Lua_Tointeger(L, 1);
  se.offset := offset;
end;

function structure_element_get_value(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
  address: ptruint;
begin
  se := luaclass_get_class_object(L);

  address := lua_toaddress(L, 1);

  lua_pushstring(L, se.getValue(address));
  Result := 1;
end;

function structure_element_set_value(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
  address: ptruint;
  Value: string;
begin
  se := luaclass_get_class_object(L);

  address := lua_toaddress(L, 1);
  Value := Lua_ToString(L, 2);

  se.setValue(address, Value);
  Result := 1;
end;

function structure_element_get_value_from_base(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
  baseaddress: ptruint;
begin
  se := luaclass_get_class_object(L);

  baseaddress := lua_toaddress(L, 1);

  lua_pushstring(L, se.get_value_from_base(baseaddress));
  Result := 1;
end;

function structure_element_set_value_from_base(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
  baseaddress: ptruint;
  Value: string;
begin
  se := luaclass_get_class_object(L);

  baseaddress := lua_toaddress(L, 1);
  Value := Lua_ToString(L, 2);

  se.set_value_from_base(baseaddress, Value);
  Result := 1;
end;

function structure_element_get_name(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  se := luaclass_get_class_object(L);
  lua_pushstring(L, se.Name);
  Result := 1;
end;

function structure_element_set_name(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
  Name: string;
begin
  Result := 0;
  se := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    Name := Lua_ToString(L, 1);
    se.Name := Name;
  end;
end;

function structure_element_get_vartype(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  se := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(se.Vartype));
  Result := 1;
end;

function structure_element_set_vartype(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
  Vartype: integer;
begin
  Result := 0;
  se := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Vartype := lua_tointeger(L, 1);
    se.Vartype := t_variable_type(Vartype);
  end;
end;

function structure_element_get_child_struct(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  se := luaclass_get_class_object(L);
  luaclass_new_class(L, se.child_struct, structure_add_meta_data);
  Result := 1;
end;

function structure_element_set_child_struct(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  se: t_structelement;
  o: TObject;
  child_struct: t_dissected_struct;
begin
  Result := 0;
  se := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    if lua_isnil(L, 1) then
      child_struct := nil
    else
    begin
      o := lua_to_ce_user_data(L, 1);
      if o is t_dissected_struct then
        child_struct := t_dissected_struct(o)
      else
        raise e_structure_exception.Create('Invalid child structure object:' + o.ClassName);
    end;

    se.child_struct := child_struct;
  end;
end;

function structure_element_get_child_struct_start(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  se := luaclass_get_class_object(L);
  lua_pushinteger(L, se.child_struct_start);
  Result := 1;
end;

function structure_element_set_child_struct_start(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  Result := 0;
  se := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    se.child_struct_start := lua_tointeger(L, 1);
end;

function structure_element_get_byte_size(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  se := luaclass_get_class_object(L);
  lua_pushinteger(L, se.Bytesize);
  Result := 1;
end;

function structure_element_set_byte_size(L: PLua_State): integer; cdecl;
var
  se: t_structelement;
begin
  Result := 0;
  se := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    se.bytesize := lua_tointeger(L, 1);
end;

procedure structure_element_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOwnerStructure',
    structure_element_get_owner_structure);
  luaclass_add_property_to_table(L, metatable, userdata, 'Owner',
    structure_element_get_owner_structure, nil);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOffset',
    structure_element_get_offset);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOffset',
    structure_element_set_offset);
  luaclass_add_property_to_table(L, metatable, userdata, 'Offset',
    structure_element_get_offset, structure_element_set_offset);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getName',
    structure_element_get_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setName',
    structure_element_set_name);
  luaclass_add_property_to_table(L, metatable, userdata, 'Name',
    structure_element_get_name, structure_element_set_name);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getValue',
    structure_element_get_value);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setValue',
    structure_element_set_value);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getValueFromBase',
    structure_element_get_value_from_base);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setValueFromBase',
    structure_element_set_value_from_base);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getVartype',
    structure_element_get_vartype);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setVartype',
    structure_element_set_vartype);
  luaclass_add_property_to_table(L, metatable, userdata, 'Vartype',
    structure_element_get_vartype, structure_element_set_vartype);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getChildStruct',
    structure_element_get_child_struct);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setChildStruct',
    structure_element_set_child_struct);
  luaclass_add_property_to_table(L, metatable, userdata, 'ChildStruct',
    structure_element_get_child_struct, structure_element_set_child_struct);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getChildStructStart',
    structure_element_get_child_struct_start);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setChildStructStart',
    structure_element_set_child_struct_start);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBytesize',
    structure_element_get_byte_size);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setBytesize',
    structure_element_set_byte_size);

end;

procedure initialize_lua_structure;
begin
  lua_register(lua_vm, 'getStructureCount', get_structure_count);
  lua_register(lua_vm, 'getStructure', get_structure);

  lua_register(lua_vm, 'createStructure', createStructure);
  lua_register(lua_vm, 'createStructureFromName', create_structure_from_name);

  lua_register(lua_vm, 'structure_getName', structure_get_name);
  lua_register(lua_vm, 'structure_setName', structure_set_name);
  lua_register(lua_vm, 'structure_getSize', structure_get_size);
  lua_register(lua_vm, 'structure_getElementCount', structure_get_element_count);
  lua_register(lua_vm, 'structure_getElement', structure_get_element);
  lua_register(lua_vm, 'structure_getElementByOffset', structure_get_element_by_offset);
  lua_register(lua_vm, 'structure_addElement', structure_add_element);
  lua_register(lua_vm, 'structure_autoGuess', structure_auto_guess);
  lua_register(lua_vm, 'structure_beginUpdate', structure_begin_update);
  lua_register(lua_vm, 'structure_endUpdate', structure_end_update);

  lua_register(lua_vm, 'structure_addToGlobalStructureList',
    structure_add_to_global_structure_list);
  lua_register(lua_vm, 'structure_removeFromGlobalStructureList',
    structure_remove_from_global_structure_list);

  lua_register(lua_vm, 'structureElement_getOwnerStructure',
    structure_element_get_owner_structure);
  lua_register(lua_vm, 'structureElement_getOffset', structure_element_get_offset);
  lua_register(lua_vm, 'structureElement_setOffset', structure_element_set_offset);
  lua_register(lua_vm, 'structureElement_getName', structure_element_get_name);
  lua_register(lua_vm, 'structureElement_setName', structure_element_set_name);
  lua_register(lua_vm, 'structureElement_getVartype', structure_element_get_vartype);
  lua_register(lua_vm, 'structureElement_setVartype', structure_element_set_vartype);
  lua_register(lua_vm, 'structureElement_getChildStruct', structure_element_get_child_struct);
  lua_register(lua_vm, 'structureElement_setChildStruct', structure_element_set_child_struct);
  lua_register(lua_vm, 'structureElement_getChildStructStart',
    structure_element_get_child_struct_start);
  lua_register(lua_vm, 'structureElement_setChildStructStart',
    structure_element_set_child_struct_start);
  lua_register(lua_vm, 'structureElement_getBytesize', structure_element_get_byte_size);
  lua_register(lua_vm, 'structureElement_setBytesize', structure_element_set_byte_size);
end;

initialization
  luaclass_register(t_dissected_struct, structure_add_meta_data);
  luaclass_register(t_structelement, structure_element_add_meta_data);

end.
