unit LuaCustomControl;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, lua, lualib, lauxlib;

procedure customcontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
procedure initialize_lua_custom_control;

implementation

uses luahandler, luaclass, LuaWinControl, LuaCaller;

function custom_control_get_canvas(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  c: TCustomControl;
  i: integer;
begin
  c := luaclass_get_class_object(L);
  if c.Canvas.handle = 0 then
    i := c.Canvas.Pixels[0, 0];

  luaclass_new_class(L, c.Canvas);
  Result := 1;
end;

function custom_control_get_on_paint(L: PLua_State): integer; cdecl;
var
  c: TCustomControl;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnPaint), 'TNotifyEvent');
  Result := 1;
end;

function custom_control_set_on_paint(L: PLua_State): integer; cdecl;
var
  c: TCustomControl;
  m: tmethod;
begin
  if lua_gettop(L) >= 1 then
  begin
    c := luaclass_get_class_object(L);
    m := tmethod(c.OnPaint);
    lua_caller_set_method_property(L, m, 'TNotifyEvent', lua_gettop(L));
    c.OnPaint := TNotifyEvent(m);
  end;
  Result := 0;
end;

procedure customcontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCanvas',
    custom_control_get_canvas);
  luaclass_add_property_to_table(L, metatable, userdata, 'Canvas', custom_control_get_canvas, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnPaint',
    custom_control_get_on_paint, custom_control_set_on_paint);
end;

procedure initialize_lua_custom_control;
begin
  lua_register(lua_vm, 'customControl_getCanvas', custom_control_get_canvas);
  lua_register(lua_vm, 'customcontrol_getCanvas', custom_control_get_canvas);
end;

initialization
  luaclass_register(TCustomControl, customcontrol_add_meta_data);

end.
