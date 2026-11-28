unit JvDesignImp;

{$mode objfpc}{$H+}

{$warn 3057 off}
{$WARN 2005 off : Comment level $1 found}
interface

uses
  {$IFDEF UNITVERSIONING}
  JclUnitVersioning,
{$ENDIF UNITVERSIONING}
  {$ifdef windows}
  win32proc,
{$endif}
  LCLProc, LCLType, LResources, LCLIntf, LMessages, SysUtils, Classes, Controls, Graphics,
  Forms, ExtCtrls, Contnrs, JvDesignUtils,
  JvDesignSurface, componenteditors, propedits;

const
  c_jv_design_default_handle_width = 8;

type
  t_jv_design_handle = class(TCustomControl)
  private
    f_resizeable: boolean;
  protected
    function handle_rect(AIndex: integer): TRect;
    function hit_rect(APoint: TPoint): integer;
    procedure Paint; override;
    procedure paint_edge(const ARect: TRect);
    procedure paint_handle(const ARect: TRect);
    procedure WMEraseBkgnd(var Msg: TLMEraseBkgnd); message LM_ERASEBKGND;
    property Resizeable: boolean read f_resizeable write f_resizeable;
  end;

  t_jv_design_handles = class(TComponent)
  private
    FContainer: TWinControl;
    FSelected: TControl;
    f_resizeable: boolean;
  protected
    function get_handle_width: integer;
    function GetSelectionRect: TRect;
    function selected_to_screen_rect(const ARect: TRect): TRect;
    procedure create_handles;
    procedure SetContainer(const Value: TWinControl);
    procedure set_handle_rects(const ARect: TRect);
    procedure SetResizeable(const Value: boolean);
    procedure SetSelected(const Value: TControl);
    procedure show_hide_handles(AShow: boolean);
  public
    Handles: array [0..3] of t_jv_design_handle;
    constructor Create(AOwner: TComponent); override;
    function hit_rect(X, Y: integer): t_jv_design_handle_id;
    function selected_to_container(const APt: TPoint): TPoint;
    procedure repaint_handles;
    procedure UpdateHandles;
    property Container: TWinControl read FContainer write SetContainer;
    property handle_width: integer read get_handle_width;
    property Resizeable: boolean read f_resizeable write SetResizeable;
    property Selected: TControl read FSelected write SetSelected;
  end;

  t_jv_design_selector = class(t_jv_design_custom_selector)
  private
    f_handles: TObjectList;
    f_handle_width: integer;
  protected
    function find_handles(AValue: TControl): t_jv_design_handles;
    function GetCount: integer; override;
    function get_handles(AIndex: integer): t_jv_design_handles;
    function GetSelection(AIndex: integer): TControl; override;
    procedure SetHandles(AIndex: integer; AValue: t_jv_design_handles);
    procedure set_handle_width(AValue: integer);
    procedure SetSelection(AIndex: integer; AValue: TControl); override;
    procedure show_hide_resize_handles;
    property Handles[AIndex: integer]: t_jv_design_handles read get_handles write SetHandles;
  public
    constructor Create(ASurface: t_jv_design_surface); override;
    destructor Destroy; override;
    function get_client_control(AControl: TControl): TControl; override;
    function GetCursor(AX, AY: integer): TCursor; override;
    function get_hit_handle(AX, AY: integer): t_jv_design_handle_id; override;
    function IsSelected(AValue: TControl): boolean; override;
    procedure AddToSelection(AValue: TControl); override;
    procedure ClearSelection; override;
    procedure RemoveFromSelection(AValue: TControl); override;
    procedure Update; override;
  published
    property handle_width: integer read f_handle_width write set_handle_width default
      c_jv_design_default_handle_width;
  end;

  t_jv_design_custom_mouse_tool = class(TObject)
  protected
    f_drag_rect: TRect;
  public
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
      virtual; abstract;
    procedure MouseMove(Shift: TShiftState; X, Y: integer); virtual; abstract;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
      virtual; abstract;
    property DragRect: TRect read f_drag_rect write f_drag_rect;
  end;

  t_jv_design_drag_mode = (dmNone, dm_move, dm_resize, dm_select, dm_create);

  t_jv_design_action = (da_select_parent, da_delete, da_copy, da_cut, da_paste,
    da_nudge_left, da_nudge_right, da_nudge_up, da_nudge_down, da_grow_width,
    da_shrink_width, da_grow_height, da_shrink_height, da_last_action = MaxInt);

  t_jv_design_controller = class(t_jv_design_custom_controller)
  private
    f_clicked: TControl;
    FDragMode: t_jv_design_drag_mode;
    f_drag_rect: TRect;
    f_key_down_shift: TShiftState;
    f_mouse_is_down: boolean;
    f_mouse_tool: t_jv_design_custom_mouse_tool;
  protected
    function get_drag_rect: TRect; override;
    function KeyDown(AKeyCode: cardinal): boolean; override;
    function KeyUp(AKeyCode: cardinal): boolean; override;
    function MouseDown(Button: TMouseButton; X, Y: integer; TheMessage: TLMMouse): boolean;
      override;
    function MouseMove(X, Y: integer; TheMessage: TLMMouse): boolean; override;
    function MouseUp(Button: TMouseButton; X, Y: integer; TheMessage: TLMMouse): boolean; override;
    procedure Action(AAction: t_jv_design_action);
  end;

  t_jv_design_mouse_tool = class(t_jv_design_custom_mouse_tool)
  private
    FSurface: t_jv_design_surface;
    f_mouse_last: TPoint;
    f_mouse_start: TPoint;
  protected
    function get_mouse_delta: TPoint; virtual;
  public
    constructor Create(AOwner: t_jv_design_surface); virtual;
    property Surface: t_jv_design_surface read FSurface write FSurface;
  end;

  t_jv_design_mover = class(t_jv_design_mouse_tool)
  private
    f_drag_rects: array of TRect;
  protected
    procedure apply_drag_rects;
    procedure calc_drag_rects;
    procedure calc_paint_rects;
    procedure paint_drag_rects;
  public
    constructor Create(AOwner: t_jv_design_surface); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
  end;

  t_jv_design_bander = class(t_jv_design_mouse_tool)
  protected
    function GetClient: TControl; virtual;
    function get_paint_rect: TRect;
    procedure calc_drag_rect; virtual;
    procedure paint_drag_rect; virtual;
  public
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
  end;

  t_jv_design_sizer = class(t_jv_design_bander)
  private
    f_handle_id: t_jv_design_handle_id;
  protected
    function GetClient: TControl; override;
    procedure apply_drag_rect;
    procedure apply_mouse_delta(X, Y: integer);
    procedure calc_drag_rect; override;
  public
    constructor create_sizer(AOwner: t_jv_design_surface; AHandle: t_jv_design_handle_id);
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer); override;
  end;

  t_jv_design_designer = class(TComponentEditorDesigner)
  private
    f_messenger: t_jv_design_custom_messenger;
  public
    DDC: t_designer_device_context;
    constructor Create(a_messenger: t_jv_design_custom_messenger); reintroduce;
    procedure Modified;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    function GetPropertyEditorHook: TPropertyEditorHook; override;

    function DeleteSelection: boolean; override;

    function get_custom_form: TCustomForm;
    procedure set_custom_form(Value: TCustomForm);
    function get_is_control: boolean;
    procedure set_is_control(Value: boolean);
    function IsDesignMsg(Sender: TControl; var Msg: TLMessage): boolean; override;
    procedure PaintGrid; override;
    procedure ValidateRename(AComponent: TComponent; const CurName, NewName: string); reintroduce;
    function UniqueName(const BaseName: string): string; override;
    function GetRoot: TComponent;
    property Messenger: t_jv_design_custom_messenger read f_messenger write f_messenger;
    property IsControl: boolean read get_is_control write set_is_control;
    property Form: TCustomForm read get_custom_form write set_custom_form;
  end;

  TJvDesignDesignerMessenger = class(t_jv_design_custom_messenger)
  private
    f_designed_form: TCustomForm;
    FDesigner: t_jv_design_designer;
  protected
    procedure set_component_designing(AComponent: TComponent; a_designing: boolean);
    procedure SetContainer(AValue: TWinControl); override;
    procedure undesign_component(AComponent: TComponent);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure design_component(AComponent: TComponent; a_designing: boolean); override;
  end;

  t_jv_design_message_hook_list = class(TComponent)
  private
    f_hooks: TObjectList;
    FUser: t_jv_design_custom_messenger;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AUser: t_jv_design_custom_messenger); reintroduce;
    destructor Destroy; override;
    procedure Clear;
    procedure Hook(AClient: TWinControl);
    procedure Unhook(AComponent: TComponent);
  end;

  t_jv_design_win_control_hook_messenger = class(t_jv_design_custom_messenger)
  private
    f_hooks: t_jv_design_message_hook_list;
  protected
    procedure hook_win_control(AWinControl: TWinControl);
    procedure unhook_win_control(AWinControl: TWinControl);
    procedure SetContainer(AValue: TWinControl); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Clear; override;
    procedure design_component(AComponent: TComponent; a_designing: boolean); override;
  end;

  {$IFDEF UNITVERSIONING}
const
  unit_versioning: TUnitVersionInfo = (
    RCSfile: '$URL: https://jvcl.svn.sourceforge.net/svnroot/jvcl/trunk/jvcl/run/JvDesignImp.pas $';
    Revision: '$Revision: 12931 $';
    Date: '$Date: 2010-11-28 15:36:50 +0200 (Κυρ, 28 Νοε 2010) $';
    LogPath: 'JVCL\run'
  );
{$ENDIF UNITVERSIONING}

implementation

uses
  JvResources, JvTypes;

var
  shaded_bits: TBitmap;

function need_shaded_bits: TBitmap;
begin
  if shaded_bits = nil then
  begin
    shaded_bits := TBitmap.Create;
    with shaded_bits do
    begin
      Width := 4;
      Height := 2;
      Canvas.Pixels[0, 0] := clGray;
      Canvas.Pixels[1, 0] := clBtnFace;
      Canvas.Pixels[2, 0] := clBtnFace;
      Canvas.Pixels[3, 0] := clBtnFace;
      Canvas.Pixels[0, 1] := clBtnFace;
      Canvas.Pixels[1, 1] := clBtnFace;
      Canvas.Pixels[2, 1] := clGray;
      Canvas.Pixels[3, 1] := clBtnFace;
    end;
  end;
  Result := shaded_bits;
end;

procedure free_shaded_bits;
begin
  FreeAndNil(shaded_bits);
end;

function t_jv_design_handle.handle_rect(AIndex: integer): TRect;
var
  W: integer;
begin
  W := t_jv_design_handles(Owner).handle_width;
  case AIndex of
    0:
      Result := Rect(0, 0, W, W);
    1:
      Result := Rect((Width - W) div 2, 0, (Width + W) div 2, W);
    2:
      Result := Rect(Width - W, 0, Width, W);
    3:
      Result := Rect(0, (Height - W) div 2, W, (Height + W) div 2);
    else
      raise Exception.Create('TJvDesignHandle.HandleRect: Invalid rect');
  end;
end;

procedure t_jv_design_handle.WMEraseBkgnd(var Msg: TLMEraseBkgnd);
begin
  Msg.Result := 1;
end;

procedure t_jv_design_handle.paint_handle(const ARect: TRect);
begin
  Canvas.Rectangle(ARect);
end;

procedure t_jv_design_handle.paint_edge(const ARect: TRect);
begin
  Canvas.FillRect(ClientRect);
end;

procedure t_jv_design_handle.Paint;
begin
  begin
    Canvas.Brush.Bitmap := need_shaded_bits;
    paint_edge(ClientRect);
    Canvas.Brush.Bitmap := nil;
    Brush.Color := clWhite;
    Canvas.Pen.Color := clBlack;
    if Resizeable then
      if Width > Height then
      begin
        paint_handle(handle_rect(0));
        paint_handle(handle_rect(1));
        paint_handle(handle_rect(2));
      end
      else
      begin
        paint_handle(handle_rect(3));
      end;
  end;
end;

function t_jv_design_handle.hit_rect(APoint: TPoint): integer;
begin
  Result := -1;
  if Width > Height then
    if PtInRect(handle_rect(0), APoint) then
      Result := 0
    else
    if PtInRect(handle_rect(1), APoint) then
      Result := 1
    else
    if PtInRect(handle_rect(2), APoint) then
      Result := 2;
  if Result < 0 then
    if PtInRect(handle_rect(3), APoint) then
      Result := 3;
end;

constructor t_jv_design_handles.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  create_handles;
  Resizeable := True;
end;

procedure t_jv_design_handles.create_handles;
var
  I: integer;
begin
  for I := Low(Handles) to High(Handles) do
    Handles[I] := t_jv_design_handle.Create(Self);
end;

function t_jv_design_handles.get_handle_width: integer;
begin
  Result := t_jv_design_selector(Owner).handle_width;
end;

procedure t_jv_design_handles.SetContainer(const Value: TWinControl);
var
  I: integer;
begin
  FContainer := Value;
  for I := Low(Handles) to High(Handles) do
    with Handles[I] do
    begin
      Visible := False;
      Parent := Container;
    end;
end;

procedure t_jv_design_handles.SetSelected(const Value: TControl);
begin
  if Selected <> Value then
  begin
    if Value is t_jv_design_handle then
      FSelected := nil
    else
      FSelected := Value;
    UpdateHandles;
  end;
end;

procedure t_jv_design_handles.SetResizeable(const Value: boolean);
var
  I: integer;
begin
  f_resizeable := Value;
  for I := Low(Handles) to High(Handles) do
    Handles[I].Resizeable := Value;
end;

procedure t_jv_design_handles.show_hide_handles(AShow: boolean);
var
  I: integer;
begin
  for I := Low(Handles) to High(Handles) do
    with Handles[I] do
    begin
      Visible := AShow;
      if AShow then
        BringToFront;
      Update;
    end;
end;

procedure t_jv_design_handles.UpdateHandles;
begin
  if (Selected <> nil) and (Container <> nil) and (Selected <> Container) then
  begin
    set_handle_rects(GetSelectionRect);
    show_hide_handles(True);
  end
  else
    show_hide_handles(False);
end;

procedure t_jv_design_handles.repaint_handles;
var
  I: integer;
begin
  for I := Low(Handles) to High(Handles) do
    Handles[I].Repaint;
end;

function t_jv_design_handles.hit_rect(X, Y: integer): t_jv_design_handle_id;
const
  c_rect_ids: array [0..3, 0..3] of t_jv_design_handle_id =
    ((dh_left_top, dh_middle_top, dh_right_top, dh_none),
    (dh_none, dh_none, dh_none, dh_left_middle), (dh_none, dh_none, dh_none, dh_right_middle),
    (dh_left_bottom, dh_middle_bottom, dh_right_bottom, dh_none));
var
  I, R: integer;
begin
  for I := 0 to 3 do
  begin
    with Handles[I] do
      R := hit_rect(Point(X - Left, Y - Top));
    if R >= 0 then
    begin
      Result := c_rect_ids[I][R];
      Exit;
    end;
  end;
  Result := dh_none;
end;

function t_jv_design_handles.selected_to_container(const APt: TPoint): TPoint;
var
  C: TControl;
  r: trect;
begin
  Result := APt;
  C := Selected.Parent;
  while (C <> Container) and (C <> nil) do
  begin
    {$ifdef windows}
    if (c is Twincontrol) then
    begin
      if GetLCLClientBoundsOffset(c, R) then
      begin
        Inc(result.x, R.Left);
        Inc(result.Y, R.Top);
      end;
    end;
{$endif}

    if (c is TControl) then
    begin
      Inc(Result.X, C.Left);
      Inc(Result.Y, C.Top);
    end;
    C := C.Parent;
  end;
end;

function t_jv_design_handles.selected_to_screen_rect(const ARect: TRect): TRect;
var
  P: TWinControl;
begin
  if Selected = Container then
    P := Container
  else
    P := Selected.Parent;
  Result.TopLeft := P.ClientToScreen(ARect.TopLeft);
  Result.BottomRight := P.ClientToScreen(ARect.BottomRight);
end;

function t_jv_design_handles.GetSelectionRect: TRect;
var
  P: TPoint;
begin
  if Selected = Container then
    P := Point(0, 0)
  else
    P := selected_to_container(Selected.BoundsRect.TopLeft);
  Result := Rect(P.X, P.Y, P.X + Selected.Width, P.Y + Selected.Height);
  InflateRect(Result, -handle_width div 2, -handle_width div 2);
end;

procedure t_jv_design_handles.set_handle_rects(const ARect: TRect);
var
  W: integer;
begin
  W := handle_width;
  with ARect do
  begin
    Handles[0].BoundsRect := Rect(Left - W, Top - W, Right + W, Top);
    Handles[1].BoundsRect := Rect(Left - W, Top, Left, Bottom);
    Handles[2].BoundsRect := Rect(Right, Top, Right + W, Bottom);
    Handles[3].BoundsRect := Rect(Left - W, Bottom, Right + W, Bottom + W);
  end;
end;

constructor t_jv_design_selector.Create(ASurface: t_jv_design_surface);
begin
  inherited Create(ASurface);
  f_handle_width := c_jv_design_default_handle_width;
  f_handles := TObjectList.Create;
end;

destructor t_jv_design_selector.Destroy;
begin
  f_handles.Free;
  inherited Destroy;
end;

procedure t_jv_design_selector.set_handle_width(AValue: integer);
begin
  f_handle_width := AValue;
  Update;
end;

function t_jv_design_selector.GetCount: integer;
begin
  Result := f_handles.Count;
end;

function t_jv_design_selector.get_handles(AIndex: integer): t_jv_design_handles;
begin
  Result := t_jv_design_handles(f_handles[AIndex]);
end;

procedure t_jv_design_selector.SetHandles(AIndex: integer; AValue: t_jv_design_handles);
begin
  f_handles[AIndex] := AValue;
end;

function t_jv_design_selector.GetSelection(AIndex: integer): TControl;
begin
  Result := Handles[AIndex].Selected;
end;

procedure t_jv_design_selector.SetSelection(AIndex: integer; AValue: TControl);
begin
  Handles[AIndex].Selected := AValue;
end;

function t_jv_design_selector.find_handles(AValue: TControl): t_jv_design_handles;
var
  I: integer;
begin
  Result := nil;
  for I := 0 to Count - 1 do
  begin
    Result := Handles[I];
    if Result.Selected = AValue then
      Break
    else
      Result := nil;
  end;
end;

function t_jv_design_selector.IsSelected(AValue: TControl): boolean;
begin
  Result := find_handles(AValue) <> nil;
end;

procedure t_jv_design_selector.ClearSelection;
begin
  f_handles.Clear;
end;

procedure t_jv_design_selector.show_hide_resize_handles;
var
  I: integer;
begin
  for I := 0 to Count - 1 do
    with Handles[I] do
    begin
      Resizeable := (Count = 1);
      repaint_handles;
    end;
end;

procedure t_jv_design_selector.AddToSelection(AValue: TControl);
var
  H: t_jv_design_handles;
begin
  if (AValue is TControl) then
  begin

    if AValue = nil then
      raise ejvcl_exception.CreateRes(@rs_e_design_cannot_select);
    if not IsSelected(AValue) then
    begin
      H := t_jv_design_handles.Create(Self);
      H.Container := Surface.Container;
      H.Resizeable := Count = 0;
      f_handles.Add(H);
      H.Selected := AValue;
      if Count = 2 then
        show_hide_resize_handles
      else
        H.UpdateHandles;
      Surface.Messenger.design_component(H.Handles[0], True);
      Surface.Messenger.design_component(H.Handles[1], True);
      Surface.Messenger.design_component(H.Handles[2], True);
      Surface.Messenger.design_component(H.Handles[3], True);
    end;

  end;
end;

procedure t_jv_design_selector.RemoveFromSelection(AValue: TControl);
begin
  if IsSelected(AValue) then
  begin
    f_handles.Remove(find_handles(AValue));
    Surface.selection_change;
  end;
end;

function t_jv_design_selector.get_client_control(AControl: TControl): TControl;
begin
  if AControl is t_jv_design_handle then
    Result := t_jv_design_handles(AControl.Owner).Selected
  else
    Result := AControl;
end;

procedure t_jv_design_selector.Update;
var
  I: integer;
begin
  for I := 0 to Count - 1 do
    Handles[I].UpdateHandles;
end;

function t_jv_design_selector.get_hit_handle(AX, AY: integer): t_jv_design_handle_id;
begin
  if Count > 0 then
    Result := Handles[0].hit_rect(AX, AY)
  else
    Result := dh_none;
end;

function t_jv_design_selector.GetCursor(AX, AY: integer): TCursor;
const
  c_curs: array[t_jv_design_handle_id] of TCursor =
    (crHandPoint, crSizeNWSE, crSizeNS, crSizeNESW, crSizeWE, crSizeWE,
    crSizeNESW, crSizeNS, crSizeNWSE);
begin
  Result := c_curs[get_hit_handle(AX, AY)];
end;

procedure t_jv_design_controller.Action(AAction: t_jv_design_action);
begin
  with Surface do
    case AAction of
      da_select_parent:
        select_parent;
      da_delete:
        delete_components;
      da_copy:
        copy_components;
      da_cut:
        cut_components;
      da_paste:
        paste_components;
      da_nudge_left:
        nudge_components(-1, 0);
      da_nudge_right:
        nudge_components(1, 0);
      da_nudge_up:
        nudge_components(0, -1);
      da_nudge_down:
        nudge_components(0, 1);
      da_grow_width:
        grow_components(1, 0);
      da_shrink_width:
        grow_components(-1, 0);
      da_grow_height:
        grow_components(0, 1);
      da_shrink_height:
        grow_components(0, -1);
    end;
  Surface.UpdateDesigner;
end;

function t_jv_design_controller.get_drag_rect: TRect;
begin
  Result := f_drag_rect;
end;

function t_jv_design_controller.KeyDown(AKeyCode: cardinal): boolean;

  function ctrl_keys: boolean;
  begin
    Result := True;
    case AKeyCode of
      VK_LEFT:
        Action(da_nudge_left);
      VK_RIGHT:
        Action(da_nudge_right);
      VK_UP:
        Action(da_nudge_up);
      VK_DOWN:
        Action(da_nudge_down);
      else
        Result := False;
    end;
  end;

  function ShiftKeys: boolean;
  begin
    Result := True;
    case AKeyCode of
      VK_LEFT:
        Action(da_shrink_width);
      VK_RIGHT:
        Action(da_grow_width);
      VK_UP:
        Action(da_shrink_height);
      VK_DOWN:
        Action(da_grow_height);
      else
        Result := False;
    end;
  end;

begin

  f_key_down_shift := GetKeyShiftState;
  if ssCtrl in f_key_down_shift then
    Result := ctrl_keys
  else
  if ssShift in f_key_down_shift then
    Result := ShiftKeys
  else
    Result := False;
end;

function t_jv_design_controller.KeyUp(AKeyCode: cardinal): boolean;

  function Keys: boolean;
  begin
    Result := True;
    case AKeyCode of
      VK_ESCAPE:
        Action(da_select_parent);
      VK_DELETE:
        Action(da_delete);
      else
        Result := False;
    end;
  end;

  function ctrl_keys: boolean;
  begin
    Result := True;
    case AKeyCode of
      Ord('C'):
        Action(da_copy);
      Ord('X'):
        Action(da_cut);
      Ord('V'):
        Action(da_paste);
      else
        Result := False;
    end;
  end;

  function ShiftKeys: boolean;
  begin
    Result := False;
  end;

begin
  f_key_down_shift := f_key_down_shift + GetKeyShiftState;
  if ssCtrl in f_key_down_shift then
    Result := ctrl_keys
  else
  if ssShift in f_key_down_shift then
    Result := ShiftKeys
  else
    Result := Keys;
  f_key_down_shift := [];
end;

function t_jv_design_controller.MouseDown(Button: TMouseButton; X, Y: integer;
  TheMessage: TLMMouse): boolean;
var
  HandleId: t_jv_design_handle_id;

  procedure capture_mouse;
  begin
    f_mouse_is_down := True;
    Mouse.Capture := Surface.Container.Handle;
  end;

  procedure focus_surface;
  var
    WasActive: boolean;
  begin
    if not Surface.Container.Focused and Surface.Container.CanFocus then
    begin

      Surface.Container.SetFocus;

    end;
  end;

  procedure select_drag_mode;
  begin
    HandleId := dh_none;
    if ssCtrl in GetKeyShiftState then
      FDragMode := dm_select
    else
    begin
      HandleId := Surface.get_hit_handle(X, Y);
      if HandleId <> dh_none then
      begin
        f_clicked := Surface.Selection[0];
        FDragMode := dm_resize;
      end
      else
      begin
        f_clicked := Surface.FindControl(X, Y);
        if (f_clicked = Surface.Container) or (f_clicked is t_jv_design_handle) then
          f_clicked := nil;
        Surface.get_add_class;
        if Surface.AddClass <> '' then
          FDragMode := dm_create
        else
        if f_clicked <> nil then
          FDragMode := dm_move
        else
          FDragMode := dm_select;
      end;
    end;
    if f_clicked = nil then
      f_clicked := Surface.Container;

    if f_clicked.parent <> nil then
      f_clicked.Parent.DisableAlign;
  end;

  procedure create_mouse_tool;
  begin
    case FDragMode of
      dm_select, dm_create:
      begin
        Surface.ClearSelection;
        f_mouse_tool := t_jv_design_bander.Create(Surface);
      end;
      dm_move:
      begin
        if ssShift in GetKeyShiftState then
          Surface.Selector.AddToSelection(f_clicked)
        else
        if not Surface.Selector.IsSelected(f_clicked) then
          Surface.Select(f_clicked);
        f_mouse_tool := t_jv_design_mover.Create(Surface);
      end;
      dm_resize:
      begin
        if not Surface.Selector.IsSelected(f_clicked) then
          Surface.Select(f_clicked);
        f_mouse_tool := t_jv_design_sizer.create_sizer(Surface, HandleId);
      end;
    end;
    if f_mouse_tool <> nil then
      f_mouse_tool.MouseDown(Button, GetKeyShiftState, X, Y);
  end;

begin
  if (button = mbright) then
  begin
    Surface.ClearSelection;

    f_clicked := Surface.FindControl(X, Y);
    if (f_clicked = Surface.Container) or (f_clicked is t_jv_design_handle) then
      f_clicked := nil;

    Surface.Select(f_clicked);

    Surface.selection_change;

    Result := True;
    exit;
  end;

  focus_surface;
  capture_mouse;
  select_drag_mode;

  create_mouse_tool;

  Result := True;
end;

function t_jv_design_controller.MouseMove(X, Y: integer; TheMessage: TLMMouse): boolean;
begin

  if not f_mouse_is_down then
    SetCursor(Screen.Cursors[Surface.GetCursor(X, Y)])
  else
  begin
    if f_mouse_tool <> nil then
      f_mouse_tool.MouseMove(GetKeyShiftState, X, Y);
  end;
  Result := True;
end;

function t_jv_design_controller.MouseUp(Button: TMouseButton; X, Y: integer;
  TheMessage: TLMMouse): boolean;

  procedure ReleaseMouse;
  begin
    f_mouse_is_down := False;
    Mouse.Capture := 0;
  end;

  procedure EnableAlign;
  begin
    if (f_clicked <> nil) and (f_clicked.parent <> nil) then
      f_clicked.Parent.EnableAlign;
  end;

  procedure finish_mouse_tool;
  begin
    if f_mouse_tool <> nil then
    try
      f_mouse_tool.MouseUp(Button, GetKeyShiftState, X, Y);
      f_drag_rect := design_validate_rect(f_mouse_tool.DragRect);
      case FDragMode of

        dm_create:
        begin
          if f_clicked <> nil then
            Surface.Select(f_clicked);
          Surface.AddComponent;
        end;
        else
          Surface.selection_change;
      end;
    finally
      FreeAndNil(f_mouse_tool);
    end;
  end;

begin

  if f_mouse_is_down then
  begin
    ReleaseMouse;
    EnableAlign;
    finish_mouse_tool;
    Surface.UpdateDesigner;
    f_clicked := nil;
  end;
  Result := True;
end;

constructor t_jv_design_mouse_tool.Create(AOwner: t_jv_design_surface);
begin
  Surface := AOwner;
end;

function t_jv_design_mouse_tool.get_mouse_delta: TPoint;
const
  grid_x = 4;
  grid_y = 4;
begin
  with Result do
  begin
    X := f_mouse_last.X - f_mouse_start.X;
    Dec(X, X mod grid_x);
    Y := f_mouse_last.Y - f_mouse_start.Y;
    Dec(Y, Y mod grid_y);
  end;
end;

constructor t_jv_design_mover.Create(AOwner: t_jv_design_surface);
begin
  inherited Create(AOwner);
  SetLength(f_drag_rects, Surface.Count);
end;

procedure t_jv_design_mover.calc_drag_rects;
var
  Delta: TPoint;
  I: integer;
begin
  Delta := get_mouse_delta;
  for I := 0 to Surface.Count - 1 do
    with Surface.Selection[I] do
    begin
      f_drag_rects[I] := BoundsRect;
      OffsetRect(f_drag_rects[I], Delta.X, Delta.Y);
    end;
end;

procedure t_jv_design_mover.calc_paint_rects;
var
  I: integer;
  ScreenPoint: TPoint;
begin

  calc_drag_rects;
  for I := 0 to Surface.Count - 1 do
  begin
    with Surface.Selection[I] do
    begin
      if parent <> nil then
        ScreenPoint := Parent.ClientToScreen(Point(0, 0));
    end;
    OffsetRect(f_drag_rects[I], ScreenPoint.X, ScreenPoint.Y);
  end;
end;

procedure t_jv_design_mover.paint_drag_rects;
var
  I: integer;
begin
  for I := 0 to Surface.Count - 1 do
    design_paint_rubberband_rect(Surface.Container, f_drag_rects[I], psDot);
end;

procedure t_jv_design_mover.apply_drag_rects;
var
  I: integer;
begin
  if (get_mouse_delta.X <> 0) or (get_mouse_delta.Y <> 0) then
  begin
    calc_drag_rects;
    for I := 0 to Surface.Count - 1 do
      Surface.Selection[I].BoundsRect := f_drag_rects[I];
    Surface.Change;
  end;
end;

procedure t_jv_design_mover.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  f_mouse_start := Point(X, Y);
  f_mouse_last := f_mouse_start;
  calc_paint_rects;
  paint_drag_rects;
end;

procedure t_jv_design_mover.MouseMove(Shift: TShiftState; X, Y: integer);
begin
  paint_drag_rects;
  f_mouse_last := Point(X, Y);
  calc_paint_rects;
  paint_drag_rects;
end;

procedure t_jv_design_mover.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  paint_drag_rects;
  f_mouse_last := Point(X, Y);
  apply_drag_rects;
end;

procedure t_jv_design_bander.calc_drag_rect;
begin
  with get_mouse_delta do
  begin
    DragRect := Rect(0, 0, X, Y);
    OffsetRect(f_drag_rect, f_mouse_start.X, f_mouse_start.Y);
  end;
end;

function t_jv_design_bander.GetClient: TControl;
begin
  Result := Surface.Container;
end;

function t_jv_design_bander.get_paint_rect: TRect;
var
  c: TControl;
begin
  Result := f_drag_rect;
  c := GetClient;

  if c <> nil then
  begin
    with GetClient.ClientToScreen(Point(0, 0)) do
      OffsetRect(Result, X, Y);
  end;
end;

procedure t_jv_design_bander.paint_drag_rect;
begin
  design_paint_rubberband_rect(Surface.Container, get_paint_rect, psDot);
end;

procedure t_jv_design_bander.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  f_mouse_start := Point(X, Y);
  f_mouse_last := f_mouse_start;
  calc_drag_rect;
  paint_drag_rect;
end;

procedure t_jv_design_bander.MouseMove(Shift: TShiftState; X, Y: integer);
begin
  paint_drag_rect;
  f_mouse_last := Point(X, Y);
  calc_drag_rect;
  paint_drag_rect;
end;

procedure t_jv_design_bander.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  paint_drag_rect;
  calc_drag_rect;
end;

constructor t_jv_design_sizer.create_sizer(AOwner: t_jv_design_surface;
  AHandle: t_jv_design_handle_id);
begin
  inherited Create(AOwner);
  f_handle_id := AHandle;
end;

procedure t_jv_design_sizer.apply_mouse_delta(X, Y: integer);
begin
  case f_handle_id of
    dh_left_top, dh_middle_top, dh_right_top:
      Inc(f_drag_rect.Top, Y);
    dh_left_bottom, dh_middle_bottom, dh_right_bottom:
      Inc(f_drag_rect.Bottom, Y);
  end;
  case f_handle_id of
    dh_left_top, dh_left_middle, dh_left_bottom:
      Inc(f_drag_rect.Left, X);
    dh_right_top, dh_right_middle, dh_right_bottom:
      Inc(f_drag_rect.Right, X);
  end;
end;

procedure t_jv_design_sizer.calc_drag_rect;
begin
  f_drag_rect := Surface.Selection[0].BoundsRect;
  with get_mouse_delta do
    apply_mouse_delta(X, Y);
  f_drag_rect := design_validate_rect(f_drag_rect);
end;

function t_jv_design_sizer.GetClient: TControl;
begin
  Result := Surface.Selection[0].Parent;
end;

procedure t_jv_design_sizer.apply_drag_rect;
begin
  Surface.Selection[0].BoundsRect := f_drag_rect;
  Surface.Change;
end;

procedure t_jv_design_sizer.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  apply_drag_rect;
end;

constructor t_jv_design_designer.Create(a_messenger: t_jv_design_custom_messenger);
begin
  inherited Create;
  DDC := t_designer_device_context.Create;
  f_messenger := a_messenger;
end;

function t_jv_design_designer.get_custom_form: TCustomForm;
begin
  Result := nil;
end;

function t_jv_design_designer.get_is_control: boolean;
begin
  Result := False;
end;

function t_jv_design_designer.GetRoot: TComponent;
begin
  Result := nil;
end;

function t_jv_design_designer.IsDesignMsg(Sender: TControl; var Msg: TLMessage): boolean;
begin
  Result := Messenger.is_design_message(Sender, Msg);
end;

procedure t_jv_design_designer.Modified;
begin
end;

function t_jv_design_designer.GetPropertyEditorHook: TPropertyEditorHook;
begin
  Result := nil;
end;

procedure t_jv_design_designer.Notification(AComponent: TComponent; Operation: TOperation);
begin
end;

function t_jv_design_designer.DeleteSelection: boolean;
var
  a: TPersistentSelectionList;
  i: integer;
begin
  a := TPersistentSelectionList.Create;
  GlobalDesignHook.GetSelection(a);

  for i := 0 to a.Count - 1 do
  begin
    if (TPersistent(a.items[i]) is TCustomForm) = False then
      TPersistent(a.items[i]).Free;
  end;

  a.Free;

  f_messenger.Container.Update;

  if assigned(f_messenger.OnChange) then
    f_messenger.OnChange(self);

  Result := True;
end;

procedure t_jv_design_designer.PaintGrid;
begin

  design_paint_grid(TForm(f_messenger.Container).Canvas, TForm(f_messenger.Container).ClientRect);
end;

procedure t_jv_design_designer.set_custom_form(Value: TCustomForm);
begin
end;

procedure t_jv_design_designer.set_is_control(Value: boolean);
begin
end;

function t_jv_design_designer.UniqueName(const BaseName: string): string;
begin
  Result := '';
end;

procedure t_jv_design_designer.ValidateRename(AComponent: TComponent;
  const CurName, NewName: string);
begin
end;

{$IFDEF COMPILER9_UP}
procedure t_jv_design_designer.paint_menu;
begin
end;
{$ENDIF COMPILER9_UP}

constructor TJvDesignDesignerMessenger.Create;
begin
end;

destructor TJvDesignDesignerMessenger.Destroy;
begin
  if Container <> nil then
    design_children(Container, False);
  if f_designed_form <> nil then
    f_designed_form.Designer := nil;
  FDesigner.Free;
  inherited Destroy;
end;

type
  t_access_component = class(TComponent);

procedure TJvDesignDesignerMessenger.set_component_designing(AComponent: TComponent;
  a_designing: boolean);
begin
  t_access_component(AComponent).SetDesigning(a_designing);
end;

procedure TJvDesignDesignerMessenger.undesign_component(AComponent: TComponent);
begin
  set_component_designing(AComponent, False);
end;

procedure TJvDesignDesignerMessenger.design_component(AComponent: TComponent;
  a_designing: boolean);
begin
  set_component_designing(AComponent, a_designing);
end;

procedure TJvDesignDesignerMessenger.SetContainer(AValue: TWinControl);

  function FindParentForm: TCustomForm;
  var
    P: TWinControl;
  begin
    P := Container;
    while P.Parent <> nil do
      P := P.Parent;
    if not (P is TCustomForm) then
      raise ejvcl_exception.CreateResFmt(@rs_e_oldest_fmt, [ClassName]);
    Result := TCustomForm(P);
  end;

begin
  inherited SetContainer(AValue);
  if Container <> nil then
  begin
    f_designed_form := FindParentForm;
    f_designed_form.Designer := FDesigner;
    design_children(Container, True);
  end;
end;

constructor t_jv_design_message_hook_list.Create(AUser: t_jv_design_custom_messenger);
begin
  inherited Create(nil);
  FUser := AUser;
  f_hooks := TObjectList.Create;
  f_hooks.OwnsObjects := True;
end;

destructor t_jv_design_message_hook_list.Destroy;
begin
  f_hooks.Free;
  inherited Destroy;
end;

procedure t_jv_design_message_hook_list.Clear;
begin
  f_hooks.Clear;
end;

procedure t_jv_design_message_hook_list.Hook(AClient: TWinControl);
begin
  AClient.FreeNotification(Self);
  f_hooks.Add(t_jv_design_message_hook.Create(FUser, AClient));
end;

procedure t_jv_design_message_hook_list.Unhook(AComponent: TComponent);
var
  I: integer;
begin
  for I := 0 to f_hooks.Count - 1 do
    if t_jv_design_message_hook(f_hooks[I]).Client = AComponent then
    begin
      f_hooks.Delete(I);
      Break;
    end;
end;

procedure t_jv_design_message_hook_list.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation = opRemove then
    Unhook(AComponent);
end;

constructor t_jv_design_win_control_hook_messenger.Create;
begin
  inherited Create;
  f_hooks := t_jv_design_message_hook_list.Create(Self);
end;

destructor t_jv_design_win_control_hook_messenger.Destroy;
begin
  f_hooks.Free;
  inherited Destroy;
end;

procedure t_jv_design_win_control_hook_messenger.Clear;
begin
  f_hooks.Clear;
end;

procedure t_jv_design_win_control_hook_messenger.design_component(AComponent: TComponent;
  a_designing: boolean);
begin
  if (AComponent is TWinControl) then
    if a_designing then
      hook_win_control(TWinControl(AComponent))
    else
      unhook_win_control(TWinControl(AComponent));
end;

procedure t_jv_design_win_control_hook_messenger.hook_win_control(AWinControl: TWinControl);
begin
  f_hooks.Hook(AWinControl);
  design_children(AWinControl, True);
end;

procedure t_jv_design_win_control_hook_messenger.unhook_win_control(AWinControl: TWinControl);
begin
  f_hooks.Unhook(AWinControl);
  design_children(AWinControl, False);
end;

procedure t_jv_design_win_control_hook_messenger.SetContainer(AValue: TWinControl);
begin
  inherited SetContainer(AValue);
  if Container <> nil then
    design_children(Container, True);
end;

initialization
  {$IFDEF UNITVERSIONING}
  RegisterUnitVersion(HInstance, unit_versioning);
{$ENDIF UNITVERSIONING}

finalization
  free_shaded_bits;
  {$IFDEF UNITVERSIONING}
  UnregisterUnitVersion(HInstance);
{$ENDIF UNITVERSIONING}

end.
