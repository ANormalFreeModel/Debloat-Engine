unit LuaControl;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, Controls, Menus, Graphics;

procedure initialize_lua_control;
procedure control_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luahandler, pluginexports, LuaCaller, LuaComponent, LuaClass, LuaObject;

function control_repaint(L: PLua_State): integer; cdecl;
begin
  TControl(luaclass_get_class_object(L)).Repaint;
  Result := 0;
end;

function control_update(L: PLua_State): integer; cdecl;
begin
  TControl(luaclass_get_class_object(L)).Update;
  Result := 0;
end;

function control_get_font(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  luaclass_new_class(L, c.font);
  Result := 1;
end;

function control_set_font(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    c.Font := lua_to_ce_user_data(L, -1);

  Result := 0;
end;

function control_set_caption(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.Caption := lua_tostring(L, -1);

  Result := 0;
end;

function control_get_caption(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  lua_pushstring(L, c.Caption);
  Result := 1;
end;

function control_set_left(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    c.left := lua_tointeger(L, 1);

  Result := 0;
end;

function control_get_left(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.left);
  Result := 1;
end;

function control_set_top(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    c.top := lua_tointeger(L, 1);

  Result := 0;
end;

function control_get_top(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.top);
  Result := 1;
end;

function control_set_position(L: Plua_State): integer; cdecl;
var
  c: TControl;
begin
  Result := 0;
  c := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    c.Left := lua_tointeger(L, -2);
    c.Top := lua_tointeger(L, -1);
  end;
end;

function control_get_position(L: PLua_State): integer; cdecl;
var
  c: TControl;
  x, y: integer;
begin
  Result := 0;
  c := luaclass_get_class_object(L);

  lua_pushinteger(L, c.left);
  lua_pushinteger(L, c.top);
  Result := 2;
end;

function control_set_width(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    c.Width := lua_tointeger(L, 1);

  Result := 0;
end;

function control_get_width(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.Width);
  Result := 1;
end;

function control_set_height(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    c.Height := lua_tointeger(L, 1);

  Result := 0;
end;

function control_get_height(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.Height);
  Result := 1;
end;

function control_set_client_width(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    c.ClientWidth := lua_tointeger(L, 1);

  Result := 0;
end;

function control_get_client_width(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.ClientWidth);
  Result := 1;
end;

function control_set_client_height(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    c.ClientHeight := lua_tointeger(L, 1);

  Result := 0;
end;

function control_get_client_height(L: Plua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.ClientHeight);
  Result := 1;
end;

function control_set_size(L: Plua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    c.Width := lua_tointeger(L, -2);
    c.Height := lua_tointeger(L, -1);
  end;
  Result := 0;
end;

function control_get_size(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, c.Width);
  lua_pushinteger(L, c.Height);
  Result := 2;
end;

function control_set_align(L: PLua_State): integer; cdecl;
var
  c: TControl;
  a: integer;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.Align := Talign(lua_tointeger(L, -1));

  Result := 0;
end;

function control_get_align(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(c.Align));
  Result := 1;
end;

function control_set_enabled(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.Enabled := lua_toboolean(L, -1);

  Result := 0;
end;

function control_get_enabled(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  lua_pushboolean(L, c.Enabled);
  Result := 1;
end;

function control_set_visible(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.Visible := lua_toboolean(L, -1);

  Result := 0;
end;

function control_get_visible(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  lua_pushboolean(L, c.Visible);
  Result := 1;
end;

function control_set_color(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.Color := Tcolor(lua_tointeger(L, -1));

  Result := 0;
end;

function control_get_color(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(c.color));
  Result := 1;
end;

function control_get_rgb_color(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(c.GetRGBColorResolvingParent));
  Result := 1;
end;

function control_set_parent(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.Parent := lua_to_ce_user_data(L, -1);

  Result := 0;
end;

function control_get_parent(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  luaclass_new_class(L, c.parent);
  Result := 1;
end;

function control_set_popup_menu(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.PopupMenu := lua_to_ce_user_data(L, -1);

  Result := 0;
end;

function control_get_popup_menu(L: PLua_State): integer; cdecl;
var
  c: TControl;
  i: integer;
begin
  c := luaclass_get_class_object(L);

  luaclass_new_class(L, c);
  lua_pushstring(L, 'PopupMenu');
  lua_get_property(L);

  if lua_isnil(L, -1) then
    luaclass_new_class(L, c.PopupMenu);

  Result := 1;
end;

function control_do_click(L: PLua_State): integer; cdecl;
var
  c: TControl;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if assigned(c.OnClick) then
    c.OnClick(c);
end;

function control_get_on_click(L: PLua_State): integer; cdecl;
var
  c: tcontrol;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.onclick), 'TNotifyEvent');
  Result := 1;
end;

function control_set_on_click(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  c: TControl;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  c := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(c.onClick));
    c.onClick := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      c.OnClick := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      c.OnClick := lc.notify_event;
    end;

  end;
end;

function control_bring_to_front(L: PLua_State): integer; cdecl;
var
  control: TControl;
begin
  control := luaclass_get_class_object(L);
  control.BringToFront;
  Result := 0;
end;

function control_send_to_back(L: PLua_State): integer; cdecl;
var
  control: TControl;
begin
  control := luaclass_get_class_object(L);
  control.SendToBack;
  Result := 0;
end;

function control_screen_to_client(L: PLua_State): integer; cdecl;
var
  control: TControl;
  p: tpoint;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    p.x := lua_tointeger(L, 1);
    p.y := lua_tointeger(L, 2);

    p := control.ScreenToClient(p);
    lua_pushinteger(L, p.x);
    lua_pushinteger(L, p.y);
    Result := 2;
  end;
end;

function control_client_to_screen(L: PLua_State): integer; cdecl;
var
  control: TControl;
  p: tpoint;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    p.x := lua_tointeger(L, 1);
    p.y := lua_tointeger(L, 2);

    p := control.ClientToScreen(p);
    lua_pushinteger(L, p.x);
    lua_pushinteger(L, p.y);
    Result := 2;
  end;
end;

function control_refresh(L: PLua_State): integer; cdecl;
var
  control: TControl;
begin
  control := luaclass_get_class_object(L);
  control.Refresh;
  Result := 0;
end;

procedure control_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'setCaption', control_set_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCaption', control_get_caption);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setLeft', control_set_left);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getLeft', control_get_left);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setTop', control_set_top);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTop', control_get_top);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPosition',
    control_set_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPosition',
    control_get_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setWidth', control_set_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWidth', control_get_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setHeight', control_set_height);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getHeight', control_get_height);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setSize', control_set_size);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getSize', control_get_size);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setAlign', control_set_align);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAlign', control_get_align);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnClick', control_set_on_click);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'doClick', control_do_click);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setEnabled', control_set_enabled);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getEnabled', control_get_enabled);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setVisible', control_set_visible);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getVisible', control_get_visible);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setColor', control_set_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getColor', control_get_color);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getRGBColor',
    control_get_rgb_color);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'setParent', control_set_parent);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getParent', control_get_parent);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPopupMenu',
    control_set_popup_menu);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPopupMenu',
    control_get_popup_menu);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getFont', control_get_font);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'repaint', control_repaint);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'update', control_update);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'bringToFront',
    control_bring_to_front);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'sendToBack', control_send_to_back);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'screenToClient',
    control_screen_to_client);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clientToScreen',
    control_client_to_screen);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'refresh', control_refresh);

  luaclass_add_property_to_table(L, metatable, userdata, 'RGBColor',
    control_get_rgb_color, control_set_color);

  luaclass_add_property_to_table(L, metatable, userdata, 'ClientWidth',
    control_get_client_width, control_set_client_width);
  luaclass_add_property_to_table(L, metatable, userdata, 'ClientHeight',
    control_get_client_height, control_set_client_height);

  luaclass_add_property_to_table(L, metatable, userdata, 'Parent', control_get_parent,
    control_set_parent);
  luaclass_add_property_to_table(L, metatable, userdata, 'PopupMenu',
    control_get_popup_menu, control_set_popup_menu);
  luaclass_add_property_to_table(L, metatable, userdata, 'Font', control_get_font,
    control_set_font);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnClick',
    control_get_on_click, control_set_on_click);
end;

procedure initialize_lua_control;
begin
  lua_register(lua_vm, 'control_setCaption', control_set_caption);
  lua_register(lua_vm, 'control_getCaption', control_get_caption);
  lua_register(lua_vm, 'control_setPosition', control_set_position);
  lua_register(lua_vm, 'control_getPosition', control_get_position);
  lua_register(lua_vm, 'control_setSize', control_set_size);
  lua_register(lua_vm, 'control_getSize', control_get_size);
  lua_register(lua_vm, 'control_setAlign', control_set_align);
  lua_register(lua_vm, 'control_getAlign', control_get_align);
  lua_register(lua_vm, 'control_onClick', control_set_on_click);
  lua_register(lua_vm, 'control_doClick', control_do_click);
  lua_register(lua_vm, 'control_setEnabled', control_set_enabled);
  lua_register(lua_vm, 'control_getEnabled', control_get_enabled);
  lua_register(lua_vm, 'control_setVisible', control_set_visible);
  lua_register(lua_vm, 'control_getVisible', control_get_visible);
  lua_register(lua_vm, 'control_setColor', control_set_color);
  lua_register(lua_vm, 'control_getColor', control_get_color);
  lua_register(lua_vm, 'control_setParent', control_set_parent);
  lua_register(lua_vm, 'control_getParent', control_get_parent);
  lua_register(lua_vm, 'control_setPopupMenu', control_set_popup_menu);
  lua_register(lua_vm, 'control_getPopupMenu', control_get_popup_menu);
  lua_register(lua_vm, 'control_getFont', control_get_font);
end;

initialization
  luaclass_register(TControl, control_add_meta_data);

end.
