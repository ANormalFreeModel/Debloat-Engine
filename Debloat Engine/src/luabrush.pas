unit LuaBrush;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib, LuaHandler;

procedure initialize_lua_brush;

implementation

uses LuaClass, LuaObject;

function brush_get_color(L: PLua_State): integer; cdecl;
var
  Brush: TBrush;
begin
  Brush := luaclass_get_class_object(L);
  lua_pushinteger(L, Brush.Color);
  Result := 1;
end;

function brush_set_color(L: PLua_State): integer; cdecl;
var
  Brush: TBrush;
begin
  Brush := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    Brush.color := lua_tointeger(L, -1);
  Result := 1;
end;

procedure brush_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getColor', brush_get_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setColor', brush_set_color);
  luaclass_add_property_to_table(L, metatable, userdata, 'Color', brush_get_color,
    brush_set_color);
end;

procedure initialize_lua_brush;
begin
  lua_register(lua_vm, 'brush_getColor', brush_get_color);
  lua_register(lua_vm, 'brush_setColor', brush_set_color);
end;

initialization
  luaclass_register(TBrush, brush_add_meta_data);

end.
