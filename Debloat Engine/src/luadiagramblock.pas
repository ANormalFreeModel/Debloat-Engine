unit LuaDiagramBlock;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, diagram, diagramblock,
  diagramlink, diagramtypes, typinfo;

implementation

uses Controls, luaclass, LuaCustomControl, LuaObject, LuaDiagram;

function diagram_block_intersects_with_line(L: PLua_state): integer; cdecl;
var
  b: t_diagram_block;
  p1: tpoint;
  p2: tpoint;
  r: tpoint;
begin
  Result := 0;
  b := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    if lua_istable(L, 1) and lua_istable(L, 2) then
    begin
      p1 := lua_to_point(L, 1);
      p2 := lua_to_point(L, 2);

      if b.intersects_with_line(p1, p2, r) then
      begin
        lua_pushboolean(L, True);
        lua_pushpoint(L, r);
      end
      else
      begin
        lua_pushboolean(L, False);
        Result := 1;
      end;
    end;
  end;
end;

function diagram_block_overlaps_with(L: PLua_state): integer; cdecl;
var
  b1, b2: t_diagram_block;
  r: boolean;
begin
  b1 := luaclass_get_class_object(L);
  if lua_Gettop(L) >= 1 then
  begin
    b2 := lua_to_ce_user_data(L, 1);
    r := b1.overlaps_with(b2);
    lua_pushboolean(L, r);
    Result := 1;
  end
  else
    Result := 0;
end;

function diagram_block_get_links(L: PLua_state): integer; cdecl;
var
  db: t_diagram_block;
  d: TDiagram;
  List: TList;
  t: integer;
  t2: integer;
  i: integer;
begin
  db := luaclass_get_class_object(L);
  d := TDiagram(DB.Owner);

  lua_newtable(L);
  t := lua_gettop(l);

  List := TList.Create;
  d.get_connections_from_block(db, List);
  lua_pushstring(L, 'asSource');
  lua_newtable(L);
  t2 := lua_gettop(L);

  for i := 0 to list.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    luaclass_new_class(L, list[i]);
    lua_settable(L, t2);
  end;
  lua_settable(L, t);

  List.Clear;
  d.get_connections_to_block(db, List);
  lua_pushstring(L, 'asDestination');
  lua_newtable(L);
  t2 := lua_gettop(L);

  for i := 0 to list.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    luaclass_new_class(L, list[i]);
    lua_settable(L, t2);
  end;
  lua_settable(L, t);

  list.Free;

  Result := 1;
end;

procedure diagram_block_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getLinks',
    diagram_block_get_links);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'overlapsWith',
    diagram_block_overlaps_with);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'intersectsWithLine',
    diagram_block_intersects_with_line);

end;

initialization
  luaclass_register(t_diagram_block, diagram_block_add_meta_data);

end.
