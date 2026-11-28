unit LuaPen;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib, LuaHandler;

procedure initialize_lua_pen;

implementation

uses luaclass, LuaObject;

function pen_get_color(L: PLua_State): integer; cdecl;
var
  pen: TPen;
begin
  pen := luaclass_get_class_object(L);
  lua_pushinteger(L, pen.Color);
  Result := 1;
end;

function pen_set_color(L: PLua_State): integer; cdecl;
var
  pen: TPen;
begin
  pen := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    pen.color := lua_tointeger(L, -1);
  Result := 1;
end;

function pen_get_width(L: PLua_State): integer; cdecl;
var
  pen: TPen;
begin
  pen := luaclass_get_class_object(L);
  lua_pushinteger(L, pen.Width);
  Result := 1;
end;

function pen_set_width(L: PLua_State): integer; cdecl;
var
  pen: TPen;
begin
  pen := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    pen.Width := lua_tointeger(L, -1);
  Result := 1;
end;

procedure pen_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getColor', pen_get_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setColor', pen_set_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWidth', pen_get_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setWidth', pen_set_width);
  luaclass_add_property_to_table(L, metatable, userdata, 'Color', pen_get_color, pen_set_color);
  luaclass_add_property_to_table(L, metatable, userdata, 'Width', pen_get_width, pen_set_width);
end;

procedure initialize_lua_pen;
begin
  lua_register(lua_vm, 'pen_getColor', pen_get_color);
  lua_register(lua_vm, 'pen_setColor', pen_set_color);
  lua_register(lua_vm, 'pen_getWidth', pen_get_width);
  lua_register(lua_vm, 'pen_setWidth', pen_set_width);

end;

initialization
  luaclass_register(TPen, pen_add_meta_data);

end.
