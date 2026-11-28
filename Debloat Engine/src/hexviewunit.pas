
unit hexviewunit;

{$mode delphi}

interface

uses
  {$IFNDEF STANDALONEHV}
  {$ifdef darwin}
  macport, macportdefines,
  {$endif}
  {$ifdef windows}
  windows, commctrl,
  {$endif}
  {$ENDIF}
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, ComCtrls, Graphics,
  lmessages, Menus, Math,
  Clipbrd, Dialogs, changelist, maps, contnrs,
  strutils, lazutf8, lazutf16, lcltype, LCLIntf
  {$ifdef USELAZFREETYPE}
  ,cefreetype,FPCanvas, EasyLazFreeType, LazFreeTypeFontCollection, LazFreeTypeIntfDrawer,
  LazFreeTypeFPImageDrawer, IntfGraphics, fpimage, graphtype
  {$endif}

  {$IFNDEF STANDALONEHV}
  , byteinterpreter, debuggertypedefinitions, DebugHelper, commonTypeDefs, symbolhandler,
  symbolhandlerstructs, cefuncproc, NewKernelHandler, CustomTypeHandler
  {$ENDIF}, bettercontrols;

type
  t_display_type = (dt_byte, dt_byte_dec, dt_word, dt_word_dec, dtDword,
    dt_dword_dec, dt_qword, dt_qword_dec, dtSingle, dtDouble, dt_custom);
  t_char_encoding = (ce_ascii, ce_codepage, ceUtf8, ceUtf16);

  t_hex_view_colors_state = (hcs_undefined = -1, hcs_normal = 0, hcs_static = 1,
    hcs_highlighted = 2, hcs_editing = 3, hcs_secondary_editing = 4, hcs_breakpoint = 5, hcs_different = 6);
  t_hex_view_colors = array [hcs_normal..hcs_different] of record
    backgroundcolor: TColor;
    fontcolor: TColor;
    end;

const
  display_type_byte_size_const_array: array [dt_byte..dtDouble] of
    integer = (1, 1, 2, 2, 4, 4, 8, 8, 4, 8);

type
  t_byte_select_event = procedure(Sender: TObject; address: ptruint; address2: ptruint) of object;
  t_address_change_event = procedure(Sender: TObject; address: ptruint) of object;
  t_hex_view_text_render_event = procedure(Sender: TObject; address: ptruint;
    var Text: string) of object;

  t_hex_region = (hr_invalid, hr_byte, hr_char);

  TPageinfo = record
    baseaddress: ptruint;
    readable: boolean;
    in_module: boolean;
    Data: array [0..4095] of byte;
  end;

  PPageinfo = ^TPageInfo;

  t_hex_view = class(TCustomPanel)
  private
    memory_map: TMap;

    verticalscrollbar: TScrollbar;
    mb_canvas: TPaintbox;
    offscreen_bitmap: TBitmap;
    fAddress: ptrUint;

    textheight: integer;
    addresswidthdefault: integer;
    charsize, bytesize, byte_size_without_char: integer;

    memoryInfo: string;
    memory_info_allocationbasepos: integer;
    memory_info_allocationbaseend: integer;
    memoryinfo_baseaddresspos: integer;
    memoryinfo_baseaddressend: integer;

    addresswidth: integer;
    usablewidth: integer;
    bytesPerLine: integer;
    fbytes_per_seperator: integer;
    flocked_row_size: integer;

    totallines: integer;
    charstart: integer;
    bytestart: integer;

    editing: boolean;

    is_selecting, fhas_selection: boolean;
    selected, selected2: ptrUint;

    isEditing: boolean;
    editing_cursor_pos: integer;
    editing_type: t_hex_region;
    selectionType: t_hex_region;
    fDisplayType: t_display_type;
    f_custom_type: t_custom_type;
    f_char_encoding: t_char_encoding;

    lastupdate: dword;
    changelist: TChangelist;

    f_locked_to: t_hex_view;
    f_locked_to_base_address: ptruint;

    f_show_diff_hv: t_hex_view;

    backlist: TStack;

    f_on_byte_select: t_byte_select_event;
    f_on_address_change: t_address_change_event;

    f_on_character_render: t_hex_view_text_render_event;
    f_on_value_render: t_hex_view_text_render_event;

    last_address: ptruint;
    lastselection1, lastselection2: ptruint;

    scrolltimer: TTimer;

    f_hex_font: Tfont;
    fspace_between_lines: integer;

    f_use_relative_base: boolean;
    f_relative_base: ptruint;

    used_relative_base: boolean;

    {$ifdef USELAZFREETYPE}
    FTFont: TFreeTypeFont;
    IntfImage: TLazIntfImage;
    drawer: TIntfFreeTypeDrawer;
    {$endif}

    f_cr3: qword;

    procedure set_hex_font(f: TFont);

    procedure load_memory_region;
    function GetPageInfo(a: ptruint): PPageInfo;

    procedure update_memory_info;
    procedure on_lost_focus(Sender: TObject);
    procedure mb_paint(Sender: TObject);
    procedure hexview_resize(Sender: TObject);
    procedure setAddress(a: ptrUint);
    procedure render;
    procedure setByte(a: ptrUint; Value: byte);

    function get_utf8_char_byte_length(a: ptruint): integer;
    function get_utf16_char_byte_length(a: ptruint): integer;

    function getByte(a: ptrUint; var unreadable: boolean): byte; overload;
    function getByte(a: ptrUint): string; overload;
    function getWord(a: ptrUint): string;
    function get_d_word(a: ptrUint): string;
    function get_dword_value(a: ptruint; out unreadable: boolean): dword;
    function get_q_word_value(a: ptruint; out unreadable: boolean): qword;
    function get_q_word(a: ptrUint): string;
    function get_byte_dec(a: ptrUint; full: boolean = False): string;
    function get_word_dec(a: ptrUint; full: boolean = False): string;
    function get_d_word_dec(a: ptrUint; full: boolean = False): string;
    function get_q_word_dec(a: ptrUint; full: boolean = False): string;
    function getSingle(a: ptrUint; full: boolean = False): string;
    function getDouble(a: ptrUint; full: boolean = False): string;
    function get_custom_type_value(a: ptruint; full: boolean = False): string;
    function getChar(a: ptrUint; out charlength: integer): string;
    function in_module(a: ptrUint): boolean;
    procedure mouse_scroll(Sender: TObject; Shift: TShiftState; WheelDelta: integer;
      MousePos: TPoint; var Handled: boolean);
    procedure ScrollBarScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: integer);
    procedure mb_canvas_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure mb_canvas_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure mb_canvas_mouse_up(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure mb_canvas_double_click(Sender: TObject);
    function get_address_from_position(x, y: integer; var region: t_hex_region): ptrUint;
    procedure refocus_if_needed;
    procedure makeVisible(visible_address: ptruint);
    procedure handle_edit_key_press(wkey: tutf8char);
    procedure setDisplayType(newdt: t_display_type);
    procedure set_char_encoding(newce: t_char_encoding);

    function calculate_gradient_color(Percentage: single; MaxColor, MinColor: TColor): TColor;
    procedure set_bytes_per_seperator(b: integer);
    function gethasSelection: boolean;

    function getSelectionStart: ptruint;
    function get_selection_stop: ptruint;

    procedure setSelectionStart(a: ptruint);
    procedure set_selection_stop(a: ptruint);
    procedure updateScroller(speed: integer);

    procedure lineUp(Sender: TObject);
    procedure lineDown(Sender: TObject);

    function display_type_byte_size(dt: t_display_type): integer; inline;
    procedure set_cr3(pa: QWORD);

    function ReadProcessMemory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer;
      nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL;
    function WriteProcessMemory(hProcess: THandle; const lpBaseAddress: Pointer;
      lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL;
    function VirtualQueryEx(hProcess: THandle; lpAddress: Pointer;
      var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD;

    function get_region_base(address: ptruint): ptruint;
  protected
    procedure KeyDown(var Key: word; Shift: TShiftState); override;
    procedure UTF8KeyPress(var UTF8Key: TUTF8Char); override;
  public
    colors: t_hex_view_colors;
    fseperator_color: tcolor;
    fcursorcolor: tcolor;
    ftoplinecolor: tcolor;
    ffade_color: tcolor;

    fadetimer: integer;
    statusbar: TStatusbar;
    lastrendertime: qword;
    procedure lock_rowsize(size: integer = 0);
    procedure set_locked_rowsize(s: integer);
    procedure unlock_rowsize;
    procedure CopySelectionToClipboard;
    procedure get_selection_range(var start: ptruint; var stop: ptruint);
    procedure PasteFromClipboard;

    {$warn 3057 off}
    procedure update;
    procedure change_selected;
    procedure add_selected_address_to_cheat_table;
    function get_address_from_current_mouse_position(var region: t_hex_region): ptrUint;

    procedure show_difference(hv: t_hex_view);
    procedure end_difference_view;

    procedure Lock(hv: t_hex_view);
    procedure Unlock;
    function isLocked: boolean;
    function is_showing_difference: boolean;
    function has_back_list: boolean;
    procedure Back;
    function CanFollow: boolean;
    procedure Follow;

    procedure add_to_back_list(address: pointer);

    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    property history: TStack read backlist;
  published
    property Address: ptrUint read fAddress write setAddress;
    property top_address: ptrUint read fAddress write setAddress;
    property HasSelection: boolean read gethasSelection;
    property SelectionStart: ptruint read getSelectionStart write setSelectionStart;
    property SelectionStop: ptruint read get_selection_stop write set_selection_stop;
    property Osb: TBitmap read offscreen_bitmap;
    property DisplayType: t_display_type read fDisplayType write setDisplayType;
    property CustomType: t_custom_type read f_custom_type write f_custom_type;
    property CharEncoding: t_char_encoding read f_char_encoding write set_char_encoding;
    property bytes_per_seperator: integer read fbytes_per_seperator write set_bytes_per_seperator;
    property on_byte_select: t_byte_select_event read f_on_byte_select write f_on_byte_select;
    property on_address_change: t_address_change_event
      read f_on_address_change write f_on_address_change;
    property on_character_render: t_hex_view_text_render_event
      read f_on_character_render write f_on_character_render;
    property on_value_render: t_hex_view_text_render_event
      read f_on_value_render write f_on_value_render;

    property paint_box: TPaintbox read mb_canvas;
    property os_bitmap: TBitmap read offscreen_bitmap;
    property hex_font: TFont read f_hex_font write set_hex_font;
    property locked_row_size: integer read flocked_row_size write set_locked_rowsize;
    property space_between_lines: integer read fspace_between_lines write fspace_between_lines;
    property use_relative_base: boolean read f_use_relative_base write f_use_relative_base;
    property relative_base: ptruint read f_relative_base write f_relative_base;

    property seperator_color: tcolor read fseperator_color write fseperator_color;
    property cursorcolor: tcolor read fcursorcolor write fcursorcolor;
    property toplinecolor: tcolor read ftoplinecolor write ftoplinecolor;
    property fade_color: tcolor read ffade_color write ffade_color;

    property normal_font_color: TColor read colors[hcs_normal].fontcolor
      write colors[hcs_normal].fontcolor;
    property normal_background_color: TColor read colors[hcs_normal].backgroundcolor
      write colors[hcs_normal].backgroundcolor;
    property static_font_color: TColor read colors[hcs_static].fontcolor
      write colors[hcs_static].fontcolor;
    property static_background_color: TColor read colors[hcs_static].backgroundcolor
      write colors[hcs_static].backgroundcolor;
    property highlighted_font_color: TColor read colors[hcs_highlighted].fontcolor
      write colors[hcs_highlighted].fontcolor;
    property highlighted_background_color: TColor
      read colors[hcs_highlighted].backgroundcolor write colors[hcs_highlighted].backgroundcolor;
    property editing_font_color: TColor read colors[hcs_editing].fontcolor
      write colors[hcs_editing].fontcolor;
    property editing_background_color: TColor
      read colors[hcs_editing].backgroundcolor write colors[hcs_editing].backgroundcolor;
    property secondaryediting_font_color: TColor
      read colors[hcs_secondary_editing].fontcolor write colors[hcs_secondary_editing].fontcolor;
    property secondaryediting_background_color: TColor
      read colors[hcs_secondary_editing].backgroundcolor
      write colors[hcs_secondary_editing].backgroundcolor;
    property breakpoint_font_color: TColor read colors[hcs_breakpoint].fontcolor
      write colors[hcs_breakpoint].fontcolor;
    property breakpoint_background_color: TColor
      read colors[hcs_breakpoint].backgroundcolor write colors[hcs_breakpoint].backgroundcolor;
    property different_font_color: TColor read colors[hcs_different].fontcolor
      write colors[hcs_different].fontcolor;
    property different_background_color: TColor
      read colors[hcs_different].backgroundcolor write colors[hcs_different].backgroundcolor;
    property CR3: QWORD read f_cr3 write set_cr3;
  end;

implementation

{$IFNDEF STANDALONEHV}
uses formsettingsunit, Valuechange, MainUnit, ProcessHandlerUnit, parsers,
  StructuresFrm2, MemoryBrowserFormUnit, BreakpointTypeDef, globals, DBK32functions;
{$ENDIF}

resourcestring
  rs_big_fucking_error = 'Big fucking error';
  rs_invalid_bytes_per_seperator_value = 'Invalid BytesPerSeperator value:%s';
  rs_this_looks_like_an_array_of_byte_do_you_want_to_input_it_as_a_hex =
    'This looks like an ' + 'array of byte. Do you want to input it as a hexadecimal string?';
  rs_this_looks_like_a_normal_string_do_you_want_to_input_it_as_a_str =
    'This looks like a ' + 'normal string. Do you want to input it as a string ?';
  rs_protect = 'Protect';
  rs_no_access = 'No Access';
  rs_read_only = 'Read Only';
  rs_read_write = 'Read/Write';
  rs_write_copy = 'Write Copy';
  rs_execute = 'Execute';
  rs_execute_read_only = 'Execute/Read only';
  rs_execute_read_write = 'Execute/Read/Write';
  rs_execute_write_copy = 'Execute/Write Copy';
  rs_guarded = 'Guarded';
  rs_not_cached = 'Not Cached';
  rs_write_combine = 'Write Combine';
  rs_base = 'Base';
  rsSize = 'Size';
  rs_physical_address = 'Physical Address';
  rs_module = 'Module';
  rs_address = 'address';
  rs_bytes = 'bytes';

{$IFDEF STANDALONEHV}
  var
    processhandle: thandle=0;
    processhandler:record
      pointersize: integer;
    end=(pointersize: 8);

procedure movememory(destination, source: pointer; size: integer);
begin
  system.Move(source^, destination^, size);
end;

procedure copymemory(destination, source: pointer; size: integer);
begin
  movememory(destination,source,size);
end;

  function ReadProcessMemory(h: thandle; a: pointer; b: pointer; s: integer; var br: ptruint):boolean;
  begin
    result:=true;
    br:=s;
  end;

  function WriteProcessMemory(h: thandle; a: pointer; b: pointer; s: integer; var bw: ptruint):boolean;
  begin
    result:=true;
    bw:=s;
  end;

  function MinX(a, b: ptrUint): ptrUint;inline;
  begin
    if a < b then
      Result := a
    else
      Result := b;
  end;

  function MaxX(a, b: ptrUint): ptrUint;inline;
  begin
    if a > b then
      Result := a
    else
      Result := b;
  end;

  function InRangeX(const AValue, AMin, AMax: ptrUint): Boolean;inline;
  begin
    Result:=(AValue>=AMin) and (AValue<=AMax);
  end;
{$ENDIF}

function t_hex_view.gethasSelection: boolean;
begin
  Result := fhas_selection or isEditing;
end;

function t_hex_view.isLocked: boolean;
begin
  Result := f_locked_to <> nil;
end;

function t_hex_view.is_showing_difference: boolean;
begin
  Result := f_show_diff_hv <> nil;
end;

procedure t_hex_view.Lock(hv: t_hex_view);
begin
  unlock;
  f_locked_to := hv;
  hv.f_locked_to := self;

  f_locked_to_base_address := fAddress;
  hv.f_locked_to_base_address := hv.fAddress;
end;

procedure t_hex_view.Unlock;
begin
  if f_locked_to <> nil then
    f_locked_to.f_locked_to := nil;

  f_locked_to := nil;
end;

procedure t_hex_view.end_difference_view;
begin
  unlock;

  if f_show_diff_hv <> nil then
  begin
    f_show_diff_hv.f_show_diff_hv := nil;
    f_show_diff_hv.update;

    f_show_diff_hv := nil;
  end;
  update;
end;

procedure t_hex_view.show_difference(hv: t_hex_view);
begin
  end_difference_view;

  if hv = self then raise Exception.Create(rs_big_fucking_error);

  lock(hv);

  f_show_diff_hv := hv;
  hv.f_show_diff_hv := self;

  update;
  hv.update;
end;

procedure t_hex_view.set_bytes_per_seperator(b: integer);
begin
  if not (b in [2, 4, 8]) then
    raise Exception.Create(Format(rs_invalid_bytes_per_seperator_value, [IntToStr(b)]));

  fbytes_per_seperator := b;
  update;
end;

procedure t_hex_view.lock_rowsize(size: integer = 0);
begin
  if size = 0 then
    locked_row_size := bytesPerLine
  else
    locked_row_size := size;
end;

procedure t_hex_view.set_locked_rowsize(s: integer);
begin
  flocked_row_size := s;
  hexview_resize(self);
  update;
end;

procedure t_hex_view.unlock_rowsize;
begin
  flocked_row_size := 0;
  hexview_resize(self);
  update;
end;

function t_hex_view.calculate_gradient_color(Percentage: single;
  MaxColor, MinColor: TColor): TColor;
var
  newred, newgreen, newblue: dword;
  c1, c2: TColor;
begin
  c2 := ColorToRGB(MaxColor);
  c1 := ColorToRGB(MinColor);

  newred := trunc((Graphics.Red(c1) * (1 - (percentage / 100)) + Graphics.Red(c2) * (percentage / 100)));
  newgreen := trunc((Graphics.Green(c1) * (1 - (percentage / 100)) + Graphics.Green(c2) * (percentage / 100)));
  newblue := trunc((Graphics.blue(c1) * (1 - (percentage / 100)) + Graphics.Blue(c2) * (percentage / 100)));

  Result := RGBToColor(newred, newGreen, newBlue);
end;

procedure t_hex_view.set_char_encoding(newce: t_char_encoding);
begin
  f_char_encoding := newce;
  changelist.Clear;
  update;
end;

function t_hex_view.display_type_byte_size(dt: t_display_type): integer; inline;
begin
  if dt <= dtdouble then
    exit(display_type_byte_size_const_array[dt])
  else
    exit(f_custom_type.bytesize);
end;

procedure t_hex_view.setDisplayType(newdt: t_display_type);
begin
  fDisplayType := newdt;

  if newdt = dt_byte_dec then
  begin
    {$ifdef USELAZFREETYPE}
    if (FTFont<>nil) then
    begin
      byteSize:=ceil(FTFont.TextWidth('XXX X'));
      byte_size_without_char:=ceil(FTFont.TextWidth('XXX '));
    end
    else
    {$endif}
    begin
      byteSize := offscreen_bitmap.Canvas.TextWidth('XXX X');
      byte_size_without_char := offscreen_bitmap.Canvas.TextWidth('XXX ');
    end;
  end
  else
  begin
    {$ifdef USELAZFREETYPE}
    if (FTFont<>nil) then
    begin
      byteSize:=ceil(FTFont.TextWidth('XX X'));
      byte_size_without_char:=ceil(FTFont.TextWidth('XX '));
    end
    else
    {$endif}
    begin
      byteSize := offscreen_bitmap.Canvas.TextWidth('XX X');
      byte_size_without_char := offscreen_bitmap.Canvas.TextWidth('XX ');
    end;
  end;

  if fDisplayType <> dt_byte then
  begin
    is_selecting := False;
    fhas_selection := False;
    isEditing := False;
  end;

  changelist.Clear;

  if f_show_diff_hv <> nil then
  begin
    f_show_diff_hv.fDisplayType := newdt;
    if fDisplayType <> dt_byte then
    begin
      f_show_diff_hv.is_selecting := False;
      f_show_diff_hv.fhas_selection := False;
      f_show_diff_hv.isEditing := False;
    end;

    f_show_diff_hv.changelist.Clear;
    f_show_diff_hv.update;
  end;

  update;
  hexview_resize(self);
end;

procedure t_hex_view.handle_edit_key_press(wkey: TUTF8Char);
{$IFNDEF STANDALONEHV}
var
  b: byte;
  w: widestring;
  unreadable: boolean;
  bw: ptrUint;
  x: byte;

  s1, s2, s: string;

  vtype: t_variable_type;
  hex: boolean;

  key: char;
{$ENDIF}
begin
  {$IFNDEF STANDALONEHV}
  if not isediting then exit;

  b := getByte(selected, unreadable);
  if unreadable then
  begin
    if use_file_as_memory then
    begin
      x := 0;
      writeprocessmemory(processhandle, pointer(selected), @x, 1, bw);

      load_memory_region;

      b := getByte(selected, unreadable);

      if unreadable then exit;
    end
    else
      exit;
  end;

  key := wkey[1];

  if (editing_type = hr_byte) then
  begin
    if (not (key in ['a'..'f', 'A'..'F', '0'..'9', #7, #8, '.', ','])) then exit;

    case fDisplayType of
      dt_byte: s := getByte(selected);
      dt_byte_dec: s := get_byte_dec(selected, True);
      dt_word: s := getWord(selected);
      dt_word_dec: s := get_word_dec(selected, True);
      dtDword: s := get_d_word(selected);
      dt_dword_dec: s := get_d_word_dec(selected, True);
      dt_qword: s := get_q_word(selected);
      dt_qword_dec: s := get_q_word_dec(selected, True);
      dtSingle: s := getSingle(selected, True);
      dtDouble: s := getDouble(selected, True);
      dt_custom: s := get_custom_type_value(selected, True);
    end;

    if (key in [#7, #8]) then
    begin
      if (fDisplayType in [dt_byte_dec, dt_word_dec, dt_dword_dec, dt_qword_dec,
        dtSingle, dtDouble, dt_custom]) then
      begin
        if key = #7 then
        begin
          if (length(s) >= editing_cursor_pos + 1) and (s[editing_cursor_pos + 1] = ',') or
            (s[editing_cursor_pos + 1] = '.') then
            s := copy(s, 1, editing_cursor_pos + 1) + copy(s, editing_cursor_pos + 3, length(s))
          else
            s := copy(s, 1, editing_cursor_pos) + copy(s, editing_cursor_pos + 2, length(s));

        end
        else
        begin
          if (length(s) >= editing_cursor_pos) and (s[editing_cursor_pos] = ',') or
            (s[editing_cursor_pos] = '.') then
            s := copy(s, 1, editing_cursor_pos) + copy(s, editing_cursor_pos + 2, length(s))
          else
            s := copy(s, 1, editing_cursor_pos - 1) + copy(s, editing_cursor_pos + 1, length(s));
        end;
      end
      else
        exit;
    end
    else
    begin

      if (key in [',', '.']) then
      begin
        if not (fDisplayType in [dtSingle, dtDouble, dt_custom]) then exit;
        s := copy(s, 1, editing_cursor_pos);
      end
      else
      begin
        s1 := copy(s, 1, editing_cursor_pos);
        if (length(s) >= editing_cursor_pos + 1) and (s[editing_cursor_pos + 1] = ',') or
          (s[editing_cursor_pos + 1] = '.') then
          s2 := copy(s, editing_cursor_pos + 1, length(s))
        else
          s2 := copy(s, editing_cursor_pos + 2, length(s));
        s := s1 + key + s2;
      end;

    end;

    hex := True;

    case fDisplayType of
      dt_byte: vtype := vt_byte;
      dt_byte_dec:
      begin
        vtype := vt_byte;
        hex := False;
      end;

      dt_word: vtype := vt_word;
      dt_word_dec:
      begin
        vtype := vt_word;
        hex := False;
      end;

      dtDWord: vtype := vt_dword;
      dt_dword_dec:
      begin
        vtype := vt_dword;
        hex := False;
      end;

      dt_qword: vtype := vtQword;
      dt_qword_dec:
      begin
        vtype := vtQword;
        hex := False;
      end;

      dtSingle:
      begin
        vtype := vt_single;
        hex := False;
      end;

      dtDouble:
      begin
        vtype := vt_double;
        hex := False;
      end;

      dt_custom:
      begin
        vtype := vt_custom;
        hex := False;
      end;
    end;

    try
      parse_string_and_write_to_address(s, selected, vtype, hex, f_custom_type);
      case key of
        #8: if editing_cursor_pos > 0 then Dec(editing_cursor_pos);
        #7: ;
        else
          Inc(editing_cursor_pos);
      end;

    except
    end;

    if editing_cursor_pos >= length(s) then
    begin

      if not (fDisplayType in [dt_byte_dec, dt_word_dec, dt_dword_dec,
        dt_qword_dec, dtSingle, dtDouble, dt_custom]) then
      begin
        selected := selected + display_type_byte_size(fDisplayType);
        editing_cursor_pos := 0;
      end;
    end;
  end else
  begin
    if CharEncoding = ce_ascii then
    begin
      WriteProcessMemory(processhandle, pointer(selected), @wkey[1], 1, bw);
      Inc(Selected);
    end
    else
    if CharEncoding = ce_codepage then
    begin
      s := UTF8ToWinCP(wkey);

      WriteProcessMemory(processhandle, pointer(selected), @s[1], length(s), bw);
      Inc(Selected);
    end
    else
    if CharEncoding = ceutf8 then
    begin

      b := Length(wkey);
      WriteProcessMemory(processhandle, pointer(selected), @wkey[1], b, bw);
      selected := selected + b;
    end
    else
    if charencoding = ceUtf16 then
    begin
      w := UTF8ToUTF16(wkey);

      WriteProcessMemory(processhandle, pointer(selected), @w[1], length(w) * 2, bw);
      selected := selected + 2;
    end;
  end;

  update;
  {$ENDIF}
end;

procedure t_hex_view.makeVisible(visible_address: ptruint);
var
  last_address: ptrUint;
  beforeoffset: ptrint;
  afterOffset: ptrint;
  column: integer;
  rows: integer;
begin

  last_address := fAddress + bytesperline * (totallines - 2);
  if not InRangeX(visible_address, faddress, last_address) then
  begin

    if visible_address < faddress then
    begin

      rows := 1 + ((faddress - visible_address) div bytesperline);
      address := (address - bytesperline * rows);
    end
    else
    begin

      rows := 1 + ((visible_address - last_address) div bytesperline);
      address := (address + bytesperline * rows);
    end;
  end;

end;

procedure t_hex_view.refocus_if_needed;
begin
  if isEditing then
  begin

    makeVisible(selected);
    update;
  end;
end;

function t_hex_view.get_address_from_current_mouse_position(var region: t_hex_region): ptrUint;
var
  p: tpoint;
begin
  p := screentoclient(mouse.cursorpos);

  Result := get_address_from_position(p.x, p.y, region);
end;

function t_hex_view.get_address_from_position(x, y: integer; var region: t_hex_region): ptrUint;
var
  row: integer;
  column: integer;
  byteclickpos: integer;
begin
  region := hr_invalid;
  Result := 0;

  if y > 2 + textheight * 2 then
  begin
    row := (y - (2 + textheight * 2)) div (textheight + fspace_between_lines);

    if InRange(x, bytestart, bytestart + bytesperline * byte_size_without_char - charsize) then
    begin

      column := (x - bytestart) div byte_size_without_char;

      byteclickpos := x - (bytestart + column * byte_size_without_char);
      if byteclickpos > (2.5 * charsize) then
      begin
        Result := get_address_from_position(x + charsize, y, region);
        exit;
      end;

      region := hr_byte;

      Result := fAddress + bytesperline * row + column - (column mod display_type_byte_size(fDisplayType));
    end
    else
    if InRange(x, charstart, charstart + bytesperline * charsize) then
    begin

      column := (x - charstart) div charsize;

      region := hr_char;
      Result := fAddress + bytesperline * row + column;

      if CharEncoding = ceUtf16 then
        Result := Result - (Result mod 2);

    end;
  end;

end;

procedure t_hex_view.UTF8KeyPress(var UTF8Key: TUTF8Char);
begin
  inherited UTF8KeyPress(UTF8Key);

  handle_edit_key_press(UTF8Key);
end;

procedure t_hex_view.KeyDown(var Key: word; Shift: TShiftState);
var
  b: byte;
  x: ptrUint;

  start, stop: ptruint;

  gotoaddress: qword;
begin

  if (shift = []) or (shift = [ssshift]) or (shift = [ssCtrl]) then
  begin
    case key of
      VK_DELETE:
      begin
        if shift = [] then
        begin
          if isediting and (fDisplayType in [dt_byte_dec, dt_word_dec,
            dt_dword_dec, dt_qword_dec, dtSingle, dtDouble, dt_custom]) then
            handle_edit_key_press(chr(7));

          key := 0;

          exit;
        end;
      end;

      VK_BACK:
      begin
        if isediting then
        begin
          if fDisplayType in [dt_byte_dec, dt_word_dec, dt_dword_dec, dt_qword_dec,
            dtSingle, dtDouble, dt_custom] then
          begin

            handle_edit_key_press(chr(8));
            key := 0;
            exit;
          end;
        end
        else
        begin
          if shift = [] then
          begin
            key := 0;
            back;
          end;
        end;
      end;

      VK_SPACE:
      begin
        if shift = [] then
        begin
          key := 0;
          follow;
        end;
      end;

      VK_ESCAPE:
      begin
        isEditing := False;
        update;
      end;

      vk_up:
      begin
        if (shift = [ssCtrl]) then
        begin
          x := get_region_base(address);
          if x <> 0 then
          begin
            address := x;
            selected := address;
            isEditing := False;
          end;
        end
        else
        if (shift = [ssShift]) then
        begin
          selected2 := selected2 - bytesPerLine;
          fhas_selection := True;
          isEditing := False;
          makeVisible(selected2);
        end
        else
        begin

          if isEditing then
          begin
            Dec(selected, bytesPerLine);
            selected2 := selected + 1;
          end
          else
            address := address - bytesPerLine;
        end;

        update;
      end;

      vk_down:
      begin
        if (shift = [ssShift]) then
        begin
          selected2 := selected2 + bytesPerLine;
          fhas_selection := True;
          isEditing := False;
          makeVisible(selected2);
        end
        else
        if isEditing then
        begin
          Inc(selected, bytesPerLine);
          selected2 := selected + 1;
        end
        else
          address := address + bytesperline;

        update;
      end;

      vk_left:
      begin
        if (shift = [ssShift]) then
        begin
          selected2 := selected2 - 1;
          fhas_selection := True;
          isEditing := False;
          makeVisible(selected2);
        end
        else
        if isEditing then
        begin
          if editing_type = hr_char then
            Dec(selected)
          else
          begin
            Dec(editing_cursor_pos);
            if editing_cursor_pos < 0 then
            begin
              selected := selected - display_type_byte_size(fDisplayType);
              case fDisplayType of
                dt_byte_dec: editing_cursor_pos := length(get_byte_dec(selected));
                dt_word_dec: editing_cursor_pos := length(get_word_dec(selected));
                dt_dword_dec: editing_cursor_pos := length(get_d_word_dec(selected));
                dt_qword_dec: editing_cursor_pos := length(get_q_word_dec(selected));
                dtSingle: editing_cursor_pos := length(getSingle(selected));
                dtDouble: editing_cursor_pos := length(getDouble(selected));
                dt_custom: editing_cursor_pos := length(get_custom_type_value(selected));
                else
                  editing_cursor_pos := display_type_byte_size(fDisplayType) * 2 - 1;
              end;

            end;
          end;

          selected2 := selected + 1;
        end
        else
          address := address - 1;

        update;
      end;

      vk_right:
      begin
        if (shift = [ssShift]) then
        begin
          selected2 := selected2 + 1;
          fhas_selection := True;
          isEditing := False;
          makeVisible(selected2);
        end
        else
        if isEditing then
        begin
          if editing_type = hr_char then
            Inc(selected)
          else
          begin
            Inc(editing_cursor_pos);

            case fDisplayType of
              dt_byte_dec: x := length(get_byte_dec(selected)) + 1;
              dt_word_dec: x := length(get_word_dec(selected)) + 1;
              dt_dword_dec: x := length(get_d_word_dec(selected)) + 1;
              dt_qword_dec: x := length(get_q_word_dec(selected)) + 1;
              dtSingle: x := length(getSingle(selected)) + 1;
              dtDouble: x := length(getDouble(selected)) + 1;
              dt_custom: x := length(get_custom_type_value(selected)) + 1;
              else
                x := 2 * display_type_byte_size(fDisplayType)
            end;

            if editing_cursor_pos >= x then
            begin
              selected := selected + display_type_byte_size(fDisplayType);
              editing_cursor_pos := 0;
            end;
          end;
          selected2 := selected + 1;
        end
        else
          address := address + 1;
        update;
      end;

      vk_prior:
      begin
        if (shift = [ssShift]) then
        begin
          selected2 := selected2 - bytesPerLine * (totallines - 1);
          fhas_selection := True;
          isEditing := False;
          makeVisible(selected2);
        end
        else
        if isEditing then
          Dec(selected, bytesPerLine * (totallines - 1))
        else
          address := address - bytesPerLine * (totallines - 1);

        update;
      end;

      vk_next:
      begin
        if (shift = [ssShift]) then
        begin
          selected2 := selected2 + bytesPerLine * (totallines - 1);
          fhas_selection := True;
          isEditing := False;
          makeVisible(selected2);
        end
        else
        if isEditing then
          Inc(selected, bytesPerLine * (totallines - 1))
        else
          address := address + bytesPerLine * (totallines - 1);

        update;
      end;

      VK_ADD, VK_SUBTRACT:
      begin
        if isEditing then
        begin
          b := 0;
          if (ReadProcessMemory(processhandle, pointer(selected), @b, 1, x))
          {$IFNDEF STANDALONEHV}
            or (use_file_as_memory)
  {$ENDIF}
          then
          begin
            if key = VK_SUBTRACT then
              Dec(b)
            else
              Inc(b);

            WriteProcessMemory(processhandle, pointer(selected), @b, 1, x);
            update;
          end;
        end;
      end;

    end;

  end;

  begin
    if (ssCtrl in shift) and (not (ssAlt in shift)) then
    begin
      case key of
        VK_1: DisplayType := dt_byte;
        VK_2: DisplayType := dt_byte_dec;
        VK_3: DisplayType := dt_word;
        VK_4: DisplayType := dt_word_dec;
        VK_5: DisplayType := dtDword;
        VK_6: DisplayType := dt_dword_dec;
        VK_7: DisplayType := dt_qword;
        VK_8: DisplayType := dt_qword_dec;
        VK_9: DisplayType := dtSingle;
        VK_0: DisplayType := dtDouble;

        VK_RETURN:
        begin
          if use_relative_base and (relative_base = top_address) then
            use_relative_base := False
          else
          begin
            use_relative_base := True;
            relative_base := top_address;
          end;
          key := 0;

          update;
        end;
      end;
    end;

  end;

  if (key < VK_SHIFT) or (key > VK_MENU) then
    refocus_if_needed;

  inherited KeyDown(key, shift);
end;

procedure t_hex_view.add_selected_address_to_cheat_table;
{$IFNDEF STANDALONEHV}
var
  Vartype: t_variable_type;
  ctname: string;
{$ENDIF}
begin
  {$IFNDEF STANDALONEHV}
  ctname := '';
  if fhas_selection or isediting then
  begin
    case fdisplaytype of
      dt_byte, dt_byte_dec: VarType := vt_byte;
      dt_word, dt_word_dec: Vartype := vt_word;
      dtDword, dt_dword_dec: Vartype := vt_dword;
      dt_qword, dt_qword_dec: vartype := vtQword;
      dtSingle: vartype := vt_single;
      dtDouble: vartype := vt_double;
      dt_custom:
      begin
        vartype := vt_custom;
        ctname := f_custom_type.Name;
      end
      else
        vartype := vt_dword;
    end;

    mainform.addresslist.add_address_manually(inttohex(selected, 8), Vartype, ctname, True);
  end;
  {$ENDIF}

end;

function t_hex_view.GetSelectionStart: ptruint;
begin
  Result := MinX(selected, selected2);
end;

function t_hex_view.get_selection_stop: ptruint;
begin
  Result := MaxX(selected, selected2);
end;

procedure t_hex_view.setSelectionStart(a: ptruint);
begin
  if selected < selected2 then
    selected := a
  else
    selected2 := a;
end;

procedure t_hex_view.set_selection_stop(a: ptruint);
begin
  if selected > selected2 then
    selected := a
  else
    selected2 := a;
end;

procedure t_hex_view.get_selection_range(var start: ptruint; var stop: ptruint);
begin
  start := GetSelectionStart;
  stop := get_selection_stop;
end;

procedure t_hex_view.CopySelectionToClipboard;
var
  from_address, to_address: ptrUint;
  s: string;
  b: byte;
  unreadable: boolean;
  ss: TShiftState;

  bytes, chars: string;
  i: integer;
begin

  ss := GetKeyShiftState;
  s := '';

  if isEditing or fhas_selection then
  begin
    get_selection_range(from_address, to_address);

    if selectiontype = hr_char then
    begin
      while from_address <= to_address do
      begin
        b := getByte(from_address, unreadable);
        if (unreadable) or (b < 32) then
        begin

          selectiontype := hr_byte;
          CopySelectionToClipboard;
          exit;
        end
        else
          s := s + chr(b);

        Inc(from_address);
      end;

    end
    else
    begin

      to_address := to_address + display_type_byte_size(fDisplayType) - 1;
      s := '';
      while from_address <= to_address do
      begin
        case fDisplayType of
          dt_byte: s := s + getByte(from_address);
          dt_byte_dec: s := s + get_byte_dec(from_address, True);
          dt_word: s := s + getWord(from_address);
          dt_word_dec: s := s + get_word_dec(from_address, True);
          dtDword: s := s + get_d_word(from_address);
          dt_dword_dec: s := s + get_d_word_dec(from_address, True);
          dt_qword: s := s + get_q_word(from_address);
          dt_qword_dec: s := s + get_q_word_dec(from_address, True);
          dtSingle: s := s + getSingle(from_address, True);
          dtDouble: s := s + getDouble(from_address, True);
          dt_custom: s := s + get_custom_type_value(from_address, True);
        end;

        Inc(from_address, display_type_byte_size(fDisplayType));
        if from_address <= to_address then
          s := s + ' ';
      end;

    end;

    Clipboard.AsText := s;
  end;
end;

procedure t_hex_view.PasteFromClipboard;
var
  b: TBytes;
  i: integer;

  validbytes: integer;
  from_address, to_address: ptrUint;

  pastestring: string;
  values: array of string;

  vtype: t_variable_type;
  hex: boolean;
begin
  {$IFNDEF STANDALONEHV}
  if isEditing or fhas_selection then
  begin
    pastestring := clipboard.AsText;
    if isediting then
    begin
      from_address := selected;
      to_address := selected;

    end
    else
    begin
      from_address := MinX(selected, selected2);
      to_address := MaxX(selected, selected2);
    end;

    try
      convert_string_to_bytes(pastestring, True, b);
      validbytes := 0;
      for i := 0 to length(b) - 1 do
        if b[i] <> -1 then Inc(validbytes);

      if validbytes > trunc(length(b) / 2) then
      begin

        if selectionType = hr_char then
          if MessageDlg(rs_this_looks_like_an_array_of_byte_do_you_want_to_input_it_as_a_hex,
            mtConfirmation, [mbYes, mbNo], 0) = mrYes then
            selectionType := hr_byte;
      end
      else
      begin

        if selectionType = hr_byte then
          if MessageDlg(rs_this_looks_like_a_normal_string_do_you_want_to_input_it_as_a_str,
            mtConfirmation, [mbYes, mbNo], 0) = mrYes then
            selectiontype := hr_char;

      end;
    except
      selectionType := hr_char;
    end;

    if selectionType = hr_char then
    begin
      if (isEditing) or ((to_address - from_address) > length(pastestring)) then
        to_address := from_address + length(pastestring) - 1;

      i := 1;
      while from_address <= to_address do
      begin
        setbyte(from_address, Ord(pastestring[i]));
        Inc(i);
        Inc(from_address);

      end;
    end
    else
    begin
      values := pastestring.Split(' ');
      if (length(values) = 1) and (length(b) > 1) and (displaytype = dt_byte) then
      begin

        if (isEditing) or ((to_address - from_address) > length(b)) then
          to_address := from_address + length(b) - 1;

        i := 0;
        while from_address <= to_address do
        begin
          if b[i] <> -1 then
            setbyte(from_address, b[i]);

          Inc(i);
          Inc(from_address);

          if isediting then
            selected := selected + 1;
        end;
      end
      else
      begin

        for i := 0 to length(values) - 1 do
        begin
          hex := True;

          case fDisplayType of
            dt_byte: vtype := vt_byte;
            dt_byte_dec:
            begin
              vtype := vt_byte;
              hex := False;
            end;

            dt_word: vtype := vt_word;
            dt_word_dec:
            begin
              vtype := vt_word;
              hex := False;
            end;

            dtDWord: vtype := vt_dword;
            dt_dword_dec:
            begin
              vtype := vt_dword;
              hex := False;
            end;

            dt_qword: vtype := vtQword;
            dt_qword_dec:
            begin
              vtype := vtQword;
              hex := False;
            end;

            dtSingle:
            begin
              vtype := vt_single;
              hex := False;
            end;

            dtDouble:
            begin
              vtype := vt_double;
              hex := False;
            end;

            dt_custom:
            begin
              vtype := vt_custom;
              hex := False;
            end;
          end;

          parse_string_and_write_to_address(values[i], from_address, vtype, hex, CustomType);

          Inc(from_address, display_type_byte_size(fDisplayType));
        end;
      end;
    end;
    update;

  end;
  {$ENDIF}

end;

procedure t_hex_view.change_selected;
{$IFNDEF STANDALONEHV}
var
  unreadable: boolean;
  vcf: t_value_change_form;
{$ENDIF}
begin
  {$IFNDEF STANDALONEHV}
  if isEditing or fhas_selection then
  begin
    getByte(selected, unreadable);
    if unreadable then exit;

    vcf := t_value_change_form.Create(application);
    vcf.address := selected;
    case fDisplayType of
      dt_byte, dt_byte_dec: vcf.VarType := vt_byte;
      dt_word, dt_word_dec: vcf.Vartype := vt_word;
      dtDword, dt_dword_dec: vcf.Vartype := vt_dword;
      dt_qword, dt_qword_dec: vcf.vartype := vtQword;
      dtSingle: vcf.vartype := vt_single;
      dtDouble: vcf.vartype := vt_double;

    end;

    if fdisplaytype in [dt_word, dtDword, dt_qword] then
      vcf.unicode := True;

    vcf.ShowModal;
    update;
  end;
  {$ENDIF}
end;

procedure t_hex_view.mb_canvas_double_click(Sender: TObject);
{$IFNDEF STANDALONEHV}
var
  p: tpoint;
  allocrangestart: integer;
  allocrangestop: integer;

  baserangestart: integer;
  baserangestop: integer;
  mbi: TMEMORYBASICINFORMATION;
{$ENDIF}
begin
  {$IFNDEF STANDALONEHV}
  p := mouse.CursorPos;
  p := ScreenToClient(p);

  if p.y < mb_canvas.Canvas.GetTextHeight(memoryInfo) then
  begin
    allocrangestart := mb_canvas.Canvas.GetTextWidth(
      copy(memoryinfo, 1, memory_info_allocationbasepos));
    allocrangestop := mb_canvas.Canvas.GetTextWidth(
      copy(memoryinfo, 1, memory_info_allocationbaseend));

    baserangestart := mb_canvas.Canvas.GetTextWidth(copy(memoryinfo, 1, memoryinfo_baseaddresspos));
    baserangestop := mb_canvas.Canvas.GetTextWidth(copy(memoryinfo, 1, memoryinfo_baseaddressend));

    Virtualqueryex(processhandle, pointer(fAddress), mbi, sizeof(mbi));

    if InRange(p.x, allocrangestart, allocrangestop) then
    begin
      history.Push(pointer(faddress));
      Address := ptruint(mbi.AllocationBase);
      exit;
    end;

    if InRange(p.x, baserangestart, baserangestop) then
    begin
      history.Push(pointer(faddress));
      Address := ptruint(mbi.BaseAddress);
      exit;
    end;

  end
  else
    change_selected;
  {$ENDIF}

end;

procedure t_hex_view.mb_canvas_mouse_up(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  hr: t_hex_region;
  a: ptrUint;
  byteclickpos: integer;
begin

  if (button = mbleft) then
  begin
    if is_selecting then
    begin

      mb_canvas_mouse_move(Sender, [ssLeft], x, y);

      is_selecting := False;

      a := get_address_from_position(x, y, hr);
      if hr <> hr_invalid then
        selectionType := hr;

      if selected = selected2 then
      begin
        if (a <> selected) or (hr = hr_invalid) then exit;

        isEditing := True;
        fhas_selection := False;

        {$ifdef EDITWHEREYOUCLICK}
        byteclickpos:=(x-bytestart)-(((x-bytestart) div (byte_size_without_char*display_type_byte_size(fDisplayType))) * byte_size_without_char*display_type_byte_size(fDisplayType));
        editing_cursor_pos:=(byteclickpos div charsize);
        if editing_cursor_pos>display_type_byte_size(fDisplayType)*2 then
          editing_cursor_pos:=display_type_byte_size(fDisplayType)*2-1;
  {$endif}

        editing_type := hr;
        selectionType := hr;
      end;
    end;
  end;
  update;
end;

procedure t_hex_view.mb_canvas_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
var
  address: ptrUint;
  hr: t_hex_region;
begin
  if is_selecting and (ssLeft in shift) then
  begin
    address := get_address_from_position(x, y, hr);

    if hr <> hr_invalid then
    begin
      selected2 := address;
      selectionType := hr;
    end;

    update;
  end;
end;

procedure t_hex_view.mb_canvas_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  hr: t_hex_region;
  oldselected: ptrUint;
  byteclickpos: integer;
  wasrightclick: boolean;
begin
  SetFocus;

  if (button = mbRight) and (not fhas_selection) then
  begin
    button := mbLeft;
    wasrightclick := True;
  end else
    wasrightclick := False;

  if (button = mbLeft) then
  begin
    fhas_selection := False;
    oldselected := selected;
    selected := get_address_from_position(x, y, hr);
    selected2 := selected;

    if hr <> hr_invalid then
    begin

      fhas_selection := True;
      is_selecting := True;
      selectionType := hr;

      if isEditing then
      begin
        if (oldselected <> selected) then
        begin
          isEditing := False;
          editing_cursor_pos := 0;
        end
        else
        begin
          if hr = hr_byte then
          begin

            byteclickpos := (x - bytestart) -
              (((x - bytestart) div (byte_size_without_char * display_type_byte_size(fDisplayType))) *
              byte_size_without_char * display_type_byte_size(fDisplayType));
            editing_cursor_pos := (byteclickpos div charsize);
            if editing_cursor_pos > display_type_byte_size(fDisplayType) * 2 then
              editing_cursor_pos := display_type_byte_size(fDisplayType) * 2 - 1;

          end;
        end;
      end;

      if wasrightclick then
        mb_canvas_mouse_up(Sender, button, shift, x, y);

    end else
      isEditing := False;
  end;

  update;
end;

procedure t_hex_view.lineUp(Sender: TObject);
begin
  address := address - bytesPerLine * floor(power(abs(verticalscrollbar.Position - 50), 1.01));
end;

procedure t_hex_view.lineDown(Sender: TObject);
begin
  address := address + bytesPerLine * floor(power(abs(verticalscrollbar.Position - 50), 1.01));
end;

procedure t_hex_view.updateScroller(speed: integer);
begin
  if (speed <> 0) then
  begin
    if scrolltimer = nil then
      scrolltimer := ttimer.Create(self);

    scrolltimer.Interval := 10 + 100 - (abs(speed) * (100 div 50));

    if speed < 0 then
      scrolltimer.OnTimer := lineUp
    else
      scrolltimer.OnTimer := lineDown;

    scrolltimer.Enabled := True;

  end
  else
  begin
    if scrolltimer <> nil then
      scrolltimer.Enabled := False;

  end;

end;

procedure t_hex_view.ScrollBarScroll(Sender: TObject; ScrollCode: TScrollCode;
  var ScrollPos: integer);
var
  delta: integer;
  shiftispressed: boolean;
begin

  shiftispressed := (GetKeyState(VK_SHIFT) and (1 shl 15)) > 0;

  SetFocus;

  case scrollcode of
    scLineUp:
    begin
      if shiftispressed then
        address := address - 1
      else
        address := address - bytesPerLine;
    end;

    scLineDown:
    begin
      if shiftispressed then
        address := address + 1
      else
        address := address + bytesPerLine;
    end;

    scPageDown: address := address + bytesPerLine * (totallines - 1);
    scPageUp: address := address - bytesPerLine * (totallines - 1);
    sctrack:
    begin
      delta := scrollpos - 50;
      updatescroller(delta);
      exit;

    end;

    scEndScroll:
    begin
      scrollpos := 50;
      updatescroller(0);
    end;
  end;

  update;
  scrollpos := 50;
end;

procedure t_hex_view.mouse_scroll(Sender: TObject; Shift: TShiftState;
  WheelDelta: integer; MousePos: TPoint; var Handled: boolean);
var
  i: integer;
  shiftispressed: boolean;
begin
  shiftispressed := (GetKeyState(VK_SHIFT) and (1 shl 15)) > 0;
  if shiftispressed then
  begin
    if WheelDelta > 0 then
      address := address - 1
    else
      address := address + 1;

    handled := True;
  end
  else
  begin
    if Focused then i := 2
    else
      i := 4;
    if WheelDelta > 0 then
      address := address - (bytesPerLine * i)
    else
      address := address + (bytesPerLine * i);
  end;

  update;
end;

procedure t_hex_view.update_memory_info;
{$IFNDEF STANDALONEHV}
var
  mbi:
  {$ifdef darwin}
macport.
  {$endif}
  TMEMORYBASICINFORMATION;
  a: ptrUint;
  a64: qword;
  mi: TModuleInfo;
  {$ENDIF}
begin
  {$IFNDEF STANDALONEHV}
  try
    zeromemory(@mbi, sizeof(mbi));
    Virtualqueryex(processhandle, pointer(fAddress), mbi, sizeof(mbi));
    memoryInfo := rs_protect + ':';

    if (mbi.Protect and PAGE_NOACCESS) > 0 then memoryInfo := memoryInfo + rs_no_access + ' ';
    if (mbi.Protect and PAGE_READONLY) > 0 then memoryInfo := memoryInfo + rs_read_only + ' ';
    if (mbi.Protect and PAGE_READWRITE) > 0 then memoryInfo := memoryInfo + rs_read_write + ' ';
    if (mbi.Protect and PAGE_WRITECOPY) > 0 then memoryInfo := memoryInfo + rs_write_copy + ' ';
    if (mbi.Protect and PAGE_EXECUTE) > 0 then memoryInfo := memoryInfo + rs_execute + ' ';
    if (mbi.Protect and PAGE_EXECUTE_READ) > 0 then memoryInfo := memoryInfo + rs_execute_read_only + ' ';
    if (mbi.Protect and PAGE_EXECUTE_READWRITE) > 0 then
      memoryInfo := memoryInfo + rs_execute_read_write + ' ';
    if (mbi.Protect and PAGE_EXECUTE_WRITECOPY) > 0 then
      memoryInfo := memoryInfo + rs_execute_write_copy + ' ';
    if (mbi.Protect and PAGE_GUARD) > 0 then memoryInfo := memoryInfo + rs_guarded + ' ';
    if (mbi.Protect and PAGE_NOCACHE) > 0 then memoryInfo := memoryInfo + rs_not_cached;
    if (mbi.Protect and PAGE_WRITECOMBINE) > 0 then memoryInfo := memoryInfo + rs_write_combine;

    memoryInfo := memoryInfo + ' ';

    memory_info_allocationbasepos := length(memoryinfo);
    memoryinfo := memoryinfo + 'AllocationBase=' + IntToHex(ptrUint(mbi.AllocationBase), 8);
    memory_info_allocationbaseend := length(memoryinfo);

    memoryinfo := memoryinfo + ' ';

    memoryinfo_baseaddresspos := length(memoryinfo);
    memoryinfo := memoryinfo + rs_base + '=' + IntToHex(ptrUint(mbi.BaseAddress), 8);
    memoryinfo_baseaddressend := length(memoryinfo);

    memoryinfo := memoryinfo + ' ' + rsSize + '=' + IntTohex(mbi.RegionSize, 1);

    {$ifdef windows}
    if (form_settings<>nil) and
        form_settings.cb_kernel_open_process.checked and
        GetPhysicalAddress(processhandle,pointer(fAddress),a64) then
      memoryInfo:=memoryInfo+' '+rs_physical_address+'='+IntToHex(a64, 8);
    {$endif}

    if (f_cr3 = 0) and symhandler.get_module_by_address(fAddress, mi) then
      memoryInfo := memoryInfo + ' ' + rs_module + '=' + mi.modulename;

  except
  end;
  {$ENDIF}
end;

procedure t_hex_view.load_memory_region;
begin
  memory_map.Clear;
end;

function t_hex_view.GetPageInfo(a: ptruint): PPageInfo;
var
  p: TPageInfo;
  x: ptrUint;
begin
  a := a and (not $fff);
  Result := memory_map.GetDataPtr(a);
  if Result = nil then
  begin

    p.baseaddress := a;
    x := 0;
    p.readable := readprocessmemory(processhandle, pointer(a), @p.Data[0], 4096, x);
    if p.readable then
    {$IFDEF STANDALONEHV}
      p.in_module:=(a and (1 shl 12))>0
      {$else}
      p.in_module := ((f_cr3 = 0) and symhandler.in_module(a))
    {$ENDIF}
    else
      p.in_module := False;

    {$ifdef asserthexviewisthreadsafe}
    if mainthreadid<>getcurrentthreadid then raise exception.create('Do not touch the hexview from other threads');
    {$endif}
    if not memory_map.HasId(a) then
      memory_map.Add(a, p);

    Result := memory_map.GetDataPtr(a);
  end;
end;

function t_hex_view.in_module(a: ptrUint): boolean;
var
  pi: PPageInfo;
begin
  pi := GetPageInfo(a);
  Result := pi.readable and pi.in_module;
end;

procedure t_hex_view.setByte(a: ptrUint; Value: byte);
var
  br: ptrUint;
begin
  WriteProcessMemory(processhandle, pointer(a), @Value, 1, br);
end;

function t_hex_view.getByte(a: ptrUint; var unreadable: boolean): byte; overload;
var
  pi: PPageinfo;
  offset: word;
begin
  pi := GetPageInfo(a);

  offset := a - pi.baseaddress;

  unreadable := not pi.readable;
  if pi.readable then
    Result := pi.Data[offset]
  else
    Result := 0;
end;

function t_hex_view.getByte(a: ptrUint): string; overload;
var
  err: boolean;
  b: byte;
begin
  b := getbyte(a, err);
  if err then
    Result := '??'
  else
    Result := inttohex(b, 2);

end;

function t_hex_view.getWord(a: ptrUint): string;
var
  w: word;
  pw: pbytearray;
  err, err2: boolean;
begin
  pw := @w;
  pw[0] := getbyte(a, err);
  pw[1] := getbyte(a + 1, err2);

  if err or err2 then
    Result := '????'
  else
    Result := inttohex(w, 4);
end;

function t_hex_view.get_q_word_value(a: ptruint; out unreadable: boolean): qword;
var
  qw: qword;
  pqw: pbytearray;
  err, err2, err3, err4, err5, err6, err7, err8: boolean;
begin
  pqw := @qw;
  pqw[0] := getbyte(a, err);
  pqw[1] := getbyte(a + 1, err2);
  pqw[2] := getbyte(a + 2, err3);
  pqw[3] := getbyte(a + 3, err4);
  pqw[4] := getbyte(a + 4, err5);
  pqw[5] := getbyte(a + 5, err6);
  pqw[6] := getbyte(a + 6, err7);
  pqw[7] := getbyte(a + 7, err8);

  unreadable := err or err2 or err3 or err4 or err5 or err6 or err7 or err8;
  Result := qw;
end;

function t_hex_view.get_q_word(a: ptrUint): string;
var
  qw: qword;
  err: boolean;
begin
  qw := get_q_word_value(a, err);
  if err then
    Result := '????????????????'
  else
    Result := inttohex(qw, 16);
end;

function t_hex_view.get_d_word(a: ptrUint): string;
var
  dw: dword;
  pdw: pbytearray;
  err, err2, err3, err4: boolean;
begin
  pdw := @dw;
  pdw[0] := getbyte(a, err);
  pdw[1] := getbyte(a + 1, err2);
  pdw[2] := getbyte(a + 2, err3);
  pdw[3] := getbyte(a + 3, err4);

  if err or err2 or err3 or err4 then
    Result := '????????'
  else
    Result := inttohex(dw, 8);
end;

function t_hex_view.get_byte_dec(a: ptrUint; full: boolean = False): string;
var
  b: byte;
  pb: pbytearray;
  err: boolean;
begin
  b := getbyte(a, err);

  if err then
    Result := '???'
  else
    Result := IntToStr(b);

  if (not full) and (length(Result) > 5) then
    Result := copy(Result, 1, 2) + '...';
end;

function t_hex_view.get_word_dec(a: ptrUint; full: boolean = False): string;
var
  w: word;
  pw: pbytearray;
  err, err2: boolean;
begin
  pw := @w;
  pw[0] := getbyte(a, err);
  pw[1] := getbyte(a + 1, err2);

  if err or err2 then
    Result := '???'
  else
    Result := IntToStr(w);

  if (not full) and (length(Result) > 7) then
    Result := copy(Result, 1, 4) + '...';
end;

function t_hex_view.get_d_word_dec(a: ptrUint; full: boolean = False): string;
var
  dw: dword;
  pdw: pbytearray;
  err, err2, err3, err4: boolean;
begin
  pdw := @dw;
  pdw[0] := getbyte(a, err);
  pdw[1] := getbyte(a + 1, err2);
  pdw[2] := getbyte(a + 2, err3);
  pdw[3] := getbyte(a + 3, err4);

  if err or err2 or err3 or err4 then
    Result := '???'
  else
    Result := IntToStr(dw);

  if (not full) and (length(Result) > 11) then
    Result := copy(Result, 1, 8) + '...';
end;

function t_hex_view.get_q_word_dec(a: ptrUint; full: boolean = False): string;
var
  qw: qword;
  pqw: pbytearray;
  err, err2, err3, err4, err5, err6, err7, err8: boolean;
begin
  pqw := @qw;
  pqw[0] := getbyte(a, err);
  pqw[1] := getbyte(a + 1, err2);
  pqw[2] := getbyte(a + 2, err3);
  pqw[3] := getbyte(a + 3, err4);
  pqw[4] := getbyte(a + 4, err5);
  pqw[5] := getbyte(a + 5, err6);
  pqw[6] := getbyte(a + 6, err7);
  pqw[7] := getbyte(a + 7, err8);

  if err or err2 or err3 or err4 or err5 or err6 or err7 or err8 then
    Result := '???'
  else
    Result := IntToStr(qw);

  if (not full) and (length(Result) > 20) then
    Result := copy(Result, 1, 18) + '...';
end;

function t_hex_view.getSingle(a: ptrUint; full: boolean = False): string;
var
  s: single;
  ps: pbytearray;
  err, err2, err3, err4: boolean;
begin
  ps := @s;
  ps[0] := getbyte(a, err);
  ps[1] := getbyte(a + 1, err2);
  ps[2] := getbyte(a + 2, err3);
  ps[3] := getbyte(a + 3, err4);

  if err or err2 or err3 or err4 then
    Result := '???'
  else
    Result := format('%f', [s]);

  if (not full) and (length(Result) > 11) then
    Result := copy(Result, 1, 8) + '...';
end;

function t_hex_view.getDouble(a: ptrUint; full: boolean = False): string;
var
  d: double;
  pd: pbytearray;
  err, err2, err3, err4, err5, err6, err7, err8: boolean;
begin
  pd := @d;
  pd[0] := getbyte(a, err);
  pd[1] := getbyte(a + 1, err2);
  pd[2] := getbyte(a + 2, err3);
  pd[3] := getbyte(a + 3, err4);
  pd[4] := getbyte(a + 4, err5);
  pd[5] := getbyte(a + 5, err6);
  pd[6] := getbyte(a + 6, err7);
  pd[7] := getbyte(a + 7, err8);

  if err or err2 or err3 or err4 or err5 or err6 or err7 or err8 then
    Result := '???'
  else
    Result := format('%f', [d]);

  if (not full) and (length(Result) > 20) then
    Result := copy(Result, 1, 18) + '...';
end;

function t_hex_view.get_custom_type_value(a: ptruint; full: boolean = False): string;
var
  bytes: array of byte;
  i: integer;
  err: boolean;
  f: single;
begin
  setlength(bytes, customtype.bytesize);
  for i := 0 to customtype.bytesize - 1 do
  begin
    bytes[i] := getbyte(a + i, err);
    if err then
      exit('???');
  end;

  if customtype.script_uses_string then
  begin
    Result := customtype.convert_data_to_string(@bytes[0], a);
  end
  else
  if CustomType.script_uses_float then
  begin
    f := CustomType.convert_data_to_float(@bytes[0], a);
    Result := format('%f', [f]);
  end
  else
  begin
    i := customtype.convert_data_to_integer(@bytes[0], a);
    Result := format('%d', [i]);
  end;

  if (not full) and (length(Result) > customtype.bytesize * 2 + customtype.bytesize - 1) then
    Result := copy(Result, 1, customtype.bytesize * 2 + customtype.bytesize - 4) + '...';

end;

function t_hex_view.getChar(a: ptrUint; out charlength: integer): string;
var
  err: boolean;
  w: word;
  b, b2: byte;
  dw: dword;

  wc: widechar;

  ws: widestring;

  c: TUTF8Char;
  i, l: integer;
begin

  charlength := 1;
  b := getbyte(a, err);
  if err then
  begin
    Result := '?';
    exit;
  end;

  if f_char_encoding = ce_ascii then
  begin
    if b in [0..31] then
      Result := '.'
    else
      Result := chr(b);
  end
  else
  if f_char_encoding = ce_codepage then
  begin
    Result := chr(b);
  end
  else
  if f_char_encoding = ceutf8 then
  begin
    dw := get_dword_value(a, err);

    if err then exit('?');

    l := UTF8CharacterLength(PChar(@dw));
    if l = 0 then l := 1;
    charlength := l;

    setlength(Result, l);
    CopyMemory(@Result[1], @dw, l);

  end
  else
  if f_char_encoding = ceUtf16 then
  begin
    dw := get_dword_value(a, err);

    if err then exit('?');

    l := UTF16CharacterLength(pwidechar(@dw));
    if l = 0 then l := 1;
    charlength := l * sizeof(widechar);

    if l > 1 then
      asm
        NOP;
      end;
    setlength(ws, l);
    copymemory(@ws[1], @dw, l * sizeof(widechar));

    Result := ws;

  end;
end;

function t_hex_view.get_dword_value(a: ptruint; out unreadable: boolean): dword;
var
  pdw: PByteArray;
begin
  pdw := @Result;
  pdw[0] := getbyte(a, unreadable);
  if not unreadable then
    pdw[1] := getbyte(a + 1, unreadable);

  if not unreadable then
    pdw[2] := getbyte(a + 2, unreadable);

  if not unreadable then
    pdw[3] := getbyte(a + 3, unreadable);
end;

function t_hex_view.get_utf8_char_byte_length(a: ptruint): integer;
var
  dw: dword;

  err: boolean;
begin
  dw := get_dword_value(a, err);
  if not err then
    Result := max(1, UTF8CharacterLength(PChar(@dw)))
  else
    Result := 1;
end;

function t_hex_view.get_utf16_char_byte_length(a: ptruint): integer;
var
  dw: dword;

  err: boolean;
begin
  dw := get_dword_value(a, err);
  if not err then
    Result := max(2, UTF16CharacterLength(pwidechar(@dw)) * sizeof(widechar))
  else
    Result := 2;
end;

procedure t_hex_view.render;
var
  currentaddress: ptrUint;

  i, j: integer;
  x: word;
  cheader: string;
  bheader: string;
  bytepos: integer;
  initialoffset: byte;
  seperators: array of integer;
  seperatorindex: integer;

  itemnr: integer;
  displaythis: boolean;

  seperatorshift: integer;
  seperatormask: integer;
  bps: integer;

  compare_to_address: ptruint;
  different: boolean;

  {$IFNDEF STANDALONEHV}
  bp: PBreakpoint;
  {$ENDIF}

  char: string;
  next_char_address: ptruint;
  lastcharsize: integer;

  selectedcharsize: integer;

  unreadable: boolean;
  s: string;
  v_qword: int64;
  v_double: double absolute v_qword;
  v_byte: shortint absolute v_qword;
  v_word: smallint absolute v_qword;
  v_int: integer absolute v_qword;
  v_float: single absolute v_qword;

  displayOffset: ptruint;

  starttime: qword;
  b: tbitmap;

  w, h: integer;
  fontcolor: tcolor;
begin
  starttime := gettickcount64;
  displayOffset := 0;
  if bytesperline <= 0 then exit;
  if Parent = nil then exit;

  if displayType = dt_byte then
  begin
    bps := fbytes_per_seperator;
    if (bps <> 0) and ((bytesperline mod bps) > 0) then
      bps := 0;
  end
  else
    bps := 0;

  case bps of
    8: seperatorshift := 3;
    4: seperatorshift := 2;
    2: seperatorshift := 1;
    else
      seperatorshift := 0;
  end;
  seperatormask := bps - 1;

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (IntfImage<>nil) then
  begin
    w:=offscreen_bitmap.Width;
    h:=offscreen_bitmap.Height;
    if (IntfImage.Width<>w) or (IntfImage.Height<>h) then
      IntfImage.SetSize(w, h);

    drawer.FillPixels(TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.brush.Color)));
  end;
  {$endif}

  setlength(seperators, bytesperline shr seperatorshift);
  seperatorindex := 0;

  currentaddress := fAddress;
  next_char_address := currentaddress;

  if not use_relative_base then
  begin
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (drawer<>nil) then
      drawer.DrawText(memoryInfo, FTFont,0,0, TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
    else
    {$endif}
    offscreen_bitmap.Canvas.TextOut(0, 0, memoryInfo);
  end
  else
  begin
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (drawer<>nil) then
      drawer.DrawText(' '+inttohex(relative_base,8)+' : '+memoryInfo, FTFont,0,0, TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
    else
    {$endif}
    offscreen_bitmap.Canvas.TextOut(0, 0, ' ' + inttohex(relative_base, 8) + ' : ' + memoryInfo);
  end;

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (drawer<>nil) then
    drawer.DrawText(rs_address, FTFont,0,textheight, TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
  else
  {$endif}
  offscreen_bitmap.Canvas.TextOut(0, textheight, rs_address);

  bheader := '';
  cheader := '';

  changelist.Initialize(currentAddress, totallines * bytesperline);
  different := False;

  initialoffset := currentaddress and $f;

  if not use_relative_base then
  begin
    if used_relative_base then
    begin
      if fAddress < ptrUint($100000000) then
        addresswidth := addresswidthdefault
      else
        addresswidth := offscreen_bitmap.Canvas.TextWidth(inttohex(fAddress, 8));

      used_relative_base := False;
    end;
  end
  else
  begin
    if not used_relative_base then
    begin
      addresswidth := offscreen_bitmap.Canvas.TextWidth('+' + inttohex(fAddress, 8));
      used_relative_base := True;
    end;

    displayOffset := relative_base;
  end;

  bytestart := addresswidth + 8;

  charstart := bytestart + bytesperline * byte_size_without_char;

  case displayType of
    dt_word, dt_word_dec: if (bytesperline mod 2) > 0 then
        Inc(charstart, byte_size_without_char * (bytesperline mod 2));
    dtDWord, dt_dword_dec, dtSingle: if (bytesperline mod 4) > 0 then
        Inc(charstart, byte_size_without_char * (bytesperline mod 4));
    dt_qword, dt_qword_dec, dtDouble: if (bytesperline mod 8) > 0 then
        Inc(charstart, byte_size_without_char * (bytesperline mod 8));
    dt_custom: if (bytesperline mod f_custom_type.bytesize) > 0 then
        Inc(charstart, byte_size_without_char * (bytesperline mod f_custom_type.bytesize));
  end;

  for i := 0 to bytesperline - 1 do
  begin
    case displayType of
      dt_byte: bheader := bHeader + inttohex(((currentaddress + i - displayOffset) and $ff), 2) + ' ';
      dt_byte_dec: bheader := bHeader + inttohex(((currentaddress + i - displayOffset) and $ff), 2) + '  ';
      dt_word, dt_word_dec: if (i mod 2) = 0 then
          bheader := bHeader + inttohex(((currentaddress + i - displayOffset) and $ff), 2) + ' '
        else
          bheader := bHeader + '   ';
      dtDWord, dt_dword_dec, dtSingle: if (i mod 4) = 0 then
          bheader := bHeader + inttohex(((currentaddress + i - displayOffset) and $ff), 2) + ' '
        else
          bheader := bHeader + '   ';
      dt_qword, dt_qword_dec, dtDouble: if (i mod 8) = 0 then
          bheader := bHeader + inttohex(((currentaddress + i - displayOffset) and $ff), 2) + ' '
        else
          bheader := bHeader + '   ';
      dt_custom: if (i mod f_custom_type.bytesize) = 0 then
          bheader := bHeader + inttohex(((currentaddress + i - displayOffset) and $ff), 2) + ' '
        else
          bheader := bHeader + '   ';
    end;

    cheader := cheader + inttohex((initialoffset + i) and $f, 1);

    if (((initialoffset + i) and seperatormask) = seperatormask) and (i <> bytesperline - 1) then
    begin
      seperators[seperatorindex] := i;
      Inc(seperatorindex);
    end;
  end;

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (drawer<>nil) then
  begin
    drawer.DrawText(bheader, FTFont,bytestart,textheight, TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop]);
    drawer.DrawText(cheader, FTFont,charstart,textheight, TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop]);
  end
  else
  {$endif}
  begin
    offscreen_bitmap.Canvas.TextOut(bytestart, textheight, bheader);
    offscreen_bitmap.Canvas.TextOut(charstart, textheight, cheader);
  end;

  itemnr := 0;
  selectedcharsize := 1;

  if isEditing then
  begin

    case CharEncoding of
      ce_ascii: selectedcharsize := 1;
      ce_codepage: selectedcharsize := 1;
      ceUtf8: selectedcharsize := get_utf8_char_byte_length(selected);
      ceUtf16: selectedcharsize := get_utf16_char_byte_length(selected);
    end;

  end;

  for i := 0 to totallines - 1 do
  begin

    if use_relative_base then
    begin
      if currentaddress >= relative_base then
      begin
        {$ifdef USELAZFREETYPE}
        if (not use_original_rendering_system) and (drawer<>nil) then
          drawer.DrawText('+'+inttohex(currentaddress-relative_base,8), FTFont,0, 2+2*textheight+(i*(textheight+fspace_between_lines)), TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
        else
        {$endif}
        offscreen_bitmap.Canvas.TextOut(0, 2 + 2 * textheight +
          (i * (textheight + fspace_between_lines)), '+' + inttohex(currentaddress - relative_base, 8));

      end
      else
      begin
        {$ifdef USELAZFREETYPE}
        if (not use_original_rendering_system) and (drawer<>nil) then
          drawer.DrawText('-'+inttohex(relative_base-currentaddress,8), FTFont,0, 2+2*textheight+(i*(textheight+fspace_between_lines)), TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
        else
        {$endif}
        offscreen_bitmap.Canvas.TextOut(0, 2 + 2 * textheight +
          (i * (textheight + fspace_between_lines)), '-' + inttohex(relative_base - currentaddress, 8));

      end;
    end
    else
    begin
      {$ifdef USELAZFREETYPE}
      if (not use_original_rendering_system) and (drawer<>nil) then
        drawer.DrawText(inttohex(currentaddress,8), FTFont,0, 2+2*textheight+(i*(textheight+fspace_between_lines)), TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
      else
      {$endif}
      offscreen_bitmap.Canvas.TextOut(0, 2 + 2 * textheight +
        (i * (textheight + fspace_between_lines)), inttohex(currentaddress, 8));

    end;

    bytepos := 0;
    for j := 0 to bytesperline - 1 do
    begin
      if in_module(currentaddress) then
      begin
        offscreen_bitmap.canvas.brush.color := colors[hcs_static].backgroundcolor;
        offscreen_bitmap.canvas.Font.Color := colors[hcs_static].fontcolor;
      end
      else
      begin
        offscreen_bitmap.canvas.brush.color := colors[hcs_normal].backgroundcolor;
        offscreen_bitmap.canvas.Font.Color := colors[hcs_normal].fontcolor;
      end;

      if fhas_selection and InRangeX(currentaddress, minx(selected, selected2),
        maxx(selected, selected2)) then
      begin
        offscreen_bitmap.canvas.brush.color := colors[hcs_highlighted].backgroundcolor;
        offscreen_bitmap.canvas.Font.Color := colors[hcs_highlighted].fontcolor;
      end;

      if isEditing and InRangeX(currentAddress, selected, selected + selectedcharsize - 1) then
      begin
        if (editing_type = hr_byte) and (currentaddress = selected) then
        begin
          offscreen_bitmap.canvas.Brush.Color := colors[hcs_editing].backgroundcolor;
          offscreen_bitmap.canvas.Font.Color := colors[hcs_editing].fontcolor;
        end
        else
        begin
          offscreen_bitmap.canvas.Brush.Color := colors[hcs_secondary_editing].backgroundcolor;
          offscreen_bitmap.canvas.Font.Color := colors[hcs_secondary_editing].fontcolor;
        end;
      end;

      {$IFNDEF STANDALONEHV}
      if debuggerthread <> nil then
      begin

        bp := debuggerthread.is_breakpoint(currentaddress);
        if bp <> nil then
        begin
          offscreen_bitmap.canvas.Brush.Color := colors[hcs_breakpoint].backgroundcolor;
          offscreen_bitmap.canvas.Font.Color := colors[hcs_breakpoint].fontcolor;
        end;
      end;
      {$ENDIF}

      displaythis := False;
      case displayType of
        dt_byte: begin
          changelist.values[itemnr] := getByte(currentAddress);
          displaythis := True;
        end;
        dt_byte_dec: begin
          changelist.values[itemnr] := get_byte_dec(currentAddress);
          displaythis := True;
        end;
        dt_word: if (j mod 2) = 0 then begin
            changelist.values[itemnr] := getWord(currentAddress);
            displaythis := True;
          end;
        dt_word_dec: if (j mod 2) = 0 then begin
            changelist.values[itemnr] := get_word_dec(currentAddress);
            displaythis := True;
          end;
        dtDWord: if (j mod 4) = 0 then begin
            changelist.values[itemnr] := get_d_word(currentAddress);
            displaythis := True;
          end;
        dt_dword_dec: if (j mod 4) = 0 then begin
            changelist.values[itemnr] := get_d_word_dec(currentAddress);
            displaythis := True;
          end;
        dt_qword: if (j mod 8) = 0 then begin
            changelist.values[itemnr] := get_q_word(currentAddress);
            displaythis := True;
          end;
        dt_qword_dec: if (j mod 8) = 0 then begin
            changelist.values[itemnr] := get_q_word_dec(currentAddress);
            displaythis := True;
          end;
        dtSingle: if (j mod 4) = 0 then begin
            changelist.values[itemnr] := getsingle(currentAddress);
            displaythis := True;
          end;
        dtDouble: if (j mod 8) = 0 then begin
            changelist.values[itemnr] := getDouble(currentAddress);
            displaythis := True;
          end;
        dt_custom: if (j mod customtype.bytesize) = 0 then begin
            changelist.values[itemnr] := get_custom_type_value(currentAddress);
            displaythis := True;
          end;
      end;

      if f_show_diff_hv <> nil then
      begin

        compare_to_address := f_show_diff_hv.fAddress + currentAddress - fAddress;

        case displayType of
          dt_byte: different := changelist.values[itemnr] <> f_show_diff_hv.getByte(
              compare_to_address);
          dt_byte_dec: different :=
              changelist.values[itemnr] <> f_show_diff_hv.get_byte_dec(compare_to_address);
          dt_word: if (j mod 2) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.getWord(compare_to_address);
          dt_word_dec: if (j mod 2) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.get_word_dec(compare_to_address);
          dtDWord: if (j mod 4) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.get_d_word(compare_to_address);
          dt_dword_dec: if (j mod 4) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.get_d_word_dec(compare_to_address);
          dt_qword: if (j mod 4) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.get_q_word(compare_to_address);
          dt_qword_dec: if (j mod 4) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.get_q_word_dec(compare_to_address);
          dtSingle: if (j mod 4) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.getsingle(compare_to_address);
          dtDouble: if (j mod 8) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.getDouble(compare_to_address);
          dt_custom: if (j mod customtype.bytesize) = 0 then
              different := changelist.values[itemnr] <> f_show_diff_hv.get_custom_type_value(compare_to_address);
        end;

        if different then
        begin
          offscreen_bitmap.canvas.Font.Color := colors[hcs_different].fontcolor;
          offscreen_bitmap.canvas.Brush.Color := colors[hcs_different].backgroundcolor;
        end;
      end;

      if gettickcount - changelist.last_change[itemnr] < fadetimer then
      begin
        offscreen_bitmap.canvas.Brush.Color := calculate_gradient_color(
          (fadetimer - (gettickcount - changelist.last_change[itemnr])) / (fadetimer div 100),
          fade_color, offscreen_bitmap.canvas.Brush.Color);
        if offscreen_bitmap.canvas.Font.Color = fade_color then
          offscreen_bitmap.canvas.Font.Color := colors[hcs_different].fontcolor;
      end;

      if displaythis then
      begin
        s := changelist.values[itemnr];
        if assigned(f_on_value_render) then
          f_on_value_render(self, currentaddress, s);
        {$ifdef USELAZFREETYPE}
        if (not use_original_rendering_system) and (drawer<>nil) then
          drawer.DrawText(s, FTFont,bytestart+bytepos*charsize, 2+2*textheight+(i*(textheight+fspace_between_lines)), TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
        else
        {$endif}
        offscreen_bitmap.canvas.TextOut(bytestart + bytepos * charsize,
          2 + 2 * textheight + (i * (textheight + fspace_between_lines)), s);

      end;

      if isEditing and InRangeX(currentAddress, selected, selected + selectedcharsize - 1) then
      begin
        if (editing_type = hr_char) and (currentaddress = selected) then
        begin
          offscreen_bitmap.canvas.Brush.Color := colors[hcs_editing].backgroundcolor;
          offscreen_bitmap.canvas.Font.Color := colors[hcs_editing].fontcolor;
        end
        else
        begin
          offscreen_bitmap.canvas.Brush.Color := colors[hcs_secondary_editing].backgroundcolor;
          offscreen_bitmap.canvas.Font.Color := colors[hcs_secondary_editing].fontcolor;
        end;
      end;

      if currentAddress = next_char_address then
      begin
        char := getChar(currentAddress, lastcharsize);

        if assigned(f_on_character_render) then
          f_on_character_render(self, currentaddress, char);

        {$ifdef USELAZFREETYPE}
        if (not use_original_rendering_system) and (drawer<>nil) then
          drawer.DrawText(char, FTFont,charstart+j*charsize, 2+2*textheight+(i*(textheight+fspace_between_lines)), TColorToFPColor(ColorToRGB(offscreen_bitmap.canvas.Font.Color)), [ftaLeft, ftaTop])
        else
        {$endif}
        offscreen_bitmap.canvas.TextOut(charstart + j * charsize, 2 + 2 * textheight +
          (i * (textheight + fspace_between_lines)), char);

        Inc(next_char_address, lastcharsize);
      end;

      offscreen_bitmap.canvas.Font.Color := colors[hcs_normal].fontcolor;
      offscreen_bitmap.canvas.Brush.Color := colors[hcs_normal].backgroundcolor;

      if isEditing and (currentAddress = selected) then
      begin

        offscreen_bitmap.canvas.Pen.Width := 2;
        offscreen_bitmap.canvas.Pen.Color := cursorcolor;

        if editing_type = hr_byte then
        begin
          {$ifdef USELAZFREETYPE}
          if (not use_original_rendering_system) and (drawer<>nil) then
          begin
            drawer.DrawVertLine(0+bytestart+bytepos*charsize+editing_cursor_pos*charsize, 2+2*textheight+(i*(textheight+fspace_between_lines))+1, 2+2*textheight+(i*(textheight+fspace_between_lines))+textheight-2, colRed);
            drawer.DrawVertLine(1+bytestart+bytepos*charsize+editing_cursor_pos*charsize, 2+2*textheight+(i*(textheight+fspace_between_lines))+1, 2+2*textheight+(i*(textheight+fspace_between_lines))+textheight-2, colRed);
          end
          else
          {$endif}
          offscreen_bitmap.Canvas.Line(1 + bytestart + bytepos * charsize +
            editing_cursor_pos * charsize, 2 + 2 * textheight + (i * (textheight + fspace_between_lines)) +
            1, 1 + bytestart + bytepos * charsize + editing_cursor_pos * charsize, 2 + 2 * textheight +
            (i * (textheight + fspace_between_lines)) + textheight - 2);

        end
        else
        begin
          {$ifdef USELAZFREETYPE}
          if (not use_original_rendering_system) and (drawer<>nil) then
          begin
            drawer.DrawVertLine(0+charstart+j*charsize,2+2*textheight+(i*(textheight+fspace_between_lines))+1,2+2*textheight+(i*(textheight+fspace_between_lines))+textheight-2, colRed);
            drawer.DrawVertLine(1+charstart+j*charsize,2+2*textheight+(i*(textheight+fspace_between_lines))+1,2+2*textheight+(i*(textheight+fspace_between_lines))+textheight-2, colRed);
          end
          else
          {$endif}
          offscreen_bitmap.Canvas.Line(1 + charstart + j * charsize, 2 + 2 * textheight +
            (i * (textheight + fspace_between_lines)) + 1, 1 + charstart + j * charsize, 2 + 2 * textheight +
            (i * (textheight + fspace_between_lines)) + textheight - 2);

        end;

        offscreen_bitmap.canvas.Pen.Width := 1;

      end;

      bytepos := bytepos + 3;
      if DisplayType = dt_byte_dec then
        Inc(bytepos);

      Inc(currentaddress);
      Inc(itemnr);
    end;
  end;

  for i := 0 to seperatorindex - 1 do
  begin
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (drawer<>nil) then
    begin
      drawer.DrawVertLine(bytestart+(seperators[i]+1)*byte_size_without_char-(charsize shr 1),(textheight+fspace_between_lines),mb_canvas.height, colYellow);
      drawer.DrawVertLine(charstart+(seperators[i]+1)*charsize,(textheight+fspace_between_lines),mb_canvas.height, colYellow);
    end
    else
    {$endif}
    begin
      offscreen_bitmap.Canvas.Pen.Color := seperator_color;
      offscreen_bitmap.Canvas.PenPos :=
        point(bytestart + (seperators[i] + 1) * byte_size_without_char - (charsize shr 1),
        (textheight + fspace_between_lines));
      offscreen_bitmap.Canvas.LineTo(bytestart + (seperators[i] + 1) * byte_size_without_char -
        (charsize shr 1), mb_canvas.Height);

      offscreen_bitmap.Canvas.PenPos :=
        point(charstart + (seperators[i] + 1) * charsize, (textheight + fspace_between_lines));
      offscreen_bitmap.Canvas.LineTo(charstart + (seperators[i] + 1) * charsize, mb_canvas.Height);
    end;
  end;

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (drawer<>nil) then
  begin
    drawer.DrawHorizLine(0,textheight*2, charstart+bytesperline*charsize, colBlack);
  end
  else
  {$endif}
  begin
    offscreen_bitmap.Canvas.Pen.Color := toplinecolor;
    offscreen_bitmap.Canvas.PenPos := point(0, textheight * 2);
    offscreen_bitmap.Canvas.LineTo(charstart + bytesperline * charsize, textheight * 2);
  end;

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (IntfImage<>nil) then
  begin
    b:=tbitmap.create();
    b.LoadFromIntfImage(IntfImage);
    offscreen_bitmap.Canvas.Draw(0,0,b);
    b.free;
  end;
  {$endif}

  v_qword := int64(get_q_word_value(SelectionStart, unreadable));
  if not unreadable then
    s := format(': byte: %d word: %d integer: %d int64: %d float:%f double: %f',
      [integer(v_byte), integer(v_word), v_int, v_qword, v_float, v_double])
  else
    s := '';

  if selectionstart = 0 then statusbar.panels[0].Text := ''
  else
  begin
    if selected <> selected2 then
      statusbar.panels[0].Text := format('%.8x - %.8x (%d ' + rs_bytes + ') %s',
        [SelectionStart, SelectionStop, SelectionStop - SelectionStart + 1, s])
    else
      statusbar.panels[0].Text := format('%.8x %s', [SelectionStart, s]);
  end;

  lastrendertime := gettickcount64 - starttime;
end;

procedure t_hex_view.setAddress(a: ptrUint);
begin
  fAddress := a;
  if changelist <> nil then
    changelist.Clear;

  if f_show_diff_hv <> nil then
  begin
    load_memory_region;
    f_show_diff_hv.load_memory_region;

    if f_locked_to = nil then
      f_show_diff_hv.update;
  end;

  if f_locked_to <> nil then
  begin

    f_locked_to.fAddress := f_locked_to.f_locked_to_base_address + (a - f_locked_to_base_address);

    if f_locked_to.changelist <> nil then
      f_locked_to.changelist.Clear;

    f_locked_to.update;

  end;

end;

procedure t_hex_view.hexview_resize(Sender: TObject);
var
  oldsizex, oldsizey: integer;
  seperator_count: integer;
begin
  if use_relative_base then
  begin
    addresswidth := offscreen_bitmap.Canvas.TextWidth('+' + inttohex(fAddress, 8));
  end
  else
  begin
    {$ifdef cpu64}

    if fAddress<ptrUint($100000000) then
      addresswidth:=addresswidthdefault
    else
    begin
      addresswidth:=offscreen_bitmap.Canvas.TextWidth(inttohex(fAddress,8));
      addresswidth:=max(offscreen_bitmap.Canvas.TextWidth(inttohex(fAddress,8)), offscreen_bitmap.Canvas.TextWidth(inttohex(fAddress+totallines*bytesPerLine,8)));
    end;
    {$else}
    addresswidth := addresswidthdefault;
    {$endif}
  end;

  oldsizex := bytesperline;
  oldsizey := totallines;

  bytestart := addresswidth + 8;

  usablewidth := mb_canvas.ClientWidth - addresswidth - 8;

  if flocked_row_size > 0 then
    bytesPerLine := flocked_row_size
  else
    bytesPerLine := (usablewidth div bytesize) and $fffffff8;

  if bytesperline <= 0 then
    bytesperline := 8;

  charstart := bytestart + bytesperline * byte_size_without_char;

  totallines := 1 + (mb_canvas.clientHeight - (2 + textheight * 2)) div (textheight + fspace_between_lines);
  if totallines <= 0 then
    totallines := 1;

  if (oldsizex <> bytesperline) or (oldsizey <> totallines) then
    update;
end;

procedure t_hex_view.update;
var
  old_address_width: integer;
  {$ifdef cpu64}
defaultrange: ptrUint;
  {$endif}
begin

  if offscreen_bitmap <> nil then
  begin
    if offscreen_bitmap.Width < mb_canvas.Width then
      offscreen_bitmap.Width := mb_canvas.Width;

    if offscreen_bitmap.Height < mb_canvas.Width then
      offscreen_bitmap.Height := mb_canvas.Height;

    offscreen_bitmap.Canvas.Brush.Color := colors[hcs_normal].backgroundcolor;
    offscreen_bitmap.Canvas.font.color := colors[hcs_normal].fontcolor;
    offscreen_bitmap.Canvas.FillRect(mb_canvas.ClientRect);

    old_address_width := addresswidth;
    {$ifdef cpu64}
    defaultrange:=UINT_PTR($100000000);
    if fAddress<defaultrange then
      addresswidth:=addresswidthdefault
    else
    begin
      addresswidth:=offscreen_bitmap.Canvas.TextWidth(inttohex(fAddress,8));
      addresswidth:=max(offscreen_bitmap.Canvas.TextWidth(inttohex(fAddress,8)), offscreen_bitmap.Canvas.TextWidth(inttohex(fAddress+totallines*bytesPerLine,8)));
    end;
    {$else}
    addresswidth := addresswidthdefault;
    {$endif}

    if old_address_width <> addresswidth then
      hexview_resize(self);

    load_memory_region;
    update_memory_info;
    render;

    mb_canvas.Repaint;
    lastupdate := gettickcount;
  end;

  if (last_address <> faddress) and assigned(f_on_address_change) then
    f_on_address_change(self, faddress);

  last_address := fAddress;

  if ((lastselection1 <> selected) or (lastselection2 <> selected2)) and
    assigned(f_on_byte_select) then
    f_on_byte_select(self, selected, selected2);

  lastselection1 := selected;
  lastselection2 := selected2;
end;

procedure t_hex_view.on_lost_focus(Sender: TObject);
begin
  self.SetFocus;
end;

procedure t_hex_view.add_to_back_list(address: pointer);
begin
  backlist.Push(address);
end;

function t_hex_view.has_back_list: boolean;
begin
  Result := backlist.Count > 0;
end;

procedure t_hex_view.Back;
begin
  if (backlist.Count > 0) then
    address := qword(backlist.Pop);
end;

function t_hex_view.CanFollow: boolean;
var
  start, stop: ptruint;
begin
  Result := False;
  if hasSelection then
  begin
    get_selection_range(start, stop);
    Result := (stop - start) + display_type_byte_size(fdisplaytype) = processhandler.pointersize;
  end;
end;

procedure t_hex_view.Follow;
var
  gotoaddress: qword;
  x: ptruint;
  {$IFNDEF STANDALONEHV}
  mb: t_memory_browser;
  {$ENDIF}
  psize: integer;
begin
  if canfollow then
  begin

    gotoaddress := 0;

    psize := 1 + getSelectionStart - get_selection_stop;
    if psize < 4 then
      psize := processhandler.pointersize;

    if psize > sizeof(gotoaddress) then
      psize := sizeof(gotoaddress);

    if ReadProcessMemory(processhandle, pointer(getSelectionStart), @gotoaddress, psize, x) then
    begin

      {$IFNDEF STANDALONEHV}
      if ssshift in GetKeyShiftState then
      begin

        memory_browser.Newwindow1.Click;
        mb := t_memory_browser(memory_browsers[memory_browsers.Count - 1]);
        mb.hexview.Address := gotoaddress;
        mb.Show;
      end
      else
      {$ENDIF}
      begin
        backlist.push(pointer(address));

        address := gotoaddress;
        fhas_selection := False;
        isEditing := False;
      end;
    end;
  end;

end;

procedure t_hex_view.mb_paint(Sender: TObject);
var
  cr: Trect;
begin
  cr := mb_canvas.Canvas.ClipRect;
  mb_canvas.Canvas.CopyRect(cr, offscreen_bitmap.Canvas, cr);
end;

procedure t_hex_view.set_hex_font(f: TFont);
begin
  f_hex_font.Assign(f);

  offscreen_bitmap.Canvas.Font.Assign(f_hex_font);
  mb_canvas.Font.Assign(f_hex_font);

  textheight := offscreen_bitmap.Canvas.TextHeight('X?');
  addresswidthdefault := offscreen_bitmap.Canvas.TextWidth('XXXXXXXX');
  {$ifdef USELAZFREETYPE}
  if (FTFont<>nil) then
  begin
    charsize:=ceil(FTFont.TextWidth('X'));
    byteSize:=ceil(FTFont.TextWidth('XX X'));
    byte_size_without_char:=ceil(FTFont.TextWidth('XX '));
  end
  else
  {$endif}
  begin
    charsize := offscreen_bitmap.Canvas.TextWidth('X');
    byteSize := offscreen_bitmap.Canvas.TextWidth('XX X');
    byte_size_without_char := offscreen_bitmap.Canvas.TextWidth('XX ');
  end;

  hexview_resize(self);
  update;
end;

procedure t_hex_view.set_cr3(pa: QWORD);
begin
  f_cr3 := pa;
end;

function t_hex_view.ReadProcessMemory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer;
  nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL;
begin

  if f_cr3 = 0 then
    Result := newkernelhandler.ReadProcessMemory(hProcess, lpBaseAddress, lpBuffer,
      nsize, lpNumberOfBytesRead)
  {$ifdef windows}
  else
    result:=ReadProcessMemoryCR3(f_cr3,lpBaseAddress, lpBuffer, nsize, lpNumberOfBytesRead)
  {$endif}
  ;
end;

function t_hex_view.WriteProcessMemory(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL;
begin
  if f_cr3 = 0 then
    Result := newkernelhandler.WriteProcessMemory(hProcess, lpBaseAddress,
      lpBuffer, nSize, lpNumberOfBytesWritten)
  {$ifdef windows}
  else
    result:=write_process_memory_cr3(f_cr3, lpBaseAddress, lpBuffer, nsize, lpNumberOfBytesWritten)
  {$endif}
  ;
end;

function t_hex_view.VirtualQueryEx(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD;
begin
  if f_cr3 = 0 then
    Result := newkernelhandler.VirtualQueryEx(hProcess, lpAddress, lpBuffer, dwLength)
  {$ifdef windows}
  else
  begin
    if get_page_info_cr3(f_cr3,ptruint(lpAddress), lpBuffer) then
      result:=dwlength
    else
      result:=0;
  end
  {$endif}
  ;
end;

function t_hex_view.get_region_base(address: ptruint): ptruint;
var
  mbi: TMemoryBasicInformation;
  currentstart: ptruint;
begin
  Result := 0;
  if VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi)) = sizeof(mbi) then
  begin
    currentstart := ptruint(mbi.AllocationBase);
    VirtualQueryEx(processhandle, pointer(currentstart), mbi, sizeof(mbi));

    while VirtualQueryEx(processhandle, pointer(mbi.BaseAddress + mbi.RegionSize),
        mbi, sizeof(mbi)) = sizeof(mbi) do
    begin
      if ptruint(mbi.BaseAddress) < currentstart then exit(0);
      if ptruint(mbi.BaseAddress) > address then
        exit(currentstart);

      currentstart := ptruint(mbi.BaseAddress);
    end;

  end;
end;

destructor t_hex_view.Destroy;
begin
  unlock;
  end_difference_view;

  if changelist <> nil then
    FreeAndNil(changelist);

  if verticalscrollbar <> nil then
    FreeAndNil(verticalscrollbar);

  if mb_canvas <> nil then
    FreeAndNil(mb_canvas);

  if offscreen_bitmap <> nil then
    FreeAndNil(offscreen_bitmap);

  if memory_map <> nil then
    FreeAndNil(memory_map);

  inherited Destroy;
end;

constructor t_hex_view.Create(AOwner: TComponent);
var
  sp: TStatusPanel;
  p: TStatusPanel;
begin
  inherited Create(AOwner);

  {$ifdef USELAZFREETYPE}
  if load_ce_free_type_fonts then
  begin
    FTFont:=TFreeTypeFont.Create;
    FTFont.Name:='Courier New';

    IntfImage:=TLazIntfImage.Create(0,0, [riqfRGB]);
    drawer:=TIntfFreeTypeDrawer.Create(IntfImage);
  end;
  {$endif}

  fadetimer := 1000;
  backlist := TStack.Create;

  DoubleBuffered := True;

  memory_map := TMap.Create(ituPtrSize, sizeof(TPageinfo));

  changelist := TChangelist.Create;

  bytes_per_seperator := 8;

  Width := 200;
  Height := 200;

  verticalscrollbar := TScrollBar.Create(self);
  with verticalscrollbar do
  begin
    align := alright;
    kind := sbVertical;
    pagesize := 2;
    position := 50;

    parent := self;
    OnEnter := on_lost_focus;

    OnScroll := scrollBarScroll;
  end;

  f_hex_font := tfont.Create;
  f_hex_font.Charset := DEFAULT_CHARSET;
  f_hex_font.Color := clwindowText;
  {$IFNDEF STANDALONEHV}
  f_hex_font.Height := GetFontData(MainForm.font.handle).Height;
  {$ENDIF}
  if f_hex_font.Height > -13 then
    f_hex_font.Height := -13;

  f_hex_font.Name := 'Courier New';
  f_hex_font.Style := [];

  statusbar := TStatusBar.Create(self);
  statusbar.ParentFont := True;
  statusbar.AutoSize := True;
  statusbar.Name := 'statusbar';
  statusbar.SimplePanel := False;
  statusbar.align := alBottom;
  statusbar.parent := self;
  p := statusbar.Panels.Add;
  p.Text := 'Selection: <none>';
  p.Width := clientwidth + 9000;

  statusbar.font.color := clWindowtext;

  mb_canvas := TPaintbox.Create(self);
  with mb_canvas do
  begin
    align := alClient;
    ParentFont := False;
    Font.Assign(f_hex_font);
    parent := self;
    OnPaint := mb_paint;
    OnMouseDown := mb_canvas_mouse_down;
    OnMouseMove := mb_canvas_mouse_move;
    OnMouseUp := mb_canvas_mouse_up;
    OnMouseWheel := mouse_scroll;
    OnDblClick := mb_canvas_double_click;
  end;

  self.OnResize := hexview_resize;

  offscreen_bitmap := TBitmap.Create;
  offscreen_bitmap.PixelFormat := pf32bit;
  offscreen_bitmap.canvas.font.Assign(f_hex_font);

  textheight := offscreen_bitmap.Canvas.TextHeight('X?');
  addresswidthdefault := offscreen_bitmap.Canvas.TextWidth('XXXXXXXX');

  {$ifdef USELAZFREETYPE}
  if FTFont<>nil then
  begin
    charsize:=ceil(FTFont.TextWidth('X'));
    byteSize:=ceil(FTFont.TextWidth('XX X'));
    byte_size_without_char:=ceil(FTFont.TextWidth('XX '));
  end
  else
  {$endif}
  begin
    charsize := offscreen_bitmap.Canvas.TextWidth('X');
    byteSize := offscreen_bitmap.Canvas.TextWidth('XX X');
    byte_size_without_char := offscreen_bitmap.Canvas.TextWidth('XX ');
  end;

  colors[hcs_normal].backgroundcolor := clBtnFace;
  colors[hcs_normal].fontcolor := clWindowtext;

  colors[hcs_static].backgroundcolor := clBtnFace;
  colors[hcs_static].fontcolor := clGreen;

  colors[hcs_highlighted].backgroundcolor := clBtnFace;
  colors[hcs_highlighted].fontcolor := clRed;

  colors[hcs_editing].backgroundcolor := clHighlight;
  colors[hcs_editing].fontcolor := clHighlighttext;

  colors[hcs_secondary_editing].backgroundcolor := clYellow;
  colors[hcs_secondary_editing].fontcolor := clWindowtext;

  colors[hcs_breakpoint].backgroundcolor := clGreen;
  colors[hcs_breakpoint].fontcolor := clBlack;

  colors[hcs_different].backgroundcolor := clBlue;
  colors[hcs_different].fontcolor := clYellow;

  seperator_color := clYellow;
  cursorColor := clRed;
  toplinecolor := clWindowtext;
  fade_color := clRed;

  update;
end;

end.
