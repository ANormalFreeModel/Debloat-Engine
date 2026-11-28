unit LuaByteTable;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua;

procedure initialize_lua_byte_table;
procedure read_bytes_from_table(L: PLua_State; tableindex: integer; p: PByteArray;
  maxsize: integer; tablestartindex: integer = 1);
procedure create_byte_table_from_pointer(L: PLua_state; p: pbytearray; size: integer);

implementation

uses luahandler, frmFloatingPointPanelUnit{$ifdef darwin},mactypes{$endif};

procedure create_byte_table_from_pointer(L: PLua_state; p: pbytearray; size: integer);
var
  t, i: integer;
begin
  lua_createtable(L, size, 0);

  t := lua_gettop(L);
  for i := 1 to size do
  begin

    lua_pushinteger(L, p[i - 1]);

    lua_rawseti(L, t, i);
  end;
end;

procedure read_bytes_from_table(L: PLua_State; tableindex: integer; p: PByteArray;
  maxsize: integer; tablestartindex: integer = 1);
var
  i, j, x: integer;
begin
  for i := 0 to maxsize - 1 do
  begin
    lua_pushinteger(L, i + tablestartindex);
    lua_gettable(L, tableindex);

    if lua_isnil(L, -1) then
    begin
      lua_pop(L, 1);
      for j := i to maxsize - 1 do
        p[j] := 0;

      exit;
    end;

    p[i] := lua_tointeger(L, -1);
    lua_pop(L, 1);
  end;
end;

function word_to_byte_table(L: PLua_state): integer; cdecl;
var
  v: word;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    v := lua_tointeger(L, 1);
    create_byte_table_from_pointer(L, @v, sizeof(v));
    Result := 1;
  end;
end;

function dword_to_byte_table(L: PLua_state): integer; cdecl;
var
  v: dword;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    v := lua_tointeger(L, 1);
    create_byte_table_from_pointer(L, @v, sizeof(v));
    Result := 1;
  end;
end;

function qword_to_byte_table(L: PLua_state): integer; cdecl;
var
  v: qword;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    v := lua_tointeger(L, 1);
    create_byte_table_from_pointer(L, @v, sizeof(v));
    Result := 1;
  end;
end;

function float_to_byte_table(L: PLua_state): integer; cdecl;
var
  v: single;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    v := lua_tonumber(L, 1);
    create_byte_table_from_pointer(L, @v, sizeof(v));
    Result := 1;
  end;
end;

function double_to_byte_table(L: PLua_state): integer; cdecl;
var
  v: double;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    v := lua_tonumber(L, 1);
    create_byte_table_from_pointer(L, @v, sizeof(v));
    Result := 1;
  end;
end;

function extended_to_byte_table(L: PLua_state): integer; cdecl;
var
  v: double;
  e: extended;
  ex: array [0..9] of byte;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    v := lua_tonumber(L, 1);
    {$ifdef cpux86_64}
    doubletoextended(@v,@ex[0]);
    create_byte_table_from_pointer(L, @ex[0], 10);
    {$else}
    e := v;
    create_byte_table_from_pointer(L, @e, sizeof(e));
    {$endif}

    Result := 1;
  end;
end;

function string_to_byte_table(L: PLua_state): integer; cdecl;
var
  s: pchar;
  len: size_t;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    s := lua_tolstring(L, 1, @len);

    create_byte_table_from_pointer(L, pbytearray(s), len);
    Result := 1;
  end;
end;

function widestring_to_byte_table(L: PLua_state): integer; cdecl;
var
  s: string;
  ws: widestring;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    s := Lua_ToString(L, 1);
    ws := s;
    create_byte_table_from_pointer(L, @ws[1], length(ws) * 2);
    Result := 1;
  end;
end;

function byte_table_to_word(L: PLua_state): integer; cdecl;
var
  v: word;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_gettop(L) >= 3 then
    begin
      tablestartindex := lua_tointeger(L, 3);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 1;

    read_bytes_from_table(L, 1, @v, sizeof(v), tablestartindex);
    if (lua_gettop(L) >= 2) and lua_toboolean(L, 2) then
      lua_pushinteger(L, smallint(v))
    else
      lua_pushinteger(L, v);
    Result := 1;
  end;
end;

function byte_table_to_d_word(L: PLua_state): integer; cdecl;
var
  v: dword;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_gettop(L) >= 3 then
    begin
      tablestartindex := lua_tointeger(L, 3);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 1;

    read_bytes_from_table(L, 1, @v, sizeof(v), tablestartindex);
    if (lua_gettop(L) >= 2) and lua_toboolean(L, 2) then
      lua_pushinteger(L, integer(v))
    else
      lua_pushinteger(L, v);

    Result := 1;
  end;
end;

function byte_table_to_q_word(L: PLua_state): integer; cdecl;
var
  v: qword;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_gettop(L) >= 2 then
    begin
      tablestartindex := lua_tointeger(L, 2);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 1;

    read_bytes_from_table(L, 1, @v, sizeof(v), tablestartindex);
    lua_pushinteger(L, v);
    Result := 1;
  end;
end;

function byte_table_to_float(L: PLua_state): integer; cdecl;
var
  v: single;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_gettop(L) >= 2 then
    begin
      tablestartindex := lua_tointeger(L, 2);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 1;

    read_bytes_from_table(L, 1, @v, sizeof(v), tablestartindex);
    lua_pushnumber(L, v);
    Result := 1;
  end;
end;

function byte_table_to_double(L: PLua_state): integer; cdecl;
var
  v: double;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_gettop(L) >= 2 then
    begin
      tablestartindex := lua_tointeger(L, 2);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 1;

    read_bytes_from_table(L, 1, @v, sizeof(v), tablestartindex);
    lua_pushnumber(L, v);
    Result := 1;
  end;
end;

function byte_table_to_extended(L: PLua_state): integer; cdecl;
var
  ex: array [0..9] of byte;
  v: double;
  e: extended;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_gettop(L) >= 2 then
    begin
      tablestartindex := lua_tointeger(L, 2);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 0;

    {$ifdef cpux86_64}
    read_bytes_from_table(L, 1, @ex[0], 10,tablestartindex);
    extendedtodouble(@ex[0],v);
    {$else}
    read_bytes_from_table(L, 1, @e, sizeof(e), tablestartindex);
    v := e;
    {$endif}
    lua_pushnumber(L, v);
    Result := 1;
  end;
end;

function byte_table_to_string(L: PLua_state): integer; cdecl;
var
  s: pchar;
  len: integer;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_gettop(L) >= 2 then
    begin
      tablestartindex := lua_tointeger(L, 2);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 1;

    len := lua_objlen(L, 1) - (tablestartindex - 1);

    getmem(s, len);

    read_bytes_from_table(L, 1, @s[0], len, tablestartindex);
    lua_pushlstring(L, s, len);
    Result := 1;
  end;
end;

function byte_table_to_wide_string(L: PLua_state): integer; cdecl;
var
  s: pwidechar;
  s2: pchar;

  ansis: string;
  len: integer;
  tablestartindex: integer;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    if lua_gettop(L) >= 2 then
    begin
      tablestartindex := lua_tointeger(L, 2);
      if tablestartindex < 1 then
        tablestartindex := 1;
    end
    else
      tablestartindex := 1;

    len := lua_objlen(L, 1);
    len := len - (tablestartindex - 1);
    getmem(s, len + 2);

    s2 := pointer(s);

    read_bytes_from_table(L, 1, @s[0], len, tablestartindex);
    s2[len] := #0;
    s2[len + 1] := #0;

    ansis := s;
    lua_pushstring(L, PChar(ansis));
    Result := 1;
  end;
end;

procedure initialize_lua_byte_table;
begin

  lua_register(lua_vm, 'wordToByteTable', word_to_byte_table);
  lua_register(lua_vm, 'dwordToByteTable', dword_to_byte_table);
  lua_register(lua_vm, 'qwordToByteTable', qword_to_byte_table);

  lua_register(lua_vm, 'floatToByteTable', float_to_byte_table);
  lua_register(lua_vm, 'doubleToByteTable', double_to_byte_table);
  lua_register(lua_vm, 'extendedToByteTable', extended_to_byte_table);
  lua_register(lua_vm, 'stringToByteTable', string_to_byte_table);
  lua_register(lua_vm, 'wideStringToByteTable', widestring_to_byte_table);

  lua_register(lua_vm, 'byteTableToWord', byte_table_to_word);
  lua_register(lua_vm, 'byteTableToDword', byte_table_to_d_word);
  lua_register(lua_vm, 'byteTableToQword', byte_table_to_q_word);
  lua_register(lua_vm, 'byteTableToFloat', byte_table_to_float);
  lua_register(lua_vm, 'byteTableToDouble', byte_table_to_double);
  lua_register(lua_vm, 'byteTableToExtended', byte_table_to_extended);
  lua_register(lua_vm, 'byteTableToString', byte_table_to_string);
  lua_register(lua_vm, 'byteTableToWideString', byte_table_to_wide_string);

end;

end.
