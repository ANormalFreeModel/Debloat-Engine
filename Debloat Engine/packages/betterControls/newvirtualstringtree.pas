unit newvirtualstringtree;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Graphics, laz.VirtualTrees, JwaUxTheme;

type
  t_new_laz_virtual_string_tree = class(TLazVirtualStringTree)
  private
    procedure ohdqe(Sender: TVTHeader; var PaintInfo: THeaderPaintInfo;
      var Elements: THeaderPaintElements);
    procedure oahd(Sender: TVTHeader; var PaintInfo: THeaderPaintInfo;
      const Elements: THeaderPaintElements);
  protected
    procedure ChildHandlesCreated; override;
  end;

implementation

uses betterControls;

procedure t_new_laz_virtual_string_tree.ohdqe(Sender: TVTHeader;
  var PaintInfo: THeaderPaintInfo; var Elements: THeaderPaintElements);
begin
  Elements := Elements + [hpeBackground];
end;

procedure t_new_laz_virtual_string_tree.oahd(Sender: TVTHeader;
  var PaintInfo: THeaderPaintInfo; const Elements: THeaderPaintElements);
begin
  if hpeBackground in elements then
  begin

    if PaintInfo.Column = nil then
    begin
      paintinfo.TargetCanvas.brush.color := inccolor(colorset.TextBackground, 8);
      paintinfo.TargetCanvas.FillRect(PaintInfo.PaintRectangle);
    end
    else
    begin
      paintinfo.TargetCanvas.pen.color := colorset.button_border_color;
      paintinfo.TargetCanvas.brush.color := inccolor(colorset.TextBackground, 8);
      paintinfo.TargetCanvas.Rectangle(PaintInfo.PaintRectangle);
    end;
  end;
end;

procedure t_new_laz_virtual_string_tree.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;

  if should_apps_use_dark_mode and (parent <> nil) then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(Handle, 'explorer', nil);

    color := colorset.TextBackground;
    font.color := ColorSet.FontColor;

    Header.Background := colorset.TextBackground;
    Header.Font.color := ColorSet.FontColor;
    header.style := hsPlates;

    header.Options := header.Options + [hoOwnerDraw];
    OnHeaderDrawQueryElements := @ohdqe;
    OnAdvancedHeaderDraw := @oahd;

    colors.UnfocusedSelectionColor := inccolor(colors.FocusedSelectionColor, 8);
    colors.UnfocusedSelectionBorderColor := inccolor(colors.FocusedSelectionBorderColor, 8);
  end;
end;

end.
