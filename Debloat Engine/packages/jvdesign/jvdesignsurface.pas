
unit JvDesignSurface;

{$mode objfpc}{$H+}
{$DEFINE NO_DESIGNHOOK}
interface

uses
  Classes, SysUtils,
  LCLProc, LCLType, LResources, LCLIntf,
  Forms, Controls, Graphics,
  Dialogs,
  {$ifdef windows}
  win32proc,
  messages,
{$endif}
  ExtCtrls, Contnrs, LMessages, Menus, strutils;

type
  t_jv_design_surface = class;

  t_jv_design_message = function(ASender: TControl; var AMsg: TLMessage;
    const APt: TPoint): boolean of object;

  t_jv_design_custom_messenger = class(TObject)
  private
    FContainer: TWinControl;
    f_on_design_message: t_jv_design_message;
    FOnChange: TNotifyEvent;
  protected
    procedure SetContainer(AValue: TWinControl); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function is_design_message(ASender: TControl; var AMessage: TLMessage): boolean; virtual;
    procedure Clear; virtual;
    procedure design_children(AContainer: TWinControl; a_designing: boolean);
    procedure design_component(AComponent: TComponent; a_designing: boolean); virtual;
    property Container: TWinControl read FContainer write SetContainer;
    property on_design_message: t_jv_design_message read f_on_design_message
      write f_on_design_message;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  t_jv_design_custom_messenger_class = class of t_jv_design_custom_messenger;

  t_jv_design_message_hook = class(TObject)
  private
    FClient: TWinControl;
    f_old_proc: TWndMethod;
    FUser: t_jv_design_custom_messenger;
  protected
    procedure HookProc(var AMessage: TLMessage);
    procedure Unhook;
  public
    constructor Create(AUser: t_jv_design_custom_messenger; AClient: TWinControl);
    destructor Destroy; override;
    property Client: TWinControl read FClient;
  end;

  t_jv_design_custom_controller = class(TObject)
  private
    FSurface: t_jv_design_surface;

  protected
    function get_drag_rect: TRect; virtual; abstract;
    function KeyDown(AKeyCode: cardinal): boolean; virtual; abstract;
    function KeyUp(AKeyCode: cardinal): boolean; virtual; abstract;
    function MouseDown(Button: TMouseButton; X, Y: integer; TheMessage: TLMMouse): boolean;
      virtual; abstract;
    function MouseMove(X, Y: integer; TheMessage: TLMMouse): boolean; virtual; abstract;
    function MouseUp(Button: TMouseButton; X, Y: integer; TheMessage: TLMMouse): boolean;
      virtual; abstract;
  public
    constructor Create(ASurface: t_jv_design_surface); virtual;
    property DragRect: TRect read get_drag_rect;
    property Surface: t_jv_design_surface read FSurface;
  end;

  t_jv_design_custom_controller_class = class of t_jv_design_custom_controller;

  t_jv_design_handle_id = (dh_none, dh_left_top, dh_middle_top, dh_right_top, dh_left_middle,
    dh_right_middle, dh_left_bottom, dh_middle_bottom, dh_right_bottom);

  t_jv_design_custom_selector = class(TComponent)
  private
    FSurface: t_jv_design_surface;
  protected
    function GetCount: integer; virtual; abstract;
    function GetSelection(AIndex: integer): TControl; virtual; abstract;
    procedure SetSelection(AIndex: integer; AValue: TControl); virtual; abstract;
  public
    constructor Create(ASurface: t_jv_design_surface); reintroduce; virtual;
    destructor Destroy; override;
    function IsSelected(AValue: TControl): boolean; virtual; abstract;
    function get_client_control(AControl: TControl): TControl; virtual; abstract;
    function GetCursor(AX, AY: integer): TCursor; virtual; abstract;
    function get_hit_handle(AX, AY: integer): t_jv_design_handle_id; virtual; abstract;
    procedure AddToSelection(AValue: TControl); virtual; abstract;
    procedure ClearSelection; virtual; abstract;
    procedure RemoveFromSelection(AValue: TControl); virtual; abstract;
    procedure ToggleSelection(AValue: TControl);
    procedure Update; virtual; abstract;
    property Count: integer read GetCount;
    property Selection[AIndex: integer]: TControl read GetSelection write SetSelection;
    property Surface: t_jv_design_surface read FSurface;
  end;

  t_jv_design_custom_selector_class = class of t_jv_design_custom_selector;

  t_jv_design_object_array = array of TObject;
  t_jv_design_get_add_class_event = procedure(Sender: TObject; var io_class: string) of object;

  t_jv_design_surface = class(TComponent)
  private
    FActive: boolean;
    FAddClass: string;
    FContainer: TWinControl;
    f_container_hook: t_jv_design_message_hook;
    FController: t_jv_design_custom_controller;
    f_controller_class: t_jv_design_custom_controller_class;
    f_messenger: t_jv_design_custom_messenger;
    f_messenger_class: t_jv_design_custom_messenger_class;
    FSelector: t_jv_design_custom_selector;
    f_selector_class: t_jv_design_custom_selector_class;
    f_update_owner: TComponent;

    FPopupMenu: TPopupMenu;

    procedure messenger_on_change(Sender: TObject);
    procedure fcce(Reader: TReader; const cn: string; var ComponentClass: TComponentClass);
  protected
    FOnChange: TNotifyEvent;
    f_on_get_add_class: t_jv_design_get_add_class_event;
    FOnSelectionChange: TNotifyEvent;
    function get_add_bounds: TRect;
    function GetCount: integer;
    function GetSelected: t_jv_design_object_array;
    function get_selected_container: TWinControl;
    function GetSelection(AIndex: integer): TControl;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure need_container;
    procedure need_controller;
    procedure need_messenger;
    procedure need_selector;
    procedure reader_error(Reader: TReader; const Msg: string; var Handled: boolean);
    procedure SetActive(AValue: boolean);
    procedure SetContainer(AValue: TWinControl);
    procedure SetSelection(AIndex: integer; AValue: TControl);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function Clear: t_jv_design_surface;
    function container_to_selected_container(const APt: TPoint): TPoint;
    function FindControl(AX, AY: integer): TControl; virtual;
    function GetCursor(AX, AY: integer): TCursor; virtual;
    function get_hit_handle(AX, AY: integer): t_jv_design_handle_id; virtual;
    function is_design_message(ASender: TControl; var AMsg: TLMessage; const APt: TPoint): boolean;
    function LoadFromFile(const AFileName: string): t_jv_design_surface;
    function LoadFromStream(AStream: TStream): t_jv_design_surface;
    procedure AddComponent;
    procedure Change;
    procedure ClearSelection;
    procedure copy_components;
    procedure cut_components;
    procedure delete_components;
    procedure get_add_class;
    procedure grow_components(a_grow_width, a_grow_height: integer);
    procedure nudge_components(a_nudge_left, a_nudge_top: integer);
    procedure paste_components;
    procedure SaveToFile(const AFileName: string);
    procedure SaveToStream(AStream: TStream);
    procedure Select(AControl: TControl);
    procedure selection_change;
    procedure select_parent;
    procedure SetSelected(const AValue: array of TObject);
    procedure UpdateDesigner; virtual;
    property Active: boolean read FActive write SetActive;
    property AddClass: string read FAddClass write FAddClass;
    property Controller: t_jv_design_custom_controller read FController;
    property controller_class: t_jv_design_custom_controller_class
      read f_controller_class write f_controller_class;
    property Count: integer read GetCount;
    property Messenger: t_jv_design_custom_messenger read f_messenger;
    property messenger_class: t_jv_design_custom_messenger_class
      read f_messenger_class write f_messenger_class;
    property Selected: t_jv_design_object_array read GetSelected;
    property selected_container: TWinControl read get_selected_container;
    property Selection[AIndex: integer]: TControl read GetSelection write SetSelection;
    property Selector: t_jv_design_custom_selector read FSelector;
    property selector_class: t_jv_design_custom_selector_class
      read f_selector_class write f_selector_class;
  published
    property Container: TWinControl read FContainer write SetContainer;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property on_get_add_class: t_jv_design_get_add_class_event
      read f_on_get_add_class write f_on_get_add_class;
    property OnSelectionChange: TNotifyEvent read FOnSelectionChange write FOnSelectionChange;
    property PopupMenu: TPopupMenu read fPopupMenu write FPopupMenu;
  end;

  t_jv_design_scroll_box = class(TScrollBox)
  protected
    procedure auto_scroll_in_view(AControl: TControl);
  end;

  t_jv_design_panel = class(TCustomPanel)
  private
    FSurface: t_jv_design_surface;
    FOnPaint: TNotifyEvent;
    f_draw_rules: boolean;
    function GetActive: boolean;
    function get_on_change: TNotifyEvent;
    function get_on_get_add_class: t_jv_design_get_add_class_event;
    function get_on_selection_change: TNotifyEvent;
    procedure SetActive(const Value: boolean);
    procedure SetOnChange(const Value: TNotifyEvent);
    procedure set_on_get_add_class(const Value: t_jv_design_get_add_class_event);
    procedure set_on_selection_change(const Value: TNotifyEvent);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Clear;
    procedure LoadFromFile(const AFileName: string);
    procedure LoadFromStream(AStream: TStream);
    procedure Paint; override;
    procedure SaveToFile(const AFileName: string);
    procedure SaveToStream(AStream: TStream);
    procedure set_draw_rules(const Value: boolean);
    property Active: boolean read GetActive write SetActive;
    property Canvas;
    property Surface: t_jv_design_surface read FSurface;
  published
    property draw_rules: boolean read f_draw_rules write set_draw_rules default True;
    property OnPaint: TNotifyEvent read FOnPaint write FOnPaint;
    property OnChange: TNotifyEvent read get_on_change write SetOnChange;
    property on_get_add_class: t_jv_design_get_add_class_event
      read get_on_get_add_class write set_on_get_add_class;
    property OnSelectionChange: TNotifyEvent read get_on_selection_change
      write set_on_selection_change;
    property align;
    property BevelInner;
    property BevelOuter;
    property Caption;
  end;

  {$IFDEF UNITVERSIONING}
const
  unit_versioning: TUnitVersionInfo = (
    RCSfile: '$URL: https://jvcl.svn.sourceforge.net/svnroot/jvcl/trunk/jvcl/run/JvDesignSurface.pas $';
    Revision: '$Revision: 12931 $';
    Date: '$Date: 2010-11-28 15:36:50 +0200 (Κυρ, 28 Νοε 2010) $';
    LogPath: 'JVCL\run'
  );
{$ENDIF UNITVERSIONING}

implementation

uses
  Clipbrd,
  Types,
  JvDesignUtils, JvDesignClip, JvDesignImp, JvResources, JvTypes;

constructor t_jv_design_custom_messenger.Create;
begin
end;

destructor t_jv_design_custom_messenger.Destroy;
begin
end;

procedure t_jv_design_custom_messenger.Clear;
begin
end;

procedure t_jv_design_custom_messenger.design_component(AComponent: TComponent;
  a_designing: boolean);
begin
end;

procedure t_jv_design_custom_messenger.design_children(AContainer: TWinControl;
  a_designing: boolean);
var
  I: integer;
begin
  for I := 0 to AContainer.ComponentCount - 1 do
    design_component(AContainer.Components[I], a_designing);
end;

procedure t_jv_design_custom_messenger.SetContainer(AValue: TWinControl);
begin
  FContainer := AValue;
end;

function t_jv_design_custom_messenger.is_design_message(ASender: TControl;
  var AMessage: TLMessage): boolean;

  function MousePoint: TPoint;
  var
    r: trect;
  begin
    with TLMMouse(AMessage) do
      MousePoint := Point(XPos, YPos);

    Result := design_client_to_parent(Result, ASender, Container);

  end;

begin
  Result := False;

  if not Assigned(f_on_design_message) then
    Result := False
  else
  if AMessage.Msg = CN_NOTIFY then
  begin
    Result := False;
    exit;
  end;

  case AMessage.Msg of
    LM_LCL..LM_INTERFACELAST: Result := True;

    CM_BASE..CM_APPSHOWMENUGLYPHCHANGED:
    begin
      case AMessage.Msg of
        CM_SHOWINGCHANGED, CM_HITTEST: Result := False;
      end;

    end;

    $bd11: Result := True;

    LM_MOVE: Result := False;
    LM_DESTROY: Result := False;

    LM_CAPTURECHANGED, LM_SYSCOMMAND: Result := False;

    LM_SETFOCUS, LM_SIZE: Result := False;
    LM_ACTIVATE, LM_SHOWWINDOW, LM_KILLFOCUS, LM_SETCURSOR: Result := False;
    LM_NCMOUSEMOVE..LM_NCLBUTTONDBLCLK: Result := True;

    LM_MOUSEFIRST..LM_MOUSELAST:
      Result := f_on_design_message(ASender, AMessage, MousePoint);
    LM_KEYDOWN..LM_KEYUP, LM_PAINT, LM_ERASEBKGND, LM_WINDOWPOSCHANGED, CN_KEYDOWN..CN_KEYUP:
      Result := f_on_design_message(ASender, AMessage, Point(0, 0));
    else
      Result := False;
  end;

end;

constructor t_jv_design_message_hook.Create(AUser: t_jv_design_custom_messenger;
  AClient: TWinControl);
begin
  FUser := AUser;
  FClient := AClient;
  f_old_proc := FClient.WindowProc;
  FClient.WindowProc := @HookProc;
end;

destructor t_jv_design_message_hook.Destroy;
begin
  Unhook;
  inherited Destroy;
end;

procedure t_jv_design_message_hook.Unhook;
begin
  FClient.WindowProc := f_old_proc;
end;

procedure t_jv_design_message_hook.HookProc(var AMessage: TLMessage);
begin
  if not FUser.is_design_message(FClient, AMessage) then
    f_old_proc(AMessage);
end;

constructor t_jv_design_custom_controller.Create(ASurface: t_jv_design_surface);
begin
  FSurface := ASurface;
end;

function KeyboardStateToShiftState(const KeyboardState: TKeyboardState): TShiftState;
begin
  Result := [];
  if KeyboardState[VK_SHIFT] and $80 <> 0 then Include(Result, ssShift);
  if KeyboardState[VK_CONTROL] and $80 <> 0 then Include(Result, ssCtrl);
  if KeyboardState[VK_MENU] and $80 <> 0 then Include(Result, ssAlt);
  if KeyboardState[VK_LBUTTON] and $80 <> 0 then Include(Result, ssLeft);
  if KeyboardState[VK_RBUTTON] and $80 <> 0 then Include(Result, ssRight);
  if KeyboardState[VK_MBUTTON] and $80 <> 0 then Include(Result, ssMiddle);
end;

constructor t_jv_design_custom_selector.Create(ASurface: t_jv_design_surface);
begin
  inherited Create(nil);
  FSurface := ASurface;
end;

destructor t_jv_design_custom_selector.Destroy;
begin
  inherited Destroy;
end;

procedure t_jv_design_custom_selector.ToggleSelection(AValue: TControl);
begin
  if IsSelected(AValue) then
    RemoveFromSelection(AValue)
  else
    AddToSelection(AValue);
end;

constructor t_jv_design_surface.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  f_messenger_class := TJvDesignDesignerMessenger;
  f_controller_class := t_jv_design_controller;
  f_selector_class := t_jv_design_selector;
end;

destructor t_jv_design_surface.Destroy;
begin
  f_container_hook.Free;
  Messenger.Free;
  Controller.Free;
  Selector.Free;
  inherited Destroy;
end;

procedure t_jv_design_surface.Change;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure t_jv_design_surface.SetContainer(AValue: TWinControl);
begin
  FContainer := AValue;
end;

procedure t_jv_design_surface.need_container;
begin
  if (Container = nil) and (Owner is TWinControl) then
    Container := TWinControl(Owner);
  if Container = nil then
    raise ejvcl_exception.CreateResFmt(@rs_e_design_nil_fmt, [ClassName, 'Container']);
end;

procedure t_jv_design_surface.need_controller;
begin
  if (Controller = nil) and (controller_class <> nil) then
    FController := controller_class.Create(Self);
  if Controller = nil then
    raise ejvcl_exception.CreateResFmt(@rs_e_design_nil_fmt, [ClassName, 'Controller']);
end;

procedure t_jv_design_surface.messenger_on_change(Sender: TObject);
begin
  change;
end;

procedure t_jv_design_surface.need_messenger;
begin
  if (Messenger = nil) and (messenger_class <> nil) then
  begin
    f_messenger := messenger_class.Create;
    Messenger.on_design_message := @is_design_message;
    Messenger.OnChange := @messenger_on_change;
  end;
  if Messenger = nil then
    raise ejvcl_exception.CreateResFmt(@rs_e_design_nil_fmt, [ClassName, 'Messenger']);
end;

procedure t_jv_design_surface.need_selector;
begin
  if (Selector = nil) and (selector_class <> nil) then
    FSelector := selector_class.Create(Self);
  if Selector = nil then
    raise ejvcl_exception.CreateResFmt(@rs_e_design_nil_fmt, [ClassName, 'Selector']);
end;

procedure t_jv_design_surface.SetActive(AValue: boolean);

  procedure Activate;
  begin
    need_container;
    need_controller;
    need_selector;
    need_messenger;
    Messenger.Container := Container;
    f_container_hook := t_jv_design_message_hook.Create(Messenger, Container);
  end;

  procedure Deactivate;
  begin
    FreeAndNil(f_container_hook);
    if selector <> nil then
      Selector.ClearSelection;
    FreeAndNil(f_messenger);
  end;

begin
  if FActive <> AValue then
  begin
    if AValue then
      Activate
    else
      Deactivate;
    FActive := AValue;
    if FActive then
      selection_change;

    if Assigned(Container) then
      Container.Invalidate;
  end;
end;

procedure t_jv_design_surface.UpdateDesigner;
begin
  Selector.Update;
end;

function t_jv_design_surface.GetCount: integer;
begin
  Result := Selector.Count;
end;

function t_jv_design_surface.GetSelection(AIndex: integer): TControl;
begin
  Result := Selector.Selection[AIndex];
end;

procedure t_jv_design_surface.SetSelection(AIndex: integer; AValue: TControl);
begin
  Selector.Selection[AIndex] := AValue;
end;

procedure t_jv_design_surface.ClearSelection;
begin
  Selector.ClearSelection;
end;

procedure t_jv_design_surface.selection_change;
begin
  if not (csDestroying in ComponentState) and Assigned(FOnSelectionChange) then
    FOnSelectionChange(Self);
end;

function t_jv_design_surface.GetSelected: t_jv_design_object_array;
var
  I: integer;
begin
  Result := [];
  SetLength(Result, Count);
  for I := 0 to Count - 1 do
    Result[I] := Selector.Selection[I];
end;

procedure t_jv_design_surface.SetSelected(const AValue: array of TObject);
var
  I: integer;
begin
  ClearSelection;
  for I := 0 to Length(AValue) - 1 do
    if AValue[I] is TControl then
      Selector.AddToSelection(TControl(AValue[I]));
end;

procedure t_jv_design_surface.Select(AControl: TControl);
begin
  ClearSelection;
  if AControl <> nil then
    Selector.AddToSelection(AControl);
end;

function t_jv_design_surface.FindControl(AX, AY: integer): TControl;
var
  C, C0: TControl;
  P: TPoint;
  r: trect;
begin
  P := Point(AX, AY);
  c := Container.ControlAtPos(p, [capfAllowDisabled, capfAllowWinControls]);

  while (C <> nil) and (C is TWinControl) do
  begin
    {$ifdef windows}
    if GetLCLClientBoundsOffset(c, R) then
    begin
      dec(p.x, R.Left);
      dec(p.Y, R.Top);
    end;
{$endif}

    Dec(P.X, C.Left);
    Dec(P.Y, C.Top);
    C0 := TWinControl(C).ControlAtPos(P, [capfAllowDisabled, capfAllowWinControls]);
    if (C0 = nil) or (C0.Owner <> C.Owner) then
      Break;
    C := C0;
  end;
  if C = nil then
    C := Container;
  Result := Selector.get_client_control(C);
end;

function t_jv_design_surface.get_selected_container: TWinControl;
begin
  if Count <> 1 then
    Result := Container
  else
  if (Selection[0] is TWinControl) and (csAcceptsControls in Selection[0].ControlStyle) then
    Result := TWinControl(Selection[0])
  else
    Result := Selection[0].Parent;
end;

function t_jv_design_surface.container_to_selected_container(const APt: TPoint): TPoint;
var
  C: TControl;
  r: trect;
begin
  Result := APt;
  C := selected_container;
  while (C <> Container) and (C <> nil) do
  begin
    {$ifdef windows}
    if (c is Twincontrol) then
    begin
      if GetLCLClientBoundsOffset(C, R) then
      begin
        Dec(result.x, R.Left);
        Dec(result.Y, R.Top);
      end;
    end;
{$endif}
    Dec(Result.X, C.Left);
    Dec(Result.Y, C.Top);
    C := C.Parent;
  end;
end;

function t_jv_design_surface.get_add_bounds: TRect;
begin
  with Result, Controller do
  begin
    TopLeft := container_to_selected_container(DragRect.TopLeft);
    BottomRight := container_to_selected_container(DragRect.BottomRight);
  end;
end;

procedure t_jv_design_surface.get_add_class;
begin
  if Assigned(f_on_get_add_class) then
    f_on_get_add_class(Self, FAddClass);
end;

procedure t_jv_design_surface.AddComponent;
var
  CC: TComponentClass;
  C: TComponent;
  CO: TControl;

  function GetBounds: TRect;
  begin
    Result := get_add_bounds;
    if design_rect_width(Result) = 0 then
      Result.Right := Result.Left + CO.Width;
    if design_rect_height(Result) = 0 then
      Result.Bottom := Result.Top + CO.Height;
  end;

begin
  CC := TComponentClass(GetClass(AddClass));
  if (CC <> nil) and (selected_container <> nil) then
  begin
    C := CC.Create(Container);
    C.Name := design_unique_name(Container, AddClass);
    if C is TControl then
    begin
      CO := TControl(C);
      CO.Parent := selected_container;
      CO.BoundsRect := GetBounds;
      CO.PopupMenu := container.PopupMenu;

      Select(CO);
    end;
    Messenger.design_component(C, Active);
    selection_change;
    Change;
    AddClass := '';
  end;
end;

procedure t_jv_design_surface.nudge_components(a_nudge_left, a_nudge_top: integer);
var
  I: integer;
begin
  for I := 0 to Count - 1 do
    with Selection[I] do
    begin
      Left := Left + a_nudge_left;
      Top := Top + a_nudge_top;
    end;
  Change;
end;

procedure t_jv_design_surface.grow_components(a_grow_width, a_grow_height: integer);
var
  I: integer;
begin
  for I := 0 to Count - 1 do
    with Selection[I] do
    begin
      Width := design_max(1, Width + a_grow_width);
      Height := design_max(1, Height + a_grow_height);
    end;
  Change;
end;

procedure delete_component(c: TObject);
var
  i: integer;
begin
  if (c is TWinControl) then
  begin
    while TWinControl(c).ControlCount > 0 do
      delete_component((c as TWinControl).Controls[0]);
  end;

  if (c is TComponent) then
  begin
    while (c as TComponent).ComponentCount > 0 do
      delete_component((c as TComponent).Components[0]);
  end;

  c.Free;
end;

procedure t_jv_design_surface.delete_components;
var
  I: integer;
  z: array of TObject;
begin
  setlength(z, Count);
  for i := 0 to Count - 1 do
    z[i] := selection[i];

  ClearSelection;
  selection_change;

  for i := 0 to length(z) - 1 do
  begin
    delete_component(z[i]);
  end;

  Change;

end;

procedure t_jv_design_surface.copy_components;
var
  LFMStream: TStringStream;
  BinStream: TMemoryStream;
  DestroyDriver: boolean;
  w: TWriter;
  i, j: integer;

  found: boolean;
begin
  LFMStream := tstringstream.Create('');

  try
    for i := 0 to Count - 1 do
    begin
      if (selected[i] is TComponent) then
      begin
        found := False;
        for j := 0 to Count - 1 do
          if selection[j].IsParentOf(selection[i]) then
          begin
            found := True;
            break;
          end;

        if found then continue;

        BinStream := TMemoryStream.Create;
        try
          try

            DestroyDriver := False;
            w := CreateLRSWriter(BinStream, DestroyDriver);
            try
              w.Root := container;
              w.WriteComponent(TComponent(selected[i]));
            finally
              if DestroyDriver then w.Driver.Free;
              w.Free;
            end;
          except
            exit;
          end;
          try
            BinStream.Position := 0;
            LRSObjectBinaryToText(BinStream, LFMStream);
          except
            exit;
          end;
        finally
          binstream.Free;
        end;
      end;
    end;

    clipboard.AsText := LFMStream.DataString;
  finally
    LFMStream.Free;
  end;
end;

procedure t_jv_design_surface.cut_components;
begin
  copy_components;
  delete_components;
end;

procedure t_jv_design_surface.fcce(Reader: TReader; const cn: string;
  var ComponentClass: TComponentClass);
begin
  ComponentClass := TComponentClass(GetClass(cn));

end;

procedure t_jv_design_surface.paste_components;
var
  CO: TControl = nil;
  C: TComponent = nil;
  s: tstringstream = nil;
  ms: TMemoryStream = nil;
var
  l: TObjectList;
  i: integer;
  newparent: TComponent;

  cmp: tpoint;
  fix: integer;
begin
  fix := 0;
  s := TStringStream.Create(clipboard.AsText);
  ms := TMemoryStream.Create;

  newparent := selected_container;

  try
    LRSObjectTextToBinary(s, ms);
    ms.position := 0;

    l := TObjectList.Create;
    ClearSelection;
    while ms.position < ms.size do
    begin
      C := nil;
      try
        selected_container.DisableAutoSizing;
        ReadComponentFromBinaryStream(ms, C, @fcce, container, newparent, container);
        fix := fix + 1;
        l.add(c);
        selected_container.EnableAutoSizing;
      except
        break;
      end;
    end;

  finally
    if fix > 1 then
    begin
      selected_container.EnableAutoSizing;
    end;
    ms.Free;
    s.Free;
  end;

  active := False;
  active := True;

  self.Change;

  for i := 0 to l.Count - 1 do
    selector.AddToSelection(TControl(l[i]));
  selection_change;

end;

procedure t_jv_design_surface.select_parent;
begin
  if Count > 0 then
    Select(Selection[0].Parent);
end;

type
  t_access_win_control = class(TWinControl);

function t_jv_design_surface.is_design_message(ASender: TControl;
  var AMsg: lmessages.TLMessage; const APt: TPoint): boolean;

  function virt_key: cardinal;
  begin
    Result := AMsg.WParam and $ffff;
  end;

var
  pos_changed_handle: HWND;
  I: integer;
  Control: t_access_win_control;

  p: tpoint;
  c: tcontrol;
begin
  if not Active then
    Result := False
  else
    case AMsg.Msg of
      $bd01:
        Result := True;

      LM_MOUSEENTER: Result := True;
      LM_LBUTTONDBLCLK: Result := True;

      LM_RBUTTONDOWN:
      begin
        Result := Controller.MouseDown(mbRight, APt.X, APt.Y, TLMMOUSE(AMsg));

        if Result and (FPopupMenu <> nil) then
        begin
          p := container.ClientToScreen(APt);

          FPopupMenu.PopupComponent := TComponent(FindControl(Apt.x, apt.y));
          FPopupMenu.PopUp(p.x, p.y);
        end;

      end;
      LM_RBUTTONUP:
      begin
        Result := Controller.MouseUp(mbRight, APt.X, APt.Y, TLMMouse(aMsg));
      end;

      LM_LBUTTONDOWN:
      begin
        Result := Controller.MouseDown(mbLeft, APt.X, APt.Y, TLMMOUSE(AMsg));
        Result := True;
      end;
      LM_LBUTTONUP:
      begin
        Result := Controller.MouseUp(mbLeft, APt.X, APt.Y, TLMMouse(aMsg));
        Result := True;
      end;

      LM_MOUSEMOVE:
      begin
        Result := Controller.MouseMove(APt.X, APt.Y, TLMMouse(aMsg));
        Result := True;
      end;

      LM_KEYDOWN:
      begin
        Result := Controller.KeyDown(virt_key);
        Result := True;
      end;

      LM_KEYUP:
      begin
        Result := Controller.KeyUp(virt_key);
        Result := True;
      end;

      LM_WINDOWPOSCHANGED, LM_ERASEBKGND: Result := False;
      LM_PAINT: Result := False;
      LM_MBUTTONDOWN: Result := True;

      CN_KEYDOWN, CN_CHAR, CN_SYSKEYUP, CN_SYSKEYDOWN, CN_SYSCHAR: Result := True;

      else
        Result := False;
    end;

end;

function t_jv_design_surface.GetCursor(AX, AY: integer): TCursor;
begin
  if (Count > 0) and (FindControl(AX, AY) = Selected[0]) then
    Result := Selector.GetCursor(AX, AY)
  else
    Result := crDefault;
end;

function t_jv_design_surface.get_hit_handle(AX, AY: integer): t_jv_design_handle_id;
begin
  Result := Selector.get_hit_handle(AX, AY);
end;

procedure t_jv_design_surface.BeginUpdate;
begin
  Active := False;
  f_update_owner := Owner;
  Owner.RemoveComponent(Self);
end;

procedure t_jv_design_surface.EndUpdate;
begin
  f_update_owner.InsertComponent(Self);
  Active := True;
end;

procedure t_jv_design_surface.reader_error(Reader: TReader; const Msg: string;
  var Handled: boolean);
begin
  Handled := True;
end;

function t_jv_design_surface.Clear: t_jv_design_surface;
begin
  BeginUpdate;
  try
    Container.DestroyComponents;
  finally
    EndUpdate;
  end;
  Result := Self;
end;

procedure t_jv_design_surface.SaveToStream(AStream: TStream);
begin
  BeginUpdate;
  try
    design_save_component_to_stream(Container, AStream);
  finally
    EndUpdate;
  end;
end;

function t_jv_design_surface.LoadFromStream(AStream: TStream): t_jv_design_surface;
var
  SavedName: string;
begin
  BeginUpdate;
  SavedName := Container.Name;
  try
    Container.DestroyComponents;
    design_load_component_from_stream(Container, AStream, @reader_error);
    Container.Name := SavedName;
  finally
    Container.Name := SavedName;
    EndUpdate;
  end;
  Result := Self;
end;

procedure t_jv_design_surface.SaveToFile(const AFileName: string);
begin
  BeginUpdate;
  try
    design_save_component_to_file(Container, AFileName);
  finally
    EndUpdate;
  end;
end;

function t_jv_design_surface.LoadFromFile(const AFileName: string): t_jv_design_surface;
var
  SavedName: string;
begin
  BeginUpdate;
  SavedName := Container.Name;
  try
    Container.DestroyComponents;
    design_load_component_from_file(Container, AFileName, @reader_error);
  finally
    Container.Name := SavedName;
    EndUpdate;
  end;
  Result := Self;
end;

procedure t_jv_design_scroll_box.auto_scroll_in_view(AControl: TControl);
begin
end;

constructor t_jv_design_panel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  f_draw_rules := True;
  FSurface := t_jv_design_surface.Create(Self);
  Surface.Name := 'Surface';
  Surface.Container := Self;
end;

procedure t_jv_design_panel.set_draw_rules(const Value: boolean);
begin
  f_draw_rules := Value;
  Invalidate;
end;

procedure t_jv_design_panel.Paint;
begin
  inherited Paint;
  if Surface.Active or (csDesigning in ComponentState) then
  begin
    if draw_rules then
      design_paint_rules(Canvas, ClientRect);
    if Assigned(FOnPaint) then
      FOnPaint(Self);
  end;
end;

procedure t_jv_design_panel.Clear;
begin
  FSurface := Surface.Clear;
end;

procedure t_jv_design_panel.SaveToStream(AStream: TStream);
begin
  Surface.SaveToStream(AStream);
end;

procedure t_jv_design_panel.LoadFromStream(AStream: TStream);
begin
  FSurface := Surface.LoadFromStream(AStream);
end;

procedure t_jv_design_panel.SaveToFile(const AFileName: string);
begin
  Surface.SaveToFile(AFileName);
end;

procedure t_jv_design_panel.LoadFromFile(const AFileName: string);
begin
  FSurface := Surface.LoadFromFile(AFileName);
end;

function t_jv_design_panel.GetActive: boolean;
begin
  Result := Surface.Active;
end;

function t_jv_design_panel.get_on_change: TNotifyEvent;
begin
  Result := Surface.OnChange;
end;

function t_jv_design_panel.get_on_get_add_class: t_jv_design_get_add_class_event;
begin
  Result := Surface.on_get_add_class;
end;

function t_jv_design_panel.get_on_selection_change: TNotifyEvent;
begin
  Result := Surface.OnSelectionChange;
end;

procedure t_jv_design_panel.SetActive(const Value: boolean);
begin
  Surface.Active := Value;
end;

procedure t_jv_design_panel.SetOnChange(const Value: TNotifyEvent);
begin
  Surface.OnChange := Value;
end;

procedure t_jv_design_panel.set_on_get_add_class(const Value: t_jv_design_get_add_class_event);
begin
  Surface.on_get_add_class := Value;
end;

procedure t_jv_design_panel.set_on_selection_change(const Value: TNotifyEvent);
begin
  Surface.OnSelectionChange := Value;
end;

{$IFDEF UNITVERSIONING}
initialization
  RegisterUnitVersion(HInstance, unit_versioning);

finalization
  UnregisterUnitVersion(HInstance);
{$ENDIF UNITVERSIONING}

end.
