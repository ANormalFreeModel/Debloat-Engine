unit frmDriverLoadedUnit;

{$mode delphi}

interface

uses
  {$ifdef windows}windows,{$endif} LCLIntf, Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, betterControls;

type

  tfrm_driver_loaded = class(TForm)
    Label1: TLabel;
    Timer1: TTimer;
    Timer2: TTimer;
    procedure FormShow(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure timer2_timer(Sender: TObject);
  private

  public
  end;

procedure ShowDriverLoaded;

implementation

{$R *.lfm}

uses mainunit, pluginexports;

procedure ShowDriverLoaded;
var
  frm_driver_loaded: tfrm_driver_loaded;
  s, s2, t: string;
  i: integer;

  a, b: array [0..1] of boolean;
begin

  {$IFDEF windows}
  s:='';
  s2:='';
  for i:=1 to 5+random(5) do
  begin
    s:=s+chr(31+random(96));
    s2:=s2+chr(31+random(96));
  end;

  a[0]:=true;
  a[1]:=false;
  for i:=0 to random(10) do
  begin
    a[0]:=not a[0];
    a[1]:=not a[1];
    t:=s;
    s:=s2;
    s2:=t;
  end;

  frm_driver_loaded:=tfrm_driver_loaded.Create(nil);
  if a[0] then frm_driver_loaded.caption:=s else frm_driver_loaded.caption:=s2;

  frm_driver_loaded.show;

  b[0]:=false;
  b[1]:=false;
  while (not b[0]) and (not b[1]) do
  begin
    application.ProcessMessages;
    b[0]:=IsWindowVisible(FindWindow('Window',pchar(s)));
    b[1]:=IsWindowVisible(FindWindow('Window',pchar(s2)));
  end;

  if (a[0]<>b[0]) or (a[1]<>b[1]) or (a[0]=a[1]) or (b[0]=b[1]) then
  begin
    TerminateProcess(GetCurrentProcess,0);
    ExitProcess(0);
    MainForm.free;
    application.Terminate;
    while true do;
  end;

  frm_driver_loaded.timer1.Enabled:=true;
  {$ENDIF}

end;

procedure tfrm_driver_loaded.Timer1Timer(Sender: TObject);
var
  s: integer;
begin
  {$IFDEF windows}
  s:=AlphaBlendValue-2;
  AlphaBlendValue:=s;
  if s<=0 then
    close;
  {$ENDIF}
end;

procedure tfrm_driver_loaded.FormShow(Sender: TObject);
begin
  top := 0;
  left := 0;
end;

procedure tfrm_driver_loaded.timer2_timer(Sender: TObject);
begin
  color := random($ffffff);
end;

end.
