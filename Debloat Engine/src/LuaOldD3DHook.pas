unit LuaOldD3DHook;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, lua, lualib, lauxlib;

procedure initialize_lua_old_d3d_hook;

implementation

{$ifdef windows}

uses d3dhookUnit, LuaCaller, LuaHandler, LuaClass;

function d3dhook_get_width(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  d: td3d_hook;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    d:=lua_to_ce_user_data(L,-parameters);
    lua_pop(L, parameters);

    d:=safed3dhook;
    if d<>nil then
    begin
      lua_pushinteger(L, d.getWidth);
      result:=1;
    end;

  end else lua_pop(L, parameters);
end;

function d3dhook_get_height(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  d: td3d_hook;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    d:=lua_to_ce_user_data(L,-parameters);
    lua_pop(L, parameters);

    d:=safed3dhook;
    if d<>nil then
    begin
      lua_pushinteger(L, d.getHeight);
      result:=1;
    end;

  end else lua_pop(L, parameters);
end;

function d3dhook_initialize_hook(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  size: integer;
  hookwindow: boolean;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters>=1 then
    size:=lua_tointeger(L, -parameters)
  else
    size:=16*1024*1024;

  if parameters>=2 then
    hookwindow:=lua_toboolean(L, -parameters+1)
  else
    hookwindow:=true;

  lua_pop(L, parameters);

  lua_pushboolean(L, safed3dhook(size, hookwindow)<>nil);
  result:=1;
end;

function d3dhook_on_key(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  f: integer;
  routine: string;

  lc: t_lua_caller;
  m: td3d_key_down_event;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    if d3d_hook<>nil then
    begin

      cleanup_lua_call(TMethod(d3d_hook.onKeyDown));
      d3d_hook.onKeyDown:=nil;

      if lua_isfunction(L,1) then
      begin
        f:=luaL_ref(L,LUA_REGISTRYINDEX);

        lc:=t_lua_caller.create;
        lc.luaroutineIndex:=f;
        d3d_hook.onKeyDown:=lc.d3d_key_down_event;
      end
      else
      if lua_isstring(L,1) then
      begin
        routine:=lua_tostring(L,1);
        lc:=t_lua_caller.create;
        lc.luaroutine:=routine;
        d3d_hook.onKeyDown:=lc.d3d_key_down_event;
      end;

    end;
  end;

  lua_pop(L, lua_gettop(L));
end;

function d3dhook_on_click(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    if d3d_hook<>nil then
    begin
      cleanup_lua_call(TMethod(d3d_hook.onClick));
      d3d_hook.onClick:=nil;

      if lua_isfunction(L,1) then
      begin
        f:=luaL_ref(L,LUA_REGISTRYINDEX);

        lc:=t_lua_caller.create;
        lc.luaroutineIndex:=f;
        d3d_hook.OnClick:=lc.d3d_click_event;
      end
      else
      if lua_isstring(L,1) then
      begin
        routine:=lua_tostring(L,1);
        lc:=t_lua_caller.create;
        lc.luaroutine:=routine;
        d3d_hook.OnClick:=lc.d3d_click_event;
      end;

    end;
  end;

  lua_pop(L, lua_gettop(L));
end;

function d3dhook_begin_update(L: PLua_State): integer; cdecl;
var
  d: td3d_hook;
begin
  result:=0;
  lua_pop(L, lua_gettop(L));
  d:=safed3dhook;
  if d<>nil then
  begin
    d.begin_command_list_update;
    d.begin_texture_update;
  end;
end;

function d3dhook_end_update(L: PLua_State): integer; cdecl;
var
  d: td3d_hook;
begin
  result:=0;
  lua_pop(L, lua_gettop(L));
  d:=safed3dhook;
  if d<>nil then
  begin
    d.end_texture_update;
    d.end_command_list_update;
  end;
end;

function d3dhook_set_disabled_z_buffer(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  d: td3d_hook;
  state: boolean;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    state:=lua_toboolean(L, -parameters);

    lua_pop(L, parameters);

    d:=safed3dhook;
    if d<>nil then
      d.set_disabled_z_buffer(state);

  end else lua_pop(L, parameters);
end;

function d3dhook_set_wireframe_mode(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  d: td3d_hook;
  state: boolean;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    state:=lua_toboolean(L, -parameters);

    lua_pop(L, parameters);

    d:=safed3dhook;
    if d<>nil then
      d.set_wireframe_mode(state);

  end else lua_pop(L, parameters);
end;

function d3dhook_set_mouse_clip(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  d: td3d_hook;
  state: boolean;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    state:=lua_toboolean(L, -parameters);

    lua_pop(L, parameters);

    d:=safed3dhook;
    if d<>nil then
      d.set_mouse_clip(state);

  end else lua_pop(L, parameters);
end;

function d3dhook_enable_console(L: PLua_State): integer; cdecl;
var
  d: td3d_hook;
  parameters: integer;
  key: dword;
begin
  result:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    key:=lua_tointeger(L, 1);

    lua_pop(L, parameters);

    d:=safed3dhook;
    if d<>nil then
      d.enable_console(key);

  end else lua_pop(L, parameters);
end;

function d3dhook_create_texture(L: PLua_State): integer; cdecl;
var parameters: integer;
  o: TObject;
  s: string;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    safed3dhook;

    if d3d_hook<>nil then
    begin

      if lua_isuserdata(L,1) then
      begin

        o:=lua_to_ce_user_data(L,1);
        lua_pop(L, parameters);

        if (o is TPicture) then
        begin
          luaclass_new_class(L, d3d_hook.createTexture(tpicture(o)));
          result:=1;
        end;
      end
      else
      if lua_isstring(L,1) then
      begin

        try
          s:=Lua_ToString(L,1);
          lua_pop(L, parameters);

          luaclass_new_class(L, d3d_hook.createTexture(s));
          result:=1;
        except
        end;
      end;
    end
    else
      lua_pop(L, parameters);
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_texture_get_height(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  t: td3d_hook_texture;
begin
  result:=0;
  if lua_gettop(L)=1 then
  begin
    t:=lua_to_ce_user_data(L,1);
    lua_pop(L, lua_gettop(L));
    lua_pushinteger(L, t.height);
    result:=1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function d3dhook_texture_get_width(L: PLua_State): integer; cdecl;
var
  t: td3d_hook_texture;
begin
  result:=0;
  if lua_gettop(L)=1 then
  begin
    t:=lua_to_ce_user_data(L,1);

    lua_pop(L, lua_gettop(L));
    lua_pushinteger(L, t.width);
    result:=1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function d3dhook_texture_load_texture_by_picture(L: PLua_State): integer; cdecl;
var
  t: td3d_hook_texture;
  p: TPicture;
begin
  result:=0;
  if lua_gettop(L)>=2 then
  begin
    t:=lua_to_ce_user_data(L,1);
    p:=lua_to_ce_user_data(L,2);
    lua_pop(L, lua_gettop(L));

    t.load_texture_by_picture(p);
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function d3dhook_create_fontmap(L: PLua_State): integer; cdecl;
var parameters: integer;
  f: TFont;
  s: string;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    f:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    safed3dhook;

    if d3d_hook<>nil then
    begin
      luaclass_new_class(L, d3d_hook.create_font_map(f));
      result:=1;
    end;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_fontmap_get_text_width(L: PLua_State): integer; cdecl;
var parameters: integer;
  fm: td3d_hook_fontmap;
  s: string;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    fm:=lua_to_ce_user_data(L,1);
    s:=Lua_ToString(L,2);
    lua_pop(L, parameters);

    lua_pushinteger(L, fm.calculate_font_width(s));
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_fontmap_change_font(L: PLua_State): integer; cdecl;
var parameters: integer;
  f: TFont;
  fm: td3d_hook_fontmap;
  s: string;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    fm:=lua_to_ce_user_data(L,1);
    f:=lua_to_ce_user_data(L,2);
    lua_pop(L, parameters);

    fm.ChangeFont(f);
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_renderobject_get_x(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushnumber(L, r.x);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_renderobject_set_x(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
  v: single;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_tonumber(L,2);
    r.x:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_renderobject_get_y(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushnumber(L, r.y);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_renderobject_set_y(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
  v: single;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_tonumber(L,2);
    r.y:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_renderobject_get_alphablend(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushnumber(L, r.Alphablend);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_renderobject_set_alphablend(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
  v: single;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_tonumber(L,2);
    r.Alphablend:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_renderobject_get_visible(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushboolean(L, r.Visible);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_renderobject_set_visible(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
  v: boolean;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_toboolean(L,2);
    r.Visible:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_renderobject_get_z_order(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushinteger(L, r.ZOrder);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_renderobject_set_z_order(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_render_object;
  v: integer;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_tointeger(L,2);
    r.ZOrder:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_create_sprite(L: PLua_State): integer; cdecl;
var parameters: integer;
  t: td3d_hook_texture;
  s: string;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    t:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    luaclass_new_class(L, d3d_hook.create_sprite(t));
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_sprite_get_width(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_sprite;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushinteger(L, r.Width);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_sprite_set_width(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_sprite;
  v: integer;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_tointeger(L,2);
    r.Width:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_sprite_get_height(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_sprite;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushinteger(L, r.Height);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_sprite_set_height(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_sprite;
  v: integer;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_tointeger(L,2);
    r.Height:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_sprite_get_texture(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_sprite;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    luaclass_new_class(L, r.Texture);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_sprite_set_texture(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_sprite;
  v: td3d_hook_texture;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_to_ce_user_data(L,2);
    r.Texture:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_create_text_container(L: PLua_State): integer; cdecl;
var parameters: integer;
  fm: td3d_hook_fontmap;
  x,y: single;
  text: string;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=4 then
  begin
    fm:=lua_to_ce_user_data(L,1);
    x:=lua_tonumber(L,2);
    y:=lua_tonumber(L,3);
    text:=Lua_ToString(L,4);
    lua_pop(L, parameters);

    luaclass_new_class(L, d3d_hook.create_text_container(fm,x,y,text));
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_text_container_get_fontmap(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_text_container;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    luaclass_new_class(L, r.Fontmap);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_text_container_set_fontmap(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_text_container;
  v: td3d_hook_fontmap;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=lua_to_ce_user_data(L,2);
    r.Fontmap:=v;
  end;

  lua_pop(L, parameters);
end;

function d3dhook_text_container_gettext(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_text_container;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=1 then
  begin
    r:=lua_to_ce_user_data(L,1);
    lua_pop(L, parameters);

    lua_pushstring(L, r.Text);
    result:=1;
  end
  else
    lua_pop(L, parameters);
end;

function d3dhook_text_container_settext(L: PLua_State): integer; cdecl;
var parameters: integer;
  r: td3d_hook_text_container;
  v: string;
begin
  result:=0;
  parameters:=lua_gettop(L);

  if parameters>=2 then
  begin
    r:=lua_to_ce_user_data(L,1);
    v:=Lua_ToString(L,2);
    r.text:=v;
  end;

  lua_pop(L, parameters);
end;

{$endif}

procedure initialize_lua_old_d3d_hook;
begin
  {$ifdef windows}
  lua_register(lua_vm, 'd3dhook_initializeHook', d3dhook_initialize_hook);
  lua_register(lua_vm, 'd3dhook_onClick', d3dhook_on_click);
  lua_register(lua_vm, 'd3dhook_onKey', d3dhook_on_key);
  lua_register(lua_vm, 'd3dhook_beginUpdate', d3dhook_begin_update);
  lua_register(lua_vm, 'd3dhook_endUpdate', d3dhook_end_update);
  lua_register(lua_vm, 'd3dhook_getWidth', d3dhook_get_width);
  lua_register(lua_vm, 'd3dhook_getHeight', d3dhook_get_height);
  lua_register(lua_vm, 'd3dhook_setDisabledZBuffer', d3dhook_set_disabled_z_buffer);
  lua_register(lua_vm, 'd3dhook_setWireframeMode', d3dhook_set_wireframe_mode);
  lua_register(lua_vm, 'd3dhook_setMouseClip', d3dhook_set_mouse_clip);
  lua_register(lua_vm, 'd3dhook_enableConsole', d3dhook_enable_console);

  lua_register(lua_vm, 'd3dhook_createTexture', d3dhook_create_texture);
  lua_register(lua_vm, 'd3dhook_texture_getHeight', d3dhook_texture_get_height);
  lua_register(lua_vm, 'd3dhook_texture_getWidth', d3dhook_texture_get_width);
  lua_register(lua_vm, 'd3dhook_texture_loadTextureByPicture', d3dhook_texture_load_texture_by_picture);

  lua_register(lua_vm, 'd3dhook_createFontmap', d3dhook_create_fontmap);
  lua_register(lua_vm, 'd3dhook_fontmap_changeFont', d3dhook_fontmap_change_font);
  lua_register(lua_vm, 'd3dhook_fontmap_getTextWidth', d3dhook_fontmap_get_text_width);

  lua_register(lua_vm, 'd3dhook_renderobject_getX', d3dhook_renderobject_get_x);
  lua_register(lua_vm, 'd3dhook_renderobject_setX', d3dhook_renderobject_set_x);
  lua_register(lua_vm, 'd3dhook_renderobject_getY', d3dhook_renderobject_get_y);
  lua_register(lua_vm, 'd3dhook_renderobject_setY', d3dhook_renderobject_set_y);
  lua_register(lua_vm, 'd3dhook_renderobject_getAlphablend', d3dhook_renderobject_get_alphablend);
  lua_register(lua_vm, 'd3dhook_renderobject_setAlphablend', d3dhook_renderobject_set_alphablend);
  lua_register(lua_vm, 'd3dhook_renderobject_getVisible', d3dhook_renderobject_get_visible);
  lua_register(lua_vm, 'd3dhook_renderobject_setVisible', d3dhook_renderobject_set_visible);
  lua_register(lua_vm, 'd3dhook_renderobject_getZOrder', d3dhook_renderobject_get_z_order);
  lua_register(lua_vm, 'd3dhook_renderobject_setZOrder', d3dhook_renderobject_set_z_order);

  lua_register(lua_vm, 'd3dhook_createSprite', d3dhook_create_sprite);
  lua_register(lua_vm, 'd3dhook_sprite_getWidth', d3dhook_sprite_get_width);
  lua_register(lua_vm, 'd3dhook_sprite_setWidth', d3dhook_sprite_set_width);
  lua_register(lua_vm, 'd3dhook_sprite_getHeight', d3dhook_sprite_get_height);
  lua_register(lua_vm, 'd3dhook_sprite_setHeight', d3dhook_sprite_set_height);
  lua_register(lua_vm, 'd3dhook_sprite_getTexture', d3dhook_sprite_get_texture);
  lua_register(lua_vm, 'd3dhook_sprite_setTexture', d3dhook_sprite_set_texture);

  lua_register(lua_vm, 'd3dhook_createTextContainer', d3dhook_create_text_container);
  lua_register(lua_vm, 'd3dhook_textcontainer_getFontMap', d3dhook_text_container_get_fontmap);
  lua_register(lua_vm, 'd3dhook_textcontainer_setFontMap', d3dhook_text_container_set_fontmap);
  lua_register(lua_vm, 'd3dhook_textcontainer_getText', d3dhook_text_container_gettext);
  lua_register(lua_vm, 'd3dhook_textcontainer_setText', d3dhook_text_container_settext);
  {$endif}
end;

end.
