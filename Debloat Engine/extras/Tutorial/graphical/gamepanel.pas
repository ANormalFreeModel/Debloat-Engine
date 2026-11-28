unit gamepanel;

{$mode objfpc}{$H+}

interface

uses
  Windows, lmessages, Classes, SysUtils, Controls, ExtCtrls, GL, GLext, glu,
  Graphics, renderobject, Dialogs, types;

type
  tm_event = function(t_game_panel: TObject; meventtype: integer; Button: TMouseButton;
    Shift: TShiftState; X, Y: integer): boolean of object;
  TKEvent = function(t_game_panel: TObject; keventtype: integer; Key: word;
    Shift: TShiftState): boolean of object;

  t_game_panel = class(Tcustompanel)
  private
    glrc: HGLRC;
    ticker: TTimer;
    old_wnd_proc: TWndMethod;
    f_on_game_tick: TNotifyEvent;
    fOnRender: TNotifyEvent;

    key_event_handlers: array of TKEvent;
    mouse_event_handlers: array of tm_event;
    procedure mywndproc(var TheMessage: TLMessage);
    procedure tick(Sender: TObject);
  public
    background: record
      r, g, b: single;
      end;
    constructor Create(TheOwner: TComponent); override;
    procedure add_key_event_handler(keyevent: TKEvent; position: integer = -1);
    procedure remove_key_event_handler(keyevent: TKEvent);
    procedure add_mouse_event_handler(mouseEvent: tm_event; position: integer = -1);
    procedure remove_mouse_event_handler(mouseEvent: tm_event);
    procedure render;
    function pixel_pos_to_game_pos(x, y: integer): TPointf;
    function game_pos_to_pixel_pos(x, y: single): TPoint;
  protected
    procedure KeyDown(var Key: word; Shift: TShiftState); override;
    procedure KeyUp(var Key: word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure SetParent(NewParent: TWinControl); override;
  published
    property OnGameTick: TNotifyEvent read f_on_game_tick write f_on_game_tick;
    property OnGameRender: TNotifyEvent read fOnRender write fOnRender;

  end;

implementation

var
  z: boolean = False;
  t: array [0..10] of gluint;
  img: tpicture;

  pixels: array [0..11] of single = (0, 1, 0, 0.5, 0.5, 0.5, 1, 1, 1, 1, 0, 0);

  pp: pointer;

  r: single = 0;

procedure t_game_panel.KeyDown(var Key: word; Shift: TShiftState);
var
  i: integer;
begin

  inherited KeyDown(Key, Shift);
  for i := 0 to length(key_event_handlers) - 1 do
    if key_event_handlers[i](self, 0, key, shift) then break;
end;

procedure t_game_panel.KeyUp(var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  inherited KeyUp(Key, Shift);
  for i := 0 to length(key_event_handlers) - 1 do
    if key_event_handlers[i](self, 1, key, shift) then break;
end;

function t_game_panel.game_pos_to_pixel_pos(x, y: single): TPoint;
begin
  Result.x := trunc((1 + x) * (Width / 2));
  Result.y := trunc((1 + y) * (Height / 2));
end;

function t_game_panel.pixel_pos_to_game_pos(x, y: integer): TPointf;
begin
  Result.x := (x / (Width / 2)) - 1;
  Result.y := (y / (Height / 2)) - 1;
end;

procedure t_game_panel.MouseMove(Shift: TShiftState; X, Y: integer);
var
  i: integer;
begin
  inherited MouseMove(Shift, x, y);
  for i := 0 to length(mouse_event_handlers) - 1 do
    if mouse_event_handlers[i](self, 2, mbLeft, Shift, x, y) then break;
end;

procedure t_game_panel.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  i: integer;
begin
  inherited MouseDown(Button, Shift, x, y);
  for i := 0 to length(mouse_event_handlers) - 1 do
    if mouse_event_handlers[i](self, 1, Button, Shift, x, y) then break;

end;

procedure t_game_panel.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  i: integer;
begin
  inherited MouseDown(Button, Shift, x, y);
  for i := 0 to length(mouse_event_handlers) - 1 do
    if mouse_event_handlers[i](self, 0, Button, Shift, x, y) then break;
end;

procedure t_game_panel.add_key_event_handler(KeyEvent: TKEvent; position: integer = -1);
var
  i, j: integer;
begin
  setlength(key_event_handlers, length(key_event_handlers) + 1);

  if position = -1 then
    key_event_handlers[length(key_event_handlers) - 1] := KeyEvent
  else
  begin
    for i := position + 1 to length(key_event_handlers) - 2 do
      key_event_handlers[i] := key_event_handlers[i + 1];

    key_event_handlers[position] := KeyEvent;
  end;
end;

procedure t_game_panel.remove_key_event_handler(KeyEvent: TKEvent);
var
  i, j: integer;
begin
  i := 0;
  while i < length(key_event_handlers) do
  begin
    if (tmethod(key_event_handlers[i]).Data = tmethod(KeyEvent).Data) and
      (tmethod(key_event_handlers[i]).Code = tmethod(KeyEvent).Code) then
    begin
      for j := i to length(key_event_handlers) - 2 do
        key_event_handlers[j] := key_event_handlers[j + 1];

      setlength(key_event_handlers, length(key_event_handlers) - 1);
    end
    else
      Inc(i);
  end;
end;

procedure t_game_panel.add_mouse_event_handler(mouseEvent: tm_event; position: integer = -1);
var
  i, j: integer;
begin
  setlength(mouse_event_handlers, length(mouse_event_handlers) + 1);

  if position = -1 then
    mouse_event_handlers[length(mouse_event_handlers) - 1] := mouseEvent
  else
  begin
    for i := position + 1 to length(mouse_event_handlers) - 2 do
      mouse_event_handlers[i] := mouse_event_handlers[i + 1];

    mouse_event_handlers[position] := mouseEvent;
  end;
end;

procedure t_game_panel.remove_mouse_event_handler(mouseEvent: tm_event);
var
  i, j: integer;
begin
  i := 0;
  while i < length(mouse_event_handlers) do
  begin
    if (tmethod(mouse_event_handlers[i]).Data = tmethod(mouseEvent).Data) and
      (tmethod(mouse_event_handlers[i]).Code = tmethod(mouseEvent).Code) then
    begin
      for j := i to length(mouse_event_handlers) - 2 do
        mouse_event_handlers[j] := mouse_event_handlers[j + 1];

      setlength(mouse_event_handlers, length(mouse_event_handlers) - 1);
    end
    else
      Inc(i);
  end;
end;

procedure t_game_panel.render;
begin

  wglMakeCurrent(canvas.handle, glrc);

  glViewport(0, 0, Width, Height);

  glClearColor(background.r, background.g, background.b, 1.0);
  glClear(GL_COLOR_BUFFER_BIT);

  glMatrixMode(GL_MODELVIEW);
  glLoadIdentity();

  if not assigned(glActiveTexture) then
    pointer(glActiveTexture) := wglGetProcAddress('glActiveTexture');

  glEnable(GL_TEXTURE_2D);
  glTexEnvf(GL_TEXTURE_2D, GL_TEXTURE_ENV_MODE, GL_MODULATE);
  glDepthMask(GL_FALSE);
  glEnable(GL_BLEND);
  glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
  glColor4f(1.0, 1.0, 1.0, 1.0);

  if assigned(fOnRender) then
    fOnRender(self);

  glFlush();

  SwapBuffers(canvas.handle);
end;

procedure t_game_panel.mywndproc(var TheMessage: TLMessage);
begin
  if TheMessage.msg = lm_paint then
    render()
  else
    old_wnd_proc(TheMessage);
end;

procedure t_game_panel.tick(Sender: TObject);
begin
  if assigned(f_on_game_tick) then
    f_on_game_tick(self);

  render;
end;

procedure t_game_panel.SetParent(NewParent: TWinControl);
var
  pfd: TPixelFormatDescriptor;
  i: integer;
  oldparent: TWinControl;
begin
  oldparent := parent;
  inherited SetParent(NewParent);

  if (NewParent <> nil) and (oldparent = nil) then
  begin
    glrc := wglCreateContext(canvas.handle);

    if glrc = 0 then
    begin
      pfd.nSize := sizeof(pfd);
      pfd.nVersion := 1;
      pfd.dwFlags := PFD_DRAW_TO_WINDOW or PFD_SUPPORT_OPENGL or PFD_DOUBLEBUFFER;
      pfd.iPixelType := PFD_TYPE_RGBA;
      pfd.cColorBits := 24;
      pfd.cRedBits := 0;
      pfd.cRedShift := 0;
      pfd.cGreenBits := 0;
      pfd.cGreenShift := 0;
      pfd.cBlueBits := 0;
      pfd.cBlueShift := 0;
      pfd.cAlphaBits := 0;
      pfd.cAlphaShift := 0;
      pfd.cAccumBits := 0;
      pfd.cAccumRedBits := 0;
      pfd.cAccumGreenBits := 0;
      pfd.cAccumBlueBits := 0;
      pfd.cAccumAlphaBits := 0;
      pfd.cDepthBits := 16;
      pfd.cStencilBits := 0;
      pfd.cAuxBuffers := 0;
      pfd.iLayerType := PFD_MAIN_PLANE;
      pfd.bReserved := 0;
      pfd.dwLayerMask := 0;
      pfd.dwVisibleMask := 0;
      pfd.dwDamageMask := 0;

      i := ChoosePixelFormat(canvas.handle, @pfd);
      SetPixelFormat(canvas.handle, i, @pfd);

      glrc := wglCreateContext(canvas.handle);

      wglMakeCurrent(canvas.handle, glrc);

      if not Load_GL_version_1_3() then
      begin
        ticker.Enabled := False;
        MessageDlg('OpenGL 1.3 or later is required', mtError, [mbOK], 0);
        ExitProcess(13);
      end;
    end;
  end;

  SetFocus;
end;

constructor t_game_panel.Create(TheOwner: TComponent);
begin

  inherited Create(TheOwner);
  old_wnd_proc := WindowProc;

  windowproc := TWndMethod(@mywndproc);

  ticker := ttimer.Create(self);
  ticker.OnTimer := @tick;
  ticker.Interval := 16;
  ticker.Enabled := True;
end;

initialization

end.
