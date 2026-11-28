unit frmAdConfigUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, ComCtrls, cesupport, betterControls;

resourcestring
  rs_percentage_shown = 'Percentage shown';

type

  tfrm_ad_config = class(TForm)
    cb_own_url: TCheckBox;
    cb_can_close: TCheckBox;
    ComboBox1: TComboBox;
    edtwidth: TEdit;
    edtHeight: TEdit;
    edtUrl: TEdit;
    edt_extra: TEdit;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    lblUrl: TLabel;
    lbl_extra: TLabel;
    lbl_percentage: TLabel;
    rb_top: TRadioButton;
    rb_right: TRadioButton;
    rb_bottom: TRadioButton;
    rb_left: TRadioButton;
    Shape1: TShape;
    tb_percentage: TTrackBar;
    procedure cb_can_close_change(Sender: TObject);
    procedure cb_own_url_change(Sender: TObject);
    procedure ComboBox1Change(Sender: TObject);
    procedure edt_height_change(Sender: TObject);
    procedure edtwidth_change(Sender: TObject);
    procedure edtwidth_key_press(Sender: TObject; var Key: char);
    procedure FormCreate(Sender: TObject);
    procedure pos_change(Sender: TObject);
    procedure tb_percentage_change(Sender: TObject);
  private
  public
    adPosition: integer;
    function own_url: string;
    function extraparam: string;
    function percentage: integer;
  end;

var
  frm_ad_config: tfrm_ad_config;

implementation

function tfrm_ad_config.own_url: string;
begin
  if cb_own_url.Checked then
    Result := edtUrl.Text
  else
    Result := '';
end;

function tfrm_ad_config.extraparam: string;
begin
  if cb_own_url.Checked then
    Result := edt_extra.Text
  else
    Result := '';
end;

function tfrm_ad_config.percentage: integer;
begin
  if cb_own_url.Checked then
    Result := tb_percentage.Position
  else
    Result := 0;
end;

procedure tfrm_ad_config.cb_own_url_change(Sender: TObject);
begin
  lblUrl.Enabled := cb_own_url.Checked;
  edtUrl.Enabled := cb_own_url.Checked;
  lbl_percentage.Enabled := cb_own_url.Checked;
  tb_percentage.Enabled := cb_own_url.Checked;
  lbl_extra.Enabled := cb_own_url.Checked;
  edt_extra.Enabled := cb_own_url.Checked;
end;

procedure tfrm_ad_config.cb_can_close_change(Sender: TObject);
begin
  adwindow.set_can_close(cb_can_close.Checked);
  adwindow.handle_move;
end;

procedure tfrm_ad_config.ComboBox1Change(Sender: TObject);
begin
  if combobox1.ItemIndex <> -1 then
  begin
    edtWidth.Text := copy(combobox1.Text, 1, pos('x', combobox1.Text) - 1);
    edtHeight.Text := copy(combobox1.Text, pos('x', combobox1.Text) + 1, length(combobox1.Text));
  end;
end;

procedure tfrm_ad_config.edt_height_change(Sender: TObject);
begin
  try
    adwindow.ClientHeight := StrToInt(trim(edtHeight.Text));
  except
  end;
  adwindow.handle_move;
end;

procedure tfrm_ad_config.edtwidth_change(Sender: TObject);
begin
  try
    adwindow.ClientWidth := StrToInt(edtwidth.Text);
  except
  end;
  adwindow.handle_move;
end;

procedure tfrm_ad_config.edtwidth_key_press(Sender: TObject; var Key: char);
begin
  combobox1.ItemIndex := -1;
end;

procedure tfrm_ad_config.FormCreate(Sender: TObject);
begin
  adposition := 2;
end;

procedure tfrm_ad_config.pos_change(Sender: TObject);
begin
  if rb_top.Checked then
  begin
    adwindow.setPosition(akTop);
    adposition := 0;
  end
  else
  if rb_right.Checked then
  begin
    adwindow.setPosition(akRight);
    adposition := 1;
  end
  else
  if rb_bottom.Checked then
  begin
    adwindow.setPosition(akBottom);
    adposition := 2;
  end
  else
  if rb_left.Checked then
  begin
    adWindow.setPosition(akLeft);
    adposition := 3;
  end;
end;

procedure tfrm_ad_config.tb_percentage_change(Sender: TObject);
begin
  lbl_percentage.Caption := rs_percentage_shown + ': ' + IntToStr(tb_percentage.position) + '%';
end;

initialization
  {$I frmAdConfigUnit.lrs}

end.
