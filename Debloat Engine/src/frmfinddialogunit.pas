unit frmFindDialogUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, betterControls;

type

  t_find_direction = (fd_up, fd_down);

  tfrm_find_dialog = class(TForm)
    btn_find: TButton;
    Button1: TButton;
    cb_case_sensitive: TCheckBox;
    edtText: TEdit;
    gb_direction: TGroupBox;
    Label1: TLabel;
    lblDescription: TLabel;
    rb_direction_up: TRadioButton;
    rb_direction_down: TRadioButton;
  private
    function getFindText: string;
    procedure setFindText(s: string);
    function getDirection: t_find_direction;
    procedure setDirection(d: t_find_direction);
    function getCaseSensitive: boolean;
    procedure setCaseSensitive(s: boolean);

    function get_show_direction: boolean;
    procedure set_show_direction(s: boolean);
    function get_show_case_sensitive: boolean;
    procedure set_show_case_sensitive(s: boolean);

    function getDescription: string;
    procedure setDescription(s: string);
  public
    function Execute: boolean;
    property FindText: string read getFindText write setFindText;
    property Description: string read getDescription write setDescription;
    property Direction: t_find_direction read getDirection write setDirection;
    property CaseSensitive: boolean read getCaseSensitive write setCaseSensitive;
    property show_direction: boolean read get_show_direction write set_show_direction;
    property show_case_sensitive: boolean read get_show_case_sensitive
      write set_show_case_sensitive;
  end;

implementation

{$R *.lfm}

function tfrm_find_dialog.getDescription: string;
begin
  Result := lblDescription.Caption;
end;

procedure tfrm_find_dialog.setDescription(s: string);
begin
  lblDescription.Caption := s;
end;

function tfrm_find_dialog.get_show_direction: boolean;
begin
  Result := gb_direction.Visible;
end;

procedure tfrm_find_dialog.set_show_direction(s: boolean);
begin
  gb_direction.Visible := s;
end;

function tfrm_find_dialog.get_show_case_sensitive: boolean;
begin
  Result := cb_case_sensitive.Visible;
end;

procedure tfrm_find_dialog.set_show_case_sensitive(s: boolean);
begin
  cb_case_sensitive.Visible := s;
end;

function tfrm_find_dialog.getCaseSensitive: boolean;
begin
  Result := cb_case_sensitive.Checked;
end;

procedure tfrm_find_dialog.setCaseSensitive(s: boolean);
begin
  cb_case_sensitive.Checked := s;
end;

function tfrm_find_dialog.getDirection: t_find_direction;
begin
  if rb_direction_up.Checked then
    Result := fd_up
  else
    Result := fd_down;
end;

procedure tfrm_find_dialog.setDirection(d: t_find_direction);
begin
  if d = fd_down then
    rb_direction_down.Checked := True
  else
    rb_direction_up.Checked := True;
end;

function tfrm_find_dialog.getFindText: string;
begin
  Result := edtText.Text;
end;

procedure tfrm_find_dialog.setFindText(s: string);
begin
  edtText.Text := s;
end;

function tfrm_find_dialog.Execute: boolean;
begin
  Result := showmodal = mrOk;
end;

end.
