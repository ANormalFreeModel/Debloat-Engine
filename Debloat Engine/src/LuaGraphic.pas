unit LuaGraphic;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib, LuaHandler;

procedure initialize_lua_graphic;
procedure graphic_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luaclass, LuaObject;

function graphic_get_width(L: PLua_State): integer; cdecl;
var
  graphic: TGraphic;
begin
  graphic := luaclass_get_class_object(L);
  lua_pushinteger(L, graphic.Width);
  Result := 1;
end;

function graphic_set_width(L: PLua_State): integer; cdecl;
var
  graphic: TGraphic;
begin
  Result := 0;
  graphic := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    graphic.Width := lua_tointeger(L, 1);
end;

function graphic_get_height(L: PLua_State): integer; cdecl;
var
  graphic: TGraphic;
begin
  graphic := luaclass_get_class_object(L);
  lua_pushinteger(L, graphic.Height);
  Result := 1;
end;

function graphic_set_height(L: PLua_State): integer; cdecl;
var
  graphic: TGraphic;
begin
  Result := 0;
  graphic := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    graphic.Height := lua_tointeger(L, 1);
end;

function graphic_get_transparent(L: PLua_State): integer; cdecl;
var
  graphic: TGraphic;
begin
  graphic := luaclass_get_class_object(L);
  lua_pushboolean(L, graphic.Transparent);
  Result := 1;
end;

function graphic_set_transparent(L: PLua_State): integer; cdecl;
var
  graphic: TGraphic;
begin
  Result := 0;
  graphic := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    graphic.Transparent := lua_toboolean(L, 1);
end;

function graphic_load_from_file(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    tgraphic(luaclass_get_class_object(L)).LoadFromFile(Lua_ToString(L, 1));
end;

function graphic_save_to_file(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    tgraphic(luaclass_get_class_object(L)).SaveToFile(Lua_ToString(L, 1));
end;

procedure graphic_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWidth', graphic_get_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setWidth', graphic_set_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getHeight', graphic_get_height);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setHeight', graphic_set_height);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTransparent',
    graphic_get_transparent);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setTransparent',
    graphic_set_transparent);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromFile',
    graphic_load_from_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile', graphic_save_to_file);

  luaclass_add_property_to_table(L, metatable, userdata, 'Width', graphic_get_width,
    graphic_set_width);
  luaclass_add_property_to_table(L, metatable, userdata, 'Height', graphic_get_height,
    graphic_set_height);
  luaclass_add_property_to_table(L, metatable, userdata, 'Transparent',
    graphic_get_transparent, graphic_set_transparent);
end;

procedure initialize_lua_graphic;
begin
  lua_register(lua_vm, 'graphic_getWidth', graphic_get_width);
  lua_register(lua_vm, 'graphic_setWidth', graphic_set_width);
  lua_register(lua_vm, 'graphic_getHeight', graphic_get_height);
  lua_register(lua_vm, 'graphic_setHeight', graphic_set_height);

end;

initialization
  luaclass_register(TGraphic, graphic_add_meta_data);

end.
