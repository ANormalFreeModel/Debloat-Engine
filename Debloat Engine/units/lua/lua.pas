
{$IFDEF FPC}{$MODE OBJFPC}{$H+}{$ENDIF}

unit lua;

interface

{$ifdef darwin}
uses dialogs, MacOSAll, MacOSXPosix, dynlibs, fileutil;

{$endif}

const
  {$IFDEF UNIX}
  {$ifdef darwin}
  LUA_NAME = 'liblua53.dylib';
  LUA_LIB_NAME = 'liblua53.dylib';
  {$else}
  LUA_NAME = 'liblua5.3.so';
  LUA_LIB_NAME = 'liblua5.3.so';
  {$endif}
{$ELSE}
  {$ifdef cpu64}
    LUA_NAME = 'lua53-64.dll';
    LUA_LIB_NAME = 'lua53-64.dll';
{$else}
  LUA_NAME = 'lua53-32.dll';
  LUA_LIB_NAME = 'lua53-32.dll';
  {$endif}
  {$ENDIF}

type
  Psize_t = ^size_t;

const
  LUA_VERSION = 'Lua 5.3';
  LUA_RELEASE = 'Lua 5.3.1';
  LUA_VERSION_NUM = 503;
  LUA_COPYRIGHT = 'Copyright (C) 1994-2015 Lua.org, PUC-Rio';
  LUA_AUTHORS = 'R. Ierusalimschy, L. H. de Figueiredo, W. Celes';

  LUA_MULTRET = -1;

  LUAI_MAXSTACK = 1000000;
  LUAI_FIRSTPSEUDOIDX = (-LUAI_MAXSTACK - 1000);

  LUA_REGISTRYINDEX = LUAI_FIRSTPSEUDOIDX;

function lua_upvalueindex(I: integer): integer;

const
  LUA_YIELD_ = 1;
  LUA_ERRRUN = 2;
  LUA_ERRSYNTAX = 3;
  LUA_ERRMEM = 4;
  LUA_ERRGCMM = 5;
  LUA_ERRERR = 6;

const
  LUA_OPEQ = 0;
  LUA_OPLT = 1;
  LUA_OPLE = 2;

type
  Plua_State = Pointer;

  lua_CFunction = function(L: Plua_State): integer; cdecl;

type
  lua_Reader = function(L: Plua_State; ud: Pointer; sz: Psize_t): pchar; cdecl;
  lua_Writer = function(L: Plua_State; const p: Pointer; sz: size_t; ud: Pointer): integer; cdecl;

  lua_Alloc = function(ud, ptr: Pointer; osize, nsize: size_t): Pointer; cdecl;

const
  LUA_TNONE = -1;

  LUA_TNIL = 0;
  LUA_TBOOLEAN = 1;
  LUA_TLIGHTUSERDATA = 2;
  LUA_TNUMBER = 3;
  LUA_TSTRING = 4;
  LUA_TTABLE = 5;
  LUA_TFUNCTION = 6;
  LUA_TUSERDATA = 7;
  LUA_TTHREAD = 8;
  LUA_NUMTAGS = 9;

  LUA_MINSTACK = 20;

type
  lua_Number = double;
  lua_Integer = Qword;

  lua_k_context = IntPtr;
  lua_k_function = function(L: plua_state; status: integer; ctx: lua_k_context): integer;

function lua_newstate(f: lua_Alloc; ud: Pointer): Plua_state; cdecl;
procedure lua_close(L: Plua_State); cdecl;
function lua_newthread(L: Plua_State): Plua_State; cdecl;

function lua_atpanic(L: Plua_State; panicf: lua_CFunction): lua_CFunction; cdecl;

procedure lua_rotate(L: Plua_State; idx: integer; n: integer); cdecl;
procedure lua_copy(L: Plua_State; fromidx: integer; toidx: integer); cdecl;

function lua_absindex(L: PLua_State; idx: integer): integer; cdecl;

function lua_gettop(L: Plua_State): integer; cdecl;
procedure lua_settop(L: Plua_State; idx: integer); cdecl;
procedure lua_pushvalue(L: Plua_State; Idx: integer); cdecl;
procedure lua_remove(L: Plua_State; idx: integer); cdecl;
procedure lua_insert(L: Plua_State; idx: integer); cdecl;
procedure lua_replace(L: Plua_State; idx: integer); cdecl;
function lua_checkstack(L: Plua_State; sz: integer): longbool; cdecl;

procedure lua_xmove(from, to_: Plua_State; n: integer); cdecl;

function lua_isnumber(L: Plua_State; idx: integer): longbool; cdecl;
function lua_isinteger(L: Plua_State; idx: integer): longbool; cdecl;
function lua_isstring(L: Plua_State; idx: integer): longbool; cdecl;
function lua_iscfunction(L: Plua_State; idx: integer): longbool; cdecl;
function lua_isuserdata(L: Plua_State; idx: integer): longbool; cdecl;
function lua_type(L: Plua_State; idx: integer): integer; cdecl;
function lua_typename(L: Plua_State; tp: integer): pchar; cdecl;

function lua_compare(L: Plua_State; idx1, idx2, op: integer): longbool; cdecl;
function lua_equal(L: Plua_State; idx1, idx2: integer): longbool; cdecl;
function lua_rawequal(L: Plua_State; idx1, idx2: integer): longbool; cdecl;
function lua_lessthan(L: Plua_State; idx1, idx2: integer): longbool; cdecl;

function lua_tonumberx(L: Plua_State; idx: integer; isnum: pinteger): lua_Number; cdecl;
function lua_tointegerx(L: Plua_State; idx: integer; isnum: pinteger): lua_Integer; cdecl;

function lua_tonumber(L: Plua_State; idx: integer): lua_Number; cdecl;
function lua_tointeger(L: Plua_State; idx: integer): lua_Integer; cdecl;
function lua_toboolean(L: Plua_State; idx: integer): longbool; cdecl;
function lua_tolstring(L: Plua_State; idx: integer; len: Psize_t): pchar; cdecl;
function lua_objlen(L: Plua_State; idx: integer): size_t; cdecl;
function lua_tocfunction(L: Plua_State; idx: integer): lua_CFunction; cdecl;
function lua_touserdata(L: Plua_State; idx: integer): Pointer; cdecl;
function lua_tothread(L: Plua_State; idx: integer): Plua_State; cdecl;
function lua_topointer(L: Plua_State; idx: integer): Pointer; cdecl;

procedure lua_pushnil(L: Plua_State); cdecl;
procedure lua_pushnumber(L: Plua_State; n: lua_Number); cdecl;
procedure lua_pushinteger(L: Plua_State; n: lua_Integer); cdecl;
procedure lua_pushlstring(L: Plua_State; const s: pchar; l_: size_t); cdecl;
procedure lua_pushstring(L: Plua_State; const s: pchar); cdecl;
function lua_pushvfstring(L: Plua_State; const fmt: pchar; argp: Pointer): pchar; cdecl;
function lua_pushfstring(L: Plua_State; const fmt: pchar): pchar; cdecl; varargs;
procedure lua_pushcclosure(L: Plua_State; fn: lua_CFunction; n: integer); cdecl;
procedure lua_pushboolean(L: Plua_State; b: longbool); cdecl;
procedure lua_pushlightuserdata(L: Plua_State; p: Pointer); cdecl;
procedure lua_pushthread(L: Plua_State); cdecl;

procedure lua_gettable(L: Plua_State; idx: integer); cdecl;
procedure lua_getfield(L: Plua_state; idx: integer; k: pchar); cdecl;
procedure lua_rawget(L: Plua_State; idx: integer); cdecl;
function lua_rawgeti(L: Plua_State; idx: integer; n: lua_Integer): integer; cdecl;
procedure lua_createtable(L: Plua_State; narr, nrec: integer); cdecl;
function lua_newuserdata(L: Plua_State; sz: size_t): Pointer; cdecl; overload;
procedure lua_newuserdata(L: Plua_State; p: pointer); cdecl; overload;
function lua_getmetatable(L: Plua_State; objindex: integer): integer; cdecl;
procedure lua_getfenv(L: Plua_State; idx: integer); cdecl;

procedure lua_settable(L: Plua_State; idx: integer); cdecl;
procedure lua_setfield(L: Plua_State; idx: integer; k: pchar); cdecl;
procedure lua_rawset(L: Plua_State; idx: integer); cdecl;
procedure lua_rawseti(L: Plua_State; idx: integer; n: lua_Integer); cdecl;
function lua_setmetatable(L: Plua_State; objindex: integer): integer; cdecl;
function lua_setfenv(L: Plua_State; idx: integer): integer; cdecl;

procedure lua_call(L: Plua_State; nargs, nresults: integer); cdecl;
function lua_pcall(L: Plua_State; nargs, nresults, errf: integer): integer; cdecl;

function lua_cpcall(L: Plua_State; func: lua_CFunction; ud: Pointer): integer; cdecl;
function lua_load(L: Plua_State; reader: lua_Reader; dt: Pointer;
  const chunkname: pchar; const mode: pchar): integer; cdecl;

function lua_dump(L: Plua_State; writer: lua_Writer; Data: Pointer;
  strip: integer): integer; cdecl;

function lua_yieldk(L: Plua_State; nresults: integer; ctx: lua_k_context;
  h: lua_k_function): integer; cdecl;
function lua_yield(L: Plua_State; nresults: integer): integer; cdecl;
function lua_resume(L: Plua_State; narg: integer): integer; cdecl;
function lua_status(L: Plua_State): integer; cdecl;

const
  LUA_GCSTOP = 0;
  LUA_GCRESTART = 1;
  LUA_GCCOLLECT = 2;
  LUA_GCCOUNT = 3;
  LUA_GCCOUNTB = 4;
  LUA_GCSTEP = 5;
  LUA_GCSETPAUSE = 6;
  LUA_GCSETSTEPMUL = 7;

function lua_gc(L: Plua_State; what, Data: integer): integer; cdecl;

function lua_error(L: Plua_State): integer; cdecl; noreturn;

function lua_next(L: Plua_State; idx: integer): integer; cdecl;

procedure lua_concat(L: Plua_State; n: integer); cdecl;

function lua_getallocf(L: Plua_State; ud: PPointer): lua_Alloc; cdecl;
procedure lua_setallocf(L: Plua_State; f: lua_Alloc; ud: Pointer); cdecl;

procedure lua_pop(L: Plua_State; n: integer);

procedure lua_newtable(L: Plua_state);

procedure lua_register(L: Plua_State; const n: pchar; f: lua_CFunction);
procedure lua_pushcfunction(L: Plua_State; f: lua_CFunction);

function lua_strlen(L: Plua_state; i: integer): size_t;

function lua_isfunction(L: Plua_State; n: integer): boolean;
function lua_istable(L: Plua_State; n: integer): boolean;
function lua_islightuserdata(L: Plua_State; n: integer): boolean;
function lua_isheavyuserdata(L: Plua_State; n: integer): boolean;
function lua_isnil(L: Plua_State; n: integer): boolean;
function lua_isboolean(L: Plua_State; n: integer): boolean;
function lua_isthread(L: Plua_State; n: integer): boolean;
function lua_isnone(L: Plua_State; n: integer): boolean;
function lua_isnoneornil(L: Plua_State; n: integer): boolean;

procedure lua_pushliteral(L: Plua_State; s: pchar);

procedure lua_setglobal(L: Plua_State; const s: pchar); cdecl;
function lua_getglobal(L: Plua_State; const s: pchar): integer; cdecl;

function lua_tostring(L: Plua_State; i: integer): pchar;

procedure lua_getregistry(L: Plua_State);

function lua_getgccount(L: Plua_State): integer;

type
  lua_Chunkreader = lua_Reader;
  lua_Chunkwriter = lua_Writer;

const
  LUA_HOOKCALL = 0;
  LUA_HOOKRET = 1;
  LUA_HOOKLINE = 2;
  LUA_HOOKCOUNT = 3;
  LUA_HOOKTAILRET = 4;

const
  LUA_MASKCALL = 1 shl Ord(LUA_HOOKCALL);
  LUA_MASKRET = 1 shl Ord(LUA_HOOKRET);
  LUA_MASKLINE = 1 shl Ord(LUA_HOOKLINE);
  LUA_MASKCOUNT = 1 shl Ord(LUA_HOOKCOUNT);

const
  LUA_IDSIZE = 60;

type
  lua_Debug = record
    event: integer;
    Name: pchar;
    namewhat: pchar;
    what: pchar;
    Source: pchar;
    currentline: integer;
    nups: integer;
    linedefined: integer;
    lastlinedefined: integer;
    short_src: array[0..LUA_IDSIZE - 1] of char;
    i_ci: integer;
  end;
  Plua_Debug = ^lua_Debug;

  lua_Hook = procedure(L: Plua_State; ar: Plua_Debug); cdecl;

function lua_getstack(L: Plua_State; level: integer; ar: Plua_Debug): integer; cdecl;
function lua_getinfo(L: Plua_State; const what: pchar; ar: Plua_Debug): integer; cdecl;
function lua_getlocal(L: Plua_State; const ar: Plua_Debug; n: integer): pchar; cdecl;
function lua_setlocal(L: Plua_State; const ar: Plua_Debug; n: integer): pchar; cdecl;
function lua_getupvalue(L: Plua_State; funcindex: integer; n: integer): pchar; cdecl;
function lua_setupvalue(L: Plua_State; funcindex: integer; n: integer): pchar; cdecl;

function lua_sethook(L: Plua_State; func: lua_Hook; mask: integer; Count: integer): integer; cdecl;
function lua_gethookmask(L: Plua_State): integer; cdecl;
function lua_gethookcount(L: Plua_State): integer; cdecl;

implementation

uses SysUtils;

procedure lua_newuserdata(L: Plua_State; p: pointer); cdecl;
var
  r: ppointer;
begin
  r := lua_newuserdata(L, sizeof(p));
  r^ := p;
end;

function lua_upvalueindex(I: integer): integer;
begin
  Result := LUA_REGISTRYINDEX - (i);
end;

function lua_newstate(f: lua_Alloc; ud: Pointer): Plua_State; cdecl; external LUA_NAME;
procedure lua_close(L: Plua_State); cdecl; external LUA_NAME;
function lua_newthread(L: Plua_State): Plua_State; cdecl; external LUA_NAME;

function lua_atpanic(L: Plua_State; panicf: lua_CFunction): lua_CFunction;
  cdecl; external LUA_NAME;

procedure lua_rotate(L: Plua_State; idx: integer; n: integer); cdecl; external LUA_NAME;
procedure lua_copy(L: Plua_State; fromidx: integer; toidx: integer); cdecl; external LUA_NAME;

function lua_rawlen(L: Plua_State; idx: integer): size_t; cdecl; external LUA_NAME;

function lua_absindex(L: PLua_State; idx: integer): integer; cdecl; external LUA_NAME;
function lua_gettop(L: Plua_State): integer; cdecl; external LUA_NAME;
procedure lua_settop(L: Plua_State; idx: integer); cdecl; external LUA_NAME;
procedure lua_pushvalue(L: Plua_State; Idx: integer); cdecl; external LUA_NAME;

procedure lua_remove(L: Plua_State; idx: integer); cdecl;
begin
  lua_rotate(L, idx, -1);
  lua_pop(L, 1);
end;

procedure lua_insert(L: Plua_State; idx: integer); cdecl;
begin
  lua_rotate(L, idx, 1);
end;

procedure lua_replace(L: Plua_State; idx: integer); cdecl;
begin
  lua_copy(L, -1, idx);
  lua_pop(L, 1);
end;

function lua_checkstack(L: Plua_State; sz: integer): longbool; cdecl; external LUA_NAME;
procedure lua_xmove(from, to_: Plua_State; n: integer); cdecl; external LUA_NAME;

function lua_isnumber(L: Plua_State; idx: integer): longbool; cdecl; external LUA_NAME;
function lua_isinteger(L: Plua_State; idx: integer): longbool; cdecl; external LUA_NAME;
function lua_isstring(L: Plua_State; idx: integer): longbool; cdecl; external LUA_NAME;
function lua_iscfunction(L: Plua_State; idx: integer): longbool; cdecl; external LUA_NAME;
function lua_isuserdata(L: Plua_State; idx: integer): longbool; cdecl; external LUA_NAME;
function lua_type(L: Plua_State; idx: integer): integer; cdecl; external LUA_NAME;
function lua_typename(L: Plua_State; tp: integer): pchar; cdecl; external LUA_NAME;

function lua_equal(L: Plua_State; idx1, idx2: integer): longbool; cdecl;
begin
  Result := lua_compare(L, idx1, idx2, LUA_OPEQ);
end;

function lua_compare(L: Plua_State; idx1, idx2, op: integer): longbool; cdecl; external LUA_NAME;
function lua_rawequal(L: Plua_State; idx1, idx2: integer): longbool; cdecl; external LUA_NAME;

function lua_lessthan(L: Plua_State; idx1, idx2: integer): longbool; cdecl;
begin
  Result := lua_compare(L, idx1, idx2, LUA_OPLT);
end;

function lua_tonumberx(L: Plua_State; idx: integer; isnum: pinteger): lua_Number;
  cdecl; external LUA_NAME;
function lua_tointegerx(L: Plua_State; idx: integer; isnum: pinteger): lua_Integer;
  cdecl; external LUA_NAME;

function lua_tonumber(L: Plua_State; idx: integer): lua_Number; cdecl;
begin
  Result := lua_tonumberx(L, idx, nil);
end;

function lua_tointeger(L: Plua_State; idx: integer): lua_Integer; cdecl;
var
  isnum: integer;
begin
  Result := lua_tointegerx(L, idx, @isnum);
  if isnum = 0 then
  begin
    Result := trunc(lua_tonumberx(L, idx, @isnum));
    if isnum = 0 then Result := 0;
  end;
end;

function lua_toboolean(L: Plua_State; idx: integer): longbool; cdecl; external LUA_NAME;
function lua_tolstring(L: Plua_State; idx: integer; len: Psize_t): pchar; cdecl; external LUA_NAME;

function lua_objlen(L: Plua_State; idx: integer): size_t; cdecl;
begin
  Result := lua_rawlen(L, idx);
end;

function lua_tocfunction(L: Plua_State; idx: integer): lua_CFunction; cdecl; external LUA_NAME;
function lua_touserdata(L: Plua_State; idx: integer): Pointer; cdecl; external LUA_NAME;
function lua_tothread(L: Plua_State; idx: integer): Plua_State; cdecl; external LUA_NAME;
function lua_topointer(L: Plua_State; idx: integer): Pointer; cdecl; external LUA_NAME;

procedure lua_pushnil(L: Plua_State); cdecl; external LUA_NAME;
procedure lua_pushnumber(L: Plua_State; n: lua_Number); cdecl; external LUA_NAME;
procedure lua_pushinteger(L: Plua_State; n: lua_Integer); cdecl; external LUA_NAME;
procedure lua_pushlstring(L: Plua_State; const s: pchar; l_: size_t); cdecl; external LUA_NAME;
procedure lua_pushstring(L: Plua_State; const s: pchar); cdecl; external LUA_NAME;
function lua_pushvfstring(L: Plua_State; const fmt: pchar; argp: Pointer): pchar;
  cdecl; external LUA_NAME;
function lua_pushfstring(L: Plua_State; const fmt: pchar): pchar;
  cdecl; varargs; external LUA_NAME;
procedure lua_pushcclosure(L: Plua_State; fn: lua_CFunction; n: integer); cdecl; external LUA_NAME;
procedure lua_pushboolean(L: Plua_State; b: longbool); cdecl; external LUA_NAME;
procedure lua_pushlightuserdata(L: Plua_State; p: Pointer); cdecl; external LUA_NAME;
procedure lua_pushthread(L: Plua_State); cdecl; external LUA_NAME;

procedure lua_gettable(L: Plua_State; idx: integer); cdecl; external LUA_NAME;
procedure lua_getfield(L: Plua_state; idx: integer; k: pchar); cdecl; external LUA_NAME;
procedure lua_rawget(L: Plua_State; idx: integer); cdecl; external LUA_NAME;
function lua_rawgeti(L: Plua_State; idx: integer; n: lua_Integer): integer;
  cdecl; external LUA_NAME;
procedure lua_createtable(L: Plua_State; narr, nrec: integer); cdecl; external LUA_NAME;
function lua_newuserdata(L: Plua_State; sz: size_t): Pointer; cdecl; external LUA_NAME;
function lua_getmetatable(L: Plua_State; objindex: integer): integer; cdecl; external LUA_NAME;
procedure lua_getfenv(L: Plua_State; idx: integer); cdecl; external LUA_NAME;

procedure lua_settable(L: Plua_State; idx: integer); cdecl; external LUA_NAME;
procedure lua_setfield(L: Plua_State; idx: integer; k: pchar); cdecl; external LUA_NAME;
procedure lua_rawset(L: Plua_State; idx: integer); cdecl; external LUA_NAME;
procedure lua_rawseti(L: Plua_State; idx: integer; n: lua_Integer); cdecl; external LUA_NAME;
function lua_setmetatable(L: Plua_State; objindex: integer): integer; cdecl; external LUA_NAME;
function lua_setfenv(L: Plua_State; idx: integer): integer; cdecl; external LUA_NAME;

procedure lua_callk(L: Plua_State; nargs, nresults: integer; ctx: lua_k_context;
  k: lua_k_function); cdecl; external LUA_NAME;

procedure lua_call(L: Plua_State; nargs, nresults: integer); cdecl;
begin
  lua_callk(L, nargs, nresults, 0, nil);
end;

function lua_pcallk(L: Plua_State; nargs, nresults, errf: integer; ctx: lua_k_context;
  k: lua_k_function): integer; cdecl; external LUA_NAME;

function lua_pcall(L: Plua_State; nargs, nresults, errf: integer): integer; cdecl;
begin
  Result := lua_pcallk(L, nargs, nresults, errf, 0, nil);
end;

function lua_cpcall(L: Plua_State; func: lua_CFunction; ud: Pointer): integer; cdecl;
begin
  lua_pushcfunction(L, func);
  lua_pushlightuserdata(L, ud);
  Result := lua_pcall(L, 1, 0, 0);
end;

function lua_load(L: Plua_State; reader: lua_Reader; dt: Pointer;
  const chunkname: pchar; const mode: pchar): integer; cdecl; external LUA_NAME;

function lua_dump(L: Plua_State; writer: lua_Writer; Data: Pointer; strip: integer): integer;
  cdecl; external LUA_NAME;

function lua_yieldk(L: Plua_State; nresults: integer; ctx: lua_k_context;
  h: lua_k_function): integer; cdecl; external LUA_NAME;

function lua_yield(L: Plua_State; nresults: integer): integer; cdecl;
begin
  Result := lua_yieldk(L, nresults, 0, nil);
end;

function lua_resume(L: Plua_State; narg: integer): integer; cdecl; external LUA_NAME;
function lua_status(L: Plua_State): integer; cdecl; external LUA_NAME;

function lua_gc(L: Plua_State; what, Data: integer): integer; cdecl; external LUA_NAME;

function lua_error(L: Plua_State): integer; cdecl; noreturn; external LUA_NAME;
function lua_next(L: Plua_State; idx: integer): integer; cdecl; external LUA_NAME;
procedure lua_concat(L: Plua_State; n: integer); cdecl; external LUA_NAME;

function lua_getallocf(L: Plua_State; ud: PPointer): lua_Alloc; cdecl; external LUA_NAME;
procedure lua_setallocf(L: Plua_State; f: lua_Alloc; ud: Pointer); cdecl; external LUA_NAME;

procedure lua_pop(L: Plua_State; n: integer);
begin
  lua_settop(L, -n - 1);
end;

procedure lua_newtable(L: Plua_State);
begin
  lua_createtable(L, 0, 0);
end;

procedure lua_register(L: Plua_State; const n: pchar; f: lua_CFunction);
begin
  lua_pushcfunction(L, f);
  lua_setglobal(L, n);
end;

procedure lua_pushcfunction(L: Plua_State; f: lua_CFunction);
begin
  lua_pushcclosure(L, f, 0);
end;

function lua_strlen(L: Plua_State; i: integer): size_t;
begin
  Result := lua_objlen(L, i);
end;

function lua_isfunction(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TFUNCTION;
end;

function lua_istable(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TTABLE;
end;

function lua_islightuserdata(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TLIGHTUSERDATA;
end;

function lua_isheavyuserdata(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TUSERDATA;
end;

function lua_isnil(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TNIL;
end;

function lua_isboolean(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TBOOLEAN;
end;

function lua_isthread(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TTHREAD;
end;

function lua_isnone(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) = LUA_TNONE;
end;

function lua_isnoneornil(L: Plua_State; n: integer): boolean;
begin
  Result := lua_type(L, n) <= 0;
end;

procedure lua_pushliteral(L: Plua_State; s: pchar);
begin
  lua_pushlstring(L, s, Length(s));
end;

procedure lua_setglobal(L: Plua_State; const s: pchar); cdecl; external LUA_NAME;
function lua_getglobal(L: Plua_State; const s: pchar): integer; cdecl; external LUA_NAME;

function lua_tostring(L: Plua_State; i: integer): pchar;
begin
  Result := lua_tolstring(L, i, nil);
end;

procedure lua_getregistry(L: Plua_State);
begin
  lua_pushvalue(L, LUA_REGISTRYINDEX);
end;

function lua_getgccount(L: Plua_State): integer;
begin
  Result := lua_gc(L, LUA_GCCOUNT, 0);
end;

function lua_getstack(L: Plua_State; level: integer; ar: Plua_Debug): integer;
  cdecl; external LUA_NAME;
function lua_getinfo(L: Plua_State; const what: pchar; ar: Plua_Debug): integer;
  cdecl; external LUA_NAME;
function lua_getlocal(L: Plua_State; const ar: Plua_Debug; n: integer): pchar;
  cdecl; external LUA_NAME;
function lua_setlocal(L: Plua_State; const ar: Plua_Debug; n: integer): pchar;
  cdecl; external LUA_NAME;
function lua_getupvalue(L: Plua_State; funcindex: integer; n: integer): pchar;
  cdecl; external LUA_NAME;
function lua_setupvalue(L: Plua_State; funcindex: integer; n: integer): pchar;
  cdecl; external LUA_NAME;
function lua_sethook(L: Plua_State; func: lua_Hook; mask: integer; Count: integer): integer;
  cdecl; external LUA_NAME;
function lua_gethookmask(L: Plua_State): integer; cdecl; external LUA_NAME;
function lua_gethookcount(L: Plua_State): integer; cdecl; external LUA_NAME;

end.
