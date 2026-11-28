
{$IFDEF FPC}{$MODE OBJFPC}{$H+}{$ENDIF}

unit lauxlib;

interface

uses
  Lua{$ifdef darwin},mactypes{$endif};

procedure lua_pushstring(L: Plua_State; const s: string);

function luaL_getn(L: Plua_State; n: integer): integer;
procedure luaL_setn(L: Plua_State; t, n: integer);

type
  luaL_reg = record
    Name: pchar;
    func: lua_CFunction;
  end;
  PluaL_reg = ^luaL_reg;

procedure luaL_openlib(L: Plua_State; const libname: pchar; const lr: PluaL_reg;
  nup: integer); cdecl;
procedure luaL_register(L: Plua_State; const libname: pchar; const lr: PluaL_reg); cdecl;
function luaL_getmetafield(L: Plua_State; obj: integer; const e: pchar): integer; cdecl;
function luaL_callmeta(L: Plua_State; obj: integer; const e: pchar): integer; cdecl;
function luaL_argerror(L: Plua_State; numarg: integer; const extramsg: pchar): integer; cdecl;
function luaL_checklstring(L: Plua_State; numArg: integer; l_: Psize_t): pchar; cdecl;
function luaL_optlstring(L: Plua_State; numArg: integer; const def: pchar;
  l_: Psize_t): pchar; cdecl;
function luaL_checknumber(L: Plua_State; numArg: integer): lua_Number; cdecl;
function luaL_optnumber(L: Plua_State; nArg: integer; def: lua_Number): lua_Number; cdecl;
function luaL_checkinteger(L: Plua_State; numArg: integer): lua_Integer; cdecl;
function luaL_optinteger(L: Plua_State; nArg: integer; def: lua_Integer): lua_Integer; cdecl;

procedure luaL_checkstack(L: Plua_State; sz: integer; const msg: pchar); cdecl;
procedure luaL_checktype(L: Plua_State; narg, t: integer); cdecl;
procedure luaL_checkany(L: Plua_State; narg: integer); cdecl;

function luaL_newmetatable(L: Plua_State; const tname: pchar): integer; cdecl;
function luaL_checkudata(L: Plua_State; ud: integer; const tname: pchar): Pointer; cdecl;

procedure luaL_where(L: Plua_State; lvl: integer); cdecl;

function luaL_checkoption(L: Plua_State; narg: integer; def: pchar; lst: PPChar): integer; cdecl;

function luaL_ref(L: Plua_State; t: integer): integer; cdecl;
procedure luaL_unref(L: Plua_State; t, ref: integer); cdecl;

function luaL_loadfile(L: Plua_State; const filename: pchar): integer; cdecl;
function luaL_loadbuffer(L: Plua_State; const buff: pchar; size: size_t;
  const Name: pchar): integer; cdecl;
function luaL_loadstring(L: Plua_State; const s: pchar): integer; cdecl;

function luaL_newstate: Plua_State; cdecl;
function lua_open: Plua_State;

function luaL_gsub(L: Plua_State; const s, p, r: pchar): pchar; cdecl;
function luaL_findtable(L: Plua_State; idx: integer; const fname: pchar;
  szhint: integer): pchar; cdecl;

procedure luaL_argcheck(L: Plua_State; cond: boolean; numarg: integer; extramsg: pchar);
function luaL_checkstring(L: Plua_State; n: integer): pchar;
function luaL_optstring(L: Plua_State; n: integer; d: pchar): pchar;
function luaL_checkint(L: Plua_State; n: integer): integer;
function luaL_checklong(L: Plua_State; n: integer): longint;
function luaL_optint(L: Plua_State; n: integer; d: double): integer;
function luaL_optlong(L: Plua_State; n: integer; d: double): longint;

function luaL_typename(L: Plua_State; i: integer): pchar;

function lua_dofile(L: Plua_State; const filename: pchar): integer;
function lua_dostring(L: Plua_State; const str: pchar): integer;

procedure lua_Lgetmetatable(L: Plua_State; tname: pchar);

const

  LUAL_BUFFERSIZE = 4096;

type
  luaL_Buffer = record
    b: pchar;
    size: size_t;
    n: size_t;
    L: Plua_State;
    buffer: array [0..LUAL_BUFFERSIZE - 1] of char;
  end;
  PluaL_Buffer = ^luaL_Buffer;

procedure luaL_addchar(B: PluaL_Buffer; c: char);

procedure luaL_putchar(B: PluaL_Buffer; c: char);

procedure luaL_addsize(B: PluaL_Buffer; n: integer);

procedure luaL_buffinit(L: Plua_State; B: PluaL_Buffer); cdecl;
function luaL_prepbuffer(B: PluaL_Buffer): pchar; cdecl;
procedure luaL_addlstring(B: PluaL_Buffer; const s: pchar; l: size_t); cdecl;
procedure luaL_addstring(B: PluaL_Buffer; const s: pchar); cdecl;
procedure luaL_addvalue(B: PluaL_Buffer); cdecl;
procedure luaL_pushresult(B: PluaL_Buffer); cdecl;

const
  LUA_NOREF = -2;
  LUA_REFNIL = -1;

procedure lua_unref(L: Plua_State; ref: integer);
procedure lua_getref(L: Plua_State; ref: integer);

function luaL_check_lstr(L: Plua_State; numArg: integer; len: Psize_t): pchar;
function luaL_opt_lstr(L: Plua_State; numArg: integer; const def: pchar; len: Psize_t): pchar;
function luaL_check_number(L: Plua_State; numArg: integer): lua_Number;
function luaL_opt_number(L: Plua_State; nArg: integer; def: lua_Number): lua_Number;
procedure luaL_arg_check(L: Plua_State; cond: boolean; numarg: integer; extramsg: pchar);
function luaL_check_string(L: Plua_State; n: integer): pchar;
function luaL_opt_string(L: Plua_State; n: integer; d: pchar): pchar;
function luaL_check_int(L: Plua_State; n: integer): integer;
function luaL_check_long(L: Plua_State; n: integer): longint;
function luaL_opt_int(L: Plua_State; n: integer; d: double): integer;
function luaL_opt_long(L: Plua_State; n: integer; d: double): longint;

implementation

procedure lua_pushstring(L: Plua_State; const s: string);
begin
  lua_pushlstring(L, PChar(s), Length(s));
end;

function luaL_getn(L: Plua_State; n: integer): integer;
begin
  Result := lua_objlen(L, n);
end;

procedure luaL_setn(L: Plua_State; t, n: integer);
begin

end;

procedure luaL_openlib(L: Plua_State; const libname: pchar; const lr: PluaL_reg; nup: integer);
  cdecl; external LUA_LIB_NAME;

procedure luaL_register(L: Plua_State; const libname: pchar; const lr: PluaL_reg); cdecl;
begin
  luaL_openlib(L, libname, lr, 0);
end;

function luaL_getmetafield(L: Plua_State; obj: integer; const e: pchar): integer;
  cdecl; external LUA_LIB_NAME;
function luaL_callmeta(L: Plua_State; obj: integer; const e: pchar): integer;
  cdecl; external LUA_LIB_NAME;
function luaL_typerror(L: Plua_State; narg: integer; const tname: pchar): integer;
  cdecl; external LUA_LIB_NAME;
function luaL_argerror(L: Plua_State; numarg: integer; const extramsg: pchar): integer;
  cdecl; external LUA_LIB_NAME;
function luaL_checklstring(L: Plua_State; numArg: integer; l_: Psize_t): pchar;
  cdecl; external LUA_LIB_NAME;
function luaL_optlstring(L: Plua_State; numArg: integer; const def: pchar; l_: Psize_t): pchar;
  cdecl; external LUA_LIB_NAME;
function luaL_checknumber(L: Plua_State; numArg: integer): lua_Number; cdecl;
  external LUA_LIB_NAME;
function luaL_optnumber(L: Plua_State; nArg: integer; def: lua_Number): lua_Number;
  cdecl; external LUA_LIB_NAME;
function luaL_checkinteger(L: Plua_State; numArg: integer): lua_Integer; cdecl;
  external LUA_LIB_NAME;
function luaL_optinteger(L: Plua_State; nArg: integer; def: lua_Integer): lua_Integer;
  cdecl; external LUA_LIB_NAME;

procedure luaL_checkstack(L: Plua_State; sz: integer; const msg: pchar); cdecl;
  external LUA_LIB_NAME;
procedure luaL_checktype(L: Plua_State; narg, t: integer); cdecl; external LUA_LIB_NAME;
procedure luaL_checkany(L: Plua_State; narg: integer); cdecl; external LUA_LIB_NAME;

function luaL_newmetatable(L: Plua_State; const tname: pchar): integer;
  cdecl; external LUA_LIB_NAME;
function luaL_checkudata(L: Plua_State; ud: integer; const tname: pchar): Pointer;
  cdecl; external LUA_LIB_NAME;

procedure luaL_where(L: Plua_State; lvl: integer); cdecl; external LUA_LIB_NAME;
function luaL_error(L: Plua_State; const fmt: pchar; args: array of const): integer;
  cdecl; external LUA_LIB_NAME;

function luaL_checkoption(L: Plua_State; narg: integer; def: pchar; lst: PPChar): integer;
  cdecl; external LUA_LIB_NAME;

function luaL_ref(L: Plua_State; t: integer): integer; cdecl; external LUA_LIB_NAME;
procedure luaL_unref(L: Plua_State; t, ref: integer); cdecl; external LUA_LIB_NAME;

function luaL_loadfilex(L: Plua_State; const filename: pchar; const mode: pchar): integer;
  cdecl; external LUA_LIB_NAME;

function luaL_loadfile(L: Plua_State; const filename: pchar): integer; cdecl;
begin
  Result := luaL_loadfilex(L, filename, nil);
end;

function luaL_loadbuffer(L: Plua_State; const buff: pchar; size: size_t;
  const Name: pchar): integer; cdecl; external LUA_LIB_NAME;
function luaL_loadstring(L: Plua_State; const s: pchar): integer; cdecl; external LUA_LIB_NAME;

function luaL_newstate: Plua_State; cdecl; external LUA_LIB_NAME;

function lua_open: Plua_State;
begin
  Result := luaL_newstate;
end;

function luaL_gsub(L: Plua_State; const s, p, r: pchar): pchar; cdecl; external LUA_LIB_NAME;
function luaL_findtable(L: Plua_State; idx: integer; const fname: pchar; szhint: integer): pchar;
  cdecl; external LUA_LIB_NAME;

function luaL_typename(L: Plua_State; i: integer): pchar;
begin
  Result := lua_typename(L, lua_type(L, i));
end;

function lua_dofile(L: Plua_State; const filename: pchar): integer;
begin
  Result := luaL_loadfile(L, filename);
  if Result = 0 then
    Result := lua_pcall(L, 0, LUA_MULTRET, 0);
end;

function lua_dostring(L: Plua_State; const str: pchar): integer;
begin
  Result := luaL_loadstring(L, str);
  if Result = 0 then
    Result := lua_pcall(L, 0, LUA_MULTRET, 0);
end;

procedure lua_Lgetmetatable(L: Plua_State; tname: pchar);
begin
  lua_getfield(L, LUA_REGISTRYINDEX, tname);
end;

procedure luaL_argcheck(L: Plua_State; cond: boolean; numarg: integer; extramsg: pchar);
begin
  if not cond then
    luaL_argerror(L, numarg, extramsg);
end;

function luaL_checkstring(L: Plua_State; n: integer): pchar;
begin
  Result := luaL_checklstring(L, n, nil);
end;

function luaL_optstring(L: Plua_State; n: integer; d: pchar): pchar;
begin
  Result := luaL_optlstring(L, n, d, nil);
end;

function luaL_checkint(L: Plua_State; n: integer): integer;
begin
  Result := integer(Trunc(luaL_checknumber(L, n)));
end;

function luaL_checklong(L: Plua_State; n: integer): longint;
begin
  Result := longint(Trunc(luaL_checknumber(L, n)));
end;

function luaL_optint(L: Plua_State; n: integer; d: double): integer;
begin
  Result := integer(Trunc(luaL_optnumber(L, n, d)));
end;

function luaL_optlong(L: Plua_State; n: integer; d: double): longint;
begin
  Result := longint(Trunc(luaL_optnumber(L, n, d)));
end;

procedure luaL_addchar(B: PluaL_Buffer; c: char);
begin
  if ptruint(@(B^.b)) < (ptruint(@(B^.buffer[0])) + LUAL_BUFFERSIZE) then
    luaL_prepbuffer(B);
  B^.b[1] := c;
  B^.b := B^.b + 1;
end;

procedure luaL_putchar(B: PluaL_Buffer; c: char);
begin
  luaL_addchar(B, c);
end;

procedure luaL_addsize(B: PluaL_Buffer; n: integer);
begin
  B^.b := B^.b + n;
end;

procedure luaL_buffinit(L: Plua_State; B: PluaL_Buffer); cdecl; external LUA_LIB_NAME;
function luaL_prepbuffer(B: PluaL_Buffer): pchar; cdecl; external LUA_LIB_NAME;
procedure luaL_addlstring(B: PluaL_Buffer; const s: pchar; l: size_t); cdecl;
  external LUA_LIB_NAME;
procedure luaL_addstring(B: PluaL_Buffer; const s: pchar); cdecl; external LUA_LIB_NAME;
procedure luaL_addvalue(B: PluaL_Buffer); cdecl; external LUA_LIB_NAME;
procedure luaL_pushresult(B: PluaL_Buffer); cdecl; external LUA_LIB_NAME;

procedure lua_unref(L: Plua_State; ref: integer);
begin
  luaL_unref(L, LUA_REGISTRYINDEX, ref);
end;

procedure lua_getref(L: Plua_State; ref: integer);
begin
  lua_rawgeti(L, LUA_REGISTRYINDEX, ref);
end;

function luaL_check_lstr(L: Plua_State; numArg: integer; len: Psize_t): pchar;
begin
  Result := luaL_checklstring(L, numArg, len);
end;

function luaL_opt_lstr(L: Plua_State; numArg: integer; const def: pchar; len: Psize_t): pchar;
begin
  Result := luaL_optlstring(L, numArg, def, len);
end;

function luaL_check_number(L: Plua_State; numArg: integer): lua_Number;
begin
  Result := luaL_checknumber(L, numArg);
end;

function luaL_opt_number(L: Plua_State; nArg: integer; def: lua_Number): lua_Number;
begin
  Result := luaL_optnumber(L, nArg, def);
end;

procedure luaL_arg_check(L: Plua_State; cond: boolean; numarg: integer; extramsg: pchar);
begin
  luaL_argcheck(L, cond, numarg, extramsg);
end;

function luaL_check_string(L: Plua_State; n: integer): pchar;
begin
  Result := luaL_checkstring(L, n);
end;

function luaL_opt_string(L: Plua_State; n: integer; d: pchar): pchar;
begin
  Result := luaL_optstring(L, n, d);
end;

function luaL_check_int(L: Plua_State; n: integer): integer;
begin
  Result := luaL_checkint(L, n);
end;

function luaL_check_long(L: Plua_State; n: integer): longint;
begin
  Result := luaL_checklong(L, n);
end;

function luaL_opt_int(L: Plua_State; n: integer; d: double): integer;
begin
  Result := luaL_optint(L, n, d);
end;

function luaL_opt_long(L: Plua_State; n: integer; d: double): longint;
begin
  Result := luaL_optlong(L, n, d);
end;

end.
