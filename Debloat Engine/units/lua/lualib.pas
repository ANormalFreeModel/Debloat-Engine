
{$IFDEF FPC}{$MODE OBJFPC}{$H+}{$ENDIF}

unit lualib;

interface

uses
  Lua;

const
  LUA_COLIBNAME = 'coroutine';
  LUA_TABLIBNAME = 'table';
  LUA_IOLIBNAME = 'io';
  LUA_OSLIBNAME = 'os';
  LUA_STRLINAME = 'string';
  LUA_MATHLIBNAME = 'math';
  LUA_DBLIBNAME = 'debug';
  LUA_LOADLIBNAME = 'package';

function luaopen_base(L: Plua_State): longbool; cdecl;
function luaopen_table(L: Plua_State): longbool; cdecl;
function luaopen_io(L: Plua_State): longbool; cdecl;
function luaopen_string(L: Plua_State): longbool; cdecl;
function luaopen_math(L: Plua_State): longbool; cdecl;
function luaopen_debug(L: Plua_State): longbool; cdecl;
function luaopen_package(L: Plua_State): longbool; cdecl;

procedure luaL_openlibs(L: Plua_State); cdecl;

function lua_baselibopen(L: Plua_State): longbool;
function lua_tablibopen(L: Plua_State): longbool;
function lua_iolibopen(L: Plua_State): longbool;
function lua_strlibopen(L: Plua_State): longbool;
function lua_mathlibopen(L: Plua_State): longbool;
function lua_dblibopen(L: Plua_State): longbool;

implementation

function luaopen_base(L: Plua_State): longbool; cdecl; external LUA_LIB_NAME;
function luaopen_table(L: Plua_State): longbool; cdecl; external LUA_LIB_NAME;
function luaopen_io(L: Plua_State): longbool; cdecl; external LUA_LIB_NAME;
function luaopen_string(L: Plua_State): longbool; cdecl; external LUA_LIB_NAME;
function luaopen_math(L: Plua_State): longbool; cdecl; external LUA_LIB_NAME;
function luaopen_debug(L: Plua_State): longbool; cdecl; external LUA_LIB_NAME;
function luaopen_package(L: Plua_State): longbool; cdecl; external LUA_LIB_NAME;

procedure luaL_openlibs(L: Plua_State); cdecl; external LUA_LIB_NAME;

function lua_baselibopen(L: Plua_State): longbool;
begin
  Result := luaopen_base(L);
end;

function lua_tablibopen(L: Plua_State): longbool;
begin
  Result := luaopen_table(L);
end;

function lua_iolibopen(L: Plua_State): longbool;
begin
  Result := luaopen_io(L);
end;

function lua_strlibopen(L: Plua_State): longbool;
begin
  Result := luaopen_string(L);
end;

function lua_mathlibopen(L: Plua_State): longbool;
begin
  Result := luaopen_math(L);
end;

function lua_dblibopen(L: Plua_State): longbool;
begin
  Result := luaopen_debug(L);
end;

end.
