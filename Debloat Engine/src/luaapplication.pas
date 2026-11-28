unit LuaApplication;

{$mode delphi}

interface

uses
  Classes, SysUtils, Forms, lua, lualib, lauxlib, LuaHandler, fpcanvas, LCLType, LCLIntf;

implementation

uses luaclass, luaobject;

function application_bring_to_front(L: PLua_State): integer; cdecl;
begin
  TApplication(luaclass_get_class_object(L)).BringToFront;
  Result := 0;
end;

function application_process_messages(L: PLua_State): integer; cdecl;
begin
  TApplication(luaclass_get_class_object(L)).ProcessMessages;
  Result := 0;
end;

function application_terminate(L: PLua_State): integer; cdecl;
begin
  TApplication(luaclass_get_class_object(L)).Terminate;
  Result := 0;
end;

function application_minimize(L: PLua_State): integer; cdecl;
begin
  TApplication(luaclass_get_class_object(L)).Minimize;
  Result := 0;
end;

function application_get_exe_name(L: PLua_State): integer; cdecl;
var
  app: TApplication;
begin
  Result := 0;
  app := luaclass_get_class_object(L);
  lua_pushstring(L, app.ExeName);
  Result := 1;
end;

function application_get_main_form_on_task_bar(L: PLua_State): integer; cdecl;
var
  app: TApplication;
begin
  Result := 0;
  app := luaclass_get_class_object(L);
  lua_pushboolean(L, not app.MainFormOnTaskBar);
  Result := 1;
end;

function application_set_main_form_on_task_bar(L: PLua_State): integer; cdecl;
var
  app: TApplication;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    app := luaclass_get_class_object(L);
    app.MainFormOnTaskBar := not lua_toboolean(L, 1);
  end;
end;

function application_get_title(L: PLua_State): integer; cdecl;
var
  app: TApplication;
begin
  Result := 0;
  app := luaclass_get_class_object(L);
  lua_pushstring(L, app.Title);
  Result := 1;
end;

function application_set_title(L: PLua_State): integer; cdecl;
begin
  TApplication(luaclass_get_class_object(L)).title := Lua_ToString(L, 1);
  Result := 0;
end;

function application_get_icon(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, TApplication(luaclass_get_class_object(L)).Icon);
  Result := 1;
end;

function application_set_icon(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  TApplication(luaclass_get_class_object(L)).icon := lua_to_ce_user_data(L, 1);

end;

procedure application_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'bringToFront',
    application_bring_to_front);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'processMessages',
    application_process_messages);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'terminate', application_terminate);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'minimize', application_minimize);

  luaclass_add_property_to_table(L, metatable, userdata, 'Title', application_get_title,
    application_set_title);
  luaclass_add_property_to_table(L, metatable, userdata, 'Icon', application_get_icon,
    application_set_icon);
  luaclass_add_property_to_table(L, metatable, userdata, 'ExeName', application_get_exe_name, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'MainFormOnTaskBar',
    application_get_main_form_on_task_bar, application_set_main_form_on_task_bar);
end;

initialization
  luaclass_register(Tapplication, application_add_meta_data);

end.
