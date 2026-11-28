unit LuaRegion;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib, LuaHandler, RegionEx, LCLIntf, LCLType;

procedure initialize_lua_region;

implementation

uses luaobject, luaclass;

function createRegion(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, t_region_ex.Create);
  Result := 1;
end;

function region_add_rectangle(L: PLua_State): integer; cdecl;
var
  r: TRegion;
  x1, y1, x2, y2: integer;
begin
  Result := 0;
  r := luaclass_get_class_object(L);

  if lua_gettop(L) >= 4 then
  begin
    x1 := lua_tointeger(L, -4);
    y1 := lua_tointeger(L, -3);
    x2 := lua_tointeger(L, -2);
    y2 := lua_tointeger(L, -1);
    r.AddRectangle(x1, y1, x2, y2);
  end;
end;

function region_add_polygon(L: PLua_State): integer; cdecl;
var
  param_start: integer;
  r: t_region_ex;

  coordinates_table: integer;
  coordinate_table: integer;

  c: array of TPoint;

  tablesize: integer;
  coordinate: integer;

  x, y: integer;

  debug: integer;
begin
  setlength(c, 0);
  Result := 0;
  r := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    coordinates_table := lua_gettop(L);

    if lua_istable(L, coordinates_table) then
    begin
      tablesize := lua_objlen(L, coordinates_table);
      setlength(c, tablesize);

      for coordinate := 1 to tablesize do
      begin
        lua_pushinteger(l, coordinate);
        lua_gettable(L, coordinates_table);

        coordinate_table := lua_gettop(L);

        if lua_istable(L, coordinate_table) then
        begin

          debug := lua_gettop(L);

          lua_pushinteger(l, 1);
          lua_gettable(L, coordinate_table);
          x := lua_tointeger(L, -1);
          c[coordinate - 1].x := x;
          lua_pop(L, 1);

          lua_pushinteger(l, 2);
          lua_gettable(L, coordinate_table);
          y := lua_tointeger(L, -1);
          c[coordinate - 1].y := y;
          lua_pop(L, 1);
        end else
          exit;

        lua_pop(L, 1);
      end;

      r.AddPolygon(c);
    end;

  end;

  lua_settop(L, 0);
end;

procedure region_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addRectangle',
    region_add_rectangle);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addPolygon', region_add_polygon);

end;

procedure initialize_lua_region;
begin
  lua_register(lua_vm, 'createRegion', createRegion);
  lua_register(lua_vm, 'region_addRectangle', region_add_rectangle);
  lua_register(lua_vm, 'region_addPolygon', region_add_polygon);
end;

initialization
  luaclass_register(TRegion, region_add_meta_data);

end.
