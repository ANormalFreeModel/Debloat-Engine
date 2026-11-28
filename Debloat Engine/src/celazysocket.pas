unit CELazySocket;

{$mode delphi}

interface

uses
  {$ifdef windows}
  windows, Classes, SysUtils, Sockets, winsock, ssockets, NewKernelHandler, syncobjs2;
  {$endif}
  {$ifdef darwin}
  Classes, SysUtils, Sockets, ssockets, NewKernelHandler, SyncObjs2, ctypes, baseunix, macport;
  {$endif}

type
  t_socket_exception = class(Exception);
  TSocketStream = class(TStream)
  private
    s: TSocket;
    fbecomeownerofsocket: boolean;
    fTimeout: integer;
    writer: TMemorystream;
  public
    function read(var Buffer; Count: Longint): Longint; override;
    function write(const Buffer; Count: Longint): Longint; override;

    function read_ansi_string8 : string;
    procedure write_ansi_string8(const S: string);

    function flush_writes: integer;
    constructor create(s : tsocket; becomeownerofsocket: boolean = true);
    destructor destroy; override;
    property timeout: integer read ftimeout write ftimeout;
    property sockethandle: Tsocket read s;
  end;

function send(socket: TSocket; buffer: pointer; size: integer; timeout: integer = 10): integer;
function receive(socket: TSocket; buffer: pointer; size: integer; timeout: integer = 10): integer;

var
  debug_connectionfailure: boolean;
  debug_nonresponsiveconnection: boolean;

implementation

resourcestring
  rs_whoopdeedoo = 'Whoopdeedoo';
  rs_timeout_while_sending_data = 'Timeout while sending data';
  rs_error_while_sending_data = 'Error while sending data: ';
  rs_disconnected_while_sending_data = 'Disconnected while sending data';
  rs_timeout_while_receiving_data = 'Timeout while receiving data';
  rs_error_while_receiving_data = 'Error while receiving data: ';
  rs_disconnected_while_receiving_data = 'Disconnected while receiving data';

function TSocketStream.read(var Buffer; Count: Longint): Longint;
begin
  if writer.position>0 then flush_writes;

  result := receive(s, @buffer, count, ftimeout);
end;

function TSocketStream.write(const Buffer; Count: Longint): Longint;
begin
  result := writer.write(buffer, count);

  if writer.Position >= 65536 then
    flush_writes;
end;

procedure TSocketStream.write_ansi_string8 (const S : string);
var L: byte;
begin
  L := length(S);
  WriteBuffer(L, SizeOf(L));
  WriteBuffer(Pointer(S)^, L);
end;

function TSocketStream.read_ansi_string8 : string;

var
  TheSize : byte;
  P : PByte ;
begin
  ReadBuffer (TheSize, SizeOf(TheSize));
  SetLength(Result, TheSize);

  if TheSize>0 then
  begin
    ReadBuffer (Pointer(Result)^, TheSize);
    P := Pointer(Result)+TheSize;
    p^ := 0;
  end;
end;

function TSocketStream.flush_writes: integer;
begin
  if writer.position>0 then
  begin
    result := send(s, writer.memory, writer.position, ftimeout);
    writer.position := 0;
  end
  else
    result := 0;
end;

destructor TSocketStream.destroy;
begin
  if writer <> nil then
    freeandnil(writer);

  if fbecomeownerofsocket then
    closesocket(s);

  inherited destroy;
end;

constructor TSocketStream.create(s: tsocket; becomeownerofsocket: boolean = true);
{$ifdef windows}
var bm: u_long;
  {$endif}
begin
  inherited create;
  writer := TMemoryStream.create;
  self.s := s;
  fTimeout := 10;
  fbecomeownerofsocket := becomeownerofsocket;

  {$ifdef windows}
    bm := 1;
    ioctlsocket(sockethandle, longint(FIONBIO), bm);
  {$else}
    FpFcntl(sockethandle, F_SETFL, FpFcntl(sockethandle, F_GETFL, 0) or O_NONBLOCK);
  {$endif}

end;

function send(socket: TSocket; buffer: pointer; size: integer; timeout: integer = 10): integer;
var
  i: integer;
  t: TTimeVal;
  fdset: TFDSet;
  {$ifdef THREADNAMESUPPORT}
  tname: string;
  {$endif}
begin
  {$ifdef THREADNAMESUPPORT}
  tname := GetThreadName;
  {$endif}
  {$ifdef DEBUGPROTOCOL}
  timeout := 0;
  {$endif}

  if debug_connectionfailure then
    raise t_socket_exception.Create(rs_whoopdeedoo);

  result := 0;
  while (result<size) do
  begin
    if debug_nonresponsiveconnection then
      sleep(20000);

    i := fpsend(socket, pointer(ptruint(buffer)+result), size, 0);
    if i <= 0 then
    begin
      if i = -1 then
      begin
        i := socketerror;

        if i = EsockEWOULDBLOCK then
        begin

          zeromemory(@fdset, sizeof(fdset));

{$ifdef windows}
          FD_SET(socket, fdset);
{$else}
          fpFD_SET(socket, fdset);
{$endif}

          if timeout>0 then
          begin
            t.tv_sec := timeout;
            t.tv_usec := 0;

            i := {$ifdef unix}fpselect{$else}select{$endif}(socket, nil, @fdset, nil, @t);
          end
          else
            i := {$ifdef unix}fpselect{$else}select{$endif}(socket, nil, @fdset, nil, nil);

          if i = 0 then
            raise t_socket_exception.create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_timeout_while_sending_data);

          if i<0 then
            raise t_socket_exception.create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_error_while_sending_data+inttostr(socketerror));

          i := 0;
        end
        else
          raise t_socket_exception.Create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_error_while_sending_data+inttostr(i));
      end
      else
        raise t_socket_exception.Create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_disconnected_while_sending_data);
    end;

    inc(result, i);
  end;
end;

function receive(socket: TSocket; buffer: pointer; size: integer; timeout: integer = 10): integer;
var
  i: integer;
  t: TTimeVal;
  fdset: TFDSet;
  {$ifdef THREADNAMESUPPORT}
  tname: string;
  {$endif}
begin
  {$ifdef THREADNAMESUPPORT}
  tname := GetThreadName;
  {$endif}

  {$ifdef DEBUGPROTOCOL}
  timeout := 0;
  {$endif}

  if debug_connectionfailure then
    raise t_socket_exception.Create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_whoopdeedoo);

  result := 0;
  while (result<size) do
  begin
    if debug_nonresponsiveconnection then
      sleep(20000);

    i := fprecv(socket, pointer(ptruint(buffer)+result), size-result, 0);
    if i <= 0 then
    begin

      if i = -1 then
      begin
        i := socketerror;

        if i = EsockEWOULDBLOCK then
        begin

          zeromemory(@fdset, sizeof(fdset));

          {$ifdef unix}fpFD_SET{$else}FD_SET{$endif}(socket, fdset);

          if timeout>0 then
          begin
            t.tv_sec := timeout;
            t.tv_usec := 0;

            i := {$ifdef unix}fpselect{$else}select{$endif}(socket, @fdset, nil, nil, @t);
          end
          else
            i := {$ifdef unix}fpselect{$else}select{$endif}(socket, @fdset, nil, nil, nil);

          if i = 0 then
          begin
            OutputDebugString('Timeout');
            raise t_socket_exception.create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_timeout_while_receiving_data);
          end;

          if i<0 then
            raise t_socket_exception.create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_error_while_receiving_data+inttostr(i));

          i := 0;

        end
        else
        begin
          raise t_socket_exception.Create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_error_while_receiving_data+inttostr(i));
        end;
      end
      else
        raise t_socket_exception.Create({$ifdef THREADNAMESUPPORT}'Thread '+tname+':'+{$endif}rs_disconnected_while_receiving_data);
    end;

    inc(result, i);
  end;
end;

end.
