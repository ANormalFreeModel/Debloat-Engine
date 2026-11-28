unit diagramlink;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, Graphics, DiagramTypes,
  Diagramblock{$ifdef windows}, gl, glu, GLext{$endif}, betterControls;

type

  t_diagram_link = class
  private
    config: t_diagram_config;
    origin: t_diagram_block_side_descriptor;
    destination: t_diagram_block_side_descriptor;
    points: array of tpoint;

    use_custom_color: boolean;
    f_custom_color: TColor;

    use_custom_line_thickness: boolean;
    f_custom_line_thickness: integer;

    use_custom_arrow_styles: boolean;
    f_custom_arrow_styles: t_arrow_styles;

    use_custom_arrow_size: boolean;
    f_custom_arrow_size: integer;

    fName: string;

    fmaxx: integer;
    fmaxy: integer;

    fOnDblClick: TNotifyEvent;
    fOnDestroy: TNotifyEvent;
    ftag: qword;

    function get_y_pos_from_x(x: single; linestart: tpoint; lineend: tpoint): double;
    function get_x_pos_from_y(y: single; linestart: tpoint; lineend: tpoint): double;

    function getCenterPoint(linestart: tpoint; lineend: tpoint): tpoint;

    function pt_in_line(pt: tpoint; linestart: tpoint; lineend: tpoint): boolean;
    function getLineColor: TColor;
    procedure set_line_color(c: TColor);
    function get_line_thickness: integer;
    procedure set_line_thickness(i: integer);
    function get_arrow_styles: t_arrow_styles;
    procedure set_arrow_styles(s: t_arrow_styles);

    function get_arrow_size: integer;
    procedure set_arrow_size(i: integer);

    function getAngle(originpoint: TPoint; destinationpoint: TPoint): single;
    procedure draw_plot_point(point: TPoint);
    procedure DrawArrow(originpoint: TPoint; rot: single; center_adjust: tpoint);

    procedure draw_arrow_in_center;
    function zoompoint(p: tpoint): TPoint;
  public
    procedure render;

    procedure create_point(p: tpoint; insertAt: integer = -1);
    function is_over_line(x, y: integer): boolean;
    function is_at_attach_point(x, y: integer; out bsd: t_diagram_block_side_descriptor): boolean;
    function get_point_index_at(x, y: integer): integer;
    function getPoint(index: integer): TPoint;
    function getPointCount: integer;

    function has_link_to_block(b: t_diagram_block): boolean;
    procedure update_point_position(index: integer; newpos: TPoint);

    procedure update_side(descriptor: t_diagram_block_side_descriptor);

    procedure remove_all_plot_points;
    procedure ResetToDefault;

    function get_origin_descriptor: t_diagram_block_side_descriptor;
    function get_destination_descriptor: t_diagram_block_side_descriptor;

    procedure set_origin_descriptor(d: t_diagram_block_side_descriptor);
    procedure set_destination_descriptor(d: t_diagram_block_side_descriptor);

    procedure saveToStream(f: tstream);
    procedure loadFromStream(f: tstream; blocks: TList);

    property plot_points[index: integer]: TPoint read getPoint write update_point_position;
    property OnDestroy: TNotifyEvent read fOnDestroy write fOnDestroy;
    constructor Create(diagram_config: t_diagram_config;
      _origin, _destination: t_diagram_block_side_descriptor);
    constructor createFromStream(diagram_config: t_diagram_config; f: tstream; blocks: TList);
    destructor Destroy; override;
  published
    property origin_block: t_diagram_block read origin.Block write origin.block;
    property destination_block: t_diagram_block read destination.Block write destination.block;
    property PointCount: integer read getPointCount;
    property LineColor: TColor read getLineColor write set_line_color;
    property line_thickness: integer read get_line_thickness write set_line_thickness;
    property arrow_styles: t_arrow_styles read get_arrow_styles write set_arrow_styles;
    property ArrowSize: integer read get_arrow_size write set_arrow_size;
    property Name: string read fName write fName;
    property maxx: integer read fmaxx;
    property maxy: integer read fmaxy;
    property OnDblClick: TNotifyEvent read fOnDblClick write fOnDblClick;
    property Tag: qword read ftag write ftag;
  end;

implementation

uses Math, types, typinfo;

var
  plot_point_vertices: array [0..3] of array [0..1] of single;
  plot_point_indices: array [0..3] of word;

function t_diagram_link.get_line_thickness: integer;
begin
  if use_custom_line_thickness then
    Result := f_custom_line_thickness
  else
    Result := config.line_thickness;
end;

procedure t_diagram_link.set_line_thickness(i: integer);
begin
  f_custom_line_thickness := i;
  use_custom_line_thickness := True;
end;

function t_diagram_link.getLineColor: TColor;
begin
  if use_custom_color then
    Result := f_custom_color
  else
    Result := config.LineColor;
end;

procedure t_diagram_link.set_line_color(c: TColor);
begin
  f_custom_color := c;
  use_custom_color := True;
end;

function t_diagram_link.get_arrow_styles: t_arrow_styles;
begin
  if use_custom_arrow_styles then
    Result := f_custom_arrow_styles
  else
    Result := config.arrow_styles;
end;

procedure t_diagram_link.set_arrow_styles(s: t_arrow_styles);
begin
  f_custom_arrow_styles := s;
  use_custom_arrow_styles := True;
end;

function t_diagram_link.get_arrow_size: integer;
begin
  if use_custom_arrow_styles then
    Result := f_custom_arrow_size
  else
    Result := config.arrowSize;
end;

procedure t_diagram_link.set_arrow_size(i: integer);
begin
  f_custom_arrow_size := i;
  use_custom_arrow_size := True;
end;

function t_diagram_link.get_y_pos_from_x(x: single; linestart: tpoint; lineend: tpoint): double;
var
  deltax, deltay: integer;
  slope: double;
begin
  deltax := lineend.x - linestart.x;
  deltay := lineend.y - linestart.y;

  if deltax = 0 then
    Result := infinity
  else
  begin
    slope := deltay / deltax;
    Result := slope * double(x - linestart.x) + double(linestart.y);
  end;
end;

function t_diagram_link.get_x_pos_from_y(y: single; linestart: tpoint; lineend: tpoint): double;
var
  deltax, deltay: integer;
  slope: double;
begin
  deltax := lineend.x - linestart.x;
  deltay := lineend.y - linestart.y;

  if deltay = 0 then
    Result := Infinity
  else
  begin
    slope := deltax / deltay;
    Result := slope * double(y - linestart.y) + double(linestart.x);
  end;

end;

function t_diagram_link.getCenterPoint(linestart: tpoint; lineend: tpoint): tpoint;
var
  x1, x2, y1, y2: integer;
  _x: single;
  _y: single;
begin
  x1 := min(linestart.x, lineend.x);
  x2 := max(linestart.x, lineend.x);

  _x := single(x1) + (single(x2 - x1) / 2);
  Result.x := trunc(_x);

  y1 := min(linestart.y, lineend.y);
  y2 := max(linestart.y, lineend.y);

  _y := single(y1) + (single(y2 - y1) / 2);
  Result.y := trunc(_y);
end;

function t_diagram_link.pt_in_line(pt: tpoint; linestart: tpoint; lineend: tpoint): boolean;
var
  r: trect;
  a: double;

  y, y2: double;
  t: double;
begin
  Result := False;

  r := trect.Create(linestart, lineend, True);

  a := config.line_thickness * 1.2;
  if a = 0 then a := 1;

  if inrange(pt.x, r.Left - a, r.Right + a) and (inrange(pt.y, r.top - a, r.bottom + a)) then
  begin
    y := get_y_pos_from_x(floor(pt.x - a), linestart, lineend);
    y2 := get_y_pos_from_x(ceil(pt.x + a), linestart, lineend);

    get_x_pos_from_y(pt.y, linestart, lineend);

    if y > y2 then
    begin
      t := y;
      y := y2;
      y2 := t;
    end;

    if (y = Infinity) or (y2 = Infinity) then exit(True);

    Result := inrange(double(pt.y), y - a, y2 + a);
  end;

end;

function t_diagram_link.getAngle(originpoint: TPoint; destinationpoint: TPoint): single;
var
  dx, dy: integer;
begin
  dx := destinationpoint.x - originpoint.x;
  dy := destinationpoint.y - originpoint.y;

  Result := arctan2(dy, dx);
end;

procedure t_diagram_link.draw_plot_point(point: TPoint);
var
  c: TCanvas;
  oldbc: TColor;
  pps: single;
begin
  {$ifdef windows}
  if config.use_open_gl then
  begin
    glColor3ub(255,0,0);

    if config.can_usebuffers then
    begin
      if config.plotpointvertexbuf=0 then
      begin
        glGenBuffers(1,@config.plotpointvertexbuf);
        glBindBuffer(GL_ARRAY_BUFFER, config.plotpointvertexbuf);

        pps:=(config.plot_point_size / 2);
        plot_point_vertices[0][0]:=-pps;
        plot_point_vertices[0][1]:=-pps;

        plot_point_vertices[1][0]:=+pps;
        plot_point_vertices[1][1]:=-pps;

        plot_point_vertices[2][0]:=+pps;
        plot_point_vertices[2][1]:=+pps;

        plot_point_vertices[3][0]:=-pps;
        plot_point_vertices[3][1]:=+pps;
        glBufferData(GL_ARRAY_BUFFER,4*2*sizeof(single), @plot_point_vertices[0], GL_STATIC_DRAW);

        glGenBuffers(1,@config.plotpointindexbuf);
        glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, config.plotpointindexbuf);
        plot_point_indices[0]:=0;
        plot_point_indices[1]:=1;
        plot_point_indices[2]:=2;
        plot_point_indices[3]:=3;
        glBufferData(GL_ELEMENT_ARRAY_BUFFER, sizeof(WORD)*4, @plot_point_indices[0], GL_STATIC_DRAW);
      end;

      glBindBuffer(GL_ARRAY_BUFFER, config.plotpointvertexbuf);
      glEnableClientState ( GL_VERTEX_ARRAY );
      glVertexPointer(2,GL_FLOAT,0,nil);

      glTranslatef(point.x,point.y,0);
      glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, config.plotpointindexbuf);
      glDrawRangeElements(GL_QUADS,0,3,4,GL_UNSIGNED_SHORT,nil);
      glLoadIdentity;
    end
    else
    begin
      pps:=(config.plot_point_size / 2);
      glBegin(GL_QUADS);
      glVertex2f(point.x-pps, point.y-pps);
      glVertex2f(point.x+pps, point.y-pps);
      glVertex2f(point.x+pps, point.y+pps);
      glVertex2f(point.x-pps, point.y+pps);
      glEnd;
    end;

  end
  else
  {$endif}
  begin
    c := config.canvas;
    oldbc := c.Brush.Color;
    c.Brush.Color := clred;
    c.FillRect(point.x - trunc((config.plot_point_size / 2) * config.zoom), point.y - trunc(
      (config.plot_point_size / 2) * config.zoom), point.x + ceil(
      (config.plot_point_size / 2) * config.zoom), point.y + ceil((config.plot_point_size / 2) * config.zoom));
    c.brush.color := oldbc;
  end;
end;

const
  arrow: array [0..2] of TPoint = (
    (x: -5; y: -5),
    (x: 5; y: 0),
    (x: -5; y: 5));

procedure t_diagram_link.DrawArrow(originpoint: TPoint; rot: single; center_adjust: TPoint);
var
  c: tcanvas;

  r: float;
  p: float;

  arr: array [0..2] of tpoint;

  i: integer;

  _r, _g, _b: byte;

  sizescale: single;
begin

  sizescale := 1;

  if ArrowSize <> 5 then
    sizescale := arrowsize / 5;

  {$ifdef windows}
  if config.use_open_gl then
  begin

    glLoadIdentity;

    glTranslatef(originpoint.x,originpoint.y,0);
    glRotatef(radtodeg(rot),0,0,1);
    glTranslatef(center_adjust.x,center_adjust.y,0);
    glScalef(config.zoom,config.zoom,1);

    RedGreenBlue(linecolor,_r,_g,_b);

    glColor3f(_r/255,_g/255,_b/255);
    glBegin(GL_TRIANGLES);
    glVertex2f(arrow[0].x, arrow[0].y);
    glVertex2f(arrow[1].x, arrow[1].y);
    glVertex2f(arrow[2].x, arrow[2].y);

    glEnd;

    glBegin(GL_LINE_STRIP);
    glVertex2f(arrow[0].x, arrow[0].y);
    glVertex2f(arrow[1].x, arrow[1].y);
    glVertex2f(arrow[2].x, arrow[2].y);
    glVertex2f(arrow[0].x, arrow[0].y);
    glEnd;
    glLoadIdentity;
  end
  else
  {$endif}
  begin
    c := config.canvas;
    arr := arrow;

    for i := 0 to 2 do
    begin
      if sizescale <> 1 then
      begin
        arr[i].x := ceil(arr[i].x * sizescale);
        arr[i].y := ceil(arr[i].y * sizescale);
      end;

      r := sqrt(sqr(arr[i].X + center_adjust.x) + sqr(arr[i].Y + center_adjust.y));
      p := rot + arcTan2(arr[i].Y + center_adjust.y, arr[i].X + center_adjust.x);
      arr[i].X := Round(r * cos(p) * config.zoom) + originpoint.x;
      arr[i].Y := Round(r * sin(p) * config.zoom) + originpoint.y;
    end;

    c.Polygon(arr);
  end;
end;

procedure t_diagram_link.draw_arrow_in_center;
var
  linelist: array of record
    p1, p2: tpoint;
    end;
  originpoint: TPoint;
  destinationpoint: tpoint;

  totallength: single;
  halflength: single;
  temp: single;

  distancetogoback: single;

  deltax, deltay: single;
  angle: single;

  xpos, ypos: single;
  i: integer;

  adjust: Tpoint;
begin
  adjust.x := config.scrollx;
  adjust.y := config.scrolly;

  originpoint := origin.block.get_connect_position(origin.side, origin.sideposition);
  destinationpoint := destination.block.get_connect_position(destination.side,
    destination.sideposition);

  setlength(linelist, 1 + length(points));
  linelist[0].p1 := originpoint;

  for i := 0 to length(points) - 1 do
  begin
    linelist[i].p2 := points[i];
    linelist[i + 1].p1 := points[i];
  end;

  linelist[length(linelist) - 1].p2 := destinationpoint;

  totallength := 0;
  for i := 0 to length(linelist) - 1 do
    totallength := totallength + linelist[i].p1.Distance(linelist[i].p2);

  temp := 0;
  halflength := totallength / 2;
  for i := 0 to length(linelist) - 1 do
  begin
    temp := temp + linelist[i].p1.Distance(linelist[i].p2);
    if temp > halflength then
    begin
      distancetogoback := temp - halflength;

      deltax := linelist[i].p1.x - linelist[i].p2.x;
      deltay := linelist[i].p1.y - linelist[i].p2.y;

      if deltax = 0 then exit;
      if deltay = 0 then exit;

      angle := arctan(deltay / deltax);

      if deltax < 0 then
        xpos := cos(angle) * distancetogoback
      else
        xpos := cos(angle) * -distancetogoback;

      ypos := get_y_pos_from_x(linelist[i].p2.x - xpos, linelist[i].p1, linelist[i].p2);
      if ypos = Infinity then ypos := linelist[i].p2.y;

      drawArrow(zoompoint(point(linelist[i].p2.x - trunc(xpos), trunc(ypos)) - adjust),
        getAngle(zoompoint(linelist[i].p1 - adjust), zoompoint(linelist[i].p2 - adjust)), point(0, 0));

      exit;

    end;
  end;
end;

function t_diagram_link.zoompoint(p: tpoint): TPoint;
begin
  Result := point(ceil(p.x * config.zoom), ceil(p.y * config.zoom));
end;

procedure t_diagram_link.render;
var
  oldw: integer;
  oldc: tcolor;
  oldbc: tcolor;
  i: integer;
  c: TCanvas;

  originpoint: tpoint;
  destinationpoint: tpoint;

  directionpoint: TPoint;

  p1, p2: tpoint;

  mx, my: integer;

  adjust: Tpoint;
  r, g, b: byte;
  {$IFDEF windows}
 t: TColorref; 
  {$ENDIF}
begin
  adjust.x := config.scrollx;
  adjust.y := config.scrolly;

  {$ifdef windows}
  if config.use_open_gl then
  begin
    RedGreenBlue(linecolor,r,g,b);
    glColor3ub(r,g,b);
    glLineWidth(line_thickness*config.zoom);
    oldw:=0;
    oldc:=0;
    c:=nil;
  end
  else
  {$endif}
  begin
    c := config.canvas;

    oldw := c.pen.Width;
    oldc := c.pen.color;

    c.pen.Width := ceil(line_thickness * config.zoom);
    c.pen.color := LineColor;
  end;

  originpoint := origin.block.get_connect_position(origin.side, origin.sideposition);
  destinationpoint := destination.block.get_connect_position(destination.side,
    destination.sideposition);

  mx := originpoint.x;
  my := originpoint.y;

  mx := max(mx, destinationpoint.x);
  my := max(my, destinationpoint.y);

  {$ifdef windows}
  if config.use_open_gl then
  begin
    glBegin(GL_LINE_STRIP);
    glVertex2f((originpoint.x-config.scrollx)*config.zoom, (originpoint.y-config.scrolly)*config.zoom);
  end
  else
  {$endif}
  begin
    c.PenPos := zoompoint(originpoint - adjust);
  end;

  for i := 0 to Length(points) - 1 do
  begin
    mx := max(mx, points[i].x);
    my := max(my, points[i].y);

    {$ifdef windows}
    if config.use_open_gl then
      glVertex2f((points[i].x-config.scrollx)*config.zoom, (points[i].y-config.scrolly)*config.zoom)
    else
    {$endif}
    c.LineTo(zoompoint(points[i] - adjust));
  end;

  fmaxx := mx;
  fmaxy := my;

  {$IFDEF windows}
  if config.use_open_gl then
  begin
    glVertex2f((destinationpoint.x-config.scrollx)*config.zoom, (destinationpoint.y-config.scrolly)*config.zoom);

    glEnd;
  end
  else
  {$ENDIF}
  c.LineTo(zoompoint(destinationpoint - adjust));

  if config.draw_plot_points then
    for i := 0 to length(points) - 1 do
      draw_plot_point(zoompoint(points[i] - adjust));

  if as_origin in arrow_styles then
  begin
    if Length(points) > 0 then
      directionpoint := points[0]
    else
      directionpoint := destinationpoint;

    drawArrow(zoompoint(originpoint - adjust),
      getAngle(zoompoint(originpoint - adjust), zoompoint(directionpoint - adjust)), point(5, 0));
  end;

  if as_destination in arrow_styles then
  begin
    if Length(points) > 0 then
      directionpoint := points[length(points) - 1]
    else
      directionpoint := originpoint;

    drawArrow(zoompoint(destinationpoint - adjust),
      getAngle(zoompoint(directionpoint - adjust), zoompoint(destinationpoint - adjust)), point(-5, 0));
  end;

  if as_points in arrow_styles then
  begin
    for i := 0 to length(points) - 1 do
    begin
      if i < length(points) - 1 then
        directionpoint := points[i + 1]
      else
        directionpoint := destinationpoint;

      drawArrow(zoompoint(points[i] - adjust),
        getAngle(zoompoint(points[i] - adjust), zoompoint(directionpoint - adjust)), point(0, 0));
    end;
  end;

  if as_center_between_points in arrow_styles then
  begin
    p1 := zoompoint(originpoint - adjust);

    for i := 0 to length(points) - 1 do
    begin
      p2 := zoompoint(points[i] - adjust);
      drawArrow(getCenterPoint(p1, p2), getAngle(p1, p2), point(0, 0));

      p1 := p2;
    end;
    p2 := zoompoint(destinationpoint - adjust);
    drawArrow(getCenterPoint(p1, p2), getAngle(p1, p2), point(0, 0));

  end;

  if as_center in arrow_styles then
  begin

    draw_arrow_in_center;
  end;

  {$IFDEF windows}
  if not config.use_open_gl then
  begin
    c.pen.Width:=oldw;
    c.pen.color:=oldc;
  end;
  {$ENDIF}
end;

function t_diagram_link.is_over_line(x, y: integer): boolean;
var
  i: integer;
  start: tpoint;
  dest: tpoint;
begin
  start := origin.block.get_connect_position(origin.side, origin.sideposition);
  for i := 0 to length(points) - 1 do
  begin
    dest := points[i];
    if pt_in_line(point(x, y), start, dest) then exit(True);
    start := dest;
  end;

  dest := destination.block.get_connect_position(destination.side, destination.sideposition);
  Result := pt_in_line(point(x, y), start, dest);
end;

function t_diagram_link.is_at_attach_point(x, y: integer;
  out bsd: t_diagram_block_side_descriptor): boolean;
var
  ap: Tpoint;
begin
  ap := origin.block.get_connect_position(origin.side, origin.sideposition);
  if ap.Distance(point(x, y)) <= config.plot_point_size then
  begin
    bsd := origin;
    exit(True);
  end;

  ap := destination.block.get_connect_position(destination.side, destination.sideposition);
  if ap.Distance(point(x, y)) <= config.plot_point_size then
  begin
    bsd := destination;
    exit(True);
  end;

  exit(False);
end;

function t_diagram_link.get_point_index_at(x, y: integer): integer;
var
  p: tpoint;
  i: integer;
begin
  p.x := x;
  p.y := y;

  Result := -1;
  for i := 0 to length(points) - 1 do
  begin
    if p.distance(points[i]) <= config.plot_point_size then
      exit(i);
  end;
end;

procedure t_diagram_link.create_point(p: tpoint; insertAt: integer = -1);
var
  i: integer;
  start: tpoint;
  dest: tpoint;
  index: integer;
begin
  if insertat = -1 then
  begin

    for i := 0 to length(points) - 1 do
      if points[i].Distance(p) < (config.line_thickness * 2) then exit;

    index := -1;
    start := origin.block.get_connect_position(origin.side, origin.sideposition);
    for i := 0 to length(points) - 1 do
    begin
      dest := points[i];
      if pt_in_line(p, start, dest) then
      begin
        index := i;
        break;
      end;
      start := dest;
    end;

    if index = -1 then
    begin
      dest := destination.block.get_connect_position(destination.side, destination.sideposition);
      if pt_in_line(p, start, dest) then
        index := length(points);
    end;

    if index = -1 then exit;

  end
  else
  begin
    index := insertAt;
    if index > length(points) then
      index := length(points);
  end;

  setlength(points, length(points) + 1);
  for i := length(points) - 1 downto index + 1 do
    points[i] := points[i - 1];

  points[index] := p;
end;

procedure t_diagram_link.remove_all_plot_points;
begin
  setlength(points, 0);
end;

function t_diagram_link.getPointCount: integer;
begin
  Result := length(points);
end;

procedure t_diagram_link.update_point_position(index: integer; newpos: TPoint);
begin
  if (index < 0) or (index >= length(points)) then exit;

  points[index] := newpos;
end;

function t_diagram_link.getPoint(index: integer): tpoint;
begin
  if (index < 0) or (index >= length(points)) then raise Exception.Create('Index out of bounds');

  Result := points[index];
end;

procedure t_diagram_link.update_side(descriptor: t_diagram_block_side_descriptor);
begin
  if descriptor.block = origin.block then
  begin
    origin.side := descriptor.side;
    origin.sideposition := descriptor.sideposition;
  end
  else if descriptor.block = destination.block then
  begin
    destination.side := descriptor.side;
    destination.sideposition := descriptor.sideposition;
  end;
end;

procedure t_diagram_link.ResetToDefault;
begin
  use_custom_color := False;
  use_custom_line_thickness := False;
  use_custom_arrow_styles := False;
end;

function t_diagram_link.has_link_to_block(b: t_diagram_block): boolean;
begin
  Result := (b = origin.block) or (b = destination.block);
end;

function t_diagram_link.get_origin_descriptor: t_diagram_block_side_descriptor;
begin
  Result := origin;
end;

procedure t_diagram_link.set_origin_descriptor(d: t_diagram_block_side_descriptor);
begin
  origin := d;
end;

function t_diagram_link.get_destination_descriptor: t_diagram_block_side_descriptor;
begin
  Result := destination;
end;

procedure t_diagram_link.set_destination_descriptor(d: t_diagram_block_side_descriptor);
begin
  destination := d;
end;

procedure t_diagram_link.saveToStream(f: tstream);
var
  i: integer;
begin
  f.WriteAnsiString('LNK');

  f.WriteAnsiString(fname);

  f.WriteDWord(origin.block.BlockID);
  f.WriteByte(integer(origin.side));
  f.WriteDWord(integer(origin.sideposition));

  f.WriteDWord(destination.block.BlockID);
  f.WriteByte(integer(destination.side));
  f.WriteDWord(integer(destination.sideposition));

  f.WriteDWord(length(points));
  for i := 0 to length(points) - 1 do
  begin
    f.writeDword(points[i].x);
    f.writeDword(points[i].y);
  end;

  f.writebyte(ifthen(use_custom_color, 1, 0));
  if use_custom_color then f.WriteDWord(f_custom_color);

  f.writebyte(ifthen(use_custom_line_thickness, 1, 0));
  if use_custom_line_thickness then f.WriteDWord(f_custom_line_thickness);

  f.writebyte(ifthen(use_custom_arrow_size, 1, 0));
  if use_custom_arrow_size then f.WriteDWord(f_custom_arrow_size);

  f.writebyte(ifthen(use_custom_arrow_styles, 1, 0));
  if use_custom_arrow_styles then f.Write(f_custom_arrow_styles, sizeof(f_custom_arrow_size));

end;

procedure t_diagram_link.loadFromStream(f: tstream; blocks: TList);

  function id_to_block(id: integer): t_diagram_block;
  var
    i: integer;
    b: t_diagram_block;
  begin
    Result := nil;

    if (id < blocks.Count) and (t_diagram_block(blocks[id]).BlockID = id) then
      exit(t_diagram_block(blocks[id]));

    for i := 0 to blocks.Count - 1 do
    begin
      b := t_diagram_block(blocks[i]);
      if b.blockid = id then
        exit(b);
    end;
  end;

var
  i: integer;
begin
  if f.ReadAnsiString <> 'LNK' then raise Exception.Create('Link read error');

  fname := f.ReadAnsiString;

  origin.block := id_to_block(f.ReadDWord);
  if origin.block = nil then
    raise Exception.Create('Link read error. Origin for a link not found');

  origin.side := t_diagram_block_side(f.ReadByte);
  origin.sideposition := f.ReadDWord;

  destination.block := id_to_block(f.ReadDWord);
  if destination.block = nil then
    raise Exception.Create('Link read error. Destination for a link not found');
  destination.side := t_diagram_block_side(f.ReadByte);
  destination.sideposition := f.ReadDWord;

  setlength(points, f.ReadDWord);
  for i := 0 to length(points) - 1 do
  begin
    points[i].x := f.ReadDWord;
    points[i].y := f.ReadDWord;
  end;

  use_custom_color := f.readbyte = 1;
  if use_custom_color then f_custom_color := f.ReadDWord;

  use_custom_line_thickness := f.readbyte = 1;
  if use_custom_line_thickness then f_custom_line_thickness := f.ReadDWord;

  use_custom_arrow_size := f.readbyte = 1;
  if use_custom_arrow_size then f_custom_arrow_size := f.ReadDWord;

  use_custom_arrow_styles := f.readbyte = 1;
  if use_custom_arrow_styles then f.Read(f_custom_arrow_styles, sizeof(f_custom_arrow_styles));
end;

constructor t_diagram_link.Create(diagram_config: t_diagram_config;
  _origin, _destination: t_diagram_block_side_descriptor);
begin
  config := diagram_config;

  origin := _origin;
  destination := _destination;
end;

constructor t_diagram_link.createFromStream(diagram_config: t_diagram_config;
  f: tstream; blocks: TList);
begin
  config := diagram_config;
  loadFromStream(f, blocks);
end;

destructor t_diagram_link.Destroy;
begin
  if assigned(fOnDestroy) then
    fOnDestroy(self);

  inherited Destroy;
end;

end.
