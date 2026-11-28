unit LuaStrings;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib;

procedure initialize_lua_strings;
procedure strings_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses luahandler, luaobject, luaclass, pluginexports;

function strings_addtext(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    TStrings(luaclass_get_class_object(L)).AddText(Lua_ToString(L, 1));
end;

function strings_add(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
  Data: ptruint;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);
  if paramcount >= 1 then
  begin
    if paramcount >= 2 then
      Data := lua_tointeger(L, param_start + 1)
    else
      Data := 0;

    lua_pushinteger(L, strings.AddObject(lua_tostring(L, param_start), TObject(Data)));
    exit(1);
  end;
end;

function strings_clear(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
begin
  Result := 0;
  strings := luaclass_get_class_object(L);
  strings.Clear;
end;

function strings_begin_update(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
begin
  Result := 0;
  strings := luaclass_get_class_object(L);
  strings.beginupdate;
end;

function strings_end_update(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
begin
  Result := 0;
  strings := luaclass_get_class_object(L);
  strings.endupdate;
end;

function strings_remove(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
  s: string;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);
  if lua_gettop(L) >= 1 then
  begin
    s := lua_tostring(L, param_start);
    if strings.IndexOf(s) <> -1 then strings.Delete(strings.IndexOf(s));
  end;
end;

function strings_get_data(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
  index: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_toInteger(L, 1);
    lua_pushinteger(L, uintptr(strings.Objects[index]));
    Result := 1;
  end;
end;

function strings_set_data(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  strings: TStrings;
  index: integer;
  Data: ptruint;
begin
  Result := 0;
  strings := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    index := lua_toInteger(L, 1);
    Data := lua_tointeger(l, 2);

    strings.Objects[index] := TObject(Data);
  end;
end;

function strings_get_string(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
  index: integer;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 1 then
  begin
    index := lua_toInteger(L, param_start);
    lua_pushstring(L, strings[index]);
    Result := 1;
  end;
end;

function strings_set_string(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  strings: TStrings;
  index: integer;
  s: string;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);
  if paramcount >= 2 then
  begin
    index := lua_toInteger(L, param_start);
    s := lua_tostring(l, param_start + 1);

    strings[index] := s;
  end;
end;

function strings_delete(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
  index: integer;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);
  if paramcount >= 1 then
  begin

    index := lua_toInteger(L, param_start);
    strings.Delete(index);
  end;
end;

function strings_get_text(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
begin
  strings := luaclass_get_class_object(L);
  lua_pushstring(L, strings.Text);
  Result := 1;
end;

function strings_set_text(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
  Text: string;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);
  if lua_gettop(L) >= 1 then
  begin
    Text := Lua_ToString(L, param_start);
    strings.Text := Text;
  end;
end;

function strings_get_line_break(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
begin
  strings := luaclass_get_class_object(L);
  lua_pushstring(L, strings.LineBreak);
  Result := 1;
end;

function strings_set_line_break(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
  LineBreak: string;
begin
  Result := 0;
  strings := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    LineBreak := Lua_ToString(L, 1);
    strings.LineBreak := LineBreak;
  end;
end;

function strings_index_of(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  strings: TStrings;
  s: string;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);
  if paramcount >= 1 then
  begin
    s := Lua_ToString(L, param_start);
    lua_pushinteger(L, strings.IndexOf(s));
    Result := 1;
  end;
end;

function strings_insert(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
  index: integer;
  s: string;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 2 then
  begin
    index := lua_tointeger(L, param_start);
    s := Lua_ToString(L, param_start + 1);

    strings.Insert(index, s);
  end;
end;

function strings_get_count(L: PLua_State): integer; cdecl;
var
  strings: TStrings;
begin
  strings := luaclass_get_class_object(L);
  lua_pushinteger(L, strings.Count);
  Result := 1;
end;

function strings_load_from_file(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
  ignoreencoding: boolean = True;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 1 then
  begin
    if paramcount >= 2 then
      ignoreencoding := lua_toboolean(L, param_start + 1);

    try
      strings.LoadFromFile(lua_tostring(L, param_start)
        {$if FPC_FULLVERSION>=30200}
        , ignoreencoding
        {$endif}
        );
      lua_pushboolean(L, True);
    except
      lua_pushboolean(L, False);
    end;
    Result := 1;
  end;
end;

function strings_save_to_file(L: Plua_State): integer; cdecl;
var
  strings: TStrings;
  param_start, paramcount: integer;
begin
  Result := 0;
  strings := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 1 then
  begin
    try
      strings.SaveToFile(lua_tostring(L, param_start));
      lua_pushboolean(L, True);
    except
      lua_pushboolean(L, False);
    end;
    Result := 1;
  end;
end;

procedure strings_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', strings_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addText', strings_addText);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', strings_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', strings_delete);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getText', strings_get_text);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setText', strings_set_text);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'indexOf', strings_index_of);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'insert', strings_insert);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getCount', strings_get_count);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'remove', strings_remove);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getString', strings_get_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setString', strings_set_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getData', strings_get_data);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setData', strings_set_data);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromFile',
    strings_load_from_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile', strings_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginUpdate',
    strings_begin_update);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endUpdate', strings_end_update);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', strings_get_count, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Text', strings_get_text,
    strings_set_text);
  luaclass_add_property_to_table(L, metatable, userdata, 'LineBreak',
    strings_get_line_break, strings_set_line_break);

  luaclass_add_array_property_to_table(L, metatable, userdata, 'Data',
    strings_get_data, strings_set_data);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'String',
    strings_get_string, strings_set_string);
  luaclass_set_default_array_property(L, metatable, userdata, strings_get_string,
    strings_set_string);
end;

procedure initialize_lua_strings;
begin
  lua_register(lua_vm, 'strings_add', strings_add);
  lua_register(lua_vm, 'strings_clear', strings_clear);
  lua_register(lua_vm, 'strings_delete', strings_delete);
  lua_register(lua_vm, 'strings_getText', strings_get_text);
  lua_register(lua_vm, 'strings_setText', strings_set_text);
  lua_register(lua_vm, 'strings_indexOf', strings_index_of);
  lua_register(lua_vm, 'strings_insert', strings_insert);
  lua_register(lua_vm, 'strings_getCount', strings_get_count);
  lua_register(lua_vm, 'strings_remove', strings_remove);
  lua_register(lua_vm, 'strings_getString', strings_get_string);
  lua_register(lua_vm, 'strings_setString', strings_set_string);
  lua_register(lua_vm, 'strings_loadFromFile', strings_load_from_file);
  lua_register(lua_vm, 'strings_saveToFile', strings_save_to_file);
end;

initialization
  luaclass_register(TStrings, strings_add_meta_data);

end.
