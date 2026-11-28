unit newMainMenu;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, Menus, Graphics;

type
  t_new_menu_item = class(TMenuItem)
  private
    f_custom_font_color: TColor;
  protected
    function DoDrawItem(ACanvas: TCanvas; ARect: TRect; AState: TOwnerDrawState): boolean;
      override;
    procedure set_custom_font_color(newcolor: TColor); virtual;
  public
    constructor Create(TheOwner: TComponent); override;
  published
    property FontColor: TColor read f_custom_font_color write set_custom_font_color;
  end;

  t_new_main_menu = class(TMainMenu)
  private
    procedure firstshow(Sender: TObject);
  protected
    procedure SetParentComponent(Value: TComponent); override;
  public
  end;

implementation

uses betterControls, Forms, LCLType;

procedure t_new_main_menu.firstshow(Sender: TObject);
var
  m: Hmenu;
  mi: Windows.MENUINFO;
  c: tcanvas;
  mia: Windows.LPCMENUINFO;

  b: TBrush;
begin
  if should_apps_use_dark_mode then
  begin
    m := GetMenu(TCustomForm(Sender).handle);

    mi.cbSize := sizeof(mi);
    mi.fMask := MIM_BACKGROUND or MIM_APPLYTOSUBMENUS;

    b := TBrush.Create;
    b.color := $2b2b2b;

    b.Style := bsSolid;

    mi.hbrBack := b.handle;
    mia := @mi;
    if Windows.SetMenuInfo(m, mia) then
    begin
      allow_dark_mode_for_window(m, 1);

      SetWindowTheme(m, '', nil);
    end;

  end;
end;

procedure t_new_main_menu.SetParentComponent(Value: TComponent);
begin
  inherited SetParentComponent(Value);

  if should_apps_use_dark_mode and (Value is tcustomform) then
    tcustomform(Value).AddHandlerFirstShow(@firstshow);
end;

function t_new_menu_item.DoDrawItem(ACanvas: TCanvas; ARect: TRect;
  AState: TOwnerDrawState): boolean;
var
  oldc: tcolor;

  bmp: Tbitmap;
  ts: TTextStyle;

  i: integer;
  lastvisible: integer;
begin
  Result := inherited DoDrawItem(ACanvas, ARect, AState);

  if acanvas = nil then exit;
  if parent = nil then exit;
  if parent.menu = nil then exit;

  if should_apps_use_dark_mode() and (not Result) then
  begin
    Result := Parent.Menu is TMainMenu;
    oldc := acanvas.Brush.color;

    if Result then
    begin
      acanvas.Brush.color := $313131;

      lastvisible := -1;
      for i := parent.Count - 1 downto 0 do
        if parent[i].Visible then
        begin
          lastvisible := i;
          break;
        end;

      if MenuIndex = lastvisible then
      begin
        if owner is TCustomForm then
          ARect.Width := tcustomform(owner).Width
        else
        begin
          ARect.Width := acanvas.Width - arect.Left;
        end;
      end;
      acanvas.FillRect(arect);

      if f_custom_font_color = clDefault then
        acanvas.font.color := clWhite
      else
        acanvas.font.color := f_custom_font_color;

      ts := acanvas.TextStyle;
      ts.ShowPrefix := True;
      acanvas.Brush.Style := bsSolid;
      acanvas.TextRect(arect, arect.left, arect.top, Caption, ts);
      acanvas.Brush.color := oldc;
    end;

    if (not Result) and (Caption = '-') then
    begin
      acanvas.Brush.color := $2b2b2b;
      acanvas.FillRect(arect);
      ts := acanvas.TextStyle;
      ts.ShowPrefix := True;
      acanvas.Brush.Style := bsSolid;
      acanvas.pen.color := clGray;
      acanvas.pen.Width := 1;
      acanvas.Line(arect.left + acanvas.TextWidth(' '), arect.CenterPoint.Y,
        arect.right - acanvas.TextWidth(' '), arect.CenterPoint.Y);
      acanvas.Brush.color := oldc;
      Result := True;
    end;

  end;
end;

procedure t_new_menu_item.set_custom_font_color(newcolor: TColor);
begin
  f_custom_font_color := newcolor;
  Enabled := not Enabled;
  Enabled := not Enabled;
end;

constructor t_new_menu_item.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);
  f_custom_font_color := clDefault;
end;

end.
