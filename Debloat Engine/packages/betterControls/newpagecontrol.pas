unit newPageControl;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, Forms, ComCtrls, LCLType;

type
  t_new_page_control = class(TPageControl)
  private
    procedure DrawItem(var msg: TMessage); message WM_DRAWITEM;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
  end;

implementation

uses Graphics, betterControls;

procedure t_new_page_control.DrawItem(var msg: TMessage);
var
  dis: PDrawItemStruct;
  c: tcanvas;
  ts: TTextStyle;
  o: TObject;
begin
  if should_apps_use_dark_mode then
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

  end;
end;

procedure t_new_page_control.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(params);

  if should_apps_use_dark_mode then
    params.Style := params.style or TCS_OWNERDRAWFIXED;
end;

end.
