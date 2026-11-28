unit diagramtypes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls{$ifdef windows}, GL{$endif}, betterControls;

type
  t_diagram_block_side = (dbsTop, dbsLeft, dbsRight, dbsBottom, dbs_top_left,
    dbs_top_right, dbs_bottom_left, dbs_bottom_right);

  t_arrow_style = (as_origin, as_destination, as_points, as_center_between_points, as_center);
  t_arrow_styles = set of t_arrow_style;

  t_diagram_config = class
  public
    owner: TCustomControl;
    canvas: TCanvas;
    line_thickness: integer;
    LineColor: TColor;
    plot_point_color: TColor;
    plot_point_size: integer;
    backgroundColor: TColor;
    draw_plot_points: boolean;

    block_text_color_no_markup: tcolor;
    block_background: tcolor;

    arrow_styles: t_arrow_styles;
    arrowSize: integer;
    scrollx, scrolly, maxscrollx, maxscrolly: integer;
    zoom: single;

    {$ifdef windows}
    use_open_gl: boolean;
    {$endif}
    can_usebuffers: boolean;

    {$ifdef windows}
    plotpointvertexbuf: GLint;
    plotpointindexbuf: GLint;
    {$endif}

    constructor Create(_owner: TCustomControl);
  end;

implementation

constructor t_diagram_config.Create(_owner: TCustomControl);
begin
  owner := _owner;
  canvas := _owner.Canvas;
  line_thickness := 3;
  LineColor := clBlack;
  plot_point_color := 3;
  plot_point_size := 4;
  backgroundcolor := clGreen;
  draw_plot_points := True;
  block_background := $d0d0d0;

  arrowsize := 5;

  block_text_color_no_markup := clBlack;
end;

end.
