unit frmStructPointerRescanUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, betterControls;

type

  tfrm_struct_pointer_rescan = class(TForm)
    Button1: TButton;
    Button2: TButton;
    cb_case_sensitive: TCheckBox;
    cb_must_be_start: TCheckBox;
    cb_pointer_in_range: TCheckBox;
    combo_type: TComboBox;
    edt_pointer_start: TEdit;
    edt_pointer_stop: TEdit;
    edt_reg_exp: TEdit;
    lbl_and: TLabel;
    rb_must_be_different: TRadioButton;
    rb_must_be_same: TRadioButton;
    rb_diff_dont_care: TRadioButton;
    procedure cb_pointer_in_range_change(Sender: TObject);
    procedure cb_stringscan_change(Sender: TObject);
    procedure combo_type_change(Sender: TObject);
  private
  public
  end;

var
  frm_struct_pointer_rescan: tfrm_struct_pointer_rescan;

implementation

procedure tfrm_struct_pointer_rescan.cb_stringscan_change(Sender: TObject);
begin

end;

procedure tfrm_struct_pointer_rescan.cb_pointer_in_range_change(Sender: TObject);
begin
  edt_pointer_start.Enabled := cb_pointer_in_range.Checked;
  edt_pointer_stop.Enabled := cb_pointer_in_range.Checked;
  lbl_and.Enabled := cb_pointer_in_range.Checked;
end;

procedure tfrm_struct_pointer_rescan.combo_type_change(Sender: TObject);
begin
  cb_case_sensitive.Enabled := combo_type.ItemIndex = 0;
  cb_must_be_start.Enabled := combo_type.ItemIndex = 0;
  edt_reg_exp.Enabled := combo_type.ItemIndex = 0;
end;

initialization
  {$I frmStructPointerRescanUnit.lrs}

end.
