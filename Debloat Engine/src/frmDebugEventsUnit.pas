unit frmDebugEventsUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, Menus, newkernelhandler{$ifdef darwin},macport{$endif}, betterControls;

type
  t_debug_event_data = record
    context: TContext;
  end;
  p_debug_event_data = ^t_debug_event_data;

type

  tfrm_debug_events = class(TForm)
    Button1: TButton;
    de_image_list: TImageList;
    lb_debug_events: TListBox;
    MenuItem1: TMenuItem;
    Panel1: TPanel;
    PopupMenu1: TPopupMenu;
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure lb_debug_events_dbl_click(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
  private
  public
    procedure Clear;
  end;

var
  frm_debug_events: tfrm_debug_events;

implementation

uses frmRegistersunit;

procedure tfrm_debug_events.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  Clear;
  frm_debug_events := nil;
  CloseAction := caFree;
end;

procedure tfrm_debug_events.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_debug_events.lb_debug_events_dbl_click(Sender: TObject);
var
  r: TRegisters;
  d: p_debug_event_data;
begin

  if lb_debug_events.ItemIndex <> -1 then
  begin
    d := p_debug_event_data(lb_debug_events.Items.Objects[lb_debug_events.ItemIndex]);

    if d <> nil then
    begin
      r := TRegisters.Create(self);
      r.sb_show_stack.Visible := False;
      r.set_context_pointer(@d.context, nil, 0);
      r.Show;
    end;
  end;
end;

procedure tfrm_debug_events.Clear;
var
  i: integer;
  d: p_debug_event_data;
begin
  for i := 0 to lb_debug_events.Count - 1 do
  begin
    d := p_debug_event_data(lb_debug_events.Items.Objects[i]);
    Freemem(d);
  end;

  lb_debug_events.Clear;
end;

procedure tfrm_debug_events.MenuItem1Click(Sender: TObject);
begin
  Clear;
end;

initialization
  {$I frmDebugEventsUnit.lrs}

end.
