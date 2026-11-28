unit LuaRasterImage;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib;

procedure initialize_lua_raster_image;

implementation

uses LuaHandler, luaclass, LuaGraphic;

function raster_image_get_canvas(L: PLua_State): integer; cdecl;
var
  c: TrasterImage;
begin
  c := luaclass_get_class_object(L);
  luaclass_new_class(L, c.Canvas);
  Result := 1;
end;

function rasterimage_get_pixel_format(L: PLua_State): integer; cdecl;
var
  c: TrasterImage;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(c.PixelFormat));
  Result := 1;
end;

function rasterimage_set_pixel_format(L: PLua_State): integer; cdecl;
var
  c: TrasterImage;
  a: integer;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.PixelFormat := TPixelFormat(lua_tointeger(L, -1));
end;

function rasterimage_get_transparent(L: PLua_State): integer; cdecl;
var
  rasterimage: Trasterimage;
begin
  rasterimage := luaclass_get_class_object(L);
  lua_pushboolean(L, rasterimage.Transparent);
  Result := 1;
end;

function rasterimage_set_transparent(L: PLua_State): integer; cdecl;
var
  rasterimage: Trasterimage;
begin
  Result := 0;
  rasterimage := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    rasterimage.Transparent := lua_toboolean(L, -1);
end;

function rasterimage_gettransparent_color(L: PLua_State): integer; cdecl;
var
  c: TrasterImage;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.transparentColor);
  Result := 1;
end;

function rasterimage_settransparent_color(L: PLua_State): integer; cdecl;
var
  c: TrasterImage;
  a: integer;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.transparentColor := lua_tointeger(L, -1);
end;

function rasterimage_load_from_stream(L: PLua_State): integer; cdecl;
var
  c: TrasterImage;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.LoadFromStream(lua_to_ce_user_data(L, 1));
end;

function rasterimage_save_to_stream(L: PLua_State): integer; cdecl;
var
  c: TrasterImage;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.SaveToStream(lua_to_ce_user_data(L, 1));
end;

procedure rasterimage_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  graphic_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCanvas',
    raster_image_get_canvas);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPixelFormat',
    rasterimage_get_pixel_format);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPixelFormat',
    rasterimage_set_pixel_format);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTransparentColor',
    rasterimage_gettransparent_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setTransparentColor',
    rasterimage_settransparent_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromStream',
    rasterimage_load_from_stream);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToStream',
    rasterimage_save_to_stream);

  luaclass_add_property_to_table(L, metatable, userdata, 'Canvas', raster_image_get_canvas, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'PixelFormat',
    rasterimage_get_pixel_format, rasterimage_set_pixel_format);
  luaclass_add_property_to_table(L, metatable, userdata, 'TransparentColor',
    rasterimage_gettransparent_color, rasterimage_settransparent_color);
end;

procedure initialize_lua_raster_image;
begin
  lua_register(lua_vm, 'rasterimage_getCanvas', raster_image_get_canvas);
  lua_register(lua_vm, 'rasterimage_getPixelFormat', rasterimage_get_pixel_format);
  lua_register(lua_vm, 'rasterimage_setPixelFormat', rasterimage_set_pixel_format);
  lua_register(lua_vm, 'rasterimage_getTransparent', rasterimage_get_transparent);
  lua_register(lua_vm, 'rasterimage_setTransparent', rasterimage_set_transparent);
  lua_register(lua_vm, 'rasterimage_getTransparentColor', rasterimage_gettransparent_color);
  lua_register(lua_vm, 'rasterimage_setTransparentColor', rasterimage_settransparent_color);
end;

initialization
  luaclass_register(TrasterImage, rasterimage_add_meta_data);

end.
