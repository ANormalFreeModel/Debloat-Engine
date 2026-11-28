unit newTabControl;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, Forms, ComCtrls, LCLType,
  UxTheme, Themes;

type
  t_new_note_book_strings_tab_control = class(TNoteBookStringsTabControl)
  private
    procedure DrawItem(var msg: TMessage); message WM_DRAWITEM;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
  end;

  t_new_tab_control_note_book_strings = class(TTabControlNoteBookStrings)
  protected
    function GetInternalTabControllClass: TNoteBookStringsTabControlClass; override;
  end;

  t_new_tab_control = class(TTabControl)
  private
  protected
    function CreateTabNoteBookStrings: TTabControlNoteBookStrings; override;
    procedure PaintWindow(DC: HDC); override;
  public
  end;

implementation

uses Graphics, betterControls;

procedure t_new_note_book_strings_tab_control.DrawItem(var msg: TMessage);
var
  dis: PDrawItemStruct;
  c: tcanvas;
  ts: TTextStyle;
  o: TObject;
begin
  dis := PDrawItemStruct(msg.lParam);

  o := TObject(dis^.itemData);

  c := tcanvas.Create;
  c.handle := dis^._hDC;
  c.Brush.color := color;
  c.FillRect(dis^.rcItem);

  c.Font.color := font.color;
  ts := c.TextStyle;
  ts.Alignment := taCenter;
  ts.Layout := tlCenter;

  if o is TTabSheet then
    c.TextRect(dis^.rcItem, 0, 0, TTabSheet(o).Caption, ts);

  c.Free;

  msg.Result := 1;
end;

procedure t_new_note_book_strings_tab_control.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(params);

  if should_apps_use_dark_mode() then
    params.Style := params.style or TCS_OWNERDRAWFIXED;
end;

function t_new_tab_control_note_book_strings.GetInternalTabControllClass:
TNoteBookStringsTabControlClass;
begin
  Result := t_new_note_book_strings_tab_control;
end;

procedure t_new_tab_control.PaintWindow(DC: HDC);
var
  c: tcanvas;
  r: trect;
begin
  if should_apps_use_dark_mode() then
  begin
    c := tcanvas.Create;
    c.handle := dc;
    c.brush.color := ColorSet.TextBackground;
    c.FillRect(c.ClipRect);

    c.Rectangle(rect(0, 0, ClientWidth, ClientHeight));

    c.Free;
  end
  else
    inherited PaintWindow(dc);
end;

function t_new_tab_control.CreateTabNoteBookStrings: TTabControlNoteBookStrings;
begin
  if should_apps_use_dark_mode() then
    Result := t_new_tab_control_note_book_strings.Create(self)
  else
    Result := inherited CreateTabNoteBookStrings;
end;

end.
