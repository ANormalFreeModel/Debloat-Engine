unit DPIHelper;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef darwin}
  macport, math,
  {$endif}
  {$ifdef windows}
  Windows,
  {$endif}Classes, Controls, ComCtrls, SysUtils, Buttons, Graphics, Forms, StdCtrls, betterControls;

procedure adjust_speed_button_size(sb: TCustomSpeedButton);
procedure adjust_toolbar(tb: TToolbar);
procedure adjust_image_list(il: TImageList);
procedure adjust_combobox_size(cb: TComboBox; canvas: TCanvas);
procedure adjust_edit_box_size(editbox: TCustomEdit; mintextwidth: integer);
function get_edit_box_margins(editbox: TCustomEdit): integer;

function get_dpi_scale_factor: single;

implementation

uses globals{$ifdef windows}, win32proc{$endif};

const
  designtimedpi = 96;

function get_dpi_scale_factor: single;
begin
  Result := screen.PixelsPerInch / designtimedpi;
end;

function get_edit_box_margins(editbox: TCustomEdit): integer;
var
  m: dword;
begin
  {$ifdef windows}
  if WindowsVersion>=wvVista then
    m:=sendmessage(editbox.Handle, EM_GETMARGINS, 0,0)
  else
  {$endif}
  m := 10;

  Result := (m shr 16) + (m and $ffff);
end;

procedure adjust_edit_box_size(editbox: TCustomEdit; mintextwidth: integer);
var
  margin_size: integer;
begin
  margin_size := get_edit_box_margins(editbox);
  editbox.clientwidth := mintextwidth + margin_size;
end;

procedure adjust_combobox_size(cb: TComboBox; canvas: TCanvas);
var
  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
  i: integer;
  s: string;
  maxwidth: integer;

  w: integer;
begin
  maxwidth := 0;
  for i := 0 to cb.Items.Count - 1 do
  begin
    s := cb.Items[i];
    maxwidth := max(maxwidth, Canvas.TextWidth(s));
  end;

  {$ifdef windows}
  cbi.cbSize:=sizeof(cbi);
  if GetComboBoxInfo(cb.Handle, @cbi) then
  begin
    i:=maxwidth-(cbi.rcItem.Right-cbi.rcItem.Left)+4;

    w:=cb.width+i;
  end
  else
  {$endif}
  w := maxwidth + 16;

  cb.Width := w;
  cb.Constraints.MinWidth := w;
end;

procedure scale_image_list(ImgList: TImageList; NewWidth, NewHeight: integer);
var
  temp_img_list: TImageList;
  temp_bmp1: TBitmap;
  temp_bmp2: TBitmap;
  I: integer;
begin
  temp_img_list := TImageList.Create(nil);
  temp_bmp1 := TBitmap.Create;
  temp_bmp1.PixelFormat := pf32bit;
  temp_bmp2 := TBitmap.Create;
  temp_bmp2.PixelFormat := pf32bit;
  temp_bmp2.SetSize(NewWidth, NewHeight);
  try
    temp_img_list.Width := NewWidth;
    temp_img_list.Height := NewHeight;

    for I := 0 to ImgList.Count - 1 do begin

      ImgList.GetBitmap(I, temp_bmp1);

      temp_bmp2.Canvas.Brush.Style := bsSolid;
      temp_bmp2.Canvas.Brush.Color := temp_bmp2.TransparentColor;
      temp_bmp2.Canvas.FillRect(0, 0, temp_bmp2.Width, temp_bmp2.Height);

      temp_bmp2.Canvas.StretchDraw(Rect(0, 0, temp_bmp2.Width, temp_bmp2.Height), temp_bmp1);
      temp_img_list.Add(temp_bmp2, nil);
    end;

    ImgList.Assign(temp_img_list);
  finally
    temp_img_list.Free;
    temp_bmp1.Free;
    temp_bmp2.Free;
  end;
end;

procedure adjust_image_list(il: TImageList);
begin
  if (screen.PixelsPerInch <> designtimedpi) then
  begin
    scale_image_list(il, scalex(il.Height, designtimedpi), scaley(il.Width, designtimedpi));
  end
  else
  begin
    scale_image_list(il, trunc(il.Height * fontmultiplication), trunc(il.Width * fontmultiplication));
  end;

end;

procedure adjust_toolbar(tb: TToolbar);
var
  i: integer;
  originalbm: TBitmap;
  bm: Tbitmap;
begin
  if (fontmultiplication > 1.0) or (screen.PixelsPerInch <> designtimedpi) then
  begin
    if (screen.PixelsPerInch <> designtimedpi) then
    begin
      tb.ButtonHeight := scalex(tb.ButtonHeight, designtimedpi);
      scale_image_list(timagelist(tb.Images), scalex(tb.Images.Height, designtimedpi),
        scaley(tb.images.Width, designtimedpi));
    end
    else
    begin
      tb.ButtonHeight := trunc(tb.ButtonHeight * fontmultiplication);
      scale_image_list(timagelist(tb.Images), trunc(tb.Images.Height * fontmultiplication),
        trunc(tb.images.Width * fontmultiplication));
    end;

  end;
end;

procedure adjust_speed_button_size(sb: TCustomSpeedButton);
var
  bm: TBitmap;
  ng: integer;
begin
  if (fontmultiplication > 1.0) or (screen.PixelsPerInch <> designtimedpi) then
  begin
    sb.Transparent := False;
    sb.Glyph.Transparent := False;
    ng := sb.NumGlyphs;

    bm := TBitmap.Create;
    bm.Assign(sb.Glyph);

    if (screen.PixelsPerInch <> designtimedpi) then
    begin
      bm.Width := scalex(sb.Glyph.Width, designtimedpi);
      bm.Height := scaley(sb.Glyph.Height, designtimedpi);
    end
    else
    begin
      bm.Width := trunc(bm.Width * fontmultiplication);
      bm.Height := trunc(bm.Height * fontmultiplication);
    end;
    bm.Canvas.StretchDraw(rect(0, 0, bm.Width, bm.Height), sb.Glyph);

    if (screen.PixelsPerInch <> designtimedpi) then
    begin
      sb.Width := scalex(sb.Width, designtimedpi);
      sb.Height := scaley(sb.Height, designtimedpi);
    end
    else
    begin
      sb.Width := trunc(sb.Width * fontmultiplication);
      sb.Height := trunc(sb.Height * fontmultiplication);
    end;
    bm.TransparentColor := 0;
    bm.TransparentMode := tmAuto;

    sb.Glyph := bm;
    sb.Glyph.Transparent := True;
    sb.NumGlyphs := ng;
    sb.Transparent := True;
    bm.Free;
  end;
end;

end.
