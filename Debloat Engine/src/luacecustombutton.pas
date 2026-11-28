unit LuaCECustomButton;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib;

procedure initialize_lua_ce_custom_button;

implementation

uses LuaCustomControl, CECustomButton, LuaClass, LuaHandler;

function cecustombutton_start_animator_timer(L: PLua_state): integer; cdecl;
begin
  tce_custom_button(luaclass_get_class_object(L)).start_animator_timer;
  Result := 0;
end;

function cecustombutton_stop_animator_timer(L: PLua_state): integer; cdecl;
begin
  tce_custom_button(luaclass_get_class_object(L)).stop_animator_timer;
  Result := 0;
end;

function lua_create_ce_custom_button(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) = 1 then
  begin
    luaclass_new_class(L, tce_custom_button.Create(lua_to_ce_user_data(L, 1)));
    Result := 1;
  end
  else
    Result := 0;
end;

procedure cecustombutton_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  customcontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'startAnimatorTimer',
    cecustombutton_start_animator_timer);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'stopAnimatorTimer',
    cecustombutton_stop_animator_timer);
end;

procedure initialize_lua_ce_custom_button;
begin
  lua_register(lua_vm, 'createCECustomButton', lua_create_ce_custom_button);
end;

initialization
  luaclass_register(tce_custom_button, cecustombutton_add_meta_data);

end.
