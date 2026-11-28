unit LuaFileDialog;

{$mode delphi}

interface

uses
  Classes, SysUtils, Dialogs, lua, lauxlib, lualib;

implementation

uses LuaClass, LuaHandler, LuaCommonDialog;

function filedialog_get_files(L: Plua_State): integer; cdecl;
var
  t: TFileDialog;
begin
  t := luaclass_get_class_object(L);
  luaclass_new_class(L, t.Files);
  Result := 1;
end;

procedure filedialog_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin

  commondialog_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'Files', filedialog_get_files, nil);
end;

initialization
  luaclass_register(tfiledialog, filedialog_add_meta_data);

end.
