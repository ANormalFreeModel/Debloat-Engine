unit frmSymbolEventTakingLongUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, syncobjs, symbolhandler, betterControls;

type

  tfrm_symbol_event_taking_long = class(TForm)
    Button1: TButton;
    cb_skip_this_symbol: TCheckBox;
    cb_skip_all_symbols: TCheckBox;
    Label1: TLabel;
    Label2: TLabel;
    lbl_type: TLabel;
    lbl_symbol: TLabel;
    Timer1: TTimer;
    procedure Button1Click(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure Timer1Timer(Sender: TObject);
  private
  public
    formcanclose: boolean;
    done: Tevent;
    list: TStringList;

    slevent: t_symbol_loader_thread_event;
  end;

var
  waitingfrm: tfrm_symbol_event_taking_long;

implementation

procedure tfrm_symbol_event_taking_long.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CanClose := formcanclose;
end;

procedure tfrm_symbol_event_taking_long.Button1Click(Sender: TObject);
begin
  formcanclose := True;
  modalresult := mrCancel;
end;

procedure tfrm_symbol_event_taking_long.Timer1Timer(Sender: TObject);
begin
  if list <> nil then
    lbl_symbol.Caption := IntToStr(list.Count);

  if done.WaitFor(1) <> wrTimeout then
  begin
    formcanclose := True;
    modalresult := mrOk;
  end;

  if slevent.abandoned then modalresult := mrCancel;
end;

initialization
  {$I frmsymboleventtakinglongunit.lrs}

end.
