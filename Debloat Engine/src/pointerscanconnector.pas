unit PointerscanConnector;

{$mode delphi}

interface

uses
  Classes, SysUtils, sockets, resolve, syncobjs, Math,
  {$ifdef windows}winsock2,{$endif} CELazySocket,
  PointerscanNetworkCommands, NewKernelHandler{$ifdef darwin},macport{$endif};

type
  t_connect_entry = record
    id: integer;
    deleted: boolean;
    ip: pchar;
    port: word;
    password: pchar;
    becomeparent: boolean;
    trusted: boolean;
  end;
  p_connectentry = ^t_connect_entry;

  t_connect_entry_array = array of t_connect_entry;

  t_pointerscan_connect_event = procedure(Sender: TObject; sockethandle: TSocket;
    i_became_a_parent: boolean; entry: p_connectentry) of object;
  t_pointer_scan_connector_log_event = procedure(Sender: TObject; message: string) of object;

  t_pointerscan_connector = class(TThread)
  private
    f_on_connected: t_pointerscan_connect_event;
    fOnLog: t_pointer_scan_connector_log_event;

    nextid: integer;
    lastlog: string;
    list: TList;
    listcs: TCriticalSection;

    hr: THostResolver;
    procedure Log(msg: string);
    procedure FreeEntry(entry: p_connectentry);
    procedure remove_deleted_entries;
  public
    function AddConnection(ip: string; port: word; password: string;
      becomeparent: boolean; trusted: boolean = False): integer;
    procedure mark_entry_for_deletion(id: integer);
    procedure GetList(var l: t_connect_entry_array);

    procedure Execute; override;
    constructor Create(onconnect: t_pointerscan_connect_event = nil);
    destructor Destroy; override;

    property on_connected: t_pointerscan_connect_event read f_on_connected write f_on_connected;
  end;

implementation

resourcestring
  rs_host = 'host:';
  rs_could_not_be_resolved = ' could not be resolved';
  rs_failure_creating_socket = 'Failure creating socket';
  rs_invalid_response_from = 'invalid response from ';
  rs_someone_forgot_to_give_this_connector =
    'Someone forgot to give this connector an OnConnected event...';
  rs_error_while_connecting = 'Error while connecting: ';

procedure t_pointerscan_connector.GetList(var l: t_connect_entry_array);
var
  i: integer;
begin
  listcs.enter;
  try
    setlength(l, list.Count);
    for i := 0 to list.Count - 1 do
      l[i] := p_connectentry(list[i])^;
  finally
    listcs.leave;
  end;
end;

procedure t_pointerscan_connector.FreeEntry(entry: p_connectentry);
begin
  if (entry.ip <> nil) then
    StrDispose(entry.ip);

  if entry.password <> nil then
    StrDispose(entry.password);

  Freemem(entry);
end;

procedure t_pointerscan_connector.remove_deleted_entries;
var
  i: integer;
  entry: p_connectentry;
begin
  listcs.enter;
  try
    i := 0;
    while i < list.Count do
    begin
      entry := list[i];
      if entry.deleted then
      begin
        freeEntry(entry);
        list.Delete(i);
      end
      else
        Inc(i);
    end;
  finally
    listcs.leave;
  end;
end;

procedure t_pointerscan_connector.mark_entry_for_deletion(id: integer);
var
  i: integer;
begin
  listcs.enter;
  try
    for i := 0 to list.Count - 1 do
      if p_connectentry(list[i]).id = id then
        p_connectentry(list[i]).deleted := True;
  finally
    listcs.leave;
  end;
end;

function t_pointerscan_connector.AddConnection(ip: string; port: word;
  password: string; becomeparent: boolean; trusted: boolean = False): integer;
var
  i: integer;
  entry: p_connectentry;
begin
  if port = 0 then exit;

  getmem(entry, sizeof(t_connect_entry));
  entry.ip := strnew(PChar(ip));
  entry.port := port;
  entry.password := strnew(PChar(password));
  entry.becomeparent := becomeparent;
  entry.trusted := trusted;

  entry.deleted := False;
  entry.id := nextid;
  Inc(nextid);

  listcs.enter;
  try
    list.Add(entry);
  finally
    listcs.leave;
  end;

  Result := entry.id;
end;

procedure t_pointerscan_connector.Log(msg: string);
begin
  lastlog := msg;
  if assigned(fOnLog) then
    fOnLog(self, msg);
end;

procedure t_pointerscan_connector.Execute;
var
  i: integer;
  entry: p_connectentry;

  sockaddr: TInetSockAddr;
  sockethandle: TSocket;
  ss: TSocketStream;
  Result: byte;

  wait: boolean;
begin
  SetThreadDebugName(handle, 'TPointerscanConnector');
  i := 0;
  while not terminated do
  begin
    remove_deleted_entries;

    sockethandle := INVALID_SOCKET;
    entry := nil;

    try

      wait := False;
      listcs.enter;

      try
        if i >= list.Count then
        begin
          wait := True;
          i := 0;
        end;

        if i < list.Count then
          entry := list[i];

      finally
        listcs.leave;
      end;

      if wait then sleep(1000);

      if terminated then exit;

      if entry <> nil then
      begin

        if entry.deleted then
        begin
          Inc(i);
          continue;
        end;

        sockaddr.sin_addr := StrToNetAddr(entry.ip);

        if sockaddr.sin_addr.s_bytes[4] = 0 then
        begin
          if hr.NameLookup(entry.ip) then
            sockaddr.sin_addr := hr.NetHostAddress
          else
            raise Exception.Create(rs_host + entry.ip + rs_could_not_be_resolved);
        end;

        if sockaddr.sin_addr.s_bytes[4] <> 0 then
        begin

          sockethandle := fpsocket(AF_INET, SOCK_STREAM, 0);
          if sockethandle = INVALID_SOCKET then
            raise Exception.Create(rs_failure_creating_socket);

          sockaddr.sin_family := AF_INET;
          sockaddr.sin_port := htons(entry.port);

          if fpconnect(sockethandle, @SockAddr, sizeof(SockAddr)) = 0 then
          begin

            ss := TSocketStream.Create(sockethandle, False);

            try
              ss.WriteByte(PSCONNECT_INIT);
              ss.write_ansi_string8(entry.password);
              ss.WriteByte(ifthen(entry.becomeparent, 0, 1));

              ss.flush_writes;

              Result := ss.ReadByte;
            finally
              ss.Free;
            end;

            if Result <> 0 then
              raise Exception.Create(rs_invalid_response_from + entry.ip)
            else
            begin
              if Assigned(f_on_connected) then
              begin
                f_on_connected(self, sockethandle, entry.becomeparent, entry);

                mark_entry_for_deletion(entry.id);
                continue;
              end
              else
                raise Exception.Create(rs_someone_forgot_to_give_this_connector);
            end;
          end
          else
          begin
            closeSocket(sockethandle);
            sockethandle := INVALID_SOCKET;
          end;
        end;

      end;

    except
      on e: Exception do
      begin
        if sockethandle <> INVALID_SOCKET then
          closesocket(sockethandle);

        OutputDebugString(rs_error_while_connecting + e.message);
        log(e.message);
        sleep(1000);
      end;
    end;
    Inc(i);
  end;
end;

destructor t_pointerscan_connector.Destroy;
begin
  listcs.Free;
  list.Free;
  hr.Free;
  inherited Destroy;
end;

constructor t_pointerscan_connector.Create(onconnect: t_pointerscan_connect_event = nil);
begin
  hr := THostResolver.Create(nil);
  list := TList.Create;
  listcs := tcriticalsection.Create;
  f_on_connected := onconnect;
  inherited Create(False);
end;

end.
