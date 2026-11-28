unit frmEventLogUnit;

{$MODE Delphi}

interface

uses
  Windows, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls, StdCtrls, cepluginsdk, ExtCtrls, Menus;

const
  wm_debugevent = wm_user + 1;

type
  tfrm_event_log = class(TForm)
    ListView1: TListView;
    Panel1: TPanel;
    Button2: TButton;
    Button1: TButton;
    PopupMenu1: TPopupMenu;
    Clear1: TMenuItem;
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure clear1_click(Sender: TObject);
  private
    debugeventfunctionid: integer;
    logging: boolean;
    procedure on_debug_event(var m: TMessage); message wm_debugevent;
  public
  end;

type
  t_controlwindow_thread = class(TThread)
  public
    procedure Execute; override;
  end;

var
  frm_event_log: tfrm_event_log;
  controlwindowthread: t_controlwindow_thread;

implementation

{$R *.lfm}

uses exportimplementation;

procedure t_controlwindow_thread.Execute;
begin
  freeonterminate := True;

  MainThreadID := GetCurrentThreadId;
  Application.Initialize;
  Application.CreateForm(tfrm_event_log, frm_event_log);
  application.run;

  ce_exported.ShowMessage('end of app');
end;

function _on_debug_event(debugevent: PDebugEvent): integer; stdcall;
var
  x: PDebugEvent;
begin

  getmem(x, sizeof(TDebugEvent));
  x^ := debugevent^;
  postmessage(frm_event_log.handle, wm_debugevent, ptruint(x), 0);

  Result := 0;
end;

procedure tfrm_event_log.on_debug_event(var m: TMessage);
var
  li: tlistitem;
  x: PDebugEvent;
  pid: string;
  tid: string;
  eventname: string;
  details: string;
begin
  x := PDebugEvent(ptruint(m.WParam));
  pid := inttohex(x.dwProcessId, 4);
  tid := inttohex(x.dwThreadId, 4);

  details := '';
  case x.dwDebugEventCode of
    EXCEPTION_DEBUG_EVENT:
    begin
      eventname := 'Exception';
      details := 'address:' + inttohex(ptruint(x.Exception.ExceptionRecord.ExceptionAddress), 8);
    end;

    CREATE_THREAD_DEBUG_EVENT:
    begin
      eventname := 'Create Thread';
      details := 'Startaddress:' + inttohex(ptruint(x.CreateThread.lpStartAddress), 8);
    end;

    CREATE_PROCESS_DEBUG_EVENT:
    begin
      eventname := 'Create Process';
      details := 'entry=' + inttohex(ptruint(x.CreateProcessInfo.lpStartAddress), 8);
    end;

    EXIT_THREAD_DEBUG_EVENT:
    begin
      eventname := 'Exit Thread';
      details := 'exitcode=' + IntToStr(x.ExitThread.dwExitCode);
    end;

    EXIT_PROCESS_DEBUG_EVENT:
    begin
      eventname := 'Exit Process';
      details := 'exitcode=' + IntToStr(x.ExitProcess.dwExitCode);
    end;

    LOAD_DLL_DEBUG_EVENT:
    begin
      eventname := 'Load DLL';
      details := 'hInstance=' + inttohex(ptruint(x.LoadDll.lpBaseOfDll), 8);
    end;

    UNLOAD_DLL_DEBUG_EVENT:
    begin
      eventname := 'Unload DLL';
      details := 'hInstance=' + inttohex(ptruint(x.UnloadDll.lpBaseOfDll), 8);
    end;

    OUTPUT_DEBUG_STRING_EVENT:
    begin
      eventname := 'OutputDebugString';
      details := 'Address:' + inttohex(ptruint(x.DebugString.lpDebugStringData), 8);
    end;

    RIP_EVENT: eventname := 'RIP';
    else
      eventname := '?Unknown?';
  end;

  freemem(x);

  li := listview1.Items.Add;
  li.Caption := IntToStr(gettickcount);
  li.SubItems.Add(PID);
  li.SubItems.Add(TID);
  li.SubItems.Add(eventname);
  li.SubItems.Add(details);

end;

procedure tfrm_event_log.Button1Click(Sender: TObject);
var
  init: t_function3;
begin
  init.callbackroutine := @_on_debug_event;
  debugeventfunctionid := ce_exported.registerfunction(thispluginid, pt_on_debug_event, @init);
  logging := True;
  button1.Enabled := False;
  button2.Enabled := True;
end;

procedure tfrm_event_log.button2_click(Sender: TObject);
begin
  ce_exported.unregisterfunction(thispluginid, debugeventfunctionid);
  logging := False;
  button2.Enabled := False;
  button1.Enabled := True;
end;

procedure tfrm_event_log.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  frm_event_log := nil;
  if logging then Button2.Click;
  action := cafree;
end;

procedure tfrm_event_log.clear1_click(Sender: TObject);
begin
  listview1.Clear;
end;

initialization

end.
