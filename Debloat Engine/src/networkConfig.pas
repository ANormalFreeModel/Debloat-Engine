unit networkConfig;

{$mode DELPHI}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics,
  Dialogs, StdCtrls, ExtCtrls, ComCtrls, Menus, resolve, Sockets, ctypes,
  registry, betterControls, Types;

type

  tfrm_network_config = class(TForm)
    btn_connect: TButton;
    Button2: TButton;
    edt_friendly_name: TEdit;
    edt_host: TEdit;
    edtPort: TEdit;
    GroupBox1: TGroupBox;
    cts_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    lbl_optional_name: TLabel;
    lv_ip_list: TListView;
    miRefresh: TMenuItem;
    miDelete: TMenuItem;
    Panel1: TPanel;
    Panel2: TPanel;
    PopupMenu1: TPopupMenu;
    procedure btn_connect_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_ip_list_dbl_click(Sender: TObject);
    procedure lv_ip_list_select_item(Sender: TObject; Item: TListItem; Selected: boolean);
    procedure mi_delete_click(Sender: TObject);
    procedure mi_refresh_click(Sender: TObject);
    procedure PopupMenu1Popup(Sender: TObject);
  private

  public
    procedure requestlist;
  end;

var
  frm_network_config: tfrm_network_config;

var
  host: THostAddr;
  port: integer;

  networkcompression: integer;

procedure ce_connect(hostname: string; p: integer);

implementation

{$R *.lfm}

uses networkInterfaceApi, mainunit2;

resourcestring
  rs_host = 'host:';
  rs_could_not_be_resolved = ' could not be resolved';
  rs_failure_creating_socket = 'Failure creating socket';
  rs_failed_connecting_to_the_server = 'Failed connecting to the server';

type
  THistoryEntry = class
  public
    ip: string;
    port: string;
    Name: string;
  end;

  t_discovery = class(tthread)
  private
    s: cint;

    server: record
      ip: string;
      port: word;
      end;
    procedure addip;
  public
    procedure Execute; override;
    procedure Terminate;

    constructor Create(suspended: boolean);
    destructor Destroy; override;

  end;

var
  Discovery: t_discovery;

constructor t_discovery.Create(suspended: boolean);
begin
  s := fpsocket(PF_INET, SOCK_DGRAM, 0);
  inherited Create(suspended);
end;

destructor t_discovery.Destroy;
begin
  if s <> cint(INVALID_SOCKET) then
    closeSocket(s);
end;

procedure t_discovery.terminate;
var
  olds: cint;
begin
  if s <> cint(INVALID_SOCKET) then
  begin
    olds := s;
    s := cint(INVALID_SOCKET);
    CloseSocket(olds);
  end;

  inherited terminate;
end;

procedure t_discovery.addip;
var
  li: tlistitem;
begin
  if frm_network_config <> nil then
  begin
    li := frm_network_config.lv_ip_list.Items.Insert(0);
    li.Caption := server.ip;
    li.SubItems.Add(IntToStr(server.port));
  end;
end;

procedure t_discovery.Execute;
var
  v: BOOL;
  sin: sockaddr_in;
  Y: word;

  sout: sockaddr_in;
  i: integer;

  srecv: sockaddr_in;
  recvsize: integer;

  packet: packed record
    checksum: dword;
    port: word;
    end;
begin

  if s >= 0 then
  begin
    v := True;
    if fpsetsockopt(s, SOL_SOCKET, SO_BROADCAST, @v, sizeof(v)) >= 0 then
    begin
      zeromemory(@sin, sizeof(sin));

      sin.sin_family := PF_INET;
      sin.sin_addr.s_addr := htonl(INADDR_ANY);
      sin.sin_port := htons(3296);
      i := fpbind(s, @sin, sizeof(sin));

      if (i >= 0) then
      begin
        zeromemory(@sout, sizeof(sout));
        sout.sin_family := PF_INET;
        sout.sin_addr.s_addr := htonl(INADDR_BROADCAST);
        sout.sin_port := htons(3296);

        packet.checksum := random(100);

        i := fpsendto(s, @packet, sizeof(packet), 0, @sout, sizeof(sout));

        y := packet.checksum * $ce;

        if (i > 0) then
          repeat
            recvsize := sizeof(srecv);
            ZeroMemory(@srecv, recvsize);
            i := fprecvfrom(s, @packet, sizeof(packet), 0, @srecv, @recvsize);
            if (i > 0) and (not terminated) then
            begin

              if packet.checksum = y then
              begin

                server.ip := NetAddrToStr(srecv.sin_addr);
                server.port := packet.port;
                if not terminated then
                  synchronize(addip);
              end;
            end

          until (i <= 0) or (terminated);

      end;
    end;
  end;

  if s <> cint(INVALID_SOCKET) then
  begin
    closesocket(s);
    s := cint(invalid_socket);
  end;

end;

procedure ce_connect(hostname: string; p: integer);
var
  hr: THostResolver;
begin
  hr := THostResolver.Create(nil);
  try

    host := StrToNetAddr(hostname);

    if host.s_bytes[4] = 0 then
    begin
      if hr.NameLookup(hostname) then
        host := hr.NetHostAddress
      else
        raise Exception.Create(rs_host + hostname + rs_could_not_be_resolved);

    end;

  finally
    hr.Free;
  end;

  port := ShortHostToNet(p);

  if getConnection = nil then
  begin
    if host.s_addr <> 0 then
    begin
      host.s_addr := 0;
      if MainThreadID = GetCurrentThreadId then
        MessageDlg(rs_failed_connecting_to_the_server, mtError, [mbOK], 0);
    end;

    exit;
  end;

  initialize_network_interface;
end;

procedure tfrm_network_config.requestlist;
var
  i: integer;
begin

  if discovery <> nil then
  begin
    discovery.Terminate;
    discovery.WaitFor;
    FreeAndNil(discovery);
  end;

  for i := lv_ip_list.items.Count - 1 downto 0 do
  begin
    if lv_ip_list.items[i].Data = nil then
      lv_ip_list.items[i].Delete;

  end;

  discovery := t_discovery.Create(False);
end;

procedure tfrm_network_config.FormShow(Sender: TObject);
begin
  requestlist;

  edt_host.Width := canvas.GetTextWidth('1234.1234.1234.1234');
  edtPort.Width := canvas.GetTextWidth(' 99999 ');
end;

procedure tfrm_network_config.btn_connect_click(Sender: TObject);
var
  reg: Tregistry;
  i: integer;
  Name, ip: string;
  he: THistoryEntry;
  li: TListitem;
begin
  ce_connect(trim(edt_host.Text), StrToInt(trim(edtPort.Text)));

  he := nil;
  li := nil;
  ip := edt_host.Text;
  Name := edt_friendly_name.Text;
  for i := 0 to lv_ip_list.items.Count - 1 do
  begin
    he := lv_ip_list.items[i].Data;

    if (Name <> '') and (he <> nil) then
    begin
      if he.Name = Name then
      begin
        li := lv_ip_list.items[i];
        break;
      end;
    end
    else
    begin
      if lv_ip_list.items[i].Caption = ip then
      begin
        li := lv_ip_list.items[i];
        break;
      end;
    end;
  end;

  if li = nil then
  begin
    li := lv_ip_list.items.insert(0);
    li.Data := THistoryEntry.Create;
    li.SubItems.add('');
  end;

  if li.Data = nil then
    li.Data := THistoryEntry.Create;

  he := THistoryEntry(li.Data);

  if he <> nil then
  begin
    he.ip := edt_host.Text;
    he.port := edtport.Text;
    he.Name := edt_friendly_name.Text;

    if he.Name <> '' then
      li.Caption := he.Name + ' (' + he.ip + ')'
    else
      li.Caption := he.ip;

    li.subitems[0] := he.port;
  end;

  reg := tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\', False) then
    begin
      reg.WriteString('Last Connect IP', edt_host.Text);
      reg.WriteString('Last Connect Port', edtport.Text);
      reg.WriteString('Last Connect Name', edt_friendly_name.Text);
    end;
  finally
    reg.Free;
  end;

  modalresult := mrOk;
end;

procedure tfrm_network_config.FormCreate(Sender: TObject);
var
  reg: tregistry;
  sl: TStringList;
  li: tlistitem;
  i: integer;
  ip: string;
  port: string;
  Name: string;
  he: THistoryEntry;
begin

  reg := tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\', False) then
    begin
      if reg.ValueExists('Last Connect IP') then
        edt_host.Text := reg.ReadString('Last Connect IP');

      if reg.ValueExists('Last Connect Port') then
        edtport.Text := reg.ReadString('Last Connect Port');

      sl := TStringList.Create;
      reg.ReadStringList('History', sl);

      for i := 0 to sl.Count - 1 do
      begin
        case i mod 3 of
          0: ip := sl[i];
          1: port := sl[i];
          2:
          begin
            Name := sl[i];
            he := THistoryEntry.Create;
            he.ip := ip;
            he.port := port;
            he.Name := Name;

            li := lv_ip_list.Items.add;
            if Name <> '' then
              li.Caption := Name + ' (' + ip + ')'
            else
              li.Caption := ip;

            li.SubItems.add(port);
            li.Data := he;
          end;
        end;
      end;

      sl.Free;
    end;
  finally
    reg.Free;
  end;
end;

procedure tfrm_network_config.FormDestroy(Sender: TObject);
var
  i: integer;
  reg: Tregistry;
  he: THistoryEntry;
  sl: TStringList;
  Count: integer;
begin

  reg := tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\', True) then
    begin
      sl := TStringList.Create;
      Count := 0;
      for i := 0 to lv_ip_list.items.Count - 1 do
      begin
        if lv_ip_list.items[i].Data <> nil then
        begin
          he := lv_ip_list.items[i].Data;
          Inc(Count);
          if Count <= 10 then
          begin
            sl.add(he.ip);
            sl.add(he.port);
            sl.add(he.Name);
          end;

          he.Free;
          lv_ip_list.items[i].Data := nil;
        end;
      end;

      reg.WriteStringList('History', sl);
      sl.Free;
    end;
  finally
    reg.Free;
  end;
end;

procedure tfrm_network_config.lv_ip_list_dbl_click(Sender: TObject);
begin
  if lv_ip_list.selected <> nil then
  begin
    if lv_ip_list.selected.Data <> nil then
    begin
      edt_host.Text := THistoryEntry(lv_ip_list.selected.Data).ip;
      edt_friendly_name.Text := THistoryEntry(lv_ip_list.selected.Data).Name;
    end
    else
      edt_host.Text := lv_ip_list.selected.Caption;
    edtport.Text := lv_ip_list.selected.subitems[0];
    btn_connect.click;
  end;
end;

procedure tfrm_network_config.lv_ip_list_select_item(Sender: TObject;
  Item: TListItem; Selected: boolean);
begin
  if selected then
  begin
    if item.Data <> nil then
    begin
      edt_host.Text := THistoryEntry(item.Data).ip;
      edt_friendly_name.Text := THistoryEntry(item.Data).Name;

    end
    else
      edt_host.Text := item.Caption;

    edtport.Text := item.subitems[0];
  end;
end;

procedure tfrm_network_config.mi_delete_click(Sender: TObject);
begin
  if (lv_ip_list.selected <> nil) and (lv_ip_list.selected.Data <> nil) then
  begin
    THistoryEntry(lv_ip_list.selected.Data).Free;
    lv_ip_list.selected.Data := nil;
    lv_ip_list.selected.Delete;
  end;
end;

procedure tfrm_network_config.mi_refresh_click(Sender: TObject);
begin
  requestlist;
end;

procedure tfrm_network_config.PopupMenu1Popup(Sender: TObject);
begin
  midelete.Enabled := (lv_ip_list.Selected <> nil) and (lv_ip_list.Selected.Data <> nil);
end;

end.
