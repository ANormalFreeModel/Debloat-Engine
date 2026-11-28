unit disassemblerviewunit;

{$MODE Delphi}

interface

uses {$ifdef darwin}macport,messages,lcltype,{$endif}
  {$ifdef windows}jwawindows, windows,commctrl,{$endif}
  SysUtils, LCLIntf, Forms, Classes, Controls, ComCtrls, StdCtrls, ExtCtrls, symbolhandler,
  cefuncproc, NewKernelHandler, Graphics, disassemblerviewlinesunit, disassembler,
  Math, lmessages, Menus, DissectCodeThread, tcclib

  {$ifdef USELAZFREETYPE}
     ,cefreetype,FPCanvas, EasyLazFreeType, LazFreeTypeFontCollection, LazFreeTypeIntfDrawer,
     LazFreeTypeFPImageDrawer, IntfGraphics, fpimage, graphtype
  {$endif}
  , betterControls, Contnrs;

type
  t_showjumpline_state = (jls_all, jls_only_within_range);

type
  t_disassembler_selection_change_event = procedure(Sender: TObject;
    address, address2: ptruint) of object;

type
  t_disassembler_extra_line_render = function(Sender: TObject; Address: ptruint;
    above_instruction: boolean; selected: boolean; var x: integer;
    var y: integer): TRasterImage of object;

type
  t_disassembler_view_override_callback = procedure(address: ptruint;
    var addressstring: string; var bytestring: string; var opcode_string: string;
    var parameterstring: string; var special_string: string) of object;

type
  t_disassemblerview = class(TPanel)
  private
    statusinfo: TPanel;
    statusinfolabel: TLabel;
    header: THeaderControl;
    previous_comments_tab_width: integer;

    scrollbox: TScrollbox;
    verticalscrollbar: TScrollbar;
    disassemble_description: TPanel;

    dis_canvas: TPaintbox;
    isUpdating: boolean;

    f_totalvisibledisassemblerlines: integer;
    disassemblerlines: TList;

    offscreen_bitmap: TBitmap;

    lastselected1, lastselected2: ptruint;

    f_selected_address: ptrUint;
    f_selected_address2: ptrUint;
    f_top_address: ptrUint;

    f_top_subline: integer;

    f_show_jumplines: boolean;
    f_showjumpline_state: t_showjumpline_state;

    f_center_on_address_change_outside_view: boolean;

    lastupdate: dword;
    destroyed: boolean;

    fOnSelectionChange: t_disassembler_selection_change_event;
    f_on_extra_line_render: t_disassembler_extra_line_render;

    fspace_above_lines: integer;
    fspace_below_lines: integer;
    fjl_thickness: integer;
    fjl_spacing: integer;

    fhidefocusrect: boolean;

    scrolltimer: ttimer;

    f_on_disassembler_view_override: t_disassembler_view_override_callback;

    f_cr3: qword;
    f_current_disassembler: t_disassembler;

    f_use_relative_base: boolean;
    f_relative_base: ptruint;

    procedure update_scrollbox;
    procedure scrollboxResize(Sender: TObject);

    procedure scrollUp(Sender: TObject);
    procedure scrollDown(Sender: TObject);
    procedure updateScroller(speed: integer);
    procedure scrollbar_change(Sender: TObject);
    procedure scrollbar_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure scrollBarScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: integer);

    procedure header_section_resize(HeaderControl: TCustomHeaderControl; Section: THeaderSection);
    procedure header_section_track(HeaderControl: TCustomHeaderControl;
      Section: THeaderSection; Width: integer; State: TSectionTrackState);

    procedure on_lost_focus(Sender: TObject);
    procedure mouse_scroll(Sender: TObject; Shift: TShiftState; WheelDelta: integer;
      MousePos: TPoint; var Handled: boolean);
    procedure dis_canvas_paint(Sender: TObject);
    procedure dis_canvas_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure dis_canvas_mouse_move(Sender: TObject; Shift: TShiftState; X, Y: integer);
    procedure set_original_popup_menu(p: Tpopupmenu);
    function get_original_popup_menu: Tpopupmenu;
    procedure set_selected_address(address: ptrUint);
    procedure set_selected_address2(address: ptrUint);
    procedure set_top_address(address: ptrUint);
    function getOnDblClick: TNotifyEvent;
    procedure setOnDblClick(x: TNotifyEvent);
    procedure render_jump_lines;
    procedure set_jump_lines(state: boolean);
    procedure set_jumpline_state(state: t_showjumpline_state);
    procedure synchronize_disassembler;
    procedure status_info_label_copy(Sender: TObject);

    procedure set_cr3(pa: QWORD);

    function get_selection_size: integer;
    procedure set_selection_size(s: integer);

  protected
    backlist: TStack;
    goingback: boolean;
    procedure handle_special_key(key: word);
    procedure WndProc(var msg: TMessage); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoAutoSize; override;

  published
    property OnKeyDown;
    property OnDblClick: TNotifyEvent read getOnDblClick write setOnDblClick;

  public
    colors: t_disassembler_view_colors;
    jl_call_color: TColor;
    jl_conditional_jump_color: TColor;
    jl_un_conditional_jump_color: TColor;
    status_error_color: TColor;

    last_form_active_event: qword;

    {$ifdef USELAZFREETYPE}
    FTFont: TFreeTypeFont;
    ft_fontb: TFreeTypeFont;
    IntfImage: TLazIntfImage;
    drawer: TIntfFreeTypeDrawer;
    {$endif}

    procedure GoBack;
    function has_back_list: boolean;

    procedure do_disassembler_view_line_override(address: ptruint;
      var addressstring: string; var bytestring: string; var opcode_string: string;
      var parameterstring: string; var special_string: string);

    procedure reinitialize;

    procedure BeginUpdate;
    procedure EndUpdate;
    procedure Update; override;
    procedure set_comments_tab(state: boolean);

    function getheaderWidth(headerid: integer): integer;
    procedure setheaderWidth(headerid: integer; size: integer);

    property Totalvisibledisassemblerlines: integer read f_totalvisibledisassemblerlines;

    procedure getDefaultColors(var c: t_disassembler_view_colors);

    function get_disassembler_line_at_point(p: tpoint): t_disassembler_line;
    function get_referenced_by_line_at_pos(p: tpoint): ptruint;
    function get_source_code_at_pos(p: tpoint): p_line_number_info;
    function client_to_canvas(p: tpoint): TPoint;

    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property hide_focus_rect: boolean read fhidefocusrect write fhidefocusrect;
    property space_above_lines: integer read fspace_above_lines write fspace_above_lines;
    property space_below_lines: integer read fspace_below_lines write fspace_below_lines;
    property jl_thickness: integer read fjl_thickness write fjl_thickness;
    property jl_spacing: integer read fjl_spacing write fjl_spacing;
    property show_jumplines: boolean read f_show_jumplines write set_jump_lines;
    property show_jumpline_state: t_showjumpline_state
      read f_showjumpline_state write set_jumpline_state;
    property top_address: ptrUint read f_top_address write set_top_address;
    property selected_address: ptrUint read f_selected_address write set_selected_address;
    property selected_address2: ptrUint read f_selected_address2 write set_selected_address2;
    property OnSelectionChange: t_disassembler_selection_change_event
      read fOnSelectionChange write fOnSelectionChange;
    property PopupMenu: TPopupMenu read get_original_popup_menu write set_original_popup_menu;
    property Osb: TBitmap read offscreen_bitmap;
    property on_extra_line_render: t_disassembler_extra_line_render
      read f_on_extra_line_render write f_on_extra_line_render;
    property on_disassembler_view_override: t_disassembler_view_override_callback
      read f_on_disassembler_view_override write f_on_disassembler_view_override;
    property CR3: qword read f_cr3 write set_cr3;
    property current_disassembler: t_disassembler read f_current_disassembler;
    property SelectionSize: integer read get_selection_size write set_selection_size;

    property relative_base: ptruint read f_relative_base write f_relative_base;
    property use_relative_base: boolean read f_use_relative_base write f_use_relative_base;
    property center_on_address_change_outside_view: boolean
      read f_center_on_address_change_outside_view write f_center_on_address_change_outside_view;
  end;

implementation

uses ProcessHandlerUnit, Parsers, Clipbrd, Globals;

resourcestring
  rs_debug_symbols_are_being_loaded = 'Debug symbols are being loaded (%d %% (%s))';
  rs_symbols_are_being_loaded = 'Symbols are being loaded (%d %%)';
  rs_structures_are_being_parsed = 'Structures are being parsed';
  rs_extended_debug_info_is_loaded = 'Extended debug info is being loaded (%d %%)';
  rs_please_open_a_process_first = 'Please open a process first';
  rs_address = 'Address';
  rs_bytes = 'Bytes';
  rs_opcode = 'Opcode';
  rsComment = 'Comment';
  rs_copy = 'Copy';

procedure t_disassemblerview.do_disassembler_view_line_override(address: ptruint;
  var addressstring: string; var bytestring: string; var opcode_string: string;
  var parameterstring: string; var special_string: string);
var
  i: integer;
begin
  if assigned(f_on_disassembler_view_override) then
    f_on_disassembler_view_override(address, addressstring, bytestring,
      opcode_string, parameterstring, special_string);
end;

procedure t_disassemblerview.set_original_popup_menu(p: Tpopupmenu);
begin
  inherited popupmenu := p;
end;

function t_disassemblerview.get_original_popup_menu: Tpopupmenu;
begin
  Result := inherited popupmenu;
end;

procedure t_disassemblerview.set_jumpline_state(state: t_showjumpline_state);
begin
  f_showjumpline_state := state;
  update;
end;

procedure t_disassemblerview.set_jump_lines(state: boolean);
begin
  f_show_jumplines := state;
  update;
end;

function t_disassemblerview.getOnDblClick: TNotifyEvent;
begin
  if dis_canvas <> nil then
    Result := dis_canvas.OnDblClick
  else
    Result := nil;
end;

procedure t_disassemblerview.setOnDblClick(x: TNotifyEvent);
begin
  if dis_canvas <> nil then
    dis_canvas.OnDblClick := x;
end;

function t_disassemblerview.getheaderWidth(headerid: integer): integer;
begin
  if header <> nil then
    Result := header.Sections[headerid].Width
  else
    Result := 0;
end;

procedure t_disassemblerview.setheaderWidth(headerid: integer; size: integer);
begin
  if header <> nil then
    header.Sections[headerid].Width := size;
end;

procedure t_disassemblerview.set_comments_tab(state: boolean);
begin
  if header <> nil then
  begin
    if not state then
    begin
      previous_comments_tab_width := header.Sections[3].Width;
      header.Sections[3].MinWidth := 0;
      header.Sections[3].Width := 0;
      header.Sections[3].MaxWidth := 0;
    end
    else
    begin
      header.Sections[3].MaxWidth := 10000;
      if previous_comments_tab_width > 0 then
        header.Sections[3].Width := previous_comments_tab_width;

      header.Sections[3].MinWidth := 5;
    end;

    update;
    header_section_resize(header, header.Sections[3]);
  end;
end;

procedure t_disassemblerview.set_top_address(address: ptrUint);
begin
  f_top_address := address;
  f_selected_address := address;
  f_selected_address2 := address;
  update;
end;

procedure t_disassemblerview.set_selected_address2(address: ptrUint);
begin

  f_selected_address2 := address;
  update;
end;

procedure t_disassemblerview.set_selected_address(address: ptrUint);
var
  i: integer;
  found: boolean;

  viewchanged: boolean;
  Count: integer;
begin
  if (f_selected_address <> 0) and (f_selected_address <> address) and (not goingback) then
    backlist.Push(pointer(f_selected_address));

  f_selected_address := address;
  f_selected_address2 := address;

  viewchanged := False;

  if (f_totalvisibledisassemblerlines > 1) and
    (InRangeX(f_selected_address, t_disassembler_line(disassemblerlines[0]).address,
    t_disassembler_line(disassemblerlines[f_totalvisibledisassemblerlines - 2]).address)) then
  begin

    found := False;
    for i := 0 to f_totalvisibledisassemblerlines - 1 do
      if address = t_disassembler_line(disassemblerlines[i]).address then
      begin
        found := True;
        break;
      end;

    if not found then
    begin
      f_top_address := address;
      f_top_subline := 0;
      viewchanged := True;
    end;

  end else
  begin
    f_top_address := address;
    f_top_subline := 0;
    viewchanged := True;
  end;

  if f_center_on_address_change_outside_view and viewchanged then
  begin
    BeginUpdate;
    Count := 0;
    repeat
      f_top_address := f_top_address - 1;
      update;
      Inc(Count);
    until (t_disassembler_line(disassemblerlines[f_totalvisibledisassemblerlines div 2]).Address = address) or (t_disassembler_line(disassemblerlines[f_totalvisibledisassemblerlines - 1]).Address < address) or (Count > 1000);

    if (t_disassembler_line(disassemblerlines[f_totalvisibledisassemblerlines - 1]).Address < address) or (Count > 1000) then
      f_top_address := address;

    EndUpdate;
  end;

  update;
end;

function t_disassemblerview.get_selection_size: integer;
var
  lastaddr: ptruint;
  d: t_disassembler;
begin
  d := t_disassembler.Create;
  lastaddr := max(f_selected_address2, f_selected_address);
  d.disassemble(lastaddr);
  d.Free;

  Result := lastaddr - min(f_selected_address2, f_selected_address);
end;

procedure t_disassemblerview.set_selection_size(s: integer);
var
  First: ptruint;
  last: ptruint;
  current: ptruint;
  stop: ptruint;
  d: t_disassembler;
begin
  First := min(f_selected_address2, f_selected_address);
  f_selected_address := First;

  current := First;
  stop := First + s;

  d := t_disassembler.Create;
  while current < stop do
  begin
    f_selected_address2 := current;
    d.disassemble(current);
  end;
  d.Free;

  update;
end;

procedure t_disassemblerview.GoBack;
begin
  if has_back_list then
  begin
    goingback := True;
    set_selected_address(ptruint(backlist.Pop));
    goingback := False;
  end;
end;

function t_disassemblerview.has_back_list: boolean;
begin
  Result := backlist.Count > 0;
end;

procedure t_disassemblerview.mouse_scroll(Sender: TObject; Shift: TShiftState;
  WheelDelta: integer; MousePos: TPoint; var Handled: boolean);
var
  pos: integer;
begin

  pos := 0;
  if wheelDelta > 0 then
    scrollBarScroll(Sender, scLineUp, pos)
  else
    scrollBarScroll(Sender, scLineDown, pos);

end;

procedure t_disassemblerview.handle_special_key(key: word);
var
  i: integer;
  shiftispressed: boolean;
begin

  beginupdate;

  shiftispressed := GetBit(15, GetKeyState(VK_SHIFT)) = 1;

  case key of
    VK_UP:
    begin
      f_selected_address := previous_opcode(f_selected_address);
      if (f_selected_address < f_top_address) then
        f_top_address := f_selected_address;
    end;

    VK_DOWN:
    begin
      disassemble(f_selected_address);
      if (f_totalvisibledisassemblerlines - 2) > 0 then
      begin
        if (f_selected_address >= t_disassembler_line(
          disassemblerlines[f_totalvisibledisassemblerlines - 2]).address) then
        begin
          disassemble(f_top_address);
          update;
          f_selected_address := t_disassembler_line(
            disassemblerlines[f_totalvisibledisassemblerlines - 2]).address;
        end;
      end;

    end;

    VK_LEFT:
      Dec(f_top_address);

    VK_RIGHT:
      Inc(f_top_address);

    vk_prior:
    begin
      if f_selected_address > t_disassembler_line(disassemblerlines[0]).address then
        f_selected_address := t_disassembler_line(disassemblerlines[0]).address
      else
      begin
        for i := 0 to f_totalvisibledisassemblerlines - 2 do
          f_top_address := previous_opcode(f_top_address);
        f_selected_address := 0;

        update;
        f_selected_address := t_disassembler_line(disassemblerlines[0]).address;
      end;
    end;

    vk_next:
    begin
      if f_selected_address < t_disassembler_line(
        disassemblerlines[f_totalvisibledisassemblerlines - 2]).address then
        f_selected_address := t_disassembler_line(
          disassemblerlines[f_totalvisibledisassemblerlines - 2]).address
      else
      begin
        f_top_address := t_disassembler_line(
          disassemblerlines[f_totalvisibledisassemblerlines - 2]).address;
        f_selected_address := 0;
        update;
        f_selected_address := t_disassembler_line(
          disassemblerlines[f_totalvisibledisassemblerlines - 2]).address;

      end;
    end;

  end;

  if not shiftispressed then
    f_selected_address2 := f_selected_address;

  endupdate;
end;

procedure t_disassemblerview.WndProc(var msg: TMessage);
{$ifdef cpu64}
type
  twm_key2 = record
    Msg: dword;
    filler: dword;
    CharCode: Word;
    Unused: Word;
    KeyData: Longint;
    Result: LRESULT;
  end;
var
    y: ^twm_key2;
    x: twm_key2;
{$else}
var
  y: ^TWMKey;
  x: TWMKey;
{$endif}
begin
  y := @msg;
  x := y^;

  if msg.Msg = CN_KEYDOWN then
  begin

    case x.CharCode of
      VK_LEFT,
      VK_RIGHT,
      VK_UP,
      VK_DOWN,
      VK_NEXT,
      VK_PRIOR,
      VK_HOME,
      VK_END: handle_special_key(x.CharCode);

      else
        inherited WndProc(msg);
    end;
  end else
    inherited WndProc(msg);
end;

procedure t_disassemblerview.DoEnter;
begin
  inherited DoEnter;
  update;
end;

procedure t_disassemblerview.DoExit;
begin
  inherited DoExit;
  update;
end;

procedure t_disassemblerview.DoAutoSize;
begin
  DisableAutoSizing;
  disassemble_description.ClientHeight := disassemble_description.Canvas.TextHeight('GgXxYj') + 4;
  header.Height := Canvas.TextHeight('GgXxyJjlL') + 4;

  disassemble_description.Font.Height := GetFontData(font.Handle).Height;

  EnableAutoSizing;
  inherited DoAutoSize;
end;

procedure t_disassemblerview.dis_canvas_mouse_move(Sender: TObject;
  Shift: TShiftState; X, Y: integer);
var
  timepassed: qword;
begin
  timepassed := gettickcount64 - last_form_active_event;
  if timepassed >= 50 then
  begin
    if ssLeft in shift then
      dis_canvas.OnMouseDown(self, mbleft, shift, x, y);
  end
  else
  begin

  end;
end;

procedure t_disassemblerview.dis_canvas_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  i: integer;
  found: boolean;
  line: t_disassembler_line;
begin
  if not Focused then SetFocus;

  if (y < 0) or (y > dis_canvas.Height) then exit;

  line := nil;
  found := False;
  for i := 0 to f_totalvisibledisassemblerlines - 1 do
  begin
    line := disassemblerlines[i];
    if (y >= line.getTop) and (y < (line.getTop + line.getHeight)) then
    begin

      found := True;
      break;
    end;
  end;
  if (line = nil) or (not found) then exit;

  if line.address <> f_selected_address then
  begin

    f_selected_address := line.address;

    if not (ssShift in shift) then
      f_selected_address2 := f_selected_address;
  end;

  update;
end;

procedure t_disassemblerview.dis_canvas_paint(Sender: TObject);
var
  cr: Trect;
begin
  cr := dis_canvas.Canvas.ClipRect;
  dis_canvas.Canvas.CopyRect(cr, offscreen_bitmap.Canvas, cr);
end;

procedure t_disassemblerview.render_jump_lines;
var
  currentline, linex: t_disassembler_line;
  i, j: integer;
  address: ptrUint;

  found: boolean;
  trianglesize: integer;
  jumplineoffset: integer;
begin
  if f_totalvisibledisassemblerlines = 0 then exit;

  trianglesize := t_disassembler_line(disassemblerlines[0]).defaultHeight div 4;
  jumplineoffset := trianglesize;

  found := False;

  for i := 0 to f_totalvisibledisassemblerlines - 1 do
  begin
    currentline := disassemblerlines[i];
    if currentline.is_jump_or_call(address) then
    begin
      for j := 0 to f_totalvisibledisassemblerlines - 1 do
      begin
        linex := disassemblerlines[j];
        if linex.address = address then
        begin
          currentline.draw_jumpline_to(linex.instruction_center, jumplineoffset);
          found := True;
          break;
        end else
        if (j > 0) and (linex.address > address) and
          (t_disassembler_line(disassemblerlines[j - 1]).address < address) then
        begin
          currentline.draw_jumpline_to(linex.gettop, jumplineoffset);
          found := True;
          break;
        end;

      end;

      if f_showjumpline_state = jls_all then
      begin
        if not found then
        begin

          if currentline.address > address then
          begin

            currentline.draw_jumpline_to(0, jumplineoffset, False);
          end
          else
          begin

            currentline.draw_jumpline_to(offscreen_bitmap.Height - 1, jumplineoffset, False);
          end;
        end;
      end;

      Inc(jumplineoffset, jl_spacing);
    end;
  end;
end;

procedure t_disassemblerview.synchronize_disassembler;
begin
  visible_disassembler.showmodules := symhandler.showModules;
  visible_disassembler.showsymbols := symhandler.showsymbols;
  visible_disassembler.showsections := symhandler.showsections;

  f_current_disassembler.showmodules := symhandler.showModules;
  f_current_disassembler.showsymbols := symhandler.showsymbols;
  f_current_disassembler.showsections := symhandler.showsections;
  f_current_disassembler.is64bitOverride := visible_disassembler.is64bitOverride;

  if visible_disassembler.architecture <> f_current_disassembler.architecture then
    OutputDebugString('Architecture changed');

  f_current_disassembler.architecture := visible_disassembler.architecture;
end;

procedure t_disassemblerview.status_info_label_copy(Sender: TObject);
begin
  Clipboard.AsText := statusinfolabel.Caption;
end;

function t_disassemblerview.client_to_canvas(p: tpoint): TPoint;
begin

  Result := p;
  Dec(Result.y, dis_canvas.top + scrollbox.top);
end;

function t_disassemblerview.get_referenced_by_line_at_pos(p: tpoint): ptruint;
var
  cp: tpoint;
  d: t_disassembler_line;
  y: integer;
begin
  Result := 0;
  cp := client_to_canvas(p);
  d := get_disassembler_line_at_point(p);
  if d <> nil then
    Result := d.get_referenced_by_address(cp.y - d.top);
end;

function t_disassemblerview.get_source_code_at_pos(p: tpoint): p_line_number_info;
var
  cp: tpoint;
  d: t_disassembler_line;
  y: integer;
begin
  Result := nil;
  cp := client_to_canvas(p);
  d := get_disassembler_line_at_point(p);
  if d <> nil then
    Result := d.get_source_code(cp.y - d.top);
end;

function t_disassemblerview.get_disassembler_line_at_point(p: tpoint): t_disassembler_line;
var
  cp: tpoint;
  i: integer;
begin

  Result := nil;
  cp := client_to_canvas(p);

  if cp.y >= 0 then
  begin
    for i := 0 to disassemblerlines.Count - 1 do
      if InRange(cp.y, t_disassembler_line(disassemblerlines[i]).top,
        t_disassembler_line(disassemblerlines[i]).top + t_disassembler_line(
        disassemblerlines[i]).Height) then
      begin
        Result := t_disassembler_line(disassemblerlines[i]);
        exit;
      end;
  end;
end;

procedure t_disassemblerview.update;
var
  currenttop: integer;
  i: integer;
  currentline: t_disassembler_line;
  currentAddress: ptrUint;

  selstart, selstop: ptrUint;
  description: string;
  x: ptrUint;

  {$ifdef USELAZFREETYPE}
  b: tbitmap;
  {$endif}
begin
  inherited update;

  if destroyed then exit;

  synchronize_disassembler;

  begin
    if (symhandler.parsingdebuginfo or symhandler.loading_extended_data or
      symhandler.parsing_structures or (not symhandler.isloaded)) and (not symhandler.haserror) then
    begin
      if processid > 0 then
      begin

        if symhandler.parsingdebuginfo then
        begin
          statusinfolabel.Caption :=
            format(rs_debug_symbols_are_being_loaded, [symhandler.progress, symhandler.current_module]);
        end
        else
        if symhandler.loading_extended_data then
        begin
          statusinfolabel.Caption :=
            format(rs_extended_debug_info_is_loaded, [symhandler.extended_data_progess]);
        end
        else
        if symhandler.parsing_structures then
          statusinfolabel.Caption := rs_structures_are_being_parsed
        else
          statusinfolabel.Caption := format(rs_symbols_are_being_loaded, [symhandler.progress]);
      end
      else
        statusinfolabel.Caption := rs_please_open_a_process_first;

    end
    else
    begin
      if symhandler.haserror then
        statusinfolabel.Font.Color := status_error_color
      else
        statusinfolabel.Font.Color := clWindowText;

      statusinfolabel.Caption := AnsiToUtf8(symhandler.get_name_from_address(
        top_address, symhandler.showsymbols, symhandler.showmodules, symhandler.showsections,
        nil, nil, 8, False));
    end;

    if dis_canvas.Width > scrollbox.HorzScrollBar.Range then
      offscreen_bitmap.Width := dis_canvas.Width
    else
      offscreen_bitmap.Width := scrollbox.HorzScrollBar.Range;
    offscreen_bitmap.Height := dis_canvas.Height;

    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (drawer<>nil) then
    begin
      if (IntfImage.Width<>offscreen_bitmap.width) or (IntfImage.Height<>offscreen_bitmap.Height) then
        IntfImage.SetSize(offscreen_bitmap.width, offscreen_bitmap.height);

      drawer.FillPixels(TColorToFPColor(ColorToRGB(clBtnFace)));
    end
    else
    {$endif}
    begin
      offscreen_bitmap.Canvas.Brush.Color := clBtnFace;
      offscreen_bitmap.Canvas.FillRect(rect(0, 0, offscreen_bitmap.Width, offscreen_bitmap.Height));
    end;

    currenttop := -f_top_subline;
    i := 0;

    currentAddress := f_top_address;
    selstart := minX(f_selected_address, f_selected_address2);
    selstop := maxX(f_selected_address, f_selected_address2);

    offscreen_bitmap.Canvas.Font := font;

    while currenttop < offscreen_bitmap.Height do
    begin
      while i >= disassemblerlines.Count do
        disassemblerlines.Add(t_disassembler_line.Create(self, offscreen_bitmap,
          header.Sections, @colors));

      currentline := disassemblerlines[i];

      currentline.renderLine(currentAddress, currenttop, InRangeX(currentAddress, selStart, selStop),
        currentAddress = f_selected_address, fspace_above_lines, fspace_below_lines);

      Inc(currenttop, currentline.getHeight);
      Inc(i);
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

    f_totalvisibledisassemblerlines := i;

    x := f_selected_address;

    disassemble(x, description);
    if disassemble_description.Caption <> description then
      disassemble_description.Caption := description;

    if show_jumplines then
      render_jump_lines;

    if not isupdating then
      dis_canvas.Repaint;

    lastupdate := gettickcount;

  end;

  if assigned(fOnSelectionChange) then
  begin

    if (lastselected1 <> f_selected_address) or (lastselected2 <> f_selected_address2) then
      fOnSelectionChange(self, f_selected_address, f_selected_address2);
  end;

  lastselected1 := f_selected_address;
  lastselected2 := f_selected_address2;

end;

procedure t_disassemblerview.reinitialize;
var
  i: integer;
begin
  f_totalvisibledisassemblerlines := 0;
  if disassemblerlines <> nil then
  begin
    for i := 0 to disassemblerlines.Count - 1 do
      t_disassembler_line(disassemblerlines[i]).Free;

    disassemblerlines.Clear;
  end;

end;

procedure t_disassemblerview.BeginUpdate;
begin
  isUpdating := True;
end;

procedure t_disassemblerview.EndUpdate;
begin
  isUpdating := False;
  update;
end;

procedure t_disassemblerview.update_scrollbox;
var
  x: integer;
begin
  scrollbox.OnResize := nil;

  x := (header.Sections[header.Sections.Count - 1].Left +
    header.Sections[header.Sections.Count - 1].Width);

  header.Width := max(x, scrollbox.ClientWidth);
  dis_canvas.Width := max(x, scrollbox.ClientWidth);

  dis_canvas.Height := scrollbox.ClientHeight - header.Height;

  scrollbox.VertScrollBar.Visible := False;

  scrollbox.HorzScrollBar.Range := (x + scrollbox.HorzScrollBar.Page) - scrollbox.clientwidth;
  scrollbox.HorzScrollBar.Visible := True;

  update;

  scrollbox.OnResize := scrollboxResize;
end;

procedure t_disassemblerview.scrollboxResize(Sender: TObject);
begin
  update_scrollbox;
end;

procedure t_disassemblerview.scrollbar_change(Sender: TObject);
begin
  update;
end;

procedure t_disassemblerview.scrollbar_key_down(Sender: TObject; var Key: word;
  Shift: TShiftState);
begin
  GetFocus;
end;

procedure t_disassemblerview.scrollUp(Sender: TObject);
var
  i: integer;
  pos: integer;
begin
  beginupdate;

  pos := verticalscrollbar.Position;
  for i := 0 to floor(power(abs(pos - 50), 0.5)) do
  begin
    scrollBarScroll(nil, scLineUp, pos);
    update;
  end;

  EndUpdate;
end;

procedure t_disassemblerview.scrollDown(Sender: TObject);
var
  i: integer;
  pos: integer;
begin
  beginupdate;

  pos := verticalscrollbar.Position;
  for i := 0 to floor(power(abs(pos - 50), 0.5)) do
  begin
    scrollBarScroll(nil, scLineDown, pos);
    update;
  end;

  EndUpdate;
end;

procedure t_disassemblerview.updateScroller(speed: integer);
begin
  if (speed <> 0) then
  begin
    if scrolltimer = nil then
      scrolltimer := ttimer.Create(self);

    scrolltimer.Interval := 10 + 100 - (abs(speed) * (100 div 50));

    if speed < 0 then
      scrolltimer.OnTimer := scrollUp
    else
      scrolltimer.OnTimer := scrollDown;

    scrolltimer.Enabled := True;
  end
  else
  begin
    if scrolltimer <> nil then
      scrolltimer.Enabled := False;

  end;

end;

procedure t_disassemblerview.scrollBarScroll(Sender: TObject; ScrollCode: TScrollCode;
  var ScrollPos: integer);
var
  x: integer;
  found: boolean;
  temp: string;
  delta: integer;
  i: integer;

  dl: t_disassembler_line;
  shiftispressed: boolean;
begin
  if Sender <> nil then
    beginupdate;

  if scrollcode = sctrack then
  begin
    delta := scrollpos - 50;
    updatescroller(delta);
    endupdate;
    exit;
  end;

  shiftispressed := GetBit(15, GetKeyState(VK_SHIFT)) = 1;

  case scrollcode of
    scLineUp:
    begin
      if shiftispressed then
        f_top_address := f_top_address - 1
      else
      begin
        dl := t_disassembler_line(disassemblerlines[0]);

        Dec(f_top_subline, dl.defaultHeight);
        if f_top_subline < 0 then
        begin
          f_top_address := previous_opcode(f_top_address);

          update;

          dl := t_disassembler_line(disassemblerlines[0]);
          Inc(f_top_subline, dl.Height);
          if f_top_subline < 0 then
            f_top_subline := 0;

        end;
      end;
    end;

    scLineDown:
    begin
      found := False;

      if shiftispressed then
        f_top_address := f_top_address + 1
      else
      if f_totalvisibledisassemblerlines > 0 then
      begin
        dl := t_disassembler_line(disassemblerlines[0]);
        Inc(f_top_subline, dl.defaultHeight);

        if f_top_subline >= dl.Height then
        begin
          for x := 0 to f_totalvisibledisassemblerlines - 1 do
            if f_top_address <> t_disassembler_line(disassemblerlines[x]).address then
            begin
              f_top_address := t_disassembler_line(disassemblerlines[x]).address;
              found := True;
              break;
            end;

          if not found then
            disassemble(f_top_address, temp);

          f_top_subline := f_top_subline mod dl.defaultHeight;
        end;
      end;
    end;

    scPageDown:
    begin
      if t_disassembler_line(disassemblerlines[f_totalvisibledisassemblerlines - 1]).address = f_top_address then
      begin
        for x := 0 to f_totalvisibledisassemblerlines - 1 do
          disassemble(f_top_address, temp);
      end
      else
        f_top_address := t_disassembler_line(disassemblerlines[f_totalvisibledisassemblerlines - 1]).address;

      f_top_subline := 0;
    end;

    scPageUp:
    begin
      for x := 0 to f_totalvisibledisassemblerlines - 2 do
        f_top_address := previous_opcode(f_top_address);

      f_top_subline := 0;
    end;

    scEndScroll:
    begin
      scrollpos := 50;
      updatescroller(0);
    end;

  end;

  if Sender <> nil then
  begin
    scrollpos := 50;

    endupdate;
    SetFocus;
  end;
end;

procedure t_disassemblerview.header_section_track(HeaderControl: TCustomHeaderControl;
  Section: THeaderSection; Width: integer; State: TSectionTrackState);
begin
  update_scrollbox;
end;

procedure t_disassemblerview.header_section_resize(HeaderControl: TCustomHeaderControl;
  Section: THeaderSection);
begin
  update_scrollbox;
end;

procedure t_disassemblerview.on_lost_focus(Sender: TObject);
begin
  self.SetFocus;
end;

procedure t_disassemblerview.set_cr3(pa: QWORD);
begin
  {$ifdef windows}
  if pa=f_cr3 then exit;

  if f_current_disassembler<>visible_disassembler then
    freeAndNil(f_current_disassembler);

  if pa<>0 then
  begin
    f_current_disassembler:=TCR3Disassembler.Create;
    TCR3Disassembler(f_current_disassembler).CR3:=pa;
    f_current_disassembler.syntaxhighlighting:=true;
  end
  else
  begin
    if MainThreadID=GetCurrentThreadId then
      f_current_disassembler:=visible_disassembler
    else
    begin
      f_current_disassembler:=t_disassembler.Create;
      f_current_disassembler.syntaxhighlighting:=true;
    end;
  end;

  f_cr3:=pa;
  {$endif}

  update;
end;

destructor t_disassemblerview.Destroy;
begin
  destroyed := True;

  if backlist <> nil then
    FreeAndNil(backlist);

  reinitialize;
  if disassemblerlines <> nil then
    FreeAndNil(disassemblerlines);

  if offscreen_bitmap <> nil then
    FreeAndNil(offscreen_bitmap);

  if dis_canvas <> nil then
    FreeAndNil(dis_canvas);

  if header <> nil then
    FreeAndNil(header);

  if scrollbox <> nil then
    FreeAndNil(scrollbox);

  if disassemble_description <> nil then
    FreeAndNil(disassemble_description);

  if statusinfolabel <> nil then
    FreeAndNil(statusinfolabel);

  if statusinfo <> nil then
    FreeAndNil(statusinfo);

  if (f_current_disassembler <> nil) and (f_current_disassembler <> visible_disassembler) then
    FreeAndNil(f_current_disassembler);

  inherited Destroy;
end;

constructor t_disassemblerview.Create(AOwner: TComponent);
var
  emptymenu: TPopupMenu;
  mi: TMenuItem;
begin
  inherited Create(AOwner);

  backlist := TStack.Create;

  if MainThreadID = GetCurrentThreadId then
    f_current_disassembler := visible_disassembler
  else
  begin
    f_current_disassembler := t_disassembler.Create;
    f_current_disassembler.syntaxhighlighting := True;
  end;

  {$ifdef USELAZFREETYPE}
  if load_ce_free_type_fonts then
  begin
    FTFont:=TFreeTypeFont.Create;
    FTFont.Name:='Courier New';

    ft_fontb:=TFreeTypeFont.Create;
    ft_fontb.Name:='Courier New';
    ft_fontb.Style:=[ftsBold];
    ft_fontb.Hinted:=false;

    IntfImage:=TLazIntfImage.Create(0,0, [riqfRGB]);
    drawer:=TIntfFreeTypeDrawer.Create(IntfImage);
  end;
  {$endif}

  jl_spacing := 2;
  jl_thickness := 1;

  emptymenu := TPopupMenu.Create(self);

  tabstop := True;
  DoubleBuffered := True;
  AutoSize := False;

  statusinfo := tpanel.Create(self);
  with statusinfo do
  begin
    autosize := True;
    ParentFont := True;
    align := alTop;
    bevelInner := bvLowered;

    parent := self;
    PopupMenu := emptymenu;
    color := clBtnFace;
  end;

  statusinfolabel := TLabel.Create(self);
  with statusinfolabel do
  begin
    parentfont := True;
    align := alClient;
    Alignment := taCenter;
    autosize := True;

    parent := statusinfo;
    PopupMenu := TPopupMenu.Create(statusinfolabel);
    with popupmenu do
    begin
      Name := 'StatusInfoLabelPopupMenu';
      mi := tmenuitem.Create(PopupMenu);
      mi.Caption := rs_copy;
      mi.OnClick := status_info_label_copy;
      mi.Name := 'miStatusInfoLabelCopy';
      items.Add(mi);
    end;

    Font.Color := clWindowText;

  end;

  disassemble_description := Tpanel.Create(self);
  with disassemble_description do
  begin
    align := alBottom;

    bevelInner := bvLowered;
    bevelOuter := bvLowered;
    Color := colorset.TextBackground;

    ParentFont := False;
    Font.Charset := DEFAULT_CHARSET;
    Font.Color := clBtnText;
    Font.Name := 'Courier New';
    Font.Style := [];

    parent := self;
    PopupMenu := emptymenu;

  end;

  verticalscrollbar := TScrollBar.Create(self);

  with verticalscrollbar do
  begin
    align := alright;
    kind := sbVertical;
    pagesize := 2;
    position := 50;

    parent := self;
    OnEnter := on_lost_focus;
    OnChange := scrollbar_change;
    OnKeyDown := scrollbar_key_down;
    OnScroll := scrollBarScroll;
  end;

  scrollbox := TScrollbox.Create(self);
  with scrollbox do
  begin
    DoubleBuffered := True;
    align := alClient;

    Borderstyle := bsNone;
    HorzScrollBar.Tracking := True;
    VertScrollBar.Visible := False;

    scrollbox.OnResize := scrollboxResize;
    parent := self;
    OnEnter := on_lost_focus;

  end;

  header := THeaderControl.Create(self);

  with header do
  begin
    top := 0;

    OnSectionResize := header_section_resize;
    OnSectionTrack := header_section_track;
    parent := scrollbox;
    onenter := on_lost_focus;

    PopupMenu := emptymenu;

    font.color := clWindowtext;

    Name := 'Header';
  end;

  with header.Sections.Add do
  begin
    ImageIndex := -1;
    MinWidth := 50;
    Text := rs_address;
    Width := 80;
  end;

  with header.Sections.Add do
  begin
    ImageIndex := -1;
    MinWidth := 50;
    Text := rs_bytes;
    Width := 140;
  end;

  with header.Sections.Add do
  begin
    ImageIndex := -1;
    MinWidth := 50;
    Text := rs_opcode;
    Width := 200;
  end;

  with header.Sections.Add do
  begin
    ImageIndex := -1;
    MinWidth := 5;
    Text := rsComment;
    AutoSize := True;

    Width := 100;

  end;

  dis_canvas := TPaintbox.Create(self);
  with dis_canvas do
  begin
    AnchorSideTop.control := header;
    anchorsidetop.Side := asrBottom;
    ParentFont := True;

    AnchorSideBottom.control := scrollbox;
    AnchorSideBottom.side := asrBottom;

    anchors := [akBottom, akLeft, akTop, akRight];

    parent := scrollbox;
    OnPaint := dis_canvas_paint;
    OnMouseDown := dis_canvas_mouse_down;
    OnMouseMove := dis_canvas_mouse_move;
    OnMouseWheel := mouse_scroll;
    Name := 'PaintBox';
  end;

  offscreen_bitmap := Tbitmap.Create;

  disassemblerlines := TList.Create;

  f_showjumpline_state := jls_only_within_range;
  f_show_jumplines := True;

  self.OnMouseWheel := mouse_scroll;

  getDefaultColors(colors);

  scrollbox.AutoSize := False;
  scrollbox.AutoScroll := False;

end;

procedure t_disassemblerview.getDefaultColors(var c: t_disassembler_view_colors);
var
  default_hex_color: TColor;
begin

  if should_apps_use_dark_mode() then
    default_hex_color := $ff7f00
  else
    default_hex_color := clBlue;

  c[cs_normal].backgroundcolor := clBtnFace;
  c[cs_normal].normalcolor := clWindowText;
  c[cs_normal].registercolor := clRed;
  c[cs_normal].symbolcolor := clGreen;
  if should_apps_use_dark_mode() then
    c[cs_normal].hexcolor := $ff7f00
  else
    c[cs_normal].hexcolor := clBlue;

  c[cs_highlighted].backgroundcolor := clHighlight;
  c[cs_highlighted].normalcolor := clHighlightText;
  c[cs_highlighted].registercolor := clRed;
  c[cs_highlighted].symbolcolor := clLime;
  c[cs_highlighted].hexcolor := clYellow;

  c[cs_secondary_highlighted].backgroundcolor := clGradientActiveCaption;
  c[cs_secondary_highlighted].normalcolor := clHighlightText;
  c[cs_secondary_highlighted].registercolor := clRed;
  c[cs_secondary_highlighted].symbolcolor := clBlue;
  c[cs_secondary_highlighted].hexcolor := clOlive;

  c[cs_breakpoint].backgroundcolor := clRed;
  c[cs_breakpoint].normalcolor := clBlack;
  c[cs_breakpoint].registercolor := clGreen;
  c[cs_breakpoint].symbolcolor := clLime;
  c[cs_breakpoint].hexcolor := clBlue;

  c[cs_highlightedbreakpoint].backgroundcolor := clGreen;
  c[cs_highlightedbreakpoint].normalcolor := clWhite;
  c[cs_highlightedbreakpoint].registercolor := clRed;
  c[cs_highlightedbreakpoint].symbolcolor := clLime;
  c[cs_highlightedbreakpoint].hexcolor := clBlue;

  c[cs_secondary_highlightedbreakpoint].backgroundcolor := clGreen;
  c[cs_secondary_highlightedbreakpoint].normalcolor := clWhite;
  c[cs_secondary_highlightedbreakpoint].registercolor := clRed;
  c[cs_secondary_highlightedbreakpoint].symbolcolor := clLime;
  c[cs_secondary_highlightedbreakpoint].hexcolor := clBlue;

  c[cs_ultimap].backgroundcolor := clYellow;
  c[cs_ultimap].normalcolor := clBlack;
  c[cs_ultimap].registercolor := clGreen;
  c[cs_ultimap].symbolcolor := clBlue;
  c[cs_ultimap].hexcolor := clBlue;

  c[cs_highlighted_ultimap].backgroundcolor := clGreen;
  c[cs_highlighted_ultimap].normalcolor := clWhite;
  c[cs_highlighted_ultimap].registercolor := clRed;
  c[cs_highlighted_ultimap].symbolcolor := clLime;
  c[cs_highlighted_ultimap].hexcolor := clBlue;

  c[cs_secondary_highlighted_ultimap].backgroundcolor := clGreen;
  c[cs_secondary_highlighted_ultimap].normalcolor := clWhite;
  c[cs_secondary_highlighted_ultimap].registercolor := clRed;
  c[cs_secondary_highlighted_ultimap].symbolcolor := clLime;
  c[cs_secondary_highlighted_ultimap].hexcolor := clBlue;

  jl_conditional_jump_color := clRed;
  jl_un_conditional_jump_color := clGreen;
  jl_call_color := clYellow;

  status_error_color := clred;
end;

end.
