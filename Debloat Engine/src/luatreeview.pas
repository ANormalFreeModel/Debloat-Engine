unit LuaTreeview;

{$mode delphi}

interface

uses
  Classes, SysUtils, ComCtrls, lua, luaclass, Controls, LuaWinControl, betterControls;

procedure initialize_lua_treeview;

implementation

uses LuaHandler, lauxlib, ceguicomponents;

function create_tree_view(L: Plua_State): integer; cdecl;
var
  Treeview: tce_treeview;
  owner: TWincontrol;
begin
  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  Treeview := tce_treeview.Create(owner);

  if owner <> nil then
    Treeview.Parent := owner;

  luaclass_new_class(L, Treeview);
  Result := 1;

end;

function treeview_get_items(L: PLua_State): integer; cdecl;
var
  Treeview: tce_treeview;
begin
  Treeview := luaclass_get_class_object(L);
  luaclass_new_class(L, Treeview.Items);
  Result := 1;
end;

function treeview_get_selected(L: PLua_State): integer; cdecl;
var
  Treeview: tce_treeview;
begin
  Treeview := luaclass_get_class_object(L);
  luaclass_new_class(L, Treeview.Selected);
  Result := 1;
end;

function treeview_set_selected(L: PLua_State): integer; cdecl;
var
  Treeview: tce_treeview;
begin
  Treeview := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    Treeview.Selected := lua_to_ce_user_data(L, 1);

  Result := 0;
end;

function treeview_full_collapse(L: PLua_State): integer; cdecl;
begin
  tce_treeview(luaclass_get_class_object(L)).FullCollapse;
  Result := 0;
end;

function treeview_full_expand(L: PLua_State): integer; cdecl;
begin
  tce_treeview(luaclass_get_class_object(L)).FullExpand;
  Result := 0;
end;

function treeview_begin_update(L: PLua_State): integer; cdecl;
begin
  tce_treeview(luaclass_get_class_object(L)).BeginUpdate;
  Result := 0;
end;

function treeview_end_update(L: PLua_State): integer; cdecl;
begin
  tce_treeview(luaclass_get_class_object(L)).EndUpdate;
  Result := 0;
end;

function treeview_save_to_file(L: PLua_State): integer; cdecl;
var
  Treeview: tce_treeview;
  fn: string;
begin
  Treeview := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    try
      treeview.SaveToFile(Lua_ToString(L, 1));
      Result := 1;
      lua_pushboolean(L, True);
    except
      on e: Exception do
      begin
        Result := 2;
        lua_pushboolean(L, False);
        lua_pushstring(L, e.Message);
      end;
    end;
  end
  else
  begin
    Result := 2;
    lua_pushnil(L);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
  end;

  Result := 0;
end;

function treeview_load_from_to_file(L: PLua_State): integer; cdecl;
var
  Treeview: tce_treeview;
  fn: string;
begin
  Treeview := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    try
      treeview.LoadFromFile(Lua_ToString(L, 1));
      Result := 1;
      lua_pushboolean(L, True);
    except
      on e: Exception do
      begin
        Result := 2;
        lua_pushboolean(L, False);
        lua_pushstring(L, e.Message);
      end;
    end;
  end
  else
  begin
    Result := 2;
    lua_pushnil(L);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
  end;

end;

procedure treeview_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItems', treeview_get_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSelected',
    treeview_get_selected);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setSelected',
    treeview_set_selected);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'fullCollapse',
    treeview_full_collapse);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'fullExpand', treeview_full_expand);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginUpdate',
    treeview_begin_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endUpdate', treeview_end_update);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile',
    treeview_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromToFile',
    treeview_load_from_to_file);

  luaclass_add_property_to_table(L, metatable, userdata, 'Selected',
    treeview_get_selected, treeview_set_selected);
  luaclass_add_property_to_table(L, metatable, userdata, 'Items', treeview_get_items, nil);

end;

procedure initialize_lua_treeview;
begin
  lua_register(lua_vm, 'createTreeView', create_tree_view);
  lua_register(lua_vm, 'createTreeview', create_tree_view);

end;

initialization
  luaclass_register(TCustomTreeView, treeview_add_meta_data);

end.
