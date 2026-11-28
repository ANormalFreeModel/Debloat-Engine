
unit CECustomButton;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Controls, ExtCtrls, betterControls;

type
  tce_custom_button_state = (sbs_highlighted, sbs_down, sbs_has_focus);
  tce_custom_button_states = set of tce_custom_button_state;

  tce_custom_button = class(TCustomControl)
  private

    fAlignment: TAlignment;

    fScaled: boolean;
    fDrawFocusRect: boolean;
    f_focus_elipse_color: TColor;

    has_set_rounding: boolean;
    frounding_x: integer;
    frounding_y: integer;
    f_custom_drawn: boolean;
    fgrow_font: boolean;
    f_show_prefix: boolean;

    fButtonColor: Tcolor;
    f_button_highlighted_color: TColor;
    f_button_down_color: TColor;
    fDrawBorder: boolean;
    fBorderColor: Tcolor;
    fbordersize: integer;
    f_focused_size: integer;

    fbutton_animation_speed: dword;

    btnstate: tce_custom_button_states;

    autofontsize: integer;

    timer: TTimer;

    animation_start: qword;
    animation_length: integer;
    animation_start_color: TColor;
    animation_stop_color: TColor;
    lastanimationcolor: TColor;

    f_frames_per_second: integer;

    procedure set_rounding_x(x: integer);
    procedure set_rounding_y(y: integer);
    procedure set_custom_drawn(state: boolean);
    procedure set_show_prefix(state: boolean);
    procedure set_grow_font(state: boolean);
    procedure set_draw_border(state: boolean);

    procedure set_frames_per_second(fps: integer);

    procedure timertimer(Sender: TObject);
    procedure setBorderColor(c: Tcolor);
    procedure set_border_size(size: integer);
    procedure set_focused_size(size: integer);
    procedure setButtonColor(c: TColor);
    procedure set_draw_focus_rect(state: boolean);
  protected

    procedure ChildHandlesCreated; override;

    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;

    procedure CalculatePreferredSize(var PreferredWidth, PreferredHeight: integer;
      WithThemeSpace: boolean); override;

    function getCaption: string; virtual;
    procedure setCaption(c: string); virtual;
  public
    procedure SetFocus; override;

    procedure start_animator_timer;
    procedure stop_animator_timer;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property ShowPrefix: boolean read f_show_prefix write set_show_prefix;
    property Alignment: TAlignment read fAlignment write fAlignment;
    property DrawBorder: boolean read fDrawBorder write set_draw_border;
    property BorderColor: TColor read fBorderColor write setBorderColor;
    property BorderSize: integer read fBorderSize write set_border_size;
    property ButtonColor: TColor read fButtonColor write setButtonColor;
    property button_highlighted_color: TColor read f_button_highlighted_color
      write f_button_highlighted_color;
    property button_down_color: TColor read f_button_down_color write f_button_down_color;

    property rounding_x: integer read frounding_x write set_rounding_x;
    property rounding_y: integer read frounding_y write set_rounding_y;
    property CustomDrawn: boolean read f_custom_drawn write set_custom_drawn;
    property grow_font: boolean read fgrow_font write set_grow_font;
    property FramesPerSecond: integer read f_frames_per_second write set_frames_per_second;
    property button_animation_speed: dword read fbutton_animation_speed
      write fbutton_animation_speed;
    property DrawFocusRect: boolean read fDrawFocusRect write set_draw_focus_rect;
    property focused_size: integer read f_focused_size write set_focused_size;
    property focus_elipse_color: tcolor read f_focus_elipse_color write f_focus_elipse_color;
    property Scaled: boolean read fScaled write fScaled default True;

    property Align;
    property Anchors;
    property AutoSize;
    property BidiMode;
    property BorderSpacing;

    property Caption: string read getCaption write setCaption;
    property Color;
    property Constraints;

    property DoubleBuffered;
    property DragCursor;
    property DragKind;
    property DragMode;
    property Enabled;
    property Font;
    property ParentBidiMode;

    property OnChangeBounds;
    property OnClick;
    property OnContextPopup;
    property OnDragDrop;
    property OnDragOver;
    property OnEndDrag;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseWheelDown;
    property OnMouseWheelUp;
    property OnResize;
    property OnStartDrag;
    property OnUTF8KeyPress;
    property ParentDoubleBuffered;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;

  end;

implementation

uses Forms;

procedure tce_custom_button.timertimer(Sender: TObject);
begin
  Invalidate;
end;

procedure tce_custom_button.stop_animator_timer;
begin
  if timer <> nil then timer.Enabled := False;
end;

procedure tce_custom_button.start_animator_timer;
begin
  if f_frames_per_second > 0 then
  begin
    if timer = nil then
      timer := TTimer.Create(self);

    timer.OnTimer := @timertimer;
    timer.interval := 1000 div f_frames_per_second;
    timer.Enabled := True;
  end
  else
  if timer <> nil then FreeAndNil(timer);
end;

procedure tce_custom_button.set_frames_per_second(fps: integer);
begin
  f_frames_per_second := fps;
  if (f_frames_per_second <= 0) and (timer <> nil) then
    FreeAndNil(timer);

  if timer <> nil then
    timer.interval := 1000 div fps;
end;

procedure tce_custom_button.set_rounding_x(x: integer);
begin
  if x >= 0 then
  begin
    has_set_rounding := True;
    frounding_x := x;

    if AutoSize then DoAutoSize;
    invalidate;
  end;
end;

procedure tce_custom_button.set_rounding_y(y: integer);
begin
  if y >= 0 then
  begin
    has_set_rounding := True;
    frounding_y := y;

    if AutoSize then DoAutoSize;
    invalidate;
  end;
end;

procedure tce_custom_button.setBorderColor(c: tcolor);
begin
  fBorderColor := c;
  invalidate;
end;

procedure tce_custom_button.set_border_size(size: integer);
begin
  fBorderSize := size;
  invalidate;
end;

procedure tce_custom_button.set_focused_size(size: integer);
begin
  f_focused_size := size;
  invalidate;
end;

procedure tce_custom_button.setButtonColor(c: tcolor);
begin
  fButtonColor := c;
  Invalidate;
end;

procedure tce_custom_button.set_custom_drawn(state: boolean);
begin
  f_custom_drawn := state;
  invalidate;
end;

procedure tce_custom_button.set_grow_font(state: boolean);
begin
  fgrow_font := state;
  invalidate;
end;

procedure tce_custom_button.set_draw_border(state: boolean);
begin
  fDrawBorder := state;
  invalidate;
  ;
end;

procedure tce_custom_button.set_show_prefix(state: boolean);
begin
  f_show_prefix := state;
  invalidate;
  ;
end;

procedure tce_custom_button.set_draw_focus_rect(state: boolean);
begin
  fDrawFocusRect := state;
  invalidate;
end;

procedure tce_custom_button.MouseEnter;
begin
  btnstate := btnstate + [sbs_highlighted];

  animation_start := GetTickCount64;
  animation_length := fbutton_animation_speed;

  if lastanimationcolor <> 0 then
    animation_start_color := lastanimationcolor
  else
    animation_start_color := ColorToRGB(fButtonColor);
  animation_stop_color := ColorToRGB(f_button_highlighted_color);

  invalidate;

  if animation_length > 0 then
    start_animator_timer;

  inherited MouseEnter;
end;

procedure tce_custom_button.MouseLeave;
begin

  btnstate := btnstate - [sbs_highlighted];

  animation_start := GetTickCount64;
  animation_length := fbutton_animation_speed;
  if lastanimationcolor <> 0 then
    animation_start_color := lastanimationcolor
  else
    animation_start_color := ColorToRGB(f_button_highlighted_color);
  animation_stop_color := ColorToRGB(fButtonColor);

  invalidate;

  start_animator_timer;

  inherited MouseLeave;
end;

procedure tce_custom_button.ChildHandlesCreated;
var
  p: twincontrol;
  f: TCustomForm absolute p;
begin
  if scaled and has_set_rounding then
  begin
    p := parent;
    while (p <> nil) and (not (p is TCustomForm)) do
      p := p.Parent;

    if p <> nil then
    begin
      frounding_x := scalex(frounding_x, f.DesignTimePPI);
      frounding_y := scaley(frounding_y, f.DesignTimePPI);
    end;

    Invalidate;
  end;

  inherited ChildHandlesCreated;
end;

procedure tce_custom_button.SetFocus;
begin
  inherited SetFocus;
  invalidate;

end;

procedure tce_custom_button.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  if button = mbLeft then
  begin
    SetFocus;
    btnstate := btnstate + [sbs_down];
    invalidate;
  end;

  inherited mousedown(button, shift, x, y);
end;

procedure tce_custom_button.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  if button = mbLeft then
  begin
    btnstate := btnstate - [sbs_down];
    invalidate;
  end;

  inherited MouseUp(button, shift, x, y);
end;

procedure tce_custom_button.setCaption(c: string);
begin
  inherited Caption := c;
  invalidate;
end;

function tce_custom_button.getCaption: string;
begin
  Result := inherited Caption;
end;

procedure tce_custom_button.CalculatePreferredSize(var PreferredWidth, PreferredHeight: integer;
  WithThemeSpace: boolean);
begin
  PreferredWidth := 0;
  PreferredHeight := 0;
  canvas.GetTextSize(Caption, PreferredWidth, PreferredHeight);

  PreferredWidth := 4 + PreferredWidth + 2 * canvas.GetTextWidth(' ');
  PreferredHeight := 4 + PreferredHeight;
end;

procedure tce_custom_button.Paint;
var
  w, h: integer;
  fs: integer;
  borderc: tcolor;
  buttonc: tcolor;

  animpos: single;
  startred, startgreen, startblue: byte;
  endred, endgreen, endblue: byte;

  newred, newgreen, newblue: byte;

  currenttime: qword;
  ts: TTextStyle;

  p: TPenPattern;
begin
  if CustomDrawn then
    inherited Paint
  else
  begin
    borderc := bordercolor;

    if (timer <> nil) and timer.Enabled then
    begin
      currenttime := gettickcount64();
      if animation_length > 0 then
        animpos := (currenttime - animation_start) / animation_length
      else
        animpos := 2;

      if animpos > 1 then
      begin
        timer.Enabled := False;
        animpos := 1;
        lastanimationcolor := 0;
      end;

      RedGreenBlue(animation_start_color, startred, startgreen, startblue);
      RedGreenBlue(animation_stop_color, endred, endgreen, endblue);

      newred := startred + trunc((integer(endred) - integer(startred)) * animpos);
      newgreen := startgreen + trunc((integer(endgreen) - integer(startgreen)) * animpos);
      newblue := startblue + trunc((integer(endblue) - integer(startblue)) * animpos);

      buttonc := RGBToColor(newred, newgreen, newblue);

      if timer.Enabled then
        lastanimationcolor := buttonc;
    end
    else
    begin

      if sbs_highlighted in btnstate then
        buttonc := button_highlighted_color
      else
        buttonc := buttoncolor;
    end;

    if sbs_down in btnstate then
      buttonc := f_button_down_color;

    w := 0;
    h := 0;

    if grow_font and (autofontsize = 0) then
    begin
      fs := 0;
      repeat
        Inc(fs);
        canvas.font.size := fs;
        canvas.GetTextSize(Caption, w, h);
      until (w > Width - 4) or (h > Height - 4);

      if fs > 1 then
        autofontsize := fs
      else
        autofontsize := 1;
    end;

    canvas.brush.color := buttonc;
    canvas.brush.Style := bsSolid;

    if fDrawBorder then
    begin
      canvas.Pen.Color := borderc;
      canvas.pen.Width := fbordersize;
    end
    else
    begin
      canvas.Pen.Color := buttonc;
      canvas.pen.Width := 1;
    end;

    Canvas.RoundRect(0, 0, Width, Height, frounding_x, frounding_y);

    if Focused and drawfocusrect then
    begin

      canvas.pen.style := psPattern;
      setlength(p, 2);
      p[0] := 1;
      p[1] := 3;

      canvas.pen.SetPattern(p);
      canvas.pen.color := f_focus_elipse_color;
      canvas.pen.Width := f_focused_size;
      Canvas.RoundRect(1, 1, Width - 1, Height - 1, frounding_x, frounding_y);

      canvas.pen.style := psSolid;
    end;

    canvas.pen.Width := 1;

    canvas.brush.Style := bsClear;
    if grow_font then
      canvas.font.size := autofontsize
    else
      canvas.font := Font;

    ts := canvas.TextStyle;
    ts.Alignment := Alignment;
    ts.Layout := tlCenter;
    ts.EndEllipsis := True;

    ts.ShowPrefix := ShowPrefix;
    canvas.TextRect(ClientRect, 0, 0, Caption, ts);
  end;
end;

destructor tce_custom_button.Destroy;
begin
  if timer <> nil then
    FreeAndNil(timer);

  inherited Destroy;
end;

constructor tce_custom_button.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  Alignment := taCenter;
  frounding_y := 20;
  frounding_x := 20;
  ControlStyle := ControlStyle - [csOpaque] + [csParentBackground, csClickEvents];

  fButtonColor := clBtnFace;
  f_button_highlighted_color := inccolor(fButtonColor, 32);
  f_button_down_color := deccolor(fbuttonColor, 32);
  fBorderColor := cl_btn_border;

  button_animation_speed := 200;

  f_frames_per_second := 24;

  fDrawFocusRect := True;
  fDrawBorder := True;
  f_focused_size := 1;

  fbordersize := 1;

  f_focus_elipse_color := clHighlight;
  fscaled := True;

  TabStop := True;
end;

initialization
  RegisterClass(tce_custom_button);

end.
