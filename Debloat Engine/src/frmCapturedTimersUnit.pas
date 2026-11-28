unit frmCapturedTimersUnit;

{$MODE Delphi}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ComCtrls, LResources, ExtCtrls, betterControls;

type
  t_timer_message = record
    handle: Thandle;
    TimerID: dword;
    Timerproc: dword;
    Count: integer;
  end;

type

  tfrm_captured_timers = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Edit1: TEdit;
    Label1: TLabel;
    ListView1: TListView;
    Panel1: TPanel;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
  private
    timer_messages: array of t_timer_message;
  public
    {$ifdef windows}
    windowhandle:thandle;
    procedure receivedtimermessage(var Message: TMessage); message WM_USER+1;
    {$endif}
  end;

var
  frm_captured_timers: tfrm_captured_timers;

implementation

uses frmDissectwindowUnit;

{$ifdef windows}

procedure tfrm_captured_timers.receivedtimermessage(var Message: TMessage);
var i,j: integer;
    handle: Thandle;
    TimerID: dword;
    Timerproc:dword;
    title,classname: pchar;

begin
  try
  handle:=frmdissect_window.CETimerHookData.window;
  timerid:=frmdissect_window.CETimerHookData.timerid;
  timerproc:=frmdissect_window.CETimerHookData.timerproc;
  frmdissect_window.CETimerHookData.processed:=true;

  getmem(title,100);
  getmem(classname,100);
  try
    getwindowtext(handle,title,100);
    GetClassName(handle,classname,100);

    j:=-1;
    for i:=0 to length(timer_messages)-1 do
    begin
      if (handle=timer_messages[i].handle) and
         (timerid=timer_messages[i].TimerID) and
         (timerproc=timer_messages[i].Timerproc) then
      begin
        j:=i;
        break;
      end;
    end;

    if j=-1 then
    begin
      j:=length(timer_messages);
      setlength(timer_messages,j+1);
      timer_messages[j].handle:=handle;
      timer_messages[j].TimerID:=timerid;
      timer_messages[j].Timerproc:=timerproc;
      timer_messages[j].count:=0;
      listview1.Items.Add.Caption:=IntToHex(handle,8);
      listview1.Items[listview1.Items.Count-1].SubItems.add(title);
      listview1.Items[listview1.Items.Count-1].SubItems.add(classname);
      listview1.Items[listview1.Items.Count-1].SubItems.add(IntToStr(TimerID));
      listview1.Items[listview1.Items.Count-1].SubItems.add(IntToHex(TimerProc,8));
      listview1.Items[listview1.Items.Count-1].SubItems.add('1');
    end;
    inc(timer_messages[j].count);

    listview1.Items[j].SubItems[4]:=IntToStR(timer_messages[j].count);
  except

  end;

  finally
    freememandnil(title);
    freememandnil(classname);
  end;
end;
{$endif}

procedure tfrm_captured_timers.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_captured_timers.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_captured_timers.button2_click(Sender: TObject);
var
  i, j: integer;
  Count: integer;
begin
  {$ifdef windows}
  val(edit1.Text,count,i);
  if i>0 then beep;

  for i:=0 to count-1 do
  begin
    for j:=0 to length(timer_messages)-1 do
    begin
      if listview1.Items[j].Selected then
        sendmessage(timer_messages[j].handle,wm_timer,timer_messages[j].TimerID,timer_messages[j].Timerproc);
    end;
  end;
  {$endif}
end;

initialization
  {$i frmCapturedTimersUnit.lrs}

end.
