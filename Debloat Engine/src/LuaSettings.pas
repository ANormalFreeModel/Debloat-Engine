unit LuaSettings;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lauxlib, lualib, registry;

procedure initialize_lua_settings;

implementation

uses luahandler, LuaClass, LuaObject, LuaByteTable, mainunit2;

type
  t_lua_settings = class
  private
    freg: Tregistry;
    fpath: string;
    procedure setPath(v: string);
    function getValue(index: string): string;
    procedure setValue(index: string; Value: string);
    procedure set_binary_value(index: string; stream: TStream; size: integer);
    procedure get_binary_value(index: string; stream: TStream);
  public
    procedure Delete(index: string);
    constructor Create(initialpath: pchar);
  published
    property path: string read fPath write setPath;
    property Value[index: string]: string read getValue write setValue;
  end;

procedure t_lua_settings.setPath(v: string);
begin
  if pos('..', v) > 0 then
    exit;

  if freg.OpenKey('\Software\' + strDebloatEngine + '\' + v, True) then
    fpath := v;
end;

procedure t_lua_settings.set_binary_value(index: string; stream: TStream; size: integer);
var
  buffer: pointer;
begin
  if size = 0 then
  begin
    stream.Seek(0, soFromBeginning);
    size := stream.Size;
  end;

  if size > stream.Size then
    size := stream.size;

  getmem(buffer, size);
  stream.ReadBuffer(buffer^, size);

  try
    freg.WriteBinaryData(index, buffer^, size);
  except
  end;

  freemem(buffer);
end;

procedure t_lua_settings.get_binary_value(index: string; stream: TStream);
var
  size: integer;
  buf: pointer;
begin
  if freg.ValueExists(index) then
  begin
    size := freg.GetDataSize(index);
    if size > 0 then
    begin
      getmem(buf, size);
      try
        freg.ReadBinaryData(index, buf^, size);
        stream.WriteBuffer(buf^, size);
      except
      end;
      freemem(buf);
    end;
  end;
end;

function t_lua_settings.getValue(index: string): string;
begin
  Result := '';
  {$ifdef darwin}
  setpath(fpath);
  {$endif}
  if freg.ValueExists(index) then
  begin
    case freg.GetDataType(index) of
      rdString, rdExpandString: Result := freg.ReadString(index);
      rdInteger: Result := IntToStr(freg.ReadInteger(index));
    end;
  end;
end;

procedure t_lua_settings.setValue(index: string; Value: string);
begin
  {$ifdef darwin}
  setpath(fpath);
  {$endif}
  if freg.ValueExists(index) then
  begin
    case freg.GetDataType(index) of
      rdString, rdExpandString: freg.WriteString(index, Value);
      rdInteger:
      begin
        try
          freg.WriteInteger(index, StrToInt(Value));
        except
        end;
      end;
    end;
  end
  else
    freg.WriteString(index, Value);
end;

procedure t_lua_settings.Delete(index: string);
begin
  try
    freg.DeleteValue(index);
  except
  end;
end;

constructor t_lua_settings.Create(initialpath: pchar);
begin
  freg := TRegistry.Create;
  freg.RootKey := HKEY_CURRENT_USER;

  if initialpath <> nil then
    path := initialpath
  else
    freg.OpenKey('\Software\' + strDebloatEngine, True);

end;

function getSettings(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(l) > 0 then
    luaclass_new_class(L, t_lua_settings.Create(PChar(Lua_ToString(L, 1))))
  else
    luaclass_new_class(L, t_lua_settings.Create(nil));

  Result := 1;
end;

function luasettings_get_value(L: PLua_State): integer; cdecl;
var
  s: t_lua_settings;
  index: string;
begin
  Result := 0;
  s := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_toString(L, -1);
    lua_pushstring(L, s.Value[index]);
    Result := 1;
  end;
end;

function luasettings_set_value(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  s: t_lua_settings;
  index: string;
  newvalue: string;
  param_start, paramcount: integer;
begin
  Result := 0;
  s := luaclass_get_class_object(L, @param_start, @paramcount);
  if paramcount >= 2 then
  begin
    index := lua_tostring(L, param_start);
    if lua_isnil(L, param_start + 1) then
    begin
      s.Delete(index);
      exit;
    end
    else
    if lua_isboolean(L, param_start + 1) then
      newvalue := BoolToStr(lua_toboolean(L, param_start + 1), '1', '0')
    else
      newvalue := lua_tostring(l, param_start + 1);

    s.Value[index] := newvalue;
  end;
end;

function luasettings_get_binary_value(L: PLua_State): integer; cdecl;
var
  s: t_lua_settings;
  index: string;
  stream: TStream;
  mstream: TMemoryStream;
begin
  Result := 0;
  s := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := Lua_ToString(L, 1);

    if lua_gettop(L) >= 2 then
    begin
      if lua_isuserdata(L, 2) then
      begin
        stream := lua_to_ce_user_data(L, 2);
        if stream is tstream then
          s.get_binary_value(index, stream);
      end;
    end
    else
    begin

      mstream := tmemorystream.Create;
      s.get_binary_value(index, mstream);
      create_byte_table_from_pointer(L, mstream.Memory, mstream.Size);
      Result := 1;
      mstream.Free;
    end;
  end;
end;

function luasettings_set_binary_value(L: PLua_State): integer; cdecl;
var
  s: t_lua_settings;
  index: string;
  stream: tstream;
  mstream: TMemoryStream;
  size: integer;
  buffer: pointer;
begin
  Result := 0;
  s := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    index := Lua_ToString(L, 1);

    if lua_isuserdata(L, 2) then
    begin
      stream := lua_to_ce_user_data(L, 2);
      if stream is tstream then
      begin
        if lua_gettop(L) >= 3 then
          size := lua_tointeger(L, 3)
        else
          size := 0;

        s.set_binary_value(index, stream, size);
      end;
    end
    else
    if lua_istable(L, 2) then
    begin

      size := lua_objlen(L, 2);
      getmem(buffer, size);
      read_bytes_from_table(L, 2, buffer, size);

      mstream := tmemorystream.Create;
      mstream.WriteBuffer(buffer^, size);
      s.set_binary_value(index, mstream, 0);
      mstream.Free;
      freemem(buffer);
    end;
  end;
end;

procedure luasettings_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setBinaryValue',
    luasettings_set_binary_value);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBinaryValue',
    luasettings_get_binary_value);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Value',
    luasettings_get_value, luasettings_set_value);
  luaclass_set_default_string_array_property(L, metatable, userdata,
    luasettings_get_value, luasettings_set_value);
end;

procedure initialize_lua_settings;
begin
  lua_register(lua_vm, 'getSettings', getSettings);
end;

initialization
  luaclass_register(t_lua_settings, luasettings_add_meta_data);

end.
