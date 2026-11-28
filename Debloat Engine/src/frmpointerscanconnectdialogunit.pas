unit frmPointerscanConnectDialogUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Sockets, resolve, CEFuncProc;

type

  tfrm_pointerscan_connect_dialog = class(TForm)
    btnCancel: TButton;
    btnOk: TButton;
    cb_priority: TComboBox;
    cb_use_loaded_pointermap: TCheckBox;
    edt_host: TEdit;
    edtPort: TEdit;
    edt_thread_count: TEdit;
    lbl_priority: TLabel;
    lbl_nr_of_thread: TLabel;
    lblHost: TLabel;
    lblPort: TLabel;
    od_load_pointermap: TOpenDialog;
    Panel1: TPanel;
    procedure btnOkClick(Sender: TObject);
    procedure cb_use_loaded_pointermap_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
  public
    host: THostAddr;
    port: uint16;
    threadcount: integer;
    scannerpriority: TThreadPriority;
  end;

resourcestring
  rs_host_could_not_be_resolved = 'host: %s could not be resolved';
  rs_use_loaded_pointermap = 'Use loaded pointermap:';

var
  frm_pointerscan_connect_dialog: tfrm_pointerscan_connect_dialog;

implementation

{$R *.lfm}

procedure tfrm_pointerscan_connect_dialog.btnOkClick(Sender: TObject);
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
        raise Exception.Create(Format(rs_host_could_not_be_resolved, [edt_host.Text]));
    end;

  finally
    hr.Free;
  end;

  port := StrToInt(edtport.Text);

  threadcount := StrToInt(edt_thread_count.Text);
  case cb_priority.ItemIndex of
    0: scannerpriority := tpIdle;
    1: scannerpriority := tpLowest;
    2: scannerpriority := tpLower;
    3: scannerpriority := tpNormal;
    4: scannerpriority := tpHigher;
    5: scannerpriority := tpHighest;
    6: scannerpriority := tpTimeCritical;
  end;

  modalresult := mrOk;
end;

procedure tfrm_pointerscan_connect_dialog.cb_use_loaded_pointermap_change(Sender: TObject);
begin
  if cb_use_loaded_pointermap.Checked and od_load_pointermap.Execute then
    cb_use_loaded_pointermap.Caption :=
      rs_use_loaded_pointermap + ExtractFileName(od_load_pointermap.FileName)
  else
    cb_use_loaded_pointermap.Checked := False;

end;

procedure tfrm_pointerscan_connect_dialog.FormCreate(Sender: TObject);
var
  cpucount: integer;
begin

end;

end.
