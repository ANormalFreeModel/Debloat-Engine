unit frmModifyRegistersUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows, DBK32functions, vmxfunctions,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CEDebugger, debughelper, CEFuncProc,
  NewKernelHandler, symbolhandler, LResources, ExtCtrls, ComCtrls, Math,
  BreakpointTypeDef, betterControls, contexthandler;

type

  t_change_reg_float_panel = class(TPanel)
  private
    id: integer;
    lbl: tlabel;
    edt: TEdit;
    freg: p_context_element_register;
    procedure init;
  public
    constructor Create(AOwner: TComponent; id: integer); overload;
    constructor Create(Aowner: TComponent; contextreg: p_context_element_register); overload;
    property reg: p_context_element_register read freg;
  end;

  t_change_reg_xmm_panel_edit = class(TPanel)
  private
    lblstart: tlabel;
    lblstop: tlabel;
    edt: TEdit;
  public
    procedure setrange(start, stop: integer);
    constructor Create(AOwner: TComponent; initialid: integer); overload;
  end;

  t_change_reg_xmm_panel = class(TGroupbox)
  private
    id: integer;
    freg: p_context_element_register;
    tc: TTabControl;
    pnl: TPanel;
    Edits: array of t_change_reg_xmm_panel_edit;
    function getFieldCount: integer;
    procedure tabchange(Sender: TObject);
    function getField(index: integer): dword;
    function uses_double: boolean;
    procedure setDouble(state: boolean);
    procedure init(contextreg: p_context_element_register = nil);
  public
    function getEditMask: qword;
    procedure fixdimensions;
    property fieldcount: integer read getFieldCount;
    property field[index: integer]: dword read getField;
    property double: boolean read uses_double write setDouble;

    constructor Create(Aowner: TComponent; contextreg: p_context_element_register); overload;
    constructor Create(AOwner: TComponent; id: integer); overload;
    property reg: p_context_element_register read freg;
  end;

  tfrm_modify_registers = class(TForm)
    Button1: TButton;
    Button2: TButton;
    cb_af: TCheckBox;
    cb_cf: TCheckBox;
    cb_of: TCheckBox;
    cb_pf: TCheckBox;
    cb_sf: TCheckBox;
    cb_zf: TCheckBox;
    cb_use_deengvm: TCheckBox;
    cb_change_ext: TCheckBox;
    edt_pa: TEdit;
    edt_eax: TEdit;
    edt_ebp: TEdit;
    edt_ebx: TEdit;
    edt_ecx: TEdit;
    edt_edi: TEdit;
    edt_edx: TEdit;
    edt_eip: TEdit;
    edt_esi: TEdit;
    edt_esp: TEdit;
    edt_r10: TEdit;
    edt_r11: TEdit;
    edt_r12: TEdit;
    edt_r13: TEdit;
    edt_r14: TEdit;
    edt_r15: TEdit;
    edt_r8: TEdit;
    edt_r9: TEdit;
    Label1: TLabel;
    Label10: TLabel;
    lbl_flags: TLabel;
    Label17: TLabel;
    Label18: TLabel;
    Label19: TLabel;
    Label2: TLabel;
    Label20: TLabel;
    Label21: TLabel;
    Label22: TLabel;
    Label23: TLabel;
    Label24: TLabel;
    Label25: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    pnl_flags: TPanel;
    pnl_registers: TPanel;
    procedure cb_change_ext_change(Sender: TObject);
    procedure cb_use_deengvm_change(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure scroll_box1_click(Sender: TObject);
  private
    address: ptrUint;
    contextinfo: t_context_info;
    ext_scrollbox: TScrollbox;

    float_panel: TPanel;
    xmm_panel: TPanel;

    {$ifndef NEWCHANGEREGONX86}
    floats: array [0..7] of t_change_reg_float_panel;
    xmms: array [0..15] of t_change_reg_xmm_panel;
    {$endif}

    has_existing_bp: boolean;
    current_bp: TBreakpoint;
  public
    constructor Create(AOwner: TComponent; address: ptrUint); overload;
  end;

var
  frm_modify_registers: tfrm_modify_registers;

implementation

uses formsettingsunit, MemoryBrowserFormUnit, debuggertypedefinitions,
  ProcessHandlerUnit, DPIHelper, frmFloatingPointPanelUnit;

resourcestring
  rs_modify_registers_s_at = 'Modify registers(s) at %s';
  rs_please_fill_in_a_valid_value_for = 'Please fill in a valid value for';
  rs_failure_setting_deengvm_change_reg_on_bp =
    'Failure setting a DEENGVM ChangeRegOnBP ' + 'breakpoint';

constructor tfrm_modify_registers.Create(AOwner: TComponent; address: ptrUint);
var
  x: pbreakpoint;
begin

  inherited Create(Aowner);

  self.address := address;
  Caption := Format(rs_modify_registers_s_at, [IntToHex(address, 8)]);

  if debuggerthread <> nil then
  begin
    x := debuggerthread.is_breakpoint(address);

    if (x <> nil) and (x.breakpoint_action = bo_ChangeRegister) then
    begin
      has_existing_bp := True;
      current_bp := x^;

      if x.changereg.change_eax then
        edt_eax.Text := inttohex(x.changereg.new_eax, 8);

      if x.changereg.change_ebx then
        edt_ebx.Text := inttohex(x.changereg.new_ebx, 8);

      if x.changereg.change_ecx then
        edt_ecx.Text := inttohex(x.changereg.new_ecx, 8);

      if x.changereg.change_edx then
        edt_edx.Text := inttohex(x.changereg.new_edx, 8);

      if x.changereg.change_esi then
        edt_esi.Text := inttohex(x.changereg.new_esi, 8);

      if x.changereg.change_edi then
        edt_edi.Text := inttohex(x.changereg.new_edi, 8);

      if x.changereg.change_ebp then
        edt_ebp.Text := inttohex(x.changereg.new_ebp, 8);

      if x.changereg.change_esp then
        edt_esp.Text := inttohex(x.changereg.new_esp, 8);

      if x.changereg.change_eip then
        edt_eip.Text := inttohex(x.changereg.new_eip, 8);

      {$ifdef cpu64}
      if x.changereg.change_r8 then
        edt_r8.Text:=inttohex(x.changereg.new_r8,8);

      if x.changereg.change_r9 then
        edt_r9.Text:=inttohex(x.changereg.new_r9,8);

      if x.changereg.change_r10 then
        edt_r10.Text:=inttohex(x.changereg.new_r10,8);

      if x.changereg.change_r11 then
        edt_r11.Text:=inttohex(x.changereg.new_r11,8);

      if x.changereg.change_r12 then
        edt_r12.Text:=inttohex(x.changereg.new_r12,8);

      if x.changereg.change_r13 then
        edt_r13.Text:=inttohex(x.changereg.new_r13,8);

      if x.changereg.change_r14 then
        edt_r14.Text:=inttohex(x.changereg.new_r14,8);

      if x.changereg.change_r15 then
        edt_r15.Text:=inttohex(x.changereg.new_r15,8);

      {$endif}

      if x.changereg.change_cf then
        cb_cf.Checked := x.changereg.new_cf;

      if x.changereg.change_pf then
        cb_pf.Checked := x.changereg.new_pf;

      if x.changereg.change_af then
        cb_af.Checked := x.changereg.new_af;

      if x.changereg.change_zf then
        cb_zf.Checked := x.changereg.new_zf;

      if x.changereg.change_sf then
        cb_sf.Checked := x.changereg.new_sf;

      if x.changereg.change_of then
        cb_of.Checked := x.changereg.new_of;

    end;

  end;
end;

procedure tfrm_modify_registers.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_modify_registers.cb_use_deengvm_change(Sender: TObject);
var
  pa: int64;
  oldaz: boolean;
begin
  {$ifdef windows}
  if cb_use_deengvm.checked then
  begin
    if GetPhysicalAddress(processhandle, pointer(address), PA) then
      edt_pa.Text:=inttohex(pa,8);
  end;

  label10.Visible:=cb_use_deengvm.checked;
  edt_pa.visible:=cb_use_deengvm.checked;

  if not cb_change_ext.checked then
  begin
    oldaz:=autosize;
    autosize:=true;
    DoAutoSize;

    autosize:=oldaz;
  end
  else
  begin
    if cb_change_ext.top+cb_change_ext.height>panel1.top then
      clientheight:=clientheight+((cb_change_ext.top+cb_change_ext.height)-panel1.top);
  end;
  {$endif}
end;

procedure t_change_reg_float_panel.Init;
begin
  self.id := id;
  lbl := tlabel.Create(self);
  edt := TEdit.Create(self);
  lbl.parent := self;
  edt.parent := self;

  lbl.anchorsideTop.Control := self;
  lbl.anchorsidetop.Side := asrTop;
  lbl.AnchorSideLeft.Control := self;
  lbl.AnchorSideLeft.Side := asrLeft;

  edt.anchorsideTop.Control := lbl;
  edt.anchorsidetop.side := asrBottom;
  edt.AnchorSideLeft.Control := self;
  edt.AnchorSideLeft.side := asrLeft;

  BevelOuter := bvnone;

  autosize := True;
end;

constructor t_change_reg_float_panel.Create(Aowner: TComponent;
  contextreg: p_context_element_register);
begin
  inherited Create(Aowner);
  init;
  lbl.Caption := contextreg^.Name;
  freg := contextreg;
  tag := ptruint(contextreg);
end;

constructor t_change_reg_float_panel.Create(AOwner: TComponent; id: integer);
begin
  inherited Create(Aowner);
  init;
  lbl.Caption := 'FP(' + IntToStr(id) + ')';
end;

procedure t_change_reg_xmm_panel_edit.setrange(start, stop: integer);
begin
  lblstart.Caption := IntToStr(start);
  lblstop.Caption := IntToStr(stop);
end;

constructor t_change_reg_xmm_panel_edit.Create(AOwner: TComponent; initialid: integer);
begin
  inherited Create(AOwner);

  lblstart := tlabel.Create(self);
  lblstop := tlabel.Create(self);
  edt := TEdit.Create(self);
  ;

  lblstart.anchorsidetop.control := self;
  lblstart.anchorsidetop.side := asrTop;
  lblstart.anchorsideleft.control := self;
  lblstart.anchorsideleft.side := asrLeft;

  edt.anchorsidetop.control := lblstart;
  edt.anchorsidetop.side := asrBottom;
  edt.anchorsideleft.control := self;
  edt.anchorsideleft.side := asrLeft;

  lblstop.anchorsidetop.control := self;
  lblstop.anchorsidetop.side := asrTop;
  lblstop.anchorsideright.control := edt;
  lblstop.anchorsideright.side := asrRight;

  lblstop.Anchors := [akTop, akRight];

  lblstart.parent := self;
  lblstop.parent := self;
  edt.parent := self;

  BevelOuter := bvnone;

  autosize := True;

  setrange(initialid * 32, (initialid + 1) * 32 - 1);
end;

function t_change_reg_xmm_panel.getField(index: integer): dword;
var
  d: dword;
  f: single absolute d;

  q: qword;
  dbl: double absolute q;
begin
  if tc.TabIndex = 0 then
  begin
    f := StrToFloat(trim(edits[index].edt.Text));
    Result := d;
  end
  else
  begin
    if index <= 1 then
    begin
      dbl := StrToFloat(trim(edits[0].edt.Text));
      if index = 0 then
        Result := q
      else
        Result := q shr 32;
    end
    else
    begin
      dbl := StrToFloat(trim(edits[1].edt.Text));
      if index = 2 then
        Result := q
      else
        Result := q shr 32;
    end;

  end;
end;

function t_change_reg_xmm_panel.uses_double;
begin
  Result := tc.tabindex = 1;
end;

procedure t_change_reg_xmm_panel.setDouble(state: boolean);
begin
  if state then
    tc.tabindex := 1
  else
    tc.tabindex := 0;

  tc.onchange(tc);
end;

function t_change_reg_xmm_panel.getEditMask;
var
  mask: qword;
begin
  mask := 0;
  if tc.tabindex = 0 then
  begin
    if trim(edits[0].edt.Text) <> '' then mask := mask or 1;
    if trim(edits[1].edt.Text) <> '' then mask := mask or 2;
    if trim(edits[2].edt.Text) <> '' then mask := mask or 4;
    if trim(edits[3].edt.Text) <> '' then mask := mask or 8;
  end
  else
  begin
    if trim(edits[0].edt.Text) <> '' then mask := mask or 1 or 2;
    if trim(edits[1].edt.Text) <> '' then mask := mask or 4 or 8;
  end;

  mask := mask shl (4 * id);

  Result := mask;
end;

procedure t_change_reg_xmm_panel.fixdimensions;
var
  i: integer;
begin
  DoAutoSize;
  for i := 0 to 3 do
    edits[i].DoAutoSize;

  i := edits[3].left + edits[3].Width;
  tc.ClientWidth := i + 4;
  pnl.Width := i;

  Width := i;
  i := edits[0].Height;
  tc.clientheight := pnl.top + i + 3;
  Height := i;
end;

function t_change_reg_xmm_panel.getFieldCount: integer;
begin
  if reg <> nil then
  begin
    if tc.tabindex = 0 then
      Result := reg^.size div 4
    else
      Result := reg^.size div 8;
  end
  else
  begin
    if tc.tabindex = 0 then
      Result := 4
    else
      Result := 2;
  end;
end;

procedure t_change_reg_xmm_panel.tabchange(Sender: TObject);
var
  maxfields: integer;
  i: integer;
begin
  maxfields := getFieldCount;

  for i := 0 to length(edits) - 1 do
  begin
    edits[i].Visible := i < maxfields;
    if tc.tabindex = 0 then
      edits[i].setrange(i * 32, (i + 1) * 32 - 1)
    else
      edits[i].setrange(i * 64, (i + 1) * 64 - 1);
  end;
end;

procedure t_change_reg_xmm_panel.init(contextreg: p_context_element_register = nil);
var
  maxfields: integer;
  i: integer;
begin
  tc := ttabcontrol.Create(self);
  tc.parent := self;
  tc.Tabs.add('Float');
  tc.Tabs.add('Double');
  tc.TabIndex := 0;

  tc.OnChange := tabchange;

  pnl := tpanel.Create(tc);
  pnl.parent := tc;

  pnl.align := alClient;

  if reg <> nil then
    maxfields := (reg^.size div 4)
  else
    maxfields := 4;

  setlength(edits, maxfields);

  for i := 0 to maxfields - 1 do
  begin
    edits[i] := t_change_reg_xmm_panel_edit.Create(pnl, i);
    edits[i].parent := pnl;
  end;

  pnl.ChildSizing.ControlsPerLine := 4;
  pnl.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
  pnl.ChildSizing.HorizontalSpacing := 3;
end;

constructor t_change_reg_xmm_panel.Create(Aowner: TComponent;
  contextreg: p_context_element_register);
begin
  inherited Create(AOwner);
  freg := contextreg;
  tag := ptruint(contextreg);
  init;
  Caption := contextreg^.Name;

end;

constructor t_change_reg_xmm_panel.Create(AOwner: TComponent; id: integer);
var
  i: integer;
begin
  inherited Create(AOwner);
  self.id := id;
  init;
  Caption := 'XMM' + IntToStr(id);
end;

procedure tfrm_modify_registers.cb_change_ext_change(Sender: TObject);
var
  i: integer;
  is64: boolean;

  fr, afr: p_context_element_register_list;
begin
  if ext_scrollbox = nil then
  begin
    ext_scrollbox := TScrollbox.Create(self);
    ext_scrollbox.Parent := self;
    ext_scrollbox.Width := 400;
    ext_scrollbox.Height := 200;

    float_panel := TPanel.Create(ext_scrollbox);
    float_panel.parent := ext_scrollbox;

    float_panel.AnchorSideTop.Control := ext_scrollbox;
    float_panel.AnchorSideTop.Side := asrTop;
    float_panel.AnchorSideLeft.Control := ext_scrollbox;
    float_panel.AnchorSideLeft.Side := asrLeft;
    float_panel.BevelOuter := bvNone;

    xmm_panel := TPanel.Create(ext_scrollbox);
    xmm_panel.parent := ext_scrollbox;

    xmm_panel.BevelOuter := bvNone;

    {$ifndef NEWCHANGEREGONX86}
    if processhandler.system_architecture = arch_x86 then
    begin
      for i := 0 to 7 do
      begin
        floats[i] := t_change_reg_float_panel.Create(float_panel, i);
        floats[i].parent := float_panel;
      end;
    end
    else
    {$endif}
    begin

      afr := contextinfo.get_alternate_floating_point_registers;
      if afr <> nil then
      begin
        for i := 0 to length(afr^) - 1 do
          with t_change_reg_float_panel.Create(float_panel, @afr^[i]) do
            parent := float_panel;
      end
      else
        float_panel.Visible := False;
    end;

    float_panel.ChildSizing.ControlsPerLine := 4;
    float_panel.ChildSizing.HorizontalSpacing := 3;
    float_panel.ChildSizing.VerticalSpacing := 3;
    float_panel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;

    float_panel.autosize := True;

    xmm_panel.anchorsidetop.control := float_panel;
    xmm_panel.anchorsidetop.side := asrBottom;

    {$ifndef NEWCHANGEREGONX86}
    if processhandler.system_architecture = arch_x86 then
    begin
      for i := 0 to 15 do
      begin
        xmms[i] := t_change_reg_xmm_panel.Create(xmm_panel, i);
        xmms[i].parent := xmm_panel;
        xmms[i].fixdimensions;
      end;
    end
    else
    {$endif}
    begin
      fr := contextinfo.get_floating_point_registers;
      if fr <> nil then
      begin
        for i := 0 to length(fr^) - 1 do
          with t_change_reg_xmm_panel.Create(xmm_panel, @fr^[i]) do
          begin
            parent := xmm_panel;
            fixdimensions;
          end;

      end
      else
        xmm_panel.Visible := False;
    end;

    xmm_panel.ChildSizing.ControlsPerLine := 1;
    xmm_panel.ChildSizing.VerticalSpacing := 1;
    xmm_panel.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
    xmm_panel.AutoSize := True;

    ext_scrollbox.AnchorSideTop.Control := self;
    ext_scrollbox.AnchorSideTop.Side := asrTop;
    ext_scrollbox.AnchorSideRight.Control := self;
    ext_scrollbox.AnchorSideRight.Side := asrRight;
    ext_scrollbox.AnchorSideBottom.Control := panel1;
    ext_scrollbox.AnchorSideBottom.Side := asrTop;
    ext_scrollbox.Anchors := [akTop, akRight, akBottom];

    ext_scrollbox.ClientWidth := max(float_panel.Width, xmm_panel.Width);

    ext_scrollbox.VertScrollBar.Tracking := True;

    Width := Width + ext_scrollbox.Width;
  end;

  if cb_change_ext.Checked then
  begin
    panel1.AnchorSideTop.control := nil;
    panel1.AnchorSideBottom.control := self;
    panel1.AnchorSideBottom.Side := asrBottom;

    panel1.Anchors := [akLeft, akBottom];
    ext_scrollbox.Visible := True;

    {$ifndef NEWCHANGEREGONX86}
    is64 := processhandler.is64Bit;
    for i := 8 to 15 do
      xmms[i].Visible := is64;
    {$endif}
  end
  else
  begin
    ext_scrollbox.Visible := False;
    panel1.AnchorSideTop.control := cb_change_ext;
    panel1.AnchorSideBottom.control := nil;
    panel1.Anchors := [akLeft, akTop];

  end;

  OnResize(self);

end;

procedure tfrm_modify_registers.Button1Click(Sender: TObject);
var
  tempregedit: t_register_modification_bp;
  regeditinfo: t_register_modification_bp_ex;

  {$ifdef windows}
  changereginfo: tchangeregonbpinfo;
  {$endif}
  PA: qword;
  v: qword;
  bpid: integer;
  f: single;
  d: double;
  e: extended;
  mask: qword;

  xfields: TXMMFIELDS;
  i, j: integer;

  bp: PBreakpoint;
  bo: integer;
  ob: byte;
  reg: p_context_element_register;
  xmmp: t_change_reg_xmm_panel;
begin
  if debuggerthread <> nil then
  begin

    debuggerthread.lock_bp_list;

    bp := debuggerthread.is_breakpoint(address);
    if bp <> nil then
      debuggerthread.remove_breakpoint(bp);

    debuggerthread.unlock_bp_list;
  end;

  zeromemory(@regeditinfo, sizeof(regeditinfo));

  try
    {$ifndef NEWCHANGEREGONX86}
    if processhandler.system_architecture = arch_x86 then
    begin
      zeromemory(@tempregedit, sizeof(tempregedit));
      tempregedit.address := address;
      tempregedit.change_eax := edt_eax.Text <> '';
      tempregedit.change_ebx := edt_ebx.Text <> '';
      tempregedit.change_ecx := edt_ecx.Text <> '';
      tempregedit.change_edx := edt_edx.Text <> '';
      tempregedit.change_esi := edt_esi.Text <> '';
      tempregedit.change_edi := edt_edi.Text <> '';
      tempregedit.change_ebp := edt_ebp.Text <> '';
      tempregedit.change_esp := edt_esp.Text <> '';
      tempregedit.change_eip := edt_eip.Text <> '';
      {$ifdef cpu64}
      tempregedit.change_r8:=edt_r8.text<>'';
      tempregedit.change_r9:=edt_r9.text<>'';
      tempregedit.change_r10:=edt_r10.text<>'';
      tempregedit.change_r11:=edt_r11.text<>'';
      tempregedit.change_r12:=edt_r12.text<>'';
      tempregedit.change_r13:=edt_r13.text<>'';
      tempregedit.change_r14:=edt_r14.text<>'';
      tempregedit.change_r15:=edt_r15.text<>'';
      {$endif}

      tempregedit.change_cf := cb_cf.State <> cbGrayed;
      tempregedit.change_pf := cb_pf.State <> cbGrayed;
      tempregedit.change_af := cb_af.State <> cbGrayed;
      tempregedit.change_zf := cb_zf.State <> cbGrayed;
      tempregedit.change_sf := cb_sf.State <> cbGrayed;
      tempregedit.change_of := cb_of.State <> cbGrayed;

      if tempregedit.change_eax then
      try
        tempregedit.new_eax := symhandler.get_address_from_name(edt_eax.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' EAX');
      end;
      if tempregedit.change_ebx then
      try
        tempregedit.new_ebx := symhandler.get_address_from_name(edt_ebx.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' EBX');
      end;
      if tempregedit.change_ecx then
      try
        tempregedit.new_ecx := symhandler.get_address_from_name(edt_ecx.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' ECX');
      end;
      if tempregedit.change_edx then
      try
        tempregedit.new_edx := symhandler.get_address_from_name(edt_edx.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' EDX');
      end;
      if tempregedit.change_esi then
      try
        tempregedit.new_esi := symhandler.get_address_from_name(edt_esi.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' ESI');
      end;
      if tempregedit.change_edi then
      try
        tempregedit.new_edi := symhandler.get_address_from_name(edt_edi.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' EDI');
      end;
      if tempregedit.change_ebp then
      try
        tempregedit.new_ebp := symhandler.get_address_from_name(edt_ebp.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' EBP');
      end;
      if tempregedit.change_esp then
      try
        tempregedit.new_esp := symhandler.get_address_from_name(edt_esp.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' ESP');
      end;
      if tempregedit.change_eip then
      try
        tempregedit.new_eip := symhandler.get_address_from_name(edt_eip.Text)
      except
        raise Exception.Create(rs_please_fill_in_a_valid_value_for + ' EIP');
      end;
      {$ifdef cpu64}
      if tempregedit.change_r8 then try tempregedit.new_r8:=symhandler.get_address_from_name(edt_r8.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R8'); end;
      if tempregedit.change_r9 then try tempregedit.new_r9:=symhandler.get_address_from_name(edt_r9.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R9'); end;
      if tempregedit.change_r10 then try tempregedit.new_r10:=symhandler.get_address_from_name(edt_r10.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R10'); end;
      if tempregedit.change_r11 then try tempregedit.new_r11:=symhandler.get_address_from_name(edt_r11.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R11'); end;
      if tempregedit.change_r12 then try tempregedit.new_r12:=symhandler.get_address_from_name(edt_r12.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R12'); end;
      if tempregedit.change_r13 then try tempregedit.new_r13:=symhandler.get_address_from_name(edt_r13.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R13'); end;
      if tempregedit.change_r14 then try tempregedit.new_r14:=symhandler.get_address_from_name(edt_r14.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R14'); end;
      if tempregedit.change_r15 then try tempregedit.new_r15:=symhandler.get_address_from_name(edt_r15.text) except raise exception.Create(rs_please_fill_in_a_valid_value_for+' R15'); end;
      {$endif}
      if tempregedit.change_cf then tempregedit.new_cf := cb_cf.Checked;
      if tempregedit.change_pf then tempregedit.new_pf := cb_pf.Checked;
      if tempregedit.change_af then tempregedit.new_af := cb_af.Checked;
      if tempregedit.change_zf then tempregedit.new_zf := cb_zf.Checked;
      if tempregedit.change_sf then tempregedit.new_sf := cb_sf.Checked;
      if tempregedit.change_of then tempregedit.new_of := cb_of.Checked;

      tempregedit.change_FP := 0;
      if cb_change_ext.Checked then
        for i := 0 to 7 do
        begin
          if trim(floats[i].edt.Text) <> '' then
          begin
            tempregedit.change_FP := tempregedit.change_FP or (1 shl i);
            {$ifdef cpux86_64}
          d:=StrToFloat(trim(floats[i].edt.Text));
          doubletoextended(@d,pointer(ptruint(@tempregedit.new_FP0)+16*i));
            {$else}
            e := StrToFloat(trim(floats[i].edt.Text));
            copymemory(pointer(ptruint(@tempregedit.new_FP0) + 16 * i), @e, 10);
            {$endif}
          end;
        end;

      tempregedit.change_XMM := 0;
      tempregedit.uses_double := 0;

      if cb_change_ext.Checked then
      begin
        for i := 0 to
          {$ifdef cpu64}
15
          {$else}
          7
          {$endif}
          do
        begin
          if xmms[i].double then
            tempregedit.uses_double := tempregedit.uses_double or (1 shl i);

          mask := xmms[i].getEditMask;
          tempregedit.change_XMM := tempregedit.change_XMM or mask;

          if mask <> 0 then
          begin
            for j := 0 to 3 do
            begin
              if ((mask shr (i * 4)) and (1 shl j)) > 0 then
                xfields[j] := xmms[i].field[j]
              else
                xfields[j] := 0;
            end;

            copymemory(pointer(ptruint(@tempregedit.new_XMM0) + sizeof(TXMMFIELDS) * i),
              @xfields[0], sizeof(TXMMFIELDS));
          end;

        end;
      end;

      {$ifdef windows}
      if cb_use_deengvm.checked then
      begin
        if loaddeengvmifneeded('Launch DEENGVM?') then
        begin
          if deengvm_isBreakpoint(address,pa, bo,ob) then
            deengvm_cloak_removechangeregonbp(pa);

          pa:=strtoint64('$'+edt_pa.text);

          changereginfo.Flags.changeRAX:=ifthen(tempregedit.change_eax,1,0);
          changereginfo.Flags.changeRBX:=ifthen(tempregedit.change_ebx,1,0);
          changereginfo.Flags.changeRCX:=ifthen(tempregedit.change_ecx,1,0);
          changereginfo.Flags.changeRDX:=ifthen(tempregedit.change_edx,1,0);
          changereginfo.Flags.changeRSI:=ifthen(tempregedit.change_esi,1,0);
          changereginfo.Flags.changeRDI:=ifthen(tempregedit.change_edi,1,0);
          changereginfo.Flags.changeRBP:=ifthen(tempregedit.change_ebp,1,0);
          changereginfo.Flags.changeRSP:=ifthen(tempregedit.change_esp,1,0);
          changereginfo.Flags.changeRIP:=ifthen(tempregedit.change_eip,1,0);
    {$ifdef cpu64}
          changereginfo.Flags.changeR8:=ifthen(tempregedit.change_r8,1,0);
          changereginfo.Flags.changeR9:=ifthen(tempregedit.change_r9,1,0);
          changereginfo.Flags.changeR10:=ifthen(tempregedit.change_r10,1,0);
          changereginfo.Flags.changeR11:=ifthen(tempregedit.change_r11,1,0);
          changereginfo.Flags.changeR12:=ifthen(tempregedit.change_r12,1,0);
          changereginfo.Flags.changeR13:=ifthen(tempregedit.change_r13,1,0);
          changereginfo.Flags.changeR14:=ifthen(tempregedit.change_r14,1,0);
          changereginfo.Flags.changeR15:=ifthen(tempregedit.change_r15,1,0);
    {$else}
          changereginfo.Flags.changeR8:=0;
          changereginfo.Flags.changeR9:=0;
          changereginfo.Flags.changeR10:=0;
          changereginfo.Flags.changeR11:=0;
          changereginfo.Flags.changeR12:=0;
          changereginfo.Flags.changeR13:=0;
          changereginfo.Flags.changeR14:=0;
          changereginfo.Flags.changeR15:=0;
    {$endif}
          changereginfo.Flags.changeCF:=ifthen(tempregedit.change_cf,1,0);
          changereginfo.Flags.changePF:=ifthen(tempregedit.change_pf,1,0);
          changereginfo.Flags.changeAF:=ifthen(tempregedit.change_af,1,0);
          changereginfo.Flags.changeZF:=ifthen(tempregedit.change_zf,1,0);
          changereginfo.Flags.changeSF:=ifthen(tempregedit.change_sf,1,0);
          changereginfo.Flags.changeOF:=ifthen(tempregedit.change_of,1,0);

          changereginfo.Flags.newCF:=ifthen(tempregedit.new_cf,1,0);
          changereginfo.Flags.newPF:=ifthen(tempregedit.new_pf,1,0);
          changereginfo.Flags.newAF:=ifthen(tempregedit.new_af,1,0);
          changereginfo.Flags.newZF:=ifthen(tempregedit.new_zf,1,0);
          changereginfo.Flags.newSF:=ifthen(tempregedit.new_sf,1,0);
          changereginfo.Flags.newOF:=ifthen(tempregedit.new_of,1,0);

          changereginfo.newRAX:=tempregedit.new_eax;
          changereginfo.newRBX:=tempregedit.new_ebx;
          changereginfo.newRCX:=tempregedit.new_ecx;
          changereginfo.newRDX:=tempregedit.new_edx;
          changereginfo.newRSI:=tempregedit.new_esi;
          changereginfo.newRDI:=tempregedit.new_edi;
          changereginfo.newRBP:=tempregedit.new_ebp;
          changereginfo.newRSP:=tempregedit.new_esp;
          changereginfo.newRIP:=tempregedit.new_eip;
    {$ifdef cpu64}
          changereginfo.newR8:=tempregedit.new_r8;
          changereginfo.newR9:=tempregedit.new_r9;
          changereginfo.newR10:=tempregedit.new_r10;
          changereginfo.newR11:=tempregedit.new_r11;
          changereginfo.newR12:=tempregedit.new_r12;
          changereginfo.newR13:=tempregedit.new_r13;
          changereginfo.newR14:=tempregedit.new_r14;
          changereginfo.newR15:=tempregedit.new_r15;
    {$endif}

          changereginfo.changeXMM:=tempregedit.change_XMM;
          changereginfo.changeFP:=tempregedit.change_FP;

          copymemory(@changereginfo.newFP0, @tempregedit.new_FP0, 16);
          copymemory(@changereginfo.newFP1, @tempregedit.new_FP1, 16);
          copymemory(@changereginfo.newFP2, @tempregedit.new_FP2, 16);
          copymemory(@changereginfo.newFP3, @tempregedit.new_FP3, 16);
          copymemory(@changereginfo.newFP4, @tempregedit.new_FP4, 16);
          copymemory(@changereginfo.newFP5, @tempregedit.new_FP5, 16);
          copymemory(@changereginfo.newFP6, @tempregedit.new_FP6, 16);
          copymemory(@changereginfo.newFP7, @tempregedit.new_FP7, 16);

          copymemory(@changereginfo.XMM0, @tempregedit.new_XMM0[0], 16);
          copymemory(@changereginfo.XMM1, @tempregedit.new_XMM1[0], 16);
          copymemory(@changereginfo.XMM2, @tempregedit.new_XMM2[0], 16);
          copymemory(@changereginfo.XMM3, @tempregedit.new_XMM3[0], 16);
          copymemory(@changereginfo.XMM4, @tempregedit.new_XMM4[0], 16);
          copymemory(@changereginfo.XMM5, @tempregedit.new_XMM5[0], 16);
          copymemory(@changereginfo.XMM6, @tempregedit.new_XMM6[0], 16);
          copymemory(@changereginfo.XMM7, @tempregedit.new_XMM7[0], 16);

          {$ifdef cpu64}
          copymemory(@changereginfo.XMM8, @tempregedit.new_XMM8[0], 16);
          copymemory(@changereginfo.XMM9, @tempregedit.new_XMM9[0], 16);
          copymemory(@changereginfo.XMM10, @tempregedit.new_XMM10[0], 16);
          copymemory(@changereginfo.XMM11, @tempregedit.new_XMM11[0], 16);
          copymemory(@changereginfo.XMM12, @tempregedit.new_XMM12[0], 16);
          copymemory(@changereginfo.XMM13, @tempregedit.new_XMM13[0], 16);
          copymemory(@changereginfo.XMM14, @tempregedit.new_XMM14[0], 16);
          copymemory(@changereginfo.XMM15, @tempregedit.new_XMM15[0], 16);
          {$endif}

          log('Calling deengvm_cloak_changeregonbp');
          if deengvm_cloak_changeregonbp(PA, changereginfo, address)<>0 then
            MessageDlg(rs_failure_setting_deengvm_change_reg_on_bp, mtError, [mbok], 0);

          memory_browser.disassemblerview.Update;
          modalresult:=mrok;
          exit;
        end;
      end;
      {$endif}
    end
    else
      {$endif}
    begin

      regeditinfo.address := address;
      getmem(regeditinfo.context, contextinfo.ContextSize);
      ZeroMemory(regeditinfo.context, contextinfo.ContextSize);

      getmem(regeditinfo.mask, contextinfo.ContextSize);
      ZeroMemory(regeditinfo.mask, contextinfo.ContextSize);

      for i := 0 to pnl_registers.ControlCount - 1 do
      begin
        if (pnl_registers.Controls[i] is TEdit) and
          (pnl_registers.Controls[i] <> edt_pa) and
          (TEdit(pnl_registers.Controls[i]).Text <> '') then
        begin
          v := symhandler.get_address_from_name(TEdit(pnl_registers.Controls[i]).Text);
          reg := p_context_element_register(TEdit(pnl_registers.Controls[i]).Tag);

          reg^.setValue(regeditinfo.mask, qword($ffffffffffffffff));
          reg^.setValue(regeditinfo.context, v);
        end;
      end;

      for i := 0 to pnl_flags.ControlCount - 1 do
      begin
        if ((pnl_flags.Controls[i] is TCheckBox) and
          (TCheckBox(pnl_flags.Controls[i]).State <> cbGrayed)) or
          ((pnl_flags.Controls[i] is TEdit) and (TEdit(pnl_flags.Controls[i]).Text <> '')) then
        begin
          if pnl_flags.Controls[i] is TCheckBox then
          begin
            if TCheckBox(pnl_flags.Controls[i]).Checked then
              v := 1
            else
              v := 0;
          end
          else
            v := StrToInt(TEdit(pnl_flags.Controls[i]).Text);

          reg := p_context_element_register(TEdit(pnl_registers.Controls[i]).Tag);

          reg^.setValue(regeditinfo.mask, (1 shl reg^.size) - 1);
          reg^.setValue(regeditinfo.context, v);
        end;
      end;

      if cb_change_ext.Checked then
      begin
        if float_panel.Visible then
        begin

          for i := 0 to float_panel.ControlCount - 1 do
          begin
            if (float_panel.Controls[i] is t_change_reg_float_panel) and
              (t_change_reg_float_panel(float_panel.Controls[i]).edt.Text <> '') then
            begin
              reg := t_change_reg_float_panel(float_panel.Controls[i]).reg;
              FillMemory(reg^.getPointer(regeditinfo.mask), reg^.size, $ff);

              d := trim(t_change_reg_float_panel(float_panel.Controls[i]).edt.Text).todouble;
              f := d;
              if reg^.size = 10 then
              begin
                {$ifdef cpu64}
                doubletoextended(@d, reg^.getPointer(regeditinfo.context))
            {$else}
                pextended(reg^.getPointer(regeditinfo.context))^ := d;
            {$endif}
              end
              else
              if reg^.size = 4 then copymemory(reg^.getPointer(regeditinfo.context), @f, sizeof(f))
              else
              if reg^.size = 8 then copymemory(reg^.getPointer(regeditinfo.context), @d, sizeof(d))
              else
                raise Exception.Create('This fpu type is currently unsupported');
            end;
          end;
        end;

        if xmm_panel.Visible then
        begin
          for i := 0 to xmm_panel.ControlCount - 1 do
          begin
            if (xmm_panel.Controls[i] is t_change_reg_xmm_panel) then
            begin
              xmmp := t_change_reg_xmm_panel(xmm_panel.Controls[i]);
              reg := xmmp.reg;

              for j := 0 to xmmp.fieldcount - 1 do
              begin
                if xmmp.Edits[j].Visible and (xmmp.Edits[j].edt.Text <> '') then
                begin
                  if xmmp.uses_double then
                  begin
                    pqword(reg^.getPointer(regeditinfo.mask) + j * 8)^ := qword($ffffffffffffffff);
                    pdouble(reg^.getPointer(regeditinfo.context) + j * 8)^ :=
                      StrToFloat(xmmp.Edits[j].edt.Text);
                  end
                  else
                  begin
                    pqword(reg^.getPointer(regeditinfo.mask) + j * 4)^ := $ffffffff;
                    psingle(reg^.getPointer(regeditinfo.context) + j * 4)^ :=
                      StrToFloat(xmmp.Edits[j].edt.Text);
                  end;
                end;
              end;
            end;
          end;

        end;
      end;

    end;

    if startdebuggerifneeded then
    begin
      if debuggerthread <> nil then
      begin
        {$ifndef NEWCHANGEREGONX86}
        if processhandler.system_architecture = arch_x86 then
          debuggerthread.set_change_reg_breakpoint(@tempregedit)
        else
        {$endif}
          debuggerthread.set_change_reg_breakpoint_ex(@regeditinfo);
      end;
    end;

    memory_browser.disassemblerview.Update;
    modalresult := mrOk;
  finally
    if regeditinfo.mask <> nil then
      freememandnil(regeditinfo.mask);

    if regeditinfo.context <> nil then
      freememandnil(regeditinfo.context);
  end;
end;

procedure tfrm_modify_registers.FormCreate(Sender: TObject);
var
  pref: string;
  gpr, gpf: p_context_element_register_list;

  i: integer;
  previous_control: tcontrol;
  e: TEdit;
  l: tlabel;
  c: TCheckBox;
begin
  {$ifdef windows}
  cb_use_deengvm.visible:=isDEENGVMCapable and has_ept_support and (processhandler.system_architecture=arch_x86);
  if isRunningDEENGVM and (debuggerthread=nil) then
    cb_use_deengvm.checked:=true;
  {$else}
  cb_use_deengvm.Visible := False;

  {$endif}
  label10.Visible := cb_use_deengvm.Visible and cb_use_deengvm.Checked;
  edt_pa.Visible := cb_use_deengvm.Visible and cb_use_deengvm.Checked;

  {$ifndef NEWCHANGEREGONX86}
  if processhandler.system_architecture = arch_x86 then
  begin
    if processhandler.is64bit then
      pref := 'R'
    else
      pref := 'E';

    label1.Caption := pref + 'AX';
    label2.Caption := pref + 'BX';
    label3.Caption := pref + 'CX';
    label4.Caption := pref + 'DX';
    label5.Caption := pref + 'SI';
    label6.Caption := pref + 'DI';
    label7.Caption := pref + 'BP';
    label8.Caption := pref + 'SP';
    label9.Caption := pref + 'IP';
  end
  else
  {$endif}
  begin

    contextinfo := get_best_context_handler;
    gpr := contextinfo.get_general_purpose_registers;
    gpf := contextinfo.get_general_purpose_flags;

    for i := pnl_registers.ControlCount - 1 downto 0 do
    begin
      if pnl_registers.Controls[i] = cb_use_deengvm then continue;
      if pnl_registers.Controls[i] = edt_pa then continue;
      if pnl_registers.Controls[i] = Label10 then continue;

      pnl_registers.Controls[i].Free;
    end;

    previous_control := edt_pa;

    for i := 0 to length(gpr^) - 1 do
    begin
      e := TEdit.Create(self);
      e.tag := ptruint(@gpr^[i]);

      e.AnchorSideRight.Side := asrRight;
      e.AnchorSideRight.Control := pnl_registers;
      e.AnchorSideTop.side := asrBottom;
      e.anchorsidetop.Control := previous_control;
      e.BorderSpacing.Top := 2;
      e.anchors := [akTop, akRight];
      e.Width := edt_pa.Width;
      e.parent := pnl_registers;

      l := tlabel.Create(self);
      l.AnchorSideTop.Side := asrCenter;
      l.AnchorSideTop.Control := e;
      l.AnchorSideRight.Side := asrLeft;
      l.AnchorSideRight.Control := e;
      l.BorderSpacing.left := 8;
      l.BorderSpacing.right := 2;
      l.Caption := gpr^[i].Name;
      l.anchors := [akTop, akRight];
      l.parent := pnl_registers;

      previous_control := e;
    end;

    for i := pnl_flags.ControlCount - 1 downto 0 do
    begin
      if pnl_flags.Controls[i] = lbl_flags then continue;
      pnl_flags.Controls[i].Free;
    end;

    previous_control := lbl_flags;

    for i := 0 to length(gpf^) - 1 do
    begin
      if gpf^[i].size = 1 then
      begin
        c := TCheckBox.Create(self);
        c.Caption := gpf^[i].Name;
        c.AllowGrayed := True;
        c.State := cbGrayed;
        c.AnchorSideTop.Control := previous_control;
        c.AnchorSideTop.side := asrBottom;
        c.AnchorSideLeft.Control := lbl_flags;
        c.AnchorSideLeft.side := asrLeft;
        c.parent := pnl_flags;

        previous_control := c;
      end
      else
      begin
        e := TEdit.Create(self);
        e.AnchorSideTop.Control := previous_control;
        e.AnchorSideTop.side := asrBottom;
        e.AnchorSideLeft.Control := lbl_flags;
        e.AnchorSideLeft.side := asrLeft;
        e.TextHint := gpf^[i].Name;
        e.parent := pnl_flags;

        previous_control := e;
      end;
    end;

  end;
end;

procedure tfrm_modify_registers.FormResize(Sender: TObject);
var
  d: integer;
begin
  BeginUpdateBounds;
  LockRealizeBounds;

  if cb_change_ext.Checked then
    d := clientwidth - ext_scrollbox.Width - (pnl_flags.Left + pnl_flags.Width)
  else
    d := clientwidth - (pnl_flags.Left + pnl_flags.Width);

  edt_pa.Width := edt_pa.Width + d;

  UnlockRealizeBounds;
  EndUpdateBounds;
end;

procedure tfrm_modify_registers.FormShow(Sender: TObject);
var
  i, j: integer;
  pex: PExtended;
  d: double;
  n: byte;

  xmmp: PXMMFIELDS;

  pd: pdouble;
begin

  {$ifndef NEWCHANGEREGONX86}
  if not processhandler.is64Bit then
  begin
    label17.Visible := False;
    label18.Visible := False;
    label19.Visible := False;
    label20.Visible := False;
    label21.Visible := False;
    label22.Visible := False;
    label23.Visible := False;
    label24.Visible := False;

    edt_r8.Visible := False;
    edt_r9.Visible := False;
    edt_r10.Visible := False;
    edt_r11.Visible := False;
    edt_r12.Visible := False;
    edt_r13.Visible := False;
    edt_r14.Visible := False;
    edt_r15.Visible := False;
    DoAutoSize;
  end;
  {$endif}

  autosize := False;

  cb_change_ext.left := edt_pa.left;

  Constraints.MinHeight := cb_change_ext.top + cb_change_ext.Height + panel1.Height + 6;

  if has_existing_bp then
  begin
    {$ifndef NEWCHANGEREGONX86}
    if processhandler.system_architecture = arch_x86 then
    begin
      if (current_bp.changereg.change_FP or current_bp.changereg.change_XMM) > 0 then
        cb_change_ext.Checked := True;

      if cb_change_ext.Checked then
      begin
        for i := 0 to 7 do
        begin
          if (current_bp.changereg.change_FP and (1 shl i)) > 0 then
          begin
            pex := pextended(ptruint(@current_bp.changereg.new_FP0) + 16 * i);
            {$ifndef cpux86_64}
            floats[i].edt.Text := floattostr(pex^);
            {$else}
            extendedtodouble(pex,d);
            floats[i].edt.Text:=floattostr(d);
            {$endif}
          end;
        end;

        for i := 0 to
          {$ifdef cpu32}
7
          {$else}
          15
          {$endif}
          do
        begin
          n := (current_bp.changereg.change_XMM shr (i * 4)) and $f;
          if n > 0 then
          begin
            xmmp := PXMMFIELDS(ptruint(@current_bp.changereg.new_XMM0) + i * 16);
            xmms[i].double := current_bp.changereg.uses_double and (1 shl i) > 0;
            if xmms[i].double then
            begin

              for j := 0 to 1 do
              begin
                if (n and (1 shl (j * 2))) > 0 then
                begin
                  pd := @xmmp[j * 2];
                  xmms[i].Edits[j].edt.Text := floattostr(pd^);
                end;
              end;
            end
            else
            begin

              for j := 0 to 3 do
                if (n and (1 shl j)) > 0 then
                  xmms[i].Edits[j].edt.Text := floattostr(psingle(@xmmp[j])^);

            end;
          end;
        end;
      end;
    end
    else
      {$endif}
    begin

    end;
  end;
end;

procedure tfrm_modify_registers.scroll_box1_click(Sender: TObject);
begin

end;

initialization
  {$i frmModifyRegistersUnit.lrs}

end.
