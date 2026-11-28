unit cesupport;

{$mode delphi}

interface

uses
  {$ifdef windows}
  windows, activex, comobj,
  {$endif}
  lclintf, Classes, SysUtils, Forms, Controls, LMessages,
  ExtCtrls, Graphics, FileUtil, LazFileUtils, Dialogs, Math;

type
  tad_window = class(TCustomForm)
  private
    browserisvalid, browserisvalid2: boolean;
    browser: olevariant;

    attached_form: TCustomForm;
    attachedwindowproc: TWndMethod;
    attachside: TAnchorKind;

    seconds_since_last_show_ad: integer;
    show_ad_timer: TTimer;
    counter: integer;
    userurl: string;
    userpercentage: integer;

    procedure check_ad_timer(Sender: TObject);
    function getoptionalstring: string;
    function getBase: string;
    procedure hook(var TheMessage: TLMessage);
  public
    optional: string;
    procedure handle_move;
    procedure attach_to_form(form: TCustomForm);
    procedure set_can_close(state: boolean);
    procedure setPosition(side: TAnchorKind);
    procedure setUserUrl(url: string);
    procedure set_user_percentage(percentage: integer);
    procedure load_ad;
    procedure load_ad_now;
    constructor Create2(AOwner: TComponent; canclose: boolean);
    destructor Destroy; override;
  end;

var
  adwindow: tad_window;

implementation

procedure tad_window.setUserUrl(url: string);
begin
  userurl := url;
end;

procedure tad_window.set_user_percentage(percentage: integer);
begin
  userpercentage := min(85, percentage);
end;

procedure tad_window.check_ad_timer(Sender: TObject);
begin
  Inc(seconds_since_last_show_ad);

  load_ad;

end;

procedure tad_window.handle_move;
var
  m: TLMMove;
  wr: trect;
  ar: trect;
begin
  LCLIntf.GetWindowRect(attached_form.handle, wr);
  LCLIntf.GetWindowRect(handle, ar);

  case attachside of
    akBottom:
    begin
      top := wr.Bottom + 2;
      left := wr.left + ((wr.right - wr.left) div 2) - ((ar.right - ar.left) div 2);
    end;

    akTop:
    begin
      top := wr.top - (ar.bottom - ar.Top) - 2;
      left := wr.left + ((wr.right - wr.left) div 2) - ((ar.right - ar.left) div 2);
    end;

    akLeft:
    begin
      left := attached_form.left - (ar.Right - ar.left) - 2;
      top := wr.Top + ((wr.Bottom - wr.top) div 2) - ((ar.bottom - ar.top) div 2);
    end;

    akRight:
    begin
      left := wr.right + 2;
      top := wr.Top + ((wr.Bottom - wr.top) div 2) - ((ar.bottom - ar.top) div 2);
    end;

  end;
end;

procedure tad_window.hook(var TheMessage: TLMessage);
begin
  case TheMessage.msg of
    LM_MOVE: handle_move;
    LM_SIZE: handle_move;
    LM_CLOSEQUERY: hide;
    LM_DESTROY:
    begin
      attached_form.WindowProc := attachedwindowproc;
      attached_form := nil;
    end;
  end;

  attachedwindowproc(TheMessage);
end;

procedure tad_window.setPosition(side: TAnchorKind);
begin
  attachside := side;
  handle_move;
end;

procedure tad_window.attach_to_form(form: TCustomForm);
var
  updatemessage: TLMMove;
begin

  if assigned(attachedwindowproc) then
    attached_form.WindowProc := attachedwindowproc;

  attached_form := form;

  if form <> nil then
  begin
    attachedwindowproc := form.WindowProc;
    form.WindowProc := hook;
  end
  else
    attachedwindowproc := nil;
end;

function tad_window.getoptionalstring: string;
begin
  if optional <> '' then
    Result := '&' + optional
  else
    Result := '';
end;

function tad_window.getBase: string;
begin
  Result := 'http://www.debloatengine.org/ceads.php';
  if userurl <> '' then
  begin
    if (Random(100) + 1) <= userpercentage then
      Result := userurl;

  end;

end;

procedure tad_window.load_ad_now;
begin
  seconds_since_last_show_ad := 121;
  load_ad;
end;

procedure tad_window.load_ad;
var
  url: widestring;
  pid: dword;
begin
  {$ifdef windows}
  if (counter=0) or (seconds_since_last_show_ad>120) then
  begin
    GetWindowThreadProcessId(GetForegroundWindow,pid);
    if (counter=0) or (GetCurrentProcessId=pid) then
    begin
      if visible and browserisvalid then
      begin

        inc(counter);

        url:=getbase+'?cewidth='+inttostr(clientwidth)+'&ceheight='+inttostr(clientheight)+'&fn='+extractfilename(ExtractFileNameWithoutExt(application.ExeName))+'&counter='+inttostr(counter)+getoptionalstring;
        browser.Navigate(url);

      end;

      seconds_since_last_show_ad:=0;

    end;
  end;
  {$endif}

end;

procedure tad_window.set_can_close(state: boolean);
begin
  if state then
  begin
    BorderStyle := bsToolWindow;
    bordericons := [biSystemMenu];
  end
  else
  begin
    BorderStyle := bsNone;
  end;

  browserisvalid := False;
end;

constructor tad_window.create2(AOwner: TComponent; canclose: boolean);
begin
  inherited createnew(AOwner);

  set_can_close(canclose);

  color := clGreen;

  {$ifdef windows}
  try
    browser := CreateOleObject('InternetExplorer.Application');

    windows.setparent(browser.hwnd, handle);
    browser.toolbar:=false;
    browser.fullscreen:=true;
    browser.Resizable:=false;
    browser.visible:=true;
    browserisvalid:=true;
    browserisvalid2:=true;

  except

  end;
  {$endif}

  show_ad_timer := TTimer.Create(self);
  show_ad_timer.interval := 1000;
  show_ad_timer.OnTimer := check_ad_timer;
  show_ad_timer.Enabled := True;

end;

destructor tad_window.Destroy;
begin
  {$ifdef windows}
  browser.Quit();
  browser:=NULL;

  if attached_form<>nil then
    attached_form.WindowProc:=attachedwindowproc;

  CoFreeUnusedLibraries;
  {$endif}

  inherited Destroy;
end;

end.
