unit Unit9;

{$MODE Delphi}

interface

uses
  {$ifdef windows}windows, {$endif}LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Buttons, LResources, betterControls;

type
  t_form9 = class(TForm)
    Label1: TLabel;
    Label2: TLabel;
    Memo1: TMemo;
    Button2: TButton;
    Button1: TButton;
    Button3: TButton;
    SpeedButton1: TSpeedButton;
    procedure FormCreate(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure button2_click(Sender: TObject);
    procedure SpeedButton1Click(Sender: TObject);
  private
    procedure relocate;
  public
  end;

type
  t_level4 = record
    a: integer;
    b: integer;
    c: integer;
    d: integer;
    e: integer;
    f: integer;
    health: integer;
  end;

type
  p_level4 = ^t_level4;

type
  t_level3 = record
    p: p_level4;
    a: integer;
    b: integer;
    c: integer;
    d: integer;
    e: integer;
    f: integer;
  end;

type
  p_level3 = ^t_level3;

type
  t_level2 = record
    a: integer;
    b: integer;
    c: integer;
    d: integer;
    e: integer;
    p: p_level3;
    f: integer;
  end;

type
  p_level2 = ^t_level2;

type
  t_level1 = record
    a: integer;
    b: integer;
    c: integer;
    p: p_level2;
    d: integer;
    e: integer;
    f: integer;
  end;

type
  p_level1 = ^t_level1;

var
  Form9: t_form9;

  basepointer: p_level1;

implementation

uses Unit4, Unit10, frmHelpUnit, cetranslator;

resourcestring
  rs_step8_multilevel_pointers_pw = 'Step 8: Multilevel pointers: (PW=%s)';
  rs_unrandomizer_detected = 'Unrandomizer detected';
  rs_you_ve_got_seconds_left_to_change_the_value_to5000 =
    'You''ve got %s seconds left to change the value to 5000';
  rs_try_again9 =
    'Aw, you''ve almost reached the end. But don''t worry, multilevel pointers can be a real pain when dealing with. If you get more experienced '
    + 'someday you can try it again. Are you sure you want to quit?';
  rs_loser = 'BOO';

  rs_tutorial_step8 =
    'This step will explain how to use multi-level pointers.' + #13#10 +
    'In step 6 you had a simple level-1 pointer, with the first address found already being the real base address.'
    +
    #13#10 +
    'This step however is a level-4 pointer. It has a pointer to a pointer to a pointer to a pointer to a pointer to the health.'
    +
    #13#10 + '' + #13#10 +
    'You basicly do the same as in step 6. Find out what accesses the value, look at the instruction and what probably is '
    +
    'the base pointer value, and what is the offset, and already fill that in or write it down. But in this case the address '
    +
    'you''ll find will also be a pointer. You just have to find out the pointer to that pointer exactly the same way as you did '
    +
    'with the value. Find out what accesses that address you found, look at the assembler instruction, note the probable '
    +
    'instruction and offset, and use that.' + #13#10 +
    'And continue till you can''t get any further (usually when the base address is a static address, shown up as green.)'
    +
    #13#10 + '' + #13#10 + 'Click Change Value to let the tutorial access the health.' +
    #13#10 +
    'If you think you''ve found the pointer path click Change Register. The pointers and value will then change and you''ll '
    +
    'have 3 seconds to freeze the address to 5000.' + #13#10 + '' + #13#10 +
    'Extra: This problem can also be solved using an auto assembler script, or using the pointer scanner.'
    +
    #13#10 +
    'Extra2: In some situations it is recommended to change CE''s Codefinder settings to Access violations when '
    +
    #13#10 +
    'encountering instructions like mov eax,[eax] since debug registers show it AFTER it was changed, making it hard to '
    +
    'find out the value of the pointer.' + #13#10 + '' + #13#10 +
    '' + #13#10 + '' + #13#10 + '' + #13#10 + '' + #13#10 +
    'Extra3: If you''re still reading. You might notice that when looking at the assembler instructions that the pointer is '
    +
    'being read and filled out in the same codeblock (same routine, if you know assembler, look up till the start of the '
    +
    'routine). This doesn''t always happen, but can be really useful in finding a ' +
    'pointer when debugging is troublesome.';

procedure t_form9.relocate;
begin

  if (basepointer <> nil) then
  begin
    FillChar(basepointer.p.p.p^, sizeof(t_level4), 0);
    FillChar(basepointer.p.p^, sizeof(t_level3), 0);
    freemem(basepointer.p.p);
    FillChar(basepointer.p^, sizeof(t_level2), 0);
    freemem(basepointer.p);
    FillChar(basepointer^, sizeof(t_level1), 0);

  end;

  getmem(basepointer, sizeof(t_level1) + random(128));
  basepointer.a := random(99999);
  basepointer.b := random(99999);
  basepointer.c := random(99999);
  basepointer.d := random(99999);
  basepointer.e := random(99999);
  basepointer.f := random(99999);

  getmem(basepointer.p, sizeof(t_level2) + random(128));
  basepointer.p.a := random(99999);
  basepointer.p.b := random(99999);
  basepointer.p.c := random(99999);
  basepointer.p.d := random(99999);
  basepointer.p.e := random(99999);
  basepointer.p.f := random(99999);

  getmem(basepointer.p.p, sizeof(t_level3) + random(128));
  basepointer.p.p.a := random(99999);
  basepointer.p.p.b := random(99999);
  basepointer.p.p.c := random(99999);
  basepointer.p.p.d := random(99999);
  basepointer.p.p.e := random(99999);
  basepointer.p.p.f := random(99999);

  getmem(basepointer.p.p.p, sizeof(t_level4) + random(128));
  basepointer.p.p.p.a := random(99999);
  basepointer.p.p.p.b := random(99999);
  basepointer.p.p.p.c := random(99999);
  basepointer.p.p.p.d := random(99999);
  basepointer.p.p.p.e := random(99999);
  basepointer.p.p.p.f := random(99999);

end;

procedure t_form9.FormCreate(Sender: TObject);
begin
  relocate;
  basepointer.p.p.p.health := random(4000);
  label1.Caption := IntToStr(basepointer.p.p.p.health);

  Caption := altnamer(Caption);
  memo1.Lines.Text := altnamer(rs_tutorial_step8);
  memo1.Lines.Insert(0, Format(rs_step8_multilevel_pointers_pw, [IntToStr(525) + IntToStr(927)]));
  memo1.SelStart := 0;
  font.size := 12;
  frmHelp.attach(self, '8');
end;

procedure t_form9.Button1Click(Sender: TObject);
var
  h: ^integer;
  i: integer;
  a: p_level1;
  b: p_level2;
  c: p_level3;
  d: p_level4;
begin
  a := basepointer;
  if (a.a = a.b) and (a.b = a.c) and (a.c = a.d) and (a.d = a.e) and (a.e = a.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  if a.p = nil then exit;
  b := a.p;
  if (b.a = b.b) and (b.b = b.c) and (b.c = b.d) and (b.d = b.e) and (b.e = b.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  if b.p = nil then exit;
  c := b.p;
  if (c.a = c.b) and (c.b = c.c) and (c.c = c.d) and (c.d = c.e) and (c.e = c.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  if c.p = nil then exit;
  d := c.p;
  if (d.a = d.b) and (d.b = d.c) and (d.c = d.d) and (d.d = d.e) and (d.e = d.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  d.health := random(4000);
  label1.Caption := IntToStr(d.health);
end;

procedure t_form9.Button3Click(Sender: TObject);
var
  j: integer;
  k: integer;
  i: integer;
  a: p_level1;
  b: p_level2;
  c: p_level3;
  d: p_level4;
begin
  relocate;

  a := basepointer;
  if (a.a = a.b) and (a.b = a.c) and (a.c = a.d) and (a.d = a.e) and (a.e = a.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  if a.p = nil then exit;
  b := a.p;
  if (b.a = b.b) and (b.b = b.c) and (b.c = b.d) and (b.d = b.e) and (b.e = b.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  if b.p = nil then exit;
  c := b.p;
  if (c.a = c.b) and (c.b = c.c) and (c.c = c.d) and (c.d = c.e) and (c.e = c.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  if c.p = nil then exit;
  d := c.p;
  if (d.a = d.b) and (d.b = d.c) and (d.c = d.d) and (d.d = d.e) and (d.e = d.f) then
  begin
    ShowMessage(rs_unrandomizer_detected);
    exit;
  end;

  d.health := random(4000);
  label1.Caption := IntToStr(d.health);
  label1.Repaint;

  k := 3;
  label2.Caption := IntToStr(k);
  label2.Visible := True;

  button1.Anchors := [akLeft];
  label2.anchors := [akLeft];

  button3.Visible := False;

  while k > 0 do
  begin
    label2.Caption := Format(rs_you_ve_got_seconds_left_to_change_the_value_to5000, [IntToStr(k)]);
    label2.Repaint;
    sleep(1000);
    Dec(k);
  end;

  label2.Visible := False;

  button3.Visible := True;
  button1.Anchors := [akLeft, akBottom];
  label2.anchors := [akLeft, akBottom];

  if d.health = 5000 then button2.Enabled := True;

  {$O+}
  j := 0;
  {$O-}

end;

procedure t_form9.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  application.Terminate;
end;

procedure t_form9.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  canclose := MessageDlg(rs_try_again9, mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure t_form9.button2_click(Sender: TObject);
begin

  hide;

  form10 := t_form10.Create(self);
  form10.left := left;
  form10.top := top;
  form10.Width := Width;
  form10.Height := Height;
  form10.Show;

end;

procedure t_form9.SpeedButton1Click(Sender: TObject);
begin
  ShowMessage(rs_loser);
  button2.Click;
end;

initialization
  {$i Unit9.lrs}
  {$i Unit9.lrs}

end.
