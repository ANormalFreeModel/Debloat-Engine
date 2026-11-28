unit LuaCustomImageList;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, lua, lualib, lauxlib, ImgList, GraphType;

procedure initialize_lua_custom_image_list;

implementation

uses luahandler, luaclass, LuaComponent, LuaCaller, Graphics, Forms, TypInfo;

function create_image_list(L: Plua_State): integer; cdecl;
var
  il: TImageList;
  owner: TComponent;
begin
  if lua_gettop(L) >= 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  il := TImageList.Create(owner);
  luaclass_new_class(L, il);
  Result := 1;
end;

function customimagelist_draw(L: PLua_State): integer; cdecl;
var
  c: TCustomImageList;
  canvas: tcanvas;
  x, y: integer;
  index: integer;
begin

  Result := 0;
  c := luaclass_get_class_object(L);

  if lua_gettop(L) >= 4 then
  begin
    canvas := lua_to_ce_user_data(L, 1);
    x := lua_tointeger(L, 2);
    y := lua_tointeger(L, 3);
    index := lua_tointeger(L, 4);

    c.DrawForPPI(canvas, x, y, index, c.Width, screen.PixelsPerInch, 1);
  end;
end;

function customimagelist_get_bitmap(L: PLua_State): integer; cdecl;
var
  c: TCustomImageList;
  index: integer;
  image: tcustombitmap;
  effect: TGraphicsDrawEffect;
begin

  Result := 0;
  c := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    index := lua_tointeger(L, 1);
    image := lua_touserdata(L, 2);

    if lua_gettop(L) >= 3 then
    begin
      if lua_isinteger(L, 3) then
        effect := TGraphicsDrawEffect(lua_tointeger(L, 3))
      else
        effect := TGraphicsDrawEffect(GetEnumValue(typeinfo(TGraphicsDrawEffect), lua_ToString(L, 3)));
    end
    else
      effect := gdeNormal;

    c.GetBitmap(index, image, effect);
  end;
end;

function customimagelist_add(L: PLua_State): integer; cdecl;
var
  c: TCustomImageList;
  i: integer;
  img, mask: TCustomBitmap;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_Gettop(L) >= 1 then
  begin
    img := lua_to_ce_user_data(L, 1);

    if lua_Gettop(L) >= 2 then
      mask := lua_to_ce_user_data(L, 2)
    else
      mask := nil;

    lua_pushinteger(L, c.Add(img, mask));
    Result := 1;
  end;
end;

function customimagelist_get_count(L: PLua_State): integer; cdecl;
var
  c: TCustomImageList;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.Count);
  Result := 1;
end;

procedure customimagelist_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', customimagelist_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'draw', customimagelist_draw);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBitmap',
    customimagelist_get_bitmap);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', customimagelist_get_count, nil);
end;

procedure initialize_lua_custom_image_list;
begin
  lua_register(lua_vm, 'createImageList', create_image_list);
end;

initialization
  luaclass_register(TCustomImageList, customimagelist_add_meta_data);

end.
