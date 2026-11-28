unit frmpointerrescanconnectdialogunit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, resolve, Sockets, betterControls;

type

  tfrm_pointerrescan_connect_dialog = class(TForm)
    btnCancel: TButton;
    btnOK: TButton;
    edt_host: TEdit;
    edtPort: TEdit;
    lblHost: TLabel;
    lblPort: TLabel;
    Panel1: TPanel;
    procedure btnOKClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
  public
    host: THostAddr;
    port: integer;
  end;

var
  frm_pointerrescan_connect_dialog: tfrm_pointerrescan_connect_dialog;

implementation

{$R *.lfm}

resourcestring
  rs_host = 'host:';
  rs_could_not_be_resolved = ' could not be resolved';

procedure tfrm_pointerrescan_connect_dialog.btnOKClick(Sender: TObject);
var
  hr: THostResolver;
begin
  hr := THostResolver.Create(nil);
  try

    host := StrToNetAddr(edt_host.Text);

    if host.s_bytes[4] = 0 then
    begin
      if hr.NameLookup(edt_host.Text) then
        host := hr.NetHostAddress
      else
        raise Exception.Create(rs_host + edt_host.Text + rs_could_not_be_resolved);
    end;

  finally
    hr.Free;
  end;

  port := StrToInt(edtport.Text);

  modalresult := mrOk;
end;

procedure tfrm_pointerrescan_connect_dialog.FormCreate(Sender: TObject);
begin

end;

end.
