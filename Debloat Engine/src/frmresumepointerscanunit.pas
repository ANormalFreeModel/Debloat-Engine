unit frmResumePointerscanUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, ComCtrls, Menus, registry, multilineinputqueryunit, CEFuncProc,
  Math, types, betterControls;

resourcestring
  rs_rps_ip_list = 'IP List';
  rs_rps_enter_the_ip_addresses_to_notify_explicitly =
    'Enter the IP addresses to notify explicitly';
  rs_rps_was_not_found = ' was not found';
  rs_new_pointermap = 'New pointermap';
  rs_enter_the_address_this_scan_should_look_for = 'Enter the address this scan should look for';

type

  tfrm_resume_pointerscan = class(TForm)
    btn_notify_specific_i_ps: TButton;
    Button1: TButton;
    Button2: TButton;
    cb_broadcast: TCheckBox;
    cb_distributed_scanning: TCheckBox;
    ComboBox1: TComboBox;
    edt_distributed_port: TEdit;
    edt_thread_count: TEdit;
    rps_image_list: TImageList;
    Label1: TLabel;
    Label9: TLabel;
    lblPort: TLabel;
    ListView1: TListView;
    MenuItem1: TMenuItem;
    od_load_pointermap: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    pm_rescan_files: TPopupMenu;
    procedure btn_notify_specific_i_ps_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure cb_distributed_scanning_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure ListView1DblClick(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
  private
    procedure updateFileList;
  public
    iplist: TStringList;
    instantrescanfiles: TStringList;
    threadcount: integer;
  end;

implementation

{$R *.lfm}

uses DPIHelper, mainunit2;

procedure tfrm_resume_pointerscan.updateFileList;
var
  oldindex: integer;
  i: integer;
  li: TListItem;
  fn: string;
  a: string;

  fnwidth: integer;
  awidth: integer;
begin
  oldindex := listview1.ItemIndex;
  listview1.Clear;
  fnwidth := 0;
  awidth := 0;
  for i := 0 to instantrescanfiles.Count - 1 do
  begin
    fn := extractfilename(instantrescanfiles[i]);
    li := listview1.Items.add;
    li.Caption := ansitoutf8(fn);
    a := IntToHex(ptruint(instantrescanfiles.objects[i]), 8);
    li.SubItems.add(a);

    if FileExists(instantrescanfiles[i]) then
      li.subitems.add('x');

    fnwidth := max(fnwidth, canvas.TextWidth(' ' + fn + ' '));
    awidth := max(awidth, canvas.TextWidth(' ' + a + ' '));
  end;

  if (oldindex <> -1) and (oldindex < listview1.Items.Count) then
    listview1.ItemIndex := oldindex;

  listview1.Column[0].AutoSize := True;
  listview1.Column[0].AutoSize := False;
  if listview1.Column[0].Width < fnwidth + 10 then
    listview1.Column[0].Width := fnwidth + 10;

  listview1.Column[1].AutoSize := True;
  listview1.Column[1].AutoSize := False;
  if listview1.Column[1].Width < awidth + 10 then
    listview1.Column[1].Width := awidth + 10;

  listview1.Column[2].AutoSize := True;
  listview1.Column[2].AutoSize := False;

end;

procedure tfrm_resume_pointerscan.ListView1DblClick(Sender: TObject);
begin
  if (instantrescanfiles <> nil) and (listview1.ItemIndex <> -1) then
  begin
    od_load_pointermap.FileName := instantrescanfiles[listview1.ItemIndex];

    if od_load_pointermap.Execute then
      instantrescanfiles[listview1.ItemIndex] := od_load_pointermap.FileName;

    updateFileList;

  end;

end;

procedure tfrm_resume_pointerscan.MenuItem1Click(Sender: TObject);
var
  address: string;
  a: ptruint;
begin
  if od_load_pointermap.Execute then
  begin
    if InputQuery(rs_new_pointermap, rs_enter_the_address_this_scan_should_look_for, address) then
    begin
      a := StrToQWord('$' + address);
      instantrescanfiles.AddObject(od_load_pointermap.FileName, pointer(a));

      updateFileList;
    end;
  end;
end;

procedure tfrm_resume_pointerscan.panel1_resize(Sender: TObject);
begin
  listview1.Column[0].Width := listview1.clientWidth - listview1.Column[1].Width -
    listview1.column[2].Width;
end;

procedure tfrm_resume_pointerscan.FormCreate(Sender: TObject);
var
  cpucount: integer;
  reg: TRegistry;
begin
  cpucount := GetCPUCount;

  if has_hyperthreading then
    cpucount := ceil((cpucount / 2) + (cpucount / 4));

  edt_thread_count.Text := IntToStr(cpucount);

  iplist := TStringList.Create;

  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
    begin
      if reg.ValueExists('Worker IP List') then
        iplist.Text := reg.ReadString('Worker IP List');
    end;

  finally
    reg.Free;
  end;

  instantrescanfiles := TStringList.Create;
end;

procedure tfrm_resume_pointerscan.FormDestroy(Sender: TObject);
begin
  if instantrescanfiles <> nil then
    instantrescanfiles.Free;

  if iplist <> nil then
    iplist.Free;
end;

procedure tfrm_resume_pointerscan.FormShow(Sender: TObject);
begin
  updateFileList;

  adjust_combobox_size(combobox1, self.canvas);
end;

procedure tfrm_resume_pointerscan.cb_distributed_scanning_change(Sender: TObject);
begin
  cb_broadcast.Enabled := cb_distributed_scanning.Checked;
end;

procedure tfrm_resume_pointerscan.btn_notify_specific_i_ps_click(Sender: TObject);
var
  reg: Tregistry;
begin
  reg := TRegistry.Create;
  try
    if multiline_input_query(rs_rps_ip_list, rs_rps_enter_the_ip_addresses_to_notify_explicitly,
      iplist) then
    begin
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\' + strDebloatEngine, True) then
        reg.WriteString('Worker IP List', iplist.Text);
    end;

  finally
    reg.Free;
  end;
end;

procedure tfrm_resume_pointerscan.Button1Click(Sender: TObject);
var
  i: integer;
begin
  threadcount := StrToInt(edt_thread_count.Text);

  for i := 0 to instantrescanfiles.Count - 1 do
    if not fileexists(instantrescanfiles[i]) then
    begin
      MessageDlg(instantrescanfiles[i] + rs_rps_was_not_found, mtError, [mbOK], 0);
      exit;
    end;

  modalresult := mrOk;
end;

end.
