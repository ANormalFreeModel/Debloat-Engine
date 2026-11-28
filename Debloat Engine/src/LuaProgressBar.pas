unit LuaProgressBar;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, ceguicomponents,
  pluginexports, Controls, ComCtrls, betterControls;

procedure initialize_lua_progress_bar;

implementation

uses luaclass, LuaWinControl;

function create_progress_bar(L: Plua_State): integer; cdecl;
var
  ProgressBar: TProgressBar;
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

  ProgressBar := TProgressBar.Create(owner);
  if owner <> nil then
    ProgressBar.Parent := owner;

  luaclass_new_class(L, ProgressBar);
  Result := 1;
end;

function progressbar_step_it(L: Plua_State): integer; cdecl;
var
  progressbar: TCustomProgressBar;
begin
  Result := 0;
  progressbar := luaclass_get_class_object(L);
  progressbar.StepIt;
end;

function progressbar_step_by(L: Plua_State): integer; cdecl;
var
  progressbar: TCustomProgressBar;
begin
  Result := 0;
  progressbar := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    progressbar.StepBy(lua_tointeger(L, -1));
end;

function progressbar_get_max(L: PLua_State): integer; cdecl;
var
  progressbar: Tcustomprogressbar;
begin
  progressbar := luaclass_get_class_object(L);
  lua_pushinteger(L, progressbar.Max);
  Result := 1;
end;

function progressbar_set_max(L: PLua_State): integer; cdecl;
var
  progressbar: Tcustomprogressbar;
begin
  Result := 0;
  progressbar := luaclass_get_class_object(L);
  if lua_gettop(l) >= 1 then
    progressbar.max := lua_tointeger(L, -1);
end;

function progressbar_get_min(L: PLua_State): integer; cdecl;
var
  progressbar: Tcustomprogressbar;
begin
  progressbar := luaclass_get_class_object(L);
  lua_pushinteger(L, progressbar.Min);
  Result := 1;
end;

function progressbar_set_min(L: PLua_State): integer; cdecl;
var
  progressbar: Tcustomprogressbar;
begin
  Result := 0;
  progressbar := luaclass_get_class_object(L);
  if lua_gettop(l) >= 1 then
    progressbar.Min := lua_tointeger(L, -1);
end;

function progressbar_get_position(L: PLua_State): integer; cdecl;
var
  progressbar: Tcustomprogressbar;
begin
  progressbar := luaclass_get_class_object(L);
  lua_pushinteger(L, progressbar.Position);
  Result := 1;
end;

function progressbar_set_position(L: PLua_State): integer; cdecl;
var
  progressbar: Tcustomprogressbar;
begin
  Result := 0;
  progressbar := luaclass_get_class_object(L);
  if lua_gettop(l) >= 1 then
    progressbar.Position := lua_tointeger(L, -1);
end;

function progressbar_set_position2(L: PLua_State): integer; cdecl;
var
  progressbar: Tcustomprogressbar;
  newPos: integer;
begin
  Result := 0;
  progressbar := luaclass_get_class_object(L);
  if lua_gettop(l) >= 1 then
  begin
    newPos := lua_tointeger(L, -1);
    if newPos > progressbar.Position then
    begin
      if newPos = progressbar.Max then
      begin
        progressbar.Max := progressbar.Max + 1;
        progressbar.Position := newPos + 1;
        progressbar.Position := newPos;
        progressbar.Max := progressbar.Max - 1;
      end
      else
      begin
        progressbar.Position := newPos + 1;
        progressbar.Position := newPos;
      end;
    end
    else
      progressbar.Position := newPos;
  end;
end;

procedure progressbar_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'stepIt', progressbar_step_it);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'stepBy', progressbar_step_by);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMax', progressbar_get_max);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setMax', progressbar_set_max);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMin', progressbar_get_min);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setMin', progressbar_set_min);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPosition',
    progressbar_get_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPosition',
    progressbar_set_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPosition2',
    progressbar_set_position2);

  luaclass_add_property_to_table(L, metatable, userdata, 'Min', progressbar_get_min,
    progressbar_set_min);
  luaclass_add_property_to_table(L, metatable, userdata, 'Max', progressbar_get_max,
    progressbar_set_max);
  luaclass_add_property_to_table(L, metatable, userdata, 'Position',
    progressbar_get_position, progressbar_set_position);
end;

procedure initialize_lua_progress_bar;
begin
  lua_register(lua_vm, 'createProgressBar', create_progress_bar);
  lua_register(lua_vm, 'progressbar_stepIt', progressbar_step_it);
  lua_register(lua_vm, 'progressbar_stepBy', progressbar_step_by);
  lua_register(lua_vm, 'progressbar_getMax', progressbar_get_max);
  lua_register(lua_vm, 'progressbar_setMax', progressbar_set_max);
  lua_register(lua_vm, 'progressbar_getMin', progressbar_get_min);
  lua_register(lua_vm, 'progressbar_setMin', progressbar_set_min);
  lua_register(lua_vm, 'progressbar_getPosition', progressbar_get_position);
  lua_register(lua_vm, 'progressbar_setPosition', progressbar_set_position);
end;

initialization
  luaclass_register(TCustomProgressBar, progressbar_add_meta_data);

end.
