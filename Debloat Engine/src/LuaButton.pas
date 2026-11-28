unit LuaButton;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, Forms, Controls, StdCtrls, betterControls;

procedure initialize_lua_button;
procedure button_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses LuaHandler, LuaClass, LuaWinControl;

function createButton(L: Plua_State): integer; cdecl;
var
  c: TWincontrol;
  b: TButton;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    c := lua_to_ce_user_data(L, 1);
    b := TButton.Create(c);
    b.Parent := c;
    luaclass_new_class(L, b);
    Result := 1;
  end;
end;

function button_get_modal_result(L: PLua_State): integer; cdecl;
var
  button: Tcustombutton;
begin
  button := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(button.ModalResult));
  Result := 1;
end;

function button_set_modal_result(L: PLua_State): integer; cdecl;
var
  button: Tcustombutton;
begin
  Result := 0;
  button := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    button.ModalResult := TModalResult(lua_tointeger(L, -1));
end;

procedure button_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getModalResult',
    button_get_modal_result);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setModalResult',
    button_set_modal_result);
  luaclass_add_property_to_table(L, metatable, userdata, 'ModalResult',
    button_get_modal_result, button_set_modal_result);

end;

procedure initialize_lua_button;
begin
  lua_register(lua_vm, 'createButton', createButton);
  lua_register(lua_vm, 'button_getModalResult', button_get_modal_result);
  lua_register(lua_vm, 'button_setModalResult', button_set_modal_result);
end;

initialization
  luaclass_register(StdCtrls.TButton, button_add_meta_data);

end.
