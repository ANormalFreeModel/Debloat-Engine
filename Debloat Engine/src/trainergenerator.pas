unit trainergenerator;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics,
  Dialogs, ceguicomponents, lclintf, StdCtrls, EditBtn, ExtCtrls, ExtDlgs,
  ComCtrls, Buttons, Menus, ExtraTrainerComponents, CEFuncProc, HotkeyHandler,
  HotKeys, symbolhandler, luacaller, formdesignerunit, opensave, luafile,
  frmAdConfigUnit, cesupport, IconStuff, memoryrecordunit, frmSelectionlistunit,
  MainUnit2, lua, luahandler, commonTypeDefs, Math, CECustomButton, betterControls;

type
  t_trainer_form = class(tce_form)
  public
    default_trainer: boolean;
  end;

  tfrm_trainer_generator = class(TForm)
    btn_add_sounds: TButton;
    btnDelete: TButton;
    btn_add_hotkey: TButton;
    btn_design_form: TButton;
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    Button5: TButton;
    cb_activate_sound: TComboBox;
    cb_can_resize: TCheckBox;
    cb_config_d3d_hook: TButton;
    cb_deactivate_sound: TComboBox;
    cbOutput: TComboBox;
    cb_play_sound_on_action: TCheckBox;
    cb_play_xm: TCheckBox;
    cb_popup_on_keypress: TCheckBox;
    cb_protect: TCheckBox;
    cb_stop_playing: TCheckBox;
    cb_support_debloat_engine: TCheckBox;
    cb_use_d3d_hook: TCheckBox;
    combo_processlist: TComboBox;
    ct_save_dialog: TSaveDialog;
    edtCaption: TEdit;
    edt_freeze_interval: TEdit;
    edt_popup_hotkey: TEdit;
    fn_xm: TFileNameEdit;
    GroupBox2: TGroupBox;
    tg_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    lbl_activate_sound: TLabel;
    lbl_deactivate_sound: TLabel;
    lv_cheats: TListView;
    m_about: TMemo;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    mi_edit_hotkey: TMenuItem;
    od_wave: TOpenDialog;
    OpenDialog1: TOpenDialog;
    open_dialog2: TOpenDialog;
    open_picture_dialog1: TOpenPictureDialog;
    Panel1: TPanel;
    Panel10: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    Panel6: TPanel;
    Panel7: TPanel;
    Panel8: TPanel;
    Panel9: TPanel;
    PopupMenu1: TPopupMenu;
    cetrainer_save_dialog: TSaveDialog;
    exe_save_dialog: TSaveDialog;
    PopupMenu2: TPopupMenu;
    rb_stop_when_attached: TRadioButton;
    rb_stop_when_focus_lost: TRadioButton;
    sb_play_activate: TSpeedButton;
    sb_play_deactivate: TSpeedButton;
    sb_play_stop_xm: TSpeedButton;
    spb_down: TSpeedButton;
    spb_up: TSpeedButton;
    procedure btnDeleteClick(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure btn_add_sounds_click(Sender: TObject);
    procedure cb_play_sound_on_action_change(Sender: TObject);
    procedure cb_config_d3d_hook_click(Sender: TObject);
    procedure Button5Click(Sender: TObject);
    procedure btn_design_form_click(Sender: TObject);
    procedure btn_add_hotkey_click(Sender: TObject);
    procedure button8_click(Sender: TObject);
    procedure cb_can_resize_change(Sender: TObject);
    procedure cb_output_change(Sender: TObject);
    procedure cb_output_select(Sender: TObject);
    procedure cb_play_xm_change(Sender: TObject);
    procedure cb_stop_playing_change(Sender: TObject);
    procedure cb_support_debloat_engine_change(Sender: TObject);
    procedure cb_use_d3d_hook_change(Sender: TObject);
    procedure edt_caption_change(Sender: TObject);
    procedure edt_popup_hotkey_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure file_name_edit1_change(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_cheats_dbl_click(Sender: TObject);
    procedure lv_cheats_select_item(Sender: TObject; Item: TListItem; Selected: boolean);
    procedure MenuItem1Click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure mi_edit_hotkey_click(Sender: TObject);
    procedure panel2_resize(Sender: TObject);
    procedure radio_button2_change(Sender: TObject);
    procedure sb_play_activate_click(Sender: TObject);
    procedure sb_play_deactivate_click(Sender: TObject);
    procedure sb_play_stop_xm_click(Sender: TObject);
    procedure spb_down_click(Sender: TObject);
    procedure spb_up_click(Sender: TObject);
  private
    popupkeys: t_key_combo;
    restoretimer: ttimer;
    adconfig: tfrm_ad_config;

    playbitmap: TBitmap;
    stopbitmap: TBitmap;
    shown: boolean;

    procedure edit_hotkey(m: t_memory_record; hotkey: t_memory_record_hotkey);
    procedure add_hotkey(hk: t_memory_record_hotkey);
    procedure buildcheatlist;
    procedure fill_hotkey_list;
    procedure fill_sound;
    procedure generate_script;
    procedure generate_script2;
    procedure restore_support_ce(Sender: TObject);

    procedure refresh_hotkey_item(li: TListitem);
  public
    trainerform: t_trainer_form;
    extrapanel: tce_panel;

    aboutbutton: tce_custom_button;
    image: tce_image;
    closebutton: tce_custom_button;
    seperator: tce_splitter;

    hotkeylabel, descriptionlabel: tce_label;

    canceled: boolean;
  end;

procedure fill_sound_list(list: TStrings);

var
  frm_trainer_generator: tfrm_trainer_generator;

implementation

uses mainunit, frmD3DTrainerGeneratorOptionsunit, xmplayer_server,
  ProcessHandlerUnit, ProcessList, DPIHelper;

resourcestring
  rs_de_active = '(De)active';
  rs_un_freeze = '(Un)Freeze';
  rs_set = 'Set';
  rs_increase = 'Increase';
  rs_decrease = 'Decrease';
  rs_do_something_with = 'Do something with';
  rs_but_allow_increase = 'but allow increase';
  rs_but_allow_decrease = 'but allow decrease';
  rs_to = 'to';
  rs_by = 'by';
  rs_on_close_warning = 'This form had an onClose event. Good thing this was only a stub, else ' +
    strDebloatEngine + ' would have terminated';
  rs_already_a_trainer_form_defined =
    'There is already a trainer form defined. ' +
    'Continuing will erase the current trainerscript and cheats in the ' +
    'trainer and replace them with the current hotkeys defined in your ' +
    'current cheat table (Layout and images will remain unchanged). Continue ?';
  rs_no_cheat_panel = 'The current trainer form does not have a panel ' +
    'named ''CHEATPANEL'' so can not be reused by the automated trainer ' +
    'generator.%sDo you want to start from scratch? (If you want to create a '
    + 'trainer from your current script you can just save your table as .EXE '
    + 'instead of using the automated trainer generator)';
  rs_are_you_sure = 'Are you sure?';
  rs_invalid_trainer_script = 'The current lua script only has a half ' +
    'TRAINERGENERATORSTART/TRAINERGENERATORSTOP block. Please fix this ' +
    'first (Removing is the easiest option)';
  rs_tip_you_dont_have_to_use_the_trainer_generator_if_you_dont_want_to =
    'Tip: You don''t ' + 'have to use the trainer generator if you don''t want to. You can just '
    + 'save your table as .EXE or CETRAINER';
  rs_go_back_to_generated_designer = 'Go back to generated designer';
  rs_design_userinterface_manually = 'Design userinterface manually';
  rs_cheat_entries = 'Cheat Entries';
  rs_select_the_cheat_entry_you_want_to_set_the_hotkey_for =
    'Select the cheat entry you ' + 'want to set the hotkey for';
  rs_you_need_a_cheat_table_with_cheat_entries =
    'You need a cheat table with cheat ' + 'entries';
  rs_don_t_support_debloat_engine_or_yourself =
    'Don''t support ' + strDebloatEngine + ' (or ' + 'yourself)';
  rs_thank_you = 'Thank you! :)';
  rs_aaaaw = 'aaaaw :(';
  rs_autogenwarning_part1 = 'This is autogenerated code. Changing code in this block will';
  rs_auto_gen_warning_part2 = 'get erased and rewritten if you regenerate the trainer code';
  rs_please_select_type_ina_processname = 'Please select/type in a processname';
  rs_about = 'About';
  rs_hotkey = 'Hotkey';
  rs_effect = 'Effect';
  rs_close = 'Close';

procedure tfrm_trainer_generator.refresh_hotkey_item(li: TListitem);
var
  hk: t_memory_record_hotkey;
  mr: t_memory_record;
begin
  hk := t_memory_record_hotkey(li.Data);
  mr := hk.owner;
  li.Caption := convert_key_combo_to_string(hk.keys);
  li.SubItems.Clear;

  if hk.description = '' then
  begin

    case hk.action of
      mrh_toggle_activation: li.SubItems.Add(rs_de_active + ' ' + mr.description);
      mrh_toggle_activation_allow_increase: li.SubItems.Add(rs_un_freeze + ' ' +
          mr.description + ' ' + rs_but_allow_increase);
      mrh_toggle_activation_allow_decrease: li.SubItems.Add(rs_un_freeze + ' ' +
          mr.description + ' ' + rs_but_allow_decrease);
      mrh_set_value: li.SubItems.Add(rs_set + ' ' + mr.description + ' ' + rs_to + ' ' + hk.Value);
      mrh_increase_value: li.SubItems.Add(rs_increase + ' ' + mr.description + ' ' + rs_by +
          ' ' + hk.Value);
      mrh_decrease_value: li.SubItems.Add(rs_decrease + ' ' + mr.description + ' ' + rs_by +
          ' ' + hk.Value);
      else
        li.SubItems.Add(rs_do_something_with + ' ' + mr.description);
    end;
  end else
    li.SubItems.Add(hk.description);
end;

procedure tfrm_trainer_generator.add_hotkey(hk: t_memory_record_hotkey);
var
  li: TListitem;
  mr: t_memory_record;
begin
  li := lv_cheats.Items.Add;
  li.Data := hk;

  refresh_hotkey_item(li);
end;

procedure tfrm_trainer_generator.buildcheatlist;
var
  cheatpanel: TScrollBox;
  i: integer;
  currentcheat, lastcheat: TCheat;
  hk: t_memory_record_hotkey;
begin
  cheatpanel := TScrollBox(trainerform.FindComponent('CHEATPANEL'));

  if cheatpanel <> nil then
  begin

    i := 0;
    while i < cheatpanel.ControlCount do
    begin
      if cheatpanel.Controls[i].Tag <> 0 then
        cheatpanel.Controls[i].Free
      else
        Inc(i);
    end;

    currentCheat := nil;
    for i := 0 to lv_cheats.Items.Count - 1 do
    begin
      lastCheat := currentCheat;
      currentcheat := tcheat.Create(trainerform);
      currentcheat.parent := cheatpanel;
      currentcheat.Name := 'CHEAT' + IntToStr(i);
      currentcheat.cheat_nr := i;
      currentcheat.tag := i + 1;
      currentcheat.AutoSize := True;

      if lastcheat = nil then
      begin

        currentcheat.left := scalex(10, 96);
        currentcheat.top := scaley(40, 96);
      end
      else
      begin

        currentcheat.top := lastcheat.Top + lastcheat.Height + scaley(10, 96);
        currentcheat.left := lastcheat.left;
      end;

      currentcheat.hotkeyleft := hotkeylabel.left - currentcheat.left;
      currentcheat.descriptionleft := descriptionlabel.left - currentcheat.left;

      currentcheat.Width := cheatpanel.clientwidth - currentcheat.Left - scalex(2, 96);
      currentcheat.anchors := currentcheat.anchors + [akRight];

      currentcheat.Hotkey := lv_cheats.Items[i].Caption;
      currentcheat.Description := lv_cheats.Items[i].SubItems[0];

    end;

  end;
end;

procedure tfrm_trainer_generator.fill_hotkey_list;
var
  i, j: integer;
  mr: t_memory_record;
  h: t_memory_record_hotkey;
begin
  lv_cheats.Clear;

  for i := 0 to mainform.addresslist.Count - 1 do
  begin
    mr := mainform.addresslist.mem_rec_items[i];

    if mr.has_hotkeys then
    begin
      for j := 0 to mr.hotkey_count - 1 do
        add_hotkey(mr.Hotkey[j]);
    end;

  end;
end;

procedure tfrm_trainer_generator.FormCreate(Sender: TObject);
var
  i, j: integer;
  f: tce_form;

  temp: TObject;
  mr: t_memory_record;

  cheat_nr: integer;
  currentcheat: tcheat;
  lastcheat: tcheat;
  r: integer;

  reused_window: boolean;
  fname: string;

  hotkeynamename, memrecname: string;

  cheatpanel: TScrollBox;
begin

  GetProcessList(combo_processlist.Items, True);

  {$IFDEF WINDOWS}
  for i:=0 to combo_processlist.Items.Count-1 do
    if p_process_list_info(combo_processlist.Items.Objects[i]).processID=processid then
    begin

      combo_processlist.ItemIndex:=i;
      break;
    end;
  {$ENDIF}

  reused_window := False;
  for i := 0 to mainform.LuaForms.Count - 1 do
  begin
    temp := TObject(mainform.luaforms[i]);
    if (temp is t_trainer_form) then
    begin
      r := messagedlg(rs_already_a_trainer_form_defined, mtConfirmation, [mbOK, mbCancel], 0);

      if r = mrOk then
      begin
        trainerform := t_trainer_form(mainform.luaforms[i]);

        extrapanel := tce_panel(trainerform.FindComponent('EXTRAPANEL'));
        cheatpanel := TScrollBox(trainerform.FindComponent('CHEATPANEL'));
        aboutbutton := tce_custom_button(trainerform.FindComponent('ABOUTBUTTON'));
        image := tce_image(trainerform.FindComponent('IMAGE'));
        closebutton := tce_custom_button(trainerform.FindComponent('CLOSEBUTTON'));
        seperator := tce_splitter(trainerform.FindComponent('SEPERATOR'));

        hotkeylabel := tce_label(trainerform.FindComponent('HOTKEYLABEL'));
        descriptionlabel := tce_label(trainerform.FindComponent('DESCRIPTIONLABEL'));

        if seperator <> nil then
          seperator.Enabled := True;

        if cheatpanel = nil then
        begin
          if messagedlg(Format(rs_no_cheat_panel, [#13#10]), mtError, [mbYes, mbNo], 0) = mrYes then
            trainerform := nil;

        end;

        reused_window := True;
      end
      else
      begin
        canceled := True;
        exit;
      end;
      break;
    end;

  end;

  if trainerform = nil then
  begin

    trainerform := t_trainer_form.CreateNew(nil);
    trainerform.scaled := False;
    trainerform.AutoSize := False;
    trainerform.default_trainer := True;
    trainerform.DesignTimePPI := screen.PixelsPerInch;

    trainerform.Width := scalex(350, 96);
    trainerform.Height := scaley(240, 96);

    mainform.luaforms.add(trainerform);

    trainerform.Name := 'CETrainer';
    trainerform.Position := poScreenCenter;

    seperator := tce_splitter.Create(trainerform);
    seperator.Align := alLeft;
    seperator.Name := 'SEPERATOR';
    seperator.parent := trainerform;

    extrapanel := tce_panel.Create(trainerform);
    extrapanel.align := alleft;
    extrapanel.Width := 100;
    extrapanel.Name := 'EXTRAPANEL';
    extrapanel.Caption := '';
    extrapanel.bevelinner := bvLowered;
    extrapanel.bevelouter := bvLowered;
    extrapanel.parent := trainerform;

    cheatpanel := TScrollBox.Create(trainerform);
    cheatpanel.BorderStyle := bsNone;
    cheatpanel.Name := 'CHEATPANEL';
    cheatpanel.Caption := '';
    cheatpanel.parent := trainerform;
    cheatpanel.AnchorSideTop.Control := trainerform;
    cheatpanel.AnchorSideTop.side := asrTop;
    cheatpanel.AnchorSideLeft.Control := extrapanel;
    cheatpanel.AnchorSideLeft.side := asrRight;
    cheatpanel.AnchorSideRight.Control := trainerform;
    cheatpanel.AnchorSideRight.side := asrRight;

    aboutbutton := tce_custom_button.Create(trainerform);
    aboutbutton.autosize := True;
    aboutbutton.Name := 'ABOUTBUTTON';
    aboutbutton.Caption := rs_about;
    aboutbutton.align := albottom;
    aboutbutton.Parent := extrapanel;
    aboutbutton.rounding_x := ScaleX(10, 96);
    aboutbutton.rounding_y := ScaleX(10, 96);
    aboutbutton.DrawFocusRect := False;

    with t_lua_caller.Create do
    begin
      luaroutine := 'AboutClick';
      aboutbutton.onclick := notify_event;
    end;

    image := tce_image.Create(trainerform);
    image.Name := 'IMAGE';
    image.align := alclient;
    image.stretch := True;
    image.parent := extrapanel;

    hotkeylabel := tce_label.Create(trainerform);
    hotkeylabel.Name := 'HOTKEYLABEL';
    hotkeylabel.Caption := rs_hotkey;
    hotkeylabel.left := scalex(10, 96);
    hotkeylabel.top := scaley(10, 96);
    hotkeylabel.parent := cheatpanel;

    descriptionlabel := tce_label.Create(trainerform);
    descriptionlabel.Name := 'DESCRIPTIONLABEL';
    descriptionlabel.Caption := rs_effect;
    descriptionlabel.left := 100;
    descriptionlabel.top := hotkeylabel.top;
    descriptionlabel.parent := cheatpanel;

    closebutton := tce_custom_button.Create(trainerform);
    closebutton.Name := 'CLOSEBUTTON';
    closebutton.Caption := rs_close;

    closebutton.AnchorSideLeft.Control := cheatpanel;
    closebutton.AnchorSideLeft.Side := asrCenter;

    closebutton.AnchorSideBottom.Control := trainerform;
    closebutton.AnchorSideBottom.Side := asrBottom;
    closebutton.rounding_x := ScaleX(10, 96);
    closebutton.rounding_y := ScaleX(10, 96);
    closebutton.parent := trainerform;
    closebutton.autosize := True;
    closebutton.DrawFocusRect := False;
    closebutton.anchors := [akLeft, akBottom];

    cheatpanel.AnchorSideBottom.Control := closebutton;
    cheatpanel.AnchorSideBottom.side := asrTop;
    cheatpanel.anchors := [akTop, akLeft, akRight, akBottom];

    with t_lua_caller.Create do
    begin
      luaroutine := 'CloseClick';
      closebutton.onclick := notify_event;
      trainerform.OnClose := close_event;
    end;

    lua_do_script('function CloseClick(s) showMessage(''' + rs_on_close_warning +
''') return caHide end');
  end;

  fill_hotkey_list;
  buildcheatlist;
  fill_sound;

  playbitmap := TBitmap.Create;
  stopbitmap := TBitmap.Create;
  tg_image_list.GetBitmap(0, playbitmap);
  tg_image_list.GetBitmap(1, stopbitmap);

  sb_play_stop_xm.Glyph := playbitmap;
end;

procedure tfrm_trainer_generator.FormShow(Sender: TObject);
var
  br: trect;
begin
  if not shown then
  begin
    DPIHelper.adjust_speed_button_size(spb_up);
    DPIHelper.adjust_speed_button_size(spb_down);
    DPIHelper.adjust_speed_button_size(sb_play_activate);
    DPIHelper.adjust_speed_button_size(sb_play_deactivate);
    DPIHelper.adjust_speed_button_size(sb_play_stop_xm);
    DPIHelper.adjust_combobox_size(cbOutput, self.canvas);
    DPIHelper.adjust_combobox_size(cb_activate_sound, self.canvas);
    DPIHelper.adjust_combobox_size(cb_deactivate_sound, self.canvas);

    shown := True;
  end;

  if trainerform <> nil then
  begin
    trainerform.Show;
    if LCLIntf.GetWindowRect(frm_trainer_generator.handle, br) > 0 then
    begin
      trainerform.left := br.Right + 5;
      trainerform.top := br.top;
    end;
  end;

  Constraints.MinHeight := panel9.top + button5.top + button5.Height + label6.Height + 5;
end;

procedure tfrm_trainer_generator.lv_cheats_dbl_click(Sender: TObject);
begin
  mi_edit_hotkey.Click;
end;

procedure tfrm_trainer_generator.lv_cheats_select_item(Sender: TObject;
  Item: TListItem; Selected: boolean);
begin
  btnDelete.Enabled := selected;

  if selected then
  begin
    spb_down.Enabled := item.index < lv_cheats.items.Count - 1;
    spb_up.Enabled := item.index > 0;

  end
  else
  begin
    spb_up.Enabled := False;
    spb_down.Enabled := False;
  end;

end;

procedure tfrm_trainer_generator.MenuItem1Click(Sender: TObject);
begin
  buildcheatlist;
end;

procedure tfrm_trainer_generator.MenuItem2Click(Sender: TObject);
begin
  generate_script;
end;

procedure tfrm_trainer_generator.mi_edit_hotkey_click(Sender: TObject);
var
  mh: t_memory_record_hotkey;
  mr: t_memory_record;
begin
  if lv_cheats.selected <> nil then
  begin
    mh := t_memory_record_hotkey(lv_cheats.selected.Data);
    mr := mh.owner;
    edit_hotkey(mr, mh);

    refresh_hotkey_item(lv_cheats.selected);
  end;
end;

procedure tfrm_trainer_generator.panel2_resize(Sender: TObject);
begin
  lv_cheats.Column[1].Width := lv_cheats.clientwidth - lv_cheats.Column[0].Width - 3;
end;

procedure tfrm_trainer_generator.radio_button2_change(Sender: TObject);
begin

end;

procedure tfrm_trainer_generator.sb_play_activate_click(Sender: TObject);
begin
  lua_do_script('playSound(findTableFile([[' + cb_activate_sound.Text + ']]))');
end;

procedure tfrm_trainer_generator.sb_play_deactivate_click(Sender: TObject);
begin
  lua_do_script('playSound(findTableFile([[' + cb_deactivate_sound.Text + ']]))');
end;

procedure tfrm_trainer_generator.sb_play_stop_xm_click(Sender: TObject);
begin
  if sb_play_stop_xm.tag = 0 then
  begin
    xmplayer.play_xm(fn_xm.FileName);
    sb_play_stop_xm.glyph := stopbitmap;
    sb_play_stop_xm.tag := 1;
  end
  else
  begin
    xmplayer.stop;
    sb_play_stop_xm.glyph := playbitmap;
    sb_play_stop_xm.tag := 0;
  end;
end;

procedure tfrm_trainer_generator.spb_down_click(Sender: TObject);
var
  i: integer;

  temp_hotkey: string;
  tempdescription: string;
  tempdata: pointer;
begin
  if lv_cheats.ItemIndex <> -1 then
  begin
    if lv_cheats.ItemIndex < lv_cheats.items.Count - 1 then
    begin
      temp_hotkey := lv_cheats.items[lv_cheats.ItemIndex].Caption;
      tempdescription := lv_cheats.items[lv_cheats.ItemIndex].SubItems[0];
      tempdata := lv_cheats.items[lv_cheats.ItemIndex].Data;

      lv_cheats.items[lv_cheats.ItemIndex].Caption := lv_cheats.items[lv_cheats.ItemIndex + 1].Caption;
      lv_cheats.items[lv_cheats.ItemIndex].subitems[0] :=
        lv_cheats.items[lv_cheats.ItemIndex + 1].subitems[0];
      lv_cheats.items[lv_cheats.ItemIndex].Data := lv_cheats.items[lv_cheats.ItemIndex + 1].Data;

      lv_cheats.items[lv_cheats.ItemIndex + 1].Caption := temp_hotkey;
      lv_cheats.items[lv_cheats.ItemIndex + 1].subitems[0] := tempdescription;
      lv_cheats.items[lv_cheats.ItemIndex + 1].Data := tempdata;

      lv_cheats.ItemIndex := lv_cheats.ItemIndex + 1;

      buildcheatlist;
    end;

  end;
end;

procedure tfrm_trainer_generator.spb_up_click(Sender: TObject);
var
  i: integer;

  temp_hotkey: string;
  tempdescription: string;
  tempdata: pointer;
begin
  if lv_cheats.ItemIndex >= 1 then
  begin
    temp_hotkey := lv_cheats.items[lv_cheats.ItemIndex - 1].Caption;
    tempdescription := lv_cheats.items[lv_cheats.ItemIndex - 1].SubItems[0];
    tempdata := lv_cheats.items[lv_cheats.ItemIndex - 1].Data;

    lv_cheats.items[lv_cheats.ItemIndex - 1].Caption := lv_cheats.items[lv_cheats.ItemIndex].Caption;
    lv_cheats.items[lv_cheats.ItemIndex - 1].subitems[0] :=
      lv_cheats.items[lv_cheats.ItemIndex].subitems[0];
    lv_cheats.items[lv_cheats.ItemIndex - 1].Data := lv_cheats.items[lv_cheats.ItemIndex].Data;

    lv_cheats.items[lv_cheats.ItemIndex].Caption := temp_hotkey;
    lv_cheats.items[lv_cheats.ItemIndex].subitems[0] := tempdescription;
    lv_cheats.items[lv_cheats.ItemIndex].Data := tempdata;

    lv_cheats.ItemIndex := lv_cheats.ItemIndex - 1;

    buildcheatlist;
  end;
end;

procedure tfrm_trainer_generator.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  try
    xmplayer.stop;
  except

  end;

  if not cb_support_debloat_engine.Checked then
    cb_support_debloat_engine.Checked := True;

  clean_process_list(combo_processlist.items);

  closeaction := cafree;
  frm_trainer_generator := nil;

  if trainerform <> nil then
  begin
    if (btn_design_form.Tag = 1) and (form_designer <> nil) then
      form_designer.Close;

    trainerform.hide;
  end;
end;

procedure tfrm_trainer_generator.cb_config_d3d_hook_click(Sender: TObject);
begin
  frm_d3d_trainer_generator_options.Show;
end;

procedure tfrm_trainer_generator.Button3Click(Sender: TObject);
begin
  zeromemory(@popupkeys, sizeof(t_key_combo));
  edt_popup_hotkey.Text := convert_key_combo_to_string(popupkeys);
  edt_popup_hotkey.SetFocus;
end;

procedure fill_sound_list(list: TStrings);
var
  i: integer;
  riff: pchar;
begin
  getmem(riff, 5);
  for i := 0 to mainform.lua_files.Count - 1 do
  begin
    if mainform.lua_files[i].stream.size > 4 then
    begin
      CopyMemory(riff, mainform.lua_files[i].stream.Memory, 4);
      riff[4] := #0;
      if riff = 'RIFF' then
        list.add(mainform.lua_files[i].Name);
    end;
  end;

  FreeMemAndNil(riff);

  for i := 0 to mainform.InternalLuaFiles.Count - 1 do
  begin
    if list.IndexOf(mainform.InternalLuaFiles[i].Name) = -1 then
      list.add(mainform.InternalLuaFiles[i].Name);
  end;
end;

procedure tfrm_trainer_generator.fill_sound;
var
  i: integer;
  s: TStringList;

  riff: pchar;

  oldcb_activate_sound: string;
  oldcb_deactivate_sound: string;
begin

  s := TStringList.Create;

  fill_sound_list(s);

  oldcb_activate_sound := cb_activate_sound.Text;
  oldcb_deactivate_sound := cb_deactivate_sound.Text;

  cb_activate_sound.Items.Assign(s);
  cb_activate_sound.DropDownCount := max(16, s.Count);

  cb_deactivate_sound.Items.Assign(s);
  cb_deactivate_sound.DropDownCount := max(16, s.Count);

  cb_activate_sound.ItemIndex := cb_activate_sound.Items.IndexOf(oldcb_activate_sound);
  cb_deactivate_sound.ItemIndex := cb_deactivate_sound.Items.IndexOf(oldcb_deactivate_sound);

  s.Free;
end;

procedure tfrm_trainer_generator.btn_add_sounds_click(Sender: TObject);
var
  i: integer;
  s: tmemorystream;
  lf: t_luafile;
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

    fill_sound;
  end;
end;

procedure tfrm_trainer_generator.cb_play_sound_on_action_change(Sender: TObject);
begin
  lbl_activate_sound.Enabled := cb_play_sound_on_action.Checked;
  lbl_deactivate_sound.Enabled := cb_play_sound_on_action.Checked;
  cb_activate_sound.Enabled := cb_play_sound_on_action.Checked;
  cb_deactivate_sound.Enabled := cb_play_sound_on_action.Checked;
  sb_play_activate.Enabled := cb_play_sound_on_action.Checked;
  sb_play_deactivate.Enabled := cb_play_sound_on_action.Checked;

  btn_add_sounds.Enabled := cb_play_sound_on_action.Checked;
end;

procedure tfrm_trainer_generator.Button1Click(Sender: TObject);
var
  i: integer;

  nextpos: integer;
  maxheight: integer;
  p: TImage;

  z: Ticon;

  e: THandle;
  hr: THandle;

  r: pointer;
  aaa: TFPResourceHMODULE;
  wee: HGlobal;

  rs: TResourceStream;

  size: integer;

  modulehandle: THandle;

  m: tmemorystream;
begin

  trainerform.icon := pick_icon;

end;

procedure tfrm_trainer_generator.btnDeleteClick(Sender: TObject);
var
  hk: t_memory_record_hotkey;
begin
  if lv_cheats.Selected <> nil then
  begin
    if messagedlg(rs_are_you_sure, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      hk := t_memory_record_hotkey(lv_cheats.selected.Data);
      hk.Free;

      lv_cheats.Selected.Delete;

      buildcheatlist;
    end;
  end;
end;

procedure tfrm_trainer_generator.button2_click(Sender: TObject);
begin
  image := tce_image(trainerform.FindComponent('IMAGE'));
  if open_picture_dialog1.Execute then
    image.Picture.LoadFromFile(open_picture_dialog1.FileName);
end;

procedure tfrm_trainer_generator.generate_script2;
begin

end;

procedure tfrm_trainer_generator.generate_script;
var
  generated: TStringList;
  start, stop: integer;
  i: integer;
  l: TStrings;

  keyparams: string;

  f: TMemorystream;
  s: string;

  currentcheat: TCheat;
  currenthk: t_memory_record_hotkey;
  currentmr: t_memory_record;
  fname: string;

  memrecname, hotkeyname: string;
  screwit: TStringList;

  Checked, unchecked: tbitmap;
  CHECKBOXIMAGE_UNCHECKED: integer;
  CHECKBOXIMAGE_CHECKED: integer;
  d3dfontlabel: tce_label;

  cheatpanel: tce_panel;
begin

  trainerform.active := False;
  trainerform.save_current_stateas_design;

  if combo_processlist.Text <> '' then
    combo_processlist.Text
  else
    raise Exception.Create(rs_please_select_type_ina_processname);

  l := mainform.frmLuaTableScript.assemblescreen.Lines;
  start := l.IndexOf('--TRAINERGENERATORSTART--');
  stop := l.IndexOf('--TRAINERGENERATORSTOP--');

  if ((start = -1) or (stop = -1)) and (start <> stop) then
    raise Exception.Create(rs_invalid_trainer_script);

  if start <> -1 then
    for i := start to stop do
      l.Delete(start);

  l.add('--TRAINERGENERATORSTART--');
  l.add('--' + rs_autogenwarning_part1);
  l.add('--' + rs_auto_gen_warning_part2);
  l.add('');
  l.add('--Uncomment the following line if this is a Cheat Table format trainer and you don''t want CE to show (Tip, save as .CETRAINER alternatively)');
  l.add('--hideAllCEWindows()');
  l.add('');
  l.add('RequiredCEVersion=' + floattostr(ce_version));
  l.add('if (getCEVersion==nil) or (getCEVersion()<RequiredCEVersion) then');
  l.add('  messageDialog(''Please install ' + strDebloatEngine +
    ' ''..RequiredCEVersion, mtError, mbOK)');
  l.add('  closeCE()');
  l.add('end');

  try

    if cb_use_d3d_hook.Checked then
      l.add('d3dcheats={}  --table containing the information to build the cheat lines for d3d');

    cheatpanel := tce_panel(trainerform.FindComponent('CHEATPANEL'));
    if cheatpanel <> nil then
    begin

      l.add('addresslist=getAddressList()');

      for i := 0 to mainform.addresslist.Count - 1 do
        if mainform.addresslist.mem_rec_items[i].has_hotkeys then
          l.add('memrec' + IntToStr(mainform.addresslist.mem_rec_items[i].id) +
            '=addresslist.getMemoryRecordByID(' + IntToStr(mainform.addresslist.mem_rec_items[i].id) + ')');

      l.add('');

      for i := 0 to lv_cheats.Items.Count - 1 do
      begin
        currenthk := t_memory_record_hotkey(lv_cheats.Items[i].Data);
        currentmr := currenthk.owner;

        memrecname := 'memrec' + IntToStr(currentmr.id);
        hotkeyname := memrecname + '_hotkey' + IntToStr(currenthk.id);
        l.add(hotkeyname + '=' + memrecname + '.getHotkeyByID(' + IntToStr(currenthk.id) + ')');
      end;
      l.add('');

      for i := 0 to cheatpanel.ControlCount - 1 do
      begin

        if cheatpanel.Controls[i] is TCheat then
        begin
          currentcheat := TCheat(cheatpanel.Controls[i]);

          currenthk := t_memory_record_hotkey(lv_cheats.Items[currentcheat.cheat_nr].Data);
          currentmr := currenthk.owner;

          if cb_use_d3d_hook.Checked then
          begin
            l.add('d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) + ']={}');
            l.add('d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) + '].description=[[' +
              currentcheat.Description + ']]');
            l.add('d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) + '].hotkeys=[[' +
              currentcheat.Hotkey + ']]');
            l.add('d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) + '].top=' +
              IntToStr(currentcheat.Top));
            l.add('d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) + '].left=' +
              IntToStr(currentcheat.Left));
            l.add('d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) + '].memrecid=' +
              IntToStr(currentmr.id));
            l.add('d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) + '].hotkeyid=' +
              IntToStr(currenthk.id));

          end;

          memrecname := 'memrec' + IntToStr(currentmr.id);

          hotkeyname := memrecname + '_hotkey' + IntToStr(currenthk.id);

          case currenthk.action of
            mrh_toggle_activation,
            mrh_toggle_activation_allow_increase,
            mrh_toggle_activation_allow_decrease:
            begin

              fname := 'onPostHotkey' + IntToStr(currentcheat.cheat_nr);
              l.Add('function ' + fname + '(Hotkey)');
              l.add('  --Executed after the "toggle*" cheat got executed');
              l.add('  local memrec=Hotkey.Owner');
              l.add('  local isActive=memrec.Active --get the state after the hotkey got triggered');
              l.add('  ' + trainerform.Name + '.' + currentcheat.Name +
                '.setActive(isActive) --gui update, nothing else');
              l.add('  if gPlaySoundOnAction then');
              l.add('    if isActive then');
              l.add('      playSound(gActivateSound)');
              l.add('    else');
              l.add('      playSound(gDeactivateSound)');
              l.add('    end');
              l.add('  end');
              if cb_use_d3d_hook.Checked and (frm_d3d_trainer_generator_options <> nil) and
                (frm_d3d_trainer_generator_options.cb_has_checkbox.Checked) then
              begin
                l.add('  ');
                l.add('  local newcbtexture=nil');
                l.add('  if isActive then');
                l.add('    newcbtexture=CheckedTexture');
                l.add('  else');
                l.add('    newcbtexture=UncheckedTexture');
                l.add('  end');
                l.add('  d3dcheats[' + IntToStr(currentcheat.cheat_nr + 1) +
                  '].CheckboxSprite.Texture=newcbtexture');
              end;
              l.add('end');
              l.add('');

              l.add(hotkeyname + '.onPostHotkey=' + fname);
              l.add('');
            end;

            else
            begin

              fname := 'onHotkey' + IntToStr(currentcheat.cheat_nr);

              l.Add('function ' + fname + '(Hotkey)');
              l.add('  --Executed before the hotkey is handled');
              if currentcheat.HasEditBox then
              begin
                l.add('  local memrec=Hotkey.Owner');
                l.add('  memrec.Value=' + trainerform.Name + '.' + currentcheat.Name +
                  '.Editvalue --this will also update the ''frozen'' value');
              end;
              l.add('  ' + trainerform.Name + '.' + currentcheat.Name + '.setActive(true, 1500)');
              l.add('  if gPlaySoundOnAction then');

              if currenthk.action = mrh_deactivate then
                l.add('    playSound(gDeactivateSound)')
              else
                l.add('    playSound(gActivateSound)');

              l.add('  end');
              l.add('end');
              l.add('');
              l.add(hotkeyname + '.onHotkey=' + fname);

            end;

          end;
        end;
      end;
    end
    else
      ShowMessage(rs_tip_you_dont_have_to_use_the_trainer_generator_if_you_dont_want_to);

    seperator := tce_splitter(trainerform.FindComponent('SEPERATOR'));
    if seperator <> nil then
      l.Add(trainerform.Name + '.SEPERATOR.Visible=false');

    l.add('');
    l.add('getAutoAttachList().add("' + combo_processlist.Text + '")');

    if (cb_popup_on_keypress.Checked) and (edt_popup_hotkey.Text <> '') then
    begin
      l.add('function popupTrainerHotkeyFunction()');
      l.add('  ' + trainerform.Name + '.show()');
      l.add('end');

      keyparams := '';
      for i := 0 to length(popupkeys) - 1 do
      begin
        if popupkeys[i] = 0 then break;
        keyparams := keyparams + IntToStr(popupkeys[i]) + ',';
      end;

      if keyparams <> '' then
        keyparams := copy(keyparams, 1, length(keyparams) - 1);

      l.add('createHotkey(popupTrainerHotkeyFunction, ' + keyparams + ')');
      l.add('getFreezeTimer().Interval=' + edt_freeze_interval.Text);
    end;

    if cb_play_sound_on_action.Checked then
    begin
      l.add('gPlaySoundOnAction=true');
      l.add('gActivateSound=findTableFile([[' + cb_activate_sound.Text + ']])');
      l.add('gDeactivateSound=findTableFile([[' + cb_deactivate_sound.Text + ']])');
    end
    else
      l.add('gPlaySoundOnAction=false');

    l.add(trainerform.Name +
      '.fixDPI() --remove this if you have already taken care of DPI issues yourself');
    l.add(trainerform.Name + '.show()');

    if m_about.Lines.Count > 0 then
    begin
      l.add('function AboutClick()');
      l.add('  showMessage(gAboutText)');
      l.add('end');

      s := '';

      screwit := TStringList.Create;

      screwit.AddStrings(m_about.Lines);
      if screwit.Count > 0 then
      begin
        screwit[0] := 'gAboutText=[[' + screwit[0];
        screwit[screwit.Count - 1] := screwit[screwit.Count - 1] + ']]';
        l.AddStrings(screwit);
      end
      else
        l.add('gAboutText=""');

      screwit.Free;

      l.add('');
    end;

    l.add('function CloseClick()');
    l.add('  --called by the close button onClick event, and when closing the form');
    l.add('  closeCE()');
    l.add('  return caFree --onClick doesn''t care, but onClose would like a result');
    l.add('end');

    l.add('');

    if cb_play_xm.Checked then
    begin
      f := TMemoryStream.Create;
      f.LoadFromFile(fn_xm.FileName);

      for i := 0 to mainform.lua_files.Count - 1 do
        if mainform.lua_files[i].Name = 'TRAINERXM' then
        begin
          mainform.lua_files[i].Free;
          mainform.lua_files.Delete(i);
          break;
        end;

      mainform.lua_files.add(t_luafile.Create('TRAINERXM', f));
      f.Free;

      l.add('');
      l.add('XMFILE=findTableFile(''TRAINERXM'')');
      l.add('xmplayer.playXM(XMFILE)');
      l.add('');

      if rb_stop_when_attached.Checked then
      begin

        l.add('function onOpenProcess_xmplayer(processid)');
        l.add('  xmplayer.stop()');
        l.add('  if xmplayer_originalOnOpenProcess~=nil then');
        l.add('    xmplayer_originalOnOpenProcess(processid)');
        l.add('  end');
        l.add('end');

        l.add('xmplayer_originalOnOpenProcess=onOpenProcess');
        l.add('onOpenProcess=onOpenProcess_xmplayer');
      end
      else
      begin
        l.add('function focusCheck(sender)');
        l.add('  if (' + trainerform.Name + '.isForegroundWindow(' + trainerform.Name + ')) then');
        l.add('    if (xmplayer.isPlaying()==false) then');
        l.add('      xmplayer.resume()');
        l.add('    end');
        l.add('  else');
        l.add('    if (xmplayer.isPlaying()) then');
        l.add('      xmplayer.pause()');
        l.add('    end');
        l.add('  end');
        l.add('end');

        l.add('');
        l.add('focusTimer=createTimer(nil)');
        l.add('focusTimer.onTimer=focusCheck');
        l.add('focusTimer.Interval=250');
        l.add('focusTimer.Enabled=true');
        l.add('');
      end;

    end;

    if not cb_support_debloat_engine.Checked then
    begin
      if adconfig <> nil then
      begin

        l.add('supportDebloatEngine(' + trainerform.Name + ', ' + BoolToStr(
          adconfig.cb_can_close.Checked, 'true', 'false') + ', ' + adconfig.edtWidth.Text +
          ', ' + adconfig.edtHeight.Text + ', ' + IntToStr(adconfig.adposition) + ', ' + QuotedStr(
          adconfig.own_url) + ', ' + QuotedStr(adconfig.extraparam) + ', ' + IntToStr(adconfig.percentage) + ')');
        l.add('--Thank you from Dark Byte--');
      end;
    end;

    if cb_use_d3d_hook.Checked then
    begin

      l.add('');
      l.add('--    Direct 3D Hook Function   --');
      l.add('');

      if frm_d3d_trainer_generator_options <> nil then
      begin

        d3dfontlabel := tce_label(trainerform.FindComponent('D3DFONTLABEL'));
        if d3dfontlabel = nil then
        begin
          d3dfontlabel := tce_label.Create(trainerform);
          d3dfontlabel.parent := trainerform;
          d3dfontlabel.Name := 'D3DFONTLABEL';
        end;

        d3dfontlabel.Font.Assign(frm_d3d_trainer_generator_options.lbl_text_color.Font);
        d3dfontlabel.Visible := False;

        trainerform.save_current_stateas_design;

        l.add('D3DHook={} --config options');
        l.add('D3DHook.oldOnOpenProcess=onOpenProcess  --easy and compatible way for different scripts to make use of onOpenProcess');
        l.add('D3DHook.transparency=' + IntToStr(
          frm_d3d_trainer_generator_options.track_bar1.Position));
        l.add('D3DHook.textFont=' + trainerform.Name + '.D3DFONTLABEL.font');

        l.add('D3DHook.showHotkeys=' + BoolToStr(
          frm_d3d_trainer_generator_options.cb_show_hotkeys.Checked, 'true', 'false'));
        l.add('D3DHook.hasCheckbox=' + BoolToStr(
          frm_d3d_trainer_generator_options.cb_has_checkbox.Checked, 'true', 'false'));
        l.add('D3DHook.stretch=' + BoolToStr(frm_d3d_trainer_generator_options.cb_stretch.Checked,
          'true', ' false'));
        l.add('D3DHook.distanceBetweenLines=' +
          frm_d3d_trainer_generator_options.edt_distance_between_lines.Text);
        l.add('D3DHook.distanceFromTop=' +
          frm_d3d_trainer_generator_options.edt_distance_from_top.Text);
        l.add('D3DHook.distanceFromBorder=' +
          frm_d3d_trainer_generator_options.edt_distance_from_border.Text);

        if frm_d3d_trainer_generator_options.rb_top_left.Checked then
          l.add('D3DHook.position=1')
        else
        if frm_d3d_trainer_generator_options.rb_top_right.Checked then
          l.add('D3DHook.position=2')
        else
        if frm_d3d_trainer_generator_options.rb_bottom_left.Checked then
          l.add('D3DHook.position=3')
        else
        if frm_d3d_trainer_generator_options.rb_bottom_right.Checked then
          l.add('D3DHook.position=4')
        else
        if frm_d3d_trainer_generator_options.rb_top_right.Checked then
          l.add('D3DHook.position=5');

        l.add('');
        l.add('function D3DHook.UpdatePosition()');
        l.add('  if D3DHook.position==2 then --Top Right');
        l.add('    SetD3DMenuPosition(h.Width-BackgroundSprite.Width, 0)');
        l.add('  elseif D3DHook.position==3 then --Bottom Left');
        l.add('    SetD3DMenuPosition(0, h.Height-BackgroundSprite.Height)');
        l.add('  elseif D3DHook.position==4 then --Bottom Right');
        l.add('    SetD3DMenuPosition(h.Width-BackgroundSprite.Width, h.Height-BackgroundSprite.Height)');
        l.add('  elseif D3DHook.position==5 then --Center');
        l.add('    SetD3DMenuPosition((h.Width / 2)-(BackgroundSprite.Width / 2), (h.Height / 2)-(BackgroundSprite.Height/2))');
        l.add('  end');
        l.add('end');
        l.add('');
        l.add('function onOpenProcess()');
        l.add('  if (D3DHook.oldOnOpenProcess~=nil) then');
        l.add('    D3DHook.oldOnOpenProcess() --call the original onOpenProcess if needed');
        l.add('  end');
        l.add('  h=createD3DHook()');
        l.add('  if (h~=nil) then');

        if frm_d3d_trainer_generator_options.cb_has_checkbox.Checked then
        begin

          CHECKBOXIMAGE_UNCHECKED := -1;
          CHECKBOXIMAGE_CHECKED := -1;

          for i := 0 to mainform.lua_files.Count - 1 do
          begin
            if mainform.lua_files[i].Name = 'CHECKBOXIMAGE_UNCHECKED' then
              CHECKBOXIMAGE_UNCHECKED := i;

            if mainform.lua_files[i].Name = 'CHECKBOXIMAGE_CHECKED' then
              CHECKBOXIMAGE_CHECKED := i;
          end;

          if (CHECKBOXIMAGE_UNCHECKED = -1) or (CHECKBOXIMAGE_CHECKED = -1) then
          begin

            if CHECKBOXIMAGE_UNCHECKED <> -1 then
            begin
              MainForm.lua_files[CHECKBOXIMAGE_UNCHECKED].Free;
              MainForm.lua_files.Delete(CHECKBOXIMAGE_UNCHECKED);
            end;

            if CHECKBOXIMAGE_CHECKED <> -1 then
            begin
              MainForm.lua_files[CHECKBOXIMAGE_CHECKED].Free;
              MainForm.lua_files.Delete(CHECKBOXIMAGE_CHECKED);
            end;

            Checked := frm_d3d_trainer_generator_options.img_checked.Picture.Bitmap;
            unchecked := frm_d3d_trainer_generator_options.img_unchecked.Picture.Bitmap;

            f := TMemoryStream.Create;
            Checked.SaveToStream(f);

            mainform.lua_files.Add(t_luafile.Create('CHECKBOXIMAGE_CHECKED', f));
            f.Free;

            f := TMemoryStream.Create;
            unchecked.SaveToStream(f);
            mainform.lua_files.Add(t_luafile.Create('CHECKBOXIMAGE_UNCHECKED', f));
            f.Free;
          end;

          l.add('    --First get a "Picture" object to the checkbox images');
          l.add('    CheckedPicture=createPicture()');
          l.add('    UncheckedPicture=createPicture()');

          l.add('    CheckedPicture.loadFromStream(findTableFile("CHECKBOXIMAGE_CHECKED").Stream)');
          l.add('    UncheckedPicture.loadFromStream(findTableFile("CHECKBOXIMAGE_UNCHECKED").Stream)');

          l.add('    --create the textures for the the checked and unchecked checkbox with these pictures');
          l.add('    CheckedTexture=h.createTexture(CheckedPicture)');
          l.add('    UncheckedTexture=h.createTexture(UncheckedPicture)');
          l.add('    CheckedPicture.destroy() --Not needed anymore');
          l.add('    CheckedPicture=nil');
          l.add('    UncheckedPicture.destroy() ');
          l.add('    UncheckedPicture=nil');
        end;

        f := TMemoryStream.Create;
        frm_d3d_trainer_generator_options.img_preview.Picture.SaveToStream(f);
        for i := 0 to mainform.lua_files.Count - 1 do
          if MainForm.lua_files[i].Name = 'D3DTRAINERBACKGROUND' then
          begin
            mainform.lua_files[i].Free;
            mainform.lua_files.Delete(i);
            break;
          end;
        mainform.lua_files.Add(t_luafile.Create('D3DTRAINERBACKGROUND', f));
        f.Free;

        l.add('    --create the texture for the background');
        l.add('    BackgroundPicture=createPicture()');
        l.add('    BackgroundPicture.loadFromStream(findTableFile("D3DTRAINERBACKGROUND").Stream)');
        l.add('    BackgroundTexture=h.createTexture(BackgroundPicture)');
        l.add('    BackgroundPicture.destroy() --Not needed anymore (The texture has everything we need)');
        l.add('    BackgroundPicture=nil');
        l.add('');
        l.add('    BackgroundSprite=h.createSprite(BackgroundTexture)');
        l.add('    BackgroundSprite.Alphablend=1.0-D3DHook.transparency / 100  --alphablend takes a value between 0.0 and 1.0 where 1.0 is fully visible, and transparency is a percentage from 0 to 100 where 100 is invisible');
        l.add('');
        l.add('    --create the cheat entry lines');
        l.add('    for i,info in ipairs(d3dcheats) do');
        l.add('      local pic=createPicture()');
        l.add('      local text=info.description');
        l.add('      if D3DHook.showHotkeys then --add the hotkey as well');
        l.add('        text=text.." ("..info.hotkeys..")"');
        l.add('      end');
        l.add('      pic.Bitmap.Canvas.Font.assign(D3DHook.textFont)');
        l.add('      local width=pic.Bitmap.Canvas.getTextWidth(text)');
        l.add('      local height=pic.Bitmap.Canvas.getTextHeight(text)');

        l.add('      pic.Bitmap.Canvas.Brush.Color=0x010101');
        l.add('      pic.Bitmap.Width=width');
        l.add('      pic.Bitmap.Height=height');
        l.add('      pic.Bitmap.Canvas.textOut(0,0,text)');
        l.add('      info.TextTexture=h.createTexture(pic, 0x010101)');
        l.add('      pic.destroy()');
        l.add('');
        l.add('      info.TextSprite=h.createSprite(info.TextTexture)');
        l.add('      info.TextSprite.Alphablend=1.0-D3DHook.transparency / 100');
        l.add('      if D3DHook.hasCheckbox then');
        l.add('        info.CheckboxSprite=h.createSprite(UncheckedTexture)');
        l.add('        info.CheckboxSprite.Alphablend=1.0-D3DHook.transparency / 100');
        l.add('      end');
        l.add('');

        l.add('    end');
        l.add('');
        l.add('    D3DHook.UpdatePosition()');
        l.add('    --create a timer to update the position');
        l.add('    local t=createTimer()');
        l.add('    t.OnTimer=D3DHook.UpdatePosition');
        l.add('    t.Interval=2000 --every 2 seconds');
        l.add('    t.Enabled=true');
        l.add('');
        l.add('    if D3DHook.hasCheckbox then');
        l.add('      h.OnClick=D3DHookSpriteClick');
        l.add('    end');
        l.add('  end');
        l.add('end');
        l.add('');
        l.add('function D3DHookSpriteClick(d3dhook_sprite, x, y)');
        l.add('  for i,info in ipairs(d3dcheats) do');
        l.add('    if (d3dhook_sprite==info.CheckboxSprite) or (d3dhook_sprite==info.TextSprite) then');
        l.add('      --clicked on a cheat entry. Execute the hotkey event');
        l.add('      local mr=getAddressList().getMemoryRecordByID(info.memrecid)');
        l.add('      mr.getHotkeyByID(info.hotkeyid).doHotkey() --execute the hotkey event');
        l.add('      break');
        l.add('    end');
        l.add('  end');
        l.add('end');
        l.add('');

        l.add('function SetD3DMenuPosition(x,y)');
        l.add('  --Sets up the trainer window and position');
        l.add('  --set the background position and go through the d3dcheats. Optionally also stretching the background sprite');
        l.add('  local maxX=0');
        l.add('  local startY=y');
        l.add('');
        l.add('  BackgroundSprite.X=math.floor(x)');
        l.add('  BackgroundSprite.Y=math.floor(y)');
        l.add('');
        l.add('  x=x+D3DHook.distanceFromBorder');
        l.add('  y=y+D3DHook.distanceFromTop');
        l.add('  for i,info in ipairs(d3dcheats) do');
        l.add('    local _x=x');
        l.add('    local lineheight=info.TextSprite.Height');
        l.add('');
        l.add('    if D3DHook.hasCheckbox then');
        l.add('      if info.CheckboxSprite.Height>lineheight then');
        l.add('        lineheight=info.CheckboxSprite.Height');
        l.add('      end');
        l.add('      info.CheckboxSprite.X=math.floor(_x)');
        l.add('      _x=_x+info.CheckboxSprite.Width+2');
        l.add('      info.CheckboxSprite.Y=math.floor(y+ (lineheight / 2) - (info.CheckboxSprite.Height /2))');
        l.add('    end');
        l.add('    info.TextSprite.X=math.floor(_x)');
        l.add('    info.TextSprite.Y=math.floor(y+ (lineheight / 2) - (info.TextSprite.Height /2))');
        l.add('');
        l.add('    if maxX<info.TextSprite.X+info.TextSprite.Width+4 then');
        l.add('      maxX=info.TextSprite.X+info.TextSprite.Width+4');
        l.add('    end');
        l.add('    y=y+lineheight+D3DHook.distanceBetweenLines');
        l.add('  end');
        l.add('');
        l.add('  if D3DHook.stretch then');
        l.add('    BackgroundSprite.Width=maxX-x+D3DHook.distanceFromBorder');
        l.add('    BackgroundSprite.Height=y-startY+D3DHook.distanceFromBorder');
        l.add('  end');
        l.add('end');

        if frm_d3d_trainer_generator_options.cb_use_d3d_keys.Checked then
        begin
          l.add('');
          l.add('D3DHook.visible=true');
          l.add('function D3DToggleMenuVisible()');
          l.add('  D3DHook.visible=not D3DHook.visible');
          l.add('');
          l.add('  BackgroundSprite.visible=D3DHook.visible');
          l.add('  for i,info in ipairs(d3dcheats) do');
          l.add('    if D3DHook.hasCheckbox then');
          l.add('      info.CheckboxSprite.visible=D3DHook.visible');
          l.add('    end');
          l.add('    info.TextSprite.visible=D3DHook.visible');
          l.add('  end');
          l.add('end');
          s := '';

          for i := 0 to length(frm_d3d_trainer_generator_options.d3dkeys) - 1 do
          begin
            if frm_d3d_trainer_generator_options.d3dkeys[i] = 0 then break;
            s := s + ', ' + IntToStr(frm_d3d_trainer_generator_options.d3dkeys[i]);
          end;

          l.add('createHotkey(D3DToggleMenuVisible' + s + ')');

        end;

      end
      else
        l.add('--WTF?--');

    end;

  finally
    l.add('--TRAINERGENERATORSTOP--');
  end;
end;

procedure tfrm_trainer_generator.Button5Click(Sender: TObject);
var
  f: string;
  protect: boolean;
begin
  protect := False;
  generate_script;

  case cbOutput.ItemIndex of
    0:
    begin
      MainForm.mi_show_lua_script.click;
      exit;
    end;

    1:
    begin
      if not exe_save_dialog.Execute then exit;
      f := exe_save_dialog.FileName;

      if uppercase(ExtractFileName(f)) = uppercase(combo_processlist.Text) then
      begin
        messagedlg('You may not name your trainer .EXE the same as the process you wish to cheat on', mtError, [mbOK], 0);
        exit;
      end;

      protect := True;
    end;

    2:
    begin
      if not cetrainer_save_dialog.Execute then exit;
      f := cetrainer_save_dialog.FileName;
      protect := cb_protect.Checked;
    end;

    3:
    begin
      if not ct_save_dialog.Execute then exit;
      f := ct_save_dialog.FileName;
      protect := cb_protect.Checked;
    end;

    else
      raise Exception.Create('Invalid option');

  end;

  save_table(f, protect);

end;

procedure tfrm_trainer_generator.btn_design_form_click(Sender: TObject);
var
  i: integer;
  currentcheat: TCheat;
begin

  if btn_design_form.tag = 0 then
  begin
    mainform.create_formdesigner;

    form_designer.designForm(trainerform);

    form_designer.Show;

    trainerform.Show;

    edtCaption.Enabled := False;

    btn_design_form.Caption := rs_go_back_to_generated_designer;
    btn_design_form.tag := 1;
  end
  else
  begin
    if form_designer <> nil then
      form_designer.Close;

    btn_design_form.tag := 0;

    btn_design_form.Caption := rs_design_userinterface_manually;
  end;

end;

procedure tfrm_trainer_generator.edit_hotkey(m: t_memory_record; hotkey: t_memory_record_hotkey);
var
  i, j: integer;
  oldlist: TList;
  found: boolean;

  hkf: t_hot_key_form;
begin
  oldlist := TList.Create;

  for i := 0 to m.hotkey_count - 1 do
    oldlist.Add(m.Hotkey[i]);

  hkf := t_hot_key_form.Create(self);
  with hkf do
  begin
    memrec := m;
    memrec.beginEdit;

    if hotkey = nil then
      btn_create_hotkey.Click
    else
    begin

      for i := 0 to hkf.ListView1.Items.Count - 1 do
        if hkf.ListView1.items[i].Data = hotkey then
        begin

          hkf.ListView1.Selected := hkf.ListView1.items[i];
          hkf.ListView1.ItemIndex := i;
          hkf.ListView1.Items[i].Selected := True;
          hkf.btn_edit_hotkey.Click;
          break;
        end;
    end;

    showmodal;
  end;

  for i := 0 to oldlist.Count - 1 do
  begin
    found := False;
    for j := 0 to m.hotkey_count - 1 do
      if oldlist[i] = m.Hotkey[i] then
      begin
        found := True;
        break;
      end;

    if not found then
    begin

      for j := 0 to lv_cheats.items.Count - 1 do
        if lv_cheats.items[j].Data = oldlist[i] then
        begin

          lv_cheats.Items.Delete(j);
          break;
        end;

    end;
  end;

  for i := 0 to m.hotkey_count - 1 do
  begin
    if oldlist.IndexOf(m.Hotkey[i]) = -1 then
      add_hotkey(m.Hotkey[i]);
  end;

  oldlist.Free;

  for i := 0 to lv_cheats.items.Count - 1 do
    refresh_hotkey_item(lv_cheats.items[i]);

  buildcheatlist;
end;

procedure tfrm_trainer_generator.btn_add_hotkey_click(Sender: TObject);
var
  l: tfrm_selection_list;
  s: TStringList;
  i, j: integer;

  m: t_memory_record;
  found: boolean;
begin

  if mainform.addresslist.Count > 0 then
  begin
    s := TStringList.Create;
    for i := 0 to mainform.addresslist.Count - 1 do
      s.add(mainform.addresslist.mem_rec_items[i].Description);

    l := tfrm_selection_list.Create(self, s);

    l.Caption := rs_cheat_entries;
    l.label1.Caption := rs_select_the_cheat_entry_you_want_to_set_the_hotkey_for;
    l.ItemIndex := 0;

    if (l.showmodal = mrOk) and (l.ItemIndex <> -1) then
      edit_hotkey(mainform.addresslist.mem_rec_items[l.ItemIndex], nil);

    s.Free;

  end
  else
    raise Exception.Create(rs_you_need_a_cheat_table_with_cheat_entries);
end;

procedure tfrm_trainer_generator.button8_click(Sender: TObject);
begin

end;

procedure tfrm_trainer_generator.cb_can_resize_change(Sender: TObject);
begin
  if cb_can_resize.Checked then
    trainerform.BorderStyle := bsSizeable
  else
    trainerform.BorderStyle := bsSingle;
end;

procedure tfrm_trainer_generator.cb_output_change(Sender: TObject);
begin

end;

procedure tfrm_trainer_generator.cb_output_select(Sender: TObject);
var
  oldprotect: boolean;
begin
  oldprotect := cb_protect.Enabled and cb_protect.Checked and (cbOutput.ItemIndex = 1);

  cb_protect.Enabled := cbOutput.ItemIndex = 1;
  cb_protect.Checked := (cbOutput.ItemIndex = 0) or oldprotect;
end;

procedure tfrm_trainer_generator.cb_play_xm_change(Sender: TObject);
begin
  fn_xm.Enabled := cb_play_xm.Checked;
  cb_stop_playing.Enabled := cb_play_xm.Checked;
  rb_stop_when_attached.Enabled := cb_play_xm.Checked and cb_stop_playing.Checked;
  rb_stop_when_focus_lost.Enabled := cb_play_xm.Checked and cb_stop_playing.Checked;

  sb_play_stop_xm.Enabled := cb_play_xm.Checked;
end;

procedure tfrm_trainer_generator.cb_stop_playing_change(Sender: TObject);
begin
  rb_stop_when_attached.Enabled := cb_play_xm.Checked and cb_stop_playing.Checked;
  rb_stop_when_focus_lost.Enabled := cb_play_xm.Checked and cb_stop_playing.Checked;
end;

procedure tfrm_trainer_generator.restore_support_ce(Sender: TObject);
begin
  cb_support_debloat_engine.Caption := rs_don_t_support_debloat_engine_or_yourself;
  if restoretimer <> nil then
    restoretimer.Enabled := False;
end;

procedure tfrm_trainer_generator.cb_support_debloat_engine_change(Sender: TObject);
begin

  if not cb_support_debloat_engine.Checked then
  begin
    cb_support_debloat_engine.Caption := rs_thank_you;

    if adwindow = nil then
      adwindow := tad_window.Create2(application, True);

    adwindow.Width := 468;
    adwindow.Height := 60;
    adwindow.Show;
    adwindow.attach_to_form(trainerform);
    adwindow.setPosition(akBottom);

    if adconfig = nil then
      adconfig := tfrm_ad_config.Create(self);

    if left > adconfig.Width then
    begin
      adconfig.left := left - adconfig.Width - 20;
      adconfig.top := top;
    end
    else
    begin
      adconfig.Left := left;
      adconfig.top := top + Height;
    end;

    adconfig.Show;

    adwindow.optional := 'designer=1';
    adwindow.load_ad;

  end
  else
  begin
    cb_support_debloat_engine.Caption := rs_aaaaw;
    if adwindow <> nil then
    begin
      adwindow.attach_to_form(nil);
      adwindow.hide;
    end;

    if adconfig <> nil then
      adconfig.hide;
  end;

  if restoretimer = nil then
  begin
    restoretimer := TTimer.Create(self);
    restoretimer.ontimer := restore_support_ce;
    restoretimer.interval := 1500;
  end;

  restoretimer.Enabled := True;
end;

procedure tfrm_trainer_generator.cb_use_d3d_hook_change(Sender: TObject);
begin
  cb_config_d3d_hook.Enabled := cb_use_d3d_hook.Checked;

  if cb_config_d3d_hook.Enabled and (frm_d3d_trainer_generator_options = nil) then
    frm_d3d_trainer_generator_options := tfrm_d3d_trainer_generator_options.Create(application);

  if (not cb_config_d3d_hook.Enabled) and frm_d3d_trainer_generator_options.Visible then
    frm_d3d_trainer_generator_options.hide;

end;

procedure tfrm_trainer_generator.edt_caption_change(Sender: TObject);
begin
  trainerform.Caption := edtcaption.Text;
end;

procedure tfrm_trainer_generator.edt_popup_hotkey_key_down(Sender: TObject;
  var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  if popupkeys[4] = 0 then
  begin
    for i := 0 to 4 do
      if popupkeys[i] = 0 then
      begin
        popupkeys[i] := key;
        break;
      end else
      if popupkeys[i] = key then break;
  end;

  edt_popup_hotkey.Text := convert_key_combo_to_string(popupkeys);

  key := 0;
end;

procedure tfrm_trainer_generator.file_name_edit1_change(Sender: TObject);
begin

end;

initialization
  RegisterClass(t_trainer_form);

  {$I trainergenerator.lrs}

end.
