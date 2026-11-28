unit PointerscanSettingsIPConnectionList;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, ExtCtrls, StdCtrls, Controls;

resourcestring
  rs_pssicl_add = 'Add';
  rs_pssicl_remove = 'Remove';
  rs_pssicl_host = 'Host';
  rs_pssicl_port = 'Port';
  rs_pssicl_password = 'Password';
  rs_pssicl_stable = 'Stable';

type
  t_ipinfo = class(TObject)
  private
    edt_host: TEdit;
    edtPort: TEdit;
    edt_password: TEdit;
    cb_stable: TCheckBox;

    resizing: boolean;
    function getHost: string;
    function getPort: string;
    function getPassword: string;
    function get_stable_state: boolean;
    procedure setHost(h: string);
    procedure setPort(p: string);
    procedure setPassword(p: string);
    procedure set_stable_state(s: boolean);
  public
    procedure clean;
    constructor Create(TheOwner: TComponent);
    destructor Destroy; override;

    property host: string read getHost write setHost;
    property port: string read getPort write setPort;
    property password: string read getPassword write setPassword;
    property stable: boolean read get_stable_state write set_stable_state;
  end;

  tip_list = class(TPanel)
  private
    btnAdd: TButton;
    btn_remove: TButton;
    ipinfo: TList;

    lblHost: TLabel;
    lbl_password: TLabel;
    lblPort: TLabel;
    lbl_stable: TLabel;
    resizingmyself: boolean;

    f_on_wanted_to_delete_last_item: TNotifyEvent;

    pnl_hpps: tpanel;

    procedure add_ip_info(Sender: TObject);
    procedure remove_ip_info(Sender: TObject);
    procedure updatePositions;
    function getCount: integer;
    function getItem(index: integer): t_ipinfo;
  public
    procedure Clear;
    procedure add;
    destructor Destroy; override;
    constructor Create(TheOwner: TComponent); override;
    property on_wanted_to_delete_last_item: TNotifyEvent
      read f_on_wanted_to_delete_last_item write f_on_wanted_to_delete_last_item;

    property Count: integer read getCount;
    property item[index: integer]: t_ipinfo read getItem; default;
  end;

implementation

procedure t_ipinfo.setHost(h: string);
begin
  edt_host.Text := h;
end;

procedure t_ipinfo.setPort(p: string);
begin
  edtPort.Text := p;
end;

procedure t_ipinfo.setPassword(p: string);
begin
  edt_password.Text := p;
end;

procedure t_ipinfo.set_stable_state(s: boolean);
begin
  cb_stable.Checked := s;
end;

function t_ipinfo.getHost: string;
begin
  Result := edt_host.Text;
end;

function t_ipinfo.getPort: string;
begin
  Result := edtPort.Text;
end;

function t_ipinfo.getPassword: string;
begin
  Result := edt_password.Text;
end;

function t_ipinfo.get_stable_state: boolean;
begin
  Result := cb_stable.Checked;
end;

procedure t_ipinfo.clean;
begin
  edt_host.Text := '';
  edtPort.Text := '52737';
  edt_password.Text := '';
  cb_stable.Checked := False;
end;

constructor t_ipinfo.Create(TheOwner: TComponent);
begin
  inherited Create;

  if TheOwner is TWinControl then
  begin
    edt_host := TEdit.Create(theowner);
    edtPort := TEdit.Create(theowner);
    edtPort.Text := '52737';
    edt_password := TEdit.Create(theowner);
    cb_stable := TCheckBox.Create(theowner);
    cb_stable.Caption := '';
    cb_stable.autoSize := True;

    edt_password.PasswordChar := '*';
    edt_password.MaxLength := 255;

    edt_host.Parent := twincontrol(theowner);
    edtPort.Parent := twincontrol(theowner);
    edt_password.Parent := twincontrol(theowner);
    cb_stable.Parent := twincontrol(theowner);

  end;
end;

destructor t_ipinfo.Destroy;
var
  p: TWinControl;
begin
  p := cb_stable.Parent;
  p.BeginUpdateBounds;

  cb_stable.Free;
  edt_password.Free;
  edtPort.Free;
  edt_host.Free;

  p.EndUpdateBounds;
end;

function tip_list.getCount: integer;
begin
  Result := ipinfo.Count;
end;

function tip_list.getItem(index: integer): t_ipinfo;
begin
  if index < Count then
    Result := t_ipinfo(ipinfo[index])
  else
    Result := nil;
end;

procedure tip_list.add_ip_info(Sender: TObject);
var
  newipinfo: t_ipinfo;
begin
  newipinfo := t_ipinfo.Create(pnl_hpps);
  ipinfo.Add(newipinfo);
  updatePositions;
end;

procedure tip_list.remove_ip_info(Sender: TObject);
begin
  if ipinfo.Count > 1 then
  begin
    t_ipinfo(ipinfo[ipinfo.Count - 1]).Free;
    ipinfo.Delete(ipinfo.Count - 1);
  end
  else
  begin
    t_ipinfo(ipinfo[ipinfo.Count - 1]).clean;
    if assigned(f_on_wanted_to_delete_last_item) then
      f_on_wanted_to_delete_last_item(self);
  end;

  updatePositions;

end;

procedure tip_list.updatePositions;
var
  currentipinfo: t_ipinfo;
  i: integer;
  currenttop: integer;
begin

  resizingmyself := True;
  try
    currentipinfo := nil;

    currenttop := lblHost.Height;
    for i := 0 to ipinfo.Count - 1 do
    begin
      currentipinfo := t_ipinfo(ipinfo[i]);

      currentipinfo.edt_host.Constraints.MinWidth := canvas.TextWidth(' XXX.XXX.XXX.XXX ');
      currentipinfo.edt_host.Constraints.MaxWidth := canvas.TextWidth(' XXX.XXX.XXX.XXX ');

      currentipinfo.edtPort.Constraints.MinWidth := canvas.TextWidth('XXXXX');
      currentipinfo.edtPort.Constraints.MaxWidth := canvas.TextWidth(' XXXXX ');

      currentipinfo.edt_password.Constraints.MinWidth := canvas.TextWidth('XXXXXXXXX');
      currentipinfo.edt_password.Constraints.MaxWidth := canvas.TextWidth(' XXXXXXXXX ');
    end;

  finally
    resizingmyself := False;
  end;
end;

procedure tip_list.add;
begin
  add_ip_info(self);
end;

procedure tip_list.Clear;
begin
  while ipinfo.Count > 0 do
  begin
    t_ipinfo(ipinfo[0]).Free;
    ipinfo.Delete(0);
  end;
end;

destructor tip_list.Destroy;
begin
  if btnAdd <> nil then
    btnAdd.Free;

  if btn_remove <> nil then
    btn_remove.Free;

  Clear;

  if ipinfo <> nil then
    FreeAndNil(ipinfo);

  inherited Destroy;
end;

constructor tip_list.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  ipinfo := TList.Create;
  bevelouter := bvNone;
  Visible := False;

  if theowner is TWinControl then
  begin
    parent := TWinControl(TheOwner);

    pnl_hpps := tpanel.Create(self);
    pnl_hpps.BevelOuter := bvNone;
    pnl_hpps.parent := self;
    pnl_hpps.ChildSizing.ControlsPerLine := 4;
    pnl_hpps.ChildSizing.EnlargeHorizontal := crsHomogenousChildResize;
    pnl_hpps.ChildSizing.HorizontalSpacing := 3;
    pnl_hpps.ChildSizing.VerticalSpacing := 1;
    pnl_hpps.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    pnl_hpps.autosize := True;

    btnAdd := TButton.Create(self);
    btn_remove := TButton.Create(self);

    btnAdd.Caption := rs_pssicl_add;
    btn_remove.Caption := rs_pssicl_remove;

    btnAdd.parent := self;
    btn_remove.parent := self;

    btnAdd.autosize := True;
    btn_remove.AutoSize := True;

    btn_remove.ClientWidth := self.Canvas.GetTextWidth(btn_remove.Caption) + 8;

    btnAdd.Width := btn_remove.Width;

    btnAdd.OnClick := @add_ip_info;
    btn_remove.OnClick := @remove_ip_info;

    lblHost := tlabel.Create(self);
    lblHost.Caption := rs_pssicl_host;
    lblHost.parent := pnl_hpps;

    lblPort := tlabel.Create(self);
    lblPort.Caption := rs_pssicl_port;
    lblPort.parent := pnl_hpps;

    lbl_password := tlabel.Create(self);
    lbl_password.Caption := rs_pssicl_password;
    lbl_password.parent := pnl_hpps;

    lbl_stable := tlabel.Create(self);
    lbl_stable.Caption := rs_pssicl_stable;
    lbl_stable.parent := pnl_hpps;

    pnl_hpps.AnchorSideTop.control := self;
    pnl_hpps.AnchorSideTop.Side := asrTop;
    pnl_hpps.AnchorSideLeft.control := self;
    pnl_hpps.AnchorSideLeft.Side := asrLeft;

    btnAdd.AnchorSideTop.control := pnl_hpps;
    btnAdd.AnchorSideTop.Side := asrbottom;
    btnAdd.AnchorSideLeft.control := self;
    btnAdd.AnchorSideLeft.Side := asrleft;
    btnAdd.BorderSpacing.Top := 3;

    btn_remove.AnchorSideTop.control := btnAdd;
    btn_remove.AnchorSideTop.Side := asrTop;
    btn_remove.AnchorSideLeft.control := btnAdd;
    btn_remove.AnchorSideLeft.Side := asrRight;
    btn_remove.BorderSpacing.Left := 4;

    autosize := True;

    add_ip_info(self);
  end;
end;

end.
