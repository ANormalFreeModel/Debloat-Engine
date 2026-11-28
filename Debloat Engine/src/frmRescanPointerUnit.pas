unit frmRescanPointerUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, LResources, EditBtn, contnrs, cefuncproc, symbolhandler,
  multilineinputqueryunit, lua, lualib, lauxlib, registry, resolve, betterControls;

type

  tfrm_rescan_pointer = class(TForm)
    Button1: TButton;
    Button2: TButton;
    cb_base_pointer_must_be_in_range: TCheckBox;
    cb_delay: TCheckBox;
    cb_lua_filter: TCheckBox;
    cb_must_end_with_specific_offsets: TCheckBox;
    cb_must_start_with_specific_offsets: TCheckBox;
    cb_no_value_check: TCheckBox;
    cb_filter_out_accessible: TCheckBox;
    cb_repeat: TCheckBox;
    cb_use_saved_pointermap: TCheckBox;
    cb_value_type: TComboBox;
    cb_change_base_pointer_offset: TCheckBox;
    edt_new_base: TEdit;
    edt_address: TEdit;
    edt_base_end: TEdit;
    edt_base_start: TEdit;
    edt_delay: TEdit;
    edt_rescan_function: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    lbl_original_base: TLabel;
    lbl_offset: TLabel;
    lbl_and: TLabel;
    lbl_lua_params: TLabel;
    od_load_pointermap: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    pnl_range_offset: TPanel;
    pnl_buttons: TPanel;
    rb_find_address: TRadioButton;
    rb_find_value: TRadioButton;
    procedure btn_notify_specific_i_ps_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure cb_base_pointer_must_be_in_range_change(Sender: TObject);
    procedure cb_broadcast_change(Sender: TObject);
    procedure cb_change_base_pointer_offset_change(Sender: TObject);
    procedure cb_distributed_rescan_change(Sender: TObject);
    procedure cb_lua_filter_change(Sender: TObject);
    procedure cb_must_end_with_specific_offsets_change(Sender: TObject);
    procedure cb_must_start_with_specific_offsets_change(Sender: TObject);
    procedure cb_no_value_check_change(Sender: TObject);
    procedure cb_filter_out_accessible_change(Sender: TObject);
    procedure cb_use_saved_pointermap_change(Sender: TObject);
    procedure edt_new_base_change(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure notebook1_change_bounds(Sender: TObject);
    procedure rb_find_address_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

    startoffsets: TComponentList;
    endoffsets: TComponentList;

    btn_add_end_offset, btn_remove_end_offset: TButton;
    btn_add_start_offset, btn_remove_start_offset: TButton;
    lbl_info_first_offset, lbl_info_last_offset: TLabel;

    fdelay: integer;
    f_base_start: ptruint;
    f_base_end: ptruint;

    iplist: TStringList;
    fOffset: ptrint;
    procedure setOffset(o: ptrint);
    function getOffset: ptrint;

    procedure updatepositions;
    procedure btn_add_start_offset_click(Sender: TObject);
    procedure btn_remove_start_offset_click(Sender: TObject);
    procedure btn_add_end_offset_click(Sender: TObject);
    procedure btn_remove_end_offset_click(Sender: TObject);
  public
    resolvediplist: array of THostAddr;
    distributedport: integer;
    canceled: boolean;

    start_offset_values, endoffsetvalues: array of dword;
    property Delay: integer read fdelay;
    property BaseStart: ptruint read f_base_start;
    property base_end: ptruint read f_base_end;
    property offset: ptrint read getOffset write setOffset;
  end;

implementation

uses LuaHandler, mainunit2;

resourcestring
  rs_not_all_the_start_offsets_have_been_filled_in =
    'Not all the start offsets have ' + 'been filled in';
  rs_not_all_the_end_offsets_have_been_filled_in =
    'Not all the end offsets have been ' + 'filled in';
  rsAdd = 'Add';
  rsRemove = 'Remove';
  rs_rp_the_function =
    'The function %s(base, offsets, target) has not yet been defined. Please define it first';
  rs_rp_ip_list = 'IP List';
  rs_rp_enter_the_ip_addresses_to_notify_explicitly =
    'Enter the IP addresses to notify explicitly';
  rs_rp_last_offset = 'Last offset';
  rs_rp_first_offset = 'First offset';
  rs_rp_use_saved_pointermap = 'Use saved pointermap: ';
  rs_rp_use_saved_pointermap2 = 'Use saved pointermap';

procedure tfrm_rescan_pointer.rb_find_address_click(Sender: TObject);
begin
  if rb_find_address.Checked then
  begin
    edt_address.Width := cb_value_type.Left + cb_value_type.Width - edt_address.Left;
    cb_value_type.Visible := False;
  end
  else
  begin
    edt_address.Width := panel2.Width;
    cb_value_type.Visible := True;
  end;
end;

procedure tfrm_rescan_pointer.cb_base_pointer_must_be_in_range_change(Sender: TObject);
begin
  edt_base_start.Enabled := cb_base_pointer_must_be_in_range.Checked;
  lbl_and.Enabled := cb_base_pointer_must_be_in_range.Checked;
  edt_base_end.Enabled := cb_base_pointer_must_be_in_range.Checked;
end;

procedure tfrm_rescan_pointer.cb_broadcast_change(Sender: TObject);
begin

end;

procedure tfrm_rescan_pointer.cb_change_base_pointer_offset_change(Sender: TObject);
begin
  pnl_range_offset.Enabled := cb_change_base_pointer_offset.Checked;
end;

procedure tfrm_rescan_pointer.cb_distributed_rescan_change(Sender: TObject);
begin

end;

procedure tfrm_rescan_pointer.cb_lua_filter_change(Sender: TObject);
begin
  edt_rescan_function.Enabled := cb_lua_filter.Checked;
end;

procedure tfrm_rescan_pointer.Button1Click(Sender: TObject);
var
  i: integer;
  s: string;
  r: THostResolver;
  lua_vm: PLua_state;
begin

  lua_vm := get_lua_state;

  fDelay := StrToInt(edt_delay.Text);

  f_base_start := symhandler.get_address_from_name(edt_base_start.Text);
  f_base_end := symhandler.get_address_from_name(edt_base_end.Text);

  if startoffsets <> nil then
  begin
    setlength(start_offset_values, startoffsets.Count);

    for i := 0 to startoffsets.Count - 1 do
    begin
      s := TEdit(startoffsets[i]).Text;
      if length(s) = 0 then
        raise Exception.Create(rs_not_all_the_start_offsets_have_been_filled_in);

      if s[1] = '-' then
        start_offset_values[i] := StrToInt('-$' + copy(s, 2, length(s)))
      else
        start_offset_values[i] := StrToInt('$' + s);
    end;
  end
  else
    setlength(start_offset_values, 0);

  if endoffsets <> nil then
  begin
    setlength(endOffsetValues, endoffsets.Count);

    for i := 0 to Endoffsets.Count - 1 do
    begin
      s := TEdit(Endoffsets[i]).Text;
      if length(s) = 0 then
        raise Exception.Create(rs_not_all_the_end_offsets_have_been_filled_in);

      if s[1] = '-' then
        Endoffsetvalues[i] := StrToInt('-$' + copy(s, 2, length(s)))
      else
        Endoffsetvalues[i] := StrToInt('$' + s);
    end;
  end
  else
    setlength(endoffsetvalues, 0);

  if cb_lua_filter.Checked then
  begin

    lua_getglobal(lua_vm, PChar(edt_rescan_function.Text));
    try
      if not lua_isfunction(lua_vm, -1) then
        raise Exception.Create(format(rs_rp_the_function, [edt_rescan_function.Text]));
    finally
      lua_pop(lua_vm, 1);
    end;

  end;

  edt_new_base_change(edt_new_base);

  canceled := False;
  modalresult := mrOk;
end;

procedure tfrm_rescan_pointer.button2_click(Sender: TObject);
begin
  canceled := True;
  modalresult := mrCancel;
end;

procedure tfrm_rescan_pointer.btn_notify_specific_i_ps_click(Sender: TObject);
var
  reg: Tregistry;
begin
  reg := TRegistry.Create;
  try
    if multiline_input_query(rs_rp_ip_list, rs_rp_enter_the_ip_addresses_to_notify_explicitly,
      iplist) then
    begin
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\' + strDebloatEngine, True) then
        reg.WriteString('Worker IP List', iplist.Text);
    end;

  finally
    reg.Free;
  end;
end;

procedure tfrm_rescan_pointer.cb_must_end_with_specific_offsets_change(Sender: TObject);
var
  e: TEdit;
begin
  if cb_must_end_with_specific_offsets.Checked then
  begin

    endoffsets := TComponentList.Create;
    endoffsets.OwnsObjects := True;

    e := TEdit.Create(self);
    e.AnchorSideTop.Control := cb_must_end_with_specific_offsets;
    e.AnchorSideTop.Side := asrBottom;
    e.AnchorSideLeft.Control := cb_must_end_with_specific_offsets;
    e.AnchorSideLeft.Side := asrLeft;
    e.Parent := panel1;
    endoffsets.Add(e);

    if lbl_info_last_offset = nil then
    begin
      lbl_info_last_offset := TLabel.Create(self);
      lbl_info_last_offset.Caption := rs_rp_last_offset;
      lbl_info_last_offset.BorderSpacing.Left := 7;
      lbl_info_last_offset.parent := panel1;
      lbl_info_last_offset.Visible := False;
    end;

    lbl_info_last_offset.AnchorSideLeft.Control := e;
    lbl_info_last_offset.AnchorSideLeft.Side := asrRight;
    lbl_info_last_offset.AnchorSideTop.Control := e;
    lbl_info_last_offset.AnchorSideTop.Side := asrCenter;

    if btn_add_end_offset = nil then
    begin
      btn_add_end_offset := TButton.Create(self);
      btn_add_end_offset.Constraints.MinWidth := 60;
      btn_add_end_offset.autosize := True;
      btn_add_end_offset.Caption := rsAdd;
      btn_add_end_offset.onclick := btn_add_end_offset_click;
      btn_add_end_offset.parent := panel1;
    end;

    btn_add_end_offset.AnchorSideLeft.Control := e;
    btn_add_end_offset.AnchorSideLeft.Side := asrRight;
    btn_add_end_offset.AnchorSideTop.Control := e;
    btn_add_end_offset.AnchorSideTop.Side := asrCenter;
    btn_add_end_offset.BorderSpacing.Left := 7;

    if btn_remove_end_offset = nil then
    begin
      btn_remove_end_offset := TButton.Create(self);
      btn_remove_end_offset.Caption := rsRemove;
      btn_remove_end_offset.Constraints.MinWidth := 60;
      btn_remove_end_offset.AnchorSideLeft.Control := btn_add_end_offset;
      btn_remove_end_offset.AnchorSideLeft.Side := asrRight;
      btn_remove_end_offset.AnchorSideTop.Control := btn_add_end_offset;
      btn_remove_end_offset.AnchorSideTop.Side := asrTop;
      btn_remove_end_offset.BorderSpacing.Left := 7;
      btn_remove_end_offset.AutoSize := True;
      btn_remove_end_offset.OnClick := btn_remove_end_offset_click;
      btn_remove_end_offset.parent := panel1;
    end;

    btn_add_end_offset.Visible := True;
    btn_remove_end_offset.Visible := True;
  end
  else
  begin

    if btn_add_end_offset <> nil then
      btn_add_end_offset.Visible := False;

    if btn_remove_end_offset <> nil then
      btn_remove_end_offset.Visible := False;

    if lbl_info_last_offset <> nil then
      lbl_info_last_offset.Visible := False;

    if endoffsets <> nil then
      FreeAndNil(endoffsets);
  end;

  updatePositions;
end;

procedure tfrm_rescan_pointer.cb_must_start_with_specific_offsets_change(Sender: TObject);
var
  e: TEdit;
begin
  if cb_must_start_with_specific_offsets.Checked then
  begin

    startoffsets := TComponentList.Create;
    startoffsets.OwnsObjects := True;

    e := TEdit.Create(self);
    e.AnchorSideTop.Control := cb_must_start_with_specific_offsets;
    e.AnchorSideTop.Side := asrBottom;
    e.AnchorSideLeft.Control := cb_must_start_with_specific_offsets;
    e.AnchorSideLeft.Side := asrLeft;
    e.Parent := panel1;
    startoffsets.Add(e);

    if lbl_info_first_offset = nil then
    begin
      lbl_info_first_offset := TLabel.Create(self);
      lbl_info_first_offset.Caption := rs_rp_first_offset;
      lbl_info_first_offset.parent := panel1;
      lbl_info_first_offset.BorderSpacing.Left := 7;

      lbl_info_first_offset.Visible := False;
    end;
    lbl_info_first_offset.AnchorSideLeft.Control := e;
    lbl_info_first_offset.AnchorSideLeft.Side := asrRight;
    lbl_info_first_offset.AnchorSideTop.Control := e;
    lbl_info_first_offset.AnchorSideTop.Side := asrCenter;

    if btn_add_start_offset = nil then
    begin
      btn_add_start_offset := TButton.Create(self);
      btn_add_start_offset.Caption := rsAdd;
      btn_add_start_offset.Constraints.MinWidth := 60;
      btn_add_start_offset.AutoSize := True;

      btn_add_start_offset.onclick := btn_add_start_offset_click;
      btn_add_start_offset.parent := panel1;
    end;

    btn_add_start_offset.AnchorSideLeft.Control := e;
    btn_add_start_offset.AnchorSideLeft.Side := asrRight;
    btn_add_start_offset.AnchorSideTop.Control := e;
    btn_add_start_offset.AnchorSideTop.Side := asrCenter;
    btn_add_start_offset.BorderSpacing.Left := 7;

    if btn_remove_start_offset = nil then
    begin
      btn_remove_start_offset := TButton.Create(self);
      btn_remove_start_offset.Caption := rsRemove;
      btn_remove_start_offset.Constraints.MinWidth := 60;
      btn_remove_start_offset.AnchorSideLeft.Control := btn_add_start_offset;
      btn_remove_start_offset.AnchorSideLeft.Side := asrRight;
      btn_remove_start_offset.AnchorSideTop.Control := btn_add_start_offset;
      btn_remove_start_offset.AnchorSideTop.Side := asrTop;
      btn_remove_start_offset.BorderSpacing.Left := 7;
      btn_remove_start_offset.AutoSize := True;
      btn_remove_start_offset.OnClick := btn_remove_start_offset_click;
      btn_remove_start_offset.parent := panel1;
    end;

    btn_add_start_offset.Visible := True;
    btn_remove_start_offset.Visible := True;

    cb_must_end_with_specific_offsets.AnchorSideTop.Control := btn_add_start_offset;
  end
  else
  begin
    cb_must_end_with_specific_offsets.AnchorSideTop.Control := cb_must_start_with_specific_offsets;

    if btn_add_start_offset <> nil then
      btn_add_start_offset.Visible := False;

    if btn_remove_start_offset <> nil then
      btn_remove_start_offset.Visible := False;

    if lbl_info_first_offset <> nil then
      lbl_info_first_offset.Visible := False;

    if startoffsets <> nil then
      FreeAndNil(startoffsets);
  end;

  updatePositions;
end;

procedure tfrm_rescan_pointer.cb_no_value_check_change(Sender: TObject);
var
  newstate: boolean;
begin
  newstate := not cb_no_value_check.Checked;

  if cb_no_value_check.Checked then cb_filter_out_accessible.Checked := False;
  if newstate and cb_filter_out_accessible.Checked then exit;

  rb_find_address.Enabled := newstate;
  rb_find_value.Enabled := newstate;
  edt_address.Enabled := newstate;
  cb_value_type.Enabled := newstate;
end;

procedure tfrm_rescan_pointer.cb_filter_out_accessible_change(Sender: TObject);
var
  newstate: boolean;
begin
  newstate := not cb_filter_out_accessible.Checked;

  if cb_filter_out_accessible.Checked then cb_no_value_check.Checked := False;
  if newstate and cb_no_value_check.Checked then exit;

  rb_find_address.Enabled := newstate;
  rb_find_value.Enabled := newstate;
  edt_address.Enabled := newstate;
  cb_value_type.Enabled := newstate;
end;

procedure tfrm_rescan_pointer.cb_use_saved_pointermap_change(Sender: TObject);
begin
  if cb_use_saved_pointermap.Checked then
  begin
    if od_load_pointermap.Execute then
      cb_use_saved_pointermap.Caption :=
        rs_rp_use_saved_pointermap + ExtractFileName(od_load_pointermap.FileName)
    else
      cb_use_saved_pointermap.Checked := False;
  end
  else
    cb_use_saved_pointermap.Caption := rs_rp_use_saved_pointermap2;

  if cb_use_saved_pointermap.Checked then
  begin
    rb_find_value.Checked := False;
    rb_find_value.Enabled := False;
    rb_find_address.Checked := True;
    cb_repeat.Checked := False;
    cb_repeat.Enabled := False;

    cb_delay.Checked := False;
    cb_delay.Enabled := False;
  end
  else
  begin
    rb_find_value.Enabled := True;
    cb_repeat.Enabled := True;

    cb_delay.Enabled := True;
  end;
end;

procedure tfrm_rescan_pointer.setOffset(o: ptrint);
begin
  foffset := o;
  if fOffset < 0 then
    lbl_offset.Caption := '=-' + inttohex(-fOffset, 1)
  else
    lbl_offset.Caption := '=' + inttohex(fOffset, 1);
end;

function tfrm_rescan_pointer.getOffset: ptrint;
begin
  if cb_change_base_pointer_offset.Checked then
    Result := fOffset
  else
    Result := 0;
end;

procedure tfrm_rescan_pointer.edt_new_base_change(Sender: TObject);
var
  i: PtrInt;
begin
  try
    offset := symhandler.get_address_from_name(edt_new_base.Text) - StrToInt(
      '$' + lbl_original_base.Caption);
    edt_new_base.font.color := clDefault
  except
    edt_new_base.font.color := clred;
  end;
end;

procedure tfrm_rescan_pointer.FormDestroy(Sender: TObject);
begin
  if iplist <> nil then
    FreeAndNil(iplist);
end;

procedure tfrm_rescan_pointer.FormShow(Sender: TObject);
begin
  edt_rescan_function.Constraints.MinWidth := canvas.TextWidth('RescanFilter ');
  updatePositions;
end;

procedure tfrm_rescan_pointer.notebook1_change_bounds(Sender: TObject);
begin

end;

procedure tfrm_rescan_pointer.updatePositions;
var
  e: TEdit;
  i: integer;
  nextstart: integer;
begin

end;

procedure tfrm_rescan_pointer.btn_add_start_offset_click(Sender: TObject);
var
  e: TEdit;
begin
  e := TEdit.Create(self);
  e.AnchorSideTop.Control := tcontrol(startoffsets[startoffsets.Count - 1]);
  e.AnchorSideTop.Side := asrBottom;

  e.AnchorSideLeft.Control := tcontrol(startoffsets[0]);
  e.AnchorSideLeft.Side := asrLeft;
  e.BorderSpacing.Top := 2;
  e.Parent := panel1;

  btn_add_start_offset.AnchorSideTop.Control := e;

  startoffsets.Add(e);
  lbl_info_first_offset.Visible := True;
  updatePositions;
end;

procedure tfrm_rescan_pointer.btn_remove_start_offset_click(Sender: TObject);
begin
  if startoffsets.Count = 1 then
    cb_must_start_with_specific_offsets.Checked := False
  else
  begin
    btn_add_start_offset.AnchorSideTop.Control := tcontrol(startoffsets[startoffsets.Count - 2]);
    startoffsets.Delete(startoffsets.Count - 1);

    lbl_info_first_offset.Visible := startoffsets.Count > 1;
  end;

  updatePositions;
end;

procedure tfrm_rescan_pointer.btn_add_end_offset_click(Sender: TObject);
var
  e: TEdit;
  prev: TEdit;
begin
  e := TEdit.Create(self);
  e.AnchorSideTop.Control := cb_must_end_with_specific_offsets;
  e.AnchorSideTop.Side := asrBottom;
  e.AnchorSideLeft.Control := cb_must_end_with_specific_offsets;
  e.AnchorSideLeft.Side := asrLeft;
  e.Parent := panel1;
  btn_add_end_offset.AnchorSideTop.Control := e;

  prev := TEdit(endoffsets[0]);
  DisableAutoSizing;
  prev.AnchorSideTop.Control := e;
  prev.BorderSpacing.Top := 2;
  EnableAutoSizing;

  lbl_info_last_offset.Visible := True;
  endoffsets.Insert(0, e);
  updatePositions;
end;

procedure tfrm_rescan_pointer.btn_remove_end_offset_click(Sender: TObject);
begin
  if endoffsets.Count = 1 then
    cb_must_end_with_specific_offsets.Checked := False
  else
  begin
    DisableAutoSizing;
    tcontrol(endoffsets[1]).AnchorSideTop.Control := cb_must_end_with_specific_offsets;
    tcontrol(endoffsets[1]).BorderSpacing.Top := 0;
    EnableAutoSizing;
    btn_add_end_offset.AnchorSideTop.Control := tcontrol(endoffsets[1]);
    endoffsets.Delete(0);

    lbl_info_last_offset.Visible := endoffsets.Count > 1;

    updatePositions;
  end;
end;

procedure tfrm_rescan_pointer.FormCreate(Sender: TObject);
var
  reg: Tregistry;
begin
  rb_find_address_click(rb_find_address);

  {$ifdef cpu64}
  edt_base_start.text:='0000000000000000';
  edt_base_end.text:='FFFFFFFFFFFFFFFF';
  {$else}
  edt_base_start.Text := '00000000';
  edt_base_end.Text := 'FFFFFFFF';
  {$endif}

  iplist := TStringList.Create;

  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
    begin
      if reg.ValueExists('Worker IP List') then
        iplist.Text := reg.ReadString('Worker IP List');
    end;

  finally
    reg.Free;
  end;

  lbl_original_base.BorderSpacing.Top :=
    (edt_new_base.Height div 2) - (lbl_original_base.Height div 2);
end;

initialization
  {$i frmRescanPointerUnit.lrs}

end.
