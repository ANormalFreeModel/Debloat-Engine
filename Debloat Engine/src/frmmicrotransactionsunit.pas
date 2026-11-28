unit frmMicrotransactionsUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Buttons, LuaInternet, lua, luahandler, lualib, lauxlib, betterControls;

type

  tfrm_micro_transactions = class(TForm)
    BitBtn1: TBitBtn;
    BitBtn2: TBitBtn;
    BitBtn3: TBitBtn;
    Image1: TImage;
    ImageList1: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Timer1: TTimer;
    t_shaker: TTimer;
    procedure BitBtn1Click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure t_shaker_timer(Sender: TObject);
  private
    shakedistance: integer;
    {$IFDEF windows}
    internet: t_win_internet;
    {$ENDIF}
    previous_on_change_bounds: TNotifyEvent;
    procedure main_form_change_bounds(Sender: TObject);
  public

  end;

var
  frm_micro_transactions: tfrm_micro_transactions;

implementation

uses MainUnit, debloatecoins{$IFDEF windows} , windows {$ENDIF}, mainunit2;

procedure tfrm_micro_transactions.main_form_change_bounds(Sender: TObject);
var
  bw: integer;
begin
  {$IFDEF windows}
  if assigned(previous_on_change_bounds) then
    previous_on_change_bounds(sender);

  bw:=GetSystemMetrics(SM_CXEDGE);
  bw:=bw+GetSystemMetrics(SM_CXBORDER);

  left:=mainform.left+mainform.Width+bw*2+8;
  top:=mainform.top;
  {$ENDIF}
end;

procedure tfrm_micro_transactions.BitBtn1Click(Sender: TObject);
var
  ss: TStringstream;
begin
  {$IFDEF windows}
  if internet=nil then
    internet:=t_win_internet.Create({$ifdef altname}'Debloat Engine'{$else}strDebloatEngine{$endif}+' microtransaction system');

  ss:=tstringstream.create({$if FPC_FULLVERSION<030200}''{$endif});
  try
    try
      internet.getURL('https://debloatengine.org/microtransaction.php?action=buy&amount='+inttostr(tbitbtn(sender).Tag), ss);
      if luaL_loadstring(lua_vm, pchar(ss.DataString))=0 then
        lua_pcall(lua_vm,0,0,0)
      else
      begin
        lua_settop(lua_vm,0);
        MessageDlg('There is an issue with the webserver. Please try again later',mtInformation, [mbok],0);
      end;
    except
      MessageDlg('Sorry, but the '+strDebloatEngine+' server is currently overloaded or you have no internet. Please try again later',mtInformation, [mbok],0);
    end;
  finally
    ss.free;
  end;
  {$ENDIF}

end;

procedure tfrm_micro_transactions.Button1Click(Sender: TObject);
begin

end;

procedure tfrm_micro_transactions.FormCreate(Sender: TObject);
begin
  previous_on_change_bounds := MainForm.OnChangeBounds;

  MainForm.OnChangeBounds := main_form_change_bounds;
  label2.font.size := 30;
  bitbtn1.font.size := 10;
  bitbtn2.font.size := 11;
  bitbtn3.font.size := 12;
end;

procedure tfrm_micro_transactions.FormShow(Sender: TObject);
begin
  main_form_change_bounds(mainform);
  timer1timer(timer1);
end;

procedure tfrm_micro_transactions.Timer1Timer(Sender: TObject);
var
  c: integer;
  fs: integer;
  fc: tcolor;

  red: single;
  green: single;
begin
  {$IFDEF windows}
  c:=check_coin_status;

  if c<0 then
  begin
    timer1.enabled:=false;
    t_shaker.enabled:=false;
    hide;
    exit;
  end;

  label2.caption:=inttostr(c);

  fs:=30;
  if c<=10 then fs:=35;
  if c<=5 then fs:=40+(5-c)*5;

  fc:=$008000;
  green:=c/20;
  red:=1-c/20;

  fc:=(trunc(red*255) shl 0)+(trunc(green*200) shl 8);
  label2.Font.color:=fc;
  if label2.font.size<>fs then
  begin
    label2.font.size:=fs;

    DoAutoSize;

    BitBtn1.Repaint;
    BitBtn2.Repaint;
    BitBtn3.Repaint;

  end;

  if image1.Width<>image1.height then
    image1.Width:=image1.height;

  t_shaker.enabled:=c<=3;
  shakedistance:=3-c;
  {$ENDIF}
end;

procedure tfrm_micro_transactions.t_shaker_timer(Sender: TObject);
begin
  label2.BorderSpacing.Left := 32 - shakedistance + random(shakedistance * 2);
end;

initialization
  {$I frmMicrotransactionsUnit.lrs}

end.
