unit frmOpenFileAsProcessDialogUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, betterControls;

type

  tfrm_open_file_as_process_dialog = class(TForm)
    mbOK: TButton;
    mk_cancel: TButton;
    edt_base_address: TEdit;
    Label1: TLabel;
    Panel1: TPanel;
    rb32: TRadioButton;
    rb64: TRadioButton;
    procedure mb_ok_click(Sender: TObject);
  private
  public
    startaddress: ptruint;
  end;

var
  frm_open_file_as_process_dialog: tfrm_open_file_as_process_dialog;

implementation

{$R *.lfm}

procedure tfrm_open_file_as_process_dialog.mb_ok_click(Sender: TObject);
begin
  startaddress := StrToInt64('$' + edt_base_address.Text);
  modalresult := mrOk;
end;

end.
