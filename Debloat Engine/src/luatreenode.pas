unit LuaTreeNode;

{$mode delphi}

interface

uses
  Classes, SysUtils, ComCtrls, lua, lualib, lauxlib;

implementation

uses luaclass, luahandler, LuaObject;

function treenode_delete(L: Plua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  Result := 0;
  treenode := luaclass_get_class_object(L);

  treenode.Delete;
end;

function treenode_delete_children(L: Plua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  Result := 0;
  treenode := luaclass_get_class_object(L);
  treenode.DeleteChildren;
end;

function treenode_expand(L: Plua_State): integer; cdecl;
var
  treenode: Ttreenode;
  recursive: boolean;
begin
  Result := 0;
  treenode := luaclass_get_class_object(L);

  if lua_gettop(L) > 0 then
    recursive := lua_toboolean(L, 1)
  else
    recursive := True;

  treenode.Expand(recursive);
end;

function treenode_collapse(L: Plua_State): integer; cdecl;
var
  treenode: Ttreenode;
  recursive: boolean;
begin
  Result := 0;
  treenode := luaclass_get_class_object(L);

  if lua_gettop(L) > 0 then
    recursive := lua_toboolean(L, 1)
  else
    recursive := True;

  treenode.Collapse(recursive);
end;

function treenode_get_items(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
  index: integer;
begin
  Result := 0;
  treenode := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    luaclass_new_class(L, treenode.Items[index]);
    Result := 1;
  end;
end;

function treenode_get_count(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.Count);
  Result := 1;
end;

function treenode_get_index(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.Index);
  Result := 1;
end;

function treenode_set_index(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.Index := lua_tointeger(L, 1);

  Result := 1;
end;

function treenode_get_level(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.Level);
  Result := 1;
end;

function treenode_get_absolute_index(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.AbsoluteIndex);
  Result := 1;
end;

function treenode_get_multi_selected(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin

  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.MultiSelected);
  Result := 1;
end;

function treenode_set_multi_selected(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.MultiSelected := lua_tovariant(L, -1);

  Result := 0;
end;

function treenode_get_selected(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin

  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.Selected);
  Result := 1;
end;

function treenode_set_selected(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.Selected := lua_tovariant(L, -1);

  Result := 0;
end;

function treenode_get_has_children(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin

  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.HasChildren);
  Result := 1;
end;

function treenode_set_has_children(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.HasChildren := lua_tovariant(L, -1);

  Result := 0;
end;

function treenode_get_expanded(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin

  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.Expanded);
  Result := 1;
end;

function treenode_set_expanded(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.Expanded := lua_toboolean(L, 1);

  Result := 0;
end;

function treenode_get_visible(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin

  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.Visible);
  Result := 1;
end;

function treenode_set_visible(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.Visible := lua_toboolean(L, 1);

  Result := 0;
end;

function treenode_get_parent(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  luaclass_new_class(L, treenode.Parent);
  Result := 1;
end;

function treenode_get_text(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  lua_pushvariant(L, treenode.Text);
  Result := 1;
end;

function treenode_set_text(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.Text := Lua_ToString(L, 1);

  Result := 0;
end;

function treenode_get_display_rect(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
  textonly: boolean = False;
  r: trect;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    textonly := lua_toboolean(L, 1);

  r := treenode.DisplayRect(TextOnly);
  lua_pushrect(L, r);
  Result := 1;
end;

function treenode_make_visible(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
  partialok: boolean = False;
begin
  treenode := luaclass_get_class_object(L);
  treenode.MakeVisible;

  Result := 0;
end;

function treenode_get_data(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  lua_pushinteger(L, UIntPtr(treenode.Data));
  Result := 1;
end;

function treenode_set_data(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.Data := pointer(lua_tointeger(L, 1));

  Result := 0;
end;

function treenode_get_image_index(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  lua_pushinteger(L, treenode.ImageIndex);
  Result := 1;
end;

function treenode_set_image_index(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    treenode.ImageIndex := lua_tointeger(L, 1);

  Result := 0;
end;

function treenode_add(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
  treenodes: Ttreenodes;
  paramcount: integer;
  s: string;
begin
  treenode := luaclass_get_class_object(L);
  treenodes := treenode.Owner;

  paramcount := lua_gettop(L);
  if paramcount >= 1 then
    s := Lua_ToString(L, 1)
  else
    s := '';

  luaclass_new_class(L, treenodes.AddChild(treenode, s));
  Result := 1;
end;

function treenode_get_next_sibling(L: PLua_State): integer; cdecl;
var
  treenode: Ttreenode;
begin
  treenode := luaclass_get_class_object(L);
  luaclass_new_class(L, treenode.GetNextSibling);
  Result := 1;
end;

procedure treenode_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', treenode_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getText', treenode_get_text);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setText', treenode_set_text);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'makeVisible',
    treenode_make_visible);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', treenode_delete);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'expand', treenode_expand);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'collapse', treenode_collapse);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteChildren',
    treenode_delete_children);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getNextSibling',
    treenode_get_next_sibling);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getItems', treenode_get_items);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getDisplayRect',
    treenode_get_display_rect);

  luaclass_add_property_to_table(L, metatable, userdata, 'Data', treenode_get_data,
    treenode_set_data);
  luaclass_add_property_to_table(L, metatable, userdata, 'Text', treenode_get_text,
    treenode_set_text);
  luaclass_add_property_to_table(L, metatable, userdata, 'Index', treenode_get_index, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Level', treenode_get_level, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Count', treenode_get_count, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'AbsoluteIndex',
    treenode_get_absolute_index, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'ImageIndex',
    treenode_get_image_index, treenode_set_image_index);
  luaclass_add_property_to_table(L, metatable, userdata, 'Selected',
    treenode_get_selected, treenode_set_selected);
  luaclass_add_property_to_table(L, metatable, userdata, 'MultiSelected',
    treenode_get_multi_selected, treenode_set_multi_selected);
  luaclass_add_property_to_table(L, metatable, userdata, 'Parent', treenode_get_parent, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'HasChildren',
    treenode_get_has_children, treenode_set_has_children);
  luaclass_add_property_to_table(L, metatable, userdata, 'Expanded',
    treenode_get_expanded, treenode_set_expanded);
  luaclass_add_property_to_table(L, metatable, userdata, 'Visible',
    treenode_get_visible, treenode_set_visible);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Items', treenode_get_items);
  luaclass_set_default_array_property(L, metatable, userdata, treenode_get_items, nil);

end;

initialization
  luaclass_register(TTreenode, treenode_add_meta_data);

end.
