unit LuaWinControl;

{$mode delphi}

interface

uses
  {$ifdef windows}windows,{$endif}

  Classes, SysUtils, Controls, lua, lualib, lauxlib, LuaHandler, Graphics;

procedure initialize_lua_win_control;
procedure wincontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses LuaCaller, luacontrol, luaclass;

function wincontrol_get_handle(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, twincontrol(luaclass_get_class_object(L)).Handle);
  Result := 1;
end;

function wincontrol_get_double_buffered(L: PLua_State): integer; cdecl;
begin
  lua_pushboolean(L, twincontrol(luaclass_get_class_object(L)).DoubleBuffered);
  Result := 1;
end;

function wincontrol_set_double_buffered(L: PLua_State): integer; cdecl;
begin
  if lua_gettop(L) = 1 then
    twincontrol(luaclass_get_class_object(L)).DoubleBuffered := lua_toboolean(L, 1);

  Result := 0;
end;

function wincontrol_get_control_count(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, twincontrol(luaclass_get_class_object(L)).ControlCount);
  Result := 1;
end;

function wincontrol_get_control(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
  index: integer;
begin
  wincontrol := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_tointeger(L, -1);
    luaclass_new_class(L, wincontrol.Controls[index]);
  end
  else
    lua_pushnil(L);

  Result := 1;
end;

function wincontrol_get_control_at_pos(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
  x, y: integer;
  param_start, paramcount: integer;
begin
  wincontrol := luaclass_get_class_object(L, @param_start, @paramcount);
  Result := 0;

  if paramcount >= 2 then
  begin
    x := lua_tointeger(L, param_start);
    y := lua_tointeger(L, param_start + 1);

    luaclass_new_class(L, wincontrol.ControlAtPos(point(x, y), [capfOnlyClientAreas,
      capfAllowWinControls, capfRecursive]));
    Result := 1;
  end;
end;

function wincontrol_get_on_enter(L: PLua_State): integer; cdecl;
var
  c: twincontrol;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnEnter), 'TNotifyEvent');
  Result := 1;
end;

function wincontrol_set_on_enter(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  wincontrol := luaclass_get_class_object(L);
  Result := 0;

  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(wincontrol.OnEnter));
    wincontrol.OnEnter := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      wincontrol.OnEnter := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      wincontrol.OnEnter := lc.notify_event;
    end;

  end;
end;

function wincontrol_get_on_exit(L: PLua_State): integer; cdecl;
var
  c: twincontrol;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnExit), 'TNotifyEvent');
  Result := 1;
end;

function wincontrol_set_on_exit(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  wincontrol := luaclass_get_class_object(L);
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin

    cleanup_lua_call(tmethod(wincontrol.onExit));
    wincontrol.onExit := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      wincontrol.OnExit := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      wincontrol.OnExit := lc.notify_event;
    end;

  end;
end;

function wincontrol_can_focus(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
begin
  wincontrol := luaclass_get_class_object(L);
  lua_pushboolean(L, wincontrol.CanFocus);
  Result := 1;
end;

function wincontrol_focused(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
begin
  wincontrol := luaclass_get_class_object(L);
  lua_pushboolean(L, wincontrol.Focused);
  Result := 1;
end;

function wincontrol_set_focus(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
begin
  wincontrol := luaclass_get_class_object(L);
  wincontrol.SetFocus;
  Result := 0;
end;

function wincontrol_set_shape(L: PLua_State): integer; cdecl;
var
  wincontrol: TWinControl;
  x: TObject;
begin
  wincontrol := luaclass_get_class_object(L);
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    x := lua_to_ce_user_data(L, -1);

    if (x is TBitmap) then
      wincontrol.SetShape(TBitmap(x))
    else
    if (x is TRegion) then
      wincontrol.SetShape(TRegion(x));
  end;
end;

function wincontrol_set_layered_attributes(L: PLua_State): integer; cdecl;
var
  h: thandle;
  key: dword;
  alpha: byte;
  flags: byte;
begin

  Result := 0;

  {$ifdef windows}

  if lua_gettop(L)>=3 then
  begin
    h:=twincontrol(luaclass_get_class_object(L)).handle;
    if SetWindowLong(h, GWL_EXSTYLE, GetWindowLong(h, GWL_EXSTYLE) or WS_EX_LAYERED)=0 then
    begin
      result:=1;
      lua_pushboolean(L, false);
      exit;
    end;

    key:=lua_tointeger(L, 1);
    alpha:=lua_tointeger(L, 2);
    flags:=lua_tointeger(L, 3);

    result:=1;
    lua_pushboolean(L, SetLayeredWindowAttributes(h, key, alpha, flags));
  end;
  {$endif}
end;

procedure wincontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  control_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getControlCount',
    wincontrol_get_control_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getControl',
    wincontrol_get_control);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getControlAtPos',
    wincontrol_get_control_at_pos);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnEnter',
    wincontrol_set_on_enter);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnExit',
    wincontrol_set_on_exit);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'canFocus', wincontrol_can_focus);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'focused', wincontrol_focused);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setFocus', wincontrol_set_focus);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setShape', wincontrol_set_shape);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setLayeredAttributes',
    wincontrol_set_layered_attributes);

  luaclass_add_property_to_table(L, metatable, userdata, 'DoubleBuffered',
    wincontrol_get_double_buffered, wincontrol_set_double_buffered);
  luaclass_add_property_to_table(L, metatable, userdata, 'ControlCount',
    wincontrol_get_control_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Control', wincontrol_get_control);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnEnter',
    wincontrol_get_on_enter, wincontrol_set_on_enter);
  luaclass_add_property_to_table(L, metatable, userdata, 'OnExit', wincontrol_get_on_exit,
    wincontrol_set_on_exit);
  luaclass_add_property_to_table(L, metatable, userdata, 'Handle', wincontrol_get_handle, nil);
end;

procedure initialize_lua_win_control;
begin
  lua_register(lua_vm, 'wincontrol_getControlCount', wincontrol_get_control_count);
  lua_register(lua_vm, 'wincontrol_getControl', wincontrol_get_control);
  lua_register(lua_vm, 'wincontrol_getControlAtPos', wincontrol_get_control_at_pos);
  lua_register(lua_vm, 'wincontrol_onEnter', wincontrol_set_on_enter);
  lua_register(lua_vm, 'wincontrol_onExit', wincontrol_set_on_exit);
  lua_register(lua_vm, 'wincontrol_canFocus', wincontrol_can_focus);
  lua_register(lua_vm, 'wincontrol_focused', wincontrol_focused);
  lua_register(lua_vm, 'wincontrol_setFocus', wincontrol_set_focus);
  lua_register(lua_vm, 'wincontrol_setShape', wincontrol_set_shape);

end;

initialization
  luaclass_register(TWinControl, wincontrol_add_meta_data);

end.
