unit LuaDebug;

{$mode delphi}

interface

uses
  Classes, SysUtils, newkernelhandler, debug, DebugHelper,
  DebuggerInterfaceAPIWrapper, lua, lualib, lauxlib, LuaHandler{$ifdef darwin},macport{$endif};

procedure initialize_lua_debug;

implementation

function debug_set_last_branch_recording(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  newstate: boolean;
begin
  OutputDebugString('debug_setLastBranchRecording');
  Result := 0;

  parameters := lua_gettop(L);
  {$ifdef windows}
  if parameters=1 then
  begin
    newstate:=lua_toboolean(L, -1);
    DBKDebug_SetStoreLBR(newstate);
  end;
  {$endif}

  lua_pop(L, parameters);
end;

function debug_get_max_last_branch_record(L: PLua_State): integer; cdecl;
var
  max: integer;
begin
  Result := 1;

  if current_debugger_interface <> nil then
    max := current_debugger_interface.get_last_branch_records(nil)
  else
    max := -1;

  lua_pop(L, lua_gettop(L));
  lua_pushinteger(L, max);
end;

function debug_get_last_branch_record(L: PLua_State): integer; cdecl;
type
  TQwordArray = array [0..0] of qword;
  PQwordArray = ^Tqwordarray;
var
  parameters: integer;
  Value: ptruint;
  max: integer;
  index: integer;
  lbrbuf: PQwordArray;
begin
  Result := 0;

  parameters := lua_gettop(L);

  if parameters = 1 then
  begin
    index := lua_tointeger(L, -1);
    lua_pop(L, parameters);

    if current_debugger_interface <> nil then
    begin
      max := current_debugger_interface.get_last_branch_records(nil);
      getmem(lbrbuf, max * sizeof(qword));
      try
        max := current_debugger_interface.get_last_branch_records(lbrbuf);
        if index <= max then
          lua_pushinteger(L, lbrbuf[index]);

        Result := 1;
      finally
        FreeMemAndNil(lbrbuf);
      end;
    end;

  end
  else
    lua_pop(L, parameters);
end;

function debug_get_xmm_pointer(L: PLua_State): integer; cdecl;
var
  c: ptruint;
  xmmreg: integer;
  parameters: integer;
begin
  Result := 1;
  c := 0;

  parameters := lua_gettop(L);

  if parameters = 1 then
  begin
    xmmreg := lua_tointeger(L, -1);
    if (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) then
      c := ptruint(@debuggerthread.CurrentThread.context.
        {$ifdef cpu64}
FltSave.
        {$else}
        ext.
        {$endif}
        XmmRegisters[xmmreg]);
  end;

  lua_pop(L, lua_gettop(L));
  lua_pushinteger(L, c);
end;

procedure initialize_lua_debug;
begin
  lua_register(lua_vm, 'debug_setLastBranchRecording', debug_set_last_branch_recording);
  lua_register(lua_vm, 'debug_getMaxLastBranchRecord', debug_get_max_last_branch_record);
  lua_register(lua_vm, 'debug_getLastBranchRecord', debug_get_last_branch_record);
  lua_register(lua_vm, 'debug_getXMMPointer', debug_get_xmm_pointer);

end;

end.
