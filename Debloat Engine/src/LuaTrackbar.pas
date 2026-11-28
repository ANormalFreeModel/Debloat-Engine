unit LuaTrackbar;

{$mode delphi}

interface

uses
  Classes, SysUtils, Controls, ComCtrls, lua, lualib, lauxlib, betterControls;

procedure initialize_lua_trackbar;

implementation

uses luahandler, luaclass, luacaller, LuaWinControl;

function create_track_bar(L: Plua_State): integer; cdecl;
var
  TrackBar: TTrackBar;
  parameters: integer;
  owner: TWincontrol;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    owner := lua_to_ce_user_data(L, -parameters)
  else
    owner := nil;

  lua_pop(L, lua_gettop(L));

  TrackBar := TTrackBar.Create(owner);
  if owner <> nil then
    TrackBar.Parent := owner;

  luaclass_new_class(L, TrackBar);
  Result := 1;
end;

function trackbar_get_max(L: PLua_State): integer; cdecl;
var
  trackbar: Tcustomtrackbar;
begin
  trackbar := luaclass_get_class_object(L);
  lua_pushinteger(L, trackbar.max);
  Result := 1;
end;

function trackbar_set_max(L: PLua_State): integer; cdecl;
var
  trackbar: Tcustomtrackbar;
begin
  Result := 0;
  trackbar := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    trackbar.max := lua_tointeger(L, -1);
end;

function trackbar_get_min(L: PLua_State): integer; cdecl;
var
  trackbar: Tcustomtrackbar;
begin
  trackbar := luaclass_get_class_object(L);
  lua_pushinteger(L, trackbar.Min);
  Result := 1;
end;

function trackbar_set_min(L: PLua_State): integer; cdecl;
var
  trackbar: Tcustomtrackbar;
begin
  Result := 0;
  trackbar := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    trackbar.Min := lua_tointeger(L, -1);
end;

function trackbar_get_position(L: PLua_State): integer; cdecl;
var
  trackbar: Tcustomtrackbar;
begin
  trackbar := luaclass_get_class_object(L);
  lua_pushinteger(L, trackbar.Position);
  Result := 1;
end;

function trackbar_set_position(L: PLua_State): integer; cdecl;
var
  trackbar: Tcustomtrackbar;
begin
  Result := 0;
  trackbar := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    trackbar.Position := lua_tointeger(L, -1);
end;

function trackbar_geton_change(L: PLua_State): integer; cdecl;
var
  c: TCustomTrackBar;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnChange), 'TNotifyEvent');
  Result := 1;
end;

function trackbar_seton_change(L: PLua_State): integer; cdecl;
var
  control: TCustomTrackBar;
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;
  control := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.onChange));
    control.onChange := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnChange := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnChange := lc.notify_event;
    end;

  end;
end;

procedure trackbar_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMax', trackbar_get_max);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setMax', trackbar_set_max);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMin', trackbar_get_min);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setMin', trackbar_set_min);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPosition',
    trackbar_get_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPosition',
    trackbar_set_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnChange',
    trackbar_seton_change);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnChange',
    trackbar_geton_change);

  luaclass_add_property_to_table(L, metatable, userdata, 'Max', trackbar_get_max,
    trackbar_set_max);
  luaclass_add_property_to_table(L, metatable, userdata, 'Min', trackbar_get_min,
    trackbar_set_min);
  luaclass_add_property_to_table(L, metatable, userdata, 'Position',
    trackbar_get_position, trackbar_set_position);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnChange',
    trackbar_geton_change, trackbar_seton_change);
end;

procedure initialize_lua_trackbar;
begin
  lua_register(lua_vm, 'createTrackBar', create_track_bar);
  lua_register(lua_vm, 'trackbar_getMax', trackbar_get_max);
  lua_register(lua_vm, 'trackbar_setMax', trackbar_set_max);
  lua_register(lua_vm, 'trackbar_getMin', trackbar_get_min);
  lua_register(lua_vm, 'trackbar_setMin', trackbar_set_min);
  lua_register(lua_vm, 'trackbar_getPosition', trackbar_get_position);
  lua_register(lua_vm, 'trackbar_setPosition', trackbar_set_position);
  lua_register(lua_vm, 'trackbar_onChange', trackbar_seton_change);
end;

initialization
  luaclass_register(TCustomTrackbar, trackbar_add_meta_data);

end.
