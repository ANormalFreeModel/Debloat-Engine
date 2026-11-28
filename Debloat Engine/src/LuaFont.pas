unit LuaFont;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib, LuaHandler;

procedure initialize_lua_font;

implementation

uses mainunit, LuaClass, LuaObject;

function createFont(L: Plua_State): integer; cdecl;
var
  f: TFont;
begin
  Result := 0;
  lua_pop(L, lua_gettop(L));
  f := TFont.Create;
  f.Assign(mainform.font);
  luaclass_new_class(L, f);
  Result := 1;
end;

function font_get_color(L: PLua_State): integer; cdecl;
var
  Font: TFont;
begin
  Font := luaclass_get_class_object(L);
  lua_pushinteger(L, Font.Color);
  Result := 1;
end;

function font_set_color(L: PLua_State): integer; cdecl;
var
  Font: TFont;
begin
  Font := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    Font.color := lua_tointeger(L, -1);
  Result := 0;
end;

function font_get_size(L: PLua_State): integer; cdecl;
var
  Font: TFont;
begin
  Font := luaclass_get_class_object(L);
  lua_pushinteger(L, Font.Size);
  Result := 1;
end;

function font_set_size(L: PLua_State): integer; cdecl;
var
  Font: TFont;
begin
  Font := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    Font.Size := lua_tointeger(L, -1);
  Result := 0;
end;

function font_get_name(L: PLua_State): integer; cdecl;
var
  Font: TFont;
begin
  Font := luaclass_get_class_object(L);
  lua_pushstring(L, Font.Name);
  Result := 1;
end;

function font_set_name(L: PLua_State): integer; cdecl;
var
  Font: TFont;
begin
  Font := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    Font.Name := Lua_ToString(L, -1);
  Result := 0;
end;

function Font_assign(L: PLua_State): integer; cdecl;
var
  Font: TFont;
begin
  Font := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    Font.Assign(lua_to_ce_user_data(L, 1));

  Result := 0;
end;

procedure font_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSize', font_get_size);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setSize', font_set_size);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getName', font_get_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setName', font_set_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getColor', font_get_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setColor', font_set_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'assign', font_assign);

  luaclass_add_property_to_table(L, metatable, userdata, 'Size', font_get_size, font_set_size);
  luaclass_add_property_to_table(L, metatable, userdata, 'Name', font_get_name, font_set_name);
  luaclass_add_property_to_table(L, metatable, userdata, 'Color', font_get_color, font_set_color);
end;

procedure initialize_lua_font;
begin

  lua_register(lua_vm, 'createFont', createFont);
  lua_register(lua_vm, 'font_getSize', font_get_size);
  lua_register(lua_vm, 'font_setSize', font_set_size);
  lua_register(lua_vm, 'font_getName', font_get_name);
  lua_register(lua_vm, 'font_setName', font_set_name);
  lua_register(lua_vm, 'font_getColor', font_get_color);
  lua_register(lua_vm, 'font_setColor', font_set_color);
end;

initialization
  luaclass_register(TFont, font_add_meta_data);

end.
