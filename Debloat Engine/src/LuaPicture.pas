unit LuaPicture;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib, LuaHandler;

procedure initialize_lua_picture;

implementation

uses luaclass, LuaObject;

function create_picture(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, TPicture.Create);
  Result := 1;
end;

function picture_load_from_file(L: PLua_State): integer; cdecl;
var
  picture: Tpicture;
begin
  Result := 0;
  picture := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    try
      picture.LoadFromFile(Lua_ToString(L, -1));
      lua_pushboolean(L, True);
      Result := 1;
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.Message);
        Result := 2;
      end;

    end;
  end;
end;

function picture_save_to_file(L: PLua_State): integer; cdecl;
var
  picture: Tpicture;
begin
  Result := 0;
  picture := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    picture.SaveToFile(Lua_ToString(L, 1));
end;

function picture_load_from_stream(L: PLua_State): integer; cdecl;
var
  param_start, paramcount: integer;
  picture: Tpicture;
  stream: TStream;
  ext: string;
begin
  Result := 0;
  picture := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 1 then
  begin
    stream := lua_to_ce_user_data(L, param_start);

    if param_start = 2 then
      stream.Position := 0;

    try
      if paramcount = 2 then
      begin
        ext := Lua_ToString(L, param_start + 1);
        picture.LoadFromStreamWithFileExt(stream, ext);
      end
      else
      if paramcount = 1 then
        picture.LoadFromStream(stream);

      lua_pushboolean(L, True);
      Result := 1;
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.message);
        Result := 2;
      end;
    end;
  end;
end;

function picture_assign(L: PLua_State): integer; cdecl;
var
  picture, picture2: Tpicture;
begin
  Result := 0;
  picture := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    picture2 := lua_to_ce_user_data(L, -1);
    picture.Assign(picture2);
  end;
end;

function picture_get_icon(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, TPicture(luaclass_get_class_object(L)).Icon);
  Result := 1;
end;

function picture_set_icon(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TPicture(luaclass_get_class_object(L)).Icon := lua_to_ce_user_data(L, 1);
end;

function picture_get_graphic(L: PLua_State): integer; cdecl;
var
  picture: Tpicture;
begin
  picture := luaclass_get_class_object(L);
  luaclass_new_class(L, picture.Graphic);
  Result := 1;
end;

function picture_set_graphic(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TPicture(luaclass_get_class_object(L)).Graphic := lua_to_ce_user_data(L, 1);
end;

function picture_get_png(L: PLua_State): integer; cdecl;
var
  picture: Tpicture;
begin
  picture := luaclass_get_class_object(L);
  luaclass_new_class(L, picture.PNG);
  Result := 1;
end;

function picture_set_png(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TPicture(luaclass_get_class_object(L)).PNG := lua_to_ce_user_data(L, 1);
end;

function picture_get_bitmap(L: PLua_State): integer; cdecl;
var
  picture: Tpicture;
begin
  picture := luaclass_get_class_object(L);
  luaclass_new_class(L, picture.Bitmap);
  Result := 1;
end;

function picture_set_bitmap(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TPicture(luaclass_get_class_object(L)).Bitmap := lua_to_ce_user_data(L, 1);
end;

function picture_get_jpeg(L: PLua_State): integer; cdecl;
var
  picture: Tpicture;
begin
  picture := luaclass_get_class_object(L);
  luaclass_new_class(L, picture.Jpeg);
  Result := 1;
end;

function picture_set_jpeg(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TPicture(luaclass_get_class_object(L)).Jpeg := lua_to_ce_user_data(L, 1);
end;

procedure picture_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata,
    'loadFromFile', picture_load_from_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile', picture_save_to_file);

  luaclass_add_class_function_to_table(L, metatable, userdata,
    'loadFromStream', picture_load_from_stream);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'assign', picture_assign);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getGraphic', picture_get_graphic);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPNG', picture_get_png);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBitmap', picture_get_bitmap);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getJpeg', picture_get_jpeg);

  luaclass_add_property_to_table(L, metatable, userdata, 'Graphic',
    picture_get_graphic, picture_set_graphic);
  luaclass_add_property_to_table(L, metatable, userdata, 'PNG', picture_get_png, picture_set_png);
  luaclass_add_property_to_table(L, metatable, userdata, 'Bitmap', picture_get_bitmap,
    picture_set_bitmap);
  luaclass_add_property_to_table(L, metatable, userdata, 'Jpeg', picture_get_jpeg,
    picture_set_jpeg);
  luaclass_add_property_to_table(L, metatable, userdata, 'Icon', picture_get_icon,
    picture_set_icon);
end;

procedure initialize_lua_picture;
var
  x: TPicture;
begin
  lua_register(lua_vm, 'createPicture', create_picture);
  lua_register(lua_vm, 'picture_loadFromFile', picture_load_from_file);
  lua_register(lua_vm, 'picture_loadFromStream', picture_load_from_stream);
  lua_register(lua_vm, 'picture_assign', picture_assign);
  lua_register(lua_vm, 'picture_getGraphic', picture_get_graphic);

  lua_register(lua_vm, 'picture_getPNG', picture_get_png);
  lua_register(lua_vm, 'picture_getBitmap', picture_get_bitmap);
  lua_register(lua_vm, 'picture_getJpeg', picture_get_jpeg);

end;

initialization
  luaclass_register(TPicture, picture_add_meta_data);

end.
