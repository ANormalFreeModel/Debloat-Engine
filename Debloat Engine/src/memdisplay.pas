unit memdisplay;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, ExtCtrls, Controls, LMessages, Graphics, GL, glu,
  Math, Dialogs, GLext, betterControls;

type
  t_current_overlay = record
    x, y, Width, Height: integer;
    Data: pointer;
  end;
  p_current_overlay = ^t_current_overlay;

type
  t_on_data_event = function(newAddress: ptruint; prefered_minimum_size: integer;
    var newbase: pointer; var newsize: integer): boolean of object;

  t_on_request_text_event = function(Address: ptruint): string of object;

type
  t_mem_display = class(Tcustompanel)
  private

    old_wnd_proc: TWndMethod;

    {$ifdef windows}
    hglrc: HGLRC;
    {$endif}
    updater: TIdleTimer;

    fType: integer;
    fPixelFormat: integer;

    f_max_char_count: integer;

    f_on_request_text: t_on_request_text_event;

    hasFont: boolean;

    procedure wndproc_mem(var TheMessage: TLMessage);
    procedure Resize; override;
    procedure updaterevent(Sender: TObject);
    procedure SetZoom(z: single);
    procedure recenter_drag;
  protected
    mapr, mapg, mapb: array of single;
    procedure SetParent(NewParent: TWinControl); override;

    procedure set_max_char_count(v: integer);
    procedure reconfig_pixel_byte_size;
  public
    p: pointer;
    size: integer;
    fOnData: t_on_data_event;
    f_pixel_byte_size: integer;
    fZoom: single;
    fPitch: integer;
    address: ptruint;
    fXpos, fYpos: integer;
    pos_origin: TPoint;
    address_origin: ptruint;
    drag_address: boolean;
    DragOrigin: TPoint;
    isDragging: boolean;
    totaldiff: qword;
    ticks: integer;
    lastdiff: qword;
    procedure limit_coordinates;
    procedure setupFont;
    function MoveTo(xpos, ypos: integer): boolean;
    procedure setFormat(format: integer);
    procedure setType(t: integer);

    procedure setPitch(pitch: integer);
    procedure setPointer(address: ptruint); overload;
    procedure setPointer(address: ptruint; p: pointer; size: integer); overload;
    procedure update; override;
    procedure repaint; override;
    procedure render;

    function get_address_from_screen_position(x: integer; y: integer): ptruint;

    function get_top_left_pixel_coordinates: TPoint;
    function get_bottom_right_pixel_coordinates: TPoint;
    function get_top_left_address: ptruint;

    property onData: t_on_data_event read fOnData write fOnData;
    property on_request_text: t_on_request_text_event
      read f_on_request_text write f_on_request_text;
    property max_char_count: integer read f_max_char_count write set_max_char_count;

    property zoom: single read fZoom write setZoom;
    property pitch: integer read fPitch;

    constructor Create(TheOwner: TComponent); override;
  published
    property OnMouseMove;
    property OnMouseDown;
    property OnMouseUp;
    property OnMouseWheel;
    property OnDblClick;
  end;

implementation

uses ProcessHandlerUnit;

resourcestring
  rs_on_data_returned_a_too_small_memory_region =
    'OnData returned a too small memory region. It should have returned false instead';
  rs_failure_creating_opengl_window = 'failure creating opengl window';

procedure clamp_address(var a: PtrUInt);
begin
  if (Assigned(processhandler)) then
    if (not processhandler.is64Bit) then
      a := a and $FFFFFFFF;
end;

procedure t_mem_display.setPointer(address: ptruint);
var
  newp: pointer;
  newsize: integer;
begin
  self.address := address;

  if assigned(fOnData) and fOnData(address, size, newp, newsize) then
  begin
    p := newp;
    size := newsize;
    limit_coordinates;
    render;
  end
  else
  begin
    self.p := nil;
    size := -1;
  end;
end;

procedure t_mem_display.setPointer(address: ptruint; p: pointer; size: integer);
var
  newp: pointer;
  newsize: integer;
begin
  self.address := address;
  self.p := p;
  self.size := size;

  if assigned(fOnData) and fOnData(address, size, newp, newsize) then
  begin
    p := newp;
    size := newsize;

    limit_coordinates;

    render;
  end;

end;

procedure t_mem_display.reconfig_pixel_byte_size;
var
  old_address: integer;
begin
  old_address := get_top_left_address;
  f_pixel_byte_size := 4;

  case ftype of
    GL_UNSIGNED_BYTE, GL_BYTE:
    begin
      case fpixelformat of
        GL_COLOR_INDEX: f_pixel_byte_size := 1;
        GL_BGR, GL_RGB: f_pixel_byte_size := 3;
        GL_RGBA, GL_BGRA: f_pixel_byte_size := 4;
      end;
    end;

    GL_UNSIGNED_SHORT, GL_SHORT:
    begin
      case fpixelformat of
        GL_COLOR_INDEX: f_pixel_byte_size := 1 * 2;
        GL_BGR, GL_RGB: f_pixel_byte_size := 3 * 2;
        GL_RGBA, GL_BGRA: f_pixel_byte_size := 4 * 2;
      end;
    end;

    GL_UNSIGNED_INT, GL_INT, GL_FLOAT:
    begin
      case fpixelformat of
        GL_COLOR_INDEX: f_pixel_byte_size := 1 * 4;
        GL_BGR, GL_RGB: f_pixel_byte_size := 3 * 4;
        GL_RGBA, GL_BGRA: f_pixel_byte_size := 4 * 4;
      end;
    end;

    GL_UNSIGNED_BYTE_3_3_2, GL_UNSIGNED_BYTE_2_3_3_REV: f_pixel_byte_size := 1;
    GL_UNSIGNED_SHORT_5_6_5, GL_UNSIGNED_SHORT_5_6_5_REV,
    GL_UNSIGNED_SHORT_4_4_4_4, GL_UNSIGNED_SHORT_4_4_4_4_REV,
    GL_UNSIGNED_SHORT_5_5_5_1, GL_UNSIGNED_SHORT_1_5_5_5_REV: f_pixel_byte_size := 2;
    GL_UNSIGNED_INT_8_8_8_8, GL_UNSIGNED_INT_8_8_8_8_REV,
    GL_UNSIGNED_INT_10_10_10_2, GL_UNSIGNED_INT_2_10_10_10_REV: f_pixel_byte_size := 4;
  end;

  fxpos := 0;
  fypos := 0;
  setPointer(old_address);
  limit_coordinates;
  render;
end;

procedure t_mem_display.setType(t: integer);
begin
  fType := t;

  reconfig_pixel_byte_size();
end;

procedure t_mem_display.setFormat(format: integer);
begin

  fPixelFormat := format;
  reconfig_pixel_byte_size;
end;

procedure t_mem_display.setPitch(pitch: integer);
var
  old_address, newaddress: ptruint;
  diff: int64;
begin
  fPitch := pitch;
  if fPitch <= 0 then
    fPitch := 1
  else if (fPitch > 50000) then
    fPitch := 50000;
  render;
end;

procedure t_mem_display.updaterevent(Sender: TObject);
begin
  render;
end;

function t_mem_display.get_address_from_screen_position(x: integer; y: integer): ptruint;
var
  c: tpoint;
begin
  c.x := trunc((-fxpos + x) / fzoom);
  c.y := trunc((fypos + y) / fzoom);
  Result := self.address + c.y * fPitch + c.x * f_pixel_byte_size;
  clamp_address(Result);
end;

function t_mem_display.get_top_left_address: ptruint;
var
  c: tpoint;
begin
  c := get_top_left_pixel_coordinates;
  Result := self.address + c.y * fPitch + c.x * f_pixel_byte_size;
  clamp_address(Result);
end;

function t_mem_display.get_top_left_pixel_coordinates: TPoint;
begin
  Result.x := trunc(-fxpos / fzoom);
  Result.y := trunc(fypos / fzoom);
end;

function t_mem_display.get_bottom_right_pixel_coordinates: TPoint;
begin
  Result.x := min((fPitch div f_pixel_byte_size) - 1, trunc((-fxpos + Width) / fzoom));
  Result.y := min((size div fPitch) - 1, trunc((fypos + Height) / fzoom));
end;

procedure t_mem_display.limit_coordinates;
var
  visiblepixelwidth: integer;
  visiblerows: integer;
  newp: pointer;
  newsize: integer;

  bytesPerRow: integer;
  pixels_per_row: integer;
  preferedsize: integer;
  a: ptruint;
  f: single;

  row: single;
begin
  if (f_pixel_byte_size <= 0) then
    f_pixel_byte_size := 1;

  visiblepixelwidth := trunc(Width / fZoom);
  visiblerows := trunc(Height / fzoom);
  bytesperrow := fPitch;
  pixels_per_row := bytesperrow div f_pixel_byte_size;

  if (-fxpos / fzoom) > (pixels_per_row) - (visiblepixelwidth div 2) then
    fxpos := -trunc(((pixels_per_row) - (visiblepixelwidth div 2)) * fZoom);

  if fXpos > 0 then
    fXpos := 0;

  a := address;
  preferedsize := (visiblerows + 16) * bytesperrow;

  row := fYpos / fZoom;
  if (row > 0) and (row * bytesperrow > (size - (visiblerows * bytesperrow))) then
  begin
    a := get_top_left_address;
    if assigned(fOnData) and fOnData(a, preferedsize, newp, newsize) then
    begin
      if newsize < preferedsize then
        raise Exception.Create(rs_on_data_returned_a_too_small_memory_region);

      address := a;
      p := newp;
      size := newsize;

      f := fypos / fZoom;
      f := abs(f - trunc(f));
      f := f * fZoom;

      fypos := trunc(fzoom - f);
      if isDragging then
        recenter_drag;

      limit_coordinates;
    end
    else
    begin

      if row * bytesperrow > size - ((visiblerows * bytesperrow) / 2) then
      begin
        row := (size div bytesperrow) - (visiblerows / 2);

        fypos := trunc(row * fzoom);

        if isDragging then
          recenter_drag;

      end;
    end;

  end;

  if fYpos < 0 then
  begin
    a := self.address - ceil(-(fypos / fzoom)) * bytesperrow;
    clamp_address(a);
    if assigned(fOnData) and fOnData(a, preferedsize, newp, newsize) then
    begin
      address := a;
      p := newp;
      size := newsize;

      f := fypos / fZoom;
      f := abs(f - trunc(f));
      f := f * fZoom;
      fypos := trunc(fZoom - f);
      if isDragging then
        recenter_drag;

      limit_coordinates;
    end
    else
    begin
      fYpos := 0;
      if isDragging then
        recenter_drag;
    end;
  end;

end;

function t_mem_display.MoveTo(Xpos, Ypos: integer): boolean;
begin
  Result := True;

  fXpos := Xpos;
  fYpos := Ypos;

  limit_coordinates;

  render;
end;

procedure t_mem_display.SetZoom(z: single);
begin
  if (z < 0.125) then
    exit;
  if (z > 256) then
    exit;
  fZoom := z;
end;

procedure t_mem_display.set_max_char_count(v: integer);
begin
  f_max_char_count := v;
  setupFont;
  render;
end;

procedure t_mem_display.setupFont;
var
  z: integer;
begin

  {$ifdef windows}
  z:=floor(fZoom/((f_max_char_count+1)/2));
  if z>0 then
  begin
    canvas.font.Height:=z;
    hasFont:=wglUseFontBitmaps(canvas.handle, 0, 255, 1000);
  end
  else
    hasFont:=false;

  {$endif}
end;

procedure t_mem_display.SetParent(NewParent: TWinControl);
{$ifdef windows}
var
  pfd: TPixelFormatDescriptor;
  i: integer;
  oldparent: TWinControl;
{$endif}
begin
  {$ifdef windows}
  oldparent:=parent;
  inherited SetParent(NewParent);

  if (NewParent<>nil) and (oldparent=nil) then
  begin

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
      raise exception.create(rs_failure_creating_opengl_window);
  end;
  {$endif}
end;

procedure t_mem_display.resize;
begin

end;

procedure t_mem_display.update;
begin

end;

procedure t_mem_display.repaint;
begin

end;

procedure t_mem_display.wndproc_mem(var TheMessage: TLMessage);
begin
  if TheMessage.msg = lm_paint then
    render()
  else
    old_wnd_proc(TheMessage);
end;

procedure t_mem_display.render;
var
  i, j, k, w, h: integer;
  maxheight: integer;
  before: TLargeInteger;
  after: TLargeInteger;
  diff: TLargeInteger;

  constantAlpha: float;
  row: single;
  overlay: p_current_overlay;
  x, y: single;
  r: trect;
  f: THandle;
  tl, br: TPoint;
  s: TStringList;
begin
  {$ifdef windows}
  QueryPerformanceCounter(before);

  if parent=nil then exit;

  if not hasfont then
    setupFont;

  if (size<=0) or (p=nil) then
    exit;

  wglMakeCurrent(canvas.handle, hglrc);
  glPixelTransferf(GL_ALPHA_SCALE, 0.0);
  glPixelTransferf(GL_ALPHA_BIAS,  1.0);
  glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
  glClearIndex(0.0);
  glClear(GL_COLOR_BUFFER_BIT);

  if (fpixelformat=GL_COLOR_INDEX) then
  begin
    glPixelTransferi(GL_MAP_COLOR, GL_TRUE);
    glPixelTransferi(GL_INDEX_OFFSET, 1);
    glPixelMapfv(GL_PIXEL_MAP_I_TO_R, 256, @mapr[0]);
    glPixelMapfv(GL_PIXEL_MAP_I_TO_G, 256, @mapg[0]);
    glPixelMapfv(GL_PIXEL_MAP_I_TO_B, 256, @mapb[0]);
    constantAlpha:=1;
    glPixelMapfv(GL_PIXEL_MAP_I_TO_A, 1, @constantAlpha);
    glPixelTransferi(GL_INDEX_SHIFT, 0);
    glPixelTransferi(GL_INDEX_OFFSET, 0);
    glPixelTransferi(GL_MAP_COLOR, GL_TRUE);
  end
  else
  begin
    glPixelTransferi(GL_MAP_COLOR, GL_FALSE);
  end;
  glDisable(GL_DITHER);
  glShadeModel(GL_FLAT);
  glClearColor(0.0, 0.0, 0.0, 0.5);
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

  glViewport(fXpos, fYpos, width, height);
  glPixelZoom(fZoom, -fZoom);
  glRasterPos2f(0,0);

  if p<>nil then
  begin
    maxheight:=size div fPitch;
    maxheight:=min(ceil((height+fypos) / fzoom), maxheight);

    row:=fypos / fZoom;
    i:=fpitch*trunc(row);
    if i<0 then
        i:=0;
    glDrawPixels(fPitch div f_pixel_byte_size, maxheight, fpixelformat,fType, p);
  end;

  if hasfont and (fZoom>8) and (assigned(f_on_request_text)) then
  begin
    glListBase(1000);

    tl:=get_top_left_pixel_coordinates;

    br:=get_bottom_right_pixel_coordinates;
    glRasterPos2f(0,0);
    s:=tstringlist.create;
    for i:=tl.x to br.x do
      for j:=tl.y to br.y do
      begin
        s.Text:=f_on_request_text(address+(j*fpitch)+i*f_pixel_byte_size);

        for k:=0 to s.Count-1 do
        begin
          h:=canvas.TextHeight(s[k]);

          w:=canvas.TextWidth(s[k]);
          x:=i*fZoom+0.5*fZoom-(w/2);
          y:=h*(k+1)+j*fzoom;

          if x<0 then x:=0;
          if y<0 then y:=0;

          glViewport(trunc(fXpos+x), trunc(fYpos-y), width, height);
          glRasterPos2f(0,0);

          glCallLists(length(s[k]), GL_UNSIGNED_BYTE, pchar(s[k]));
        end;
      end;
    s.free;
  end;

  SwapBuffers(canvas.handle);
  QueryPerformanceCounter(after);

  lastdiff:=after-before;
  inc(totaldiff, lastdiff);
  inc(ticks);
  {$endif}
end;

constructor t_mem_display.Create(TheOwner: TComponent);
var
  i: integer;
begin
  inherited Create(TheOwner);

  f_max_char_count := 5;

  setlength(mapr, 256);
  for i := 0 to 255 do
    mapr[i] := (i and 7) / 7.0;

  setlength(mapg, 256);
  for i := 0 to 255 do
    mapg[i] := ((i and $38) >> 3) / 7.0;

  setlength(mapb, 256);
  for i := 0 to 255 do
    mapb[i] := ((i and $c0) >> 6) / 3.0;

  old_wnd_proc := WindowProc;
  WindowProc := wndproc_mem;

  fZoom := 32;
  ftype := GL_UNSIGNED_BYTE;
  setFormat(GL_RGBA);
  setPitch(128);

  updater := TIdleTimer.Create(self);
  updater.interval := 100;
  updater.OnTimer := updaterevent;
end;

procedure t_mem_display.recenter_drag;
var
  p: tpoint;
begin
  if isDragging then
  begin
    p := self.ScreenToClient(mouse.cursorpos);
    MouseDown(mbLeft, [], p.x, p.y);
  end;
end;

end.
