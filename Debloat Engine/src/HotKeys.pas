unit HotKeys;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLType, math, machotkeys,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, Buttons, registry, CEFuncProc, ExtCtrls, LResources,
  ComCtrls, Menus, hotkeyhandler, MemoryRecordUnit, commonTypeDefs, strutils,
  betterControls, LMessages;

type

  t_hot_key_form = class(TForm)
    btnApply: TButton;
    btn_create_hotkey: TButton;
    btn_edit_hotkey: TButton;
    btnCancel: TButton;
    btnOK: TButton;
    Button2: TButton;
    cb_activate_sound: TComboBox;
    cb_deactivate_sound: TComboBox;
    cb_freezedirection: TComboBox;
    cb_force_english_activate: TCheckBox;
    cb_force_english_deactivate: TCheckBox;
    cb_only_while_down: TCheckBox;
    edt_activate_text: TEdit;
    edt_deactivate_text: TEdit;
    edtDescription: TEdit;
    edt_freeze_value: TEdit;
    edt_hotkey: TEdit;
    sch_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    lbl_activate_sound: TLabel;
    lbl_deactivate_sound: TLabel;
    lbl_id: TLabel;
    ListView1: TListView;
    mi_add_sound: TMenuItem;
    miDelete: TMenuItem;
    od_wave: TOpenDialog;
    PageControl1: TPageControl;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    pm_hotkeylist: TPopupMenu;
    pm_add_sound: TPopupMenu;
    sb_play_activate: TSpeedButton;
    sb_play_deactivate: TSpeedButton;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    procedure btn_create_hotkey_click(Sender: TObject);
    procedure btn_edit_hotkey_click(Sender: TObject);
    procedure btnApplyClick(Sender: TObject);
    procedure btn_cancel_click(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure cb_activate_sound_change(Sender: TObject);
    procedure cb_deactivate_sound_change(Sender: TObject);
    procedure cb_force_english_activate_change(Sender: TObject);
    procedure cb_freezedirection_select(Sender: TObject);
    procedure cb_play_sound_change(Sender: TObject);
    procedure edt_hotkey_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure edt_hotkey_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure form_short_cut(var Msg: TLMKey; var Handled: boolean);
    procedure FormShow(Sender: TObject);
    procedure ListView1DblClick(Sender: TObject);
    procedure list_view1_item_checked(Sender: TObject; Item: TListItem);
    procedure ListView1SelectItem(Sender: TObject; Item: TListItem; Selected: boolean);
    procedure mi_add_sound_click(Sender: TObject);
    procedure mi_delete_click(Sender: TObject);
    procedure panel2_resize(Sender: TObject);
    procedure pm_hotkeylist_popup(Sender: TObject);
    procedure sb_play_activate_click(Sender: TObject);
    procedure sb_play_deactivate_click(Sender: TObject);
  private
    keys: t_key_combo;
    edit_hotkey: boolean;
    fmemrec: t_memory_record;
    procedure SpeakText(s: string; force_english: boolean = False);
    procedure set_memrec(x: t_memory_record);
    function hotkey_action_to_text(a: t_memrec_hotkey_action): string;
    function get_hotkey_action: t_memrec_hotkey_action;
    function get_btn_ok_custom_button: TCustomButton;
  public
  published
    property memrec: t_memory_record read fmemrec write set_memrec;
    property BitBtn1: TCustomButton read get_btn_ok_custom_button;
  end;

implementation

uses MainUnit, {$ifdef windows}trainergenerator,{$endif} luafile, LuaHandler, DPIHelper;

resourcestring
  rs_hotkey_id = 'Hotkey ID=%s';
  rs_toggle_script = 'Toggle script';
  rs_enable_script = 'Enable script';
  rs_disable_script = 'Disable script';
  rs_toggle_freeze = 'Toggle freeze';
  rs_toggle_freeze_and_allow_increase = 'Toggle freeze and allow increase';
  rs_toggle_freeze_and_allow_decrease = 'Toggle freeze and allow decrease';
  rs_freeze = 'Freeze';
  rs_un_freeze = 'Unfreeze';
  rs_set_value_to = 'Set value to:';
  rs_decrease_value_with = 'Decrease value with:';
  rs_increase_value_with = 'Increase value with:';
  rs_speak_text = 'Speak Text';

  rs_text_to_speech_hint = 'The text to speak'#13#10'{Description} = The description of the hotkey'#13#10'{MRDescription} = The description field of the memory record'#13#10'{MRValue} = The value of the memory record';
  rs_default_activated = '%s Activated';
  rs_default_deactivated = '%s Deactivated';
  rs_deactivate_on_release = 'Deactivate on release';
  rs_restore_to_original_on_release = 'Restore to original on release';

function t_hot_key_form.get_btn_ok_custom_button: TCustomButton;
begin
  Result := btnOK as TCustomButton;
end;

function t_hot_key_form.get_hotkey_action: t_memrec_hotkey_action;
begin
  Result := mrh_toggle_activation;
  if fmemrec.vartype = vt_auto_assembler then
  begin
    case cb_freezedirection.ItemIndex of
      0: Result := mrh_toggle_activation;
      1: Result := mrh_activate;
      2: Result := mrh_deactivate;
    end;
  end
  else
  begin
    case cb_freezedirection.ItemIndex of
      0: Result := mrh_toggle_activation;
      1: Result := mrh_toggle_activation_allow_increase;
      2: Result := mrh_toggle_activation_allow_decrease;
      3: Result := mrh_activate;
      4: Result := mrh_deactivate;
      5: Result := mrh_set_value;
      6: Result := mrh_decrease_value;
      7: Result := mrh_increase_value;
    end;
  end;

end;

function t_hot_key_form.hotkey_action_to_text(a: t_memrec_hotkey_action): string;
begin

  Result := '';
  if memrec.VarType = vt_auto_assembler then
  begin
    case a of
      mrh_toggle_activation: Result := cb_freezedirection.Items[0];
      mrh_activate: Result := cb_freezedirection.items[1];
      mrh_deactivate: Result := cb_freezedirection.items[2];
    end;
  end
  else
  begin
    case a of
      mrh_toggle_activation: Result := cb_freezedirection.Items[0];
      mrh_toggle_activation_allow_increase: Result := cb_freezedirection.Items[1];
      mrh_toggle_activation_allow_decrease: Result := cb_freezedirection.Items[2];
      mrh_activate: Result := cb_freezedirection.items[3];
      mrh_deactivate: Result := cb_freezedirection.items[4];
      mrh_set_value: Result := cb_freezedirection.Items[5];
      mrh_decrease_value: Result := cb_freezedirection.Items[6];
      mrh_increase_value: Result := cb_freezedirection.Items[7];
    end;

  end;
end;

procedure t_hot_key_form.set_memrec(x: t_memory_record);
var
  i: integer;
  li: TListItem;
  hk: t_memory_record_hotkey;
begin
  if x <> nil then
  begin
    if x.VarType = vt_auto_assembler then
    begin
      cb_freezedirection.Clear;
      cb_freezedirection.Items.add(rs_toggle_script);
      cb_freezedirection.items.add(rs_enable_script);
      cb_freezedirection.items.add(rs_disable_script);
      cb_freezedirection.ItemIndex := 0;
      edt_freeze_value.Enabled := False;
    end;

    listview1.Clear;
    fmemrec := x;

    Caption := Caption + ' : ' + memrec.Description;

    for i := 0 to memrec.hotkey_count - 1 do
    begin
      hk := memrec.Hotkey[i];

      begin
        li := listview1.Items.Add;

        li.Caption := convert_key_combo_to_string(hk.keys);
        li.SubItems.Add(hotkey_action_to_text(hk.action));
        li.SubItems.Add(hk.Value);
        li.SubItems.Add(hk.description);

        lbl_id.Caption := IntToStr(hk.id);

        li.Checked := hk.Active;

        li.Data := hk;
      end;
    end;

  end;

end;

procedure t_hot_key_form.btn_create_hotkey_click(Sender: TObject);
var
  li: TListitem;
  i: integer;
begin
  for i := 0 to length(keys) - 1 do
    keys[i] := 0;

  pagecontrol1.ActivePage := tabsheet2;
  li := listview1.items.add;
  li.Checked := True;
  li.SubItems.add('');
  li.SubItems.add('');
  li.SubItems.add('');
  li.Data := nil;
  li.selected := True;

  edt_hotkey.Text := '';
  cb_freezedirection.ItemIndex := 0;
  edt_freeze_value.Text := '';

  edit_hotkey := True;
  listview1.Enabled := False;

  if Visible then
    edt_hotkey.SetFocus;

  cb_freezedirection_select(cb_freezedirection);

  cb_activate_sound.ItemIndex := -1;
  cb_activate_sound_change(cb_activate_sound);
  cb_deactivate_sound.ItemIndex := -1;
  cb_deactivate_sound_change(cb_deactivate_sound);
end;

procedure t_hot_key_form.btn_edit_hotkey_click(Sender: TObject);
var
  s: TListitem;
  i: integer;
  hk: t_memory_record_hotkey;
begin
  s := listview1.selected;

  if s = nil then
  begin
    i := listview1.ItemIndex;
    if i = -1 then exit;

    s := listview1.items[i];
  end;

  if s = nil then exit;

  pagecontrol1.ActivePage := tabsheet2;
  listview1.Enabled := False;

  keys := t_memory_record_hotkey(listview1.selected.Data).keys;
  edt_hotkey.Text := convert_key_combo_to_string(keys);

  cb_freezedirection.ItemIndex := cb_freezedirection.Items.IndexOf(listview1.selected.SubItems[0]);
  edt_freeze_value.Text := listview1.selected.subitems[1];
  edtDescription.Text := listview1.selected.subitems[2];

  if Visible then
    edt_hotkey.SetFocus;

  edit_hotkey := True;

  hk := t_memory_record_hotkey(listview1.Selected.Data);

  if hk.activate_sound_flag = hks_play_sound then
    cb_activate_sound.ItemIndex := cb_activate_sound.Items.IndexOf(hk.activate_sound)
  else
  begin
    cb_activate_sound.ItemIndex := cb_activate_sound.items.Count - 1;
    cb_force_english_activate.Checked := hk.activate_sound_flag = hks_speak_text_english;
    edt_activate_text.Text := hk.activate_sound;
  end;

  if hk.deactivate_sound_flag = hks_play_sound then
    cb_deactivate_sound.ItemIndex := cb_deactivate_sound.Items.IndexOf(hk.deactivate_sound)
  else
  begin
    cb_deactivate_sound.ItemIndex := cb_activate_sound.items.Count - 1;
    cb_force_english_deactivate.Checked := hk.deactivate_sound_flag = hks_speak_text_english;
    edt_deactivate_text.Text := hk.deactivate_sound;
  end;

  cb_activate_sound_change(cb_activate_sound);
  cb_deactivate_sound_change(cb_deactivate_sound);

  cb_freezedirection.OnSelect(cb_freezedirection);

  cb_only_while_down.Checked := hk.only_while_down;
end;

procedure t_hot_key_form.btnApplyClick(Sender: TObject);
var
  hk: t_memory_record_hotkey;
begin
  if edit_hotkey and (listview1.Selected.Data <> nil) then
  begin
    hk := t_memory_record_hotkey(listview1.Selected.Data);
    hk.keys := keys;
    hk.action := get_hotkey_action;
    hk.Value := edt_freeze_value.Text;
    hk.fdescription := edtDescription.Text;
    hk.f_only_while_down := cb_only_while_down.Checked;
    hk.register_keys;
  end
  else
    hk := memrec.add_hotkey(keys, get_hotkey_action, edt_freeze_value.Text,
      edtDescription.Text, cb_only_while_down.Checked);

  if cb_activate_sound.ItemIndex = cb_activate_sound.items.Count - 1 then
  begin
    if cb_force_english_activate.Checked then
      hk.activate_sound_flag := hks_speak_text_english
    else
      hk.activate_sound_flag := hks_speak_text;

    hk.activate_sound := edt_activate_text.Text;
  end
  else
  begin
    hk.activate_sound_flag := hks_play_sound;
    hk.activate_sound := cb_activate_sound.Text;
  end;

  if cb_deactivate_sound.ItemIndex = cb_deactivate_sound.items.Count - 1 then
  begin
    if cb_force_english_deactivate.Checked then
      hk.deactivate_sound_flag := hks_speak_text_english
    else
      hk.deactivate_sound_flag := hks_speak_text;

    hk.deactivate_sound := edt_deactivate_text.Text;
  end
  else
  begin
    hk.deactivate_sound_flag := hks_play_sound;
    hk.deactivate_sound := cb_deactivate_sound.Text;
  end;

  listview1.selected.Caption := edt_hotkey.Text;
  listview1.Selected.SubItems[0] := cb_freezedirection.Text;
  listview1.selected.subitems[1] := edt_freeze_value.Text;
  listview1.selected.subitems[2] := edtDescription.Text;
  listview1.Selected.Data := hk;

  pagecontrol1.ActivePage := tabsheet1;
  listview1.Enabled := True;

  edit_hotkey := False;
end;

procedure t_hot_key_form.btn_cancel_click(Sender: TObject);
begin
  edit_hotkey := False;
  if (listview1.Selected <> nil) and (listview1.selected.Data = nil) then
    listview1.selected.Delete;

  pagecontrol1.ActivePage := tabsheet1;
  listview1.Enabled := True;
end;

procedure t_hot_key_form.btnOKClick(Sender: TObject);
begin
  if edit_hotkey then
    btnApply.click;

  Close;
end;

procedure t_hot_key_form.button2_click(Sender: TObject);
begin
  zeromemory(@keys, sizeof(t_key_combo));
  edt_hotkey.Text := convert_key_combo_to_string(keys);
  edt_hotkey.SetFocus;
end;

procedure t_hot_key_form.cb_activate_sound_change(Sender: TObject);
begin
  edt_activate_text.Visible := cb_activate_sound.ItemIndex = cb_activate_sound.Items.Count - 1;
  cb_force_english_activate.Visible := edt_activate_text.Visible;
end;

procedure t_hot_key_form.cb_deactivate_sound_change(Sender: TObject);
begin
  edt_deactivate_text.Visible := cb_deactivate_sound.ItemIndex = cb_deactivate_sound.Items.Count - 1;
  cb_force_english_deactivate.Visible := edt_deactivate_text.Visible;
end;

procedure t_hot_key_form.cb_force_english_activate_change(Sender: TObject);
begin

end;

procedure t_hot_key_form.cb_freezedirection_select(Sender: TObject);
var
  onpossible: boolean;
  offpossible: boolean;
begin
  edt_freeze_value.Enabled := (memrec.VarType <> vt_auto_assembler) and
    (cb_freezedirection.ItemIndex >= 5);

  if (memrec.VarType = vt_auto_assembler) then
  begin
    onpossible := cb_freezedirection.ItemIndex in [0, 1];
    offpossible := cb_freezedirection.ItemIndex in [0, 2];

    if onpossible then
    begin
      cb_only_while_down.Caption := rs_deactivate_on_release;
      cb_only_while_down.Visible := True;
    end
    else
      cb_only_while_down.Visible := False;
  end
  else
  begin
    onpossible := cb_freezedirection.ItemIndex in [0, 1, 2, 3, 5, 6, 7];
    offpossible := cb_freezedirection.ItemIndex in [0, 1, 2, 4];

    if cb_freezedirection.ItemIndex in [0, 1, 2, 3, 5] then
    begin
      case cb_freezedirection.ItemIndex of
        0, 1, 2, 3: cb_only_while_down.Caption := rs_deactivate_on_release;
        5: cb_only_while_down.Caption := rs_restore_to_original_on_release;
      end;
      cb_only_while_down.Visible := True;
    end
    else
      cb_only_while_down.Visible := False;
  end;

  lbl_activate_sound.Enabled := onpossible;
  cb_activate_sound.Enabled := onpossible;
  sb_play_activate.Enabled := onpossible;

  lbl_deactivate_sound.Enabled := offpossible;
  cb_deactivate_sound.Enabled := offpossible;
  sb_play_deactivate.Enabled := offpossible;

end;

procedure t_hot_key_form.cb_play_sound_change(Sender: TObject);
begin
  cb_freezedirection_select(cb_freezedirection);
end;

function isModifier(k: word): boolean;
begin
  Result := False;
  case k of
    vk_lwin, vk_rwin, vk_shift, vk_lshift,
    vk_rshift, VK_CAPITAL, VK_MENU, vk_LMENU,
    vk_RMENU, VK_CONTROL, VK_LCONTROL, VK_RCONTROL:
      Result := True;

  end;
end;

procedure t_hot_key_form.edt_hotkey_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  {$ifdef darwin}

  if not isModifier(key) then
  begin

    for i:=0 to 4 do
    begin
      if keys[i]=0 then break;

      if not isModifier(keys[i]) then
      begin
        key:=0;
        break;
      end;
    end;
  end;
  {$endif}

  if keys[4] = 0 then
  begin
    for i := 0 to 4 do
      if keys[i] = 0 then
      begin
        keys[i] := key;
        break;
      end else
      if keys[i] = key then break;
  end;

  edt_hotkey.Text := convert_key_combo_to_string(keys);

  key := 0;
end;

procedure t_hot_key_form.edt_hotkey_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  key: word;
begin
  key := 0;
  case button of
    mbMiddle: key := VK_MBUTTON;
    mbExtra1: key := VK_XBUTTON1;
    mbExtra2: key := VK_XBUTTON2;
  end;

  if key <> 0 then
    edt_hotkey_key_down(edt_hotkey, key, shift);
end;

procedure t_hot_key_form.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  fmemrec.endEdit;
  CloseAction := caFree;
end;

procedure t_hot_key_form.FormCreate(Sender: TObject);
var
  lbl_limite_hotkey_support: tlabel;
begin
  {$ifdef darwin}
  if not loadMacHotkeyFunctions then
  begin
    lbl_limite_hotkey_support:=tlabel.create(self);
    lbl_limite_hotkey_support.caption:='Limited hotkey support. No character keys supported';
    lbl_limite_hotkey_support.font.color:=clRed;
    lbl_limite_hotkey_support.align:=alBottom;
    lbl_limite_hotkey_support.parent:=self;
   end;
  {$endif}

  edt_activate_text.Hint := rs_text_to_speech_hint;
  edt_deactivate_text.Hint := edt_activate_text.Hint;

  edt_activate_text.Text := format(rs_default_activated, ['{MRDescription}']);
  edt_deactivate_text.Text := format(rs_default_deactivated, ['{MRDescription}']);

  edt_activate_text.ShowHint := True;
  edt_deactivate_text.ShowHint := True;

  pagecontrol1.ActivePage := tabsheet1;

  with cb_freezedirection.Items do
  begin
    Clear;
    add(rs_toggle_freeze);
    add(rs_toggle_freeze_and_allow_increase);
    add(rs_toggle_freeze_and_allow_decrease);
    add(rs_freeze);
    add(rs_un_freeze);
    add(rs_set_value_to);
    add(rs_decrease_value_with);
    add(rs_increase_value_with);
  end;

  cb_freezedirection.ItemIndex := 0;

  cb_activate_sound.Items.Clear;
  cb_deactivate_sound.Items.Clear;

  cb_activate_sound.Items.add('');
  cb_deactivate_sound.Items.add('');

  {$ifdef windows}
  fill_sound_list(cb_activate_sound.Items);
  fill_sound_list(cb_deactivate_sound.Items);

  cb_activate_sound.Items.Add(rs_speak_text);
  cb_deactivate_sound.Items.Add(rs_speak_text);
  {$else}
  cb_activate_sound.Enabled := False;
  cb_deactivate_sound.Enabled := False;
  sb_play_activate.Enabled := False;
  sb_play_deactivate.Enabled := False;
  {$endif}
end;

procedure t_hot_key_form.form_short_cut(var Msg: TLMKey; var Handled: boolean);
begin
  if (pagecontrol1.ActivePage <> tabsheet2) and (Msg.CharCode = VK_ESCAPE) then
  begin
    handled := True;
    Close;
  end;
end;

procedure t_hot_key_form.FormShow(Sender: TObject);
var
  i, maxwidth: integer;
  s: string;
  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
begin
  PageControl1.PageIndex := 1;

  cb_activate_sound.Top := edt_hotkey.Top;

  adjust_speed_button_size(sb_play_activate);
  adjust_speed_button_size(sb_play_deactivate);

  maxwidth := 0;
  for i := 0 to cb_freezedirection.Items.Count - 1 do
  begin
    s := cb_freezedirection.Items[i];
    maxwidth := max(maxwidth, Canvas.TextWidth(s));
  end;

  {$ifdef windows}
  cbi.cbSize:=sizeof(cbi);
  if GetComboBoxInfo(cb_freezedirection.Handle, @cbi) then
  begin
    i:=maxwidth-(cbi.rcItem.Right-cbi.rcItem.Left)+4;

    cb_freezedirection.width:=cb_freezedirection.width+i;
  end
  else
  {$endif}
  cb_freezedirection.Width := maxwidth + 16;

  maxwidth := 0;
  for i := 0 to cb_activate_sound.Items.Count - 1 do
  begin
    s := cb_activate_sound.Items[i];
    maxwidth := max(maxwidth, Canvas.TextWidth(s));
  end;

  maxwidth := max(maxwidth, canvas.TextWidth(edt_activate_text.Text));

  {$ifdef windows}
  cbi.cbSize:=sizeof(cbi);
  if GetComboBoxInfo(cb_activate_sound.Handle, @cbi) then
  begin
    i:=maxwidth-(cbi.rcItem.Right-cbi.rcItem.Left)+4;

    cb_activate_sound.width:=cb_activate_sound.width+i;
  end
  else
  {$endif}
  cb_activate_sound.Width := maxwidth + 16;

  if cb_freezedirection.Width > edt_hotkey.Width then
    edt_hotkey.Width := cb_freezedirection.Width;

  constraints.MinWidth := Width;
  Constraints.MinHeight := Height;

  cb_activate_sound_change(cb_activate_sound);
  cb_deactivate_sound_change(cb_deactivate_sound);

  PageControl1.PageIndex := 0;

  if edit_hotkey then
  begin
    PageControl1.PageIndex := 1;
    edt_hotkey.SetFocus;
  end;

end;

procedure t_hot_key_form.ListView1DblClick(Sender: TObject);
begin
  if btn_edit_hotkey.Enabled then
    btn_edit_hotkey.click;
end;

procedure t_hot_key_form.list_view1_item_checked(Sender: TObject; Item: TListItem);
var
  hk: t_memory_record_hotkey;
begin
  hk := t_memory_record_hotkey(item.Data);
  if hk <> nil then
    hk.active := item.Checked;
end;

procedure t_hot_key_form.ListView1SelectItem(Sender: TObject; Item: TListItem; Selected: boolean);
begin
  btn_edit_hotkey.Enabled := selected;

  if (listview1.selected <> nil) and (listview1.selected.Data <> nil) then
    lbl_id.Caption := Format(rs_hotkey_id,
      [IntToStr(t_memory_record_hotkey(listview1.selected.Data).id)])
  else
    lbl_id.Caption := '';
end;

procedure t_hot_key_form.mi_add_sound_click(Sender: TObject);
var
  i: integer;
  s: tmemorystream;
  lf: t_luafile;

  oldactivate, olddeactivate: string;
begin
  od_wave.InitialDir := get_c_edir;
  if od_wave.Execute then
  begin
    for i := 0 to od_wave.Files.Count - 1 do
    begin
      s := TMemorystream.Create;
      try
        s.LoadFromFile(od_wave.files[i]);
        lf := t_luafile.Create(extractfilename(od_wave.files[i]), s);

        MainForm.lua_files.Add(lf);
      finally
        s.Free;
      end;
    end;

    oldactivate := cb_activate_sound.Text;
    olddeactivate := cb_deactivate_sound.Text;

    {$ifdef windows}
    fill_sound_list(cb_activate_sound.Items);
    fill_sound_list(cb_deactivate_sound.Items);
    {$endif}

    cb_activate_sound.Items.Add(rs_speak_text);
    cb_deactivate_sound.Items.Add(rs_speak_text);

    cb_activate_sound.ItemIndex := cb_activate_sound.Items.IndexOf(oldactivate);
    cb_deactivate_sound.ItemIndex := cb_activate_sound.Items.IndexOf(olddeactivate);
  end;
end;

procedure t_hot_key_form.mi_delete_click(Sender: TObject);
var
  hk: t_memory_record_hotkey;
begin
  if listview1.Enabled and (listview1.Selected <> nil) then
  begin
    hk := t_memory_record_hotkey(listview1.selected.Data);
    hk.Free;

    listview1.selected.Delete;
  end;
end;

procedure t_hot_key_form.panel2_resize(Sender: TObject);
begin

end;

procedure t_hot_key_form.pm_hotkeylist_popup(Sender: TObject);
begin
  midelete.Visible := listview1.Enabled and (listview1.Selected <> nil);
end;

procedure t_hot_key_form.SpeakText(s: string; force_english: boolean = False);
begin
  s := StringReplace(s, '{MRDescription}', memrec.Description, [rfIgnoreCase, rfReplaceAll]);
  s := StringReplace(s, '{Description}', edtDescription.Text, [rfIgnoreCase, rfReplaceAll]);

  if force_english then
    lua_do_script('speakEnglish([[' + s + ']])')
  else
    lua_do_script('speak([[' + s + ']])');
end;

procedure t_hot_key_form.sb_play_activate_click(Sender: TObject);
begin
  if cb_activate_sound.ItemIndex = cb_activate_sound.Items.Count - 1 then
    SpeakText(edt_activate_text.Text, cb_force_english_activate.Checked)
  else
    lua_do_script('playSound(findTableFile([[' + cb_activate_sound.Text + ']]))');
end;

procedure t_hot_key_form.sb_play_deactivate_click(Sender: TObject);
begin
  if cb_deactivate_sound.ItemIndex = cb_deactivate_sound.Items.Count - 1 then
    SpeakText(edt_deactivate_text.Text, cb_force_english_deactivate.Checked)
  else
    lua_do_script('playSound(findTableFile([[' + cb_deactivate_sound.Text + ']]))');
end;

initialization
  {$i HotKeys.lrs}

end.
