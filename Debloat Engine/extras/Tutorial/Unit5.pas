unit Unit5;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, ComCtrls, Math, Buttons, LResources, betterControls;

type
  t_form5 = class(TForm)
    Memo1: TMemo;
    Button2: TButton;
    Button1: TButton;
    Label1: TLabel;
    Label2: TLabel;
    Timer1: TTimer;
    Label3: TLabel;
    Label4: TLabel;
    Button3: TButton;
    Label5: TLabel;
    Label6: TLabel;
    SpeedButton1: TSpeedButton;
    procedure button2_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure SpeedButton1Click(Sender: TObject);
  private
    health: single;
    ammo: double;
  public
  end;

var
  Form5: t_form5;

implementation

uses Unit4, Unit6, frmHelpUnit, cetranslator;

resourcestring
  rs_step4_floating_points_pw = 'Step 4: Floating points (PW=';
  rs_out_of_ammo = 'Out of ammo!%sPress ok to stock up on some ammo';
  rs_dead = 'I think you''re dead!%sPress ok to become a brain eating zombie';
  rs_confirm_close5 =
    'Come on. This step is simple. For health do a float scan, and for ammo a double type. (don''t forget to disable fastscan for double in '
    + 'this case) Just ignore the fact that it looks different because it has a "." in the value. You sure you want to quit?';
  rs_loser = 'BOO';

  rs_tutorial_step4 =
    'In the previous tutorial we used bytes to scan, but some games store information in so called ''floating point'' notations. '
    +
    #13#10 + '(probably to prevent simple memory scanners from finding it the easy way)' + #13#10 +
    'a floating point is a value with some digits behind the point. (like 5.12 or 11321.1)' + #13#10 +
    '' + #13#10 +
    'Below you see your health and ammo. Both are stored as Floating point notations, but health is stored as a float and '
    +
    'ammo is stored as a double.' + #13#10 +
    'Click on hit me to lose some health, and on shoot to decrease your ammo with 0.5' + #13#10 +
    ' ' + #13#10 + 'You have to set BOTH values to 5000 or higher to proceed.' + #13#10 +
    '' + #13#10 +
    'Exact value scan will work fine here, but you may want to experiment with other types too.' +
    #13#10 + '' + #13#10 + '' + #13#10 + '' + #13#10 + '' + #13#10 + '' + #13#10 +
    '' + #13#10 + '' + #13#10 + '' + #13#10 + '' + #13#10 + '' + #13#10 +
    '' + #13#10 + '' + #13#10 + '' + #13#10 + '' + #13#10 +
    'Hint: It is recommended to disable "Fast Scan" for type double';

procedure t_form5.button2_click(Sender: TObject);
begin
  hide;
  form6 := t_form6.Create(self);
  form6.Width := Width;
  form6.Height := Height;
  form6.left := left;
  form6.top := top;
  form6.Show;
end;

procedure t_form5.FormCreate(Sender: TObject);
begin
  health := 100.0;
  ammo := 100.0;
  Caption := altnamer(Caption);
  memo1.Lines.Text := altnamer(rs_tutorial_step4);
  memo1.Lines.Insert(0, rs_step4_floating_points_pw + IntToStr(890124) + ')');
  memo1.SelStart := 0;
  font.size := 12;
  frmHelp.attach(self, '4');
end;

procedure t_form5.Button1Click(Sender: TObject);
var
  temp: double;
  i: integer;
begin
  i := 1 + random(10);
  if i = 0 then i := 1;
  temp := 0.5;
  ammo := ammo - temp;
  label1.Caption := FloatToStrF(ammo, ffGeneral, 4, 4);
  application.ProcessMessages;

  if ammo <= 0 then
  begin
    ShowMessage(Format(rs_out_of_ammo, [#13#10]));
    ammo := 100;
    label1.Caption := FloatToStrF(ammo, ffGeneral, 4, 4);
  end;
end;

procedure t_form5.Timer1Timer(Sender: TObject);
begin
  if (health >= 5000) and (ammo >= 5000) then
  begin
    button2.Enabled := True;
    timer1.Enabled := False;
  end;
end;

procedure t_form5.Button3Click(Sender: TObject);
var
  temp: single;
  i, j: integer;
begin
  i := 1 + random(10);
  if i = 0 then i := 1;
  temp := random(4) + (1 + random(10) / i);
  health := health - temp;

  label4.Caption := FloatToStrF(health, ffGeneral, 4, 4);
  if health <= 0 then
  begin
    ShowMessage(Format(rs_dead, [#13#10]));
    health := 4000;
    label4.Caption := FloatToStrF(health, ffGeneral, 4, 4);
  end;
end;

procedure t_form5.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  application.Terminate;
end;

procedure t_form5.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  canclose := MessageDlg(rs_confirm_close5, mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure t_form5.SpeedButton1Click(Sender: TObject);
begin
  ShowMessage(rs_loser);
  button2.Click;
end;

initialization
  {$i Unit5.lrs}
  {$i Unit5.lrs}

end.
