unit frmFilePatcherUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  EditBtn, PEInfoFunctions, PEInfounit, betterControls;

type

  tfrm_file_patcher = class(TForm)
    Button1: TButton;
    edt_base_address: TEdit;
    filename: TFileNameEdit;
    lblFilename: TLabel;
    lbl_base_address: TLabel;
    lb_modules: TListBox;
    rb_auto: TRadioButton;
    rb_manual: TRadioButton;
    procedure auto_or_manual(Sender: TObject);
    procedure Button1Click(Sender: TObject);
  private
    fmodule: string;
    procedure setModule(m: string);
  public
    property module: string read fmodule write setModule;
  end;

var
  frm_file_patcher: tfrm_file_patcher;

implementation

{$R *.lfm}

resourcestring
  rs_file_patcher = 'File Patcher: ';

procedure tfrm_file_patcher.setModule;
begin
  fmodule := m;
  Caption := rs_file_patcher + m;
end;

procedure tfrm_file_patcher.auto_or_manual(Sender: TObject);
begin
  lblFilename.Enabled := rb_manual.Checked;
  filename.Enabled := rb_manual.Checked;
  lbl_base_address.Enabled := rb_manual.Checked;
  edt_base_address.Enabled := rb_manual.Checked;
  lb_modules.Enabled := rb_auto.Checked;
end;

procedure tfrm_file_patcher.Button1Click(Sender: TObject);
begin

end;

end.
