unit LuaStream;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lauxlib, lualib, Math;

procedure stream_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses LuaClass, LuaHandler, LuaObject{$ifdef darwin},mactypes{$endif};

function stream_get_size(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  lua_pushinteger(L, stream.Size);
  Result := 1;

end;

function stream_set_size(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  oldsize: integer;
  newsize: integer;
  diff: integer;
begin
  Result := 0;
  stream := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    newsize := lua_tointeger(L, 1);
    if stream is TMemoryStream then
    begin
      oldsize := stream.size;
      stream.size := newsize;

      FillByte(pointer(ptruint(tmemorystream(stream).Memory) + oldsize)^, newsize - oldsize, 0);
    end
    else
      stream.Size := newsize;
  end;
end;

function stream_get_position(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  lua_pushinteger(L, stream.Position);
  Result := 1;

end;

function stream_set_position(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  Result := 0;
  stream := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
    stream.Position := lua_tointeger(L, -1);
end;

function stream_copy_from(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  s: tstream;
  Count: integer;
begin
  Result := 0;
  stream := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    s := lua_to_ce_user_data(L, 1);
    Count := lua_tointeger(L, 2);
    stream.CopyFrom(s, Count);
  end;
end;

function stream_read(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  Count: integer;

  buf: PByteArray;
  table: integer;
  i: integer;
begin
  Result := 0;
  stream := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    if lua_isnumber(L, 1) then
    begin
      Count := lua_tointeger(L, 1);
      getmem(buf, Count);
      try
        stream.Read(buf^, Count);

        lua_newtable(L);
        table := lua_gettop(L);

        for i := 0 to Count - 1 do
        begin
          lua_pushinteger(L, i + 1);
          lua_pushinteger(L, buf[i]);
          lua_settable(L, table);
        end;

        Result := 1;

      except
      end;
      FreeMemAndNil(buf);

    end;
  end;
end;

function stream_read_byte(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  try
    lua_pushinteger(L, stream.ReadByte);
  except
    lua_pushstring(L, 'stream error');
    lua_error(L);
  end;
  Result := 1;
end;

function stream_write_byte(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  try
    stream.WriteByte(lua_tointeger(L, 1));

  finally
  end;
  Result := 0;
end;

function stream_read_word(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  try
    lua_pushinteger(L, stream.ReadWord);
  except
    lua_pushstring(L, 'stream error');
    lua_error(L);
  end;
  Result := 1;
end;

function stream_write_word(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  stream.WriteWord(lua_tointeger(L, 1));
  Result := 0;
end;

function stream_read_dword(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  try
    lua_pushinteger(L, stream.ReadDword);
  except
    lua_pushstring(L, 'stream error');
    lua_error(L);
  end;
  Result := 1;
end;

function stream_write_dword(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  stream.WriteDword(lua_tointeger(L, 1));
  Result := 0;
end;

function stream_read_qword(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  try
    lua_pushinteger(L, stream.ReadQword);
  except
    lua_pushstring(L, 'stream error');
    lua_error(L);
  end;
  Result := 1;
end;

function stream_write_qword(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  stream.WriteQword(lua_tointeger(L, 1));
  Result := 0;
end;

function stream_read_float(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  f: single;
begin
  stream := luaclass_get_class_object(L);
  try
    stream.Read(f, sizeof(f));
  except
    lua_pushstring(L, 'stream error');
    lua_error(L);
  end;

  lua_pushnumber(L, f);
  Result := 1;
end;

function stream_write_float(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  f: single;
begin
  stream := luaclass_get_class_object(L);
  f := lua_tonumber(L, 1);
  stream.Write(f, sizeof(f));
  Result := 0;
end;

function stream_read_double(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  d: double;
begin
  stream := luaclass_get_class_object(L);
  try
    stream.Read(d, sizeof(d));
  except
    lua_pushstring(L, 'stream error');
    lua_error(L);
  end;

  lua_pushnumber(L, d);
  Result := 1;
end;

function stream_write_double(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  d: double;
begin
  stream := luaclass_get_class_object(L);
  d := lua_tonumber(L, 1);
  stream.Write(d, sizeof(d));
  Result := 0;
end;

function stream_read_string(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  size: integer;
  s: pchar;
begin
  stream := luaclass_get_class_object(L);
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    size := lua_tointeger(L, 1);
    getmem(s, size + 1);
    stream.ReadBuffer(s^, size);
    s[size] := #0;

    lua_pushstring(L, s);
    Result := 1;
  end
  else
  begin
    lua_pushnil(L);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
  end;
end;

function stream_write_string(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  s: string;
  includeterminator: boolean;
begin
  stream := luaclass_get_class_object(L);
  Result := 0;

  if lua_gettop(L) >= 1 then
  begin
    s := Lua_ToString(L, 1);
    if lua_gettop(L) >= 2 then
      includeterminator := lua_toboolean(L, 2)
    else
      includeterminator := False;

    stream.WriteBuffer(s[1], length(s));
    if includeterminator then
      stream.WriteByte(0);
  end
  else
  begin
    lua_pushnil(L);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
  end;
end;

function stream_read_ansi_string(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  lua_pushstring(L, stream.ReadAnsiString);
  Result := 1;
end;

function stream_write_ansi_string(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
begin
  stream := luaclass_get_class_object(L);
  stream.WriteAnsiString(Lua_ToString(L, 1));
  Result := 0;
end;

function stream_write(L: PLua_State): integer; cdecl;
var
  stream: Tstream;
  Count: integer;

  buf: PByteArray;
  i: integer;
begin
  Result := 0;
  stream := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin

    if lua_istable(L, 1) then
    begin
      if lua_gettop(L) >= 2 then
      {$if FPC_FULLVERSION < 030200}
        Count := min(int64(lua_objlen(L, 1)), int64(lua_tointeger(L, 2)))
      {$else}
        count:=min(lua_objlen(L, 1), lua_tointeger(L, 2))
      {$endif}
      else
        Count := lua_objlen(L, 1);

      getmem(buf, Count);
      try
        for i := 0 to Count - 1 do
        begin
          lua_pushinteger(L, i + 1);
          lua_gettable(L, 1);
          buf[i] := lua_tointeger(L, -1);
          lua_pop(L, 1);
        end;
        stream.Write(buf^, Count);
      except
      end;
      FreeMemAndNil(buf);

    end;
  end;
end;

procedure stream_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'copyFrom', stream_copy_from);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'read', stream_read);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'write', stream_write);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readByte', stream_read_byte);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeByte', stream_write_byte);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readWord', stream_read_word);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeWord', stream_write_word);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readDword', stream_read_dword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeDword', stream_write_dword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readQword', stream_read_qword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeQword', stream_write_qword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readFloat', stream_read_float);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeFloat', stream_write_float);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readDouble', stream_read_double);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeDouble', stream_write_double);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readString', stream_read_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeString', stream_write_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readAnsiString',
    stream_read_ansi_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeAnsiString',
    stream_write_ansi_string);

  luaclass_add_property_to_table(L, metatable, userdata, 'Size', stream_get_size, stream_set_size);
  luaclass_add_property_to_table(L, metatable, userdata, 'Position',
    stream_get_position, stream_set_position);
end;

function memorystream_get_memory(L: PLua_State): integer; cdecl;
var
  ms: Tmemorystream;
begin
  ms := luaclass_get_class_object(L);
  lua_pushinteger(L, ptruint(ms.Memory));
  Result := 1;
end;

function memorystream_load_from_file(L: PLua_State): integer; cdecl;
var
  ms: Tmemorystream;
begin
  ms := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    ms.LoadFromFile(Lua_ToString(L, 1));

  Result := 0;
end;

function memorystream_save_to_file(L: PLua_State): integer; cdecl;
var
  ms: Tmemorystream;
begin
  ms := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    ms.SaveToFile(Lua_ToString(L, 1));

  Result := 0;
end;

function memorystream_load_from_file_no_error(L: PLua_State): integer; cdecl;
var
  ms: Tmemorystream;
  r: boolean = False;
begin
  Result := 0;
  ms := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  try
    ms.LoadFromFile(Lua_ToString(L, 1));
    lua_pushboolean(L, True);
    Result := 1;
  except
    on e: Exception do
    begin
      lua_pushboolean(L, False);
      lua_pushstring(L, e.message);
      Result := 2;
    end;
  end;
end;

function memorystream_save_to_file_no_error(L: PLua_State): integer; cdecl;
var
  ms: Tmemorystream;
begin
  Result := 0;

  ms := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  try
    ms.SaveToFile(Lua_ToString(L, 1));
    lua_pushboolean(L, True);
    Result := 1;
  except
    on e: Exception do
    begin
      lua_pushboolean(L, False);
      lua_pushstring(L, e.message);
      Result := 2;
    end;
  end;

end;

function memorystream_clear(L: PLua_State): integer; cdecl;
begin
  tmemorystream(luaclass_get_class_object(L)).Clear;
  Result := 0;
end;

procedure memorystream_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  stream_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromFile',
    memorystream_load_from_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile',
    memorystream_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFromFileNoError',
    memorystream_load_from_file_no_error);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFileNoError',
    memorystream_save_to_file_no_error);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', memorystream_clear);
  luaclass_add_property_to_table(L, metatable, userdata, 'Memory', memorystream_get_memory, nil);
end;

function stringstream_get_data_string(L: PLua_State): integer; cdecl;
var
  ss: TStringStream;
  ms: TMemoryStream;
  oldpos: integer;
begin
  ss := luaclass_get_class_object(L);
  ms := TMemoryStream.Create;
  oldpos := ss.Position;

  ss.position := 0;
  ms.LoadFromStream(ss);
  lua_pushlstring(L, ms.Memory, ms.Size);
  Result := 1;

  ss.position := oldpos;
  ms.Free;
end;

procedure stringstream_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  memorystream_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'DataString',
    stringstream_get_data_string, nil);
end;

initialization
  luaclass_register(TStream, stream_add_meta_data);
  luaclass_register(TMemoryStream, memorystream_add_meta_data);
  luaclass_register(TStringStream, stringstream_add_meta_data);

end.
