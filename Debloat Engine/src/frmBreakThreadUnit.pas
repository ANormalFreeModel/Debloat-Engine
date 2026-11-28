unit frmBreakThreadUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, ExtCtrls, CEDebugger, debughelper, betterControls;

type

  Tfrmbreakthread = class(TForm)
    Label1: TLabel;
    Panel1: TPanel;
    Threadlistbox: TListBox;
    Button1: TButton;
    Button2: TButton;
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure threadlistbox_dbl_click(Sender: TObject);
  private
  public
    threadhandle: thandle;
  end;

var
  frmbreakthread: Tfrmbreakthread;

implementation

uses debugeventhandler;

procedure Tfrmbreakthread.Button1Click(Sender: TObject);
var
  i: integer;
  threadlist: TList;
begin
  if (debuggerthread <> nil) and (threadlistbox.ItemIndex <> -1) then
  begin
    threadlist := debuggerthread.lock_threadlist;
    try
      for i := 0 to threadlist.Count - 1 do
        if t_debug_thread_handler(threadlist[i]).ThreadId = StrToInt(
          '$' + threadlistbox.Items[threadlistbox.ItemIndex]) then
        begin
          threadhandle := t_debug_thread_handler(threadlist[i]).handle;
          modalresult := mrOk;
        end;
    finally
      debuggerthread.unlock_threadlist;
    end;
  end;

end;

procedure Tfrmbreakthread.FormCreate(Sender: TObject);
var
  i: integer;
  threadlist: TList;
begin
  threadlistbox.Clear;

  if debuggerthread <> nil then
  begin
    threadlist := debuggerthread.lock_threadlist;
    try
      for i := 0 to threadlist.Count - 1 do
        threadlistbox.Items.Add(inttohex(t_debug_thread_handler(threadlist[i]).ThreadId, 8));

    finally
      debuggerthread.unlock_threadlist;
    end;
  end;

end;

procedure Tfrmbreakthread.FormShow(Sender: TObject);
begin
  button1.autosize := False;
  button2.autosize := False;
  if button2.Width > button1.Width then
    button1.Width := button2.Width
  else
    button2.Width := button1.Width;
end;

procedure Tfrmbreakthread.threadlistbox_dbl_click(Sender: TObject);
begin
  button1.Click;
end;

initialization
  {$i frmBreakThreadUnit.lrs}

end.
