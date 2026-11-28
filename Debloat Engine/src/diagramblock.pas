unit diagramblock;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, types, DiagramTypes, Graphics, textrender,
  ComCtrls{$ifdef windows}, gl, glext{$endif}, betterControls;

type

  t_diagram_block = class;

  t_diagram_block_side_descriptor = record
    block: t_diagram_block;
    side: t_diagram_block_side;
    sideposition: integer;
  end;

  tdb_custom_draw_event = procedure(Sender: t_diagram_block; const ARect: TRect;
    before_paint: boolean; var DefaultDraw: boolean) of object;

  t_diagram_block = class
  private
    fx, fy: integer;
    fwidth: integer;
    fheight: integer;

    fname: string;
    fcaption: string;

    f_on_double_click_header: TNotifyEvent;
    f_on_double_click_body: TNotifyEvent;
    f_on_render_header: tdb_custom_draw_event;
    f_on_render_body: tdb_custom_draw_event;

    Data: TStringList;

    captionheight: integer;
    config: t_diagram_config;
    fOnDestroy: TNotifyEvent;

    use_custom_background_color: boolean;
    custom_background_color: tcolor;

    use_custom_text_color: boolean;
    custom_text_color: Tcolor;

    f_auto_side: boolean;
    f_auto_side_distance: integer;

    fAutoSize: boolean;
    preferedWidth, prefered_height: integer;

    hasChanged: boolean;
    cached_block: TBitmap;
    {$ifdef windows}
    ftexture: glint;
    {$endif}

    f_block_id: integer;
    fShowHeader: boolean;
    f_dragbody: boolean;
    fOnDrag: TNotifyEvent;
    fOnDragStart: TNotifyEvent;
    f_on_drag_end: TNotifyEvent;

    fTag: qword;

    function getBackgroundColor: TColor;
    procedure setBackgroundColor(c: TColor);
    function getTextColor: TColor;
    procedure setTextColor(c: TColor);
    function getCanvas: TCanvas;
    function getOwner: TCustomControl;
    procedure setCaption(c: string);

    procedure setWidth(w: integer);
    procedure setHeight(h: integer);

    procedure DataChange(Sender: TObject);

    procedure setx(newx: integer);
    procedure sety(newy: integer);
    function getRect: trect;
    procedure setRect(r: trect);

    procedure createBlock(graph_config: t_diagram_config);
  public

    function getData: TStrings;
    procedure setData(s: TStrings);
    procedure dblClick(xpos, ypos: integer);

    function is_at_border(xpos, ypos: integer; out side: t_diagram_block_side): boolean;
    function is_inside_header(xpos, ypos: integer): boolean;
    function is_inside_body(xpos, ypos: integer): boolean;
    function IsInside(xpos, ypos: integer): boolean;
    function overlaps_with(other_block: t_diagram_block): boolean;
    procedure resize(xpos, ypos: integer; side: t_diagram_block_side);
    function get_connect_position(side: t_diagram_block_side; position: integer = 0): tpoint;
    function get_closest_side_descriptor(xpos, ypos: integer): t_diagram_block_side_descriptor;

    procedure setAutoSize(state: boolean);
    procedure DoAutoSize;

    function intersects_with_line(startpoint, endpoint: tpoint;
      out intersectpoint: tpoint): boolean;
    procedure saveToStream(f: TStream);
    procedure loadFromStream(f: TStream);

    procedure render;
    property OnDestroy: TNotifyEvent read fOnDestroy write fOnDestroy;
    property block_rect: TRect read getRect write setRect;
    property BlockID: integer read f_block_id write f_block_id;
    constructor Create(graph_config: t_diagram_config);
    constructor createFromStream(graph_config: t_diagram_config; f: TStream);
    destructor Destroy; override;
  published
    property Owner: TCustomControl read getOwner;
    property Canvas: TCanvas read getCanvas;
    property X: integer read fx write setX;
    property Y: integer read fy write setY;
    property Width: integer read fwidth write setWidth;
    property Height: integer read fheight write setHeight;
    property Caption: string read fcaption write setCaption;
    property Strings: TStrings read getData write setData;
    property BackgroundColor: TColor read getBackgroundColor write setBackgroundColor;
    property TextColor: TColor read getTextColor write setTextColor;
    property Name: string read fname write fname;
    property AutoSize: boolean read fAutoSize write setAutoSize;
    property auto_side: boolean read f_auto_side write f_auto_side;
    property auto_side_distance: integer read f_auto_side_distance write f_auto_side_distance;
    property ShowHeader: boolean read fShowHeader write fShowHeader default True;
    property drag_body: boolean read f_dragbody write f_dragbody;

    property on_double_click_header: TNotifyEvent read f_on_double_click_header
      write f_on_double_click_header;
    property on_double_click_body: TNotifyEvent read f_on_double_click_body
      write f_on_double_click_body;
    property on_render_header: tdb_custom_draw_event read f_on_render_header
      write f_on_render_header;
    property on_render_body: tdb_custom_draw_event read f_on_render_body write f_on_render_body;
    property OnDrag: TNotifyEvent read fOnDrag write fOnDrag;
    property OnDragStart: TNotifyEvent read fOnDragStart write fOnDragStart;
    property on_drag_end: TNotifyEvent read f_on_drag_end write f_on_drag_end;
    property Tag: Qword read fTag write fTag;
  end;

implementation

uses Math;

function lines_cross(line_ap1, line_ap2, line_bp1, line_bp2: TPoint): boolean;
var
  diffLA, diff_lb: TPoint;
  compare_a, compare_b: integer;
begin
  Result := False;

  diffLA := line_ap2.Subtract(line_ap1);
  diff_lb := line_bp2.Subtract(line_bp1);

  compare_a := diffLA.X * line_ap1.Y - diffLA.Y * line_ap1.X;
  compare_b := diff_lb.X * line_bp1.Y - diff_lb.Y * line_bp1.X;

  if (((diffLA.X * line_bp1.Y - diffLA.Y * line_bp1.X) < compare_a) xor
    ((diffLA.X * line_bp2.Y - diffLA.Y * line_bp2.X) < compare_a)) and
    (((diff_lb.X * line_ap1.Y - diff_lb.Y * line_ap1.X) < compare_b) xor
    ((diff_lb.X * line_ap2.Y - diff_lb.Y * line_ap2.X) < compare_b)) then
    Result := True;
end;

function line_intersect(line_ap1, line_ap2, line_bp1, line_bp2: TPoint): TPointF;
var
  LDetLineA, l_det_line_b, l_det_div_inv: real;
  l_diff_la, l_diff_lb: TPoint;
begin
  LDetLineA := line_ap1.X * line_ap2.Y - line_ap1.Y * line_ap2.X;
  l_det_line_b := line_bp1.X * line_bp2.Y - line_bp1.Y * line_bp2.X;

  l_diff_la := line_ap1.Subtract(line_ap2);
  l_diff_lb := line_bp1.Subtract(line_bp2);

  l_det_div_inv := 1 / ((l_diff_la.X * l_diff_lb.Y) - (l_diff_la.Y * l_diff_lb.X));

  Result.X := ((LDetLineA * l_diff_lb.X) - (l_diff_la.X * l_det_line_b)) * l_det_div_inv;
  Result.Y := ((LDetLineA * l_diff_lb.Y) - (l_diff_la.Y * l_det_line_b)) * l_det_div_inv;
end;

function t_diagram_block.intersects_with_line(startpoint, endpoint: tpoint;
  out intersectpoint: tpoint): boolean;
var
  r: trect;
  ip: TPointF;

  best: record
    distance: single;
    point: tpointf;
    end;

  distance: single;
  startpointf: tpointf;
begin

  r := getRect;

  startpointf.x := startpoint.x;
  startpointf.y := startpoint.y;

  best.distance := 0;
  Result := False;

  if lines_cross(startpoint, endpoint, point(r.left, r.top), point(r.right, r.top)) then
  begin
    ip := line_intersect(startpoint, endpoint, point(r.left, r.top), point(r.right, r.top));

    best.distance := ip.distance(startpointf);
    best.point := ip;
    Result := True;
  end;

  if lines_cross(startpoint, endpoint, point(r.right, r.top), point(r.right, r.bottom)) then
  begin
    ip := line_intersect(startpoint, endpoint, point(r.right, r.top), point(r.right, r.bottom));
    distance := ip.Distance(startpointf);

    if (not Result) or (distance < best.distance) then
    begin
      best.distance := distance;
      best.point := ip;
    end;
    Result := True;
  end;

  if lines_cross(startpoint, endpoint, point(r.left, r.bottom), point(r.right, r.bottom)) then
  begin
    ip := line_intersect(startpoint, endpoint, point(r.left, r.bottom), point(r.right, r.bottom));
    distance := ip.Distance(startpointf);

    if (not Result) or (distance < best.distance) then
    begin
      best.distance := distance;
      best.point := ip;
    end;
    Result := True;
  end;

  if lines_cross(startpoint, endpoint, point(r.left, r.top), point(r.left, r.bottom)) then
  begin
    ip := line_intersect(startpoint, endpoint, point(r.left, r.top), point(r.left, r.bottom));
    distance := ip.Distance(startpointf);

    if (not Result) or (distance < best.distance) then
    begin
      best.distance := distance;
      best.point := ip;
    end;
    Result := True;
  end;

  if Result then
  begin
    intersectpoint.x := trunc(best.point.x);
    intersectpoint.y := trunc(best.point.y);
  end;

end;

procedure t_diagram_block.setx(newx: integer);
begin
  if newx <= -Width + 2 then
    newx := -Width + 2;

  fx := newx;
end;

procedure t_diagram_block.sety(newy: integer);
begin
  if newy <= -captionheight + 2 then
    newy := -captionheight + 2;

  fy := newy;
end;

function t_diagram_block.getBackgroundColor: TColor;
begin
  if use_custom_background_color then
    Result := custom_background_color
  else
    Result := config.block_background;
end;

procedure t_diagram_block.setBackgroundColor(c: TColor);
begin
  custom_background_color := c;
  use_custom_background_color := True;

  hasChanged := True;
end;

function t_diagram_block.getTextColor: TColor;
begin
  if use_custom_text_color then
    Result := custom_text_color
  else
    Result := config.block_text_color_no_markup;
end;

procedure t_diagram_block.setTextColor(c: TColor);
begin
  custom_text_color := c;
  use_custom_text_color := True;
end;

function t_diagram_block.getOwner: TCustomControl;
begin
  Result := config.owner;
end;

function t_diagram_block.getCanvas: TCanvas;
begin
  Result := config.canvas;
end;

procedure t_diagram_block.setCaption(c: string);
begin
  fcaption := c;
  hasChanged := True;

  if fAutoSize then
    DoAutoSize;

end;

procedure t_diagram_block.setWidth(w: integer);
begin
  fwidth := w;
  hasChanged := True;
end;

procedure t_diagram_block.setHeight(h: integer);
begin
  fheight := h;
  hasChanged := True;
end;

procedure t_diagram_block.DataChange(Sender: TObject);
begin
  hasChanged := True;
  if fAutoSize then
    DoAutoSize;
end;

procedure t_diagram_block.setAutoSize(state: boolean);
begin
  fAutoSize := state;
  if state then
  begin
    hasChanged := True;
    DoAutoSize;
  end;
end;

procedure t_diagram_block.DoAutoSize;
begin
  if not fAutoSize then exit;

  render;

  Width := preferedwidth + 10;
  Height := prefered_height;

end;

procedure t_diagram_block.saveToStream(f: TStream);
begin
  f.WriteAnsiString('BLK');
  f.WriteAnsiString(fname);
  f.WriteAnsiString(fcaption);
  f.WriteAnsiString(Data.Text);

  f.WriteQWord(tag);
  f.WriteDWord(f_block_id);
  f.WriteDWord(fx);
  f.WriteDWord(fy);
  f.WriteDWord(fwidth);
  f.WriteDWord(fheight);
  f.WriteByte(ifthen(use_custom_background_color, 1, 0));
  if use_custom_background_color then f.WriteDWord(custom_background_color);
  f.WriteByte(ifthen(use_custom_text_color, 1, 0));
  if use_custom_text_color then f.WriteDWord(custom_text_color);

  f.WriteByte(ifthen(ShowHeader, 1, 0));
  f.WriteByte(ifthen(drag_body, 1, 0));
  f.WriteByte(ifthen(AutoSize, 1, 0));
  f.WriteByte(ifthen(auto_side, 1, 0));
  f.WriteWord(f_auto_side_distance);
end;

procedure t_diagram_block.loadFromStream(f: TStream);
begin
  if f.ReadAnsiString <> 'BLK' then raise Exception.Create('Block read error');
  fname := f.ReadAnsiString;
  fcaption := f.ReadAnsiString;
  Data.Text := f.ReadAnsiString;
  tag := f.ReadQWord;
  f_block_id := f.ReadDWord;
  fx := f.ReadDWord;
  fy := f.ReadDWord;
  fwidth := f.ReadDWord;
  fheight := f.ReadDWord;
  use_custom_background_color := f.readbyte = 1;
  if use_custom_background_color then custom_background_color := f.ReadDWord;
  use_custom_text_color := f.readByte = 1;
  if use_custom_text_color then custom_text_color := f.ReadDWord;

  ShowHeader := f.readbyte = 1;
  drag_body := f.readbyte = 1;
  AutoSize := f.readbyte = 1;
  auto_side := f.readbyte = 1;
  f_auto_side_distance := f.readWord;
end;

procedure t_diagram_block.render;
var
  c: TCanvas;
  oldbgc: TColor;
  oldfontcolor: TColor;
  render_original: boolean;

  cr, tr: TRect;

  pp: pbyte;
begin

  cr.Left := 0;
  cr.Top := 0;
  cr.Width := 0;
  cr.Height := 0;
  tr.left := 0;
  tr.top := 0;
  tr.Width := 0;
  tr.Height := 0;

  if hasChanged
  {$ifdef windows}
 or (config.use_open_gl and (ftexture=0)) 
  {$endif}
  then
  begin

    if cached_block = nil then
    begin
      cached_block := tbitmap.Create;
      cached_block.Width := Width;
      cached_block.Height := Height;
      cached_block.PixelFormat := pf32bit;
    end;

    if cached_block.Width <> Width then cached_block.Width := Width;
    if cached_block.Height <> Height then cached_block.Height := Height;

    c := cached_block.Canvas;
    cached_block.Canvas.brush.Assign(config.canvas.brush);
    cached_block.Canvas.pen.Assign(config.canvas.pen);
    cached_block.Canvas.font.Assign(config.canvas.font);

    oldbgc := c.brush.color;
    c.brush.color := BackgroundColor;

    c.FillRect(0, 0, Width, Height);
    c.Rectangle(0, 0, Width, Height);

    if fShowHeader then
    begin
      if (captionheight = 0) then
        captionheight := c.GetTextHeight('XxYyJjQq') + 4;

      c.Rectangle(0, 0, Width, captionheight);
    end
    else
      captionheight := 0;

    oldfontcolor := c.font.color;
    c.font.color := TextColor;

    if fShowHeader then
    begin
      render_original := True;
      if assigned(f_on_render_header) then
        f_on_render_header(self, rect(0, 0, Width - 1, captionheight), True, render_original);

      if render_original then
      begin
        cr := render_formatted_text(c, rect(0, 0, Width - 1, captionheight), 1, 0, Caption);
        if assigned(f_on_render_header) then
          f_on_render_header(self, rect(0, 0, Width - 1, captionheight), False, render_original);
      end;
    end;

    render_original := True;
    if assigned(f_on_render_body) then
      f_on_render_body(self, rect(0, 0, Width - 1, captionheight), True, render_original);

    if render_original then
    begin
      tr := render_formatted_text(c, rect(0, captionheight, Width - 1, Height - 2), 1,
        captionheight, Data.Text);
      if assigned(f_on_render_body) then
        f_on_render_body(self, rect(0, 0, Width - 1, captionheight), False, render_original);
    end;

    preferedwidth := cr.Width;
    if preferedwidth < tr.Width then preferedwidth := tr.Width;

    prefered_height := captionheight + tr.Height;

    c.font.color := oldfontcolor;
    c.brush.color := oldbgc;

    haschanged := False;

    {$ifdef windows}
    if config.use_open_gl and (width>0) and (height>0) then
    begin
      if ftexture=0 then
        glGenTextures(1, @ftexture);

      glBindTexture(GL_TEXTURE_2D, ftexture);
      glActiveTexture(GL_TEXTURE0);

      pp:=cached_block.RawImage.Data;
      glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, cached_block.Width, cached_block.height, 0, GL_BGRA,  GL_UNSIGNED_BYTE, pp);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
      glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    end;
    {$endif}
  end;

  {$ifdef windows}
  if config.use_open_gl then
  begin
    if ftexture=0 then
    begin
      haschanged:=true;
      exit;
    end;

    glBindTexture(GL_TEXTURE_2D, ftexture);
    glActiveTexture(GL_TEXTURE0);

    glColor3f(1,1,1);

    glScalef(config.zoom, config.zoom,1);
    glTranslatef(-config.scrollx,-config.scrolly,0);

    glBegin(GL_QUADS);

    glTexCoord2f(0,0);
    glVertex2f(x,y);

    glTexCoord2f(0,1);
    glVertex2f(x,y+height);

    glTexCoord2f(1,1);
    glVertex2f(x+width,y+height);

    glTexCoord2f(1,0);
    glVertex2f(x+width,y);

    glEnd();

    glLoadIdentity();

  end
  else
  {$endif}
  begin
    config.canvas.StretchDraw(rect(trunc((x - config.scrollx) * config.zoom), trunc(
      (y - config.scrolly) * config.zoom), ceil(((x - config.scrollx) + Width) * config.zoom), ceil(
      ((y - config.scrolly) + Height) * config.zoom)), cached_block);

  end;
end;

function t_diagram_block.getData: TStrings;
begin
  Result := Data;
end;

procedure t_diagram_block.setData(s: TStrings);
begin
  Data.Clear;
  Data.Assign(s);
  hasChanged := True;
end;

procedure t_diagram_block.dblClick(xpos, ypos: integer);
begin
  if assigned(f_on_double_click_body) and is_inside_body(xpos, ypos) then
    f_on_double_click_body(self)
  else
  if assigned(f_on_double_click_header) and is_inside_header(xpos, ypos) then
    f_on_double_click_header(self);

end;

function t_diagram_block.getRect: trect;
begin
  Result.Left := x;
  Result.top := y;
  Result.Right := x + Width;
  Result.Bottom := y + Height;
end;

procedure t_diagram_block.setRect(r: trect);
begin
  x := r.left;
  y := r.top;
  Width := r.Width;
  Height := r.Height;
end;

function t_diagram_block.overlaps_with(other_block: t_diagram_block): boolean;
var
  r1, r2: Trect;
begin
  r1 := block_rect;
  r2 := other_block.block_rect;
  Result := r1.IntersectsWith(r2);
end;

function t_diagram_block.is_inside_header(xpos, ypos: integer): boolean;
var
  headerrect: trect;
begin
  headerrect := rect(x, y, x + Width, y + captionheight);
  Result := PtInRect(headerrect, point(xpos, ypos));
end;

function t_diagram_block.is_inside_body(xpos, ypos: integer): boolean;
var
  bodyrect: trect;
begin
  bodyrect := rect(x, y + captionheight, x + Width, y + Height);
  Result := PtInRect(bodyrect, point(xpos, ypos));
end;

function t_diagram_block.IsInside(xpos, ypos: integer): boolean;
var
  r: trect;
begin
  r := rect(x, y, x + Width, y + Height);
  Result := PtInRect(r, point(xpos, ypos));
end;

function t_diagram_block.is_at_border(xpos, ypos: integer;
  out side: t_diagram_block_side): boolean;
var
  borderthickness: integer;
begin
  Result := False;
  borderthickness := 3;

  if not PtInRect(rect(x - borderthickness, y - borderthickness, x + Width + borderthickness,
    y + Height + borderthickness), point(xpos, ypos)) then exit;

  if PtInRect(rect(x - borderthickness, y - borderthickness, x + borderthickness, y + borderthickness),
    point(xpos, ypos)) then
  begin
    side := dbs_top_left;
    exit(True);
  end;

  if PtInRect(rect(x + Width - borderthickness, y - borderthickness,
    x + Width + borderthickness, y + borderthickness), point(xpos, ypos)) then
  begin
    side := dbs_top_right;
    exit(True);
  end;

  if PtInRect(rect(x - borderthickness, y + Height - borderthickness,
    x + borderthickness, y + Height + borderthickness), point(xpos, ypos)) then
  begin
    side := dbs_bottom_left;
    exit(True);
  end;

  if PtInRect(rect(x + Width - borderthickness, y + Height - borderthickness,
    x + Width + borderthickness, y + Height + borderthickness), point(xpos, ypos)) then
  begin
    side := dbs_bottom_right;
    exit(True);
  end;

  if PtInRect(rect(x, y - borderthickness, x + Width, y + borderthickness), point(xpos, ypos)) then
  begin
    side := dbsTop;
    exit(True);
  end;

  if PtInRect(rect(x + Width - borderthickness, y, x + Width + borderthickness, y + Height),
    point(xpos, ypos)) then
  begin
    side := dbsRight;
    exit(True);
  end;

  if PtInRect(rect(x, y + Height - borderthickness, x + Width, y + Height + borderthickness),
    point(xpos, ypos)) then
  begin
    side := dbsBottom;
    exit(True);
  end;

  if PtInRect(rect(x - borderthickness, y, x + borderthickness, y + Height), point(xpos, ypos)) then
  begin
    side := dbsLeft;
    exit(True);
  end;
end;

function t_diagram_block.get_closest_side_descriptor(xpos, ypos: integer):
t_diagram_block_side_descriptor;
var
  r: t_diagram_block_side_descriptor;

  cx, cy: integer;

  p: tpoint;
  closestpointdistance: ValReal;
  distance: ValReal;
begin
  r.block := self;
  r.sideposition := 0;
  cx := x + Width div 2;
  cy := y + Height div 2;

  if ypos < y then
  begin

    if xpos < x then
    begin

      r.side := dbs_top_left;
    end
    else
    if xpos > x + Width then
    begin

      r.side := dbs_top_right;
    end
    else
    begin

      r.side := dbsTop;
      r.sideposition := xpos - cx;
    end;
  end
  else
  if ypos > y + Height then
  begin

    if xpos < x then
    begin

      r.side := dbs_bottom_left;
    end
    else
    if xpos > x + Width then
    begin

      r.side := dbs_bottom_right;
    end
    else
    begin

      r.side := dbsBottom;
      r.sideposition := xpos - cx;
    end;
  end
  else
  begin

    if xpos < x then
    begin

      r.side := dbsLeft;
      r.sideposition := ypos - cy;
    end
    else
    if xpos > x + Width then
    begin

      r.side := dbsRight;
      r.sideposition := ypos - cy;
    end
    else
    begin

      p := point(xpos, ypos);
      closestpointdistance := point(xpos, y).Distance(p);
      r.side := dbsTop;
      r.sideposition := xpos - cx;

      distance := point(x + Width, y).Distance(p);
      if distance < closestpointdistance then
      begin
        closestpointdistance := distance;
        r.side := dbs_top_right;
        r.sideposition := 0;
      end;

      distance := point(x + Width, ypos).Distance(p);
      if distance < closestpointdistance then
      begin
        closestpointdistance := distance;
        r.side := dbsRight;
        r.sideposition := ypos - cy;
      end;

      distance := point(x + Width, y + Height).Distance(p);
      if distance < closestpointdistance then
      begin
        closestpointdistance := distance;
        r.side := dbs_bottom_right;
        r.sideposition := 0;
      end;

      distance := point(xpos, y + Height).Distance(p);
      if distance < closestpointdistance then
      begin
        closestpointdistance := distance;
        r.side := dbsBottom;
        r.sideposition := xpos - cx;
      end;

      distance := point(x, y + Height).Distance(p);
      if distance < closestpointdistance then
      begin
        closestpointdistance := distance;
        r.side := dbs_bottom_right;
        r.sideposition := 0;
      end;

      distance := point(x, ypos).Distance(p);
      if distance < closestpointdistance then
      begin
        closestpointdistance := distance;
        r.side := dbsLeft;
        r.sideposition := ypos - cy;
      end;

      distance := point(x, y).Distance(p);
      if distance < closestpointdistance then
      begin
        closestpointdistance := distance;
        r.side := dbs_top_left;
        r.sideposition := 0;
      end;
    end;
  end;

  Result := r;
end;

function t_diagram_block.get_connect_position(side: t_diagram_block_side;
  position: integer = 0): tpoint;
var
  hc, vc: integer;
begin
  Result.x := 0;
  Result.y := 0;

  case side of
    dbs_top_left: exit(point(x, y));
    dbsTop:
    begin
      hc := Width div 2;
      if (abs(position) > hc) then
      begin
        if position > 0 then position := hc
        else
          position := -hc;
      end;

      exit(point(x + hc + position, y));
    end;

    dbs_top_right: exit(point(x + Width, y));

    dbsRight:
    begin
      vc := Height div 2;
      if (abs(position) > vc) then
      begin
        if position > 0 then position := vc
        else
          position := -vc;
      end;
      exit(point(x + Width, y + vc + position));
    end;

    dbs_bottom_right: exit(point(x + Width, y + Height));

    dbsBottom:
    begin
      hc := Width div 2;
      if (abs(position) > hc) then
      begin
        if position > 0 then position := hc
        else
          position := -hc;
      end;

      exit(point(x + hc + position, y + Height));
    end;

    dbs_bottom_left: exit(point(x, y + Height));

    dbsLeft:
    begin
      vc := Height div 2;
      if (abs(position) > vc) then
      begin
        if position > 0 then position := vc
        else
          position := -vc;
      end;
      exit(point(x, y + vc + position));
    end;
  end;
end;

procedure t_diagram_block.resize(xpos, ypos: integer; side: t_diagram_block_side);
var
  d: integer;

  procedure resize_left;
  begin
    if xpos >= (x + Width - 1) then xpos := x + Width - 1;
    d := xpos - x;
    Width := Width - d;
    x := xpos;
  end;

  procedure resize_top;
  begin
    if ypos >= (y + Height - captionheight - 1) then ypos := y + Height - captionheight - 1;
    d := ypos - y;
    Height := Height - d;
    y := ypos;
  end;

  procedure resize_right;
  begin
    Width := xpos - x;
    if Width < 1 then Width := 1;
  end;

  procedure resize_bottom;
  begin
    Height := ypos - y;
    if Height < captionheight then Height := captionheight;
  end;

begin
  case side of
    dbs_top_left:
    begin
      resize_left;
      resize_top;
    end;

    dbsTop: resize_top;
    dbs_top_right:
    begin
      resize_top;
      resize_right;
    end;

    dbsRight: resize_right;
    dbs_bottom_right:
    begin
      resize_bottom;
      resize_right;
    end;

    dbsBottom: resize_bottom;
    dbs_bottom_left:
    begin
      resize_bottom;
      resize_left;
    end;

    dbsLeft: resize_left;
  end;

end;

procedure t_diagram_block.createBlock(graph_config: t_diagram_config);
begin
  fShowHeader := True;
  Data := TStringList.Create;
  Data.OnChange := @DataChange;

  config := graph_config;
  x := 0;
  y := 0;
  Width := 100;
  Height := 100;
end;

constructor t_diagram_block.Create(graph_config: t_diagram_config);
begin
  createBlock(graph_config);
end;

constructor t_diagram_block.createFromStream(graph_config: t_diagram_config; f: TStream);
begin
  createBlock(graph_config);
  loadFromStream(f);
end;

destructor t_diagram_block.Destroy;
begin
  if assigned(OnDestroy) then
    OnDestroy(self);

  if Data <> nil then
    FreeAndNil(Data);

  if cached_block <> nil then
    FreeAndNil(cached_block);

  inherited Destroy;
end;

end.
