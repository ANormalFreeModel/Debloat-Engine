unit frmDebuggerAttachTimeoutUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, syncobjs, betterControls;

type

  tfrm_debugger_attach_timeout = class(TForm)
    Button1: TButton;
    Label1: TLabel;
    lblStatus: TLabel;
    Timer1: TTimer;
    procedure FormShow(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private

  public
    event: TEvent;
  end;

implementation

uses DebuggerInterfaceAPIWrapper;

procedure tfrm_debugger_attach_timeout.FormShow(Sender: TObject);
begin
  constraints.MinWidth := canvas.TextWidth(
    'xxx xxxxx xxxxxx xx xxxxxx x xxxxxx xxxx xx xxxxx xxxx xxxxx xxx xxxx');
end;

procedure tfrm_debugger_attach_timeout.Timer1Timer(Sender: TObject);
var
  r: TWaitResult;
begin
  r := event.WaitFor(1);

  if r = wrSignaled then
  begin
    modalresult := mrOk;
    exit;
  end
  else
  if r <> wrTimeout then
  begin
    modalresult := mrAbort;
    exit;
  end;

  if current_debugger_interface <> nil then
    lblStatus.Caption := current_debugger_interface.debugger_attach_status;
end;

initialization
  {$I frmDebuggerAttachTimeoutUnit.lrs}

end.
