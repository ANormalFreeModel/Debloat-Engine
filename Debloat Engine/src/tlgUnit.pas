unit tlgUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, betterControls;

type
  Ttlg = class(TForm)
    Image1: TImage;
    Label1: TLabel;
    Timer1: TTimer;
    Label2: TLabel;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Timer1Timer(Sender: TObject);
    procedure image1_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
  private
  public
    score: integer;
  end;

var
  tlg: Ttlg;

implementation

resourcestring
  rs_you_win =
    'OMG, You must have cheated or don''t have a life. (Although some people claim that thats the same)';

procedure Ttlg.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure Ttlg.Timer1Timer(Sender: TObject);
begin
  image1.Left := random(Width - image1.Width);
  image1.Top := random(Height - image1.Height);
  if not image1.Visible then image1.Visible := True;
end;

procedure Ttlg.image1_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  Inc(score);
  label2.Caption := IntToStr(score);

  image1.Left := random(Width - image1.Width);
  image1.Top := random(Height - image1.Height);
  timer1.Enabled := False;
  timer1.Interval := timer1.Interval - 100;

  if timer1.Interval <= 0 then ShowMessage(rs_you_win);
  timer1.Enabled := True;
end;

initialization
  {$i tlgUnit.lrs}

end.
