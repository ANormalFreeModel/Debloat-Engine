unit LuaGraphicControl;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, lua, lualib, lauxlib;

procedure graphiccontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
procedure initialize_graphic_control;

implementation

uses luahandler, luaclass, LuaControl;

function graphic_control_get_canvas(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  c: TGraphicControl;
  i: integer;
begin
  c := luaclass_get_class_object(L);
  if c.Canvas.handle = 0 then
    i := c.Canvas.Pixels[0, 0];

  luaclass_new_class(L, c.Canvas);
  Result := 1;
end;

procedure graphiccontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  control_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCanvas',
    graphic_control_get_canvas);
  luaclass_add_property_to_table(L, metatable, userdata, 'Canvas',
    graphic_control_get_canvas, nil);
end;

procedure initialize_graphic_control;
begin
  lua_register(lua_vm, 'graphicControl_getCanvas', graphic_control_get_canvas);
  lua_register(lua_vm, 'graphiccontrol_getCanvas', graphic_control_get_canvas);
end;

initialization
  luaclass_register(TGraphicControl, graphiccontrol_add_meta_data);

end.
