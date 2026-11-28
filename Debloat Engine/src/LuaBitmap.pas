unit LuaBitmap;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib, LuaHandler;   ;

procedure initialize_lua_bitmap;

implementation

procedure initialize_lua_bitmap;
begin
  lua_register(lua_vm, 'pen_getColor', pen_get_color);
  lua_register(lua_vm, 'pen_setColor', pen_set_color);
  lua_register(lua_vm, 'pen_getWidth', pen_get_width);
  lua_register(lua_vm, 'pen_setWidth', pen_set_width);

end;

end.
