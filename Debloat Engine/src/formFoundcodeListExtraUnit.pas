unit formFoundcodeListExtraUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$else}
  Windows,
  {$endif}
  LResources, LCLIntf, Messages, SysUtils, Variants, Classes, Graphics,
  Controls, Forms, Dialogs, StdCtrls, Menus, Clipbrd, ExtCtrls, Buttons,
  frmFloatingPointPanelUnit, NewKernelHandler, cefuncproc, frmStackViewUnit, betterControls;

type

  t_form_found_code_list_extra = class(TForm)
    ei_image_list: TImageList;
    lbl_gs_base_kernel: TLabel;
    lbl_gs_base: TLabel;
    lbl_cr3: TLabel;
    Label18: TLabel;
    lbl_physical_address: TLabel;
    lbl_virtual_address: TLabel;
    lbl_fs_base: TLabel;
    lbl_rax: TLabel;
    lbl_rbp: TLabel;
    lbl_rbx: TLabel;
    lbl_rcx: TLabel;
    lbl_rdi: TLabel;
    lbl_rdx: TLabel;
    lbl_rip: TLabel;
    lbl_rsi: TLabel;
    lbl_rsp: TLabel;
    pnl_ept_watch: TPanel;
    pnl_registers: TPanel;
    Panel8: TPanel;
    pmCopy: TPopupMenu;
    Copyaddresstoclipboard1: TMenuItem;
    Panel1: TPanel;
    Label10: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label2: TLabel;
    Label1: TLabel;
    Panel3: TPanel;
    Panel4: TPanel;
    Label6: TLabel;
    Label17: TLabel;
    Panel5: TPanel;
    Button1: TButton;
    Panel6: TPanel;
    pm_copy2: TPopupMenu;
    Copyguesstoclipboard1: TMenuItem;
    pm_empty: TPopupMenu;
    sb_show_floats: TSpeedButton;
    sb_show_stack: TSpeedButton;
    sb_show_ipt: TSpeedButton;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Button1Click(Sender: TObject);
    procedure copyaddresstoclipboard1_click(Sender: TObject);
    procedure copyguesstoclipboard1_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure label1_dbl_click(Sender: TObject);
    procedure register_dbl_click(Sender: TObject);
    procedure register_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure panel6_resize(Sender: TObject);
    procedure sb_show_ipt_click(Sender: TObject);
    procedure sb_show_stack_click(Sender: TObject);
    procedure sb_show_floats_click(Sender: TObject);
  private
    f_is64bit: boolean;
    fprobably: ptrUint;
    fpp: tfrm_floating_point_panel;
    stackview: tfrm_stack_view;
    procedure setprobably(address: ptrUint);
  public
    context: PContext;
    stack: record
      savedsize: dword;
      stack: pbyte;
      end;

    ipt: record
      log: pointer;
      size: integer;
      end;

    lbl_r8: tlabel;
    lbl_r9: tlabel;
    lbl_r10: tlabel;
    lbl_r11: tlabel;
    lbl_r12: tlabel;
    lbl_r13: tlabel;
    lbl_r14: tlabel;
    lbl_r15: tlabel;
    lbl_r16: tlabel;
    lbl_r17: tlabel;
    property probably: ptrUint read fprobably write setprobably;
  end;

implementation

uses MemoryBrowserFormUnit, ProcessHandlerUnit, globals, debughelper,
  DebuggerInterfaceAPIWrapper, IPTLogDisplay, disassembler;

resourcestring
  rs_the_value_of_the_pointer_needed_to_find_this_address_is_proba =
    'The value of the pointer needed to find this address is probably %s';
  rs_probable_base_pointer = 'Probable base pointer =%s';
  rs_needs_ipt_find_what =
    'The debugger did not collect any IPT data. This may be due to the Intel PT feature not being enabled in settings/malfunctioning, or that the option to also log the trace in "find what..." results was disabled. Do you wish to enable this for this debugging session? You will need to recollect this information again though.'#13#10'(This is for this session only. If you wish to always turn it on from the start, go to settings->debugger options, and enable "Use Intel-PT feature" and the suboption for recording elements in "find what ..." routines)';

procedure t_form_found_code_list_extra.setprobably(address: ptrUint);
begin
  fprobably := address;
  Label17.Caption := Format(rs_the_value_of_the_pointer_needed_to_find_this_address_is_proba,
    [IntToHex(address, 8)]);
end;

procedure t_form_found_code_list_extra.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if Stackview <> nil then
    FreeAndNil(Stackview);

  if fpp <> nil then
    FreeAndNil(fpp);

  if stack.stack <> nil then
    freememandnil(stack.stack);

  action := cafree;
end;

procedure t_form_found_code_list_extra.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure t_form_found_code_list_extra.copyaddresstoclipboard1_click(Sender: TObject);
begin
end;

procedure t_form_found_code_list_extra.copyguesstoclipboard1_click(Sender: TObject);
var
  s: string;
begin
  s := inttohex(probably, 8);
  clipboard.SetTextBuf(PChar(s));
end;

procedure setFontColor(control: TWinControl; color: TColor);
var
  i: integer;
begin
  for i := 0 to control.ControlCount - 1 do
  begin
    control.Controls[i].Font.color := color;
    if control.Controls[i] is twincontrol then
      setfontcolor(twincontrol(control.Controls[i]), color);
  end;
end;

procedure t_form_found_code_list_extra.FormCreate(Sender: TObject);
var
  x: array of integer;
begin
  setlength(x, 0);
  load_form_position(self, x);

  Font.Color := clWindowtext;
  setFontColor(self, clWindowtext);

  sb_show_ipt.Visible := system_supports_intel_pt and not hideiptcapability and
    (current_debugger_interface <> nil) and current_debugger_interface.can_use_ipt;
end;

procedure t_form_found_code_list_extra.FormDestroy(Sender: TObject);
begin
  if stackview <> nil then
    stackview.Free;

  if stack.stack <> nil then
    freememandnil(stack.stack);

  if fpp <> nil then
    fpp.Free;

  if context <> nil then
    freememandnil(context);

  if ipt.log <> nil then
    freememandnil(ipt.log);

  saveformposition(self);
end;

procedure t_form_found_code_list_extra.FormShow(Sender: TObject);
begin

  panel1.Font.Height := GetFontData(font.reference.Handle).Height - 5;
  pnl_registers.Font.Height := panel1.Font.Height;

  label3.parentfont := False;
  label10.parentfont := False;
  label3.font.Assign(pnl_registers.font);
  label10.font.Assign(pnl_registers.font);

  label3.font.color := clRed;
  label10.font.color := clRed;

  Constraints.MaxHeight := panel5.Top + panel5.Height + 10;
  Constraints.MinHeight := Constraints.MaxHeight;

  autosize := False;
end;

procedure t_form_found_code_list_extra.label1_dbl_click(Sender: TObject);
begin
  if (Sender is tlabel) then
  begin
    memory_browser.disassemblerview.selected_address := tlabel(Sender).tag;
    memory_browser.Show;
  end;
end;

procedure t_form_found_code_list_extra.register_dbl_click(Sender: TObject);
var
  s: string;
  i: integer;
begin
  if (Sender is TLabel) then
  begin
    s := tlabel(Sender).Caption;
    i := pos('=', s);
    if i > 0 then
    begin
      s := copy(s, i + 1, length(s));

      memory_browser.hexview.address := StrToInt64('$' + s);
      memory_browser.Show;
    end;
  end;

end;

procedure t_form_found_code_list_extra.register_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  s: string;
  i: integer;
begin
  if button = mbright then
  begin
    if (Sender is TLabel) then
    begin
      s := tlabel(Sender).Caption;
      i := pos('=', s);
      if i > 0 then
      begin
        s := copy(s, i + 1, length(s));

        clipboard.AsText := s;
      end;
    end;
  end;
end;

procedure t_form_found_code_list_extra.panel6_resize(Sender: TObject);
begin

end;

procedure t_form_found_code_list_extra.sb_show_ipt_click(Sender: TObject);
var
  f: tfrm_ipt_log_display;
begin
  {$IFDEF WINDOWS}
  if (ipt.log=nil) then
  begin
    if debuggerthread<>nil then
    begin
      if (not useintelptfordebug) or (not inteliptlogfindwhatroutines) then
      begin
        if messagedlg(rs_needs_ipt_find_what, mtConfirmation, [mbyes,mbno],0)=mryes then
        begin
          useintelptfordebug:=true;
          inteliptlogfindwhatroutines:=true;
          debuggerthread.init_intel_pt_tracing;
        end;
      end;
    end;
  end
  else
  begin
    f:=tfrm_ipt_log_display.create(application);
    f.show;
    f.loadlog('log'+GetTickCount64.ToHexString, ipt.log, ipt.size, context^.{$ifdef cpu64}Rip{$else}Eip{$endif});
  end;
  {$ENDIF}
end;

procedure t_form_found_code_list_extra.sb_show_stack_click(Sender: TObject);
begin
  if stack.stack = nil then exit;

  if Stackview = nil then
    stackview := tfrm_stack_view.Create(self);

  stackview.set_context_pointer(context, stack.stack, stack.savedsize);
  stackview.Show;
end;

procedure t_form_found_code_list_extra.sb_show_floats_click(Sender: TObject);
begin
  if fpp = nil then
    fpp := tfrm_floating_point_panel.Create(self);

  fpp.Left := self.left + self.Width;
  fpp.Top := self.top;
  fpp.set_context_pointer(context);
  fpp.Show;
end;

initialization
  {$i formFoundcodeListExtraUnit.lrs}

end.
