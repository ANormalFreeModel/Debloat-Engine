unit LuaRemoteExecutor;

{$mode delphi}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}

  {$ifdef darwin}
  macport,
  {$endif}

  Classes, SysUtils, Math;

type
  t_stubdata = record
    address: ptruint;
    parameters: array of integer;
  end;

type
  t_remote_executor_shared_memory = record
    has_data_event_handle: QWORD;
    has_processed_data_event_handle: QWORD;
    Command: QWORD;
    Address: QWORD;
    ReturnValue: QWORD;
    param_start: byte;

  end;

  p_remote_executor_shared_memory = ^t_remote_executor_shared_memory;

  t_exec_buffer = record
    parameternr: integer;
    Data: ptruint;
    length: integer;
  end;

  Tvalueinfo = record
    Value: qword;
    bytesize: integer;
  end;

  t_exec_buffer_array = array of t_exec_buffer;

  t_remote_executor = class
  private
    targeted_process_id: dword;
    has_data_event_handle: THandle;
    has_processed_data_event_handle: THandle;

    shared_memory_size: integer;
    sharedMemory: p_remote_executor_shared_memory;
    shared_memory_client_location: QWORD;

    memmap: THandle;
    remote_mem_map_handle: THandle;

    executor_thread_handle: THandle;
    executor_thread_exec_memory: ptruint;

    last_buffers: t_exec_buffer_array;
    procedure wait_for_processed_data_event(timeout: dword);
    procedure grow_shared_memory_size(newsize: integer; timeout: DWORD);
    function local_to_remote_address(LocalAddress: ptruint): ptruint;
  public
    procedure execute_stub(stubdata: t_stubdata; values: array of Tvalueinfo; timeout: dword);
    function wait_till_done_and_get_result(timeout: integer;
      var Buffers: t_exec_buffer_array): QWORD;
    constructor Create;
    destructor Destroy; override;
  end;

procedure initialize_lua_remote_executor;

implementation

uses ProcessHandlerUnit, autoassembler, commonTypeDefs, lua, luahandler, luaclass,
  LuaObject, LuaByteTable, Clipbrd;

const
  CMD_RELOADMEM = 0;
  CMD_EXECUTE = 1;
  CMD_QUIT = 2;

procedure t_remote_executor.wait_for_processed_data_event(timeout: dword);
var
  starttime: qword;
  r: dword;
begin
  {$ifdef windows}
  starttime:=gettickcount64;
  repeat
    r:=WaitForSingleObject(has_processed_data_event_handle, min(timeout,100));
    if (r<>WAIT_OBJECT_0) and (timeout>0) then
      CheckSynchronize;
  until (r<>WAIT_TIMEOUT) or (timeout=0) or ((timeout<>$ffffffff) and (gettickcount64>starttime+timeout));

  if r<>WAIT_OBJECT_0 then
    raise exception.Create('Timeout');
  {$else}
  raise Exception.Create('Not yet implemented');
  {$endif}
end;

function t_remote_executor.wait_till_done_and_get_result(timeout: integer;
  var Buffers: t_exec_buffer_array): QWORD;
begin
  wait_for_processed_data_event(timeout);

  buffers := last_buffers;
  Result := sharedMemory^.ReturnValue;
end;

function t_remote_executor.local_to_remote_address(LocalAddress: ptruint): ptruint;
begin
  Result := shared_memory_client_location + (LocalAddress - ptruint(sharedMemory));
end;

procedure t_remote_executor.execute_stub(stubdata: t_stubdata; values: array of Tvalueinfo;
  timeout: dword);
var
  i: integer;
  r: dword;
  len: integer;

  paramsizeneeded: integer;

  sizeneeded: integer;

  current_param: ptruint;

  dataPosition: ptruint;

  exec_buffer: t_exec_buffer;
begin
  {$ifdef windows}
  if length(stubdata.parameters)<>length(values) then
    raise exception.create('Incorrect parameter count');

  sizeneeded:=0;
  paramsizeneeded:=0;

  for i:=0 to length(stubdata.parameters)-1 do
  begin

    case stubdata.parameters[i] of
      0,1:
      begin
        inc(sizeneeded, processhandler.pointersize);
        inc(paramsizeneeded, processhandler.pointersize);
      end;

      2:
      begin
        inc(sizeneeded, 8);
        inc(paramsizeneeded,8);
      end;
      3:
      begin
        inc(sizeneeded, processhandler.pointersize+strlen(pchar(values[i].value))+32);
        inc(paramsizeneeded, processhandler.pointersize);
      end;

      4:
      begin
        inc(sizeneeded, processhandler.pointersize+StrLen(pwidechar(values[i].value))+32);
        inc(paramsizeneeded, processhandler.pointersize);
      end;

      else
      begin
        if stubdata.parameters[i]<0 then
          inc(sizeneeded, processhandler.pointersize+32+values[i].bytesize)
        else
          inc(sizeNeeded, processhandler.pointersize);

        inc(paramsizeneeded, processhandler.pointersize);
      end;
    end;
  end;

  if sizeneeded>shared_memory_size then
    grow_shared_memory_size(sizeneeded*2+1024, timeout);

  wait_for_processed_data_event(timeout);

  sharedMemory^.Command:=CMD_EXECUTE;
  sharedMemory^.Address:=stubdata.address;
  sharedMemory^.ReturnValue:=0;
  current_param:=ptruint(@sharedMemory^.param_start);
  dataPosition:=align(ptruint(@sharedMemory^.param_start)+paramsizeneeded,16);

  setlength(last_buffers,0);

  for i:=0 to length(stubdata.parameters)-1 do
  begin

    case stubdata.parameters[i] of
      0,1:
      begin
        if processhandler.is64Bit then
          pqword(current_param)^:=values[i].value
        else
          pdword(current_param)^:=values[i].value;

        inc(current_param, processhandler.pointersize);
      end;

      2:
      begin
        pqword(current_param)^:=values[i].value;
        inc(current_param, 8);
      end;

      3:
      begin
        if processhandler.is64Bit then
          pqword(current_param)^:=local_to_remote_address(DataPosition)
        else
          pdword(current_param)^:=local_to_remote_address(DataPosition);

        len:=strlen(pchar(values[i].value))+1;
        strcopy(pchar(dataPosition),pchar(values[i].value));
        dataposition:=align(DataPosition+len,16);

        inc(current_param, processhandler.pointersize);
      end;

      4:
      begin
        if processhandler.is64Bit then
          pqword(current_param)^:=local_to_remote_address(DataPosition)
        else
          pdword(current_param)^:=local_to_remote_address(DataPosition);

        len:=strlen(pwidechar(values[i].value))+2;
        strcopy(pwidechar(dataPosition),pwidechar(values[i].value));
        dataposition:=align(DataPosition+len,16);

        inc(current_param, processhandler.pointersize);
      end;

      else
      begin
        if stubdata.parameters[i]<0 then
        begin
          len:=values[i].bytesize;
          if processhandler.is64Bit then
            pqword(current_param)^:=local_to_remote_address(DataPosition)
          else
            pdword(current_param)^:=local_to_remote_address(DataPosition);

          if (stubdata.parameters[i] and (1 shl 29))=0 then
          begin
            exec_buffer.parameternr:=i;
            exec_buffer.length:=len;
            exec_buffer.data:=DataPosition;

            setlength(last_buffers, length(last_buffers)+1);
            last_buffers[length(last_buffers)-1]:=exec_buffer;
          end;

          if (stubdata.parameters[i] and (1 shl 30))=0 then
            copymemory(pointer(dataPosition),pointer(values[i].value),len);

          dataposition:=align(DataPosition+len,16);

          inc(current_param, processhandler.pointersize);
        end
        else
        begin

          if processhandler.is64Bit then
            pqword(current_param)^:=values[i].value
          else
            pdword(current_param)^:=values[i].value;

          inc(current_param, processhandler.pointersize);
        end;
      end;
    end;

  end;

  ResetEvent(has_processed_data_event_handle);
  SetEvent(has_data_event_handle);

  {$else}
  raise Exception.Create('Not yet implemented');
  {$endif}
end;

procedure t_remote_executor.grow_shared_memory_size(newsize: integer; timeout: DWORD);
var
  newmemmap: THandle;
  new_shared_memory: pointer;

  old_shared_memory: p_remote_executor_shared_memory;
  oldmemmap: THandle;
begin
  {$ifdef windows}
  if newsize>shared_memory_size then
  begin
    old_shared_memory:=sharedmemory;
    oldmemmap:=memmap;

    wait_for_processed_data_event(timeout);

    newmemmap:=CreateFileMapping(INVALID_HANDLE_VALUE,nil,PAGE_READWRITE,0,newsize,nil);
    if (newmemmap=0) or (newmemmap=INVALID_HANDLE_VALUE) then raise exception.create('Remap: Failure creating remote executor filemapping');

    new_shared_memory:=MapViewOfFile(newmemmap,FILE_MAP_READ or FILE_MAP_WRITE,0,0,newsize);
    if new_shared_memory=nil then
      raise exception.create('Remap: Failure mapping memorymap into memory');

    if not DuplicateHandle(GetCurrentProcess, newmemmap, processhandle, @remote_mem_map_handle, 0, false, DUPLICATE_SAME_ACCESS) then
      raise exception.create('Remap: Failure duplicating memmap handle');

    zeromemory(new_shared_memory, newsize);
    copymemory(new_shared_memory, sharedmemory, shared_memory_size);

    sharedMemory^.Address:=remote_mem_map_handle;
    sharedMemory^.Command:=CMD_RELOADMEM;

    ResetEvent(has_processed_data_event_handle);
    setevent(has_data_event_handle);

    wait_for_processed_data_event(timeout);

    memmap:=newmemmap;
    sharedMemory:=new_shared_memory;
    shared_memory_client_location:=sharedmemory^.ReturnValue;
    shared_memory_size:=newsize;

    UnmapViewOfFile(old_shared_memory);
    CloseHandle(oldmemmap);

  end;
  {$endif}
end;

constructor t_remote_executor.Create;
var
  h: THandle;

  disableinfo: t_disable_info;
  executor_thread_id: dword;
  script: TStringList = nil;
begin
  {$ifdef windows}
  shared_memory_size:=5*8;
  memmap:=CreateFileMapping(INVALID_HANDLE_VALUE,nil,PAGE_READWRITE,0,shared_memory_size,nil);
  if (memmap=0) or (memmap=INVALID_HANDLE_VALUE) then raise exception.create('Failure creating remote executor filemapping');

  sharedMemory:=MapViewOfFile(memmap,FILE_MAP_READ or FILE_MAP_WRITE,0,0,shared_memory_size);
  if sharedmemory=nil then
    raise exception.create('Failure mapping memorymap into memory');

  zeromemory(sharedMemory, shared_memory_size);

  has_data_event_handle:=CreateEvent(nil,false,false,nil);
  has_processed_data_event_handle:=CreateEvent(nil,true,false,nil);

  if not DuplicateHandle(GetCurrentProcess, has_data_event_handle, processhandle, @(sharedmemory^.has_data_event_handle), 0, false, DUPLICATE_SAME_ACCESS) then
    raise exception.create('Failure duplicating HasDataEventHandle');

  if  not DuplicateHandle(GetCurrentProcess, has_processed_data_event_handle, processhandle, @(sharedmemory^.has_processed_data_event_handle), 0, false, DUPLICATE_SAME_ACCESS) then
    raise exception.create('Failure duplicating HasProcessedDataEventHandle');

  if  not DuplicateHandle(GetCurrentProcess, MemMap, processhandle, @remote_mem_map_handle, 0, false, DUPLICATE_SAME_ACCESS) then
    raise exception.create('Failure duplicating HasProcessedDataEventHandle');

  disableinfo:=t_disable_info.create;
  script:=tstringlist.create;
  try
    script.add('alloc(Executor,2048)');
    script.add('Executor:');
    if processhandler.is64Bit then
    begin
      script.add('sub rsp,18');
      script.add('mov rbp,rsp');
      script.add('mov [rbp],0');
      script.add('mov [rbp+8],rcx');

      script.add('sub rsp,30');
    end
    else
    begin
      script.add('mov ecx,[esp+4]');
      script.add('sub esp,c');
      script.add('mov ebp,esp');

      script.add('mov [ebp],0');
      script.add('mov [ebp+4],ecx');
    end;

    script.add('reinit:');
    script.add('cmp [rbp],0');
    script.add('je short getSharedMemory');

    if processhandler.is64Bit then
      script.add('mov rcx,[rbp]')
    else
      script.add('push [ebp]');

    script.add('call unmapviewoffile');

    if processhandler.is64Bit then
      script.add('mov rcx,[rbp+10]')
    else
      script.add('mov rcx,[rbp+8]');

    script.add('call CloseHandle');

    script.add('getSharedMemory:');
    if processhandler.is64Bit then
    begin
      script.add('mov rcx,[rbp+8]');
      script.add('mov rdx,6');
      script.add('mov r8,0');
      script.add('mov r9,0');
      script.add('mov [rsp+20],0');
    end
    else
    begin
      script.add('push 0');
      script.add('push 0');
      script.add('push 0');
      script.add('push 6');
      script.add('push [ebp+4]');
    end;
    script.add('call mapviewoffile');

    script.add('cmp rax,0');
    script.add('je end');

    script.add('mov [rbp],rax');
    script.add('mov [rax+20],rax');

    if processhandler.is64Bit then
      script.add('mov rcx,[rax+8]')
    else
      script.add('push [rax+8]');

    script.add('call SetEvent');
    script.add('cmp rax,0');
    script.add('je end');

    script.add('workloop:');

    if processhandler.is64Bit then
    begin
      script.add('mov rcx,[rbp+0]');
      script.add('mov rcx,[rcx]');
      script.add('mov rdx,FFFFFFFF');
    end
    else
    begin
      script.add('push ffffffff');
      script.add('mov eax,[ebp+0]');
      script.add('push [eax]');
    end;
    script.add('call WaitForSingleObject');

    script.add('cmp rax,0');
    script.add('jne end');

    script.add('mov rax,[rbp]');
    script.add('cmp [rax+10],0');
    script.add('jne notreinit');

    if processhandler.is64bit then
    begin
      script.add('mov rcx,[rbp+8]');
      script.add('mov [rbp+10],rcx');
    end
    else
    begin
      script.add('mov ecx,[ebp+4]');
      script.add('mov [ebp+8],ecx');
    end;

    script.add('mov rcx,[rax+18]');
    if processhandler.is64Bit then
      script.add('mov [rbp+8],rcx')
    else
      script.add('mov [ebp+4],ecx');

    script.add('jmp reinit');

    script.add('notreinit:');

    script.add('cmp [rax+10],1');
    script.add('jne end');

    script.add('lea rcx,[rax+28]');
    if not processhandler.is64Bit then
      script.add('push ecx');

    script.add('call [rax+18]');

    script.add('mov rbx,[rbp]');
    script.add('mov [rbx+20],rax');

    if processhandler.is64Bit then
      script.add('mov rcx,[rbx+8]')
    else
      script.add('push [ebx+8]');

    script.add('call SetEvent');

    script.add('jmp workloop');
    script.add('end:');
    if processhandler.is64Bit then
    begin
      script.add('add rsp,48');
      script.add('ret');
    end
    else
      script.add('ret 4');

    if auto_assemble(script,false,true,false,false,disableinfo) then
    begin

      executor_thread_exec_memory:=disableinfo.allocs[0].address;
      executor_thread_handle:=CreateRemoteThread(processhandle,nil,0,pointer(executor_thread_exec_memory), pointer(remote_mem_map_handle),0,executor_thread_id);

      if (executor_thread_handle=0) or (executor_thread_handle=INVALID_HANDLE_VALUE) then
        raise exception.create('Failure creating executor thread');
    end
    else
      raise exception.create('Failure assembling remote executor');

  finally
    script.free;
    disableinfo.free;
  end;
  {$endif}
end;

destructor t_remote_executor.Destroy;
begin
  {$ifdef windows}

  if (executor_thread_handle<>0) and (executor_thread_handle=INVALID_HANDLE_VALUE) then
    TerminateThread(executor_thread_handle,$101);

  if (targeted_process_id=processid) then
  begin
    VirtualFreeEx(processhandle, pointer(executor_thread_exec_memory),0,MEM_RELEASE);

    if sharedMemory<>nil then
    begin

      if (sharedMemory^.has_processed_data_event_handle<>0) and (sharedMemory^.has_processed_data_event_handle<>INVALID_HANDLE_VALUE) then
      begin
        DuplicateHandle(processhandle, sharedMemory^.has_processed_data_event_handle,0,nil, 0, false, DUPLICATE_CLOSE_SOURCE);
        sharedMemory^.has_processed_data_event_handle:=0;
      end;

      if (sharedMemory^.has_data_event_handle<>0) and (sharedMemory^.has_data_event_handle<>INVALID_HANDLE_VALUE) then
      begin
        DuplicateHandle(processhandle, sharedMemory^.has_data_event_handle,0,nil, 0, false, DUPLICATE_CLOSE_SOURCE);
        sharedMemory^.has_processed_data_event_handle:=0;
      end;
    end;

    if (remote_mem_map_handle<>0) and (remote_mem_map_handle<>INVALID_HANDLE_VALUE) then
      DuplicateHandle(processhandle, remote_mem_map_handle,0,nil, 0, false, DUPLICATE_CLOSE_SOURCE);

  end;

  if (has_processed_data_event_handle<>0) and (has_processed_data_event_handle<>INVALID_HANDLE_VALUE) then
    closeHandle(has_processed_data_event_handle);

  if (has_data_event_handle<>0) and (has_data_event_handle<>INVALID_HANDLE_VALUE) then
    closeHandle(has_data_event_handle);

  if sharedMemory<>nil then
    UnmapViewOfFile(sharedMemory);

  closehandle(memmap);
  {$endif}
end;

function remoteexecutor_wait_till_done_and_get_result(L: PLua_state): integer; cdecl;
var
  re: t_remote_executor;
  timeout: DWORD;
  buffers: array of t_exec_buffer;

  r: qword;
  i: integer;
begin
  re := luaclass_get_class_object(L);
  if lua_gettop(L) > 0 then
    timeout := lua_tointeger(L, 1)
  else
    timeout := INFINITE;

  setlength(buffers, 0);
  try
    r := re.wait_till_done_and_get_result(timeout, buffers);

    lua_pushinteger(L, r);

    for i := 0 to length(buffers) - 1 do
    begin
      lua_createtable(L, 2, 0);
      lua_pushstring(L, 'Data');
      create_byte_table_from_pointer(L, pointer(buffers[i].Data), buffers[i].length);
      lua_settable(L, -3);

      lua_pushstring(L, 'Parameter');
      lua_pushinteger(L, buffers[i].parameternr);
      lua_settable(L, -3);
    end;

    Result := 1 + length(buffers);
  except
    on e: Exception do
    begin
      lua_pushnil(L);
      lua_pushstring(L, PChar(e.message));
      Result := 2;
    end;
  end;

end;

function remoteexecutor_execute_stub(L: PLua_state): integer; cdecl;

  function invalid_stub_data: integer;
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Invalid stubdata');
    exit(2);
  end;

var
  re: t_remote_executor;
  stubdata: t_stubdata;
  values: array of Tvalueinfo;
  timeout: dword;
  wait_till_done: boolean;
  i, len: integer;

  intvalue: qword;
  floatvalue: single absolute intvalue;
  doublevalue: double absolute intvalue;

  widecharstrings: array of string;
  objectlist: array of pointer;
  obj: pointer;
begin
  re := luaclass_get_class_object(L);
  Result := 0;
  try
    if (lua_gettop(L) >= 1) and (lua_istable(L, 1)) then
    begin

      lua_pushstring(L, 'StubAddress');
      lua_gettable(L, 1);

      if lua_isnil(L, -1) then exit(invalid_stub_data);
      stubdata.address := lua_tointeger(L, -1);

      lua_pop(L, 1);

      lua_pushstring(L, 'Parameters');
      lua_gettable(L, 1);
      if not lua_istable(L, -1) then exit(invalid_stub_data);

      len := lua_objlen(L, -1);
      setlength(stubdata.parameters, len);

      for i := 0 to len - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_gettable(L, -2);
        stubdata.parameters[i] := lua_tointeger(L, -1);
        lua_pop(L, 1);
      end;
      lua_pop(L, 1);

      if (lua_gettop(L) >= 2) and (not lua_isnil(L, 2)) then
      begin
        if lua_istable(L, 2) then
        begin
          len := lua_objlen(L, 2);

          if len <> length(stubdata.parameters) then
          begin
            lua_pushnil(L);
            lua_pushstring(L, 'Incorrect parameter count');
            exit(2);
          end;

          setlength(values, len);

          for i := 0 to len - 1 do
          begin
            lua_pushinteger(L, i + 1);
            lua_gettable(L, 2);

            case stubdata.parameters[i] of
              0: values[i].Value := lua_tointeger(L, -1);
              1:
              begin
                floatvalue := lua_tonumber(L, -1);
                values[i].Value := intvalue;
              end;

              2:
              begin
                doublevalue := lua_tonumber(L, -1);
                values[i].Value := intvalue;
              end;

              3: values[i].Value := qword(lua.lua_tostring(L, -1));
              4:
              begin
                setlength(widecharstrings, length(widecharstrings) + 1);
                widecharstrings[length(widecharstrings) - 1] := Lua_ToString(L, -1);
                values[i].Value := qword(@widecharstrings[length(widecharstrings) - 1][1]);
              end;

              else
              begin
                if stubdata.parameters[i] < 0 then
                begin
                  if lua_istable(L, -1) then
                  begin

                    len := stubdata.parameters[i] and $1fffffff;

                    if len = 0 then
                    begin

                      len := lua_objlen(L, -1);
                    end;

                    getmem(obj, len);

                    read_bytes_from_table(L, lua_gettop(L), obj, len);

                    values[i].Value := qword(obj);
                    values[i].bytesize := len;

                    setlength(objectlist, length(objectlist) + 1);
                    objectlist[length(objectlist) - 1] := obj;
                  end
                  else
                  begin
                    lua_pushnil(L);
                    lua_pushstring(L, PChar('Parameter ' + IntToStr(i + 1) +
                      ' is supposed to be a table'));
                    exit(2);
                  end;
                end;
              end;

            end;

            lua_pop(L, 1);
          end;
        end
        else
        begin
          lua_pushnil(L);
          lua_pushstring(L, 'Invalid value field. Has to be a table');
          exit(2);
        end;
      end;

      if (lua_gettop(L) >= 3) and (not lua_isnil(L, 3)) then
        timeout := lua_tointeger(L, 3)
      else
        timeout := INFINITE;

      if (lua_gettop(L) >= 4) and (not lua_isnil(L, 4)) then
        wait_till_done := not lua_toboolean(L, 4)
      else
        wait_till_done := True;

      try
        re.execute_stub(stubdata, values, timeout);
        if wait_till_done then
        begin
          lua_pop(L, lua_gettop(L));
          lua_pushinteger(L, timeout);
          exit(remoteexecutor_wait_till_done_and_get_result(L));
        end
        else
          exit(0);

      except
        on e: Exception do
        begin
          lua_pushnil(L);
          lua_pushstring(L, PChar(e.Message));
          Result := 2;
        end;
      end;
    end;

  finally
    for i := 0 to length(objectlist) - 1 do
      freemem(objectlist[i]);
  end;
end;

function lua_create_stub_executor(L: PLua_state): integer; cdecl;
begin
  try
    luaclass_new_class(L, t_remote_executor.Create);
    Result := 1;
  except
    on e: Exception do
    begin
      lua_pushnil(L);
      lua_pushstring(L, PChar(e.message));
      Result := 2;
    end;
  end;

end;

procedure remoteexecutor_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'executeStub',
    remoteexecutor_execute_stub);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'waitTillDoneAndGetResult',
    remoteexecutor_wait_till_done_and_get_result);

end;

procedure initialize_lua_remote_executor;
begin
  {$ifdef windows}
  lua_register(lua_vm, 'createStubExecutor', lua_create_stub_executor);
  lua_register(lua_vm, 'createRemoteExecutor', lua_create_stub_executor);
  {$endif}
end;

initialization
  luaclass_register(t_remote_executor, remoteexecutor_add_meta_data);

end.
