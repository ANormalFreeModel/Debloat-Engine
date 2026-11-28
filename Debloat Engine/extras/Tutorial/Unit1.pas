unit Unit1;

{$MODE Delphi}

interface

uses
  {$ifdef windows}windows, {$endif}LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, betterControls;

type

  TForm1 = class(TForm)
    Memo1: TMemo;
    Button1: TButton;
    Timer1: TTimer;
    edt_password: TEdit;
    Label1: TLabel;
    btnOK: TButton;
    procedure Button1Click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure edt_password_key_press(Sender: TObject; var Key: char);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
  private
  public
  end;

var
  Form1: TForm1;

implementation

uses Unit2, Unit3, Unit4, Unit5, Unit6, Unit7, Unit8, Unit9, Unit10, cetranslator, frmHelpUnit;

resourcestring
  rs_first_step_too_hard_better_give_up_now =
    'First step too hard? Go to forum.debloatengine.org, then click on "Tutorials" for helpful guides!';

  rs_tutorial1 = 'Welcome to the Debloat Engine Tutorial (v3.6)' + #13#10 +
    '' + #13#10 +
    'This tutorial will teach you the basics of cheating in video games. It will also show you foundational aspects of using Debloat Engine (or CE for short). Follow the steps below to get started.' + #13#10 + '' + #13#10 + '1: Open Debloat Engine if it currently isn''t running.' + #13#10 + '2: Click on the "Open Process" icon (it''s the top-left icon with the computer on it, below "File".).' + #13#10 + '3: With the Process List window now open, look for this tutorial''s process in the list. It will look something like "00001F98-Tutorial-x86_64.exe" or "0000047C-Tutorial-i386.exe". (The first 8 numbers/letters will probably be different.)' + #13#10 + '4: Once you''ve found the process, click on it to select it, then click the "Open" button. (Don''t worry about all the other buttons right now. You can learn about them later if you''re interested.)' + #13#10 + '' + #13#10 + 'Congratulations! If you did everything correctly, the process window should be gone with Debloat Engine now attached to the tutorial (you will see the process name towards the top-center of CE).' + #13#10 + '' + #13#10 + 'Click the "Next" button below to continue, or fill in the password and click the "OK" button to proceed to that step.)' + #13#10 + '' + #13#10 + 'If you''re having problems, simply head over to forum.debloatengine.org, then click on "Tutorials" to view beginner-friendly guides!';

procedure TForm1.Button1Click(Sender: TObject);
begin

  self.hide;

  form2 := Tform2.Create(self);
  form2.Width := Width;
  form2.Height := Height;
  form2.left := left;
  form2.top := top;
  form2.Show;

end;

procedure TForm1.FormShow(Sender: TObject);
var
  tw: integer;
  th: integer;
begin
  tw := canvas.TextWidth('XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX');
  th := canvas.TextHeight('ajFgWX');

  if Width < tw then
    Width := tw;

  if memo1.Height < th * 10 then
    Height := Height + (th * 10 - memo1.Height);

end;

procedure TForm1.Timer1Timer(Sender: TObject);
begin

end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  Forms.Application.ShowButtonGlyphs := sbgNever;
  randomize;

  Caption := altnamer(Caption);
  memo1.Lines.Text := altnamer(rs_tutorial1);

  font.size := 12;

end;

procedure TForm1.btnOKClick(Sender: TObject);
var
  x: string;
begin

  if length(edt_password.Text) = 6 then
  begin
    x := uppercase(edt_password.Text);

    if (edt_password.Text[1] = '0') and (edt_password.Text[2] = '9') and
      (edt_password.Text[3] = '0') and (edt_password.Text[4] = '4') and (edt_password.Text[5] = '5') and
      (edt_password.Text[6] = '3') then
    begin

      hide;
      form2 := tform2.Create(self);
      form2.Width := Width;
      form2.Height := Height;
      form2.left := left;
      form2.top := top;
      form2.Show;
    end;

    if (edt_password.Text[1] = '4') and (edt_password.Text[2] = '1') and
      (edt_password.Text[3] = '9') and (edt_password.Text[4] = '4') and (edt_password.Text[5] = '8') and
      (edt_password.Text[6] = '2') then
    begin

      hide;
      form3 := t_form3.Create(self);
      form3.Width := Width;
      form3.Height := Height;
      form3.left := left;
      form3.top := top;
      form3.Show;
    end;

    if (edt_password.Text[1] = '8') and (edt_password.Text[2] = '9') and
      (edt_password.Text[3] = '0') and (edt_password.Text[4] = '1') and (edt_password.Text[5] = '2') and
      (edt_password.Text[6] = '4') then
    begin

      hide;
      form5 := t_form5.Create(self);
      form5.Width := Width;
      form5.Height := Height;
      form5.left := left;
      form5.top := top;
      form5.Show;
    end;

    if (edt_password.Text[1] = '8') and (edt_password.Text[2] = '8') and
      (edt_password.Text[3] = '8') and (edt_password.Text[4] = '8') and (edt_password.Text[5] = '9') and
      (edt_password.Text[6] = '9') then
    begin

      hide;
      form6 := t_form6.Create(self);
      form6.Width := Width;
      form6.Height := Height;
      form6.left := left;
      form6.top := top;
      form6.Show;
    end;

    if (edt_password.Text[1] = '0') and (edt_password.Text[2] = '9') and
      (edt_password.Text[3] = '8') and (edt_password.Text[4] = '7') and (edt_password.Text[5] = '1') and
      (edt_password.Text[6] = '2') then
    begin

      hide;
      form7 := t_form7.Create(self);
      form7.Width := Width;
      form7.Height := Height;
      form7.left := left;
      form7.top := top;
      form7.Show;
    end;

    if (edt_password.Text[1] = '0') and (edt_password.Text[2] = '1') and
      (edt_password.Text[3] = '3') and (edt_password.Text[4] = '3') and (edt_password.Text[5] = '7') and
      (edt_password.Text[6] = '0') then
    begin

      hide;
      form8 := t_form8.Create(self);
      form8.Width := Width;
      form8.Height := Height;
      form8.left := left;
      form8.top := top;
      form8.Show;
    end;

    if (edt_password.Text[1] = '5') and (edt_password.Text[2] = '2') and
      (edt_password.Text[3] = '5') and (edt_password.Text[4] = '9') and (edt_password.Text[5] = '2') and
      (edt_password.Text[6] = '7') then
    begin

      hide;
      form9 := t_form9.Create(self);
      form9.Width := Width;
      form9.Height := Height;
      form9.left := left;
      form9.top := top;
      form9.Show;
    end;

  end;

  if length(edt_password.Text) = 8 then
    if (edt_password.Text[1] = '3') and (edt_password.Text[2] = '1') and
      (edt_password.Text[3] = '3') and (edt_password.Text[4] = '3') and (edt_password.Text[5] = '7') and
      (edt_password.Text[6] = '1') and (edt_password.Text[7] = '5') and (edt_password.Text[8] = '7') then
    begin

      hide;
      form10 := t_form10.Create(self);
      form10.Width := Width;
      form10.Height := Height;
      form10.left := left;
      form10.top := top;
      form10.Show;
    end;

end;

procedure TForm1.edt_password_key_press(Sender: TObject; var Key: char);
begin
  if key = chr(13) then btnOK.click;
end;

procedure TForm1.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  canclose := MessageDlg(rs_first_step_too_hard_better_give_up_now, mtConfirmation,
    [mbYes, mbNo], 0) = mrYes;
end;

initialization
  {$i Unit1.lrs}
  {$i Unit1.lrs}

end.
