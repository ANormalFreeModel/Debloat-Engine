unit LuaStructureFrm;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, LuaCaller, symbolhandler,
  cefuncproc, newkernelhandler, Dialogs, LuaClass, LuaClassArray, commonTypeDefs,
  Forms, StructuresFrm2, LuaStructure, betterControls;

procedure initialize_lua_structure_frm;
procedure structure_frm_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
procedure struct_group_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
procedure struct_column_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses LuaForm, LuaObject, DotNetPipe, ComCtrls;

resourcestring
  rs_group1 = 'Group 1';
  rs_group_d = 'Group %d';

function enum_structure_forms(L: PLua_State): integer; cdecl;
var
  i: integer;
begin
  lua_newtable(L);

  for i := 0 to frm_structures2.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    luaclass_new_class(L, frm_structures2[i]);
    lua_settable(L, -3);
  end;

  Result := 1;
end;

function create_structure_form(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address: string;
  form: tfrm_structures2;
  column: t_struct_column;

  metatable: integer;
  m: tmethod;
  i: integer;
  userdata: integer;
  struct_name: string;
  groupname: string;
  struct: t_dissected_struct;
  group: t_struct_group;
begin
  Result := 0;
  parameters := lua_gettop(L);

  struct_name := '';
  address := '';
  groupname := rs_group1;

  if parameters >= 3 then struct_name := lua_tostring(L, 3);
  if parameters >= 2 then groupname := lua_tostring(L, 2);
  if parameters >= 1 then address := lua_tostring(L, 1);
  lua_pop(L, parameters);

  form := tfrm_structures2.Create(application);
  luaclass_new_class(L, form);

  if parameters >= 1 then
  begin
    group := t_struct_group.Create(form, groupname);
    column := form.addColumn;
    column.address_text := address;
    column.set_proper_editbox_position;

    if parameters >= 3 then
    begin
      for i := 0 to dissected_structs.Count - 1 do
      begin
        struct := t_dissected_struct(dissected_structs[i]);
        if CompareText(struct.Name, struct_name) = 0 then
        begin
          form.main_struct := struct;

          break;
        end;
      end;
    end;

  end
  else
  begin
    group := t_struct_group.Create(form, '');
    column := form.addColumn;
    column.address_text := '';
    column.set_proper_editbox_position;
  end;
  group.setPositions;
  form.Show;

  luaclass_new_class(L, form);
  Result := 1;
end;

function structure_form_add_column(L: PLua_State): integer; cdecl;
var
  frm: tfrm_structures2;
  column: t_struct_column;
begin
  Result := 0;
  frm := luaclass_get_class_object(L);
  column := frm.addColumn;
  luaclass_new_class(L, column);
  Result := 1;
end;

function structure_form_add_group(L: PLua_State): integer; cdecl;
var
  frm: tfrm_structures2;
  group: t_struct_group;
  groupname: string;
  parameters: integer;
begin
  Result := 0;
  frm := luaclass_get_class_object(L);
  groupname := Format(rs_group_d, [frm.groupCount + 1]);
  parameters := lua_gettop(L);
  if (parameters >= 1) and (not lua_isnil(L, 1)) then
    groupname := lua_ToString(L, 1);

  lua_pop(L, parameters);
  group := t_struct_group.Create(frm, groupname);
  luaclass_new_class(L, group, struct_group_add_meta_data);
  Result := 1;
end;

function structure_form_get_selected_struct_element(L: PLua_State): integer; cdecl;
var
  frm: tfrm_structures2;
  struct: t_dissected_struct;
  element: t_structelement;
  structlist: TList;
  node: TTreenode;
begin
  frm := luaclass_get_class_object(L);
  Result := 0;
  node := frm.tv_structure_view.Selected;
  if node <> nil then
  begin
    struct := t_dissected_struct(node.parent.Data);
    if struct <> nil then
    begin
      if node.Index < struct.Count then
      begin
        element := struct.element[node.Index];
        luaclass_new_class(L, element);

        lua_newtable(L);

        node := node.parent;
        while node.parent <> nil do
        begin
          struct := t_dissected_struct(node.parent.Data);
          if node.Index >= struct.Count then exit(0);

          element := struct.element[node.Index];
          lua_pushinteger(L, node.Level);
          lua_newtable(L);

          lua_pushstring(L, 'struct');
          luaclass_new_class(L, struct);
          lua_settable(L, -3);

          lua_pushstring(L, 'element');
          luaclass_new_class(L, element);
          lua_settable(L, -3);

          lua_settable(L, -3);
          node := node.parent;
        end;

        exit(2);
      end;
    end;
  end;
end;

function structure_form_struct_change(L: PLua_State): integer; cdecl;
var
  frm: tfrm_structures2;
begin
  frm := luaclass_get_class_object(L);
  frm.main_struct := frm.main_struct;
  Result := 0;
end;

function structure_form_get_column(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  frm: tfrm_structures2;
  index: integer;
begin
  Result := 0;
  frm := luaclass_get_class_object(L);
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    index := lua_tointeger(L, 1);
    luaclass_new_class(L, frm.columns[index]);
    Result := 1;
  end else
    lua_pop(L, parameters);
end;

function structure_form_get_group(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  frm: tfrm_structures2;
  index: integer;
begin
  Result := 0;
  frm := luaclass_get_class_object(L);
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    index := lua_tointeger(L, 1);
    luaclass_new_class(L, frm.group[index]);
    Result := 1;
  end else
    lua_pop(L, parameters);
end;

function struct_column_focus(L: PLua_State): integer; cdecl;
var
  column: t_struct_column;
begin
  Result := 0;
  column := luaclass_get_class_object(L);
  column.focus;
end;

function struct_group_add_column(L: PLua_State): integer; cdecl;
var
  frm: tfrm_structures2;
  group: t_struct_group;
  column: t_struct_column;
begin
  Result := 0;
  group := luaclass_get_class_object(L);
  column := t_struct_column.Create(group);
  frm := group.getParent();
  frm.refresh_visible_nodes();
  luaclass_new_class(L, column);
  Result := 1;
end;

function struct_group_get_column(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  group: t_struct_group;
  index: integer;
begin
  Result := 0;
  group := luaclass_get_class_object(L);
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    index := lua_tointeger(L, 1);
    luaclass_new_class(L, group.columns[index]);
    Result := 1;
  end else
    lua_pop(L, parameters);
end;

procedure struct_group_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
var
  i: integer;
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addColumn',
    struct_group_add_column);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Column',
    struct_group_get_column, nil);
end;

procedure struct_column_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
var
  i: integer;
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'focus', struct_column_focus);
end;

procedure structure_frm_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
var
  i: integer;
begin
  custom_form_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'addColumn',
    structure_form_add_column);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addGroup',
    structure_form_add_group);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'structChange',
    structure_form_struct_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSelectedStructElement',
    structure_form_get_selected_struct_element);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Column',
    structure_form_get_column, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Group',
    structure_form_get_group, nil);

end;

procedure initialize_lua_structure_frm;
begin
  lua_register(lua_vm, 'createStructureForm', create_structure_form);
  lua_register(lua_vm, 'enumStructureForms', enum_structure_forms);

end;

initialization
  luaclass_register(tfrm_structures2, structure_frm_add_meta_data);
  luaclass_register(t_struct_group, struct_group_add_meta_data);
  luaclass_register(t_struct_column, struct_column_add_meta_data);

end.
