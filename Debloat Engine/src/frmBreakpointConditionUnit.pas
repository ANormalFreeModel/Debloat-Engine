unit frmBreakpointConditionUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ComCtrls, betterControls;

type

  tfrm_breakpoint_condition = class(TForm)
    Button1: TButton;
    Button2: TButton;
    edt_easy: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    m_complex: TMemo;
    PageControl1: TPageControl;
    rb_easy: TRadioButton;
    rb_complex: TRadioButton;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure rb_easy_change(Sender: TObject);

  private
    loaded_form_position: boolean;
  public
  end;

implementation

uses CEFuncProc, Math;

procedure tfrm_breakpoint_condition.FormCreate(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to pagecontrol1.PageCount - 1 do
    pagecontrol1.Pages[i].TabVisible := False;

  loaded_form_position := load_form_position(self);
end;

procedure tfrm_breakpoint_condition.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_breakpoint_condition.FormShow(Sender: TObject);
var
  minh: integer;
  minw: integer;
begin
  if not loaded_form_position then
  begin
    autosize := False;

    minh := canvas.TextHeight(label1.Caption) * 15;
    minw := canvas.TextWidth(label1.Caption + '          ');

    if clientwidth < minw then
      clientwidth := minw;

    if clientheight < minh then
      clientheight := minh;
  end;
end;

procedure tfrm_breakpoint_condition.rb_easy_change(Sender: TObject);
begin
  if rb_easy.Checked then
    pagecontrol1.ActivePageIndex := 0
  else
    pagecontrol1.ActivePageIndex := 1;

end;

initialization
  {$I frmBreakpointConditionUnit.lrs}

end.
