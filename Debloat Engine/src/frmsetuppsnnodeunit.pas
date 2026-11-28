unit frmSetupPSNNodeUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, lclintf,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, Math, registry, betterControls;

type

  tfrm_setup_psn_node = class(TForm)
    btnCancel: TButton;
    btnOK: TButton;
    Button1: TButton;
    cb_allow_parents: TCheckBox;
    cb_max_found_results: TCheckBox;
    cb_max_time_to_scan: TCheckBox;
    cb_allow_children: TCheckBox;
    cb_connect_to_other_node: TCheckBox;
    cb_priority: TComboBox;
    cb_auto_trust_children: TCheckBox;
    cb_allow_temp_files: TCheckBox;
    edtPort: TEdit;
    edt_child_password: TEdit;
    edt_connect_ip: TEdit;
    edt_connect_port: TEdit;
    edt_connect_password: TEdit;
    edt_parent_password: TEdit;
    edt_publicname: TEdit;
    edt_max_results_to_find: TEdit;
    edt_max_time_to_scan: TEdit;
    edt_thread_count: TEdit;
    lbl_password_parent: TLabel;
    lbl_listen_port: TLabel;
    lbl_ip: TLabel;
    lblPort: TLabel;
    lbl_password_child: TLabel;
    lbl_password: TLabel;
    lbl_public_name: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    lbl_priority: TLabel;
    lbl_thread_count: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    rb_connect_as_parent: TRadioButton;
    rb_connect_as_child: TRadioButton;
    procedure btnOKClick(Sender: TObject);
    procedure cb_connect_to_other_node_change(Sender: TObject);
    procedure edt_connect_password_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
  public
    threadcount: integer;
    listenport: integer;
    connectport: integer;
    max_results_to_find: integer;
    max_time_to_scan: integer;
    priority: TThreadPriority;
  end;

var
  frm_setup_psn_node: tfrm_setup_psn_node;

implementation

uses CEFuncProc, mainunit2;

  {$R *.lfm}

procedure tfrm_setup_psn_node.FormCreate(Sender: TObject);
var
  cpucount: integer;
  reg: Tregistry;
  names: TStringList;
  i: integer;
  compname: pchar;
  compnamesize: dword;
begin
  cpucount := GetCPUCount;

  if has_hyperthreading then
    cpucount := ceil((cpucount / 2) + (cpucount / 4));

  edt_thread_count.Text := IntToStr(cpucount);

  getmem(compname, 256);
  compnamesize := 255;

  {$IFDEF windows}
  if GetComputerName(compname, compnamesize) then
  begin
    compname[compnamesize]:=#0;
    edt_publicname.text:=compname;
  end
  else
  {$ENDIF}
  edt_publicname.Text := get_user_name_from_pid(GetProcessID) + '-' + inttohex(random(65536), 1);

  FreeMemAndNil(compname);

  reg := tregistry.Create;
  Reg.RootKey := HKEY_CURRENT_USER;
  try
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\PSNNodeConfig', False) then
    begin
      if reg.ValueExists('ThreadCount') then
        edt_thread_count.Text := IntToStr(reg.ReadInteger('ThreadCount'));

      if reg.ValueExists('ThreadPriority') then
        cb_priority.ItemIndex := reg.ReadInteger('ThreadPriority');

      if reg.ValueExists('ListenPort') then
        edtPort.Text := reg.ReadInteger('ListenPort').ToString;

      if reg.ValueExists('PublicName') then
        edt_publicname.Text := reg.ReadString('PublicName');

      if reg.ValueExists('AllowIncomingParents') then
        cb_allow_parents.Checked := reg.ReadBool('AllowIncomingParents');

      if reg.ValueExists('ParentPassword') then
        edt_parent_password.Text := reg.ReadString('ParentPassword');

      if reg.ValueExists('AllowIncomingChildren') then
        cb_allow_children.Checked := reg.ReadBool('AllowIncomingChildren');

      if reg.ValueExists('ChildPassword') then
        edt_child_password.Text := reg.ReadString('ChildPassword');

      if reg.ValueExists('AutoTrustChildren') then
        cb_auto_trust_children.Checked := reg.ReadBool('AutoTrustChildren');

      if reg.ValueExists('DefaultConnect') then
        cb_connect_to_other_node.Checked := reg.ReadBool('DefaultConnect');

      if reg.ValueExists('DefaultConnectAsChild') then
        rb_connect_as_child.Checked := reg.ReadBool('DefaultConnectAsChild');

      rb_connect_as_parent.Checked := not rb_connect_as_child.Checked;

      if reg.ValueExists('DefaultConnectIP') then
        edt_connect_ip.Text := reg.ReadString('DefaultConnectIP');

      if reg.ValueExists('DefaultConnectPort') then
        edt_connect_port.Text := IntToStr(reg.ReadInteger('DefaultConnectPort'));

      if reg.ValueExists('DefaultConnectPassword') then
        edt_connect_password.Text := reg.ReadString('DefaultConnectPassword');

      if reg.ValueExists('StopScansAfterResultsFound') then
        cb_max_found_results.Checked := reg.ReadBool('StopScansAfterResultsFound');

      if reg.ValueExists('StopResultCount') then
        edt_max_results_to_find.Text := IntToStr(reg.ReadInteger('StopResultCount'));

      if reg.ValueExists('StopScansAfterTime') then
        cb_max_time_to_scan.Checked := reg.ReadBool('StopScansAfterTime');

      if reg.ValueExists('StopTime') then
        edt_max_time_to_scan.Text := IntToStr(reg.ReadInteger('StopTime'));

      if reg.ValueExists('AllowTempFiles') then
        cb_allow_temp_files.Checked := reg.ReadBool('AllowTempFiles');

    end;
  finally
    reg.Free;
  end;

end;

procedure tfrm_setup_psn_node.FormShow(Sender: TObject);
var
  i: integer;
begin
  edt_thread_count.Width := max(lbl_thread_count.Width, edt_thread_count.Width);

end;

procedure tfrm_setup_psn_node.edt_connect_password_change(Sender: TObject);
begin

end;

procedure tfrm_setup_psn_node.btnOKClick(Sender: TObject);
var
  reg: TRegistry;
begin
  threadcount := StrToInt(edt_thread_count.Text);
  listenport := StrToInt(edtPort.Text);

  if cb_connect_to_other_node.Checked then
    connectport := StrToInt(edt_connect_port.Text)
  else
    TryStrToInt(edt_connect_port.Text, connectport);

  if cb_max_found_results.Checked then
    max_results_to_find := StrToInt(edt_max_results_to_find.Text)
  else
    max_results_to_find := 0;

  if cb_max_time_to_scan.Checked then
    max_time_to_scan := StrToInt(edt_max_time_to_scan.Text)
  else
    max_time_to_scan := 0;

  case cb_priority.ItemIndex of
    0: priority := tpIdle;
    1: priority := tpLowest;
    2: priority := tpLower;
    3: priority := tpNormal;
    4: priority := tpHigher;
    5: priority := tpHighest;
    6: priority := tpTimeCritical;
  end;

  reg := tregistry.Create;
  Reg.RootKey := HKEY_CURRENT_USER;
  try
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\PSNNodeConfig', True) then
    begin
      reg.WriteInteger('ThreadCount', threadcount);
      reg.WriteInteger('ThreadPriority', cb_priority.ItemIndex);
      reg.WriteInteger('ListenPort', listenport);
      reg.WriteString('PublicName', edt_publicname.Text);
      reg.WriteBool('AllowIncomingParents', cb_allow_parents.Checked);
      reg.WriteString('ParentPassword', edt_parent_password.Text);
      reg.WriteBool('AllowIncomingChildren', cb_allow_children.Checked);
      reg.WriteString('ChildPassword', edt_child_password.Text);
      reg.WriteBool('AutoTrustChildren', cb_auto_trust_children.Checked);
      reg.WriteBool('DefaultConnect', cb_connect_to_other_node.Checked);
      reg.WriteBool('DefaultConnectAsChild', rb_connect_as_child.Checked);
      reg.WriteString('DefaultConnectIP', edt_connect_ip.Text);
      reg.WriteInteger('DefaultConnectPort', connectport);
      reg.WriteString('DefaultConnectPassword', edt_connect_password.Text);
      reg.WriteBool('StopScansAfterResultsFound', cb_max_found_results.Checked);
      reg.WriteInteger('StopResultCount', max_results_to_find);
      reg.WriteBool('StopScansAfterTime', cb_max_time_to_scan.Checked);
      reg.WriteInteger('StopTime', max_time_to_scan);
      reg.WriteBool('AllowTempFiles', cb_allow_temp_files.Checked);
    end;
  finally
    reg.Free;
  end;

  modalresult := mrOk;
end;

procedure tfrm_setup_psn_node.cb_connect_to_other_node_change(Sender: TObject);
var
  newstate: boolean;
begin
  newstate := cb_connect_to_other_node.Checked;
  rb_connect_as_parent.Enabled := newstate;
  rb_connect_as_child.Enabled := newstate;

  lbl_ip.Enabled := newstate;
  lblPort.Enabled := newstate;
  lbl_password.Enabled := newstate;

  edt_connect_ip.Enabled := newstate;
  edt_connect_port.Enabled := newstate;
  edt_connect_password.Enabled := newstate;
end;

end.
