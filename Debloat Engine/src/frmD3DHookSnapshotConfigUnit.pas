unit frmD3DHookSnapshotConfigUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, EditBtn,
  StdCtrls, ExtCtrls, CEFuncProc, registry, commonTypeDefs, betterControls;

type

  tfrm_d3d_hook_snapshot_config = class(TForm)
    btn_clear_full_snapshot: TButton;
    btn_clear_small_snapshot: TButton;
    cb_also_output_png: TCheckBox;
    cb_progressive: TCheckBox;
    cb_clear_depth: TCheckBox;
    dir_snapshot: TDirectoryEdit;
    edt_full_snapshot: TEdit;
    edt_small_snapshot: TEdit;
    gb_picture_format: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    mbCancel: TButton;
    mbOK: TButton;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    rb_format_png: TRadioButton;
    rb_format_bmp: TRadioButton;
    procedure btn_clear_full_snapshot_click(Sender: TObject);
    procedure btn_clear_small_snapshot_click(Sender: TObject);
    procedure cb_clear_depth_change(Sender: TObject);
    procedure cb_progressive_change(Sender: TObject);
    procedure edt_full_snapshot_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure edt_small_snapshot_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormCreate(Sender: TObject);
    procedure mb_ok_click(Sender: TObject);
  private
  public
    fullsnapshotkey: integer;
    small_snapshot_key: integer;

  end;

implementation

uses mainunit2;

  {$R *.lfm}

procedure tfrm_d3d_hook_snapshot_config.btn_clear_full_snapshot_click(Sender: TObject);
begin
  fullsnapshotkey := 0;
  edt_full_snapshot.Text := '';
end;

procedure tfrm_d3d_hook_snapshot_config.btn_clear_small_snapshot_click(Sender: TObject);
begin
  small_snapshot_key := 0;
  edt_small_snapshot.Text := '';
end;

procedure tfrm_d3d_hook_snapshot_config.cb_clear_depth_change(Sender: TObject);
begin
  if cb_clear_depth.Checked then
    cb_progressive.Checked := False;

  cb_progressive.Enabled := not cb_clear_depth.Checked;
end;

procedure tfrm_d3d_hook_snapshot_config.cb_progressive_change(Sender: TObject);
begin
  edt_small_snapshot.Enabled := not cb_progressive.Checked;
  btn_clear_small_snapshot.Enabled := not cb_progressive.Checked;

end;

procedure tfrm_d3d_hook_snapshot_config.edt_full_snapshot_key_down(Sender: TObject;
  var Key: word; Shift: TShiftState);
var
  k: t_key_combo;
begin
  fullsnapshotkey := key;
  k[0] := fullsnapshotkey;
  k[1] := 0;
  edt_full_snapshot.Text := convert_key_combo_to_string(k);
end;

procedure tfrm_d3d_hook_snapshot_config.edt_small_snapshot_key_down(Sender: TObject;
  var Key: word; Shift: TShiftState);
var
  k: t_key_combo;
begin
  small_snapshot_key := key;
  k[0] := small_snapshot_key;
  k[1] := 0;
  edt_small_snapshot.Text := convert_key_combo_to_string(k);
end;

procedure tfrm_d3d_hook_snapshot_config.FormCreate(Sender: TObject);
var
  reg: TRegistry;
  k: t_key_combo;
begin
  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\D3DHook', False) then
    begin
      if reg.ValueExists('Snapshot Folder') then
        dir_snapshot.Text := reg.ReadString('Snapshot Folder');

      if reg.ValueExists('Snapshot Progressive') then
        cb_progressive.Checked := reg.ReadBool('Snapshot Progressive');

      if reg.ValueExists('Snapshot ClearDepth') then
        cb_clear_depth.Checked := reg.readBool('Snapshot ClearDepth');

      if reg.ValueExists('Full Snapshot Key') then
        fullsnapshotkey := reg.ReadInteger('Full Snapshot Key');

      if reg.ValueExists('Small Snapshot Key') then
        small_snapshot_key := reg.ReadInteger('Small Snapshot Key');

      if reg.ValueExists('Also save PNG') then
        cb_also_output_png.Checked := reg.readBool('Also save PNG');

      if reg.ValueExists('Snapshot picture format') then
      begin
        if reg.ReadInteger('Snapshot picture format') = 0 then
          rb_format_png.Checked := True
        else
          rb_format_bmp.Checked := True;
      end;

      k[1] := 0;
      k[0] := fullsnapshotkey;
      edt_full_snapshot.Text := convert_key_combo_to_string(k);

      k[0] := small_snapshot_key;
      edt_small_snapshot.Text := convert_key_combo_to_string(k);

    end;

  finally
    reg.Free;
  end;

  if dir_snapshot.Text = '' then
    dir_snapshot.Text := GetTempDir;

end;

procedure tfrm_d3d_hook_snapshot_config.mb_ok_click(Sender: TObject);
var
  reg: TRegistry;
begin
  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\D3DHook', True) then
    begin
      reg.WriteString('Snapshot Folder', dir_snapshot.Text);
      reg.WriteBool('Snapshot Progressive', cb_progressive.Checked);
      reg.WriteBool('Snapshot ClearDepth', cb_clear_depth.Checked);
      reg.WriteInteger('Full Snapshot Key', fullsnapshotkey);
      reg.WriteInteger('Small Snapshot Key', small_snapshot_key);
      reg.writeBool('Also save PNG', cb_also_output_png.Checked);

      reg.WriteInteger('Snapshot picture format', ifthen<integer>(rb_format_png.Checked, 0, 1));
    end;

  finally
    reg.Free;
  end;

  modalresult := mrOk;
end;

end.
