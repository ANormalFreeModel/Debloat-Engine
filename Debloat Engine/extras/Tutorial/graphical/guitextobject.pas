unit guitextobject;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, guiobject, gamepanel, gl, glext, Math, Controls;

type
  t_text_align = (taLeft, taCenter, taRight);

  tgui_text_object = class(tgui_object)
  private
    ftext: string;
    fbackgroundcolor: tcolor;
    fforegroundcolor: tcolor;
    ftexture: integer;

    ffont: tfont;

    fwidth, fheight: single;
    fLineSpacing: integer;
    fbackground_alpha: byte;
    f_keep_aspect_ratio: boolean;
    procedure setFont(f: tfont);
  protected
    function get_texture: integer; override;
    function getWidth: single; override;
    procedure setWidth(w: single); override;
    function getHeight: single; override;
    procedure setHeight(h: single); override;
  public
    minWidth: integer;
    minheight: integer;
    first_text_becomes_min_width: boolean;
    textAlignment: t_text_align;
    procedure setText(Text: string);
    constructor Create(owner: t_game_panel = nil);
    destructor Destroy; override;
    property Text: string read ftext write setText;
    property font: tfont read ffont write setFont;
    property linespacing: integer read flinespacing write flinespacing;
    property color: tcolor read fforegroundcolor write fforegroundcolor;
    property bcolor: tcolor read fbackgroundcolor write fbackgroundcolor;
    property backgroundAlpha: byte read fbackground_alpha write fbackground_alpha default 0;
    property keep_aspect_ratio: boolean read f_keep_aspect_ratio write f_keep_aspect_ratio;
  end;

implementation

function tgui_text_object.get_texture: integer;
begin
  Result := ftexture;
end;

function tgui_text_object.getWidth: single;
begin
  Result := fwidth;
end;

procedure tgui_text_object.setWidth(w: single);
begin
  fwidth := w;
end;

function tgui_text_object.getHeight: single;
begin
  Result := fheight;
end;

procedure tgui_text_object.setHeight(h: single);
begin
  fheight := h;
end;

procedure tgui_text_object.setText(Text: string);
var
  img: TBitmap;
  pp: pointer;
  p: pdword;

  th, tw, iw, ih: integer;
  i: integer;
  backgroundcolorbgr: dword;

  sl: TStringList;

  ba: dword;

  ar: single;
begin
  if ftext <> Text then
  begin
    sl := TStringList.Create;
    sl.Text := Text;

    img := TBitmap.Create;

    img.PixelFormat := pf32bit;
    img.canvas.font := font;
    tw := img.Canvas.TextWidth(Text);

    tw := 0;
    th := 0;
    for i := 0 to sl.Count - 1 do
    begin
      if i > 0 then Inc(th, fLineSpacing);
      Inc(th, img.Canvas.TextHeight(sl[i]));

      tw := max(img.Canvas.TextWidth(sl[i]), tw);
    end;

    if (minwidth = 0) and first_text_becomes_min_width then
      minwidth := tw;

    if (minheight = 0) and first_text_becomes_min_width then
      minheight := th;

    if f_keep_aspect_ratio then
    begin
      tw := max(minWidth, tw);
      th := max(minHeight, th);

      ar := Height / Width;
      i := trunc(tw * ar);
      th := max(i, th);

      ar := Width / Height;
      i := trunc(th * ar);
      tw := max(i, tw);

      img.Width := max(minWidth, tw);
      img.Height := max(minHeight, th);

    end
    else
    begin
      img.Width := max(minWidth, tw);
      img.Height := max(minHeight, th);
    end;
    img.canvas.font.Color := fforegroundcolor;
    img.canvas.Brush.Color := fbackgroundcolor;
    img.Canvas.FillRect(0, 0, img.Width, img.Height);

    backgroundcolorbgr := ColorToRGB(fbackgroundcolor);

    backgroundcolorbgr := ((backgroundcolorbgr shr 16) and $ff) +
      ((backgroundcolorbgr shl 16) and $ff0000) + (backgroundcolorbgr and $ff00);

    th := 0;
    for i := 0 to sl.Count - 1 do
    begin
      tw := img.Canvas.TextWidth(sl[i]);
      case textAlignment of
        taLeft: img.Canvas.TextOut(0, th, sl[i]);
        taCenter: img.Canvas.TextOut((img.Width div 2) - (tw div 2), th, sl[i]);
        taRight: img.Canvas.TextOut(img.Width - tw, th, sl[i]);
      end;
      Inc(th, img.Canvas.TextHeight(sl[i]) + fLineSpacing);
    end;

    iw := img.Width;
    ih := img.Height;

    glBindTexture(GL_TEXTURE_2D, ftexture);
    glActiveTexture(GL_TEXTURE0);

    pp := img.RawImage.Data;

    p := pp;
    i := 0;

    ba := backgroundAlpha shl 24;
    while i < img.RawImage.DataSize do
    begin
      if p^ = backgroundcolorbgr then
        p^ := p^ or ba
      else
        p^ := p^ or $ff000000;

      Inc(i, 4);
      Inc(p);
    end;

    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, iw, ih, 0, GL_BGRA, GL_UNSIGNED_BYTE, pp);

    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

    img.Free;
  end;
end;

procedure tgui_text_object.setFont(f: tfont);
begin
  ffont.Assign(f);
end;

destructor tgui_text_object.Destroy;
begin
  glDeleteTextures(1, @ftexture);
  inherited Destroy;
end;

constructor tgui_text_object.Create(owner: t_game_panel = nil);
begin
  inherited Create(owner);

  textAlignment := taCenter;

  rotationpoint.x := -1;
  rotationpoint.y := -1;
  glGenTextures(1, @ftexture);

  fbackgroundcolor := clRed;
  fforegroundcolor := clBlue;

  ffont := TFont.Create;
  ffont.Quality := fqNonAntialiased;

  f_keep_aspect_ratio := True;

  backgroundAlpha := 0;
end;

end.
