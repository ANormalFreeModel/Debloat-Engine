unit LuaGroupbox;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, StdCtrls, Controls, betterControls;

procedure initialize_lua_groupbox;
procedure groupbox_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luaclass, luahandler, pluginexports, LuaWinControl;

function create_group_box(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f: TWinControl;
  p: TGroupBox;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    f := lua_to_ce_user_data(L, 1);
    p := tgroupbox.Create(f);
    p.parent := f;

    lua_pop(L, lua_gettop(L));

    luaclass_new_class(L, p);
    Result := 1;
  end;
end;

procedure groupbox_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
end;

procedure initialize_lua_groupbox;
begin
  lua_register(lua_vm, 'createGroupBox', create_group_box);
end;

initialization
  luaclass_register(TCustomGroupBox, groupbox_add_meta_data);

end.
