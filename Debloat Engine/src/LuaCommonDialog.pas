unit LuaCommonDialog;

{$mode delphi}

interface

uses
  Classes, SysUtils, Dialogs, lua, lauxlib, lualib;

procedure commondialog_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses LuaClass, LuaHandler, LuaComponent;

function commondialog_execute(L: Plua_State): integer; cdecl;
var
  t: TCommonDialog;
begin
  t := luaclass_get_class_object(L);
  lua_pushboolean(L, t.Execute);
  Result := 1;
end;

procedure commondialog_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin

  component_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'execute', commondialog_execute);
end;

initialization
  luaclass_register(TCommonDialog, commondialog_add_meta_data);

end.
