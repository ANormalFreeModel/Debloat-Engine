unit LuaFindDialog;

{$mode delphi}

interface

uses
  Classes, SysUtils, Dialogs, luaclass, lua, lauxlib, luahandler, betterControls;

procedure initialize_lua_find_dialog;

implementation

uses LuaCommonDialog;

function finddialog_get_left(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tfinddialog(luaclass_get_class_object(L)).Left);
  Result := 1;
end;

function finddialog_set_left(L: Plua_State): integer; cdecl;
begin
  tfinddialog(luaclass_get_class_object(L)).Left := lua_tointeger(L, 1);
  Result := 0;
end;

function finddialog_get_top(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tfinddialog(luaclass_get_class_object(L)).Top);
  Result := 1;
end;

function finddialog_set_top(L: Plua_State): integer; cdecl;
begin
  tfinddialog(luaclass_get_class_object(L)).Top := lua_tointeger(L, 1);
  Result := 0;
end;

function finddialog_get_width(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tfinddialog(luaclass_get_class_object(L)).Width);
  Result := 1;
end;

function finddialog_set_width(L: Plua_State): integer; cdecl;
begin
  tfinddialog(luaclass_get_class_object(L)).Width := lua_tointeger(L, 1);
  Result := 0;
end;

function finddialog_get_height(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tfinddialog(luaclass_get_class_object(L)).Height);
  Result := 1;
end;

function finddialog_set_height(L: Plua_State): integer; cdecl;
begin
  tfinddialog(luaclass_get_class_object(L)).Height := lua_tointeger(L, 1);
  Result := 0;
end;

function createFindDialog(L: Plua_State): integer; cdecl;
var
  fd: TFindDialog;
begin
  luaclass_new_class(L, TFindDialog.Create(lua_to_ce_user_data(L, -1)));
  Result := 1;
end;

procedure finddialog_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin

  commondialog_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'Left', finddialog_get_left,
    finddialog_set_left);
  luaclass_add_property_to_table(L, metatable, userdata, 'Top', finddialog_get_top,
    finddialog_set_top);
  luaclass_add_property_to_table(L, metatable, userdata, 'Width', finddialog_get_width,
    finddialog_set_width);
  luaclass_add_property_to_table(L, metatable, userdata, 'Height',
    finddialog_get_height, finddialog_set_height);
end;

procedure initialize_lua_find_dialog;
begin
  lua_register(lua_vm, 'createFindDialog', createFindDialog);
end;

initialization
  luaclass_register(TFindDialog, finddialog_add_meta_data);

end.
