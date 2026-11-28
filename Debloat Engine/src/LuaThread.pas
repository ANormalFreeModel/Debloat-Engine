unit LuaThread;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows, comobj,
  {$endif}
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler, syncobjs,
  SyncObjs2, NewKernelHandler;

procedure initialize_lua_thread;

implementation

uses LuaClass, LuaObject;

resourcestring
  rs_error_in_native_thread_called = 'Error in thread called ';
  rs_in_native_code = ' in native code:';
  rs_invalid_first_parameter_for_create_native_thread =
    'Invalid first parameter for createNativeThread';

type
  tce_thread = class(TThread)
  private
    fname: string;
    functionid: integer;
    L: PLua_State;
    newstate: boolean;
    newstate_script: string;
    fresult: string;
    procedure setname(newname: string);
  public
    syncfunction: integer;
    syncparam: integer;
    syncparamcount: integer;
    procedure sync;
    procedure Execute; override;
    destructor Destroy; override;
    constructor Create(L: Plua_State; functionid: integer; suspended: boolean); overload;
    constructor Create(script: string; suspended: boolean); overload;
  published
    property Name: string read fname write setname;
    property Terminated;
    property Finished;
    property Result: string read fresult;
  end;

procedure tce_thread.sync;
var
  paramcount: integer;
  i: integer;
begin

  lua_rawgeti(L, LUA_REGISTRYINDEX, syncfunction);
  luaclass_new_class(L, self);

  if syncparam > 0 then
  begin
    if syncparamcount = 0 then
      syncparamcount := 1;

    for i := 0 to syncparamcount - 1 do
      lua_pushvalue(L, syncparam + i);

    paramcount := 1 + syncparamcount;
  end
  else
  begin
    lua_pushnil(L);
    paramcount := 2;
  end;

  lua_pcall(L, paramcount, 1, 0);
end;

procedure tce_thread.setname(newname: string);
begin
  fname := newname;
  NameThreadForDebugging(newname, GetCurrentThreadId);
end;

procedure tce_thread.Execute;
var
  errorstring: string;
  extraparamcount: integer;

  newstate_script_wrapper: TStringList;
  r: integer;
begin

  {$ifdef windows}
  CoInitializeEx(nil,0);
  {$endif}

  try
    if newstate then
    begin
      newstate_script_wrapper := TStringList.Create;
      newstate_script_wrapper.Insert(0, 'return function(t)');
      newstate_script_wrapper.AddText(newstate_script);
      newstate_script_wrapper.add('end');

      r := lua_dostring(L, PChar(newstate_script_wrapper.Text));
      newstate_script_wrapper.Free;

      if r <> 0 then
      begin
        if lua_isstring(L, -1) then
          errorstring := ':' + Lua_ToString(L, -1)
        else
          errorstring := '';

        lua_getglobal(L, 'print');
        lua_pushstring(L, rs_error_in_native_thread_called + Name + ':' + errorstring);
        lua_pcall(L, 1, 0, 0);
        exit;
      end;

      extraparamcount := 0;
    end
    else
    begin
      extraparamcount := lua_gettop(L);

      lua_rawgeti(L, LUA_REGISTRYINDEX, functionid);

      lua_insert(L, 1);
    end;

    luaclass_new_class(L, self);
    lua_insert(L, 2);

    if lua_pcall(L, 1 + extraparamcount, 1, 0) <> 0 then
    begin
      if lua_isstring(L, -1) then
        errorstring := ':' + Lua_ToString(L, -1)
      else
        errorstring := '';

      lua_getglobal(L, 'print');
      lua_pushstring(L, rs_error_in_native_thread_called + Name + ':' + errorstring);
      lua_pcall(L, 1, 0, 0);
    end
    else
    begin
      fresult := Lua_ToString(L, -1);
      lua_pop(L, 1);
    end;
  except
    on e: Exception do
    begin
      lua_getglobal(L, 'print');
      lua_pushstring(L, rs_error_in_native_thread_called + Name + rs_in_native_code + e.Message);
      lua_pcall(L, 1, 0, 0);
    end;
  end;

  OutputDebugString('Lua thread terminated');
end;

destructor tce_thread.Destroy;
begin

  luaL_unref(L, LUA_REGISTRYINDEX, functionid);

  lua_pushnil(L);
  lua_setglobal(L, PChar('CELUATHREAD_' + IntToHex(ptruint(L), 8)));

  if newstate then
    lua_close(L);

  inherited Destroy;
end;

constructor tce_thread.Create(L: PLua_state; functionid: integer; suspended: boolean);
begin
  self.l := l;
  self.functionid := functionid;
  Name := 'Unnamed';

  inherited Create(suspended);
end;

constructor tce_thread.Create(script: string; suspended: boolean);
begin

  newstate := True;
  l := luaL_newstate;
  luaL_openlibs(L);
  luaHandler.init_limited_luastate(L);

  newstate_script := script;
  Name := 'Unnamed newstate';

  inherited Create(suspended);
end;

function create_native_thread_internal(L: PLua_State; suspended: boolean): integer; cdecl;
var
  f: integer;
  routine: string;

  c: tce_thread;

  newL: Plua_State;
  s: string;

  paramcount: integer;
  i, v: integer;
begin
  Result := 0;

  paramcount := lua_gettop(L);

  if paramcount >= 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);

      lua_getglobal(L, PChar(routine));
      f := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
      raise Exception.Create(rs_invalid_first_parameter_for_create_native_thread);

    newL := lua_newthread(L);

    s := 'CELUATHREAD_' + IntToHex(ptruint(newL), 8);
    lua_setglobal(L, PChar(s));

    lua_sethook(newL, nil, 0, 0);

    for i := 2 to paramcount do
    begin

      lua_pushvalue(L, i);
      v := luaL_ref(L, LUA_REGISTRYINDEX);
      lua_rawgeti(newL, LUA_REGISTRYINDEX, v);

      lua_unref(L, v);
    end;

    lua_pop(L, lua_gettop(L));

    c := tce_thread.Create(newL, f, True);
    luaclass_new_class(L, c);
    Result := 1;

    c.FreeOnTerminate := True;

    if not suspended then
      c.Start;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function lua_create_critical_section(L: PLua_State): integer; cdecl;
var
  cs: TCriticalSection;
begin
  cs := TCriticalSection.Create;
  luaclass_new_class(L, cs);
  Result := 1;
end;

function lua_create_event(L: PLua_State): integer; cdecl;
var
  e: TEvent;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    e := TEvent.Create(nil, lua_toboolean(L, 1), lua_toboolean(L, 2), '');
    luaclass_new_class(L, e);
    Result := 1;
  end;
end;

function lua_create_semaphore(L: PLua_State): integer; cdecl;
var
  s: TSemaphore;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    s := TSemaphore.Create(lua_tointeger(L, 1));
    luaclass_new_class(L, s);
    Result := 1;
  end;
end;

function lua_create_multi_read_exclusive_write_synchronizer(L: PLua_State): integer; cdecl;
var
  mrew: TMultiReadExclusiveWriteSynchronizer;
begin
  mrew := TMultiReadExclusiveWriteSynchronizer.Create;
  luaclass_new_class(L, mrew);
  Result := 1;
end;

function lua_get_cpu_count(L: PLua_State): integer; cdecl;
begin
  Result := 1;
  lua_pushinteger(L, GetCPUCount);
end;

function create_native_thread(L: PLua_State): integer; cdecl;
begin
  Result := create_native_thread_internal(L, False);
end;

function create_native_thread_suspended(L: PLua_State): integer; cdecl;
begin
  Result := create_native_thread_internal(L, True);
end;

function create_native_thread_new_state(L: PLua_State): integer; cdecl;
var
  script: string;
  t: tce_thread;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    script := Lua_ToString(L, 1);

    if script <> '' then
    begin
      t := tce_thread.Create(script, False);
      luaclass_new_class(L, t);
      Result := 1;
    end;
  end;
end;

function thread_free_on_terminate(L: PLua_State): integer; cdecl;
var
  c: tce_thread;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
    c.FreeOnTerminate := lua_toboolean(L, 1);
end;

function thread_synchronize(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;

  c: tce_thread;

  newL: Plua_State;
  param_start, paramcount: integer;
begin
  Result := 0;
  c := luaclass_get_class_object(L, @param_start, @paramcount);

  if paramcount >= 1 then
  begin
    if lua_isfunction(L, param_start) then
    begin
      lua_pushvalue(L, param_start);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

    end
    else
    if lua_isstring(L, param_start) then
    begin
      routine := lua_tostring(L, param_start);

      lua_getglobal(L, PChar(routine));
      f := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
      exit;

    c.syncfunction := f;
    if paramcount >= 2 then
    begin
      c.syncparam := param_start + 1;
      c.syncparamcount := paramcount - 1;
    end
    else
      c.syncparam := 0;

    c.Synchronize(c, c.sync);

    luaL_unref(L, LUA_REGISTRYINDEX, f);

    Result := 1;
  end;
end;

function thread_waitfor(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  c: tce_thread;
begin
  Result := 0;
  c := luaclass_get_class_object(L);
  c.WaitFor;
end;

function thread_terminate(L: PLua_State): integer; cdecl;
begin
  tce_thread(luaclass_get_class_object(L)).Terminate;
  Result := 0;
end;

function thread_suspend(L: PLua_State): integer; cdecl;
begin
  tce_thread(luaclass_get_class_object(L)).Suspend;
  Result := 0;
end;

function thread_resume(L: PLua_State): integer; cdecl;
begin
  tce_thread(luaclass_get_class_object(L)).Resume;
  Result := 0;
end;

procedure thread_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'freeOnTerminate',
    thread_free_on_terminate);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'synchronize', thread_synchronize);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'waitfor', thread_waitfor);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'terminate', thread_terminate);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'suspend', thread_suspend);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'resume', thread_resume);
end;

function criticalsection_enter(L: PLua_State): integer; cdecl;
begin
  TCriticalSection(luaclass_get_class_object(L)).Enter;
  Result := 0;
end;

function criticalsection_leave(L: PLua_State): integer; cdecl;
begin
  TCriticalSection(luaclass_get_class_object(L)).Leave;
  Result := 0;
end;

function criticalsection_try_enter(L: PLua_State): integer; cdecl;
begin
  lua_pushboolean(L, TCriticalSection(luaclass_get_class_object(L)).TryEnter);
  Result := 1;
end;

procedure criticalsection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enter', criticalsection_enter);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'leave', criticalsection_leave);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'acquire', criticalsection_enter);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'release', criticalsection_leave);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'tryEnter',
    criticalsection_try_enter);
end;

function event_reset_event(L: PLua_State): integer; cdecl;
begin
  TEvent(luaclass_get_class_object(L)).ResetEvent;
  Result := 0;
end;

function event_set_event(L: PLua_State): integer; cdecl;
begin
  TEvent(luaclass_get_class_object(L)).setEvent;
  Result := 0;
end;

function event_waitfor(L: PLua_State): integer; cdecl;
begin
  if lua_gettop(L) = 0 then exit(0);

  lua_pushinteger(L, integer(TEvent(luaclass_get_class_object(L)).WaitFor(lua_tointeger(L, 1))));
  Result := 1;
end;

procedure event_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'resetEvent', event_reset_event);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setEvent', event_set_event);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'waitFor', event_waitFor);
end;

function semaphore_acquire(L: PLua_State): integer; cdecl;
begin
  TSemaphore(luaclass_get_class_object(L)).Acquire;
  Result := 0;
end;

function semaphore_release(L: PLua_State): integer; cdecl;
begin
  TSemaphore(luaclass_get_class_object(L)).Release;
  Result := 0;
end;

procedure semaphore_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'acquire', semaphore_acquire);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'release', semaphore_release);
end;

function mrew_begin_write(L: PLua_State): integer; cdecl;
begin
  TMultiReadExclusiveWriteSynchronizer(luaclass_get_class_object(L)).Beginwrite;
  Result := 0;
end;

function mrew_end_write(L: PLua_State): integer; cdecl;
begin
  TMultiReadExclusiveWriteSynchronizer(luaclass_get_class_object(L)).Endwrite;
  Result := 0;
end;

function mrew_begin_read(L: PLua_State): integer; cdecl;
begin
  TMultiReadExclusiveWriteSynchronizer(luaclass_get_class_object(L)).BeginRead;
  Result := 0;
end;

function mrew_end_read(L: PLua_State): integer; cdecl;
begin
  TMultiReadExclusiveWriteSynchronizer(luaclass_get_class_object(L)).EndRead;
  Result := 0;
end;

procedure mrew_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginWrite', mrew_begin_write);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endWrite', mrew_end_write);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'beginRead', mrew_begin_read);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endRead', mrew_end_read);
end;

procedure initialize_lua_thread;
begin
  lua_register(lua_vm, 'createNativeThread', create_native_thread);
  lua_register(lua_vm, 'createNativeThreadNewState', create_native_thread_new_state);
  lua_register(lua_vm, 'createNativeThreadSuspended', create_native_thread_suspended);
  lua_register(lua_vm, 'createThread', create_native_thread);
  lua_register(lua_vm, 'createThreadNewState', create_native_thread_new_state);
  lua_register(lua_vm, 'createThreadSuspended', create_native_thread_suspended);
  lua_register(lua_vm, 'getCPUCount', lua_get_cpu_count);
  lua_register(lua_vm, 'thread_freeOnTerminate', thread_free_on_terminate);
  lua_register(lua_vm, 'thread_synchronize', thread_synchronize);
  lua_register(lua_vm, 'thread_waitfor', thread_waitfor);

  lua_register(lua_vm, 'createCriticalSection', lua_create_critical_section);
  lua_register(lua_vm, 'createEvent', lua_create_event);
  lua_register(lua_vm, 'createSemaphore', lua_create_semaphore);
  lua_register(lua_vm, 'createMultiReadExclusiveWriteSynchronizer',
    lua_create_multi_read_exclusive_write_synchronizer);
end;

initialization
  luaclass_register(TThread, thread_add_meta_data);

  luaclass_register(TCriticalSection, criticalsection_add_meta_data);
  luaclass_register(TEvent, event_add_meta_data);
  luaclass_register(TSemaphore, semaphore_add_meta_data);
  luaclass_register(TMultiReadExclusiveWriteSynchronizer, mrew_add_meta_data);

end.
