unit frmWatchListAddEntryUnit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, betterControls;

type

  tfrm_watch_list_add_entry = class(TForm)
    btnOK: TButton;
    btnCancel: TButton;
    edt_expression: TEdit;
    Panel1: TPanel;
    rg_type: TRadioGroup;
    procedure FormShow(Sender: TObject);
  private
  public
  end;

var
  frm_watch_list_add_entry: tfrm_watch_list_add_entry;

implementation

{$R *.lfm}

procedure tfrm_watch_list_add_entry.FormShow(Sender: TObject);
begin
  edt_expression.SetFocus;
end;

end.
