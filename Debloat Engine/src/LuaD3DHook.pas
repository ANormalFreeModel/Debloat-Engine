unit LuaD3DHook;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, Graphics;

procedure initialize_lua_d3d_hook;

implementation

{$ifdef windows}
uses luaclass, luahandler, d3dhookUnit, LuaObject;

function create_d3d_hook(L: PLua_State): integer; cdecl;
var
  size: integer;
  hookwindow: boolean;
begin

  size:=16*1024*1024;
  hookwindow:=true;

  if lua_gettop(L)=1 then
    size:=lua_tointeger(L, 1);

  if lua_gettop(L)=2 then
    hookwindow:=lua_toboolean(L, 2);

  luaclass_new_class(L, safed3dhook(size, hookwindow));
  result:=1;
end;

function d3dhook_begin_update(L: PLua_State): integer; cdecl;
var d: td3d_hook;
begin
  d:=luaclass_get_class_object(L);
  d.begin_command_list_update;
  d.begin_texture_update;
  result:=0;
end;

function d3dhook_end_update(L: PLua_State): integer; cdecl;
var d: td3d_hook;
begin
  d:=luaclass_get_class_object(L);
  d.end_texture_update;
  d.end_command_list_update;

  result:=0;
end;

function d3dhook_enable_console(L: PLua_State): integer; cdecl;
var d: td3d_hook;
    k: dword;
begin
  d:=luaclass_get_class_object(L);
  if lua_gettop(L)=1 then
    k:=lua_tointeger(L, 1)
  else
    k:=$c0;

  d.enable_console(k);

  result:=0;
end;

function d3dhook_create_texture(L: PLua_State): integer; cdecl;
var
  d: td3d_hook;
  o: TObject;
  s: string;

  p: TPicture;
begin
  d:=luaclass_get_class_object(L);
  result:=0;
  if lua_gettop(L)>=1 then
  begin

    if lua_isuserdata(L,1) then
    begin

      o:=lua_to_ce_user_data(L,1);
      if (o is TPicture) then
      begin
        if lua_gettop(L)=2 then
        begin

          p:=tpicture.create;
          p.png.PixelFormat:=pf32bit;
          p.png.Transparent:=true;
          p.png.TransparentColor:=lua_tointeger(L, 2);
          p.png.width:=tpicture(o).Width;
          p.png.Height:=tpicture(o).height;

          p.png.canvas.CopyRect(rect(0,0,tpicture(o).Width,tpicture(o).Height), tpicture(o).bitmap.canvas, rect(0,0,tpicture(o).Width,tpicture(o).Height));

          fix_alpha(p.png);
          luaclass_new_class(L, d.createTexture(p));
          p.free;
        end
        else
          luaclass_new_class(L, d.createTexture(tpicture(o)));
        result:=1;
      end;
    end
    else
    if lua_isstring(L,1) then
    begin

      try
        s:=Lua_ToString(L,1);
        luaclass_new_class(L, d.createTexture(s));
        result:=1;
      except
      end;
    end;

  end
end;

function d3dhook_create_fontmap(L: PLua_State): integer; cdecl;
var
  f: TFont;
  s: string;
  d: td3d_hook;
begin
  result:=0;

  d:=luaclass_get_class_object(L);
  if lua_gettop(L)=1 then
  begin
    f:=lua_to_ce_user_data(L,1);
    luaclass_new_class(L, d.create_font_map(f));
    result:=1;
  end;
end;

function d3dhook_create_sprite(L: PLua_State): integer; cdecl;
var parameters: integer;
  t: td3d_hook_texture;
  s: string;
  d: td3d_hook;
begin
  result:=0;
  d:=luaclass_get_class_object(L);

  if lua_gettop(L)=1 then
  begin
    t:=lua_to_ce_user_data(L,1);
    luaclass_new_class(L, d.create_sprite(t));
    result:=1;
  end;
end;

function d3dhook_create_text_container(L: PLua_State): integer; cdecl;
var
  fm: td3d_hook_fontmap;
  x,y: single;
  text: string;
  d: td3d_hook;
begin
  result:=0;
  d:=luaclass_get_class_object(L);

  if lua_gettop(L)=4 then
  begin
    fm:=lua_to_ce_user_data(L,1);
    x:=lua_tonumber(L,2);
    y:=lua_tonumber(L,3);
    text:=Lua_ToString(L,4);
    luaclass_new_class(L, d3d_hook.create_text_container(fm,x,y,text));
    result:=1;
  end;
end;

procedure d3dhook_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginUpdate', d3dhook_begin_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endUpdate', d3dhook_end_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enableConsole', d3dhook_enable_console);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'createTexture', d3dhook_create_texture);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'createFontmap', d3dhook_create_fontmap);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'createTextContainer', d3dhook_create_text_container);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'createSprite', d3dhook_create_sprite);

end;

function d3dhook_texture_load_texture_by_picture(L: PLua_State): integer; cdecl;
var t: td3d_hook_texture;
  p: tpicture;
begin
  result:=0;
  t:=luaclass_get_class_object(L);
  if lua_gettop(L)=1 then
  begin
    p:=lua_to_ce_user_data(L, 1);
    t.load_texture_by_picture(p);
  end;
end;

procedure d3dhook_texture_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadTextureByPicture', d3dhook_texture_load_texture_by_picture);
end;

function d3dhook_fontmap_get_text_width(L: PLua_State): integer; cdecl;
var
  fm: td3d_hook_fontmap;
  s: string;
begin
  result:=0;
  fm:=luaclass_get_class_object(L);

  if lua_gettop(L)=1 then
  begin
    s:=Lua_ToString(L,1);
    lua_pushinteger(L, fm.calculate_font_width(s));
    result:=1;
  end
end;

function d3dhook_fontmap_change_font(L: PLua_State): integer; cdecl;
var
  f: TFont;
  fm: td3d_hook_fontmap;
  s: string;
begin
  result:=0;
  fm:=luaclass_get_class_object(L);

  if lua_gettop(L)=1 then
  begin
    f:=lua_to_ce_user_data(L,1);
    fm.ChangeFont(f);
  end;
end;

procedure d3dhook_fontmap_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  d3dhook_texture_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'changeFont', d3dhook_fontmap_change_font);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTextWidth', d3dhook_fontmap_get_text_width);
end;

{$endif}

procedure initialize_lua_d3d_hook;
begin
  {$ifdef windows}
  lua_register(lua_vm, 'createD3DHook', create_d3d_hook);
  {$endif}

end;

initialization
  {$ifdef windows}
  luaclass_register(td3d_hook, d3dhook_add_meta_data);
  luaclass_register(td3d_hook_texture, d3dhook_texture_add_meta_data);
  luaclass_register(td3d_hook_fontmap, d3dhook_fontmap_add_meta_data);
  {$endif}

end.
