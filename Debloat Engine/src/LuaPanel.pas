unit LuaPanel;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, ExtCtrls, betterControls;

procedure initialize_lua_panel;
procedure panel_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luaclass, LuaCustomControl, pluginexports, luahandler;

function createPanel(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f, p: pointer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    f := lua_to_ce_user_data(L, -1);
    p := ce_create_panel(f);
    luaclass_new_class(L, p);
    Result := 1;
  end;
end;

function panel_get_alignment(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  panel := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(panel.Alignment));
  Result := 1;
end;

function panel_set_alignment(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  Result := 0;
  panel := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    panel.Alignment := TAlignment(lua_tointeger(L, -1));
end;

function panel_get_bevel_inner(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  panel := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(panel.BevelInner));
  Result := 1;
end;

function panel_set_bevel_inner(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  Result := 0;
  panel := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    panel.BevelInner := TPanelBevel(lua_tointeger(L, -1));
end;

function panel_get_bevel_outer(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  panel := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(panel.BevelOuter));
  Result := 1;
end;

function panel_set_bevel_outer(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  Result := 0;
  panel := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    panel.BevelOuter := TPanelBevel(lua_tointeger(L, -1));
end;

function panel_get_bevel_width(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  panel := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(panel.BevelWidth));
  Result := 1;
end;

function panel_set_bevel_width(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  Result := 0;
  panel := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    panel.BevelWidth := TBevelWidth(lua_tointeger(L, -1));
end;

function panel_get_full_repaint(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  panel := luaclass_get_class_object(L);
  lua_pushboolean(L, panel.FullRepaint);
  Result := 1;
end;

function panel_set_full_repaint(L: PLua_State): integer; cdecl;
var
  panel: Tcustompanel;
begin
  Result := 0;
  panel := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    panel.FullRepaint := lua_toboolean(L, -1);
end;

procedure panel_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  customcontrol_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'getAlignment',
    panel_get_alignment);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setAlignment',
    panel_set_alignment);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBevelInner',
    panel_get_bevel_inner);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setBevelInner',
    panel_set_bevel_inner);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBevelOuter',
    panel_get_bevel_outer);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setBevelOuter',
    panel_set_bevel_outer);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBevelWidth',
    panel_get_bevel_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setBevelWidth',
    panel_set_bevel_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getFullRepaint',
    panel_get_full_repaint);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setFullRepaint',
    panel_set_full_repaint);

  luaclass_add_property_to_table(L, metatable, userdata, 'Alignment',
    panel_get_alignment, panel_set_alignment);
  luaclass_add_property_to_table(L, metatable, userdata, 'BevelInner',
    panel_get_bevel_inner, panel_set_bevel_inner);
  luaclass_add_property_to_table(L, metatable, userdata, 'BevelOuter',
    panel_get_bevel_outer, panel_set_bevel_outer);
  luaclass_add_property_to_table(L, metatable, userdata, 'BevelWidth',
    panel_get_bevel_width, panel_set_bevel_width);
  luaclass_add_property_to_table(L, metatable, userdata, 'FullRepaint',
    panel_get_full_repaint, panel_set_full_repaint);

end;

procedure initialize_lua_panel;
begin
  lua_register(lua_vm, 'createPanel', createPanel);
  lua_register(lua_vm, 'panel_getAlignment', panel_get_alignment);
  lua_register(lua_vm, 'panel_setAlignment', panel_set_alignment);
  lua_register(lua_vm, 'panel_getBevelInner', panel_get_bevel_inner);
  lua_register(lua_vm, 'panel_setBevelInner', panel_set_bevel_inner);
  lua_register(lua_vm, 'panel_getBevelOuter', panel_get_bevel_outer);
  lua_register(lua_vm, 'panel_setBevelOuter', panel_set_bevel_outer);
  lua_register(lua_vm, 'panel_getBevelWidth', panel_get_bevel_width);
  lua_register(lua_vm, 'panel_setBevelWidth', panel_set_bevel_width);
  lua_register(lua_vm, 'panel_getFullRepaint', panel_get_full_repaint);
  lua_register(lua_vm, 'panel_setFullRepaint', panel_set_full_repaint);

end;

initialization
  luaclass_register(TCustomPanel, panel_add_meta_data);

end.
