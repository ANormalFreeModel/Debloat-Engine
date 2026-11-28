unit PasteTableentryFRM;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, ExtCtrls, betterControls;

type

  tfrm_paste_tableentry = class(TForm)
    Button1: TButton;
    Button2: TButton;
    cb_children_as_well: TCheckBox;
    edt_pointer_last_offset: TEdit;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    edt_find: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    edt_replace: TEdit;
    Label3: TLabel;
    edt_offset: TEdit;
    Label4: TLabel;
    Panel1: TPanel;
    procedure FormShow(Sender: TObject);
  private
  public
  end;

var
  frm_paste_tableentry: tfrm_paste_tableentry;

implementation

procedure tfrm_paste_tableentry.FormShow(Sender: TObject);
begin
  Constraints.MinHeight := Height;
  Constraints.MaxHeight := Height;

  edt_find.constraints.MinWidth := Label1.Width * 2;
  edt_replace.constraints.MinWidth := edt_find.constraints.MinWidth;
  edt_offset.Constraints.MinWidth := edt_find.constraints.MinWidth;
  edt_pointer_last_offset.Constraints.MinWidth := edt_find.constraints.MinWidth;
  ;
end;

initialization
  {$i PasteTableentryFRM.lrs}

end.
