unit LuaPipe;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,  macpipe, mactypes,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, lua, LuaClass, syncobjs, guisafecriticalsection, newkernelhandler;

type
  t_pipe_connection = class
  private
    f_on_timeout: TNotifyEvent;
    fOnError: TNotifyEvent;
    procedure CloseConnection(n: TNotifyEvent);

    {$ifdef windows}
    function process_overlapped_operation(o: POVERLAPPED): boolean;
    {$endif}
  protected
    pipe: THandle;
    fconnected: boolean;
    cs: t_gui_safe_critical_section;
    foverlapped: boolean;
    ftimeout: integer;
    f_warn_on_main_thread_lock_obtaining: boolean;
    f_error_on_main_thread_lock_obtaining: boolean;

    procedure setTimeout(newtimeout: integer);
  public
    procedure lock;
    procedure unlock;
    function WriteBytes(bytes: pointer; size: integer): boolean;
    function ReadBytes(bytes: pointer; size: integer): boolean;

    function readDouble: double;
    function readFloat: single;

    function readQword: qword;
    function readDword: dword;
    function readWord: word;
    function readByte: byte;

    function readString(size: integer): string;
    function readWideString(size: integer): widestring;

    procedure writeDouble(v: double);
    procedure writeFloat(v: single);
    procedure writeQword(v: qword);
    procedure writeDword(v: dword);
    procedure writeWord(v: word);
    procedure writeByte(v: byte);

    procedure writeString(str: string; include0terminator: boolean);
    procedure writeWideString(str: widestring; include0terminator: boolean);
    constructor Create;
    destructor Destroy; override;
  published
    property connected: boolean read fConnected;
    property Timeout: integer read ftimeout write setTimeout;
    property on_timeout: TNotifyEvent read f_on_timeout write f_on_timeout;
    property OnError: TNotifyEvent read fOnError write fOnError;
    property Handle: THandle read pipe write pipe;
    property warn_on_main_thread_lock_obtaining: boolean
      read f_warn_on_main_thread_lock_obtaining write f_warn_on_main_thread_lock_obtaining;
    property error_on_main_thread_lock_obtaining: boolean
      read f_error_on_main_thread_lock_obtaining write f_error_on_main_thread_lock_obtaining;
  end;

procedure pipecontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses LuaObject, LuaByteTable, networkInterface, networkInterfaceApi, LuaHandler;

threadvar
  WaitEvent: THandle;

destructor t_pipe_connection.Destroy;
begin
  if (pipe <> 0) and (pipe <> INVALID_HANDLE_VALUE) then
    closehandle(pipe);

  if cs <> nil then
    FreeAndNil(cs);

  inherited Destroy;
end;

constructor t_pipe_connection.Create;
begin
  ftimeout := 5000;
  cs := t_gui_safe_critical_section.Create;
end;

procedure t_pipe_connection.lock;
begin
  if f_error_on_main_thread_lock_obtaining or f_warn_on_main_thread_lock_obtaining and
    (MainThreadID = GetCurrentThreadId) then
  begin
    if f_error_on_main_thread_lock_obtaining then
    begin
      raise Exception.Create('No mainthread access to this pipe allowed');
    end;

    lua_getglobal(lua_vm, 'print');
    lua_pushstring(lua_vm, 'Warning: pipe access from main thread');
    lua_pcall(lua_vm, 1, 0, 0);
  end;

  if ftimeout <> 0 then
    cs.Enter(ftimeout)
  else
    cs.enter;
end;

procedure t_pipe_connection.unlock;
begin
  cs.leave;
end;

procedure t_pipe_connection.setTimeout(newtimeout: integer);
begin
  cs.enter;
  ftimeout := newtimeout;
  cs.leave;
end;

procedure t_pipe_connection.writeDouble(v: double);
begin
  writeBytes(@v, 8);
end;

procedure t_pipe_connection.writeFloat(v: single);
begin
  writeBytes(@v, 4);
end;

procedure t_pipe_connection.writeQword(v: qword);
begin
  writeBytes(@v, 8);
end;

procedure t_pipe_connection.writeDword(v: dword);
begin
  writeBytes(@v, 4);
end;

procedure t_pipe_connection.writeWord(v: word);
begin
  writeBytes(@v, 2);
end;

procedure t_pipe_connection.writeByte(v: byte);
begin
  writeBytes(@v, 1);
end;

function t_pipe_connection.readDouble: double;
begin
  readbytes(@Result, 8);
end;

function t_pipe_connection.readFloat: single;
begin
  readbytes(@Result, 4);
end;

function t_pipe_connection.readQword: qword;
begin
  readbytes(@Result, 8);
end;

function t_pipe_connection.readDword: dword;
begin
  readbytes(@Result, 4);
end;

function t_pipe_connection.readWord: word;
begin
  readbytes(@Result, 2);
end;

function t_pipe_connection.readByte: byte;
begin
  readbytes(@Result, 1);
end;

procedure t_pipe_connection.writeString(str: string; include0terminator: boolean);
begin
  if include0terminator then
    writebytes(@str[1], length(str) + 1)
  else
    writebytes(@str[1], length(str));
end;

procedure t_pipe_connection.writeWideString(str: widestring; include0terminator: boolean);
begin
  if include0terminator then
    writebytes(@str[1], (length(str) + 1) * 2)
  else
    writebytes(@str[1], (length(str) + 1) * 2);
end;

function t_pipe_connection.readString(size: integer): string;
var
  x: pchar;
begin
  getmem(x, size + 1);
  readbytes(x, size);
  x[size] := #0;

  Result := x;

  FreeMemAndNil(x);
end;

function t_pipe_connection.readWideString(size: integer): widestring;
var
  x: pwidechar;
begin
  getmem(x, size + 2);
  readbytes(x, size);

  x[size] := #0;
  x[size + 1] := #0;

  Result := x;
  FreeMemAndNil(x);
end;

{$ifdef windows}

function t_pipe_connection.process_overlapped_operation(o: POVERLAPPED): boolean;
var
  starttime: qword;
  i: integer;
  bt, lastbt: dword;
  r: dword;
begin
  starttime:=GetTickCount64;
  bt:=0;
  lastbt:=0;

  while fconnected and ((ftimeout=0) or (gettickcount64<starttime+ftimeout)) do
  begin
    if MainThreadID=GetCurrentThreadId then
    begin
      CheckSynchronize;

      r:=WaitForSingleObject(o^.hEvent, 25);
      case r of
        WAIT_OBJECT_0, WAIT_TIMEOUT: fconnected:=true;
        else
          fconnected:=false;
      end;
      if not fconnected then
      begin
        closeConnection(fOnError);
        exit(false);
      end;
    end
    else
    begin

      r:=WaitForSingleObject(o^.hEvent, ifthen<DWORD>(ftimeout=0, 1000, ftimeout));
      case r of
        WAIT_OBJECT_0, WAIT_TIMEOUT: fconnected:=true;
        else
          fconnected:=false;
      end;
      if not fconnected then
      begin
        closeConnection(fOnError);
        exit(false);
      end;
    end;

    if fconnected and (not GetOverlappedResult(pipe, o^, bt,false)) then
    begin
      if bt<>lastbt then
        starttime:=GetTickCount64;

      lastbt:=bt;

      i:=getlasterror;
      if ((i=ERROR_IO_PENDING) or (i=ERROR_IO_INCOMPLETE)) then
        continue
      else
      begin
        closeConnection(fOnError);
        exit(false);
      end;
    end
    else
    begin
      o^.Internal:=bt;
      exit(fconnected);
    end;
  end;

  closeConnection(f_on_timeout);
  exit(false);
end;
{$endif}

procedure t_pipe_connection.CloseConnection(n: TNotifyEvent);
begin
  fconnected := False;
  {$ifdef windows}
  CancelIo(pipe);
  closehandle(pipe);
  {$endif}
  {$ifdef darwin}
  closepipe(pipe);
  {$endif}
  pipe := 0;
  if assigned(n) then
    n(self);
end;

function t_pipe_connection.WriteBytes(bytes: pointer; size: integer): boolean;
var
  c: tce_connection;
  {$ifdef windows}
  bw: dword;
  o: OVERLAPPED;
  starttime: qword;
  i: integer;
  overlappedevent: thandle;
  totalwritten: dword;
  {$endif}
begin
  if not fconnected then exit(False);

  if (bytes <> nil) and (size > 0) then
  begin
    c := getConnection;
    if (c <> nil) and c.is_network_handle(handle) then
    begin
      fconnected := c.write_pipe(handle, bytes, size, ftimeout);
      if not fconnected then
        closeConnection(f_on_timeout);
    end
    else
    begin
      {$ifdef windows}
      if foverlapped then
      begin
        totalwritten:=0;
        while fconnected and (totalwritten<size) do
        begin
          zeromemory(@o, sizeof(o));

          if waitevent=0 then
            waitevent:=CreateEvent(nil,false,false,nil);

          o.hEvent:=waitevent;
          resetevent(o.hEvent);

          if not writefile(pipe, bytes^, size, bw,@o) then
          begin
            if GetLastError=ERROR_IO_PENDING then
            begin
              if process_overlapped_operation(@o) then
              begin
                inc(totalwritten, o.Internal);
                inc(bytes,o.Internal);
              end
              else
                exit(false);
            end
            else
            begin
              closeConnection(fOnError);
              exit(false);
            end;
          end
          else
          begin
            inc(totalwritten,bw);
            inc(bytes,bw);
          end;
        end;
      end
      else
        fconnected:=fconnected and writefile(pipe, bytes^, size, bw, nil);
      {$endif}
      {$ifdef darwin}
      fconnected:=write_pipe(pipe, bytes, size, ftimeout);
      if not fconnected then
        closeConnection(f_on_timeout);
      {$endif}
    end;
  end;

  Result := fconnected;
end;

function t_pipe_connection.ReadBytes(bytes: pointer; size: integer): boolean;
var
  c: tce_connection;
  {$ifdef windows}
  br: dword;
  o: OVERLAPPED;
  i: integer;
  starttime: qword;

  totalread: dword;
  {$endif}
begin
  if not fconnected then exit(False);

  if (bytes <> nil) and (size > 0) then
  begin
    c := getConnection;
    if (c <> nil) and c.is_network_handle(pipe) then
    begin
      fconnected := c.read_pipe(pipe, bytes, size, ftimeout);
      if not fconnected then
        closeConnection(fOnError);
    end
    else
    begin
      {$ifdef windows}
      starttime:=GetTickCount64;
      totalread:=0;

      if foverlapped then
      begin
        while fconnected and (totalread<size) do
        begin
          zeromemory(@o, sizeof(o));
          if waitevent=0 then
            waitevent:=CreateEvent(nil,false,false,nil);

          o.hEvent:=waitevent;
          resetevent(o.hEvent);
          if not Readfile(pipe, bytes^, size, br,@o) then
          begin
            if GetLastError=ERROR_IO_PENDING then
            begin
              if process_overlapped_operation(@o) then
              begin
                inc(totalread, o.Internal);
                inc(bytes, o.Internal);
              end
              else
                exit(false);
            end
            else
            begin
              closeConnection(fOnError);
              exit(false);
            end;
          end
          else
          begin
            inc(totalread, br);
            inc(bytes, br);
          end;

        end;
      end
      else
      begin
        while fconnected and (totalread<size) do
        begin
          fconnected:=fconnected and Readfile(pipe, bytes^, size, br, nil);
          inc(totalread,br);
          inc(bytes, br);
        end;
      end;
      {$endif}
      {$ifdef darwin}
      fconnected:=read_pipe(pipe,bytes,size,ftimeout);
      if not fconnected then
        closeConnection(f_on_timeout);
      {$endif}

    end;
  end;

  Result := fconnected;

  if not Result then
    asm
      NOP
    end;
end;

function pipecontrol_write_bytes(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;

  paramcount: integer;
  size: integer;

  ba: pbytearray;
begin

  Result := 0;

  p := luaclass_get_class_object(L);
  paramcount := lua_gettop(L);

  if paramcount > 0 then
  begin
    if paramcount > 1 then
      size := lua_tointeger(L, 2)
    else
      size := lua_objlen(L, 1);

    getmem(ba, size);
    read_bytes_from_table(L, 1, ba, size);

    if (p.WriteBytes(ba, size)) then
    begin
      lua_pushinteger(L, size);
      Result := 1;
    end;

    FreeMemAndNil(ba);
  end;

end;

function pipecontrol_read_bytes(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;

  paramcount: integer;
  size: integer;

  ba: pbytearray;
begin

  Result := 0;
  p := luaclass_get_class_object(L);
  paramcount := lua_gettop(L);

  if paramcount = 1 then
  begin
    size := lua_tointeger(L, 1);

    getmem(ba, size);
    if p.readBytes(ba, size) then
    begin
      create_byte_table_from_pointer(L, ba, size);
      Result := 1;
    end;

    FreeMemAndNil(ba);
  end;

end;

function pipecontrol_read_double(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: double;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  v := p.readDouble;
  if p.connected then
  begin
    lua_pushnumber(L, v);
    Result := 1;
  end;
end;

function pipecontrol_read_float(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: single;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  v := p.readFloat;
  if p.connected then
  begin
    lua_pushnumber(L, v);
    Result := 1;
  end;
end;

function pipecontrol_read_qword(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: QWord;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  v := p.readQword;
  if p.connected then
  begin
    lua_pushinteger(L, v);
    Result := 1;
  end;
end;

function pipecontrol_read_qwords(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: QWord;
  Count: integer;
  results: array of qword;
  i: integer;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Count := lua_tointeger(L, 1);
    setlength(results, Count);

    p.ReadBytes(@results[0], Count * 8);
    if p.connected then
    begin
      lua_createtable(L, Count, 0);
      for i := 0 to Count - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushinteger(L, results[i]);
        lua_settable(L, -3);
      end;

      Result := 1;
    end;
  end;
end;

function pipecontrol_read_dword(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: DWord;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  v := p.readDword;
  if p.connected then
  begin
    lua_pushinteger(L, v);
    Result := 1;
  end;
end;

function pipecontrol_read_dwords(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: QWord;
  Count: integer;
  results: array of dword;
  i: integer;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Count := lua_tointeger(L, 1);
    setlength(results, Count);

    p.ReadBytes(@results[0], Count * 4);
    if p.connected then
    begin
      lua_createtable(L, Count, 0);
      for i := 0 to Count - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushinteger(L, results[i]);
        lua_settable(L, -3);
      end;

      Result := 1;
    end;
  end;
end;

function pipecontrol_read_word(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: word;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  v := p.readWord;
  if p.connected then
  begin
    lua_pushinteger(L, v);
    Result := 1;
  end;
end;

function pipecontrol_read_words(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: QWord;
  Count: integer;
  results: array of word;
  i: integer;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Count := lua_tointeger(L, 1);
    setlength(results, Count);

    p.ReadBytes(@results[0], Count * 2);
    if p.connected then
    begin
      lua_createtable(L, Count, 0);
      for i := 0 to Count - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushinteger(L, results[i]);
        lua_settable(L, -3);
      end;

      Result := 1;
    end;
  end;
end;

function pipecontrol_read_byte(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: byte;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  v := p.readByte;
  if p.connected then
  begin
    lua_pushinteger(L, v);
    Result := 1;
  end;
end;

function pipecontrol_read_string(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: QWord;

  paramcount: integer;
  size: integer;
  s: pchar;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  paramcount := lua_gettop(L);
  if paramcount = 1 then
  begin
    size := lua_tointeger(L, 1);

    getmem(s, size);

    try
      p.ReadBytes(s, size);

      if p.connected then
      begin
        lua_pushlstring(L, s, size);
        Result := 1;
      end;
    finally
      FreeMemAndNil(s);
    end;

  end;
end;

function pipecontrol_read_wide_string(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  v: QWord;

  paramcount: integer;
  size: integer;
  ws: widestring;
  s: string;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  paramcount := lua_gettop(L);
  if paramcount = 1 then
  begin
    size := lua_tointeger(L, 1);

    ws := p.readWideString(size);
    if p.connected then
    begin
      s := ws;
      lua_pushstring(L, PChar(s));
      Result := 1;
    end;
  end;
end;

function pipecontrol_write_double(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    p.writeDouble(lua_tonumber(L, 1));
    if p.connected then
    begin
      lua_pushinteger(L, sizeof(double));
      Result := 1;
    end;
  end;
end;

function pipecontrol_write_float(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    p.writeFloat(lua_tonumber(L, 1));
    if p.connected then
    begin
      lua_pushinteger(L, sizeof(single));
      Result := 1;
    end;
  end;
end;

function pipecontrol_write_qword(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    p.writeQword(lua_tointeger(L, 1));
    if p.connected then
    begin
      lua_pushinteger(L, sizeof(QWord));
      Result := 1;
    end;
  end;
end;

function pipecontrol_write_dword(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    p.writeDword(lua_tointeger(L, 1));
    if p.connected then
    begin
      lua_pushinteger(L, sizeof(DWord));
      Result := 1;
    end;
  end;
end;

function pipecontrol_write_word(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    p.writeWord(lua_tointeger(L, 1));
    if p.connected then
    begin
      lua_pushinteger(L, sizeof(word));
      Result := 1;
    end;
  end;
end;

function pipecontrol_write_byte(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin
    p.writeByte(lua_tointeger(L, 1));
    if p.connected then
    begin
      lua_pushinteger(L, sizeof(byte));
      Result := 1;
    end;
  end;
end;

function pipecontrol_write_string(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  paramcount: integer;
  s: pchar;
  slength: size_t;
  include0terminator: boolean;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  paramcount := lua_gettop(L);
  if paramcount >= 1 then
  begin
    if paramcount = 2 then
      include0terminator := lua_toboolean(L, 2)
    else
      include0terminator := False;

    slength := 0;
    s := lua_tolstring(L, 1, @slength);

    p.WriteBytes(s, slength);
    if include0terminator then
      p.writeByte(0);

    if p.connected then
    begin

      if include0terminator then
        lua_pushinteger(L, slength + 1)
      else
        lua_pushinteger(L, slength);

      Result := 1;
    end;
  end;
end;

function pipecontrol_write_wide_string(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  paramcount: integer;
  s: string;
  ws: string;
  include0terminator: boolean;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  paramcount := lua_gettop(L);
  if paramcount >= 1 then
  begin
    s := lua_tostring(L, 1);
    ws := s;

    if paramcount = 2 then
      include0terminator := lua_toboolean(L, 2)
    else
      include0terminator := False;

    p.writeWideString(ws, include0terminator);
    if p.connected then
    begin
      if include0terminator then
        lua_pushinteger(L, (length(ws) + 1) * 2)
      else
        lua_pushinteger(L, length(ws) * 2);

      Result := 1;
    end;
  end;
end;

function pipecontrol_read_into_stream(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  stream: tstream;
  size: integer;
  buf: pointer;
begin
  Result := 0;
  p := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    stream := lua_to_ce_user_data(L, 1);
    size := lua_tointeger(L, 2);

    buf := getmem(size);
    try
      if p.ReadBytes(buf, size) then
      begin
        lua_pushinteger(L, stream.Write(buf^, size));
        Result := 1;
      end;
    finally
      freemem(buf);
    end;
  end;
end;

function pipecontrol_write_from_stream(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
  stream: tstream;
  size: integer;
  buf: pointer;
begin
  Result := 0;
  p := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    stream := lua_to_ce_user_data(L, 1);

    if lua_gettop(L) >= 2 then
      size := lua_tointeger(L, 2)
    else
      size := stream.Size - stream.Position;

    buf := getmem(size);
    try
      stream.Read(buf^, size);

      if p.WriteBytes(buf, size) then
      begin
        lua_pushinteger(L, stream.Write(buf^, size));
        Result := 1;
      end;
    finally
      freemem(buf);
    end;
  end;
end;

function pipecontrol_lock(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  p.lock;
end;

function pipecontrol_unlock(L: PLua_State): integer; cdecl;
var
  p: t_pipe_connection;
begin
  Result := 0;
  p := luaclass_get_class_object(L);
  p.unlock;
end;

procedure pipecontrol_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'lock', pipecontrol_lock);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'unlock', pipecontrol_unlock);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeBytes',
    pipecontrol_write_bytes);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readBytes',
    pipecontrol_read_bytes);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'readDouble',
    pipecontrol_read_double);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readFloat',
    pipecontrol_read_float);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readQword',
    pipecontrol_read_qword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readQwords',
    pipecontrol_read_qwords);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readDword',
    pipecontrol_read_dword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readDwords',
    pipecontrol_read_dwords);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readWord', pipecontrol_read_word);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readWords',
    pipecontrol_read_words);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readByte', pipecontrol_read_byte);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readString',
    pipecontrol_read_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'readWideString',
    pipecontrol_read_wide_string);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'readIntoStream',
    pipecontrol_read_into_stream);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeDouble',
    pipecontrol_write_double);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeFloat',
    pipecontrol_write_float);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeQword',
    pipecontrol_write_qword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeDword',
    pipecontrol_write_dword);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeWord',
    pipecontrol_write_word);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeByte',
    pipecontrol_write_byte);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeString',
    pipecontrol_write_string);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeWideString',
    pipecontrol_write_wide_string);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'writeFromStream',
    pipecontrol_write_from_stream);

end;

initialization
  luaclass_register(t_pipe_connection, pipecontrol_add_meta_data);

end.
