unit LuaTableFile;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lauxlib, lualib;

procedure initialize_lua_table_file;

implementation

uses LuaClass, LuaHandler, LuaObject, MainUnit, luafile;

resourcestring
  rs_error_raised_with_message = ' error raised with message: ';
  rs_table_dile_entry_already_exists_for_filename =
    'Table file entry already exists for filename: ';
  rs_create_table_file_requires_at_least_one_parameter =
    'createTableFile requires at least one parameter';

function index_of_lua_file_by_name(filename: string; internal: boolean = False): integer;
var
  i: integer;
  lua_files: t_lua_file_list;
begin
  if internal then
    lua_files := mainForm.InternalLuaFiles
  else
    lua_files := mainform.lua_files;

  Result := -1;
  for i := 0 to lua_files.Count - 1 do
    if lua_files[i].Name = filename then
    begin
      Result := i;
      break;
    end;
end;

function push_lua_table_file(L: Plua_State; index: integer; internal: boolean = False): integer;
var
  lf: t_luafile;
  s: TMemoryStream;
begin
  if internal then
    lf := MainForm.InternalLuaFiles[index]
  else
    lf := MainForm.lua_files[index];

  s := lf.stream;
  s.Position := 0;

  Result := 1;
  luaclass_new_class(L, lf);
end;

function add_lua_table_file(L: Plua_State; filename: string; filepath: string = ''): integer;
var
  i: integer;
  lf: t_luafile;
  s: TMemoryStream;
begin
  Result := 0;
  if (index_of_lua_file_by_name(filename) = -1) and
    (index_of_lua_file_by_name(filename, True) = -1) then
  begin
    try
      s := TMemorystream.Create;
      try
        if filepath <> '' then
          s.LoadFromFile(filepath);
        lf := t_luafile.Create(filename, s);
      finally
        s.Free;
      end;
      i := mainform.lua_files.add(lf);
      Result := push_lua_table_file(L, i);
      mainform.editedsincelastsave := True;
    except
      on e: Exception do begin
        lua_pushstring(L, e.ClassName + rs_error_raised_with_message + e.message);
        lua_error(L);
      end;
    end;
  end
  else
  begin
    lua_pushstring(L, rs_table_dile_entry_already_exists_for_filename + filename);
    lua_error(L);
  end;
end;

function create_table_file(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  filename, filepath: string;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    filepath := '';
    filename := Lua_ToString(L, 1);
    if parameters >= 2 then
      filepath := Lua_ToString(L, 2);
    Result := add_lua_table_file(L, filename, filepath);
  end
  else
  begin
    lua_pushstring(L, rs_create_table_file_requires_at_least_one_parameter);
    lua_error(L);
  end;
end;

function find_table_file(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f: string;
  i: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    f := Lua_ToString(L, -1);
    lua_pop(L, lua_gettop(L));
    i := index_of_lua_file_by_name(f);
    if i <> -1 then
      Result := push_lua_table_file(L, i)
    else
    begin
      i := index_of_lua_file_by_name(f, True);
      if i <> -1 then
        Result := push_lua_table_file(L, i, True);
    end;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function tablefile_delete(L: Plua_State): integer; cdecl;
var
  lf: t_luafile;
begin
  Result := 0;
  lf := luaclass_get_class_object(L);
  mainform.lua_files.Remove(lf);
  mainform.UpdateMenu;
  lf.Free;
  mainform.editedsincelastsave := True;
end;

function tablefile_save_to_file(L: Plua_State): integer; cdecl;
var
  lf: t_luafile;
  f: string;
begin
  Result := 0;
  lf := luaclass_get_class_object(L);
  f := lf.Name;
  if lua_gettop(L) >= 1 then
    f := Lua_ToString(L, 1);

  lf.stream.Position := 0;
  lf.stream.SaveToFile(f);
end;

function tablefile_get_data(L: Plua_State): integer; cdecl;
var
  lf: t_luafile;
begin
  Result := 1;
  lf := luaclass_get_class_object(L);
  luaclass_new_class(L, lf.stream);
end;

procedure tablefile_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', tablefile_delete);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile',
    tablefile_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getData', tablefile_get_data);
end;

procedure initialize_lua_table_file;
begin
  Lua_register(lua_vm, 'createTableFile', create_table_file);
  Lua_register(lua_vm, 'findTableFile', find_table_file);
  Lua_register(lua_vm, 'tablefile_delete', tablefile_delete);
  Lua_register(lua_vm, 'tablefile_saveToFile', tablefile_save_to_file);
  Lua_register(lua_vm, 'tablefile_getData', tablefile_get_data);
end;

initialization
  luaclass_register(t_luafile, tablefile_add_meta_data);

end.
