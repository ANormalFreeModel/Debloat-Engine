unit LuaDiagramLink;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, diagram, diagramblock,
  diagramlink, diagramtypes, typinfo;

implementation

uses Controls, luaclass, LuaCustomControl, LuaObject, LuaDiagram;

function diagram_link_reset(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
begin
  dl := luaclass_get_class_object(L);
  dl.ResetToDefault;
  Result := 0;
end;

function diagram_link_get_point_position(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
  index: integer;
  p: tpoint;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, 1);
    if (index >= 0) and (index < dl.getPointCount) then
    begin
      p := dl.getPoint(index);
      lua_pushpoint(L, p);
      Result := 1;
    end;
  end;
end;

function diagram_link_set_point_position(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
  index: integer;
  p: tpoint;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    index := lua_tointeger(L, 1);
    p := lua_to_point(L, 2);
    if (index >= 0) and (index < dl.getPointCount) then
      dl.update_point_position(index, p);
  end;
end;

function diagram_link_has_link_to_block(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
  b: t_diagram_block;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    b := lua_to_ce_user_data(L, 1);
    lua_pushboolean(L, dl.has_link_to_block(b));
    Result := 1;
  end;
end;

function diagram_link_get_origin_descriptor(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
begin
  dl := luaclass_get_class_object(L);
  lua_push_diagram_block_side_descriptor(L, dl.get_origin_descriptor);
  Result := 1;
end;

function diagram_link_set_origin_descriptor(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    dl.set_origin_descriptor(lua_to_diagram_block_side_descriptor(L, 1));
end;

function diagram_link_get_destination_descriptor(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
begin
  dl := luaclass_get_class_object(L);
  lua_push_diagram_block_side_descriptor(L, dl.get_destination_descriptor);
  Result := 1;
end;

function diagram_link_set_destination_descriptor(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    dl.set_destination_descriptor(lua_to_diagram_block_side_descriptor(L, 1));
end;

function diagram_link_update_side(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    dl.update_side(lua_to_diagram_block_side_descriptor(L, 1));
end;

function diagram_link_get_point_index_at(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
  x, y: integer;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    x := lua_tointeger(L, 1);
    y := lua_tointeger(L, 2);
    lua_pushinteger(L, dl.get_point_index_at(x, y));
    Result := 1;
  end;
end;

function diagram_link_add_point(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
  x, y, i: integer;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    x := lua_tointeger(L, 1);
    y := lua_tointeger(L, 2);
    if lua_gettop(L) >= 3 then
      i := lua_tointeger(L, 3)
    else
      i := -1;

    dl.create_point(point(x, y), i);
    Result := 0;
  end;
end;

function diagram_link_remove_all_points(L: PLua_state): integer; cdecl;
var
  dl: t_diagram_link;
begin
  Result := 0;
  dl := luaclass_get_class_object(L);
  dl.remove_all_plot_points;
end;

procedure diagram_link_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'reset', diagram_link_reset);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'hasLinkToBlock',
    diagram_link_has_link_to_block);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'updateSide',
    diagram_link_update_side);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPointIndexAt',
    diagram_link_get_point_index_at);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addPoint', diagram_link_add_point);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'removeAllPoints',
    diagram_link_remove_all_points);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Points',
    diagram_link_get_point_position, diagram_link_set_point_position);
  luaclass_add_property_to_table(L, metatable, userdata, 'OriginDescriptor',
    diagram_link_get_origin_descriptor, diagram_link_set_origin_descriptor);
  luaclass_add_property_to_table(L, metatable, userdata, 'DestinationDescriptor',
    diagram_link_get_destination_descriptor, diagram_link_set_destination_descriptor);
end;

initialization
  luaclass_register(t_diagram_link, diagram_link_add_meta_data);

end.
