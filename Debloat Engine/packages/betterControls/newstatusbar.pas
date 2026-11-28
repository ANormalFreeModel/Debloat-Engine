unit newStatusBar;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, ComCtrls, LCLType, lmessages;

type
  t_new_status_panel = class(TStatusPanel)
  public
    constructor Create(ACollection: TCollection); override;
  end;

  t_new_status_bar = class(TStatusBar)
  private
  protected
    procedure CreateHandle; override;
    function GetPanelClass: TStatusPanelClass; override;
    procedure DrawPanel(Panel: TStatusPanel; const Rect: TRect); override;
  public
    constructor Create(TheOwner: TComponent); override;

  end;

implementation

uses betterControls, Graphics;

constructor t_new_status_panel.Create(ACollection: TCollection);
begin
  inherited Create(ACollection);

  style := psOwnerDraw;
end;

function t_new_status_bar.GetPanelClass: TStatusPanelClass;
begin
  if should_apps_use_dark_mode() then
    Result := t_new_status_panel
  else
    Result := TStatusPanel;
end;

procedure t_new_status_bar.DrawPanel(Panel: TStatusPanel; const Rect: TRect);
var
  ts: TTextStyle;
begin
  if should_apps_use_dark_mode then
  begin
    if Assigned(OnDrawPanel) then
      OnDrawPanel(self, panel, rect)
    else
    begin
      ts.Alignment := taLeftJustify;
      ts.Layout := tlCenter;
      canvas.font.color := font.color;
      canvas.brush.style := bsClear;

      canvas.fillrect(rect);

      canvas.TextRect(rect, rect.left, 0, panel.Text, ts);
    end;

  end
  else
    inherited DrawPanel(panel, rect);
end;

procedure t_new_status_bar.CreateHandle;
var
  r: ptruint;
begin
  inherited CreateHandle;
  if should_apps_use_dark_mode() then
    SetWindowTheme(Handle, '', '');
end;

constructor t_new_status_bar.Create(TheOwner: TComponent);
begin
  inherited Create(theowner);
  if should_apps_use_dark_mode() then
    SizeGrip := False;
end;

end.
