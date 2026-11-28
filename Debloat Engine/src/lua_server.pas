unit lua_server;

{$mode delphi}

interface

{$ifdef windows}

uses
  jwawindows, windows, Classes, SysUtils, lua, lauxlib, lualib, LuaHandler;

type
  t_lua_server_handler=class(TThread)
  private
    pipe: THandle;
    exec: tstringlist;
    result: qword;

    returncount: byte;
    results: array of qword;
    L: Plua_State;
    execute_lua_function_async: boolean;
    procedure execute_lua_script(async: boolean=false);
    procedure execute_lua_script_var;
    procedure execute_lua_function_internal;
    procedure execute_lua_function;
    procedure ExecuteScript;
    procedure execute_script_async;

    procedure create_lua_state_if_needed;
  protected
    procedure execute; override;

  public
    constructor create(pipe: THandle);
    destructor destroy; override;
  end;

  t_lua_server=class(TThread)
  private
    fname: string;
  protected
    procedure execute; override;
  public
    constructor create(name: string);
    destructor destroy; override;
    property name: string read fname;
  end;

var luaservers: TList;

function luaserver_exists(name: string): boolean;

{$endif}

implementation

{$ifdef windows}

resourcestring
  rs_a_luaserver_with_the_name = 'A luaserver with the name ';
  rs_already_exists = ' already exists';

type EPipeError=class(Exception);

function luaserver_exists(name: string): boolean;
var i: integer;
begin
  result:=true;
  for i:=0 to luaservers.count-1 do
    if t_lua_server(luaservers[i]).name=name then exit;

  result:=false;
end;

constructor t_lua_server_handler.create(pipe: THandle);
begin
  FreeOnTerminate:=true;
  self.pipe:=pipe;
  exec:=TStringlist.create;
  inherited create(false);
end;

destructor t_lua_server_handler.destroy;
begin
  exec.free;
  inherited destroy;
end;

procedure t_lua_server_handler.ExecuteScript;
var
  i,j: integer;
  top: integer;

begin
  top:=lua_gettop(lua_vm);
  i:=luahandler.lua_dostring(lua_vm, pchar(exec.text));
  if i=0 then
    result:=lua_tointeger(lua_vm, -1)
  else
    result:=0;

  if returncount>0 then
  begin
    if length(results)<returncount then
      setlength(results, returncount);

    for i:=0 to returncount-1 do
      results[(returncount-1)-i]:=lua_tointeger(lua_vm, -1-i);

  end;

  lua_settop(lua_vm, top);

end;

procedure t_lua_server_handler.create_lua_state_if_needed;
var
  i: integer;
  s: string;
begin
  if l=nil then
    l:=lua_vm;
end;

procedure t_lua_server_handler.execute_script_async;
var
  i,top: integer;
  s: string;
begin
  create_lua_state_if_needed;

  top:=lua_gettop(L);
  i:=luahandler.lua_dostring(L, pchar(exec.text));
  if i=0 then
    result:=lua_tointeger(L, -1)
  else
    result:=0;

  if returncount>0 then
  begin
    if length(results)<returncount then
      setlength(results, returncount);

    for i:=0 to returncount-1 do
      results[(returncount-1)-i]:=lua_tointeger(L, -1-i);

  end;

  lua_settop(L, top);
end;

procedure t_lua_server_handler.execute_lua_function_internal;
type TParamType=(pt_nil=0, ptBoolean=1, ptInt64=2, pt_int32=3, pt_number=4, ptString=5, pt_table=6, ptUnknown=255);

  procedure error;
  begin
    OutputDebugString('Read error');
    terminate;
  end;

var
  functionref: integer;
  br: dword;
  functionname: pchar;
  functionnamelength: word;
  paramcount: byte;
  returncount: byte;

  paramtype: byte;

  value: qword;
  value32: dword absolute value;
  doublevalue: double absolute value;
  v8: byte absolute value;

  stringlength: word;
  tempstring: pchar;
  i,j,t: integer;

  valid: integer;

  lvm: Plua_State;
  oldtop: integer;
begin
  if execute_lua_function_async then
    lvm:=L
  else
  begin
    lvm:=lua_vm;
  end;

  try
    oldtop:=lua_gettop(lvm);

    if not readfile(pipe, functionref, sizeof(functionref), br, nil) then raise EPipeError.Create('');

    if functionref<>0 then
    begin
      lua_rawgeti(lvm, LUA_REGISTRYINDEX, functionref);
    end
    else
    begin
      if not readfile(pipe, functionnamelength, sizeof(functionnamelength), br, nil) then raise EPipeError.Create('');

      getmem(functionname, functionnamelength+1);
      if not readfile(pipe, functionname^, functionnamelength, br, nil) then raise EPipeError.Create('');

      functionname[functionnamelength]:=#0;

      lua_getglobal(lvm, pchar(functionname));

      FreeMemAndNil(functionname);
    end;

    if not readfile(pipe, paramcount, sizeof(paramcount), br, nil) then raise EPipeError.Create('');

    for i:=0 to paramcount-1 do
    begin
      if not readfile(pipe, paramtype, sizeof(paramtype), br, nil) then raise EPipeError.Create('');

      case TParamType(paramtype) of
        pt_nil: lua_pushnil(lvm);

        ptBoolean:
        begin
          if not readfile(pipe, v8, sizeof(v8), br, nil) then raise EPipeError.Create('');
          lua_pushboolean(lvm, v8<>0);
        end;

        pt_int32:
        begin
          if not readfile(pipe, value32, sizeof(value32), br, nil) then raise EPipeError.Create('');
          lua_pushinteger(lvm, value32);
        end;

        ptInt64:
        begin
          if not readfile(pipe, value, sizeof(value), br, nil) then raise EPipeError.Create('');
          lua_pushinteger(lvm, value);
        end;

        pt_number:
        begin
          if not readfile(pipe, value, sizeof(value), br, nil) then raise EPipeError.Create('');
          lua_pushnumber(lvm, doublevalue);
        end;

        ptString:
        begin
          if not readfile(pipe, stringlength, sizeof(stringlength), br, nil) then raise EPipeError.Create('');
          getmem(tempstring, stringlength+1);

          if not readfile(pipe, tempstring[0], stringlength, br, nil) then raise EPipeError.Create('');

          tempstring[stringlength]:=#0;
          lua.lua_pushstring(lvm, tempstring);

          FreeMemAndNil(tempstring);
        end;

      end;

    end;

    if not readfile(pipe, returncount, sizeof(returncount), br, nil) then raise EPipeError.Create('');

    if lua_pcall(lvm, paramcount, returncount, 0)=0 then
    begin
      writefile(pipe, returncount, sizeof(returncount), br,nil);
      for i:=0 to returncount-1 do
      begin
        j:=-returncount+i;

        case lua_type(lvm, j) of
          LUA_TNIL:
          begin
            paramtype:=byte(pt_nil);
            if not writefile(pipe, paramtype, sizeof(paramtype), br, nil) then raise EPipeError.Create('');
          end;

          LUA_TBOOLEAN:
          begin
            paramtype:=byte(ptBoolean);
            if not writefile(pipe, paramtype, sizeof(paramtype), br, nil) then raise EPipeError.Create('');

            if lua_toboolean(lvm, j) then v8:=1 else v8:=0;
            if not writefile(pipe, v8, sizeof(v8), br, nil) then raise EPipeError.Create('');
          end;

          LUA_TNUMBER:
          begin
            valid:=0;
            value:=lua_tointegerx(lvm,j,@valid);

            if valid<>0 then
            begin
              paramtype:=byte(ptInt64);
              if not writefile(pipe, paramtype, sizeof(paramtype), br, nil) then raise EPipeError.Create('');
              if not writefile(pipe, value, sizeof(value), br, nil) then raise EPipeError.Create('');
            end
            else
            begin
              paramtype:=byte(pt_number);
              if not writefile(pipe, paramtype, sizeof(paramtype), br, nil) then raise EPipeError.Create('');

              doublevalue:=lua_tonumber(lvm, j);
              if not writefile(pipe, doublevalue, sizeof(doublevalue), br, nil) then raise EPipeError.Create('');
            end;
          end;

          LUA_TSTRING:
          begin
            paramtype:=byte(ptString);
            if not writefile(pipe, paramtype, sizeof(paramtype), br, nil) then raise EPipeError.Create('');

            tempstring:=lua.Lua_ToString(lvm, j);
            stringlength:=length(tempstring);

            if not writefile(pipe, stringlength, sizeof(stringlength), br, nil) then raise EPipeError.Create('');
            if not writefile(pipe, tempstring[0], stringlength, br, nil) then raise EPipeError.Create('');
          end;

          else
          begin
            paramtype:=255;
            if not writefile(pipe, paramtype, sizeof(paramtype), br, nil) then raise EPipeError.Create('');
          end;
        end;

      end;

    end
    else
    begin
      writefile(pipe, returncount, sizeof(returncount), br,nil);
      returncount:=0;
    end;

  except
    error;
  end;

  lua_settop(lvm, oldtop);
end;

procedure t_lua_server_handler.execute_lua_function;
var
  async: byte;
  br: dword;
begin
  if not readfile(pipe, async, 1, br, nil) then
  begin
    OutputDebugString('Read error');
    terminate;
  end;

  if async<>0 then
  begin
    execute_lua_function_async:=true;
    create_lua_state_if_needed;
    execute_lua_function_internal;
  end
  else
  begin
    execute_lua_function_async:=false;
    synchronize(execute_lua_function_internal);
  end;

end;

procedure t_lua_server_handler.execute_lua_script_var;
  procedure error;
  begin
    OutputDebugString('Read error');
    terminate;
  end;

var
  scriptsize: integer;
  br: dword;
  script: pchar;

  parameter: qword;
  i: integer;
  async: BOOLEAN;
begin
  async:=FALSE;
  if not readfile(pipe, async, 1, br, nil) then
  begin
    error;
    exit
  end;

  if readfile(pipe, scriptsize, sizeof(scriptsize), br, nil) then
  begin
    getmem(script, scriptsize+1);

    try
      if readfile(pipe, script^, scriptsize, br, nil) then
      begin
        script[scriptsize]:=#0;

        if readfile(pipe, parameter, 8, br, nil) then
        begin
          if readfile(pipe, returncount, 1, br, nil) then
          begin
            exec.clear;
            exec.Text:=script;

            exec.Insert(0, 'function _luaservercall'+inttostr(GetCurrentThreadId)+'(parameter)');
            exec.add('end');
            exec.add('return _luaservercall'+inttostr(GetCurrentThreadId)+'('+inttostr(parameter)+')');

            setlength(results, returncount);

            if not async then
              synchronize(executescript)
            else
              execute_script_async;

            for i:=0 to returncount-1 do
              if not writefile(pipe, results[i], 8, br, nil) then error;

          end
          else error;
        end
        else
          error;
      end
      else
        error;

    finally
      FreeMemAndNil(script);
    end;
  end
  else
    error;

end;

procedure t_lua_server_handler.execute_lua_script(async: boolean=false);
  procedure error;
  begin
    OutputDebugString('Read error');
    terminate;
  end;

var
  scriptsize: integer;
  br: dword;
  script: pchar;

  parameter: qword;
begin
  returncount:=1;
  if readfile(pipe, scriptsize, sizeof(scriptsize), br, nil) then
  begin
    getmem(script, scriptsize+1);

    try
      if readfile(pipe, script^, scriptsize, br, nil) then
      begin
        script[scriptsize]:=#0;

        if readfile(pipe, parameter, 8, br, nil) then
        begin
          exec.clear;
          exec.Text:=script;

          exec.Insert(0, 'function _luaservercall'+inttostr(GetCurrentThreadId)+'(parameter)');
          exec.add('end');
          exec.add('return _luaservercall'+inttostr(GetCurrentThreadId)+'('+inttostr(parameter)+')');

          if async then
            execute_script_async
          else
            synchronize(executescript);

          if not writefile(pipe, result, 8, br, nil) then
            error;
        end
        else
          error;
      end
      else
        error;

    finally
      FreeMemAndNil(script);
    end;
  end
  else
    error;

end;

procedure t_lua_server_handler.execute;
var
  command: byte;
  br: dword;
begin
  try
    while not terminated do
    begin
      ReadFile(pipe, command, sizeof(command), br, nil);
      case command of
        1: execute_lua_script(false);
        4: execute_lua_script(true);
        2: execute_lua_script_var;
        3: execute_lua_function;
        else terminate;
      end;
    end;

  finally
    CloseHandle(pipe);
  end;
end;

procedure t_lua_server.execute;
var
  pipe: THandle;
  a: SECURITY_ATTRIBUTES;
begin
  while not terminated do
  begin
    ZeroMemory(@a, sizeof(a));
    a.nLength:=sizeof(a);
    a.bInheritHandle:=TRUE;

    ConvertStringSecurityDescriptorToSecurityDescriptor('D:(D;;FA;;;NU)(A;;0x12019f;;;WD)(A;;0x12019f;;;CO)', SDDL_REVISION_1, a.lpSecurityDescriptor, nil);

    pipe:=CreateNamedPipe(pchar('\\.\pipe\'+name), PIPE_ACCESS_DUPLEX, PIPE_TYPE_BYTE or PIPE_READMODE_BYTE or PIPE_WAIT, 255, 16, 8192, 0, @a);
    LocalFree(HLOCAL(a.lpSecurityDescriptor));

    if ConnectNamedPipe(pipe, nil) or (GetLastError = ERROR_PIPE_CONNECTED) then
    begin

      t_lua_server_handler.create(pipe);
    end
    else
    begin
      OutputDebugString('Lua server connect error');
      CloseHandle(pipe);
    end;
  end;
end;

constructor t_lua_server.create(name: string);
var i: integer;
begin
  fname:=name;

  if luaserver_exists(name) then
    raise exception.create(rs_a_luaserver_with_the_name+name+rs_already_exists);

  luaservers.Add(self);

  inherited create(false);
end;

destructor t_lua_server.destroy;
begin
  inherited destroy;
end;

{$endif}

initialization

  {$ifdef windows}
  luaservers:=TList.create;
  {$endif}

end.
