unit formAddressChangeUnit;

{$MODE Delphi}

{$warn 3057 off}

interface

uses
  {$ifdef darwin}
  macport, lcltype,
  {$endif}
  {$ifdef windows}
  windows, win32proc,
  {$endif}
  LCLIntf, LResources, LMessages, Messages, SysUtils, Variants,
  Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls,
  Buttons, Arrow, Spin, Menus, CEFuncProc, NewKernelHandler, symbolhandler,
  memoryrecordunit, types, byteinterpreter, Math, CustomTypeHandler,
  commonTypeDefs, lua, lualib, lauxlib,
  luahandler{$ifdef windows}, CommCtrl{$endif}, LuaClass, Clipbrd,
  DPIHelper, betterControls;

const
  wm_disable_pointer = WM_USER + 1;

type
  tform_address_change = class;
  TPointerInfo = class;

  t_offset_info = class
  private
    fowner: TPointerInfo;
    f_base_address: ptruint;
    fOffset: integer;
    f_offset_string: string;
    f_invalid_offset: boolean;
    fSpecial: boolean;

    lbl_pointer_address_to_value: TLabel;

    edt_offset: TEdit;
    sb_decrease, sb_increase: TSpeedButton;
    istop: boolean;

    repeatstart: dword;
    repeattimer: TTimer;
    repeatdirection: integer;
    stepsize: integer;
    f_reinterpret_update_only: boolean;
    f_only_update_after_interval: boolean;
    f_update_interval: integer;
    procedure setOffset(o: integer);
    procedure set_offset_string(os: string);
    procedure offsetchange(Sender: TObject);

    procedure repeat_click(Sender: TObject);
    procedure decrease_down(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: integer);
    procedure increase_down(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: integer);
    procedure increase_decrease_up(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);

    procedure decrease_click(Sender: TObject);
    procedure increase_click(Sender: TObject);
    procedure set_base_address(address: ptruint);
  public
    constructor Create(parent_pointer: TPointerinfo);
    destructor Destroy; override;
    function get_address_this_points_to(var address: ptruint): boolean;
    procedure setTop;
    procedure update_labels;
    function parse_offset: boolean;
    property owner: TPointerinfo read fowner;
    property offset: integer read foffset write setOffset;
    property offsetString: string read f_offset_string write set_offset_string;
    property invalid_offset: boolean read f_invalid_offset;
    property baseAddress: ptruint read f_base_address write set_base_address;
    property special: boolean read fspecial;

    property only_update_with_reinterpret: boolean
      read f_reinterpret_update_only write f_reinterpret_update_only;
    property only_update_after_interval: boolean
      read f_only_update_after_interval write f_only_update_after_interval;
    property UpdateInterval: integer read f_update_interval write f_update_interval;
  end;

  TPointerInfo = class(TCustomPanel)
  private
    fowner: tform_address_change;
    f_base_address: ptruint;
    f_invalid_base_address: boolean;
    fError: boolean;
    baseAddress: TEdit;
    base_value: Tlabel;

    offsets: TList;

    btn_add_offset: TButton;
    btn_remove_offset: TButton;
    base_address_min_width: integer;
    procedure selfdestruct;
    procedure basechange(Sender: TObject);

    procedure add_offset_click(Sender: TObject);
    procedure remove_offset_click(Sender: TObject);
    function get_value_left: integer;
    function getOffset(index: integer): t_offset_info;
    function get_offset_count: integer;

    function get_address_this_points_to(var address: ptruint): boolean;
  protected
    procedure DoOnResize; override;
  public
    property owner: tform_address_change read fowner;
    property value_left: integer read get_value_left;
    property error: boolean read ferror;
    property invalid_base_address: boolean read f_invalid_base_address;
    property offset_count: integer read get_offset_count;
    property offset[Index: integer]: t_offset_info read getOffset;

    procedure processAddress;
    procedure setup_positions_and_sizes;

    procedure add_offset_around_selected_offset(const add_above: boolean;
      const selected_offset: t_offset_info);
    procedure append_offset(newOffset: t_offset_info);

    constructor Create(owner: tform_address_change);
    destructor Destroy; override;

  end;

  tform_address_change = class(TForm)
    cbCodePage: TCheckBox;
    cb_hex: TCheckBox;
    cb_signed: TCheckBox;
    edit_description: TEdit;
    ca_image_list: TImageList;
    hex_and_signed_panel: TPanel;
    label_type: TLabel;
    label_description: TLabel;
    lbl_value: TLabel;
    mi_copy_final_address_to_clipboard: TMenuItem;
    mi_copy_value_to_clipboard: TMenuItem;
    mi_add_offset_above: TMenuItem;
    mi_add_offset_below: TMenuItem;
    mi_remove_offset: TMenuItem;
    miSeparator: TMenuItem;
    miCut: TMenuItem;
    miCopy: TMenuItem;
    miPaste: TMenuItem;
    mi_add_address_to_list: TMenuItem;
    mi_copy_address_to_clipboard: TMenuItem;
    mi_update_on_reinterpret_only: TMenuItem;
    mi_update_after_interval: TMenuItem;
    mi_update_separator: TMenuItem;
    pm_pointer_row: TPopupMenu;
    pnl_bitinfo: TPanel;
    cb_unicode: TCheckBox;
    cb_var_type: TComboBox;
    edtSize: TEdit;
    edit_address: TEdit;
    btnOk: TButton;
    btnCancel: TButton;
    cb_pointer: TCheckBox;
    label_address: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label2: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    lengthlabel: TLabel;
    pnl_extra: TPanel;
    pm_offset: TPopupMenu;
    pm_value: TPopupMenu;
    RadioButton1: TRadioButton;
    RadioButton2: TRadioButton;
    radio_button3: TRadioButton;
    radio_button4: TRadioButton;
    radio_button5: TRadioButton;
    radio_button6: TRadioButton;
    radio_button7: TRadioButton;
    radio_button8: TRadioButton;
    Timer1: TTimer;
    Timer2: TTimer;
    procedure btn_cancel_click(Sender: TObject);
    procedure cb_code_page_change(Sender: TObject);
    procedure cb_hex_change(Sender: TObject);
    procedure cb_signed_change(Sender: TObject);
    procedure cb_unicode_change(Sender: TObject);
    procedure cb_var_type_change(Sender: TObject);
    procedure edit_address_change(Sender: TObject);
    procedure cb_pointer_click(Sender: TObject);
    procedure btnOkClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure mi_copy_final_address_to_clipboard_click(Sender: TObject);
    procedure mi_copy_value_to_clipboard_click(Sender: TObject);
    procedure mi_add_address_to_list_click(Sender: TObject);
    procedure mi_copy_address_to_clipboard_click(Sender: TObject);
    procedure mi_add_offset_above_click(Sender: TObject);
    procedure mi_add_offset_below_click(Sender: TObject);
    procedure mi_remove_offset_click(Sender: TObject);
    procedure mi_copy_click(Sender: TObject);
    procedure mi_cut_click(Sender: TObject);
    procedure miPasteClick(Sender: TObject);
    procedure mi_update_after_interval_click(Sender: TObject);
    procedure mi_update_on_reinterpret_only_click(Sender: TObject);
    procedure pm_offset_popup(Sender: TObject);
    procedure pnl_extra_resize(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure timer2_timer(Sender: TObject);
  private
    pointerinfo: TPointerInfo;
    f_memory_record: t_memory_record;
    delayedpointerresize: boolean;
    shown: boolean;
    loaded_width: boolean;
    procedure offset_key_press(Sender: TObject; var key: char);
    procedure processaddress;
    procedure apply_memory_record;
    procedure set_memory_record(rec: t_memory_record);
    procedure delayed_resize;
    procedure adjust_height;
    procedure pointer_info_resize(Sender: TObject);

    procedure disable_pointer_external(var m: TMessage); message wm_disable_pointer;
    procedure set_var_type(vt: t_variable_type);
    function get_var_type: t_variable_type;
    procedure sLength(l: integer);
    function g_length: integer;
    procedure set_startbit(b: integer);
    function get_start_bit: integer;
    procedure set_unicode(state: boolean);
    function getUnicode: boolean;
    procedure setCodePage(state: boolean);
    function getCodePage: boolean;
    procedure setDescription(s: string);
    function getDescription: string;
    procedure setAddress(var address: string; var offsets: t_memrec_offset_list);
  public
    index: integer;
    index2: integer;
    focus_description: boolean;
    property memory_record: t_memory_record read f_memory_record write set_memory_record;
    property vartype: t_variable_type read get_var_type write set_var_type;
    property length: integer read g_length write sLength;
    property startbit: integer read get_start_bit write set_startbit;
    property unicode: boolean read getUnicode write set_unicode;
    property codepage: boolean read getCodepage write setCodepage;
    property description: string read getDescription write setDescription;
  end;

var
  formAddressChange: tform_address_change;

implementation

uses MainUnit, formsettingsunit, ProcessHandlerUnit, Parsers, vartypestrings;

resourcestring
  rs_this_pointer_points_to_address = 'This pointer points to address';
  rs_the_offset_you_chose_brings_it_to = 'The offset you chose brings it to';
  rs_result_of_next_pointer = 'Result of next pointer';
  rs_address_of_pointer = 'Address of pointer';
  rs_offset_hex = 'Offset (Hex)';
  rs_fill_in_the_nr_of_bytes_after_the_location_the_pointer_points =
    'Fill in the nr. of bytes after the location the pointer points to';
  rs_is_not_a_valid_offset = '%s is not a valid offset';
  rs_not_all_offsets_have_been_filled_in = 'Not all offsets have been filled in';
  rs_ac_add_offset = 'Add Offset';
  rs_ac_add_offset_hint =
    'Click: Add New Offset. Ctrl+Click: Add New Offset to the opposite location';
  rs_ac_remove_offset = 'Remove Offset';
  rs_ac_remove_offset_hint =
    'Click: Remove Offset. Ctrl+Click: Remove Offset from the opposite location';

procedure t_offset_info.repeat_click(Sender: TObject);
begin
  if repeatdirection = 0 then
    decrease_click(nil)
  else
    increase_click(nil);

  repeattimer.Interval := max(10, 500 - ((GetTickCount - repeatstart) div 10));
end;

procedure t_offset_info.decrease_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if repeattimer <> nil then
    FreeAndNil(repeattimer);

  if ssCtrl in shift then
    stepsize := 1
  else if ssShift in shift then
    stepsize := ifthen(processhandler.pointersize = 8, 4, 8)
  else
    stepsize := ifthen(istop, 4, processhandler.pointersize);

  repeatstart := GetTickCount;
  repeatdirection := 0;

  repeattimer := TTimer.Create(self.owner.owner);
  repeattimer.Interval := 500;
  repeattimer.OnTimer := repeat_click;

  decrease_click(Sender);
end;

procedure t_offset_info.increase_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if repeattimer <> nil then
    FreeAndNil(repeattimer);

  if ssCtrl in shift then
    stepsize := 1
  else if ssShift in shift then
    stepsize := ifthen(processhandler.pointersize = 8, 4, 8)
  else
    stepsize := ifthen(istop, 4, processhandler.pointersize);

  repeatstart := GetTickCount;
  repeatdirection := 1;
  repeattimer := TTimer.Create(self.owner.owner);
  repeattimer.Interval := 500;
  repeattimer.OnTimer := repeat_click;

  increase_click(Sender);
end;

procedure t_offset_info.increase_decrease_up(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin

  if repeattimer <> nil then
    FreeAndNil(repeattimer);
end;

procedure t_offset_info.decrease_click(Sender: TObject);
begin
  if not fspecial then
    offset := offset - stepsize;
end;

procedure t_offset_info.increase_click(Sender: TObject);
begin
  if not fspecial then
    offset := offset + stepsize;
end;

function t_offset_info.get_address_this_points_to(var address: ptruint): boolean;
var
  x: ptruint;
begin

  Result := False;
  if not invalid_offset then
  begin
    address := 0;
    Result := ReadProcessMemory(processhandle, pointer(f_base_address + fOffset),
      @address, processhandler.pointersize, x);
  end;
end;

procedure t_offset_info.update_labels;
var
  Sbase: string;
  Soffset: string;
  Spointsto: string;
  sign: string;
  e: boolean;
  success: boolean;
  a: ptruint;
  newwidth: integer;
begin
  e := False;
  if owner.error then
  begin
    Sbase := '????????';
    e := True;
  end
  else
    Sbase := inttohex(f_base_address, 8);

  if invalid_offset then
  begin
    sign := '+';
    Soffset := '?';
    e := True;
  end
  else
  begin
    if fOffset >= 0 then
    begin
      sign := '+';
      Soffset := inttohex(fOffset, 1);
    end
    else
    begin
      sign := '-';
      Soffset := inttohex(-fOffset, 1);
    end;
  end;

  if not e then
  begin
    success := get_address_this_points_to(a);
    if success then
      SPointsTo := inttohex(a, 8)
    else
      SPointsTo := '????????';
  end
  else
  begin
    SPointsTo := '????????';
  end;

  if istop then
  begin
    if e then
      lbl_pointer_address_to_value.Caption := sbase + sign + soffset + ' = ????????'
    else
    begin
      if processhandler.is64bit then
        lbl_pointer_address_to_value.Caption :=
          sbase + sign + soffset + ' = ' + inttohex(qword(f_base_address + offset), 8)
      else
        lbl_pointer_address_to_value.Caption :=
          sbase + sign + soffset + ' = ' + inttohex(dword(f_base_address + offset), 8);

    end;
  end
  else
    lbl_pointer_address_to_value.Caption := '[' + sbase + sign + soffset + '] -> ' + SPointsTo;

end;

procedure t_offset_info.setOffset(o: integer);
begin
  offsetString := int_to_hex_signed(o, 1);
end;

function t_offset_info.parse_offset: boolean;
var
  e: boolean;
  stack: integer;
  lua_vm: Plua_state;
begin
  lua_vm := get_lua_state;
  f_invalid_offset := True;
  fSpecial := False;

  Result := True;

  try
    try

      foffset := str_to_q_word_ex(convert_hex_str_to_real_str(f_offset_string));
      f_invalid_offset := False;
    except
      if f_offset_string = '' then exit(False);
      fspecial := True;

      foffset := symhandler.get_address_from_name(f_offset_string, False, e);
      if e then
      begin

        stack := lua_gettop(lua_vm);
        try
          if luaL_loadstring(lua_vm, PChar('local memrec, address=...; return ' + f_offset_string)) <>
            0 then exit(False);

          luaclass_new_class(lua_vm, owner.owner.memory_record);
          lua_pushinteger(lua_vm, f_base_address);
          if lua.lua_pcall(lua_vm, 2, 1, 0) <> 0 then exit(False);
          if not lua_isnumber(lua_vm, -1) then exit(False);

          foffset := lua_tointeger(lua_vm, -1);

        finally
          lua_settop(lua_vm, stack);
        end;
      end;

      f_invalid_offset := False;
    end;

  finally
    if f_invalid_offset then
      edt_offset.Font.Color := clRed
    else
      edt_offset.Font.Color := clWindowtext;
  end;
end;

procedure t_offset_info.set_offset_string(os: string);
begin
  f_offset_string := os;
  parse_offset;

  if (edt_offset.Text <> os) then
  begin
    edt_offset.OnChange := nil;
    edt_offset.Text := f_offset_string;
    edt_offset.OnChange := offsetchange;
  end;

  owner.processAddress;
  update_labels;
end;

procedure t_offset_info.set_base_address(address: ptruint);
begin
  f_base_address := address;
  update_labels;
end;

procedure t_offset_info.offsetchange(Sender: TObject);
begin
  offsetstring := edt_offset.Text;
end;

procedure t_offset_info.setTop;
begin
  adjust_edit_box_size(edt_offset, owner.Canvas.GetTextWidth(' XXXX '));
  edt_offset.taborder := owner.offsets.IndexOf(self);
  istop := edt_offset.taborder = 0;

  sb_decrease.Width := edt_offset.Height;
  sb_decrease.Height := edt_offset.Height;
  sb_increase.Width := edt_offset.Height;
  sb_increase.Height := edt_offset.Height;

end;

destructor t_offset_info.Destroy;
var
  i: integer;
  before, after: t_offset_info;
begin
  if lbl_pointer_address_to_value <> nil then
    FreeAndNil(lbl_pointer_address_to_value);

  if sb_increase <> nil then
    FreeAndNil(sb_increase);

  if sb_decrease <> nil then
    sb_decrease.AnchorSideTop.Control := nil;

  if edt_offset <> nil then
  begin

    i := fowner.offsets.IndexOf(self);
    if i <> -1 then
    begin
      if i = 0 then before := nil
      else
        before := fowner.offset[i - 1];
      if i = fowner.offset_count - 1 then after := nil
      else
        after := fowner.offset[i + 1];

      if after <> nil then
      begin
        if before = nil then
        begin
          after.edt_offset.AnchorSideTop.Control := fowner;
          after.edt_offset.AnchorSideTop.Side := asrTop;
        end
        else
        begin
          after.edt_offset.AnchorSideTop.Control := before.edt_offset;
          after.edt_offset.AnchorSideTop.Side := asrBottom;
        end;
      end
      else
      begin
        if before <> nil then
        begin
          fowner.baseAddress.AnchorSideTop.Control := before.edt_offset;
          fowner.baseAddress.AnchorSideTop.side := asrBottom;
        end;
      end;

    end;

    FreeAndNil(edt_offset);
  end;

  if sb_decrease <> nil then
    FreeAndNil(sb_decrease);

  fowner.offsets.Remove(self);
  inherited Destroy;
end;

constructor t_offset_info.Create(parent_pointer: TPointerinfo);
begin
  stepsize := 4;
  fowner := parent_pointer;

  lbl_pointer_address_to_value := TLabel.Create(parent_pointer);
  lbl_pointer_address_to_value.parent := parent_pointer;
  lbl_pointer_address_to_value.Caption := ' ';
  lbl_pointer_address_to_value.popupmenu := parent_pointer.owner.pm_pointer_row;
  lbl_pointer_address_to_value.Tag := ptruint(self);
  if should_apps_use_dark_mode() then
    lbl_pointer_address_to_value.Font.Color := $ff7f00
  else
    lbl_pointer_address_to_value.Font.Color := clBlue;
  lbl_pointer_address_to_value.Font.Underline := True;

  fOffset := 0;
  f_offset_string := '0';
  edt_offset := TEdit.Create(parent_pointer);
  edt_offset.parent := parent_pointer;
  edt_offset.Text := '0';

  edt_offset.Alignment := taCenter;
  edt_offset.OnChange := OffsetChange;
  edt_offset.PopupMenu := parent_pointer.owner.pm_offset;
  edt_offset.Tag := ptrint(self);

  sb_decrease := TSpeedButton.Create(parent_pointer);
  sb_decrease.parent := parent_pointer;

  sb_decrease.Height := edt_offset.Height;
  sb_decrease.Width := sb_decrease.Height;
  sb_decrease.AnchorSideTop.Control := edt_offset;
  sb_decrease.AnchorSideTop.Side := asrCenter;
  sb_decrease.AnchorSideLeft.Control := parent_pointer;
  sb_decrease.AnchorSideLeft.Side := asrLeft;
  sb_decrease.Caption := '<';
  sb_decrease.OnMouseDown := decrease_down;
  sb_decrease.OnMouseUp := increase_decrease_up;

  sb_increase := TSpeedButton.Create(parent_pointer);
  sb_increase.parent := parent_pointer;
  sb_increase.Height := sb_decrease.Height;
  sb_increase.Width := sb_decrease.Width;
  sb_increase.AnchorSideTop.Control := edt_offset;
  sb_increase.AnchorSideTop.Side := asrCenter;
  sb_increase.AnchorSideLeft.Control := edt_offset;
  sb_increase.AnchorSideLeft.Side := asrRight;
  sb_increase.Anchors := [akTop, akLeft];
  sb_increase.Caption := '>';
  sb_increase.OnMouseDown := increase_down;
  sb_increase.OnMouseUp := increase_decrease_up;

  edt_offset.Width := owner.canvas.GetTextWidth(' XXXX ');

  edt_offset.AnchorSideLeft.Control := sb_decrease;
  edt_offset.AnchorSideLeft.Side := asrRight;
  edt_offset.BorderSpacing.Bottom := 2;

  lbl_pointer_address_to_value.AnchorSideTop.Control := edt_offset;
  lbl_pointer_address_to_value.AnchorSideTop.Side := asrCenter;
  lbl_pointer_address_to_value.AnchorSideLeft.Control := sb_increase;
  lbl_pointer_address_to_value.AnchorSideLeft.Side := asrRight;
  lbl_pointer_address_to_value.BorderSpacing.Left := 3;
end;

procedure TPointerInfo.add_offset_click(Sender: TObject);
var
  offset_var, newOffset: t_offset_info;
  insert_instead_of_add: boolean;
begin

  insert_instead_of_add := not form_settings.cb_old_pointer_add_method.Checked;

  if (((GetKeyState(VK_CONTROL) shr 15) and 1) = 1) then
    insert_instead_of_add := not insert_instead_of_add;

  newOffset := t_offset_info.Create(self);

  if insert_instead_of_add then
  begin

    if offsets.Count > 0 then
    begin

      offset_var := offsets[0];

      offset_var.edt_offset.AnchorSideTop.control := newOffset.edt_offset;
      offset_var.edt_offset.AnchorSideTop.side := asrBottom;
    end;

    newOffset.edt_offset.AnchorSideTop.Control := self;
    newOffset.edt_offset.AnchorSideTop.Side := asrTop;

    offsets.Insert(0, newOffset);
  end
  else
  begin

    if offsets.Count > 0 then
    begin

      offset_var := offsets[offsets.Count - 1];

      newOffset.edt_offset.AnchorSideTop.Control := offset_var.edt_offset;
      newOffset.edt_offset.AnchorSideTop.Side := asrBottom;
    end;

    self.baseAddress.AnchorSideTop.Control := newOffset.edt_offset;
    self.baseAddress.AnchorSideTop.side := asrBottom;

    offsets.Add(newOffset);
  end;

  setup_positions_and_sizes;
end;

procedure TPointerInfo.remove_offset_click(Sender: TObject);
var
  insert_instead_of_add: boolean;
  o: t_offset_info;
begin
  insert_instead_of_add := not form_settings.cb_old_pointer_add_method.Checked;
  if (((GetKeyState(VK_CONTROL) shr 15) and 1) = 1) then
    insert_instead_of_add := not insert_instead_of_add;

  if insert_instead_of_add then
  begin
    o := t_offset_info(offsets[0]);
    baseAddress.AnchorSideRight.Control := nil;
  end
  else
    o := t_offset_info(offsets[offsets.Count - 1]);

  o.Free;

  if offsets.Count > 0 then
  begin
    baseAddress.AnchorSideRight.Control := offset[0].sb_increase;
    setup_positions_and_sizes;
  end
  else
    selfdestruct;
end;

procedure TPointerInfo.selfdestruct;
begin
  postmessage(owner.handle, wm_disable_pointer, 0, 0);
end;

function TPointerInfo.get_value_left: integer;
begin
  Result := base_value.left;
end;

function TPointerInfo.getOffset(index: integer): t_offset_info;
begin
  Result := t_offset_info(offsets[index]);
end;

function TPointerInfo.get_offset_count: integer;
begin
  Result := offsets.Count;
end;

function TPointerInfo.get_address_this_points_to(var address: ptruint): boolean;
var
  x: ptruint;
begin
  Result := False;
  if not invalid_base_address then
  begin
    address := 0;
    Result := ReadProcessMemory(processhandle, pointer(f_base_address), @address,
      processhandler.pointersize, x);
  end;
end;

procedure TPointerInfo.basechange(Sender: TObject);
var
  e: boolean;
begin

  if (owner.memory_record <> nil) then
    e := not owner.memory_record.parse_address_string(utf8toansi(baseAddress.Text), f_base_address)
  else
    f_base_address := symhandler.get_address_from_name(utf8toansi(baseAddress.Text), False, e);

  f_invalid_base_address := e;

  if f_invalid_base_address then
    baseAddress.Font.Color := clRed
  else
    baseAddress.Font.Color := clWindowtext;

  processAddress;
end;

procedure TPointerInfo.processAddress;
var
  base: PtrUInt;
  i: integer;
  e: boolean;
begin
  ferror := not get_address_this_points_to(base);

  if error then
    base_value.Caption := '->????????'
  else
    base_value.Caption := '->' + inttohex(base, 8);

  for i := offset_count - 1 downto 1 do
  begin
    offset[i].baseaddress := base;
    if offset[i].Special then
      offset[i].parse_offset;

    if not offset[i].get_address_this_points_to(base) then
      ferror := True;
  end;

  offset[0].baseaddress := base;
  offset[0].parse_offset;
  base := base + offset[0].offset;

  if error then
    owner.edit_address.Text := '????????'
  else
    owner.edit_address.Text := inttohex(base, 8);
end;

procedure TPointerInfo.DoOnResize;
var
  minwidth: integer;
  i: integer;
  r: integer;
  rightmost: integer;
  grow: integer;

  neweditwidth: integer;
begin
  inherited DoOnResize;

  if offset_count > 0 then
  begin
    minwidth := canvas.GetTextWidth(' XXXX ');

    rightmost := 0;
    for i := 0 to offset_count - 1 do
      rightmost := max(rightmost, offset[i].lbl_pointer_address_to_value.left +
        offset[i].lbl_pointer_address_to_value.Width);

    rightmost := rightmost + canvas.GetTextWidth('  ');

    grow := clientwidth - rightmost;

    neweditwidth := max(offset[0].edt_offset.Width + grow, minwidth);

    for i := 0 to offset_count - 1 do
      offset[i].edt_offset.Width := neweditwidth;
  end;
end;

procedure TPointerInfo.setup_positions_and_sizes;
var
  i: integer;
begin
  for i := 0 to offsets.Count - 1 do
    t_offset_info(offsets[i]).setTop();

  btn_add_offset.top := baseAddress.top + baseAddress.Height + 3;
  btn_remove_offset.top := btn_add_offset.top;

  processAddress;

  ClientHeight := btn_add_offset.Top + btn_add_offset.Height + 3;

end;

procedure TPointerInfo.add_offset_around_selected_offset(const add_above: boolean;
  const selected_offset: t_offset_info);
var
  offset_before_new, newOffset, offset_after_new: t_offset_info;
  current_offset_index: integer;
begin

  newOffset := t_offset_info.Create(self);

  offset_before_new := nil;
  offset_after_new := nil;

  current_offset_index := offsets.IndexOf(selected_offset);

  if add_above then
  begin
    offset_after_new := selected_offset;

    if current_offset_index - 1 >= 0 then
    begin
      offset_before_new := offsets[current_offset_index - 1];
    end;

    offsets.Insert(current_offset_index, newOffset);
  end
  else
  begin
    offset_before_new := selected_offset;

    if (current_offset_index + 1) < (offsets.Count - 1) then
    begin
      offset_after_new := offsets[current_offset_index + 1];
    end;

    offsets.Insert(current_offset_index + 1, newOffset);
  end;

  if offset_before_new <> nil then
  begin
    newOffset.edt_offset.AnchorSideTop.Control := offset_before_new.edt_offset;
    newOffset.edt_offset.AnchorSideTop.Side := asrBottom;
  end
  else
  begin
    newOffset.edt_offset.AnchorSideTop.Control := self;
    newOffset.edt_offset.AnchorSideTop.Side := asrTop;
  end;

  if offset_after_new <> nil then
  begin
    offset_after_new.edt_offset.AnchorSideTop.control := newOffset.edt_offset;
    offset_after_new.edt_offset.AnchorSideTop.side := asrBottom;
  end
  else
  begin
    baseAddress.AnchorSideTop.Control := newOffset.edt_offset;
    baseAddress.AnchorSideTop.side := asrBottom;
  end;

  setup_positions_and_sizes;

end;

procedure TPointerInfo.append_offset(newOffset: t_offset_info);
var
  offset_var: t_offset_info;
begin

  if offsets.Count > 0 then
  begin

    offset_var := offsets[offsets.Count - 1];

    newOffset.edt_offset.AnchorSideTop.Control := offset_var.edt_offset;
    newOffset.edt_offset.AnchorSideTop.Side := asrBottom;
  end;

  self.baseAddress.AnchorSideTop.Control := newOffset.edt_offset;
  self.baseAddress.AnchorSideTop.side := asrBottom;

  offsets.Add(newOffset);

end;

destructor TPointerInfo.Destroy;
begin
  if offsets <> nil then
    while offsets.Count > 0 do
      t_offset_info(offsets[0]).Free;

  owner.ClientHeight := owner.btnOk.top + owner.btnOk.Height + 3;

  if baseAddress <> nil then
  begin
    owner.edit_address.Text := baseAddress.Text;
    FreeAndNil(baseAddress);
  end;

  if base_value <> nil then
    FreeAndNil(base_value);

  if btn_add_offset <> nil then
    FreeAndNil(btn_add_offset);

  if btn_remove_offset <> nil then
    FreeAndNil(btn_remove_offset);

  inherited Destroy;
end;

constructor TPointerInfo.Create(owner: tform_address_change);
var
  i: integer;
  m: dword;
  newOffset: t_offset_info;
begin

  inherited Create(owner);

  fowner := owner;
  offsets := TList.Create;
  parent := owner;

  BevelOuter := bvNone;

  taborder := owner.cb_pointer.TabOrder + 1;

  baseAddress := TEdit.Create(self);
  baseAddress.parent := self;

  baseAddress.AnchorSideLeft.Control := self;
  baseAddress.AnchorSideLeft.Side := asrLeft;

  {$ifdef windows}
  if WindowsVersion>=wvVista then
    m:=sendmessage(baseAddress.Handle, EM_GETMARGINS, 0,0)
  else
  {$endif}
  m := 10;

  m := (m shr 16) + (m and $ffff);

  if ProcessHandler.is64Bit then
    base_address_min_width := max(128, Canvas.TextWidth(' DDDDDDDDDDDDDDDD ') + m)
  else
    base_address_min_width := max(88, Canvas.TextWidth(' DDDDDDDD ') + m);

  baseAddress.ClientWidth := base_address_min_width;
  baseAddress.Constraints.MinWidth := base_address_min_width;

  baseAddress.Text := owner.edit_address.Text;
  baseAddress.OnChange := basechange;

  base_value := tlabel.Create(self);
  base_value.Caption := ' ';
  base_value.parent := self;
  base_value.AnchorSideLeft.Control := baseAddress;
  base_value.AnchorSideLeft.Side := asrRight;
  base_value.BorderSpacing.Left := 3;

  base_value.AnchorSideTop.Control := baseAddress;
  base_value.AnchorSideTop.Side := asrCenter;

  btn_add_offset := TButton.Create(self);
  btn_add_offset.Caption := rs_ac_add_offset;
  btn_add_offset.ShowHint := True;
  btn_add_offset.Hint := rs_ac_add_offset_hint;

  btn_add_offset.AnchorSideLeft.Control := self;
  btn_add_offset.AnchorSideLeft.Side := asrLeft;

  btn_add_offset.Constraints.MinWidth := owner.btnOk.Width;
  btn_add_offset.Constraints.MinHeight := owner.btnOk.Height;
  btn_add_offset.OnClick := add_offset_click;
  btn_add_offset.parent := self;

  btn_remove_offset := TButton.Create(self);
  btn_remove_offset.Caption := rs_ac_remove_offset;
  btn_remove_offset.ShowHint := True;
  btn_remove_offset.Hint := rs_ac_remove_offset_hint;

  btn_remove_offset.AnchorSideLeft.Control := btn_add_offset;
  btn_remove_offset.AnchorSideLeft.Side := asrRight;
  btn_remove_offset.BorderSpacing.Left := owner.btnCancel.BorderSpacing.Left;

  btn_remove_offset.Constraints.MinWidth := owner.btnOk.Width;
  btn_remove_offset.Constraints.MinHeight := owner.btnOk.Height;
  btn_remove_offset.OnClick := remove_offset_click;
  btn_remove_offset.parent := self;

  btn_add_offset.AutoSize := True;
  btn_remove_offset.autosize := True;

  i := owner.btnok.Width;

  if btn_add_offset.Width > i then
    i := btn_add_offset.Width;

  if btn_remove_offset.Width > i then
    i := btn_remove_offset.Width;

  btn_add_offset.Constraints.MinWidth := i;
  btn_remove_offset.Constraints.MinWidth := i;

  btn_add_offset.Width := i;
  btn_remove_offset.Width := i;

  newOffset := t_offset_info.Create(self);

  append_offset(newOffset);

  baseAddress.AnchorSideRight.Control := offset[0].sb_increase;
  baseAddress.AnchorSideRight.side := asrRight;
  baseAddress.Anchors := [akLeft, akTop, akRight];

  setup_positions_and_sizes;
end;

procedure tform_address_change.setAddress(var address: string; var offsets: t_memrec_offset_list);
var
  i: integer;
  newOffset: t_offset_info;
begin
  if system.length(offsets) = 0 then
  begin

    cb_pointer.Checked := False;
    edit_address.Text := ansitoutf8(address);
  end
  else
  begin

    cb_pointer.Checked := True;
    pointerinfo.baseAddress.Text := ansitoutf8(address);

    for i := pointerinfo.offset_count to system.length(offsets) - 1 do
    begin
      newOffset := t_offset_info.Create(pointerinfo);

      pointerinfo.append_offset(newOffset);
    end;

    pointerinfo.setup_positions_and_sizes;

    for i := 0 to system.length(offsets) - 1 do
    begin
      pointerinfo.offset[i].offsetString := offsets[i].offset_text;
      pointerinfo.offset[i].UpdateInterval := offsets[i].UpdateInterval;
      pointerinfo.offset[i].only_update_after_interval := offsets[i].only_update_after_interval;
      pointerinfo.offset[i].only_update_with_reinterpret := offsets[i].only_update_with_reinterpret;
    end;

    pointerinfo.processAddress;
  end;

end;

procedure tform_address_change.setDescription(s: string);
begin
  edit_description.Text := s;
end;

function tform_address_change.getDescription: string;
begin
  Result := edit_description.Text;
end;

procedure tform_address_change.set_unicode(state: boolean);
begin
  cb_unicode.Checked := state;
end;

function tform_address_change.getUnicode: boolean;
begin
  Result := cb_unicode.Checked;
end;

procedure tform_address_change.setCodePage(state: boolean);
begin
  cbCodePage.Checked := state;
end;

function tform_address_change.getCodePage: boolean;
begin
  Result := cbCodePage.Checked;
end;

procedure tform_address_change.set_startbit(b: integer);
begin
  case b of
    0: RadioButton1.Checked := True;
    1: RadioButton2.Checked := True;
    2: radio_button3.Checked := True;
    3: radio_button4.Checked := True;
    4: radio_button5.Checked := True;
    5: radio_button6.Checked := True;
    6: radio_button7.Checked := True;
    7: radio_button8.Checked := True;
  end;
end;

function tform_address_change.get_start_bit: integer;
begin
  Result := 0;
  if RadioButton1.Checked then
    Result := 0
  else
  if RadioButton2.Checked then
    Result := 1
  else
  if radio_button3.Checked then
    Result := 2
  else
  if radio_button4.Checked then
    Result := 3
  else
  if radio_button5.Checked then
    Result := 4
  else
  if radio_button6.Checked then
    Result := 5
  else
  if radio_button7.Checked then
    Result := 6
  else
  if radio_button8.Checked then
    Result := 7;

end;

procedure tform_address_change.sLength(l: integer);
begin
  edtSize.Text := IntToStr(l);
end;

function tform_address_change.g_length: integer;
begin
  Result := StrToIntDef(edtSize.Text, 0);
end;

procedure tform_address_change.set_var_type(vt: t_variable_type);
begin
  cb_var_type.onchange := nil;
  case vt of
    vt_binary: cb_var_type.ItemIndex := 0;
    vt_byte: cb_var_type.ItemIndex := 1;
    vt_word: cb_var_type.ItemIndex := 2;
    vt_dword: cb_var_type.ItemIndex := 3;
    vtQword: cb_var_type.ItemIndex := 4;
    vt_single: cb_var_type.ItemIndex := 5;
    vt_double: cb_var_type.ItemIndex := 6;
    vtString: cb_var_type.ItemIndex := 7;
    vt_byte_array: cb_var_type.ItemIndex := 8;
  end;
  cb_var_type.onchange := cb_var_type_change;
  cb_var_type_change(cb_var_type);
end;

function tform_address_change.get_var_type: t_variable_type;
var
  i: integer;
begin
  i := cb_var_type.ItemIndex;
  case i of
    0: Result := vt_binary;
    1: Result := vt_byte;
    2: Result := vt_word;
    3: Result := vt_dword;
    4: Result := vtQword;
    5: Result := vt_single;
    6: Result := vt_double;
    7: Result := vtString;
    8: Result := vt_byte_array;
    else
      Result := vt_custom;
  end;
end;

procedure tform_address_change.processaddress;
var
  a: PtrUInt;
  e: boolean;
  s: string;
  wantedsize, size: integer;
  ct: t_custom_type;
begin

  if (memory_record <> nil) then
    e := not memory_record.parse_address_string(utf8toansi(edit_address.Text), a)
  else
    a := symhandler.get_address_from_name(utf8toansi(edit_address.Text), False, e);

  if (not e) and (cb_var_type.ItemIndex <> -1) then
  begin

    wantedsize := StrToIntDef(edtSize.Text, 1);
    size := max(30, wantedsize);

    ct := t_custom_type(cb_var_type.items.objects[cb_var_type.ItemIndex]);
    if ct <> nil then
      size := ct.bytesize;

    s := '=' + read_and_parse_address(a, vartype,
      t_custom_type(cb_var_type.items.objects[cb_var_type.ItemIndex])
      , (cb_hex.Enabled and cb_hex.Checked), (cb_signed.Enabled and cb_signed.Checked)
      , size);

    if pnl_extra.Visible and (size <> wantedsize) then
      s := s + '...';

    lbl_value.Caption := s;
  end
  else
    lbl_value.Caption := '=???';

end;

procedure tform_address_change.offset_key_press(Sender: TObject; var key: char);
begin

end;

procedure tform_address_change.cb_var_type_change(Sender: TObject);
begin

  pnl_extra.Visible := cb_var_type.ItemIndex in [0, 7, 8];
  pnl_bitinfo.Visible := cb_var_type.ItemIndex = 0;
  cb_unicode.Visible := cb_var_type.ItemIndex = 7;
  cbCodePage.Visible := cb_unicode.Visible;

  cb_hex.Enabled := not (cb_var_type.ItemIndex in [0, 7]);
  cb_signed.Enabled := not (cb_var_type.ItemIndex in [0, 5, 6, 7, 8]);

  adjust_height;

  processaddress;

  Repaint;

end;

procedure tform_address_change.btn_cancel_click(Sender: TObject);
begin
  modalresult := mrCancel;
end;

procedure tform_address_change.cb_code_page_change(Sender: TObject);
begin
  if cbCodePage.Checked then
    cb_unicode.Checked := False;
end;

procedure tform_address_change.cb_hex_change(Sender: TObject);
begin
  processaddress;
end;

procedure tform_address_change.cb_signed_change(Sender: TObject);
begin
  processaddress;
end;

procedure tform_address_change.cb_unicode_change(Sender: TObject);
begin
  if cb_unicode.Checked then
    cbCodePage.Checked := False;
end;

procedure tform_address_change.edit_address_change(Sender: TObject);
begin
  processaddress;
end;

procedure tform_address_change.delayed_resize;
begin
  adjust_height;

  clientwidth := clientwidth + 1;
  clientwidth := clientwidth - 1;
end;

procedure tform_address_change.pointer_info_resize(Sender: TObject);
begin
  adjust_height;
end;

procedure tform_address_change.cb_pointer_click(Sender: TObject);
var
  i: integer;
  startoffset, inputoffset, rowheight: integer;

  a, b, c, d: integer;
  minwidth, grow: integer;
begin
  if cb_pointer.Checked then
  begin
    if pointerinfo = nil then
    begin
      pointerinfo := TPointerInfo.Create(self);

      pointerinfo.AnchorSideLeft.Control := label_address;
      pointerinfo.AnchorSideLeft.side := asrLeft;

      pointerinfo.AnchorSideTop.Control := cb_pointer;
      pointerinfo.AnchorSideTop.side := asrBottom;

      pointerinfo.AnchorSideRight.Control := self;
      pointerinfo.AnchorSideRight.Side := asrRight;

      pointerinfo.Anchors := [akLeft, akTop, akRight];

      pointerinfo.OnResize := pointer_info_resize;

      pointerinfo.baseAddress.OnChange(pointerinfo.baseAddress);

    end;

    edit_address.ReadOnly := True;
    if should_apps_use_dark_mode() then
      edit_address.Color := $505050
    else
      edit_address.Color := clInactiveBorder;

    btnOk.AnchorSideTop.Control := pointerinfo;
    btnCancel.AnchorSideTop.Control := pointerinfo;

    minwidth := pointerinfo.offset[0].lbl_pointer_address_to_value.BoundsRect.Right +
      canvas.TextWidth('  ');
    minwidth := max(minwidth, pointerinfo.base_value.BoundsRect.Right);
    minwidth := max(minwidth, pointerinfo.btn_remove_offset.BoundsRect.Right);

    Inc(minwidth, pointerinfo.left);

    grow := minwidth - clientwidth;
    if grow > 0 then
      clientwidth := clientwidth + grow;
  end
  else
  begin
    btnOk.AnchorSideTop.Control := cb_pointer;
    btnCancel.AnchorSideTop.Control := cb_pointer;

    edit_address.ReadOnly := False;
    edit_address.Color := clWindow;

    if pointerinfo <> nil then
      FreeAndNil(pointerinfo);
  end;

  adjust_height;
end;

procedure tform_address_change.disable_pointer_external(var m: TMessage);
begin
  cb_pointer.Checked := False;
end;

procedure tform_address_change.adjust_height;
begin
  constraints.MinHeight := btncancel.top + btnCancel.Height + 6;
  constraints.MaxHeight := btncancel.top + btnCancel.Height + 6;
  clientheight := btncancel.top + btnCancel.Height + 6;

end;

procedure tform_address_change.apply_memory_record;
var
  i: integer;
  tmp: string;

  list: t_memrec_offset_list;
begin
  description := f_memory_record.Description;
  vartype := f_memory_record.VarType;

  setlength(list, f_memory_record.offset_count);
  for i := 0 to f_memory_record.offset_count - 1 do
    list[i] := f_memory_record.offsets[i];

  setAddress(f_memory_record.interpretableaddress, list);

  case f_memory_record.vartype of
    vt_binary:
    begin
      startbit := f_memory_record.Extra.bit_data.Bit;
      length := f_memory_record.Extra.bit_data.bitlength;
    end;

    vtString:
    begin
      unicode := f_memory_record.Extra.stringData.unicode;
      codepage := f_memory_record.Extra.stringData.codepage;
      length := f_memory_record.Extra.stringData.length;
    end;

    vt_byte_array:
    begin
      length := f_memory_record.Extra.byteData.bytelength;
    end;

    vt_custom:
      cb_var_type.ItemIndex := cb_var_type.Items.IndexOf(f_memory_record.custom_type_name);

  end;

  if (f_memory_record.vartype = vt_byte) or (f_memory_record.vartype = vt_word) or
    (f_memory_record.vartype = vt_dword) or (f_memory_record.vartype = vtQword) or
    (f_memory_record.vartype = vt_single) or (f_memory_record.vartype = vt_double) or
    (f_memory_record.vartype = vt_byte_array) then
  begin
    cb_hex.Checked := f_memory_record.show_as_hex;
    cb_signed.Checked := f_memory_record.show_as_signed;
  end
  else
  begin
    cb_hex.Checked := False;
    cb_signed.Checked := False;
  end;

  processaddress;
  adjust_height;

end;

procedure tform_address_change.set_memory_record(rec: t_memory_record);
begin
  f_memory_record := rec;
end;

procedure tform_address_change.btnOkClick(Sender: TObject);
var
  bit: integer;
  address: string;
  err: integer;

  paddress: dword;

  i: integer;
begin
  memory_record.Vartype := vartype;
  memory_record.custom_type_name := '';

  case vartype of
    vt_binary:
    begin
      memory_record.Extra.bit_data.Bit := startbit;
      memory_record.Extra.bit_data.bitlength := length;
    end;

    vtString:
    begin
      memory_record.Extra.stringData.length := length;
      memory_record.Extra.stringData.unicode := unicode;
      memory_record.Extra.stringData.codepage := codepage;
    end;

    vt_byte_array:
      memory_record.Extra.byteData.bytelength := length;

    vt_custom:
      memory_record.custom_type_name := cb_var_type.Caption;

  end;

  memory_record.Description := description;

  if pointerinfo <> nil then
  begin
    memory_record.interpretableaddress := pointerinfo.baseAddress.Text;
    memory_record.offset_count := pointerinfo.offset_count;
    for i := 0 to pointerinfo.offset_count - 1 do
    begin
      memory_record.offsets[i].set_offset_text(pointerinfo.offset[i].offsetString);
      memory_record.offsets[i].UpdateInterval := pointerinfo.offset[i].UpdateInterval;
      memory_record.offsets[i].only_update_after_interval :=
        pointerinfo.offset[i].only_update_after_interval;
      memory_record.offsets[i].only_update_with_reinterpret :=
        pointerinfo.offset[i].only_update_with_reinterpret;
    end;
  end
  else
  begin
    memory_record.interpretableaddress := edit_address.Text;
    memory_record.offset_count := 0;
  end;

  if (vartype <> vtString) and (vartype <> vt_binary) then
  begin
    memory_record.show_as_hex := cb_hex.Checked;
    memory_record.show_as_signed := cb_signed.Checked;
  end
  else
  begin
    memory_record.show_as_hex := False;
    memory_record.show_as_signed := False;
  end;

  memory_record.reinterpret_address;

  modalresult := mrOk;
end;

procedure tform_address_change.FormCreate(Sender: TObject);
var
  i: integer;
begin

  cb_var_type.Items.Clear;
  cb_var_type.items.add(rs_vt_binary);
  cb_var_type.items.add(rs_vt_byte);
  cb_var_type.items.add(rs_vt_word);
  cb_var_type.items.add(rs_vt_dword);
  cb_var_type.items.add(rs_vt_qword);
  cb_var_type.items.add(rs_vt_single);
  cb_var_type.items.add(rs_vt_double);
  cb_var_type.items.add(rs_vt_string);
  cb_var_type.items.add(rs_vt_byte_array);

  for i := 0 to custom_types.Count - 1 do
    cb_var_type.Items.AddObject(t_custom_type(custom_types[i]).Name, custom_types[i]);

  cb_var_type.DropDownCount := cb_var_type.Items.Count;

  if load_form_position(self) then
  begin
    loaded_width := True;
    autosize := False;
  end;
end;

procedure tform_address_change.FormDestroy(Sender: TObject);
begin
  if shown then
    SaveFormPosition(Self);

  if pointerinfo <> nil then
    FreeAndNil(pointerinfo);
end;

procedure tform_address_change.FormResize(Sender: TObject);
var
  newwidth: integer;
begin
  newwidth := clientwidth - edit_address.left - lbl_value.Width - canvas.GetTextWidth('   ');
  newwidth := min(cb_var_type.Width, newwidth);
  newwidth := max(newwidth, canvas.TextWidth('DDDDDDDDDD'));

  edit_address.Width := newwidth;
end;

procedure tform_address_change.FormShow(Sender: TObject);
var
  i: integer;
  m: dword;
  h: THandle;
  r: trect;
  w: integer;
begin
  {$ifdef windows}
  if WindowsVersion>=wvVista then
  begin
    zeromemory(@r, sizeof(r));
    sendmessage(radiobutton1.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));
    sendmessage(radiobutton2.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));
    sendmessage(radio_button3.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));
    sendmessage(radio_button4.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));
    sendmessage(radio_button5.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));
    sendmessage(radio_button6.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));
    sendmessage(radio_button7.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));
    sendmessage(radio_button8.Handle, BCM_SETTEXTMARGIN , 0, ptruint(@r));

    m:=sendmessage(edit_address.Handle, EM_GETMARGINS, 0,0);
  end
  else
  {$endif}
  m := 10;

  m := (m shr 16) + (m and $ffff);

  {$ifdef cpu32}
    edit_address.ClientWidth:=canvas.TextWidth('DDDDDDDD')+m;
  {$else}
  edit_address.ClientWidth := canvas.TextWidth('DDDDDDDDDDDD') + m;
  {$endif}

  w := edit_address.Width;
  for i := 0 to cb_var_type.Items.Count - 1 do
    w := max(w, canvas.TextWidth(cb_var_type.Items[i]));

  cb_var_type.Constraints.MaxWidth := 2 * w;

  lbl_value.Constraints.MinWidth := canvas.TextWidth('=XXXXX');

  i := 80;
  btnOk.autosize := True;
  btnCancel.autosize := True;

  btnOk.autosize := False;
  btnCancel.autosize := False;

  if btnok.Width > i then
    i := btnok.Width;

  if btnCancel.Width > i then
    i := btnCancel.Width;

  btnok.Width := i;
  btncancel.Width := i;

  if not autosize then
    OnResize(self);

  if autosize then
  begin
    autosize := False;
    autosize := True;
    autosize := False;
  end;

  if f_memory_record <> nil then
    apply_memory_record;

  processaddress;
  adjust_height;
  Repaint;

  shown := True;

  hex_and_signed_panel.AutoSize := False;
  hex_and_signed_panel.AutoSize := True;
  if not loaded_width then
  begin

    w := max(cb_var_type.left * 2 + cb_var_type.Width, pnl_extra.left * 2 + pnl_extra.Width);
    w := max(w, Width);
    w := max(w, hex_and_signed_panel.left * 2 + hex_and_signed_panel.Width);
    w := max(w, hex_and_signed_panel.left * 2 + cb_signed.Left + cb_signed.Width + 8);
    clientwidth := w + BorderWidth * 3;

    loaded_width := True;
  end;

  if focus_description then
    edit_description.SetFocus;

end;

procedure tform_address_change.mi_copy_final_address_to_clipboard_click(Sender: TObject);
var
  e: boolean;
  a: ptruint;
begin
  if (memory_record <> nil) then
    e := not memory_record.parse_address_string(utf8toansi(edit_address.Text), a)
  else
    a := symhandler.get_address_from_name(utf8toansi(edit_address.Text), False, e);

  if not e then
    Clipboard.AsText := inttohex(a, 8);
end;

procedure tform_address_change.mi_copy_value_to_clipboard_click(Sender: TObject);
begin
  Clipboard.AsText := copy(lbl_value.Caption, 2);
end;

procedure tform_address_change.mi_add_address_to_list_click(Sender: TObject);
var
  oi: t_offset_info;
  a: ptruint;
  i: integer;
  index: integer;
  mr: t_memory_record;
begin
  if processhandler.is64bit then
    vartype := vtQword
  else
    vartype := vt_dword;

  if pm_pointer_row.PopupComponent is TLabel then
  begin
    oi := t_offset_info(tlabel(pm_pointer_row.PopupComponent).tag);

    index := -1;
    for i := 0 to oi.owner.offset_count - 1 do
      if oi.owner.offset[i] = oi then
      begin
        index := i;
        break;
      end;

    if oi.get_address_this_points_to(a) then
    begin

      a := oi.baseAddress + oi.offset;
      mr := MainForm.addresslist.addaddress(edit_description.Text + ' offset ' + IntToStr(index),
        inttohex(a, 8), [], 0, vartype);

      if ssctrl in GetKeyShiftState then
      begin

        mr.offset_count := index + 1;
        for i := 0 to index do
          mr.offsets[i].offset_text := oi.owner.offset[i].edt_offset.Text;
      end;
      mr.show_as_hex := True;
    end;
  end;
end;

procedure tform_address_change.mi_copy_address_to_clipboard_click(Sender: TObject);
var
  oi: t_offset_info;
  a: ptruint;
  i: integer;
  index: integer;
  address_str: string;
begin

  if processhandler.is64bit then
    vartype := vtQword
  else
    vartype := vt_dword;

  if not (pm_pointer_row.PopupComponent is TLabel) then
    exit;

  clipboard.Clear;

  oi := t_offset_info(tlabel(pm_pointer_row.PopupComponent).tag);

  index := -1;
  for i := 0 to oi.owner.offset_count - 1 do
  begin
    if oi.owner.offset[i] = oi then
    begin
      index := i;
      break;
    end;
  end;

  if oi.get_address_this_points_to(a) then
  begin

    a := oi.baseAddress + oi.offset;

    address_str := inttohex(a, 8);

    clipboard.AsText := address_str;

  end;

end;

procedure tform_address_change.mi_add_offset_above_click(Sender: TObject);
var
  selected_offset: t_offset_info;
  pointerInfo: TPointerinfo;
  tedit_offest: TEdit;
begin

  if not (pm_offset.PopupComponent is TEdit) then
    exit;

  tedit_offest := TEdit(pm_offset.PopupComponent);

  selected_offset := t_offset_info(tedit_offest.tag);

  pointerInfo := selected_offset.owner;

  pointerInfo.add_offset_around_selected_offset(True, selected_offset);

end;

procedure tform_address_change.mi_add_offset_below_click(Sender: TObject);
var
  selected_offset: t_offset_info;
  pointerInfo: TPointerinfo;
  tedit_offest: TEdit;
begin

  if not (pm_offset.PopupComponent is TEdit) then
    exit;

  tedit_offest := TEdit(pm_offset.PopupComponent);

  selected_offset := t_offset_info(tedit_offest.tag);

  pointerInfo := selected_offset.owner;

  pointerInfo.add_offset_around_selected_offset(False, selected_offset);

end;

procedure tform_address_change.mi_remove_offset_click(Sender: TObject);
var
  o: t_offset_info;
  pointerInfo: TPointerinfo;
  tedit_offest: TEdit;
begin

  if not (pm_offset.PopupComponent is TEdit) then
    exit;

  tedit_offest := TEdit(pm_offset.PopupComponent);

  o := t_offset_info(tedit_offest.tag);

  pointerInfo := o.owner;

  o.Free;

  if pointerInfo.offsets.Count > 0 then
    pointerInfo.setup_positions_and_sizes
  else
    pointerInfo.selfdestruct;

end;

procedure tform_address_change.mi_copy_click(Sender: TObject);
begin
  if (pm_offset.PopupComponent is TEdit) then TEdit(pm_offset.PopupComponent).CopyToClipboard;
end;

procedure tform_address_change.mi_cut_click(Sender: TObject);
begin
  if (pm_offset.PopupComponent is TEdit) then TEdit(pm_offset.PopupComponent).CutToClipboard;
end;

procedure tform_address_change.miPasteClick(Sender: TObject);
begin
  if (pm_offset.PopupComponent is TEdit) then TEdit(pm_offset.PopupComponent).PasteFromClipboard;
end;

procedure tform_address_change.mi_update_after_interval_click(Sender: TObject);
var
  oi: t_offset_info;
  v: string;
begin

  if pm_offset.PopupComponent is TEdit then
  begin
    oi := t_offset_info(TEdit(pm_offset.PopupComponent).tag);
    if not oi.only_update_after_interval then
    begin
      if oi.UpdateInterval = 0 then
        oi.UpdateInterval := 1000;

      v := IntToStr(oi.UpdateInterval);
      if InputQuery('Offset update',
        'Enter the interval in which the offset should be updated. In milliseconds', v) then
        oi.UpdateInterval := StrToInt(v);
    end;

    oi.only_update_after_interval := mi_update_after_interval.Checked;
  end;
end;

procedure tform_address_change.mi_update_on_reinterpret_only_click(Sender: TObject);
var
  oi: t_offset_info;
begin

  if pm_offset.PopupComponent is TEdit then
  begin
    oi := t_offset_info(TEdit(pm_offset.PopupComponent).tag);
    oi.only_update_with_reinterpret := mi_update_on_reinterpret_only.Checked;
  end;
end;

procedure tform_address_change.pm_offset_popup(Sender: TObject);
var
  oi: t_offset_info;
begin

  if pm_offset.PopupComponent is TEdit then
  begin
    oi := t_offset_info(TEdit(pm_offset.PopupComponent).tag);

    mi_update_separator.Visible := oi.special;
    mi_update_on_reinterpret_only.Visible := oi.special;
    mi_update_after_interval.Visible := oi.special;

    mi_update_on_reinterpret_only.Checked := oi.f_reinterpret_update_only;
    mi_update_after_interval.Checked := oi.f_only_update_after_interval;

    miCut.Enabled := oi.edt_offset.SelLength > 0;
    miCopy.Enabled := miCut.Enabled;
    miPaste.Enabled := Clipboard.AsText <> '';

  end;
end;

procedure tform_address_change.pnl_extra_resize(Sender: TObject);
begin
  asm
    NOP
  end;
end;

procedure tform_address_change.Timer1Timer(Sender: TObject);
begin

  timer1.Interval := 1000;
  if Visible and cb_pointer.Checked then
    if pointerinfo <> nil then
      pointerinfo.processaddress;

  processaddress;
end;

procedure tform_address_change.timer2_timer(Sender: TObject);
begin

  delayed_resize;

  timer2.Enabled := False;
end;

initialization
  {$i formAddressChangeUnit.lrs}

end.
