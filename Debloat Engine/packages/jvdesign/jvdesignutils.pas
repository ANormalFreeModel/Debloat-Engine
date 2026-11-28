
unit JvDesignUtils;

{$mode objfpc}{$H+}

{$warn 5033 off}

interface

uses
  {$IFDEF UNITVERSIONING}
  JclUnitVersioning,
  {$ENDIF UNITVERSIONING}
  {$ifdef windows}
  windows,
  win32proc,
  {$endif}
  SysUtils, LCLProc, LCLType, LResources, LCLIntf, LMessages, Classes, Controls,
  Graphics, Forms, Dialogs;

type
  t_designer_dc_flag = (
    ddc_dc_origin_valid,
    ddc_form_origin_valid,
    ddc_form_client_origin_valid,
    ddc_size_valid
    );
  t_designer_dc_flags = set of t_designer_dc_flag;

  t_designer_device_context = class
  private
    FCanvas: TCanvas;
    FDC: HDC;
    fdc_control: TWinControl;
    fdc_origin: TPoint;
    FFlags: t_designer_dc_flags;
    f_form_client_origin: TPoint;
    f_form_origin: TPoint;
    f_dc_size: TPoint;
    FForm: TCustomForm;
    f_saved_dc: HDC;
    f_paint_count: integer;
    function get_dc_origin: TPoint;
    function get_dc_size: TPoint;
    function get_form_client_origin: TPoint;
    function get_form_origin: TPoint;
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetDC(AForm: TCustomForm; adc_control: TWinControl; ADC: HDC);
    procedure Clear;
    procedure begin_painting;
    procedure end_painting;
    function RectVisible(ALeft, ATop, ARight, ABottom: integer): boolean;
    property Canvas: TCanvas read FCanvas;
    property DC: HDC read FDC;
    property Form: TCustomForm read FForm;
    property form_origin: TPoint read get_form_origin;
    property DCOrigin: TPoint read get_dc_origin;
    property form_client_origin: TPoint read get_form_client_origin;
    property DCSize: TPoint read get_dc_size;
  end;

function design_client_to_parent(const APt: TPoint; AControl, AParent: TControl): TPoint;

function design_min(AA, AB: integer): integer;
function design_max(AA, AB: integer): integer;

function design_rect_width(const ARect: TRect): integer;
function design_rect_height(const ARect: TRect): integer;
function design_validate_rect(const ARect: TRect): TRect;

function design_name_is_unique(AOwner: TComponent; const AName: string): boolean;
function design_unique_name(AOwner: TComponent; const AClassName: string): string;

procedure design_paint_rubberband_rect(AContainer: TWinControl; ARect: TRect;
  APenStyle: TPenStyle);
procedure design_paint_grid(ACanvas: TCanvas; const ARect: TRect;
  a_back_color: TColor = clBtnFace; a_grid_color: TColor = clBlack; a_div_pixels: integer = 8);
procedure design_paint_rules(ACanvas: TCanvas; const ARect: TRect;
  a_div_pixels: integer = 32; a_sub_divs: boolean = True);

procedure design_save_component_to_stream(AComp: TComponent; AStream: TStream);
function design_load_component_from_stream(AComp: TComponent; AStream: TStream;
  AOnError: TReaderError): TComponent;

procedure design_save_component_to_file(AComp: TComponent; const AFileName: string);
procedure design_load_component_from_file(AComp: TComponent; const AFileName: string;
  AOnError: TReaderError);

{$IFDEF UNITVERSIONING}
const
  unit_versioning: TUnitVersionInfo = (
    RCSfile: '$URL: https://jvcl.svn.sourceforge.net/svnroot/jvcl/trunk/jvcl/run/JvDesignUtils.pas $';
    Revision: '$Revision: 12535 $';
    Date: '$Date: 2009-10-02 12:36:42 +0300 (Παρ, 02 Οκτ 2009) $';
    LogPath: 'JVCL\run'
  );
{$ENDIF UNITVERSIONING}

implementation

function design_client_to_parent(const APt: TPoint; AControl, AParent: TControl): TPoint;
var
  r: trect;
begin
  Result := APt;
  while (AControl <> AParent) and (AControl <> nil) do
  begin
    {$ifdef windows}

    if (AControl is TWinControl) then
    begin
      if GetLCLClientBoundsOffset(AControl, R) then
      begin
        Inc(result.x, R.Left);
        Inc(result.Y, R.Top);
      end;
    end;
    {$endif}

    Inc(Result.X, AControl.Left);
    Inc(Result.Y, AControl.Top);
    AControl := AControl.Parent;
  end;
end;

function design_min(AA, AB: integer): integer;
begin
  if AB < AA then
    Result := AB
  else
    Result := AA;
end;

function design_max(AA, AB: integer): integer;
begin
  if AB > AA then
    Result := AB
  else
    Result := AA;
end;

function design_rect_width(const ARect: TRect): integer;
begin
  Result := ARect.Right - ARect.Left;
end;

function design_rect_height(const ARect: TRect): integer;
begin
  Result := ARect.Bottom - ARect.Top;
end;

function design_validate_rect(const ARect: TRect): TRect;
begin
  with Result do
  begin
    if ARect.Right < ARect.Left then
    begin
      Left := ARect.Right;
      Right := ARect.Left;
    end
    else
    begin
      Left := ARect.Left;
      Right := ARect.Right;
    end;
    if ARect.Bottom < ARect.Top then
    begin
      Top := ARect.Bottom;
      Bottom := ARect.Top;
    end
    else
    begin
      Top := ARect.Top;
      Bottom := ARect.Bottom;
    end;
  end;
end;

function design_name_is_unique(AOwner: TComponent; const AName: string): boolean;
begin
  Result := True;
  while Result and (AOwner <> nil) do
  begin
    Result := AOwner.FindComponent(AName) = nil;
    AOwner := AOwner.Owner;
  end;
end;

function design_unique_name(AOwner: TComponent; const AClassName: string): string;
var
  Base: string;
  I: integer;
begin
  Base := Copy(AClassName, 2, MAXINT);
  I := 0;
  repeat
    Inc(I);
    Result := Base + IntToStr(I);
  until design_name_is_unique(AOwner, Result);
end;

procedure design_paint_rubberband_rect(AContainer: TWinControl; ARect: TRect;
  APenStyle: TPenStyle);
var
  desktop_window: HWND;
  DC: HDC;
  C: TCanvas;
begin

  begin
    if AContainer = nil then
      desktop_window := 0
    else
    begin
      desktop_window := AContainer.Handle;
      ARect.TopLeft := AContainer.ScreenToClient(ARect.TopLeft);
      ARect.BottomRight := AContainer.ScreenToClient(ARect.BottomRight);
    end;

    {$ifdef windows}
    DC:=GetDCEx(desktop_window,0,DCX_CACHE or DCX_CLIPSIBLINGS);
    {$else}
    DC := GetDC(desktop_window);
    {$endif}

    try
      C := TCanvas.Create;
      with C do
      try
        Handle := DC;
        Pen.Style := APenStyle;
        Pen.Color := clWhite;
        Pen.Mode := pmXor;

        Brush.Style := bsClear;
        Rectangle(ARect);
      finally
        C.Free;
      end;
    finally
      ReleaseDC(desktop_window, DC);
    end;

  end;

end;

procedure design_paint_rules(ACanvas: TCanvas; const ARect: TRect; a_div_pixels: integer;
  a_sub_divs: boolean);
var
  d, d2, w, h, I: integer;
begin
  d := a_div_pixels;
  d2 := d div 2;
  w := (ARect.Right - ARect.Left + d - 1) div d;
  h := (ARect.Bottom - ARect.Top + d - 1) div d;
  with ACanvas do
  begin
    Pen.Style := psDot;
    for I := 0 to w do
    begin
      Pen.Color := $DDDDDD;
      MoveTo(I * d, ARect.Top);
      LineTo(I * d, ARect.Bottom);
      if a_sub_divs then
      begin
        Pen.Color := $F0F0F0;
        MoveTo(I * d + d2, ARect.Top);
        LineTo(I * d + d2, ARect.Bottom);
      end;
    end;
    for I := 0 to h do
    begin
      Pen.Color := $DDDDDD;
      MoveTo(ARect.Left, I * d);
      LineTo(ARect.Right, I * d);
      if a_sub_divs then
      begin
        Pen.Color := $F0F0F0;
        MoveTo(ARect.Left, I * d + d2);
        LineTo(ARect.Right, I * d + d2);
      end;
    end;
  end;
end;

procedure design_paint_grid(ACanvas: TCanvas; const ARect: TRect;
  a_back_color, a_grid_color: TColor; a_div_pixels: integer);
var
  b: TBitmap;
  I: integer;
  pixelsize: single;
begin
  b := TBitmap.Create;
  try
    b.Height := design_rect_height(ARect);
    b.Width := a_div_pixels;
    b.Canvas.Brush.Color := a_back_color;
    b.Canvas.FillRect(Rect(0, 0, b.Width, b.Height));

    pixelsize := screen.PixelsPerInch / 96;

    I := 0;
    repeat
      if pixelsize <= 1 then
        b.Canvas.Pixels[0, I] := a_grid_color;

      if pixelsize > 1.25 then
        b.Canvas.Pixels[0, I + 1] := a_grid_color;

      if pixelsize >= 1.5 then
        b.Canvas.Pixels[1, I] := a_grid_color;

      if pixelsize >= 1.75 then
        b.Canvas.Pixels[1, I + 1] := a_grid_color;

      Inc(I, a_div_pixels);
    until (I >= b.Height);

    I := ARect.Left;
    repeat
      ACanvas.Draw(I, ARect.Top, b);
      Inc(I, a_div_pixels);
    until I >= ARect.Right;
  finally
    b.Free;
  end;
end;

procedure design_save_component_to_stream(AComp: TComponent; AStream: TStream);
var
  MS: TMemoryStream;
begin
  MS := TMemoryStream.Create;
  try
    MS.WriteComponent(AComp);
    MS.Position := 0;
    ObjectBinaryToText(MS, AStream);
  finally
    MS.Free;
  end;
end;

type
  t_access_component = class(TComponent);

function design_load_component_from_stream(AComp: TComponent; AStream: TStream;
  AOnError: TReaderError): TComponent;
var
  MemStream: TMemoryStream;
  comp_designing: boolean;
begin
  MemStream := TMemoryStream.Create;
  try
    ObjectTextToBinary(AStream, MemStream);
    MemStream.Position := 0;
    with TReader.Create(MemStream, 4096) do
    try
      OnError := AOnError;
      comp_designing := csDesigning in AComp.ComponentState;
      t_access_component(AComp).SetDesigning(True, False);
      try
        Result := ReadRootComponent(AComp);
      finally
        if not comp_designing then
          t_access_component(AComp).SetDesigning(comp_designing, False);
      end;
    finally
      Free;
    end;
  finally
    MemStream.Free;
  end;
end;

procedure design_save_component_to_file(AComp: TComponent; const AFileName: string);
var
  FS: TFileStream;
begin
  FS := TFileStream.Create(AFileName, fmCreate);
  try
    design_save_component_to_stream(AComp, FS);
  finally
    FS.Free;
  end;
end;

procedure design_load_component_from_file(AComp: TComponent; const AFileName: string;
  AOnError: TReaderError);
var
  FS: TFileStream;
begin
  FS := TFileStream.Create(AFileName, fmOpenRead);
  try
    design_load_component_from_stream(AComp, FS, AOnError);
  finally
    FS.Free;
  end;
end;

{$warn 5059 off}
function t_designer_device_context.get_dc_origin: TPoint;
begin

end;

function t_designer_device_context.get_dc_size: TPoint;
begin

end;

function t_designer_device_context.get_form_client_origin: TPoint;
begin

end;

function t_designer_device_context.get_form_origin: TPoint;
begin

end;

constructor t_designer_device_context.Create;
begin
  inherited Create;
  FCanvas := TCanvas.Create;
end;

destructor t_designer_device_context.Destroy;
begin
  FCanvas.Free;
  inherited Destroy;
end;

procedure t_designer_device_context.SetDC(AForm: TCustomForm; adc_control: TWinControl; ADC: HDC);
begin
  Clear;
  FDC := ADC;
  fdc_control := adc_control;
  FForm := AForm;
end;

procedure t_designer_device_context.Clear;
begin
  if (f_saved_dc <> 0) or (f_paint_count > 0) then

    ShowMessage('RaiseGDBException');
  FDC := 0;
  FFlags := FFlags - [ddc_form_origin_valid, ddc_form_client_origin_valid,
    ddc_dc_origin_valid, ddc_size_valid];
end;

procedure t_designer_device_context.begin_painting;
begin

end;

procedure t_designer_device_context.end_painting;
begin

end;

function t_designer_device_context.RectVisible(ALeft, ATop, ARight, ABottom: integer): boolean;
begin

end;

{$IFDEF UNITVERSIONING}
initialization
  RegisterUnitVersion(HInstance, unit_versioning);

finalization
  UnregisterUnitVersion(HInstance);
{$ENDIF UNITVERSIONING}

end.
