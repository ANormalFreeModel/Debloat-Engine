unit JvTypes;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF UNITVERSIONING}
  JclUnitVersioning,
  {$ENDIF UNITVERSIONING}

  LCLType, LCLIntf, Graphics, ExtCtrls,
  SysUtils, Classes,
  LMessages, Controls, Forms,
  JvConsts, JvResources;

const
  max_pixel_count = 32767;

  {$IFNDEF COMPILER12_UP}
  {$HPPEMIT '#ifndef TDate'}
  {$HPPEMIT '#define TDate Controls::TDate'}
  {$HPPEMIT '#define TTime Controls::TTime'}
  {$HPPEMIT '#endif'}
  {$ENDIF !COMPILER12_UP}

type
  t_jv_bytes = Pointer;
  IntPtr = Pointer;

type
  {$IFNDEF COMPILER9_UP}
  TVerticalAlignment = (taAlignTop, taAlignBottom, taVerticalCenter);
  TTopBottom = taAlignTop..taAlignBottom;
  {$ENDIF ~COMPILER9_UP}

  p_caption_char = pchar;

  {$IFDEF COMPILER12_UP}
  THintInfo = Controls.THintInfo;
  {$EXTERNALSYM THintInfo}
  PHintInfo = Controls.PHintInfo;
  {$EXTERNALSYM PHintInfo}
  {$ENDIF}

  tcm_button_pressed = packed record
    Msg: cardinal;
    Index: integer;
    Control: TControl;
    Result: longint;
  end;

  t_hint_string = string;
  t_hint_string_list = TStringList;

  t_input_key = (ik_all, ik_arrows, ik_chars, ik_button, ik_tabs, ik_edit, ik_native);
  t_input_keys = set of t_input_key;

  t_jv_rgb_triple = packed record
    rgbBlue: byte;
    rgbGreen: byte;
    rgbRed: byte;
  end;

const
  null_handle = 0;

type
  TTimerProc = procedure(hwnd: THandle; Msg: cardinal; idEvent: cardinal; dwTime: cardinal);

type

  t_jv_persistent = class(TComponent)
  private
    FOwner: TPersistent;
    function _get_owner: TPersistent;
  protected
    function GetOwner: TPersistent; override;
  public
    constructor Create(AOwner: TPersistent); reintroduce; virtual;

    function GetNamePath: string; override;
    property Owner: TPersistent read _get_owner;
  end;

  t_jv_property_change_event = procedure(Sender: TObject; const PropName: string) of object;

  t_jv_persistent_property = class(t_jv_persistent)
  private
    FUpdateCount: integer;
    FOnChanging: TNotifyEvent;
    FOnChanged: TNotifyEvent;
    f_on_changing_property: t_jv_property_change_event;
    f_on_changed_property: t_jv_property_change_event;
  protected
    procedure Changed; virtual;
    procedure Changing; virtual;
    procedure changed_property(const PropName: string); virtual;
    procedure changing_property(const PropName: string); virtual;
    procedure SetUpdateState(aUpdating: boolean); virtual;
    property UpdateCount: integer read FUpdateCount;
  public
    procedure BeginUpdate; virtual;
    procedure EndUpdate; virtual;
    property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
    property OnChanging: TNotifyEvent read FOnChanging write FOnChanging;
    property on_changed_property: t_jv_property_change_event
      read f_on_changed_property write f_on_changed_property;
    property on_changing_property: t_jv_property_change_event
      read f_on_changing_property write f_on_changing_property;
  end;

  t_jv_reg_key = (hk_classes_root, hk_current_user, hk_local_machine, hk_users,
    hk_performance_data, hk_current_config, hk_dyn_data);
  t_jv_reg_keys = set of t_jv_reg_key;

  ejvcl_exception = class(Exception);

  t_jv_link_click_event = procedure(Sender: TObject; Link: string) of object;

  t_jv_output_mode = (om_file, om_stream);

  t_jv_done_file_event = procedure(Sender: TObject; FileName: string;
    FileSize: integer; Url: string) of object;
  t_jv_done_stream_event = procedure(Sender: TObject; Stream: TStream;
    StreamSize: integer; Url: string) of object;
  t_jv_http_progress_event = procedure(Sender: TObject; UserData, Position: integer;
    TotalSize: integer; Url: string; var Continue: boolean) of object;
  t_jv_ftp_progress_event = procedure(Sender: TObject; Position: integer; Url: string) of object;

  t_jv_clipboard_command = (ca_copy, ca_cut, ca_paste, ca_clear, ca_undo);
  t_jv_clipboard_commands = set of t_jv_clipboard_command;

  tcm_force_size = record
    Msg: cardinal;
    NewSize: TSmallPoint;
    Sender: TControl;
    Result: longint;
  end;

  p_jv_rgb_array = ^t_jv_rgb_array;
  t_jv_rgb_array = array [0..max_pixel_count] of t_jv_rgb_triple;
  prgb_quad_array = ^trgb_quad_array;
  trgb_quad_array = array [0..max_pixel_count] of TRGBQuad;
  prgb_palette = ^TRGBPalette;
  TRGBPalette = array [byte] of TRGBQuad;

  t_jv_error_event = procedure(Sender: TObject; ErrorMsg: string) of object;
  t_jv_wave_location = (frFile, fr_resource, fr_ram);

  t_jv_popup_position = (ppNone, pp_form, pp_application);

  t_jv_progress_event = procedure(Sender: TObject; Current, Total: integer) of object;
  t_jv_next_page_event = procedure(Sender: TObject; PageNumber: integer) of object;
  t_jv_bitmap_style = (bs_normal, bs_centered, bs_stretched);

  t_jv_gradient_style = (gr_filled, gr_ellipse, gr_horizontal, gr_vertical, gr_pyramid, gr_mount);

  t_jv_parent_event = procedure(Sender: TObject; ParentWindow: THandle) of object;

  t_jv_disk_res = (ds_success, ds_cancel, ds_skipfile, dsError);
  t_jv_disk_style = (idf_check_first, idf_no_beep, idf_no_browse, idf_no_compressed,
    idf_no_details,
    idf_no_foreground, idf_no_skip, idf_oem_disk, idf_warn_if_skip);
  t_jv_disk_styles = set of t_jv_disk_style;
  t_jv_delete_style = (id_no_beep, id_no_foreground);
  t_jv_delete_styles = set of t_jv_delete_style;

  t_jv_notify_params_event = procedure(Sender: TObject; Params: Pointer) of object;

  t_jv_file_info_rec = record
    Attributes: DWORD;
    DisplayName: string;
    exe_type: integer;
    Icon: HICON;
    Location: string;
    TypeName: string;
    sys_icon_index: integer;
  end;

  t_jv_animation = (an_left_right, an_right_left, an_right_and_left, an_left_vumeter,
    an_right_vumeter);
  t_jv_animations = set of t_jv_animation;

  t_jv_trigger_kind =
    (tk_one_shot, tk_each_second, tk_each_minute, tk_each_hour, tk_each_day,
    tk_each_month, tk_each_year);

  t_jv_four_cc = array [0..3] of ansichar;
  p_jv_ani_tag = ^t_jv_ani_tag;

  t_jv_ani_tag = packed record
    ckID: t_jv_four_cc;
    ckSize: longint;
  end;

  t_jv_ani_header = packed record
    dw_sizeof: longint;
    dwFrames: longint;
    dw_steps: longint;
    dw_cx: longint;
    dw_cy: longint;
    dw_bit_count: longint;
    dw_planes: longint;
    dw_jif_rate: longint;
    dwFlags: longint;
  end;

  t_jv_change_color_event = procedure(Sender: TObject; Foreground, Background: TColor) of object;

  t_jv_layout = (lTop, lCenter, lBottom);
  t_jv_bevel_style = (bs_shape, bsLowered, bsRaised);

  t_jv_focus_change_event = procedure(const ASender: TObject;
    const a_focus_control: TWinControl) of object;

  t_tick_count = cardinal;

  TSetOfChar = TSysCharSet;
  TCharSet = TSysCharSet;

  TDateOrder = (doMDY, doDMY, doYMD);
  t_day_of_week_name = (Sun, Mon, Tue, Wed, Thu, Fri, Sat);
  t_days_of_week = set of t_day_of_week_name;

const
  default_date_order = doDMY;

  century_offset: byte = 60;
  NullDate: TDateTime = 0;

type

  t_jv_image_size = (isSmall, isLarge);
  t_jv_image_align = (iaLeft, ia_centered);

  t_jv_drive_type = (dtUnknown, dt_removable, dt_fixed, dt_remote, dt_cdrom, dt_ram_disk);
  t_jv_drive_types = set of t_jv_drive_type;

  t_jv_track_font_option = (
    ho_follow_font,
    ho_preserve_char_set,
    ho_preserve_color,
    ho_preserve_height,
    ho_preserve_name,
    ho_preserve_pitch,
    ho_preserve_style);
  t_jv_track_font_options = set of t_jv_track_font_option;

const
  default_track_font_options = [ho_follow_font, ho_preserve_color, ho_preserve_style];
  default_hot_track_color = $00D2BDB6;
  default_hot_track_frame_color = $006A240A;

type

  t_jv_sort_method = (sm_automatic, sm_alphabetic, sm_non_case_sensitive,
    sm_numeric, sm_date, sm_time, sm_date_time, sm_currency);
  t_jv_list_view_column_sort_event = procedure(Sender: TObject; Column: integer;
    var AMethod: t_jv_sort_method) of object;

  t_jv_add_in_control_site_info = record
    add_in_control: TControl;
    BoundsRect: TRect;
    site_info_data: TObject;
  end;

  t_jv_click_color_type =
    (cct_colors, cct_none_color, cct_default_color, cct_custom_color,
    cct_add_in_control, cct_none);
  t_jv_hold_custom_color_event = procedure(Sender: TObject; AColor: TColor) of object;
  t_jv_color_quad_lay_out = (cql_none, cql_left, cql_right, cql_client);
  t_jv_get_add_in_control_site_info_event = procedure(Sender: TControl;
    var a_site_info: t_jv_add_in_control_site_info) of object;

  t_color_type = (ct_standard, ct_system, ct_custom);

  t_def_color_item = record
    Value: TColor;
    Constant: string;
    Description: string;
  end;

const
  ColCount = 20;
  standard_col_count = 40;
  sys_col_count = 30;
  {$IFDEF COMPILER6}
   {$IF not declared(clHotLight)}
    {$MESSAGE ERROR 'You do not have installed Delphi 6 Runtime Library Update 2. Please install this before installing the JVCL. http://downloads.codegear.com/default.aspx?productid=300'}
   {$IFEND}
  {$ENDIF COMPILER6}

  color_values: array [0 .. ColCount - 1] of t_def_color_item = (
    (Value: clBlack; Constant: 'clBlack'; Description: rs_cl_black),
    (Value: clMaroon; Constant: 'clMaroon'; Description: rs_cl_maroon),
    (Value: clGreen; Constant: 'clGreen'; Description: rs_cl_green),
    (Value: clOlive; Constant: 'clOlive'; Description: rs_cl_olive),
    (Value: clNavy; Constant: 'clNavy'; Description: rs_cl_navy),
    (Value: clPurple; Constant: 'clPurple'; Description: rs_cl_purple),
    (Value: clTeal; Constant: 'clTeal'; Description: rs_cl_teal),
    (Value: clGray; Constant: 'clGray'; Description: rs_cl_gray),
    (Value: clSilver; Constant: 'clSilver'; Description: rs_cl_silver),
    (Value: clRed; Constant: 'clRed'; Description: rs_cl_red),
    (Value: clLime; Constant: 'clLime'; Description: rs_cl_lime),
    (Value: clYellow; Constant: 'clYellow'; Description: rs_cl_yellow),
    (Value: clBlue; Constant: 'clBlue'; Description: rs_cl_blue),
    (Value: clFuchsia; Constant: 'clFuchsia'; Description: rs_cl_fuchsia),
    (Value: clAqua; Constant: 'clAqua'; Description: rs_cl_aqua),
    (Value: clWhite; Constant: 'clWhite'; Description: rs_cl_white),
    (Value: clMoneyGreen; Constant: 'clMoneyGreen'; Description: rs_cl_money_green),
    (Value: clSkyBlue; Constant: 'clSkyBlue'; Description: rs_cl_sky_blue),
    (Value: clCream; Constant: 'clCream'; Description: rs_cl_cream),
    (Value: clMedGray; Constant: 'clMedGray'; Description: rs_cl_med_gray)
    );

  standard_color_values: array [0 .. standard_col_count - 1] of t_def_color_item = (
    (Value: $00000000; Constant: 'clBlack'; Description: rs_cl_black),
    (Value: $00003399; Constant: 'clBrown'; Description: rs_cl_brown),
    (Value: $00003333; Constant: 'clOliveGreen'; Description: rs_cl_olive_green),
    (Value: $00003300; Constant: 'clDarkGreen'; Description: rs_cl_dark_green),
    (Value: $00663300; Constant: 'clDarkTeal'; Description: rs_cl_dark_teal),
    (Value: $00800000; Constant: 'clDarkBlue'; Description: rs_cl_dark_blue),
    (Value: $00993333; Constant: 'clIndigo'; Description: rs_cl_indigo),
    (Value: $00333333; Constant: 'clGray80'; Description: rs_cl_gray80),

    (Value: $00000080; Constant: 'clDarkRed'; Description: rs_cl_dark_red),
    (Value: $000066FF; Constant: 'clOrange'; Description: rs_cl_orange),
    (Value: $00008080; Constant: 'clDarkYellow'; Description: rs_cl_dark_yellow),
    (Value: $00008000; Constant: 'clGreen'; Description: rs_cl_green),
    (Value: $00808000; Constant: 'clTeal'; Description: rs_cl_teal),
    (Value: $00FF0000; Constant: 'clBlue'; Description: rs_cl_blue),
    (Value: $00996666; Constant: 'clBlueGray'; Description: rs_cl_blue_gray),
    (Value: $00808080; Constant: 'clGray50'; Description: rs_cl_gray50),

    (Value: $000000FF; Constant: 'clRed'; Description: rs_cl_red),
    (Value: $000099FF; Constant: 'clLightOrange'; Description: rs_cl_light_orange),
    (Value: $0000CC99; Constant: 'clLime'; Description: rs_cl_lime),
    (Value: $00669933; Constant: 'clSeaGreen'; Description: rs_cl_sea_green),
    (Value: $00999933; Constant: 'clAqua'; Description: rs_cl_aqua),
    (Value: $00FF6633; Constant: 'clLightBlue'; Description: rs_cl_light_blue),
    (Value: $00800080; Constant: 'clViolet'; Description: rs_cl_violet),
    (Value: $00999999; Constant: 'clGray40'; Description: rs_cl_gray40),

    (Value: $00FF00FF; Constant: 'clPink'; Description: rs_cl_pink),
    (Value: $0000CCFF; Constant: 'clGold'; Description: rs_cl_gold),
    (Value: $0000FFFF; Constant: 'clYellow'; Description: rs_cl_yellow),
    (Value: $0000FF00; Constant: 'clBrightGreen'; Description: rs_cl_bright_green),
    (Value: $00FFFF00; Constant: 'clTurquoise'; Description: rs_cl_turquoise),
    (Value: $00F0CAA6; Constant: 'clSkyBlue'; Description: rs_cl_sky_blue),
    (Value: $00663399; Constant: 'clPlum'; Description: rs_cl_plum),
    (Value: $00C0C0C0; Constant: 'clGray25'; Description: rs_cl_gray25),

    (Value: $00CC99FF; Constant: 'clRose'; Description: rs_cl_rose),
    (Value: $0099CCFF; Constant: 'clTan'; Description: rs_cl_tan),
    (Value: $0099FFFF; Constant: 'clLightYellow'; Description: rs_cl_light_yellow),
    (Value: $00CCFFCC; Constant: 'clLightGreen'; Description: rs_cl_light_green),
    (Value: $00FFFFCC; Constant: 'clLightTurquoise'; Description: rs_cl_light_turquoise),
    (Value: $00FFCC99; Constant: 'clPaleBlue'; Description: rs_cl_pale_blue),
    (Value: $00FF99CC; Constant: 'clLavender'; Description: rs_cl_lavender),
    (Value: $00FFFFFF; Constant: 'clWhite'; Description: rs_cl_white)
    );

  sys_color_values: array [0 .. sys_col_count - 1] of t_def_color_item = (
    (Value: clScrollBar; Constant: 'clScrollBar';
    Description: rs_cl_scroll_bar),
    (Value: clBackground; Constant: 'clBackground';
    Description: rs_cl_background),
    (Value: clActiveCaption; Constant: 'clActiveCaption';
    Description: rs_cl_active_caption),
    (Value: clInactiveCaption; Constant: 'clInactiveCaption';
    Description: rs_cl_inactive_caption),
    (Value: clMenu; Constant: 'clMenu'; Description: rs_cl_menu),
    (Value: clWindow; Constant: 'clWindow'; Description: rs_cl_window),
    (Value: clWindowFrame; Constant: 'clWindowFrame';
    Description: rs_cl_window_frame),
    (Value: clMenuText; Constant: 'clMenuText';
    Description: rs_cl_menu_text),
    (Value: clWindowText; Constant: 'clWindowText';
    Description: rs_cl_window_text),
    (Value: clCaptionText; Constant: 'clCaptionText';
    Description: rs_cl_caption_text),
    (Value: clActiveBorder; Constant: 'clActiveBorder';
    Description: rs_cl_active_border),
    (Value: clInactiveBorder; Constant: 'clInactiveBorder';
    Description: rs_cl_inactive_border),
    (Value: clAppWorkSpace; Constant: 'clAppWorkSpace';
    Description: rs_cl_app_work_space),
    (Value: clHighlight; Constant: 'clHighlight';
    Description: rs_cl_highlight),
    (Value: clHighlightText; Constant: 'clHighlightText';
    Description: rs_cl_highlight_text),
    (Value: clBtnFace; Constant: 'clBtnFace'; Description: rs_cl_btn_face),
    (Value: clBtnShadow; Constant: 'clBtnShadow';
    Description: rs_cl_btn_shadow),
    (Value: clGrayText; Constant: 'clGrayText';
    Description: rs_cl_gray_text),
    (Value: clBtnText; Constant: 'clBtnText'; Description: rs_cl_btn_text),
    (Value: clInactiveCaptionText; Constant: 'clInactiveCaptionText';
    Description: rs_cl_inactive_caption_text),
    (Value: clBtnHighlight; Constant: 'clBtnHighlight';
    Description: rs_cl_btn_highlight),
    (Value: cl3DDkShadow; Constant: 'cl3DDkShadow';
    Description: rs_cl3d_dk_shadow),
    (Value: cl3DLight; Constant: 'cl3DLight'; Description: rs_cl3d_light),
    (Value: clInfoText; Constant: 'clInfoText';
    Description: rs_cl_info_text),
    (Value: clInfoBk; Constant: 'clInfoBk'; Description: rs_cl_info_bk),

    (Value: clGradientActiveCaption; Constant: 'clGradientActiveCaption';
    Description: rs_gradient_active_caption),
    (Value: clGradientInactiveCaption; Constant: 'clGradientInactiveCaption';
    Description: rs_gradient_inactive_caption),
    (Value: clHotLight; Constant: 'clHotLight';
    Description: rs_hot_light),
    (Value: clMenuBar; Constant: 'clMenuBar';
    Description: rs_menu_bar),
    (Value: clMenuHighlight; Constant: 'clMenuHighlight';
    Description: rs_menu_highlight)
    );

type
  t_jv_size_rect = packed record
    Top: integer;
    Left: integer;
    Width: integer;
    Height: integer;
  end;

  t_jv_message = packed record
    Msg: integer;
    case integer of
      0: (
        WParam: integer;
        LParam: integer;
        Result: integer;
      );
      1: (
        WParamLo: word;
        WParamHi: word;
        LParamLo: word;
        LParamHi: word;
        ResultLo: word;
        ResultHi: word;
      );
      2: (
        Unused: array[0..3] of word;
        Handled: longbool;
      );
      3: (
        Pos: integer;
        ScrollCode: integer;
      );
      4: (
        TimerID: integer;
        TimerProc: TTimerProc;
      );
      5: (
        TopLevel: HWND;
        HitTestCode: word;
        MouseMsg: word;
      );
      6: (
        case integer of
          0:
          (
          Keys: integer;

          case integer of
            0:
            (
            Position: TSmallPoint;
            );
            1:
            (
            XPos: smallint;
            YPos: smallint;
            )
          );
          1:
          (
          WheelDelta: integer;
          );
      );
      7: (
        Active: word;
        Minimized: wordbool;
        ActiveWindow: HWND;
      );

      8: (
        ItemID: word;
        NotifyCode: word;
        Ctl: HWND;
      );
      9: (
        big_icon: longbool;
      );
      10: (
        Reserved: integer;
        case integer of
          0:
          (
          Child: TControl;
          );
          1:
          (
          Sender: TControl;
          );
          2:
          (
          HintInfo: PHintInfo;
          )
      );
      11: (
        Control: TControl;
        case integer of
          0:
          (
          Inserting: longbool;
          );
          1:
          (
          Index: integer;
          )
      );
      12: (
        WasActive: longbool;
        Pause: PInteger;
      );
      13: (
        CharCode: word;
        not_used: word;
        KeyData: integer;
      );
      14: (
        TextMax: integer;
        Text: pchar
      );
      15: (
        DC: HDC;
      );
      16: (
        FocusedWnd: HWND;
      );
      17: (
        NewSize: TSmallPoint;
      );
      18: (
        GroupIndex: integer;
        Button: TControl;
      );
  end;

  {$IFDEF UNITVERSIONING}
const
  unit_versioning: TUnitVersionInfo = (
    RCSfile: '$URL: https://jvcl.svn.sourceforge.net/svnroot/jvcl/tags/JVCL3_39/run/JvTypes.pas $';
    Revision: '$Revision: 12461 $';
    Date: '$Date: 2009-08-14 19:21:33 +0200 (ven., 14 aoΓ»t 2009) $';
    LogPath: 'JVCL\run'
  );
  {$ENDIF UNITVERSIONING}

implementation

constructor t_jv_persistent.Create(AOwner: TPersistent);
begin
  if AOwner is TComponent then
    inherited Create(AOwner as TComponent)
  else
    inherited Create(nil);
  SetSubComponent(True);

  FOwner := AOwner;
end;

type
  t_persistent_access_protected = class(TPersistent);

function t_jv_persistent.GetNamePath: string;
var
  S: string;
  l_owner: TPersistent;
begin
  Result := inherited GetNamePath;
  l_owner := GetOwner;
  if (l_owner <> nil) and ((csSubComponent in TComponent(l_owner).ComponentStyle) or
    (t_persistent_access_protected(l_owner).GetOwner <> nil)) then
  begin
    S := l_owner.GetNamePath;
    if S <> '' then
      Result := S + '.' + Result;
  end;
end;

function t_jv_persistent.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

function t_jv_persistent._get_owner: TPersistent;
begin
  Result := GetOwner;
end;

procedure t_jv_persistent_property.BeginUpdate;
begin
  if FUpdateCount = 0 then
    SetUpdateState(True);
  Inc(FUpdateCount);
end;

procedure t_jv_persistent_property.Changed;
begin
  if (FUpdateCount = 0) and Assigned(FOnChanged) then
    FOnChanged(Self);
end;

procedure t_jv_persistent_property.changed_property(const PropName: string);
begin
  if Assigned(f_on_changed_property) then
    f_on_changed_property(Self, PropName);
end;

procedure t_jv_persistent_property.Changing;
begin
  if (FUpdateCount = 0) and Assigned(FOnChanging) then
    FOnChanging(Self);
end;

procedure t_jv_persistent_property.changing_property(const PropName: string);
begin
  if Assigned(f_on_changing_property) then
    f_on_changing_property(Self, PropName);
end;

procedure t_jv_persistent_property.EndUpdate;
begin
  Dec(FUpdateCount);
  if FUpdateCount = 0 then
    SetUpdateState(False);
end;

procedure t_jv_persistent_property.SetUpdateState(aUpdating: boolean);
begin
  if aUpdating then
    Changing
  else
    Changed;
end;

{$IFDEF UNITVERSIONING}
initialization
  RegisterUnitVersion(HInstance, unit_versioning);

finalization
  UnregisterUnitVersion(HInstance);
{$ENDIF UNITVERSIONING}

end.
