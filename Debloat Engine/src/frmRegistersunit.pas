unit frmRegistersunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLProc, math,
  {$endif}
  {$ifdef windows}
  win32proc, jwawindows, windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, Buttons, ExtCtrls, StdCtrls, frmFloatingPointPanelUnit, NewKernelHandler,
  cefuncproc, LResources, Clipbrd, Menus, frmStackViewunit, betterControls,
  strutils, contexthandler;

type

  TRegisters = class(TForm)
    eax_label: TLabel;
    lbl_cf: TLabel;
    lbl_pf: TLabel;
    lbl_af: TLabel;
    lbl_zf: TLabel;
    lbl_sf: TLabel;
    lbl_df: TLabel;
    lbl_of: TLabel;
    ebp_label: TLabel;
    ebx_label: TLabel;
    ecx_label: TLabel;
    edi_label: TLabel;
    edx_label: TLabel;
    eip_label: TLabel;
    esi_label: TLabel;
    esp_label: TLabel;
    mi_disassemble_memory_region: TMenuItem;
    mi_browse_memory_region: TMenuItem;
    mi_copy_register_value_to_clipboard: TMenuItem;
    mi_separator1: TMenuItem;
    pnl_flags: TPanel;
    r_image_list: TImageList;
    mi_copy_all_registers_to_clipboard: TMenuItem;
    Panel1: TPanel;
    label_registers: TLabel;
    panel_registers_list: TPanel;
    Panel4: TPanel;
    register_label_context_menu: TPopupMenu;
    sb_show_floats: TSpeedButton;
    sb_show_stack: TSpeedButton;
    Shape1: TShape;
    Panel2: TPanel;
    procedure FormShow(Sender: TObject);
    procedure mi_browse_memory_region_click(Sender: TObject);
    procedure mi_copy_all_registers_to_clipboard_click(Sender: TObject);
    procedure copy_register_value_to_clipboard_mouse_right_click(Sender: TObject;
      Button: TMouseButton; Shift: TShiftState; X, Y: integer);
    procedure mi_copy_register_value_to_clipboard_click(Sender: TObject);
    procedure mi_disassemble_memory_region_click(Sender: TObject);
    procedure sb_show_floats_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure browse_memory_region_click(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure sb_show_stack_click(Sender: TObject);
  private
    r8_label: TLabel;
    r9_label: TLabel;
    r10_label: TLabel;
    r11_label: TLabel;
    r12_label: TLabel;
    r13_label: TLabel;
    r14_label: TLabel;
    r15_label: TLabel;

    context: PContext;
    contexthandler: t_context_info;

    fpp: tfrm_floating_point_panel;
    stack: record
      savedsize: dword;
      stack: pbyte;
      end;

    stackview: tfrm_stack_view;

  public
    procedure set_context_pointer(newcontext: PContext; _stack: pbyte; stacksize: integer);
  end;

implementation

uses MemoryBrowserFormUnit, ProcessHandlerUnit;

resourcestring
  rs_label_register_hint = 'DoubleClick: Browse this memory region.' + LineEnding +
    'Right Mouse Click: Register Value will be copied to Clipboard and Context Menu will open.';
  rs_no_description = 'No Description';

procedure TRegisters.set_context_pointer(newcontext: PContext; _stack: pbyte; stacksize: integer);
var
  pre, f: string;
  sizeNeeded: integer;

  gp_reg_list, gp_flag_list: p_context_element_register_list;
  r: p_context_element_register;

  i: integer;
  old_context_handler: t_context_info;
  c: TControl;
  l: TLabel absolute c;
begin
  old_context_handler := contexthandler;

  self.context := newcontext;
  contexthandler := get_best_context_handler;

  if old_context_handler <> contexthandler then
  begin

    BeginFormUpdate;
    while panel_registers_list.controlcount > 0 do
      panel_registers_list.Controls[0].Free;

    while pnl_flags.ControlCount > 0 do
      pnl_flags.Controls[0].Free;

    gp_reg_list := contexthandler.get_general_purpose_registers;
    gp_flag_list := contexthandler.get_general_purpose_flags;

    for i := 0 to length(gp_reg_list^) - 1 do
    begin
      l := TLabel.Create(self);
      l.OnDblClick := browse_memory_region_click;
      l.OnMouseDown := copy_register_value_to_clipboard_mouse_right_click;
      l.Cursor := crHandPoint;
      l.tag := PtrInt(@gp_reg_list^[i]);
      l.parent := panel_registers_list;
      l.PopupMenu := register_label_context_menu;
      l.ShowHint := True;
      l.Hint := rs_label_register_hint;
    end;

    for i := 0 to length(gp_flag_list^) - 1 do
    begin
      l := TLabel.Create(self);
      l.OnMouseDown := copy_register_value_to_clipboard_mouse_right_click;
      l.Cursor := crHandPoint;
      l.tag := PtrInt(@gp_flag_list^[i]);
      l.parent := pnl_flags;
      l.PopupMenu := register_label_context_menu;
    end;

    EndFormUpdate;
  end;

  for i := 0 to panel_registers_list.ControlCount - 1 do
  begin
    c := panel_registers_list.Controls[i];
    if c is tlabel then
    begin
      r := p_context_element_register(c.tag);
      if r <> nil then
      begin
        if r.size = 4 then
          c.Caption := format(padright(r.Name,
            contexthandler.general_purpose_register_max_char_count) + ' %.8x', [r.get_d_word(context)])
        else if r.size = 8 then
          c.Caption := format(padright(r.Name,
            contexthandler.general_purpose_register_max_char_count) + ' %.16x', [r.get_q_word(context)])
        else
          c.Caption := padright(r.Name,
            contexthandler.general_purpose_register_max_char_count) + ' NYI!';
      end;
    end;
  end;

  for i := 0 to pnl_flags.ControlCount - 1 do
  begin
    c := pnl_flags.Controls[i];
    if c is tlabel then
    begin
      r := p_context_element_register(c.tag);
      if r <> nil then
        c.Caption := format(padright(r.Name, contexthandler.general_purpose_flag_max_char_count) +
          ' %d', [r.get_flag(context)]);
    end;
  end;

  if _stack <> nil then
  begin
    if stack.stack <> nil then
      freememandnil(stack.stack);

    getmem(stack.stack, stacksize);
    stack.savedsize := stacksize;

    copymemory(stack.stack, _stack, stacksize);
  end;

  panel1.autosize := True;

  autosize := False;

  autosize := True;
  DoAutoSize;

  autosize := False;
  if panel1.clientwidth > panel2.Width then
    Width := Width + panel2.Width + 8;
end;

procedure TRegisters.sb_show_floats_click(Sender: TObject);
begin
  if fpp = nil then
    fpp := tfrm_floating_point_panel.Create(self);

  fpp.Left := self.left + self.Width;
  fpp.Top := self.top;
  fpp.set_context_pointer(context);
  fpp.Show;
end;

procedure TRegisters.browse_memory_region_click(Sender: TObject);
var
  e: p_context_element_register;
begin
  e := p_context_element_register(tlabel(Sender).tag);
  if e^.entrytype = 0 then
  begin
    memory_browser.memoryaddress := e^.getValue(context);
    memory_browser.Show;
  end;
end;

procedure TRegisters.copy_register_value_to_clipboard_mouse_right_click(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  s: string;
  i: integer;
begin
  if button = mbright then
  begin
    if (Sender is TLabel) then
    begin
      s := trim(tlabel(Sender).Caption);
      i := pos(' ', s);
      if i > 0 then
      begin
        s := copy(s, i + 1, length(s));
        clipboard.AsText := s;
      end;
    end;
  end;
end;

procedure TRegisters.FormShow(Sender: TObject);
const
  CCHILDREN_TITLEBAR = 5;
type
  t_title_bar_info_ex = record
    cbSize: DWORD;
    rcTitleBar: TRECT;
    rgstate: array [0..CCHILDREN_TITLEBAR] of DWORD;
    rgrect: array [0..CCHILDREN_TITLEBAR] of TRECT;
  end;
var
  tbi: t_title_bar_info_ex;
  i: integer;
  width_needed: integer;
begin
  i := GetFontData(font.Handle).Height;
  if i > -13 then
    i := -13;

  panel_registers_list.Font.Height := i;
  panel_registers_list.Font.Color := Font.Color;

  pnl_flags.Font.Height := i;
  pnl_flags.Font.Color := Font.Color;

  shape1.brush.color := clWindowtext;
  shape1.pen.color := clWindowtext;

  width_needed := canvas.TextWidth('XX  ' + Caption + '  XX');

  {$ifdef windows}
  if WindowsVersion>=wvVista then
  begin
    tbi.cbSize:=sizeof(tbi);
    sendmessage(handle, WM_GETTITLEBARINFOEX, 0, ptruint(@tbi));

    DoAutoSize;

    autosize:=false;
    i:=tbi.rcTitleBar.Right-tbi.rcTitleBar.Left;
    dec(i,tbi.rgrect[5].Right-tbi.rgrect[5].left);
    dec(i,tbi.rgrect[3].Right-tbi.rgrect[3].left);
    dec(i,tbi.rgrect[2].Right-tbi.rgrect[2].left);
    dec(i, GetSystemMetrics(SM_CXSIZE));
    dec(i, GetSystemMetrics(SM_CXPADDEDBORDER));
    dec(i, GetSystemMetrics(SM_CXBORDER));

    width_needed:=max(panel1.width+panel2.width+4, width_needed);

    Width:=width_needed;
  end;
  {$endif}

end;

procedure TRegisters.mi_copy_register_value_to_clipboard_click(Sender: TObject);
var
  digits: integer;
  registerValue: ptrUint;
  register_string_value, f: string;
begin

  if not (register_label_context_menu.PopupComponent is TLabel) then
    exit;

  clipboard.Clear;

  if processhandler.is64bit then
    digits := 16
  else
    digits := 8;

  registerValue := p_context_element_register(
    tlabel(register_label_context_menu.PopupComponent).tag)^.getValue(context);

  register_string_value := inttohex(registerValue, digits);

  clipboard.astext := register_string_value;

end;

procedure TRegisters.mi_browse_memory_region_click(Sender: TObject);
begin

  if not (register_label_context_menu.PopupComponent is TLabel) then
    exit;

  memory_browser.memoryaddress := p_context_element_register(
    tlabel(register_label_context_menu.PopupComponent).tag)^.getValue(context);
  memory_browser.Show;

end;

procedure TRegisters.mi_disassemble_memory_region_click(Sender: TObject);
begin

  if not (register_label_context_menu.PopupComponent is TLabel) then
    exit;

  memory_browser.disassemblerview.selected_address :=
    p_context_element_register(tlabel(register_label_context_menu.PopupComponent).tag)^.getValue(
    context);
  memory_browser.Show;

end;

procedure TRegisters.mi_copy_all_registers_to_clipboard_click(Sender: TObject);
var
  i: integer;
  s: TStringList;
  pref: string;
  digits: integer;

  reglist: p_context_element_register_list;
begin

  s := TStringList.Create;

  if processhandler.is64bit then
    digits := 16
  else
    digits := 8;

  reglist := contexthandler.get_general_purpose_registers;
  for i := 0 to length(reglist^) - 1 do
    s.add(reglist^[i].Name + ' = ' + inttohex(reglist^[i].getValue(context), digits));

  clipboard.astext := s.Text;
  s.Free;
end;

procedure TRegisters.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if fpp <> nil then
  begin
    fpp.Close;
    fpp.Free;
  end;

  if stackview <> nil then
  begin
    stackview.Close;
    stackview.Close;
  end;

  if stack.stack <> nil then
    freememandnil(stack.stack);

  action := cafree;
end;

procedure TRegisters.FormResize(Sender: TObject);
begin

end;

procedure TRegisters.sb_show_stack_click(Sender: TObject);
begin
  if stack.stack = nil then exit;

  if Stackview = nil then
    stackview := tfrm_stack_view.Create(self);

  stackview.set_context_pointer(context, stack.stack, stack.savedsize);
  stackview.Show;
end;

initialization
  {$i frmRegistersunit.lrs}

end.
