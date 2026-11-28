unit LuaDiagram;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, diagram, diagramblock,
  diagramlink, diagramtypes, typinfo, betterControls;

procedure initialize_lua_diagram;

function lua_to_diagram_block_side_descriptor(L: PLua_state;
  index: integer): t_diagram_block_side_descriptor;
procedure lua_push_diagram_block_side_descriptor(L: PLua_state;
  dbsd: t_diagram_block_side_descriptor);

implementation

uses Controls, luaclass, LuaCustomControl, LuaObject;

procedure lua_push_diagram_block_side_descriptor(L: PLua_state;
  dbsd: t_diagram_block_side_descriptor);
var
  i: integer;
begin
  lua_newtable(L);
  i := lua_gettop(L);

  lua_pushstring(L, 'Block');
  luaclass_new_class(L, dbsd.block);
  lua_settable(L, i);

  lua_pushstring(L, 'Side');
  lua_pushinteger(L, integer(dbsd.side));
  lua_settable(L, i);

  lua_pushstring(L, 'Position');
  lua_pushinteger(L, dbsd.sideposition);
  lua_settable(L, i);
end;

function lua_to_diagram_block_side_descriptor(L: PLua_state;
  index: integer): t_diagram_block_side_descriptor;
var
  r: t_diagram_block_side_descriptor;
  i: integer;
begin
  r.block := nil;
  r.side := dbsTop;
  r.sideposition := 0;

  i := lua_absindex(L, index);

  if lua_istable(L, i) then
  begin
    lua_pushstring(L, 'Block');
    lua_gettable(L, i);

    if not lua_isnil(L, -1) then
      r.block := lua_to_ce_user_data(L, -1)
    else
    begin
      lua_pop(l, 1);

      lua_pushinteger(L, 1);
      lua_gettable(L, i);

      if lua_isuserdata(L, -1) then
        r.block := lua_to_ce_user_data(L, -1);
    end;
    lua_pop(l, 1);

    lua_pushstring(L, 'Side');
    lua_gettable(L, i);
    if not lua_isnil(L, -1) then
    begin
      if lua_isinteger(L, -1) then
        r.side := t_diagram_block_side(lua_tointeger(L, -1))
      else
      begin

        r.side := t_diagram_block_side(GetEnumValue(typeinfo(t_diagram_block_side),
          lua_ToString(L, -1)));
      end;
    end;
    lua_pop(l, 1);

    lua_pushstring(L, 'Position');
    lua_gettable(L, i);
    r.sideposition := lua_tointeger(L, -1);
    lua_pop(l, 1);
  end
  else
  if lua_isuserdata(L, i) then
    r.block := lua_to_ce_user_data(L, i);

  Result := r;
end;

function diagram_add_connection(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  origin: t_diagram_block_side_descriptor;
  destination: t_diagram_block_side_descriptor;
  link: t_diagram_link;
  ob, db: t_diagram_block;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  link := nil;

  if lua_gettop(L) = 2 then
  begin
    if lua_istable(L, 1) and lua_istable(L, 2) then
    begin

      origin := lua_to_diagram_block_side_descriptor(L, 1);
      destination := lua_to_diagram_block_side_descriptor(L, 2);
      link := diagram.addConnection(origin, destination);
    end
    else
    if lua_isuserdata(L, 1) and lua_isuserdata(L, 2) then
    begin
      ob := lua_to_ce_user_data(L, 1);
      db := lua_to_ce_user_data(L, 2);
      link := diagram.addConnection(ob, db);
    end;

    if link <> nil then
    begin
      luaclass_new_class(L, link);
      Result := 1;
    end;
  end;

end;

function diagram_create_block(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  b: t_diagram_block;
begin
  diagram := luaclass_get_class_object(L);
  b := diagram.createBlock;

  luaclass_new_class(L, b);
  Result := 1;
end;

function diagram_get_link(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  i: integer;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    i := lua_tointeger(L, 1);
    luaclass_new_class(L, diagram.Link[i]);
    Result := 1;
  end;
end;

function diagram_get_block(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  i: integer;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    i := lua_tointeger(L, 1);
    luaclass_new_class(L, diagram.Block[i]);
    Result := 1;
  end;
end;

function diagram_save_as_image(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  filename: string;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    filename := Lua_ToString(L, 1);
    diagram.save_as_image(filename);
  end;
end;

function diagram_save_to_file(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  filename: string;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    filename := Lua_ToString(L, 1);
    diagram.saveToFile(filename);
  end;
end;

function diagram_load_from_file(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  filename: string;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    filename := Lua_ToString(L, 1);
    diagram.loadFromFile(filename);
  end;
end;

function diagram_save_to_stream(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  s: tstream;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    s := lua_to_ce_user_data(L, 1);
    diagram.saveToStream(s);
  end;
end;

function diagram_load_from_stream(L: PLua_state): integer; cdecl;
var
  diagram: TDiagram;
  s: tstream;
begin
  Result := 0;
  diagram := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    s := lua_to_ce_user_data(L, 1);
    diagram.loadFromStream(s);
  end;
end;

function diagram_get_object_at(L: PLua_state): integer; cdecl;
var
  d: TDiagram;
  p: tpoint;
  o: TObject;
begin
  Result := 0;
  d := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
  begin
    if lua_gettop(L) >= 2 then
    begin
      p.x := lua_tointeger(L, 1);
      p.y := lua_tointeger(L, 2);
    end
    else
      p := lua_to_point(L, 1);

    o := d.getObjectAt(p);
    luaclass_new_class(L, o);
    Result := 1;
  end;
end;

function create_diagram(L: PLua_state): integer; cdecl;
var
  d: TDiagram;
  owner: TWinControl;
begin
  Result := 0;

  if lua_gettop(L) >= 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  lua_pop(L, lua_gettop(L));

  d := TDiagram.Create(owner);
  d.Width := 100;
  d.Height := 100;

  if owner <> nil then
    d.Parent := owner;

  luaclass_new_class(L, d);
  Result := 1;
end;

procedure diagram_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  customcontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'createBlock',
    diagram_create_block);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addConnection',
    diagram_add_connection);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveAsImage',
    diagram_save_as_image);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile', diagram_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromFile',
    diagram_load_from_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToStream',
    diagram_save_to_stream);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromStream',
    diagram_load_from_stream);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getObjectAt',
    diagram_get_object_at);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Link', diagram_get_link);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Block', diagram_get_block);

end;

procedure initialize_lua_diagram;
var
  i: t_diagram_block_side;
  ti: pTypeInfo;
begin
  lua_register(lua_vm, 'createDiagram', create_diagram);

  ti := typeinfo(t_diagram_block_side);
  for i := dbsTop to dbs_bottom_right do
  begin
    lua_pushinteger(lua_vm, integer(i));
    lua_setglobal(lua_vm, PChar(GetEnumName(ti, integer(i))));
  end;

end;

initialization
  luaclass_register(TDiagram, diagram_add_meta_data);

end.
