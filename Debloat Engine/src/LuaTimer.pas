unit LuaTimer;

{$mode delphi}

interface

uses
  Classes, SysUtils, ExtCtrls, lua, lualib, lauxlib, CustomTimer;

procedure initialize_lua_timer;

implementation

uses luaclass, luahandler, luacaller, LuaComponent, Clipbrd, luasyntax;

type
  t_run_once_timer = class(TTimer)
  private
    procedure DoOnTimer; override;
  public
  end;

procedure t_run_once_timer.DoOnTimer;
begin
  inherited DoOnTimer;

  Enabled := False;
  Free;
end;

function create_timer_internal(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f: pointer;

  t: TTimer;
  interval: integer;
  m: tmethod;
begin
  Result := 0;
  parameters := lua_gettop(L);
  f := nil;

  if parameters >= 1 then
  begin
    if lua_isinteger(L, 1) then
    begin
      if lua_isfunction(L, 2) then
      begin
        interval := lua_tointeger(L, 1);

        t := t_run_once_timer.Create(nil);
        t.interval := interval;

        m := tmethod(t.ontimer);
        lua_caller_set_method_property(L, m, 'TNotifyEvent', 2);
        t.OnTimer := TNotifyEvent(m);

        luaclass_new_class(L, t);
        t.Enabled := True;
        exit(1);
      end;
    end
    else
    begin
      f := lua_to_ce_user_data(L, 1);
      if (f <> nil) and (not (TObject(f) is TComponent)) then
        raise Exception.Create('createTimer: ' + TObject(f).ClassName + ' is not a Component');
    end;
  end;

  t := ttimer.Create(f);

  if parameters >= 2 then
  begin
    if lua_isnil(L, 2) then
      t.Enabled := True
    else
      t.Enabled := lua_toboolean(L, 2);
  end
  else
    t.Enabled := True;

  luaclass_new_class(L, t);
  Result := 1;
end;

function timer_get_interval(L: Plua_State): integer; cdecl;
var
  t: TCustomTimer;
begin
  t := luaclass_get_class_object(L);
  lua_pushinteger(L, t.Interval);
  Result := 1;
end;

function timer_set_interval(L: Plua_State): integer; cdecl;
var
  t: TCustomTimer;
begin
  Result := 0;
  t := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    t.Interval := lua_tointeger(L, -1);
end;

function timer_get_on_timer(L: PLua_State): integer; cdecl;
var
  c: TCustomTimer;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnTimer), 'TNotifyEvent');
  Result := 1;
end;

function timer_seton_timer(L: PLua_State): integer; cdecl;
var
  timer: TCustomTimer;
  m: tmethod;
begin
  if lua_gettop(L) >= 1 then
  begin
    timer := luaclass_get_class_object(L);
    m := tmethod(timer.ontimer);
    lua_caller_set_method_property(L, m, 'TNotifyEvent', lua_gettop(L));
    timer.ontimer := TNotifyEvent(m);
  end;
  Result := 0;
end;

function timer_get_enabled(L: Plua_State): integer; cdecl;
var
  t: TCustomTimer;
begin
  t := luaclass_get_class_object(L);
  lua_pushboolean(L, t.Enabled);
  Result := 1;
end;

function timer_set_enabled(L: Plua_State): integer; cdecl;
var
  t: TCustomTimer;
begin
  Result := 0;
  t := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    t.Enabled := lua_toboolean(L, -1);
end;

procedure timer_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getInterval', timer_get_interval);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setInterval', timer_set_interval);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnTimer', timer_get_on_timer);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnTimer', timer_seton_timer);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setEnabled', timer_set_enabled);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getEnabled', timer_get_enabled);

  luaclass_add_property_to_table(L, metatable, userdata, 'OnTimer',
    timer_get_on_timer, timer_seton_timer);
  luaclass_add_property_to_table(L, metatable, userdata, 'Enabled', timer_get_enabled,
    timer_set_enabled);
  luaclass_add_property_to_table(L, metatable, userdata, 'Interval',
    timer_get_interval, timer_set_interval);
end;

procedure initialize_lua_timer;
var
  s: TStringList;
begin
  lua_register(lua_vm, 'createTimerInternal', create_timer_internal);
  lua_register(lua_vm, 'timer_setInterval', timer_set_interval);
  lua_register(lua_vm, 'timer_onTimer', timer_seton_timer);
  lua_register(lua_vm, 'timer_setEnabled', timer_set_enabled);
  lua_register(lua_vm, 'timer_getEnabled', timer_get_enabled);

  s := TStringList.Create;
  s.add('function createTimer(p1,p2,...)');
  s.add('  local params=table.pack(...)');
  s.add('  if type(p1)==''number'' and type(p2)==''function'' then');
  s.add('    return createTimerInternal(p1, function()');
  s.add('      p2(table.unpack(params))');
  s.add('    end)');
  s.add('  else');
  s.add('    return createTimerInternal(p1,p2,table.unpack(params))');
  s.add('  end');
  s.add('end');

  lua_do_script(s.Text);
  if luasyntax_string_hash_list <> nil then
  begin
    luasyntax_string_hash_list.Add('createTimer');
    luasyntax_string_hash_list.Add('CreateTimer');
  end;

  s.Free;
end;

initialization
  luaclass_register(TCustomTimer, timer_add_meta_data);

end.
