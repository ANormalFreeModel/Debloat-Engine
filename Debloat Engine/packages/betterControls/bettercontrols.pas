unit betterControls;

{$mode delphi}

interface

{$ifdef windows}

uses
  windows,Classes, SysUtils, newRadioButton, newCheckBox, newButton, newListView,
  newEdit, newMainMenu, newForm, newListBox, newProgressBar, newMemo, newComboBox,
  newGroupBox, newSpeedButton, newTreeView, newHeaderControl, newScrollBar,
  newScrollBox, {$ifndef bc_skipsynedit}newSynEdit,{$endif}
  newPageControl, newtabcontrol, newStatusBar,
  newCheckListBox, newCheckGroup, newColorBox, newDirectoryEdit, NewHintwindow,
  newToggleBox, {$ifndef bc_skipvirtualstringtree}newvirtualstringtree,{$endif}
  Graphics, Themes, UxTheme, bettercontrolColorSet;
{$else}

uses  Graphics, Math, bettercontrolColorSet;
{$endif}

  {$ifdef windows}
type
  TButton=class(t_new_button);
  TCheckBox=class(t_new_check_box);
  TRadioButton=class(t_new_radio_button);
  TListView=class(t_new_list_view);
  TEdit=class(t_new_edit);
  TMainMenu=class(t_new_main_menu);
  TMenuItem=class(t_new_menu_item);
  TForm=class(t_new_form);
  TListBox=class(t_new_list_box);
  TProgressBar=class(t_new_progress_bar);
  TMemo=class(t_new_memo);
  TComboBox=class(t_new_combo_box);
  TGroupBox=class(t_new_group_box);
  TSpeedButton=class(t_new_speed_button);
  TTreeview=class(t_new_tree_view);
  THeaderControl=class(t_new_header_control);
  TScrollBar=class(t_new_scroll_bar);
  TScrollBox=class(t_new_scroll_box);
{$ifndef bc_skipsynedit}
  TSynEdit=class(t_new_syn_edit);
{$endif}
  TPageControl=class(t_new_page_control);
  TTabControl=class(t_new_tab_control);
  TStatusBar=class(t_new_status_bar);
  TCheckListbox=class(t_new_check_list_box);
  TCheckGroup=class(t_new_check_group);
  TColorBox=class(t_new_color_box);
  TDirectoryEdit=class(t_new_directory_edit);
  THintWindow=class(t_new_hintwindow);
  THintWindowClass =class of t_new_hintwindow;

  TToggleBox=class(t_new_toggle_box);
  {$ifndef bc_skipvirtualstringtree}
  TLazVirtualStringTree=class(t_new_laz_virtual_string_tree);
  {$endif}

  {$endif}

var
  global_custom_draw: boolean;
  current_color_set: t_better_control_color_set;

  clWindowtext: TColor = Graphics.clWindowText;
  clWindow: TColor = Graphics.clWindow;
  clHighlight: TColor = Graphics.clHighlight;
  clBtnFace: TColor = Graphics.clBtnFace;
  clBtnText: TColor = Graphics.clBtnText;

  ColorSet: t_better_control_color_set;
  cl_btn_border: TColor = Graphics.clBtnText;

  darkmodestring: string = '';

{$ifdef windows}

type
  t_allow_dark_mode_for_window = function(hwnd: HWND; state: DWORD): BOOL; stdcall;
  t_allow_dark_mode_for_app = function(state: integer): BOOL; stdcall;
  t_flush_menu_themes = procedure; stdcall;
  t_refresh_immersive_color_policy_state = procedure; stdcall;
  t_should_apps_use_dark_mode = function: BOOL; stdcall;

var
  refresh_immersive_color_policy_state: t_refresh_immersive_color_policy_state;
  allow_dark_mode_for_window: t_allow_dark_mode_for_window;
  allow_dark_mode_for_app: t_allow_dark_mode_for_app;
  flush_menu_themes: t_flush_menu_themes;
  _should_apps_use_dark_mode: t_should_apps_use_dark_mode;

  procedure register_dark_mode_hint_handler;
  procedure register_dark_mode_form_add_handler;
{$endif}

{$ifdef darwin}
  type BOOL=boolean;
{$endif}
function should_apps_use_dark_mode: BOOL;
function incColor(c: tcolor; amount: integer): tcolor;

implementation

{$ifdef windows}
uses forms, controls, Registry, Win32Proc{$ifndef skip_mainunit2}, mainunit2{$endif};

{$ifdef skip_mainunit2}
const strDebloatEngine='Debloat Engine';
{$endif}

var
  FHandle: THandle;
  FLoaded: Boolean;
  darkmodebuggy: boolean;
{$endif}

function inccolor(c: Tcolor; amount: integer): tcolor;
var
  R, G, B: byte;
begin
  RedGreenBlue(ColorToRGB(c), R, G, B);
  R := min(255, integer(R) + amount);
  G := min(255, integer(G) + amount);
  B := min(255, integer(B) + amount);
  Result := RGBToColor(R, G, B);
end;
{$ifdef windows}
procedure refresh_immersive_color_policy_state_stub; stdcall;
begin
end;

function allow_dark_mode_for_window_stub(hwnd: HWND; state: DWORD): BOOL; stdcall;
begin
  exit(false);
end;

function allow_dark_mode_for_app_stub(state: integer): BOOL; stdcall;
begin
  exit(false);
end;

var uses_dark_mode: (dm_unknown, dm_yes, dmNo)=dm_unknown;

{$endif}

function should_apps_use_dark_mode: BOOL; stdcall;
  {$ifdef windows}
var reg: tregistry;
  {$endif}
begin
  {$IFDEF FORCEDDARKMODE}
  uses_dark_mode:=dm_yes;
  exit(true);
  {$ENDIF}
  {$ifdef windows}
  if darkmodebuggy then exit(false);

  if uses_dark_mode=dm_unknown then
  begin

    reg:=TRegistry.Create;
    reg.RootKey:=HKEY_CURRENT_USER;
    if reg.OpenKey('Software\Microsoft\Windows\CurrentVersion\Themes\Personalize',false) then
    begin
      if reg.ValueExists('AppsUseLightTheme') then
      begin
        if reg.ReadInteger('AppsUseLightTheme')=0 then
          uses_dark_mode:=dm_yes
        else
          uses_dark_mode:=dmNo;
      end;

      if uses_dark_mode=dm_unknown then
      begin
        if reg.ValueExists('SystemUsesLightTheme') then
        begin
          if reg.ReadInteger('SystemUsesLightTheme')=0 then
            uses_dark_mode:=dm_yes
          else
            uses_dark_mode:=dmNo;
        end;
      end;
    end;

    reg.free;

    if uses_dark_mode=dm_unknown then
    begin
      uses_dark_mode:=dmNo;
      if assigned(_should_apps_use_dark_mode) then
      begin
        if _should_apps_use_dark_mode() then
          uses_dark_mode:=dm_yes;
      end;
    end;
  end;

  exit(uses_dark_mode=dm_yes);
  {$else}
  exit(False);
  {$endif}
end;

{$ifdef windows}

type
  tbc_form_event_handler=class
  private
    procedure show_hint_event(var HintStr: string; var CanShow: Boolean; var HintInfo: THintInfo);
    procedure form_added_event(Sender: TObject; Form: TCustomForm);
  end;

procedure tbc_form_event_handler.show_hint_event(var HintStr: string; var CanShow: Boolean; var HintInfo: THintInfo);
begin
  if should_apps_use_dark_mode then
    HintInfo.HintColor:=ColorSet.TextBackground;
end;

procedure tbc_form_event_handler.form_added_event(Sender: TObject; Form: TCustomForm);
begin

end;

procedure register_dark_mode_hint_handler;
var hh: tbc_form_event_handler;
begin
  hh:=tbc_form_event_handler.Create;
  application.AddOnShowHintHandler(hh.show_hint_event);
end;

procedure register_dark_mode_form_add_handler;
var hh: tbc_form_event_handler;
begin
  hh:=tbc_form_event_handler.Create;
  screen.AddHandlerFormAdded(hh.form_added_event);
end;

var
  c: TColorRef;
  theme: THandle;
  i: integer;
  reg: TRegistry;

{$endif}

initialization

  ColorSet.FontColor := clWindowtext;
  colorset.TextBackground := clWindow;

  {$ifdef windows}
  darkmodebuggy:=true;
  try
    current_color_set:=ColorSet;

    refresh_immersive_color_policy_state:=@refresh_immersive_color_policy_state_stub;
    allow_dark_mode_for_window:=@allow_dark_mode_for_window_stub;
    allow_dark_mode_for_app:=@allow_dark_mode_for_app_stub;
    flush_menu_themes:=@refresh_immersive_color_policy_state_stub;

    for i:=1 to Paramcount do
      if uppercase(ParamStr(i))='NOTDARK' then exit;

    reg:=tregistry.create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\'+strDebloatEngine,false) then
      begin
        if reg.ValueExists('Disable DarkMode Support') and
           reg.ReadBool('Disable DarkMode Support') then exit;
      end;
    finally
      reg.free;
    end;

    if WindowsVersion>=wv10 then
    begin
      FHandle := LoadLibrary('uxtheme.dll');
      if FHandle<>0 then
      begin
        @refresh_immersive_color_policy_state := GetProcAddress(FHandle, MakeIntResource(104));
        @allow_dark_mode_for_window := GetProcAddress(FHandle, MakeIntResource(133));
        @allow_dark_mode_for_app := GetProcAddress(FHandle, MakeIntResource(135));
        @flush_menu_themes := GetProcAddress(FHandle, MakeIntResource(136));
        @_should_apps_use_dark_mode := GetProcAddress(FHandle, MakeIntResource(132));
      end;

      if not assigned(refresh_immersive_color_policy_state) then refresh_immersive_color_policy_state:=@refresh_immersive_color_policy_state_stub;
      if not assigned(allow_dark_mode_for_window) then allow_dark_mode_for_window:=@allow_dark_mode_for_window_stub;
      if not assigned(allow_dark_mode_for_app) then allow_dark_mode_for_app:=@allow_dark_mode_for_app_stub;
      if not assigned(flush_menu_themes) then flush_menu_themes:=@refresh_immersive_color_policy_state_stub;

      allow_dark_mode_for_app({$IFDEF FORCEDDARKMODE}2{$ELSE}1{$ENDIF});

      flush_menu_themes;
      refresh_immersive_color_policy_state;

      darkmodebuggy:=false;

      theme:=OpenThemeData(0,'ItemsView');
      if theme<>0 then
      begin
        GetThemeColor(theme, 0,0,TMT_TEXTCOLOR,ColorSet.FontColor);
        GetThemeColor(theme, 0,0,TMT_FILLCOLOR,ColorSet.TextBackground);
        colorset.inactive_font_color:=ColorSet.FontColor xor $aaaaaa;
        ColorSet.button_border_color:=deccolor(ColorSet.FontColor,10);

        clwindowText:=ColorSet.FontColor;

        CloseThemeData(theme);

        if should_apps_use_dark_mode() then
        begin
          ColorSet.checkbox_fill_color:=$e8e8e8;
          ColorSet.inactive_checkbox_fill_color:=$999999;
          clBtnFace:=inccolor(ColorSet.TextBackground,8);
          clBtnText:=ColorSet.FontColor;

          cl_btn_border:=$9b9b9b;

          clWindow:=colorset.TextBackground;

          ColorSet.checkbox_check_mark_color:=InvertColor(ColorSet.checkbox_fill_color);
          ColorSet.inactive_checkbox_check_mark_color:=InvertColor(ColorSet.checkbox_check_mark_color);

          darkmodestring:=' dark';
        end;
      end;
    end;

  except

  end;
  {$endif}
end.
