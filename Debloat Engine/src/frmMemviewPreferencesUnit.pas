unit frmMemviewPreferencesUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, Menus, ExtCtrls, disassemblerviewunit, disassemblerviewlinesunit,
  LCLIntf, LCLType,
  {$ifdef darwin}
  macport, math
  {$endif}
  {$ifdef windows}
  windows, betterControls
  {$endif};

type

  tfrm_memview_preferences = class(TForm)
    btn_font: TButton;
    btn_hex_font: TButton;
    btn_register_view_font: TButton;
    Button2: TButton;
    Button3: TButton;
    cb_color_group: TComboBox;
    cb_show_status_bar: TCheckBox;
    cb_original_rendering_system: TCheckBox;
    cb_center_disassembler_when_outside_view: TCheckBox;
    ColorDialog1: TColorDialog;
    cb_font_quality: TComboBox;
    edt_space_above_lines: TEdit;
    edt_space_below_lines: TEdit;
    edt_hex_space_between_lines: TEdit;
    edt_jl_thickness: TEdit;
    edt_jl_spacing: TEdit;
    font_dialog1: TFontDialog;
    font_dialog2: TFontDialog;
    font_dialog3: TFontDialog;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    GroupBox3: TGroupBox;
    GroupBox4: TGroupBox;
    GroupBox5: TGroupBox;
    GroupBox6: TGroupBox;
    GroupBox7: TGroupBox;
    Label1: TLabel;
    lbl_hex_fadecolor: TLabel;
    lbl_reg_high_light_access: TLabel;
    lbl_reg_high_light_change: TLabel;
    lbl_hex_cursor: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    lbl_hex_breakpoint: TLabel;
    lbl_hex_different: TLabel;
    lbl_hex_editing: TLabel;
    lbl_hex_highlighted: TLabel;
    lbl_hex_normal: TLabel;
    lbl_hex_secondary_editing: TLabel;
    lbl_hex_top_line: TLabel;
    lbl_hex_seperator: TLabel;
    lbl_conditional_jump: TLabel;
    lbl_hex_static: TLabel;
    lbl_unconditional_jump: TLabel;
    lbl_call: TLabel;
    lbl_hex: TLabel;
    lbl_normal: TLabel;
    lbl_register: TLabel;
    lbl_symbol: TLabel;
    mi_restore_to_defaults: TMenuItem;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    pm_colors: TPopupMenu;
    procedure btn_font_click(Sender: TObject);
    procedure btn_register_view_font_click(Sender: TObject);
    procedure btn_hex_font_click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure cb_color_group_change(Sender: TObject);
    procedure cb_font_quality_select(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure gb_hex_background_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure group_box1_click(Sender: TObject);
    procedure group_box1_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure group_box3_click(Sender: TObject);
    procedure group_box5_click(Sender: TObject);
    procedure lbl_hex_fadecolor_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure lbl_call_click(Sender: TObject);
    procedure lbl_conditional_jump_click(Sender: TObject);
    procedure lbl_hex_click(Sender: TObject);
    procedure lbl_hex_default_color_mouse_down(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure lbl_hex_highlight_color_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure lbl_hex_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure lbl_hex_graphical_color(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure lbl_normal_click(Sender: TObject);
    procedure lbl_reg_high_light_mouse_down(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure lbl_register_click(Sender: TObject);
    procedure lbl_hex_seperator_color_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure lbl_hex_static_color_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure lbl_symbol_click(Sender: TObject);
    procedure lbl_unconditional_jump_click(Sender: TObject);
    procedure mi_restore_to_defaults_click(Sender: TObject);
    procedure shape1_change_bounds(Sender: TObject);
  private
    oldstate: t_disassembler_view_colors_state;
    fspace_above_lines: integer;
    fspace_below_lines: integer;
    fhexspace_between_lines: integer;
    fjl_thickness: integer;
    fjl_spacing: integer;
    procedure set_hex_space_between_lines(s: integer);
    procedure set_space_above_lines(s: integer);
    procedure set_space_below_lines(s: integer);
    procedure setjl_thickness(t: integer);
    procedure setjl_spacing(s: integer);
    procedure applyfont;
  public
    colors: t_disassembler_view_colors;
    property hex_space_between_lines: integer read fhexspace_between_lines write set_hex_space_between_lines;
    property space_above_lines: integer read fspace_above_lines write set_space_above_lines;
    property space_below_lines: integer read fspace_below_lines write set_space_below_lines;
    property jl_thickness: integer read fjl_thickness write setjl_thickness;
    property jl_spacing: integer read fjl_spacing write setjl_spacing;
  end;

implementation

uses MemoryBrowserFormUnit;

resourcestring
  rs_background_color = 'Background color';
  rs_hexadecimal_color = 'Hexadecimal color';
  rs_normal_color = 'Normal color';
  rs_register_color = 'Register color';
  rs_symbol_color = 'Symbol color';

  rs_conditional_jump_color = 'Conditional jump color';
  rs_unconditional_jump_color = 'Unconditional jump color';
  rs_call_color = 'Call color';

  rs_dc_normal = 'Normal';
  rs_dc_highlighted = 'Highlighted';
  rs_dc_highlighted_secondary = 'Highlighted secondary';
  rs_dc_breakpoint = 'Breakpoint';
  rs_dc_highlighted_breakpoint = 'Highlighted breakpoint';
  rs_dc_highlighted_breakpoint_secondary = 'Highlighted breakpoint secondary';
  rs_dc_ultimap2 = 'Ultimap2';
  rs_dc_highlighted_ultimap2 = 'Highlighted Ultimap2';
  rs_dc_highlighted_ultimap2_secondary = 'Highlighted Ultimap2 secondary';
  rs_hexedit = 'Hexedit';

procedure tfrm_memview_preferences.set_hex_space_between_lines(s: integer);
begin
  edt_hex_space_between_lines.text := inttostr(s);
  fhexspace_between_lines := s;
end;

procedure tfrm_memview_preferences.set_space_above_lines(s: integer);
begin
  edt_space_above_lines.text := inttostr(s);
  fspace_above_lines := s;
end;

procedure tfrm_memview_preferences.set_space_below_lines(s: integer);
begin
  edt_space_below_lines.text := inttostr(s);
  fspace_below_lines := s;
end;

procedure tfrm_memview_preferences.setjl_thickness(t: integer);
begin
  edt_jl_thickness.text := inttostr(t);
  fjl_thickness := t;
end;

procedure tfrm_memview_preferences.setjl_spacing(s: integer);
begin
  edt_jl_spacing.text := inttostr(s);
  fjl_thickness := s;
end;

procedure tfrm_memview_preferences.applyfont;
var oldcolor: TColor;
begin
  cb_color_group_change(cb_color_group);

  lbl_normal.font := font_dialog1.Font;
  lbl_register.font := font_dialog1.Font;
  lbl_symbol.font := font_dialog1.Font;
  lbl_hex.font := font_dialog1.font;

  oldcolor := lbl_hex_normal.Font.color;
  lbl_hex_normal.Font.assign(font_dialog2.font);
  lbl_hex_normal.Font.color := oldcolor;

  oldcolor := lbl_hex_static.Font.color;
  lbl_hex_static.Font.assign(font_dialog2.font);
  lbl_hex_static.Font.color := oldcolor;

  oldcolor := lbl_hex_highlighted.Font.color;
  lbl_hex_highlighted.Font.assign(font_dialog2.font);
  lbl_hex_highlighted.Font.color := oldcolor;

  oldcolor := lbl_hex_editing.Font.color;
  lbl_hex_editing.Font.assign(font_dialog2.font);
  lbl_hex_editing.Font.color := oldcolor;

  oldcolor := lbl_hex_secondary_editing.Font.color;
  lbl_hex_secondary_editing.Font.assign(font_dialog2.font);
  lbl_hex_secondary_editing.Font.color := oldcolor;

  oldcolor := lbl_hex_breakpoint.Font.color;
  lbl_hex_breakpoint.Font.assign(font_dialog2.font);
  lbl_hex_breakpoint.Font.color := oldcolor;

  oldcolor := lbl_hex_different.Font.color;
  lbl_hex_different.Font.assign(font_dialog2.font);
  lbl_hex_different.Font.color := oldcolor;

  lbl_reg_high_light_access.Font := font_dialog3.font;
  lbl_reg_high_light_change.font := font_dialog3.font;

  oldstate := cs_undefined;
  cb_color_group_change(cb_color_group);

  DoAutoSize;
end;

procedure tfrm_memview_preferences.FormCreate(Sender: TObject);
begin
  oldstate := cs_undefined;
  cb_color_group.Items.Clear;

  cb_color_group.Items.Add(rs_dc_normal);
  cb_color_group.Items.Add(rs_dc_highlighted);
  cb_color_group.Items.Add(rs_dc_highlighted_secondary);
  cb_color_group.Items.Add(rs_dc_breakpoint);
  cb_color_group.Items.Add(rs_dc_highlighted_breakpoint);
  cb_color_group.Items.Add(rs_dc_highlighted_breakpoint_secondary);
  cb_color_group.Items.Add(rs_dc_ultimap2);
  cb_color_group.Items.Add(rs_dc_highlighted_ultimap2);
  cb_color_group.Items.Add(rs_dc_highlighted_ultimap2_secondary);

  {$ifdef USELAZFREETYPE}
  cb_original_rendering_system.Visible := true;
  {$endif}
end;

procedure tfrm_memview_preferences.FormShow(Sender: TObject);
var
  i: integer;
  extrasize: integer;
  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
begin
  applyfont;

  oldstate := cs_undefined;
  cb_color_group.itemindex := 0;
  cb_color_group_change(cb_color_group);

  {$ifdef windows}
  cbi.cbSize := sizeof(cbi);
  if GetComboBoxInfo(cb_color_group.handle, @cbi) then
    extrasize := cbi.rcButton.Right-cbi.rcButton.Left+cbi.rcItem.Left
  else
  {$endif}
    extrasize := 16;

  i := Canvas.TextWidth(rs_dc_normal)+extrasize;
  i := max(i, Canvas.TextWidth(rs_dc_highlighted)+extrasize);
  i := max(i, Canvas.TextWidth(rs_dc_highlighted_secondary)+extrasize);
  i := max(i, Canvas.TextWidth(rs_dc_breakpoint)+extrasize);
  i := max(i, Canvas.TextWidth(rs_dc_highlighted_breakpoint)+extrasize);
  i := max(i, Canvas.TextWidth(rs_dc_highlighted_breakpoint_secondary)+extrasize);
  i := max(i, Canvas.TextWidth(rs_dc_ultimap2)+extrasize);
  i := max(i, Canvas.TextWidth(rs_dc_highlighted_ultimap2)+extrasize);
  i := max(i, Canvas.TextWidth(rs_dc_highlighted_ultimap2_secondary)+extrasize);

  btn_font.Constraints.MinWidth := i;
  cb_color_group.Constraints.MinWidth := i;
  btn_hex_font.Constraints.MinWidth := i;
end;

procedure tfrm_memview_preferences.gb_hex_background_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin

end;

procedure tfrm_memview_preferences.group_box1_click(Sender: TObject);
begin
  colordialog1.Color := groupbox1.color;
  colordialog1.Title := rs_background_color;
  if colordialog1.execute then
    groupbox1.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.group_box1_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  groupbox1.OnClick(sender);
end;

procedure tfrm_memview_preferences.group_box3_click(Sender: TObject);
begin

end;

procedure tfrm_memview_preferences.group_box5_click(Sender: TObject);
begin

end;

procedure tfrm_memview_preferences.lbl_hex_fadecolor_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var l: TLabel;
begin
  l := tlabel(sender);
  colordialog1.Title := rs_hexedit+' '+l.caption;
  colordialog1.color := l.color;
  if colordialog1.execute then
    l.color := colordialog1.color;
end;

procedure tfrm_memview_preferences.lbl_call_click(Sender: TObject);
begin
  colordialog1.Color := lbl_call.font.color;
  colordialog1.Title := rs_call_color;
  if colordialog1.execute then
    lbl_call.font.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.lbl_conditional_jump_click(Sender: TObject);
begin
  colordialog1.Color := lbl_conditional_jump.font.color;
  colordialog1.Title := rs_conditional_jump_color;
  if colordialog1.execute then
    lbl_conditional_jump.font.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.lbl_hex_click(Sender: TObject);
begin
  colordialog1.Color := lbl_hex.font.color;
  colordialog1.Title := rs_hexadecimal_color;
  if colordialog1.execute then
    lbl_hex.font.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.lbl_hex_default_color_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin

end;

procedure tfrm_memview_preferences.lbl_hex_highlight_color_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin

end;

procedure tfrm_memview_preferences.lbl_hex_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var l: TLabel;
begin
  l := tlabel(sender);
  colordialog1.Title := rs_hexedit+' '+l.caption;

  if button = mbLeft then
    colordialog1.Color := l.font.color
  else
    colordialog1.Color := l.color;

  if colordialog1.execute then
  begin
    if button = mbLeft then
      l.font.color := colordialog1.color
    else
      l.color := colordialog1.color;
  end;

end;

procedure tfrm_memview_preferences.lbl_hex_graphical_color(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var l: TLabel;
begin
  l := tlabel(sender);
  colordialog1.Title := rs_hexedit+' '+l.caption;
  colordialog1.color := l.font.color;
  if colordialog1.execute then
    l.font.color := colordialog1.color;
end;

procedure tfrm_memview_preferences.lbl_normal_click(Sender: TObject);
begin
  colordialog1.Color := lbl_normal.font.color;
  colordialog1.Title := rs_normal_color;
  if colordialog1.execute then
    lbl_normal.font.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.lbl_reg_high_light_mouse_down(
  Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var l: TLabel;
begin
  l := tlabel(sender);
  colordialog1.Title := rs_hexedit+' '+l.caption;
  colordialog1.color := l.color;
  if colordialog1.execute then
    l.color := colordialog1.color;
end;

procedure tfrm_memview_preferences.lbl_register_click(Sender: TObject);
begin
  colordialog1.Color := lbl_register.font.color;
  colordialog1.Title := rs_register_color;
  if colordialog1.execute then
    lbl_register.font.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.lbl_hex_seperator_color_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin

end;

procedure tfrm_memview_preferences.lbl_hex_static_color_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin

end;

procedure tfrm_memview_preferences.lbl_symbol_click(Sender: TObject);
begin
  colordialog1.Color := lbl_symbol.font.color;
  colordialog1.Title := rs_symbol_color;
  if colordialog1.execute then
    lbl_symbol.font.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.lbl_unconditional_jump_click(Sender: TObject);
begin
  colordialog1.Color := lbl_unconditional_jump.font.color;
  colordialog1.Title := rs_unconditional_jump_color;
  if colordialog1.execute then
    lbl_unconditional_jump.font.color := colordialog1.Color;
end;

procedure tfrm_memview_preferences.mi_restore_to_defaults_click(Sender: TObject);
begin

  memory_browser.disassemblerview.getDefaultColors(colors);
  groupbox1.Color := colors[oldstate].backgroundcolor;
  lbl_normal.font.color := colors[oldstate].normalcolor;
  lbl_register.font.color := colors[oldstate].registercolor;
  lbl_symbol.font.color := colors[oldstate].symbolcolor;
  lbl_hex.Font.color := colors[oldstate].hexcolor;

  font_dialog1.Font.Name := memory_browser.Font.name;
  font_dialog1.font.Size := memory_browser.Font.size;
  btn_font.Caption := font_dialog1.Font.Name+' '+inttostr(font_dialog1.Font.Size);

  font_dialog1.font.Charset := DEFAULT_CHARSET;
  font_dialog1.font.Color := clwindowText;
  font_dialog2.font.Size := 10;
  font_dialog1.font.Name := 'MS Sans Serif';
  font_dialog1.font.Style := [];

  font_dialog2.font.Charset := DEFAULT_CHARSET;
  font_dialog2.font.Color := clwindowText;
  font_dialog2.font.Height := -11;
  font_dialog2.font.Size := 10;
  font_dialog2.font.Name := 'Courier New';
  font_dialog2.font.Style := [];

  applyfont;
  oldstate := cs_undefined;
  cb_color_group_change(cb_color_group);
end;

procedure tfrm_memview_preferences.shape1_change_bounds(Sender: TObject);
begin

end;

procedure tfrm_memview_preferences.btn_font_click(Sender: TObject);
var s: string;
  f:tfont;
  fd: TFontData;
begin
  fd := Graphics.GetFontData(lbl_normal.Font.Handle);
  fd.Handle := font_dialog1.Font.Handle;
  font_dialog1.Font.FontData := fd;

  if font_dialog1.execute then
  begin
    btn_font.Caption := font_dialog1.Font.Name+' '+inttostr(font_dialog1.Font.Size);
    oldstate := cs_undefined;
    applyfont;

    cb_color_group_change(cb_color_group);
  end;
end;

procedure tfrm_memview_preferences.btn_register_view_font_click(Sender: TObject);
begin
  if font_dialog3.execute then
  begin
    btn_register_view_font.Caption := font_dialog3.Font.Name+' '+inttostr(font_dialog3.Font.Size);
    applyfont;
  end;
end;

procedure tfrm_memview_preferences.btn_hex_font_click(Sender: TObject);
var fd: TFontData;
begin
  if font_dialog2.execute then
  begin
    btn_hex_font.Caption := font_dialog2.Font.Name+' '+inttostr(font_dialog2.Font.Size);
    applyfont;
  end;
end;

procedure tfrm_memview_preferences.button2_click(Sender: TObject);
begin
  fhexspace_between_lines := strtoint(edt_hex_space_between_lines.Text);
  fspace_above_lines := strtoint(edt_space_above_lines.Text);
  fspace_below_lines := strtoint(edt_space_below_lines.Text);
  fjl_thickness := strtoint(edt_jl_thickness.Text);
  fjl_spacing := strtoint(edt_jl_spacing.Text);
  fhexspace_between_lines := strtoint(edt_hex_space_between_lines.text);

  cb_color_group_change(cb_color_group);
  modalresult := mrok;
end;

procedure tfrm_memview_preferences.cb_color_group_change(Sender: TObject);
begin

  if oldstate <> cs_undefined then
  begin
    colors[oldstate].backgroundcolor := groupbox1.Color;
    colors[oldstate].normalcolor := lbl_normal.Font.color;
    colors[oldstate].registercolor := lbl_register.Font.color;
    colors[oldstate].symbolcolor := lbl_symbol.font.color;
    colors[oldstate].hexcolor := lbl_hex.font.color;
  end;

  oldstate := t_disassembler_view_colors_state(cb_color_group.ItemIndex);
  if oldstate <> cs_undefined then
  begin
    groupbox1.Color := colors[oldstate].backgroundcolor;
    lbl_normal.font.color := colors[oldstate].normalcolor;
    lbl_register.font.color := colors[oldstate].registercolor;
    lbl_symbol.font.color := colors[oldstate].symbolcolor;
    lbl_hex.Font.color := colors[oldstate].hexcolor;
  end;
end;

procedure tfrm_memview_preferences.cb_font_quality_select(Sender: TObject);
begin
  if cb_font_quality.ItemIndex <> -1 then
  begin
    font_dialog2.Font.quality := TFontQuality(cb_font_quality.ItemIndex);
    applyfont;
  end;

end;

initialization
  {$I frmMemviewPreferencesUnit.lrs}

end.
