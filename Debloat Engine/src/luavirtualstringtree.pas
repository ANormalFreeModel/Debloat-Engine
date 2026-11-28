unit LuaVirtualStringTree;

{$mode delphi}

interface

uses
  Classes, SysUtils, ComCtrls, lua, luaclass, Controls, LuaWinControl,
  laz.VirtualTrees, betterControls;

procedure initialize_lua_virtual_string_tree;

implementation

uses LuaHandler, lauxlib, ceguicomponents, TypInfo, LuaByteTable, LuaCollection,
  LuaObject;

function create_virtual_string_tree(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  owner: TWincontrol;
begin
  if lua_gettop(L) = 1 then
    owner := TWincontrol(lua_to_ce_user_data(L, 1))
  else
    owner := nil;

  tv := TLazVirtualStringTree.Create(owner);

  tv.Header.Options := tv.Header.Options - [hoDrag];
  if owner <> nil then
    tv.Parent := owner;

  luaclass_new_class(L, tv);
  Result := 1;
end;

function virtual_string_tree_clear(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  tv.Clear;
  Result := 0;
end;

function virtual_string_tree_begin_update(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  tv.BeginUpdate;
  Result := 0;
end;

function virtual_string_tree_end_update(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  tv.EndUpdate;
  Result := 0;
end;

function virtual_string_tree_add_child(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  parent: PVirtualNode;
  r: integer;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  parent := nil;

  if lua_gettop(L) >= 1 then
    parent := lua_topointer(L, 1);

  lua_pushlightuserdata(L, tv.AddChild(parent));
  Result := 1;
end;

function virtual_string_tree_delete_node(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  r: integer;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    tv.DeleteNode(node);
  end;
end;

function virtual_string_tree_delete_selected_nodes(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  tv.DeleteSelectedNodes;
end;

function virtual_string_tree_add_to_selection(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
      tv.AddToSelection(node);
  end;
end;

function virtual_string_tree_remove_from_selection(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
      tv.RemoveFromSelection(node);
  end;
end;

function virtual_string_tree_get_node_level(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushinteger(L, tv.GetNodeLevel(node));
      exit(1);
    end;
  end;
end;

function virtual_string_tree_get_node_parent(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  nodeparent: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      nodeparent := tv.NodeParent[node];
      if nodeparent = nil then
        lua_pushnil(L)
      else
        lua_pushlightuserdata(L, nodeparent);
      exit(1);
    end;
  end;
end;

function virtual_string_tree_set_node_parent(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node, parent: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    parent := lua_topointer(L, 2);
    if node <> nil then
      tv.NodeParent[node] := parent;
  end;
end;

function virtual_string_tree_get_node_height(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushinteger(L, tv.NodeHeight[node]);
      exit(1);
    end;
  end;
end;

function virtual_string_tree_set_node_height(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  Height: integer;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    Height := lua_tointeger(L, 2);
    if node <> nil then
      tv.NodeHeight[node] := Height;
  end;
end;

function virtual_string_tree_get_node_child_count(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushinteger(L, node^.ChildCount);
      Result := 1;
    end;
  end;
end;

function virtual_string_tree_get_node_index(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushinteger(L, node^.Index);
      Result := 1;
    end;
  end;
end;

function virtual_string_tree_get_has_children(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushboolean(L, tv.HasChildren[node]);
      exit(1);
    end;
  end;
end;

function virtual_string_tree_set_has_children(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  Children: boolean;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    Children := lua_toboolean(L, 2);
    if node <> nil then
      tv.HasChildren[node] := Children;
  end;
end;

function virtual_string_tree_get_selected(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushboolean(L, tv.Selected[node]);
      exit(1);
    end;
  end;
end;

function virtual_string_tree_set_selected(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  Selected: boolean;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    Selected := lua_toboolean(L, 2);
    if node <> nil then
      tv.Selected[node] := Selected;
  end;
end;

function virtual_string_tree_get_checked(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushboolean(L, csCheckedNormal = tv.CheckState[node]);
      exit(1);
    end;
  end;
end;

function virtual_string_tree_set_checked(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  state: boolean;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    state := lua_toboolean(L, 2);
    if node <> nil then
    begin
      if state then
        tv.CheckState[node] := csCheckedNormal
      else
        tv.CheckState[node] := csUncheckedNormal;
    end;
  end;
end;

function virtual_string_tree_get_expanded(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    if node <> nil then
    begin
      lua_pushboolean(L, tv.Expanded[node]);
      exit(1);
    end;
  end;
end;

function virtual_string_tree_set_expanded(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  Expanded: boolean;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    Expanded := lua_toboolean(L, 2);
    if node <> nil then
      tv.Expanded[node] := Expanded;
  end;
end;

function virtual_string_tree_enum_selected_nodes(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  e: TVTVirtualNodeEnumeration;
  en: TVTVirtualNodeEnumerator;

  i: integer;
begin
  Result := 1;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  e := tv.SelectedNodes;
  en := e.GetEnumerator;
  lua_newtable(L);
  Result := 1;

  i := 1;
  while en.MoveNext do
  begin
    lua_pushinteger(L, i);
    lua_pushlightuserdata(L, en.current);
    lua_settable(L, -3);

    Inc(i);
  end;

  en.Free;
end;

function virtual_string_tree_enum_checked_nodes(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  e: TVTVirtualNodeEnumeration;
  en: TVTVirtualNodeEnumerator;

  i: integer;
begin
  Result := 1;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  e := tv.CheckedNodes;
  en := e.GetEnumerator;
  lua_newtable(L);
  Result := 1;

  i := 1;
  while en.MoveNext do
  begin
    lua_pushinteger(L, i);
    lua_pushlightuserdata(L, en.current);
    lua_settable(L, -3);

    Inc(i);
  end;

  en.Free;
end;

function virtual_string_tree_get_node_data_as_integer(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  p: pointer;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));

  if lua_gettop(L) >= 1 then
  begin
    node := lua_toPointer(L, 1);
    p := tv.GetNodeData(node);
    if p <> nil then
    begin
      if tv.NodeDataSize >= 8 then
        lua_pushinteger(L, pqword(p)^)
      else
      if tv.NodeDataSize >= 4 then
        lua_pushinteger(L, pdword(p)^)
      else
      if tv.NodeDataSize >= 2 then
        lua_pushinteger(L, pword(p)^)
      else
      if tv.NodeDataSize >= 1 then
        lua_pushinteger(L, pbyte(p)^);
    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'This tree has no datasize assigned for nodes');
      exit(2);
    end;
    exit(1);
  end;
end;

function virtual_string_tree_set_node_data_as_integer(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  v: qword;
  p: pointer;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));

  if (lua_gettop(L) >= 2) then
  begin
    node := lua_toPointer(L, 1);
    v := lua_tointeger(L, 2);
    p := tv.GetNodeData(node);

    if p <> nil then
    begin
      if tv.NodeDataSize >= 8 then
        pqword(p)^ := v
      else
      if tv.NodeDataSize >= 4 then
        pdword(p)^ := v
      else
      if tv.NodeDataSize >= 2 then
        pword(p)^ := v
      else
      if tv.NodeDataSize >= 1 then
        pbyte(p)^ := v;
    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'This tree has no datasize assigned for nodes');
      exit(2);
    end;
    lua_pushboolean(L, True);
    exit(1);
  end;
end;

function virtual_string_tree_get_node_data_pointer(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_toPointer(L, 1);
    lua_pushlightuserdata(L, tv.GetNodeData(node));
    exit(1);
  end;
end;

function virtual_string_tree_get_root_node(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  lua_pushlightuserdata(L, tv.RootNode);
  Result := 1;
end;

function virtual_string_tree_get_node_data(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_toPointer(L, 1);
    create_byte_table_from_pointer(L, tv.GetNodeData(node), tv.NodeDataSize);
    exit(1);
  end;
end;

function virtual_string_tree_set_node_data(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 2 then
  begin
    node := lua_toPointer(L, 1);
    read_bytes_from_table(L, 2, tv.GetNodeData(node), tv.NodeDataSize);
  end;
end;

function virtualstringtree_set_full_row_select(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    if lua_toboolean(L, 1) then
      tv.TreeOptions.SelectionOptions := tv.TreeOptions.SelectionOptions + [toFullRowSelect]
    else
      tv.TreeOptions.SelectionOptions := tv.TreeOptions.SelectionOptions - [toFullRowSelect];
  end;
end;

function virtualstringtree_get_full_row_select(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  lua_pushboolean(L, toFullRowSelect in tv.TreeOptions.SelectionOptions);
  Result := 1;
end;

function virtualstringtree_set_focused_node(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_Gettop(L) >= 1 then
  begin
    node := lua_topointer(L, 1);
    tv.FocusedNode := node;
  end;
  Result := 0;
end;

function virtualstringtree_get_focused_node(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  node := tv.FocusedNode;
  if node = nil then
    lua_pushnil(L)
  else
    lua_pushlightuserdata(L, node);

  Result := 1;
end;

function virtualstringtree_set_focused_column(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  c: integer;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_Gettop(L) >= 1 then
  begin
    c := lua_tointeger(L, 1);
    tv.FocusedColumn := c;
  end;
  Result := 0;
end;

function virtualstringtree_get_focused_column(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  c: integer;
begin
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  c := tv.FocusedColumn;
  lua_pushinteger(L, c);
  Result := 1;
end;

function virtual_string_tree_get_first_child(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  n: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_toPointer(L, 1);
    n := tv.GetFirstChild(node);

    if n = nil then
      lua_pushnil(L)
    else
      lua_pushlightuserdata(L, n);

    Result := 1;
  end;

end;

function virtual_string_tree_get_next_sibling(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
  n: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_toPointer(L, 1);
    n := tv.GetNextSibling(node);
    if n = nil then
      lua_pushnil(L)
    else
      lua_pushlightuserdata(L, n);

    Result := 1;
  end;
end;

function virtual_string_tree_save_to_file(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  fname: string;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    fname := Lua_ToString(L, 1);
    try
      tv.SaveToFile(fname);
      lua_pushboolean(L, True);
      exit(1);
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.message);
        exit(2);
      end;
    end;
  end;
end;

function virtual_string_tree_load_from_file(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  fname: string;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    fname := Lua_ToString(L, 1);
    try
      tv.LoadFromFile(fname);
      lua_pushboolean(L, True);
      exit(1);
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.message);
        exit(2);
      end;
    end;
  end;
end;

function virtual_string_tree_absolute_index(L: Plua_State): integer; cdecl;
var
  tv: TLazVirtualStringTree;
  node: PVirtualNode;
begin
  Result := 0;
  tv := TLazVirtualStringTree(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    node := lua_toPointer(L, 1);
    lua_pushinteger(L, tv.AbsoluteIndex(node));
    Result := 1;
  end;
end;

procedure virtualstringtree_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', virtual_string_tree_clear);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginUpdate',
    virtual_string_tree_begin_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endUpdate',
    virtual_string_tree_end_update);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'addChild',
    virtual_string_tree_add_child);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addToSelection',
    virtual_string_tree_add_to_selection);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'removeFromSelection',
    virtual_string_tree_remove_from_selection);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getNodeParent',
    virtual_string_tree_get_node_parent);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getNodeLevel',
    virtual_string_tree_get_node_level);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumSelectedNodes',
    virtual_string_tree_enum_selected_nodes);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enumCheckedNodes',
    virtual_string_tree_enum_checked_nodes);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getNodeDataAsInteger',
    virtual_string_tree_get_node_data_as_integer);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setNodeDataAsInteger',
    virtual_string_tree_set_node_data_as_integer);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getNodeData',
    virtual_string_tree_get_node_data);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setNodeData',
    virtual_string_tree_set_node_data);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getNodeDataPointer',
    virtual_string_tree_get_node_data_pointer);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteNode',
    virtual_string_tree_delete_node);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'deleteSelectedNodes',
    virtual_string_tree_delete_selected_nodes);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getRootNode',
    virtual_string_tree_get_root_node);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getFirstChild',
    virtual_string_tree_get_first_child);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getNextSibling',
    virtual_string_tree_get_next_sibling);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile',
    virtual_string_tree_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromFile',
    virtual_string_tree_load_from_file);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'absoluteIndex',
    virtual_string_tree_absolute_index);

  luaclass_add_property_to_table(L, metatable, userdata, 'FullRowSelect',
    virtualstringtree_get_full_row_select, virtualstringtree_set_full_row_select);
  luaclass_add_property_to_table(L, metatable, userdata, 'FocusedNode',
    virtualstringtree_get_focused_node, virtualstringtree_set_focused_node);
  luaclass_add_property_to_table(L, metatable, userdata, 'FocusedColumn',
    virtualstringtree_get_focused_column, virtualstringtree_set_focused_column);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'NodeParent',
    virtual_string_tree_get_node_parent, virtual_string_tree_set_node_parent);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'NodeHeight',
    virtual_string_tree_get_node_height, virtual_string_tree_set_node_height);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'HasChildren',
    virtual_string_tree_get_has_children, virtual_string_tree_set_has_children);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'NodeChildCount',
    virtual_string_tree_get_node_child_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'NodeIndex',
    virtual_string_tree_get_node_index, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Selected',
    virtual_string_tree_get_selected, virtual_string_tree_set_selected);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Checked',
    virtual_string_tree_get_checked, virtual_string_tree_set_checked);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Expanded',
    virtual_string_tree_get_expanded, virtual_string_tree_set_expanded);

end;

function virtual_tree_column_get_visible(L: Plua_State): integer; cdecl;
var
  c: TVirtualTreeColumn;
begin
  c := TVirtualTreeColumn(luaclass_get_class_object(L));
  lua_pushboolean(L, coVisible in c.Options);
  Result := 1;
end;

function virtual_tree_column_set_visible(L: Plua_State): integer; cdecl;
var
  c: TVirtualTreeColumn;
begin
  Result := 0;
  c := TVirtualTreeColumn(luaclass_get_class_object(L));
  if lua_gettop(L) = 1 then
  begin
    if lua_toboolean(L, 1) then
      c.options := c.options + [coVisible]
    else
      c.options := c.options - [coVisible];
  end;
end;

procedure virtual_tree_column_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'Visible',
    virtual_tree_column_get_visible, virtual_tree_column_set_visible);
end;

function virtual_tree_columns_add(L: Plua_State): integer; cdecl;
var
  columns: TVirtualTreeColumns;
  c: TVirtualTreeColumn;
begin
  columns := TVirtualTreeColumns(luaclass_get_class_object(L));
  columns.Header.Options := columns.Header.Options + [hoVisible];
  columns := luaclass_get_class_object(L);
  c := columns.Add;
  luaclass_new_class(L, c);

  if lua_gettop(L) >= 1 then
    c.Text := Lua_ToString(L, 1);

  exit(1);
end;

procedure virtual_tree_columns_add_meta_data(L: PLua_state; metatable: integer;
  userdata: integer);
begin
  collection_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', virtual_tree_columns_add);
end;

function vtheader_getautoresize(L: Plua_State): integer; cdecl;
var
  h: TVTHeader;
begin
  h := TVTHeader(luaclass_get_class_object(L));
  lua_pushboolean(L, hoAutoResize in h.Options);
  Result := 1;
end;

function vtheader_setautoresize(L: Plua_State): integer; cdecl;
var
  h: TVTHeader;
begin
  Result := 0;
  h := TVTHeader(luaclass_get_class_object(L));
  if lua_gettop(L) = 1 then
  begin
    if lua_toboolean(L, 1) then
      h.options := h.options + [hoAutoResize]
    else
      h.options := h.options - [hoAutoResize];
  end;
end;

procedure vt_header_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'AutoResize',
    vtheader_getautoresize, vtheader_setautoresize);
end;

procedure initialize_lua_virtual_string_tree;
begin
  lua_register(lua_vm, 'createVirtualStringTree', create_virtual_string_tree);
end;

initialization
  luaclass_register(TCustomVirtualStringTree, virtualstringtree_add_meta_data);
  luaclass_register(TVirtualTreeColumns, virtual_tree_columns_add_meta_data);
  luaclass_register(TVirtualTreeColumn, virtual_tree_column_add_meta_data);
  luaclass_register(TVTHeader, vt_header_add_meta_data);

end.
