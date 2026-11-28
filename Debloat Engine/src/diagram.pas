unit diagram;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef darwin}
  macport, LCLIntf,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, Controls, Types, Graphics, diagramblock, diagramlink, diagramtypes,
  LMessages, GL, glu, GLext, Dialogs, StdCtrls, ExtCtrls, betterControls;

const
  diagramversion = 1;

type
  TDiagram = class(TCustomControl)
  private
    blocks: TList;
    links: TList;
    draggedblock: record
      block: t_diagram_block;
      point: TPoint;
      end;

    dragged_point: record
      link: t_diagram_link;
      pointindex: integer;
      end;

    dragged_side_attach_point: record
      block: t_diagram_block;
      link: t_diagram_link;
      end;

    resizing: record
      block: t_diagram_block;
      side: t_diagram_block_side;
      end;

    f_allow_user_to_create_plot_points: boolean;
    f_allow_user_to_move_plot_points: boolean;
    f_allow_user_to_resize_blocks: boolean;
    f_allow_user_to_move_blocks: boolean;
    f_allow_user_to_change_attach_points: boolean;

    {$IFDEF windows}
    fUseOpenGL: boolean;
    hglrc: HGLRC;
    {$ENDIF}
    fzoom: single;

    diagram_config: t_diagram_config;

    scrollbarbottompanel: TPanel;
    hscrollbar: TScrollBar;
    vscrollbar: TScrollbar;

    oldwindowproc: TWndMethod;

    last_max_x: integer;
    last_max_y: integer;

    updater: TTimer;
    nopaint: boolean;

    renderCanvas: TCanvas;

    procedure updater_timer_event(Sender: TObject);
    procedure scrollbar_change(Sender: TObject);
    procedure notify_block_destroy(Sender: TObject);
    procedure notify_link_destroy(Sender: TObject);
    procedure update_block_drag_position(xpos, ypos: integer);
    procedure update_resize_position(xpos, ypos: integer);
    procedure update_point_drag_position(xpos, ypos: integer);
    procedure update_attach_point_drag_position(xpos, ypos: integer);
    function get_arrow_size: integer;
    procedure set_arrow_size(i: integer);
    function get_line_thickness: integer;
    procedure set_line_thickness(t: integer);
    function getLineColor: TColor;
    procedure set_line_color(c: tcolor);
    function get_draw_plot_points: boolean;
    procedure set_draw_plot_points(state: boolean);
    function get_plot_point_color: TColor;
    procedure set_plot_point_color(c: tcolor);

    function get_arrow_styles: t_arrow_styles;
    procedure set_arrow_styles(s: t_arrow_styles);

    function get_block_background: TColor;
    procedure set_block_background(c: TColor);

    function getBackgroundColor: TColor;
    procedure setBackGroundColor(c: TColor);

    function getBlockCount: integer;
    function get_block(index: integer): t_diagram_block;
    function getLinkCount: integer;
    function getLink(index: integer): t_diagram_link;

    function getScrollX: integer;
    function get_max_scroll_x: integer;
    procedure setScrollX(x: integer);
    function getScrollY: integer;
    function get_max_scroll_y: integer;
    procedure setScrollY(y: integer);

    procedure set_use_open_gl(state: boolean);
    procedure setZoom(Value: single);

    procedure do_auto_side_update;
    procedure repaint_or_render;

    procedure initialize_open_gl;
  protected
    procedure WMPaint(var Message: TLMPaint); message LM_PAINT;
    procedure paint; override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: integer; MousePos: TPoint): boolean;
      override;
    procedure WMLButtonDBLCLK(var Message: TLMLButtonDblClk); message LM_LBUTTONDBLCLK;

    procedure updateScrollbars(maxx, maxy: integer); virtual;

    procedure SetParent(NewParent: TWinControl); override;
  public
    function createBlock: t_diagram_block;
    function addConnection(origin, destination: t_diagram_block_side_descriptor): t_diagram_link;
      overload;
    function addConnection(origin_block, destination_block: t_diagram_block): t_diagram_link;
      overload;
    procedure get_connections_to_block(b: t_diagram_block; list: TList);
    procedure get_connections_from_block(b: t_diagram_block; list: TList);
    procedure render;

    procedure saveToStream(s: TStream);
    procedure loadFromStream(s: TStream);
    procedure saveToFile(filename: string);
    procedure loadFromFile(filename: string);
    procedure save_as_image(filename: string);

    function getObjectAt(p: TPoint): TObject;

    property Block[index: integer]: t_diagram_block read get_block;
    property Link[index: integer]: t_diagram_link read getLink;

    constructor Create(TheOwner: TComponent); override;
    destructor Destroy; override;
  published
    property ScrollX: integer read getScrollX write setScrollX;
    property MaxScrollX: integer read get_max_scroll_x;
    property ScrollY: integer read getScrollY write setScrollY;
    property MaxScrollY: integer read get_max_scroll_y;
    property ArrowSize: integer read get_arrow_size write set_arrow_size;
    property line_thickness: integer read get_line_thickness write set_line_thickness;
    property LineColor: Tcolor read getLineColor write set_line_color;
    property draw_plot_points: boolean read get_draw_plot_points write set_draw_plot_points;
    property plot_point_color: TColor read get_plot_point_color write set_plot_point_color;
    property AllowUserToCreatePlotPoints: boolean
      read f_allow_user_to_create_plot_points write f_allow_user_to_create_plot_points;
    property AllowUserToMovePlotPoints: boolean
      read f_allow_user_to_move_plot_points write f_allow_user_to_move_plot_points;
    property AllowUserToResizeBlocks: boolean read f_allow_user_to_resize_blocks
      write f_allow_user_to_resize_blocks;
    property AllowUserToMoveBlocks: boolean read f_allow_user_to_move_blocks
      write f_allow_user_to_move_blocks;
    property AllowUserToChangeAttachPoints: boolean
      read f_allow_user_to_change_attach_points write f_allow_user_to_change_attach_points;

    property arrow_styles: t_arrow_styles read get_arrow_styles write set_arrow_styles;
    property block_background: TColor read get_block_background write set_block_background;
    property BackGroundColor: TColor read getBackGroundColor write setBackGroundColor;

    property BlockCount: integer read getBlockCount;

    property LinkCount: integer read getLinkCount;
    {$ifdef windows}
    property use_open_gl: boolean read fUseOpenGL write set_use_open_gl;
    {$endif}
    property Zoom: single read fZoom write setZoom;

    property Canvas;
    property OnPaint;
    property Align;
    property Anchors;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnEnter;
    property OnExit;
    property OnClick;
    property OnDblClick;
    property OnContextPopup;
    property PopupMenu;
    property ShowHint;
    property OnShowHint;
    property Parent;
  end;

implementation

uses Math, GraphType, Forms;

function TDiagram.get_plot_point_color: TColor;
begin
  Result := diagram_config.plot_point_color;
end;

procedure TDiagram.set_plot_point_color(c: tcolor);
begin
  diagram_config.plot_point_color := c;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.get_arrow_styles: t_arrow_styles;
begin
  Result := diagram_config.arrow_styles;
end;

procedure TDiagram.set_arrow_styles(s: t_arrow_styles);
begin
  diagram_config.arrow_styles := s;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.get_draw_plot_points: boolean;
begin
  Result := diagram_config.draw_plot_points;
end;

procedure TDiagram.set_draw_plot_points(state: boolean);
begin
  diagram_config.draw_plot_points := state;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.getLineColor: tcolor;
begin
  Result := diagram_config.LineColor;
end;

procedure TDiagram.set_line_color(c: tcolor);
begin
  diagram_config.linecolor := c;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.get_arrow_size: integer;
begin
  Result := diagram_config.arrowSize;
end;

procedure TDiagram.set_arrow_size(i: integer);
begin
  diagram_config.arrowSize := i;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.get_line_thickness: integer;
begin
  Result := diagram_config.line_thickness;
end;

procedure TDiagram.set_line_thickness(t: integer);
begin
  diagram_config.line_thickness := t;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.get_block_background: TColor;
begin
  Result := diagram_config.block_background;
end;

procedure TDiagram.set_block_background(c: TColor);
begin
  diagram_config.block_background := c;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.getBackgroundColor: TColor;
begin
  Result := diagram_config.backgroundColor;
end;

procedure TDiagram.setBackGroundColor(c: TColor);
begin
  diagram_config.backgroundColor := c;
  if parent <> nil then
    repaint_or_render;
end;

function TDiagram.getBlockCount: integer;
begin
  Result := blocks.Count;
end;

function TDiagram.get_block(index: integer): t_diagram_block;
begin
  if (index >= 0) and (index < blocks.Count) then
    Result := t_diagram_block(blocks[index])
  else
    Result := nil;
end;

function TDiagram.getLinkCount: integer;
begin
  Result := links.Count;
end;

function TDiagram.getLink(index: integer): t_diagram_link;
begin
  if (index >= 0) and (index < links.Count) then
    Result := t_diagram_link(links[index])
  else
    Result := nil;
end;

function TDiagram.getScrollX: integer;
begin
  Result := hscrollbar.Position;
end;

function TDiagram.get_max_scroll_x: integer;
begin
  Result := hscrollbar.Max - hscrollbar.PageSize;
end;

procedure TDiagram.setScrollX(x: integer);
begin
  if not scrollbarbottompanel.Visible then
    x := 0;

  if x > hscrollbar.max - hscrollbar.PageSize then
    x := hscrollbar.max - hscrollbar.PageSize;

  if x < 0 then x := 0;

  hscrollbar.Position := x;
  repaint_or_render;
end;

function TDiagram.getScrollY: integer;
begin
  Result := vscrollbar.Position;
end;

function TDiagram.get_max_scroll_y: integer;
begin
  Result := vscrollbar.Max - vscrollbar.PageSize;
end;

procedure TDiagram.setScrollY(y: integer);
begin
  if not vscrollbar.Visible then
    y := 0;

  if y > vscrollbar.max - vscrollbar.PageSize then
    y := vscrollbar.max - vscrollbar.PageSize;

  if y < 0 then y := 0;

  vscrollbar.position := y;
  repaint_or_render;
end;

procedure TDiagram.do_auto_side_update;
var
  i, j, k: integer;
  b: t_diagram_block;
  l: t_diagram_link;

  sides: array [0..3] of array of record
    link: t_diagram_link;
    destp: TPoint;
    slope: double;
    bsd: t_diagram_block_side_descriptor;
    end;

  s1, s2: t_diagram_block_side_descriptor;
  destination: t_diagram_block_side_descriptor;

  dp: tpoint;
  op: tpoint;

  bsd: t_diagram_block_side_descriptor;

  closest_side: t_diagram_block_side;
  closest_side_distance: double;
  closest_point: TPoint;

  distance: double;

  dx, dy: integer;
  inserted: boolean;

  slope: double;

  procedure insertAt(arrayindex: integer; index: integer);
  var
    ind: integer;
  begin
    setlength(sides[arrayindex], length(sides[arrayindex]) + 1);
    for ind := length(sides[arrayindex]) - 1 downto index + 1 do
      sides[arrayindex][ind] := sides[arrayindex][ind - 1];

    sides[arrayindex][index].destp := closest_point;
    sides[arrayindex][index].slope := slope;
    sides[arrayindex][index].bsd := bsd;
    sides[arrayindex][index].link := l;

    inserted := True;
  end;

begin
  dp.x := 0;
  dp.y := 0;

  for i := 0 to blocks.Count - 1 do
  begin
    b := t_diagram_block(blocks[i]);

    if b.auto_side then
    begin
      for j := 0 to 3 do
        setlength(sides[j], 0);

      for j := 0 to links.Count - 1 do
      begin
        l := t_diagram_link(links[j]);

        if l.has_link_to_block(b) then
        begin
          destination.block := nil;

          s1 := l.get_origin_descriptor;
          s2 := l.get_destination_descriptor;
          if b = s1.Block then
          begin

            if l.getPointCount > 0 then
              dp := l.getPoint(0)
            else
              destination := s2;
          end
          else
          begin

            if l.getPointCount > 0 then
              dp := l.getpoint(l.getpointcount - 1)
            else
              destination := s1;
          end;

          if destination.block <> nil then
          begin
            if destination.block.auto_side then
              destination := destination.block.get_closest_side_descriptor(
                b.x + b.Width div 2, b.y + b.Height div 2);

            dp := destination.block.get_connect_position(destination.side, destination.sideposition);
          end;

          if b.auto_side_distance < 0 then
          begin
            bsd := b.get_closest_side_descriptor(dp.x, dp.y);
            l.update_side(bsd);
          end
          else
          begin

            closest_side := dbsTop;
            closest_point := b.get_connect_position(dbsTop);
            closest_side_distance := closest_point.Distance(dp);

            op := b.get_connect_position(dbsRight);
            distance := op.Distance(dp);
            if distance < closest_side_distance then
            begin
              closest_side := dbsRight;
              closest_side_distance := distance;
              closest_point := op;
            end;

            op := b.get_connect_position(dbsBottom);
            distance := op.Distance(dp);
            if distance < closest_side_distance then
            begin
              closest_side := dbsBottom;
              closest_side_distance := distance;
              closest_point := op;
            end;

            op := b.get_connect_position(dbsLeft);
            distance := op.Distance(dp);
            if distance < closest_side_distance then
            begin
              closest_side := dbsLeft;
              closest_side_distance := distance;
              closest_point := op;
            end;

            bsd.block := b;
            bsd.side := closest_side;
            bsd.sideposition := 0;

            l.update_side(bsd);

            dx := dp.x - closest_point.x;
            dy := dp.y - closest_point.y;

            inserted := False;

            case closest_side of
              dbsTop:
              begin

                if dy = 0 then
                  slope := 99999999
                else
                  slope := (-dx) / dy;

                for k := 0 to length(sides[0]) - 1 do
                begin
                  if slope < sides[0][k].slope then
                  begin
                    insertAt(0, k);
                    break;
                  end;
                end;
                if not inserted then
                  insertAt(0, length(sides[0]));
              end;

              dbsRight:
              begin
                if dx = 0 then
                  slope := 99999999
                else
                  slope := dy / dx;

                for k := 0 to length(sides[1]) - 1 do
                begin
                  if slope < sides[1][k].slope then
                  begin
                    insertAt(1, k);
                    break;
                  end;
                end;
                if not inserted then
                  insertAt(1, length(sides[1]));
              end;

              dbsBottom:
              begin
                if dy = 0 then
                  slope := 99999999
                else
                  slope := dx / dy;

                for k := 0 to length(sides[2]) - 1 do
                begin
                  if slope < sides[2][k].slope then
                  begin
                    insertAt(2, k);
                    break;
                  end;
                end;
                if not inserted then
                  insertAt(2, length(sides[2]));
              end;

              dbsLeft:
              begin
                if dx = 0 then
                  slope := 99999999
                else
                  slope := (-dy) / dx;

                for k := 0 to length(sides[3]) - 1 do
                begin
                  if slope < sides[3][k].slope then
                  begin
                    insertAt(3, k);
                    break;
                  end;
                end;
                if not inserted then
                  insertAt(3, length(sides[3]));
              end;
            end;
          end;
        end;
      end;

      if b.auto_side_distance >= 0 then
      begin

        for j := 0 to 3 do
        begin
          for k := 0 to length(sides[j]) - 1 do
          begin
            sides[j][k].bsd.sideposition :=
              trunc((b.auto_side_distance * k) - ((b.auto_side_distance * (length(sides[j]) - 1)) / 2));
            sides[j][k].link.update_side(sides[j][k].bsd);
          end;

        end;
      end;
    end;
  end;

end;

var
  scrollbarchange_lock: boolean;

procedure TDiagram.scrollbar_change(Sender: TObject);
begin
  if scrollbarchange_lock then exit;

  scrollbarchange_lock := True;
  repaint_or_render;
  scrollbarchange_lock := False;

end;

procedure TDiagram.updater_timer_event(Sender: TObject);
begin
  repaint_or_render;
end;

procedure TDiagram.notify_link_destroy(Sender: TObject);
begin
  links.Remove(Sender);
end;

procedure TDiagram.notify_block_destroy(Sender: TObject);
var
  l: t_diagram_link;
  b: t_diagram_block;
  i: integer;
begin
  if Sender is t_diagram_block then
  begin

    b := t_diagram_block(Sender);

    i := 0;
    if links <> nil then
    begin
      while i < links.Count do
      begin
        l := t_diagram_link(links[i]);
        if l.has_link_to_block(b) then
          l.Free
        else
          Inc(i);
      end;
    end;

    blocks.Remove(b);
  end;
end;

procedure TDiagram.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  i: integer;
  b: t_diagram_block;
  side: t_diagram_block_side;
  l: t_diagram_link;

  bsd: t_diagram_block_side_descriptor;

  pointindex: integer;

  startedresizing: boolean;
begin
  inherited mousedown(Button, Shift, X, Y);

  if button = mbLeft then
  begin

    x := trunc(x / fzoom);
    y := trunc(y / fzoom);

    Inc(x, scrollx);
    Inc(y, scrolly);

    startedresizing := False;
    for i := blocks.Count - 1 downto 0 do
    begin
      b := t_diagram_block(blocks[i]);
      if f_allow_user_to_move_blocks and ((b.drag_body and b.is_inside_body(x, y)) or
        (b.is_inside_header(x, y))) then
      begin
        draggedBlock.Block := b;
        draggedBlock.Point := point(x - b.x, y - b.y);

        if assigned(b.OnDragStart) then
          b.OnDragStart(b);

        exit;
      end
      else
      if allowUserToResizeBlocks and b.is_at_border(x, y, side) then
      begin
        resizing.block := b;
        resizing.side := side;
        startedresizing := True;

        if allowUserToChangeAttachPoints then
          break
        else
          exit;
      end;
    end;

    for i := links.Count - 1 downto 0 do
    begin
      l := t_diagram_link(links[i]);

      if AllowUserToMovePlotPoints then
      begin
        PointIndex := l.get_point_index_at(x, y);
        if pointindex <> -1 then
        begin
          dragged_point.Link := l;
          dragged_point.PointIndex := PointIndex;
          exit;
        end;
      end;

      if allowUserToChangeAttachPoints and l.is_at_attach_point(x, y, bsd) then
      begin
        if startedresizing then resizing.block := nil;
        dragged_side_attach_point.block := bsd.block;
        dragged_side_attach_point.link := l;
        exit;
      end;

      if allowUserToCreatePlotPoints and l.is_over_line(x, y) then
      begin
        l.create_point(point(x, y));

        pointindex := l.get_point_index_at(x, y);
        if pointindex <> -1 then
        begin
          dragged_point.Link := l;
          dragged_point.PointIndex := pointindex;
        end;

        repaint_or_render;

        exit;
      end;
    end;
  end;

end;

procedure TDiagram.update_attach_point_drag_position(xpos, ypos: integer);
var
  b: t_diagram_block_side_descriptor;
begin

  b := dragged_side_attach_point.block.get_closest_side_descriptor(xpos, ypos);
  if b.block = nil then exit;

  dragged_side_attach_point.link.update_side(b);

  repaint_or_render;
end;

procedure TDiagram.update_block_drag_position(xpos, ypos: integer);
begin
  draggedBlock.Block.x := xpos - draggedBlock.point.x;
  draggedBlock.Block.y := ypos - draggedBlock.point.y;
  do_auto_side_update;

  if assigned(draggedBlock.block.OnDrag) then
    draggedBlock.block.OnDrag(draggedBlock.block);

  repaint_or_render;
end;

procedure TDiagram.update_point_drag_position(xpos, ypos: integer);
begin
  if dragged_point.link <> nil then
  begin
    dragged_point.link.update_point_position(dragged_point.pointindex, point(xpos, ypos));
    do_auto_side_update;
    repaint_or_render;

  end;
end;

procedure TDiagram.update_resize_position(xpos, ypos: integer);
begin
  if resizing.block = nil then exit;

  resizing.block.Resize(xpos, ypos, resizing.side);
  do_auto_side_update;
  repaint_or_render;
end;

procedure TDiagram.updateScrollbars(maxx, maxy: integer);
var
  vwasvisible: boolean;
  hwasvisible: boolean;
begin

  if (Width = 0) or (Height = 0) then exit;
  if (maxx < 0) or (maxy < 0) then exit;

  vwasvisible := vscrollbar.Visible;
  hwasvisible := scrollbarbottompanel.Visible;

  vscrollbar.BeginUpdateBounds;
  vscrollbar.Visible := maxy > ((Height - hscrollbar.Height) / zoom);
  vscrollbar.PageSize := ceil((Height - hscrollbar.Height) / zoom);
  vscrollbar.LargeChange := vscrollbar.PageSize div 2;
  vscrollbar.SmallChange := diagram_config.canvas.GetTextWidth('XXX');
  vscrollbar.Max := maxy;

  scrollbarbottompanel.BeginUpdateBounds;
  hscrollbar.BeginUpdateBounds;

  scrollbarbottompanel.Visible := maxx > ((Width - vscrollbar.Width) / zoom);
  hscrollbar.PageSize := ceil((Width - vscrollbar.Width) / zoom);
  hscrollbar.LargeChange := hscrollbar.PageSize div 2;
  hscrollbar.SmallChange := vscrollbar.SmallChange;
  hscrollbar.Max := maxx;

  if vscrollbar.Visible and scrollbarbottompanel.Visible then
  begin

    vscrollbar.AnchorSideBottom.control := scrollbarbottompanel;
    vscrollbar.AnchorSideBottom.side := asrTop;

    hscrollbar.BorderSpacing.Right := vscrollbar.Width;

  end
  else
  begin

    if scrollbarbottompanel.Visible then
    begin
      hscrollbar.BorderSpacing.right := 0;
    end
    else
    if vscrollbar.Visible then
    begin
      vscrollbar.AnchorSideBottom.control := self;
      vscrollbar.AnchorSideBottom.side := asrBottom;
    end;
  end;

  if not vscrollbar.Visible then
    vscrollbar.Position := 0;

  if not scrollbarbottompanel.Visible then
    hscrollbar.Position := 0;

  vscrollbar.EndUpdateBounds;
  hscrollbar.EndUpdateBounds;
  scrollbarbottompanel.EndUpdateBounds;

end;

procedure TDiagram.WMLButtonDBLCLK(var Message: TLMLButtonDblClk);
var
  i: integer;
  pt: tpoint;
  l: t_diagram_link;
begin
  inherited WMLButtonDBLCLK(message);

  pt := GetMousePosFromMessage(Message.Pos);
  Inc(pt.x, scrollx);
  Inc(pt.y, scrolly);

  for i := blocks.Count - 1 downto 0 do
  begin
    if t_diagram_block(blocks[i]).isInside(pt.x, pt.y) then
    begin
      draggedblock.block := nil;
      t_diagram_block(blocks[i]).DblClick(pt.x, pt.y);
      exit;
    end;
  end;

  for i := 0 to links.Count - 1 do
  begin
    l := t_diagram_link(links[i]);
    if assigned(l.OnDblClick) and l.is_over_line(pt.x, pt.y) then
      l.OnDblClick(l);
  end;
end;

procedure TDiagram.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  inherited mouseup(Button, Shift, X, Y);

  x := trunc(x / fzoom);
  y := trunc(y / fzoom);

  Inc(x, scrollx);
  Inc(y, scrolly);

  if draggedblock.block <> nil then
  begin
    update_block_drag_position(x, y);

    if assigned(draggedblock.block.on_drag_end) then
      draggedblock.block.OnDragStart(draggedblock.block);

    draggedBlock.block := nil;
  end;

  if resizing.block <> nil then
  begin
    update_resize_position(x, y);
    resizing.block := nil;
  end;

  if dragged_point.link <> nil then
  begin
    update_point_drag_position(x, y);
    dragged_point.link := nil;
  end;

  if dragged_side_attach_point.link <> nil then
  begin
    update_attach_point_drag_position(x, y);
    dragged_side_attach_point.link := nil;
    dragged_side_attach_point.block := nil;
  end;

end;

procedure TDiagram.MouseMove(Shift: TShiftState; X, Y: integer);
var
  i: integer;
  b: t_diagram_block;
  borderside: t_diagram_block_side;
  bsd: t_diagram_block_side_descriptor;
  l: t_diagram_link;

  newcursor: TCursor;
begin
  inherited mousemove(Shift, X, Y);

  if (links = nil) or (blocks = nil) then exit;

  x := trunc(x / fzoom);
  y := trunc(y / fzoom);

  Inc(x, scrollx);
  Inc(y, scrolly);

  newcursor := crdefault;

  if draggedblock.block <> nil then
    update_block_drag_position(x, y);

  if resizing.block <> nil then
    update_resize_position(x, y);

  if dragged_point.link <> nil then
    update_point_drag_position(x, y);

  if dragged_side_attach_point.link <> nil then
    update_attach_point_drag_position(x, y);

  for i := blocks.Count - 1 downto 0 do
  begin
    b := t_diagram_block(blocks[i]);
    if AllowUserToMoveBlocks and b.is_inside_header(x, y) then
    begin
      newcursor := crHandPoint;
      break;
    end
    else
    if AllowUserToResizeBlocks and b.is_at_border(x, y, borderside) then
    begin
      case borderside of
        dbs_top_left: newcursor := crSizeNW;
        dbsTop: newcursor := crSizeN;
        dbs_top_right: newcursor := crSizeNE;
        dbsRight: newcursor := crSizeE;
        dbs_bottom_right: newcursor := crSizeSE;
        dbsBottom: newcursor := crSizeS;
        dbs_bottom_left: newcursor := crSizeSW;
        dbsLeft: newcursor := crSizeW;
      end;
      break;
    end;
  end;

  for i := links.Count - 1 downto 0 do
  begin
    l := t_diagram_link(links[i]);
    if AllowUserToMovePlotPoints and (l.get_point_index_at(x, y) <> -1) then
    begin
      newcursor := crSize;
      break;
    end;

    if AllowUserToCreatePlotPoints and l.is_over_line(x, y) then
    begin
      newcursor := crCross;

      if allowUserToChangeAttachPoints and l.is_at_attach_point(x, y, bsd) then
        newcursor := crSize;

      break;
    end;
  end;

  if newcursor <> cursor then
    cursor := newcursor;
end;

function TDiagram.DoMouseWheel(Shift: TShiftState; WheelDelta: integer; MousePos: TPoint): boolean;
var
  newposition: integer;
  newzoom: single;

  start: tpoint;

  newscrollx: integer;
  newscrolly: integer;
begin
  Result := False;
  if (shift <> [ssshift]) and (not (ssCtrl in shift)) then
  begin
    if vscrollbar.Visible then
    begin
      newposition := vscrollbar.position - wheeldelta;
      if newposition < 0 then newposition := 0;
      if newposition > vscrollbar.Max - vscrollbar.PageSize then
        newposition := vscrollbar.max - vscrollbar.PageSize;

      vscrollbar.position := newposition;

      if shift <> [] then
      begin
        MouseMove(shift, mousepos.x, mousepos.y);
      end;
    end;
  end
  else
  if shift = [ssShift] then
  begin
    if scrollbarbottompanel.Visible then
    begin
      newposition := hscrollbar.position - wheeldelta;
      if newposition < 0 then newposition := 0;
      if newposition > hscrollbar.Max - hscrollbar.PageSize then
        newposition := hscrollbar.max - hscrollbar.PageSize;

      hscrollbar.position := newposition;
    end;
  end
  else
  if ssCtrl in shift then
  begin

    start.x := trunc(mousepos.x / zoom + scrollx);
    start.y := trunc(mousepos.y / zoom + scrolly);

    nopaint := True;

    if wheeldelta > 0 then
    begin

      if zoom < 1 then
        newzoom := zoom * 2
      else
        newzoom := zoom + 1;

      if newzoom > 16 then newzoom := 16;
      zoom := newzoom;
    end
    else
    if wheeldelta < 0 then
    begin

      if zoom <= 1 then
      begin
        newzoom := zoom / 2;

        if newzoom < 0.25 then
          newzoom := 0.25;

      end
      else
        newzoom := zoom - 1;

      zoom := newzoom;
    end;

    updateScrollbars(last_max_x, last_max_y);

    newscrollx := start.x;
    newscrolly := start.y;

    newscrollx := trunc((newscrollx - mousepos.x / zoom));
    newscrolly := trunc((newscrolly - mousepos.y / zoom));

    scrollx := newscrollx;
    scrolly := newscrolly;

    nopaint := False;

  end;

  repaint_or_render;
end;

procedure TDiagram.setZoom(Value: single);
begin
  fzoom := Value;
  repaint_or_render;
end;

procedure TDiagram.set_use_open_gl(state: boolean);
{$IFDEF windows}
var
  pfd: TPixelFormatDescriptor;
  i: integer;

  p: pointer;
{$ENDIF}
begin
  {$IFDEF windows}
  fUseOpenGL:=state;
  diagram_config.use_open_gl:=state;

  diagram_config.can_usebuffers:=assigned(glBindBuffer) and assigned(glBufferData);

  if state and (parent<>nil) then
    initialize_open_gl;
  {$ENDIF}
end;

function TDiagram.getObjectAt(p: TPoint): TObject;
var
  i: integer;
  b: t_diagram_block;
  l: t_diagram_link;
begin
  for i := blocks.Count - 1 downto 0 do
  begin
    b := t_diagram_block(blocks[i]);

    if b.IsInside(p.x, p.y) then
      exit(b);
  end;

  for i := links.Count - 1 downto 0 do
  begin
    l := t_diagram_link(links[i]);
    if l.is_over_line(p.x, p.y) then
      exit(l);
  end;

  Result := nil;
end;

procedure TDiagram.SetParent(NewParent: TWinControl);
var
  oldparent: TWinControl;
begin
  oldparent := parent;
  inherited SetParent(NewParent);

  diagram_config.canvas := canvas;

  {$IFDEF windows}
  if use_open_gl and assigned(ChoosePixelFormat) and (NewParent<>nil) and (oldparent=nil) then
    initialize_open_gl;
  {$ENDIF}

  rendercanvas := canvas;

end;

procedure TDiagram.repaint_or_render;
begin
  if nopaint then exit;

  {$IFDEF windows}
 if use_open_gl then render else 
  {$ENDIF}
  repaint;
end;

procedure TDiagram.initialize_open_gl;
{$IFDEF windows}
var
  pfd: TPixelFormatDescriptor;
  i: integer;
{$ENDIF}
begin
  {$IFDEF windows}
  hglrc:=wglCreateContext(canvas.handle);

  if hglrc=0 then
  begin
    pfd.nSize:=sizeof(pfd);
    pfd.nVersion:=1;
    pfd.dwFlags:=PFD_DRAW_TO_WINDOW or PFD_SUPPORT_OPENGL or PFD_DOUBLEBUFFER;
    pfd.iPixelType:=PFD_TYPE_RGBA;
    pfd.cColorBits:=24;
    pfd.cRedBits:=0;
    pfd.cRedShift:=0;
    pfd.cGreenBits:=0;
    pfd.cGreenShift:=0;
    pfd.cBlueBits:=0;
    pfd.cBlueShift:=0;
    pfd.cAlphaBits:=0;
    pfd.cAlphaShift:=0;
    pfd.cAccumBits:=0;
    pfd.cAccumRedBits:=0;
    pfd.cAccumGreenBits:=0;
    pfd.cAccumBlueBits:=0;
    pfd.cAccumAlphaBits:=0;
    pfd.cDepthBits:=16;
    pfd.cStencilBits:=0;
    pfd.cAuxBuffers:=0;
    pfd.iLayerType:=PFD_MAIN_PLANE;
    pfd.bReserved:=0;
    pfd.dwLayerMask:=0;
    pfd.dwVisibleMask:=0;
    pfd.dwDamageMask:=0;

    i:=ChoosePixelFormat(canvas.handle, @pfd);
    SetPixelFormat(canvas.handle, i, @pfd);

    hglrc:=wglCreateContext(canvas.handle);
  end;

  if hglrc=0 then
    fUseOpenGL:=false
  else
  begin
    wglMakeCurrent(canvas.handle, hglrc);
    diagram_config.can_usebuffers:=Load_GL_version_1_5;

    if updater=nil then
    begin
      updater:=TTimer.create(self);
      updater.interval:=100;
      updater.OnTimer:=@updater_timer_event;
      updater.Enabled:=true;
    end;

  end;
  {$ENDIF}
end;

procedure TDiagram.saveToStream(s: TStream);
var
  i: integer;
begin
  s.WriteAnsiString('CEDIAG');
  s.WriteWord(diagramversion);
  s.WriteDWord(BlockCount);
  for i := 0 to blockcount - 1 do
  begin
    block[i].BlockID := i;
    Block[i].saveToStream(s);
  end;

  s.WriteDWord(LinkCount);
  for i := 0 to LinkCount - 1 do
    Link[i].saveTostream(s);
end;

procedure TDiagram.loadFromStream(s: TStream);
var
  i: integer;
  c: integer;
  b: t_diagram_block;
  l: t_diagram_link;
begin
  if s.ReadAnsiString <> 'CEDIAG' then raise Exception.Create('Invalid diagram file');
  if s.ReadWord > diagramversion then
    raise Exception.Create('Unknown diagram version');

  while links.Count > 0 do
    t_diagram_link(links[0]).Free;

  links.Clear;

  while blocks.Count > 0 do
    t_diagram_block(blocks[0]).Free;

  blocks.Clear;

  c := s.ReadDWord;
  for i := 0 to c - 1 do
  begin
    b := t_diagram_block.createFromStream(diagram_config, s);
    blocks.add(b);
    b.OnDestroy := @notify_block_destroy;
  end;

  c := s.ReadDWord;
  for i := 0 to c - 1 do
  begin
    l := t_diagram_link.createFromStream(diagram_config, s, blocks);
    links.add(l);
    l.OnDestroy := @notify_link_destroy;
  end;

  repaint_or_render;
end;

procedure TDiagram.saveToFile(filename: string);
var
  f: tfilestream;
  i: integer;
begin

  f := tfilestream.Create(filename, fmCreate);
  try
    savetostream(f);
  finally
    f.Free;
  end;
end;

procedure TDiagram.loadFromFile(filename: string);
var
  f: tfilestream;
begin
  f := tfilestream.Create(filename, fmOpenRead);
  try
    loadFromStream(f);
  finally
    f.Free;
  end;
end;

procedure TDiagram.save_as_image(filename: string);
var
  openglstatus: boolean;
  img: TPortableNetworkGraphic;
begin
  {$IFDEF windows}
  openglstatus:=use_open_gl;

  use_open_gl:=false;
  {$ENDIF}

  render;

  img := TPortableNetworkGraphic.Create;
  img.Width := max(last_max_x + 8, Width);
  img.Height := max(last_max_y + 8, Height);

  img.canvas.Brush.Assign(canvas.brush);
  img.canvas.pen.Assign(canvas.pen);
  img.canvas.Font.Assign(canvas.font);

  renderCanvas := img.canvas;

  renderCanvas.brush.color := BackGroundColor;
  renderCanvas.Clear;

  renderCanvas.FillRect(0, 0, img.Width, img.Height);

  render;
  rendercanvas := canvas;

  img.SaveToFile(filename);
  img.Free;

  {$IFDEF windows}
  use_open_gl:=openglstatus;
  {$ENDIF}
end;

procedure TDiagram.render;
var
  i: integer;
  b: t_diagram_block;
  p: pbyte;

  rid: TRawImageDescription;
  iw: integer;
  maxx, maxy: integer;
begin
  if nopaint then exit;

  maxx := 4;
  maxy := 4;

  color := diagram_config.backgroundColor;

  {$IFDEF windows}
if use_open_gl and (hglrc<>0) then
  begin
    wglMakeCurrent(canvas.handle, hglrc);

    for i:=0 to blocks.count-1 do
    begin
      b:=t_diagram_block(blocks[i]);
      maxx:=max(maxx,b.x+b.Width);
      maxy:=max(maxy,b.y+b.height);
    end;

    diagram_config.canvas:=canvas;

    glPixelTransferf(GL_ALPHA_SCALE, 0.0);
    glPixelTransferf(GL_ALPHA_BIAS,  1.0);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    glClearIndex(0.0);
    glClear(GL_COLOR_BUFFER_BIT);

    glEnable(GL_TEXTURE_2D);
    glTexEnvf(GL_TEXTURE_2D,GL_TEXTURE_ENV_MODE,GL_MODULATE);

    glDisable(GL_DITHER);
    glShadeModel(GL_FLAT);
    glClearColor(0.0, 0.0, 0.5, 0.5);
    glClearDepth(1.0);

    glDisable(GL_DITHER);

    glViewport(0, 0, Width, Height);
    glMatrixMode(GL_PROJECTION);
    glLoadIdentity();

    gluOrtho2D(0, width, height,0);
    glMatrixMode(GL_MODELVIEW);
    glLoadIdentity;

    gluLookAt (0.0, 0.0, 0.0,
               0.0, 1.0, 0.0,
               0.0, 0.0, -1.0);

    glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT);
    glLoadIdentity();

    glViewport(0, 0, width, height);
    glPixelZoom(fzoom,-fzoom);
    glRasterPos2f(0,0);

  end
  else
  {$ENDIF}
  begin
    diagram_config.canvas := rendercanvas;
  end;

  diagram_config.scrollx := ScrollX;
  diagram_config.maxscrollx := MaxScrollX;
  diagram_config.scrolly := ScrollY;
  diagram_config.maxscrolly := MaxScrollY;

  diagram_config.zoom := zoom;

  glDisable(GL_TEXTURE_2D);
  for i := 0 to links.Count - 1 do
  begin
    t_diagram_link(links[i]).render;
    maxx := max(maxx, t_diagram_link(links[i]).maxx);
    maxy := max(maxy, t_diagram_link(links[i]).maxy);
  end;

  glEnable(GL_TEXTURE_2D);
  for i := 0 to blocks.Count - 1 do
  begin
    t_diagram_block(blocks[i]).render;
    maxx := max(maxx, t_diagram_block(blocks[i]).x + t_diagram_block(blocks[i]).Width);
    maxy := max(maxy, t_diagram_block(blocks[i]).y + t_diagram_block(blocks[i]).Height);
  end;

  {$IFDEF windows}
  if use_open_gl and (hglrc<>0) then
    SwapBuffers(canvas.handle);
  {$ENDIF}

  last_max_x := maxx;
  last_max_y := maxy;
  updateScrollbars(maxx, maxy);

  if assigned(OnPaint) then
    OnPaint(self);
end;

procedure TDiagram.WMPaint(var Message: TLMPaint);
begin
  {$IFDEF windows}
 if use_open_gl then render else 
  {$ENDIF}
  inherited WMPaint(message);
end;

procedure TDiagram.paint;
begin
  inherited paint;

  render;
end;

procedure TDiagram.resize;
begin
  inherited resize;

end;

function TDiagram.createBlock: t_diagram_block;
var
  b: t_diagram_block;
begin
  b := t_diagram_block.Create(diagram_config);
  b.OnDestroy := @notify_block_destroy;
  blocks.Add(b);

  Result := b;
end;

function TDiagram.addConnection(origin_block, destination_block: t_diagram_block): t_diagram_link;
var
  o, d: t_diagram_block_side_descriptor;
  l: t_diagram_link;
begin
  origin_block.auto_side := True;
  destination_block.auto_side := True;

  o.block := origin_block;
  o.side := dbsTop;
  o.sideposition := 0;

  d.block := destination_block;
  d.side := dbsTop;
  d.sideposition := 0;
  l := t_diagram_link.Create(diagram_config, o, d);

  links.add(l);
  l.OnDestroy := @notify_link_destroy;
  Result := l;
end;

function TDiagram.addConnection(origin, destination: t_diagram_block_side_descriptor):
t_diagram_link;
var
  l: t_diagram_link;
begin
  l := t_diagram_link.Create(diagram_config, origin, destination);
  links.add(l);
  l.OnDestroy := @notify_link_destroy;

  Result := l;
end;

procedure TDiagram.get_connections_to_block(b: t_diagram_block; list: TList);
var
  i: integer;
begin
  for i := 0 to links.Count - 1 do
    if t_diagram_link(links[i]).get_destination_descriptor.block = b then
      list.add(links[i]);
end;

procedure TDiagram.get_connections_from_block(b: t_diagram_block; list: TList);
var
  i: integer;
begin
  for i := 0 to links.Count - 1 do
    if t_diagram_link(links[i]).get_origin_descriptor.block = b then
      list.add(links[i]);
end;

constructor TDiagram.Create(TheOwner: TComponent);
begin
  inherited Create(TheOwner);

  diagram_config := t_diagram_config.Create(self);

  blocks := TList.Create;
  links := TList.Create;

  f_allow_user_to_create_plot_points := True;
  f_allow_user_to_move_plot_points := True;
  f_allow_user_to_resize_blocks := True;
  f_allow_user_to_move_blocks := True;
  f_allow_user_to_change_attach_points := True;

  fzoom := 1;

  scrollbarbottompanel := tpanel.Create(self);
  scrollbarbottompanel.BevelOuter := bvNone;
  scrollbarbottompanel.align := alBottom;
  scrollbarbottompanel.parent := self;
  scrollbarbottompanel.color := clBtnFace;

  hscrollbar := TScrollBar.Create(self);
  hscrollbar.Parent := scrollbarbottompanel;
  hscrollbar.AnchorSideLeft.Control := scrollbarbottompanel;
  hscrollbar.anchorsideLeft.Side := asrLeft;
  hscrollbar.AnchorSideTop.Control := scrollbarbottompanel;
  hscrollbar.anchorsideTop.Side := asrTop;
  hscrollbar.AnchorSideRight.Control := scrollbarbottompanel;
  hscrollbar.anchorsideRight.Side := asrRight;
  hscrollbar.Anchors := [akLeft, akTop, akRight];
  scrollbarbottompanel.autosize := True;

  vscrollbar := TScrollBar.Create(self);
  vscrollbar.kind := sbVertical;
  vscrollbar.Parent := self;
  vscrollbar.AnchorSideTop.Control := self;
  vscrollbar.anchorsideTop.Side := asrTop;
  vscrollbar.AnchorSideRight.Control := self;
  vscrollbar.anchorsideRight.Side := asrRight;
  vscrollbar.AnchorSideBottom.Control := scrollbarbottompanel;
  vscrollbar.anchorsideBottom.Side := asrTop;

  vscrollbar.Anchors := [akTop, akRight, akBottom];

  hscrollbar.BorderSpacing.Right := hscrollbar.Height;

  hscrollbar.OnChange := @scrollbar_change;
  vscrollbar.OnChange := @scrollbar_change;

end;

destructor TDiagram.Destroy;
var
  i: integer;
begin
  while links.Count > 0 do
    t_diagram_link(links[0]).Free;

  while blocks.Count > 0 do
    t_diagram_block(blocks[0]).Free;

  links.Free;
  links := nil;

  blocks.Free;
  blocks := nil;

  inherited Destroy;
end;

end.
