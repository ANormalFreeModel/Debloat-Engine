unit LuaCanvas;

{$mode delphi}

interface

uses
  Classes, SysUtils, Graphics, GraphType, lua, lualib, lauxlib, LuaHandler,
  fpcanvas, LCLType, LCLIntf;

procedure initialize_lua_canvas(L: Plua_State);
procedure draw_with_mask(DestCanvas: TCanvas; Dx, Dy, Dw, Dh: integer; graph: TRasterImage;
  Sx, Sy, Sw, Sh: integer);

implementation

uses luaclass, luaobject, textrender;

function canvas_clear(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  canvas.Clear;
  Result := 0;
end;

function canvas_get_pen(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  luaclass_new_class(L, canvas.pen);
  Result := 1;
end;

function canvas_get_brush(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  luaclass_new_class(L, canvas.brush);
  Result := 1;
end;

function canvas_get_font(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  luaclass_new_class(L, canvas.font);
  Result := 1;
end;

function canvas_get_width(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  lua_pushinteger(L, canvas.Width);
  Result := 1;
end;

function canvas_get_height(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  lua_pushinteger(L, canvas.Height);
  Result := 1;
end;

function canvas_get_handle(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  lua_pushinteger(L, canvas.handle);
  Result := 1;
end;

function canvas_set_handle(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  if lua_gettop(L) >= 1 then
  begin
    canvas := luaclass_get_class_object(L);
    canvas.handle := lua_tointeger(L, 1);
  end;
  Result := 0;
end;

function canvas_line(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  sourcex: integer;
  sourcey: integer;
  destinationx: integer;
  destinationy: integer;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);

  if lua_gettop(L) >= 4 then
  begin
    sourcex := lua_tointeger(L, -4);
    sourcey := lua_tointeger(L, -3);
    destinationx := lua_tointeger(L, -2);
    destinationy := lua_tointeger(L, -1);
    canvas.Line(sourcex, sourcey, destinationx, destinationy);
  end;
end;

function canvas_line_to(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  destinationx: integer;
  destinationy: integer;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    destinationx := lua_tointeger(L, -2);
    destinationy := lua_tointeger(L, -1);
    canvas.LineTo(destinationx, destinationy);
  end;
end;

function canvas_move_to(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  destinationx: integer;
  destinationy: integer;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);

  if lua_gettop(L) >= 2 then
  begin
    destinationx := lua_tointeger(L, -2);
    destinationy := lua_tointeger(L, -1);
    canvas.MoveTo(destinationx, destinationy);
  end;
end;

function canvas_rect(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x1, y1: integer;
  x2, y2: integer;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);

  if lua_gettop(L) >= 4 then
  begin
    x1 := lua_tointeger(L, -4);
    y1 := lua_tointeger(L, -3);
    x2 := lua_tointeger(L, -2);
    y2 := lua_tointeger(L, -1);

    canvas.Rectangle(x1, y1, x2, y2);
  end;
end;

function canvas_fill_rect(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x1, y1: integer;
  x2, y2: integer;
  r: trect;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) = 1 then
  begin

    if lua_istable(L, 1) then
    begin
      r := lua_to_rect(L, 1);
      canvas.FillRect(r);
    end;
  end
  else
  if lua_gettop(L) >= 4 then
  begin
    x1 := lua_tointeger(L, 1);
    y1 := lua_tointeger(L, 2);
    x2 := lua_tointeger(L, 3);
    y2 := lua_tointeger(L, 4);

    canvas.FillRect(x1, y1, x2, y2);
  end;
end;

function canvas_round_rect(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x1, y1: integer;
  x2, y2: integer;
  rx, ry: integer;
  r: trect;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);

  if lua_gettop(L) = 3 then
  begin
    if lua_istable(L, 1) then
    begin
      r := lua_to_rect(L, 1);
      rx := lua_tointeger(L, 2);
      ry := lua_tointeger(L, 3);

      canvas.RoundRect(r, rx, ry);
    end;
  end
  else
  if lua_gettop(L) >= 6 then
  begin
    x1 := lua_tointeger(L, 1);
    y1 := lua_tointeger(L, 2);
    x2 := lua_tointeger(L, 3);
    y2 := lua_tointeger(L, 4);

    rx := lua_tointeger(L, 5);
    ry := lua_tointeger(L, 6);

    canvas.RoundRect(x1, y1, x2, y2, rx, ry);
  end;
end;

function canvas_draw_focus_rect(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x1, y1: integer;
  x2, y2: integer;
  r: trect;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 4 then
  begin
    x1 := lua_tointeger(L, 1);
    y1 := lua_tointeger(L, 2);
    x2 := lua_tointeger(L, 3);
    y2 := lua_tointeger(L, 4);

    canvas.DrawFocusRect(rect(x1, y1, x2, y2));
  end
  else
  if lua_gettop(L) = 1 then
  begin
    r := lua_to_rect(L, 1);
    canvas.DrawFocusRect(r);
  end;
end;

function canvas_text_out(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x: integer;
  y: integer;
  Text: string;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 3 then
  begin
    x := lua_tointeger(L, -3);
    y := lua_tointeger(L, -2);
    Text := lua_tostring(L, -1);
    canvas.TextOut(x, y, Text);
  end;
end;

function canvas_text_rect(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  rect: TRect;
  x, y: integer;
  Text: string;

  outrect: Trect;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 4 then
  begin
    rect := lua_to_rect(L, 1);
    x := lua_tointeger(L, 2);
    y := lua_tointeger(L, 3);
    Text := Lua_ToString(L, 4);
    outrect := render_formatted_text(canvas, rect, x, y, Text);

    lua_pushrect(L, outrect);
    Result := 1;
  end;

end;

function canvas_get_text_width(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  Text: string;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Text := lua_tostring(L, -1);
    lua_pushinteger(L, canvas.GetTextWidth(Text));
    Result := 1;
  end;
end;

function canvas_get_text_height(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  Text: string;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Text := lua_tostring(L, -1);
    lua_pushinteger(L, canvas.GetTextHeight(Text));
    Result := 1;
  end;
end;

function canvas_get_pixel(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x, y: integer;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    x := lua_tointeger(L, -2);
    y := lua_tointeger(L, -1);

    lua_pushinteger(L, canvas.Pixels[x, y]);
    Result := 1;
  end;
end;

function canvas_set_pixel(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x, y: integer;
  color: TColor;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 3 then
  begin
    x := lua_tointeger(L, -3);
    y := lua_tointeger(L, -2);
    color := TColor(lua_tointeger(L, -1));

    canvas.Pixels[x, y] := color;
  end;
end;

function canvas_flood_fill(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x, y: integer;
  fillstyle: TFillStyle;
  fillcolor: TColor;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);

  fillstyle := fsSurface;

  if lua_gettop(L) >= 2 then
  begin
    x := lua_tointeger(L, 1);
    y := lua_tointeger(L, 2);

    if lua_gettop(L) >= 3 then
      fillcolor := lua_tointeger(L, 3)
    else
      fillcolor := canvas.Pixels[x, y];

    if lua_gettop(L) >= 4 then
      fillstyle := TFillStyle(lua_tointeger(L, 4));

    canvas.floodfill(X, Y, FillColor, FillStyle);
  end;
end;

function canvas_ellipse(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x1, y1: integer;
  x2, y2: integer;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 4 then
  begin
    x1 := lua_tointeger(L, -4);
    y1 := lua_tointeger(L, -3);
    x2 := lua_tointeger(L, -2);
    y2 := lua_tointeger(L, -1);
    canvas.Ellipse(x1, y1, x2, y2);
  end;
end;

function canvas_gradient_fill(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x1, y1: integer;
  x2, y2: integer;
  startcolor, stopcolor: tcolor;
  direction: integer;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 7 then
  begin
    x1 := lua_tointeger(L, -7);
    y1 := lua_tointeger(L, -6);
    x2 := lua_tointeger(L, -5);
    y2 := lua_tointeger(L, -4);

    startcolor := lua_tointeger(L, -3);
    stopcolor := lua_tointeger(L, -2);
    direction := lua_tointeger(L, -1);

    canvas.GradientFill(rect(x1, y1, x2, y2), startcolor, stopcolor, TGradientDirection(direction));
  end;
end;

procedure draw_with_mask(DestCanvas: TCanvas; Dx, Dy, Dw, Dh: integer; graph: TRasterImage;
  Sx, Sy, Sw, Sh: integer);
var
  UseMaskHandle: HBitmap;
  SrcDC: hDC;
  DestDC: hDC;
begin
  if (graph.Width = 0) or (graph.Height = 0) then Exit;

  if graph.Masked then
    UseMaskHandle := graph.MaskHandle
  else
    UseMaskHandle := 0;

  SrcDC := graph.Canvas.GetUpdatedHandle([csHandleValid]);
  DestCanvas.Changing;
  DestDC := DestCanvas.GetUpdatedHandle([csHandleValid]);
  StretchMaskBlt(DestDC, Dx, Dy, Dw, Dh,
    SrcDC, Sx, Sy, Sw, Sh, UseMaskHandle, Sx, Sy, DestCanvas.CopyMode);
  DestCanvas.Changed;
end;

function canvas_draw_with_mask(L: PLua_State): integer; cdecl;
var
  graphic: TGraphic;
  d_canvas: TCanvas;
  d_x1, d_y1: integer;
  d_x2, d_y2: integer;
  s_x1, s_y1: integer;
  s_x2, s_y2: integer;
begin
  Result := 0;
  d_canvas := luaclass_get_class_object(L);

  if lua_gettop(L) >= 9 then
  begin
    d_x1 := lua_tointeger(L, -9);
    d_y1 := lua_tointeger(L, -8);
    d_x2 := lua_tointeger(L, -7);
    d_y2 := lua_tointeger(L, -6);

    graphic := lua_to_ce_user_data(L, -5);
    s_x1 := lua_tointeger(L, -4);
    s_y1 := lua_tointeger(L, -3);
    s_x2 := lua_tointeger(L, -2);
    s_y2 := lua_tointeger(L, -1);
    draw_with_mask(d_canvas, d_x1, d_y1, d_x2 - d_x1, d_y2 - d_y1, TRasterImage(graphic),
      s_x1, s_y1, s_x2 - s_x1, s_y2 - s_y1);
  end;
end;

function canvas_copy_rect(L: PLua_State): integer; cdecl;
var
  s_canvas: TCanvas;
  d_canvas: TCanvas;
  d_x1, d_y1: integer;
  d_x2, d_y2: integer;
  s_x1, s_y1: integer;
  s_x2, s_y2: integer;
begin
  Result := 0;
  d_canvas := luaclass_get_class_object(L);

  if lua_gettop(L) >= 9 then
  begin
    d_x1 := lua_tointeger(L, -9);
    d_y1 := lua_tointeger(L, -8);
    d_x2 := lua_tointeger(L, -7);
    d_y2 := lua_tointeger(L, -6);

    s_canvas := lua_to_ce_user_data(L, -5);
    s_x1 := lua_tointeger(L, -4);
    s_y1 := lua_tointeger(L, -3);
    s_x2 := lua_tointeger(L, -2);
    s_y2 := lua_tointeger(L, -1);

    d_canvas.CopyRect(rect(d_x1, d_y1, d_x2, d_y2), s_canvas, rect(s_x1, s_y1, s_x2, s_y2));
  end;
end;

function canvas_draw(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  x, y: integer;
  graphic: TGraphic;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 3 then
  begin
    x := lua_tointeger(L, 1);
    y := lua_tointeger(L, 2);
    graphic := lua_to_ce_user_data(L, 3);

    canvas.draw(x, y, graphic);
  end;
end;

function canvas_stretch_draw(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  r: trect;
  graphic: TGraphic;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    r := lua_to_rect(L, 1);
    graphic := lua_to_ce_user_data(L, 2);

    canvas.StretchDraw(r, graphic);
  end;
end;

function canvas_get_pen_position(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
begin
  canvas := luaclass_get_class_object(L);
  lua_pushinteger(L, canvas.PenPos.x);
  lua_pushinteger(L, canvas.PenPos.y);
  Result := 2;
end;

function canvas_set_pen_position(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;

  pos: tpoint;
begin
  Result := 0;
  canvas := luaclass_get_class_object(L);
  if lua_gettop(L) >= 2 then
  begin
    Pos.x := lua_toInteger(L, -2);
    Pos.y := lua_toInteger(L, -1);
    canvas.PenPos := pos;
  end;
end;

function canvas_get_clip_rect(L: PLua_State): integer; cdecl;
var
  canvas: TCanvas;
  cr: Trect;
begin
  canvas := luaclass_get_class_object(L);
  cr := canvas.ClipRect;
  lua_pushrect(L, cr);
  Result := 1;
end;

procedure canvas_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', canvas_clear);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBrush', canvas_get_brush);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPen', canvas_get_pen);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getFont', canvas_get_font);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getWidth', canvas_get_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getHeight', canvas_get_height);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'line', canvas_line);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'lineTo', canvas_line_to);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'moveTo', canvas_move_to);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'rect', canvas_rect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'fillRect', canvas_fill_rect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'roundRect', canvas_round_rect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'textOut', canvas_text_out);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'textRect', canvas_text_rect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTextWidth',
    canvas_get_text_width);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTextHeight',
    canvas_get_text_height);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPixel', canvas_get_pixel);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPixel', canvas_set_pixel);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'floodFill', canvas_flood_fill);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'ellipse', canvas_ellipse);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'gradientFill',
    canvas_gradient_fill);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'copyRect', canvas_copy_rect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'draw', canvas_draw);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'stretchDraw', canvas_stretch_draw);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'drawWithMask',
    canvas_draw_with_mask);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getPenPosition',
    canvas_get_pen_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setPenPosition',
    canvas_set_pen_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getClipRect',
    canvas_get_clip_rect);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'drawFocusRect',
    canvas_draw_focus_rect);

  luaclass_add_property_to_table(L, metatable, userdata, 'Brush', canvas_get_brush, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Pen', canvas_get_pen, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Font', canvas_get_font, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Width', canvas_get_width, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Height', canvas_get_height, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Handle', canvas_get_handle,
    canvas_set_handle);

end;

procedure initialize_lua_canvas;
begin
  lua_register(L, 'canvas_getBrush', canvas_get_brush);
  lua_register(L, 'canvas_getPen', canvas_get_pen);
  lua_register(L, 'canvas_getFont', canvas_get_font);
  lua_register(L, 'canvas_getWidth', canvas_get_width);
  lua_register(L, 'canvas_getHeight', canvas_get_height);
  lua_register(L, 'canvas_line', canvas_line);
  lua_register(L, 'canvas_lineTo', canvas_line_to);
  lua_register(L, 'canvas_rect', canvas_rect);
  lua_register(L, 'canvas_fillRect', canvas_fill_rect);
  lua_register(L, 'canvas_textOut', canvas_text_out);
  lua_register(L, 'canvas_getTextWidth', canvas_get_text_width);
  lua_register(L, 'canvas_getTextHeight', canvas_get_text_height);
  lua_register(L, 'canvas_getPixel', canvas_get_pixel);
  lua_register(L, 'canvas_setPixel', canvas_set_pixel);
  lua_register(L, 'canvas_floodFill', canvas_flood_fill);
  lua_register(L, 'canvas_ellipse', canvas_ellipse);
  lua_register(L, 'canvas_gradientFill', canvas_gradient_fill);
  lua_register(L, 'canvas_copyRect', canvas_copy_rect);
  lua_register(L, 'canvas_draw', canvas_draw);
  lua_register(L, 'canvas_getPenPosition', canvas_get_pen_position);
  lua_register(L, 'canvas_setPenPosition', canvas_set_pen_position);
end;

initialization
  luaclass_register(TCanvas, canvas_add_meta_data);

end.
