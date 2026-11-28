unit LuaImage;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, ExtCtrls;

procedure initialize_lua_image;

implementation

uses luaclass, luahandler, LuaGraphicControl, pluginexports;

function createImage(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f, p: pointer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    f := lua_to_ce_user_data(L, -1);
    p := ce_create_image(f);

    lua_pop(L, lua_gettop(L));

    luaclass_new_class(L, p);
    Result := 1;
  end else
    lua_pop(L, lua_gettop(L));
end;

function image_load_image_from_file(L: Plua_State): integer; cdecl;
var
  i: timage;
  filename: pchar;
begin
  Result := 0;
  i := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    filename := lua.lua_tostring(L, -1);
    try
      i.Picture.LoadFromFile(filename);
      lua_pushboolean(L, True);
    except
      lua_pushboolean(L, False);
    end;
    Result := 1;
  end;
end;

function image_get_stretch(L: Plua_State): integer; cdecl;
var
  i: timage;
begin
  i := luaclass_get_class_object(L);
  lua_pushboolean(L, i.Stretch);
  Result := 1;
end;

function image_set_stretch(L: Plua_State): integer; cdecl;
var
  i: timage;
begin
  Result := 0;
  i := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    i.Stretch := lua_toboolean(L, -1);
end;

function image_get_transparent(L: Plua_State): integer; cdecl;
var
  i: timage;
begin
  i := luaclass_get_class_object(L);
  lua_pushboolean(L, i.Transparent);
  Result := 1;
end;

function image_set_transparent(L: Plua_State): integer; cdecl;
var
  i: timage;
begin
  Result := 0;
  i := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    i.Transparent := lua_toboolean(L, -1);
end;

function image_get_canvas(L: PLua_State): integer; cdecl;
var
  i: timage;
begin
  i := luaclass_get_class_object(L);
  luaclass_new_class(L, i.Canvas);
  Result := 1;
end;

function image_get_picture(L: PLua_State): integer; cdecl;
var
  i: timage;
begin
  i := luaclass_get_class_object(L);
  luaclass_new_class(L, i.Picture);
  Result := 1;
end;

function image_set_picture(L: PLua_State): integer; cdecl;
var
  i: timage;
begin
  i := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    i.Picture := lua_to_ce_user_data(L, 1);

  Result := 1;
end;

procedure image_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  graphiccontrol_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadImageFromFile',
    image_load_image_from_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setTransparent',
    image_set_transparent);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTransparent',
    image_get_transparent);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setStretch', image_set_stretch);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getStretch', image_get_stretch);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCanvas', image_get_canvas);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPicture', image_get_picture);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPicture', image_set_picture);

  luaclass_add_property_to_table(L, metatable, userdata, 'Canvas', image_get_canvas, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Transparent',
    image_get_transparent, image_set_transparent);
  luaclass_add_property_to_table(L, metatable, userdata, 'Stretch', image_get_stretch,
    image_set_stretch);
  luaclass_add_property_to_table(L, metatable, userdata, 'Picture', image_get_picture,
    image_set_picture);
end;

procedure initialize_lua_image;
begin
  lua_register(lua_vm, 'createImage', createImage);
  lua_register(lua_vm, 'image_loadImageFromFile', image_load_image_from_file);
  lua_register(lua_vm, 'image_transparent', image_set_transparent);
  lua_register(lua_vm, 'image_stretch', image_set_stretch);
  lua_register(lua_vm, 'image_getCanvas', image_get_canvas);
  lua_register(lua_vm, 'image_getPicture', image_get_picture);
end;

initialization
  luaclass_register(TCustomImage, image_add_meta_data);

end.
