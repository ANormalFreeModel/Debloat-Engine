unit frmManualStacktraceConfigUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, betterControls;

type

  tfrm_manual_stacktrace_config = class(TForm)
    btnCancel: TButton;
    btnOK: TButton;
    cb_use_shadow: TCheckBox;
    edt_eip: TEdit;
    edt_esp: TEdit;
    edt_ebp: TEdit;
    edt_shadow_orig: TEdit;
    edt_shadow_new: TEdit;
    edt_shadow_size: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    lbl_ebp: TLabel;
    lbl_esp: TLabel;
    lbl_eip: TLabel;
    Panel1: TPanel;
    procedure btnOKClick(Sender: TObject);
  private
  public
    eip: ptruint;
    esp: ptruint;
    ebp: ptruint;
    use_shadow: boolean;
    shadow_orig: ptruint;
    shadow_new: ptruint;
    shadowsize: integer;
  end;

implementation

{$R *.lfm}

uses symbolhandler;

procedure tfrm_manual_stacktrace_config.btnOKClick(Sender: TObject);
begin
  eip := symhandler.get_address_from_name(edt_eip.Text);
  esp := symhandler.get_address_from_name(edt_esp.Text);
  ebp := symhandler.get_address_from_name(edt_ebp.Text);
  use_shadow := cb_use_shadow.Checked;
  shadow_orig := symhandler.get_address_from_name(edt_shadow_orig.Text);
  shadow_new := symhandler.get_address_from_name(edt_shadow_new.Text);
  shadowsize := StrToInt(edt_shadow_size.Text);

  modalresult := mrOk;
end;

end.
