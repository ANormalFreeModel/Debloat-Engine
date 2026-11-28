unit luaJit;

{$mode delphi}

interface

{$IFDEF windows}
uses
  windows, Classes, SysUtils, lua;

const LUAJIT_VERSION = 'LuaJIT 2.0.0-beta5';
const LUAJIT_VERSION_NUM = 20000;

const LUAJIT_COPYRIGHT = 'Copyright (C) 2005-2010 Mike Pall';
const LUAJIT_URL = 'http://luajit.org/';

const LUAJIT_MODE_MASK = $00ff;

const
  LUAJIT_MODE_ENGINE=0;
  LUAJIT_MODE_DEBUG=1;

  LUAJIT_MODE_FUNC=2;
  LUAJIT_MODE_ALLFUNC=3;
  LUAJIT_MODE_ALLSUBFUNC=4;

  LUAJIT_MODE_TRACE=5;

  LUAJIT_MODE_WRAPCFUNC = $10;

  LUAJIT_MODE_MAX=$11;

const LUAJIT_MODE_OFF = $0000;
const LUAJIT_MODE_ON = $0100;
const LUAJIT_MODE_FLUSH = $0200;

function lua_jit_setmode(L: Plua_State; idx: integer; mode: integer): integer;
{$ENDIF}

implementation

{$IFDEF windows}
var
  _lua_jit_setmode : function(L: Plua_State; idx: integer; mode: integer): integer; cdecl;

function lua_jit_setmode(L: Plua_State; idx: integer; mode: integer): integer;
begin
  if assigned(_lua_jit_setmode) then
    result:=_lua_jit_setmode(L, idx, mode)
  else
    result:=0;
end;

procedure initialize_lua_jit;
var h: THandle;
begin
  h:=LoadLibrary(LUA_LIB_NAME);
  if h<>0 then
    _lua_jit_setmode:=getProcAddress(h,'luaJIT_setmode');
end;

initialization
  initialize_lua_jit;
{$ENDIF}

end.
