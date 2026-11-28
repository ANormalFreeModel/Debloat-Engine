unit formsettingsunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, macexceptiondebuggerinterface,
{$endif}
  {$ifdef windows}
  windows, win32proc,
{$endif}LCLProc, LCLIntf, LCLType, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, registry, Menus, ComCtrls, CEFuncProc, ExtCtrls, CheckLst,
  Buttons, LResources, frameHotkeyConfigUnit, Math,
  plugin, NewKernelHandler, CEDebugger, hotkeyhandler, debugHelper,
  formhotkeyunit, debuggertypedefinitions, FileUtil, IniFiles, betterControls;

type
  Tpathspecifier = class(TObject)
  public
    path: string;
  end;

type

  tform_settings = class(TForm)
    askforreplacewithnops: TCheckBox;
    btnCancel: TButton;
    btnOK: TButton;
    btn_set_font: TButton;
    btn_select_language: TButton;
    btn_make_kernel_debug_possible: TButton;
    btn_restore_kernel_protection: TButton;
    cb_always_auto_attach: TCheckBox;
    cb_can_step_kernelcode: TCheckBox;
    cb_dont_open_handle: TCheckBox;
    cb_dontusetempdir: TCheckBox;
    cb_fast_scan: TCheckBox;
    cb_gdb_write_code2: TCheckBox;
    cb_global_debug: TCheckBox;
    cb_mem_image: TCheckBox;
    cb_mem_mapped: TCheckBox;
    cb_mem_private: TCheckBox;
    cb_old_pointer_add_method: TCheckBox;
    cb_override_existing_b_ps: TCheckBox;
    cb_pause_when_scanning_on_by_default: TCheckBox;
    cb_process_icons: TCheckBox;
    cb_save_window_pos: TCheckBox;
    cb_showall_windows: TCheckBox;
    cb_show_as_signed: TCheckBox;
    cb_show_main_menu: TCheckBox;
    cb_show_processlist: TCheckBox;
    cb_show_undo: TCheckBox;
    cbsimplecopypaste: TCheckBox;
    cb_skip_pdb: TCheckBox;
    cb_skip_page_nocache: TCheckBox;
    cb_updatefound_list: TCheckBox;
    cb_use_anormal_debugger: TRadioButton;
    cb_use_veh_debugger: TRadioButton;
    cb_use_windows_debugger: TRadioButton;
    cb_veh_real_context_on_thread_creation: TCheckBox;
    cb_wait_after_gui_update: TCheckBox;
    cb_write_logging_on: TCheckBox;
    CheckBox1: TCheckBox;
    cb_anormal_show_ntdll: TCheckBox;
    cb_override_default_font: TCheckBox;
    cb_dpi_aware: TCheckBox;
    cb_show_language_menu_item: TCheckBox;
    cb_process_watcher_opens_handles: TCheckBox;
    cb_always_sign_table: TCheckBox;
    cb_always_ask_for_password: TCheckBox;
    cb_lua_passive_garbage_collection: TCheckBox;
    cb_lua_garbage_collect_all: TCheckBox;
    cb_lua_only_collect_when_larger: TCheckBox;
    cb_never_change_protection: TCheckBox;
    cb_always_force_load: TCheckBox;
    cb_allocs_add_to_watched_regions: TCheckBox;
    cb_skip_page_writecombine: TCheckBox;
    cb_use_thread_for_freeze: TCheckBox;
    cb_all_byte: TCheckBox;
    cb_all_word: TCheckBox;
    cb_all_dword: TCheckBox;
    cb_all_qword: TCheckBox;
    cb_all_single: TCheckBox;
    cb_all_double: TCheckBox;
    cb_all_custom: TCheckBox;
    cb_disable_dark_mode_support: TCheckBox;
    cb_deengvm_debug_trigger_cow: TCheckBox;
    cb_deengvm_debug_targeted_process_only: TCheckBox;
    cb_deengvm_debug_kernelmode_breaks: TCheckBox;
    cb_save_memoryregion_scan_settings: TCheckBox;
    cb_use_intel_pt: TCheckBox;
    cb_record_ipt_for_find_what_routines: TCheckBox;
    cb_ipt_trace_size: TComboBox;
    cb_hide_ipt_capability: TCheckBox;
    cb_synchronize_symbols: TCheckBox;
    cb_clear_symbols_on_process_open: TCheckBox;
    cb_dont_delete_symbols: TCheckBox;
    cb_symbol_sync_interval: TCheckBox;
    cb_always_attempt_to_launch_as_admin: TCheckBox;
    cb_launch_gdb_server: TCheckBox;
    cb_gdb_write_code: TCheckBox;
    cb_ask_to_clear_list_on_open: TCheckBox;
    cb_attach_debugger_to_rosetta_on_process_open: TCheckBox;
    cb_ask_to_attach_to_rosetta: TCheckBox;
    cb_use_rosetta_debugserver: TCheckBox;
    combothreadpriority: TComboBox;
    defaultbuffer: TPopupMenu;
    Default1: TMenuItem;
    edt_rosetta_debugserver_port: TEdit;
    edt_rosetta_debugserver_launch_command: TEdit;
    edt_gdb_server_command: TEdit;
    edt_gdb_port: TEdit;
    edt_symbol_sync_timer: TEdit;
    edt_repeat_delay: TEdit;
    edt_lua_collect_timer: TEdit;
    edt_lua_min_collect_size: TEdit;
    edit_auto_attach: TEdit;
    edit_bufsize: TEdit;
    edit_freeze_interval: TEdit;
    edit_updatefound_interval: TEdit;
    edit_update_interval: TEdit;
    edt_stack_size: TEdit;
    edt_temp_scan_folder: TEdit;
    edt_write_log_size: TEdit;
    font_dialog1: TFontDialog;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    GroupBox4: TGroupBox;
    GroupBox5: TGroupBox;
    gb_unexpected_exception_handling: TGroupBox;
    gb_all_types: TGroupBox;
    Label1: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label13: TLabel;
    Label14: TLabel;
    Label15: TLabel;
    Label16: TLabel;
    Label17: TLabel;
    Label20: TLabel;
    Label25: TLabel;
    Label26: TLabel;
    Label27: TLabel;
    lbl_rosetta_port: TLabel;
    lbl_rosetta_launch_command: TLabel;
    lbl_max_ipt_size: TLabel;
    lbl_repeat_delay: TLabel;
    lbl_current_language: TLabel;
    Label18: TLabel;
    Label19: TLabel;
    Label2: TLabel;
    Label21: TLabel;
    Label23: TLabel;
    Label24: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    lbl_thread_following: TLabel;
    lb_languages: TListBox;
    LoadButton: TSpeedButton;
    MenuItem1: TMenuItem;
    Panel1: TPanel;
    Panel10: TPanel;
    Panel11: TPanel;
    Panel9: TPanel;
    pc_debug_config: TPageControl;
    pnl_config: TPanel;
    mi_languages: TPopupMenu;
    mi_lua_exec_always: TRadioButton;
    mi_lua_exec_signed_only: TRadioButton;
    mi_lua_exec_ask: TRadioButton;
    mi_lua_exec_never: TRadioButton;
    mi_unexpected_breakpoints_ignore: TRadioButton;
    mi_unexpected_breakpoints_break: TRadioButton;
    mi_unexpected_breakpoints_break_when_inside_region: TRadioButton;
    cb_use_deengvm_debugger: TRadioButton;
    cb_use_gdb_server: TRadioButton;
    rb_mac_debug_thread_level: TRadioButton;
    cb_use_mac_debugger: TRadioButton;
    rb_mac_debug_task_level: TRadioButton;
    rb_debug_as_breakpoint: TRadioButton;
    gb_debugger_interface: TGroupBox;
    rb_int3_as_breakpoint: TRadioButton;
    rb_page_exceptions: TRadioButton;
    rb_veh_hook_thread_creation: TRadioButton;
    rb_veh_poll_thread: TRadioButton;
    rb_veh_use_process_watcher: TRadioButton;
    replacewithnops: TCheckBox;
    ScrollBox1: TScrollBox;
    scroll_box2: TScrollBox;
    scroll_box3: TScrollBox;
    SelectDirectoryDialog1: TSelectDirectoryDialog;
    spb_down: TSpeedButton;
    spb_up: TSpeedButton;
    Languages: TTabSheet;
    TabSheet1: TTabSheet;
    ts_gdb_debug: TTabSheet;
    ts_symbols: TTabSheet;
    ts_mac_debugger_interface: TTabSheet;
    ts_lua: TTabSheet;
    ts_signing: TTabSheet;
    ts_kernel_debug_config: TTabSheet;
    ts_veh_debug_config: TTabSheet;
    ts_windows_debugger_config: TTabSheet;
    tv_menu_selection: TTreeView;
    pc_setting: TPageControl;
    general_settings: TTabSheet;
    scan_settings: TTabSheet;
    Plugins: TTabSheet;
    code_finder: TTabSheet;
    Assembler: TTabSheet;
    cb_handle_breakpoints: TCheckBox;
    Extra: TTabSheet;
    taunt_old_os_user: TLabel;
    GroupBox3: TGroupBox;
    cb_kernel_query_memory_region: TCheckBox;
    cb_kernel_read_write_process_memory: TCheckBox;
    cb_kernel_open_process: TCheckBox;
    cb_process_watcher: TCheckBox;
    cb_inject_dll_with_apc: TCheckBox;
    CheckBox4: TCheckBox;
    ts_hotkeys: TTabSheet;
    OpenDialog1: TOpenDialog;
    Unrandomizer: TTabSheet;
    Label5: TLabel;
    edt_default: TEdit;
    cb_incremental: TCheckBox;
    Panel6: TPanel;
    about_label: TLabel;
    frame_hotkey_config: tframe_hotkey_config;
    ts_tools: TTabSheet;
    Panel2: TPanel;
    cb_show_tools: TCheckBox;
    Panel3: TPanel;
    edt_application_tool: TEdit;
    btn_set_tool_shortcut: TButton;
    Panel5: TPanel;
    Panel4: TPanel;
    btn_tool_new: TButton;
    btn_tool_delete: TButton;
    lv_tools: TListView;
    lbl_application_tool: TLabel;
    lbl_shortcut: TLabel;
    lbl_shortcut_text: TLabel;
    lbl_tools_name: TLabel;
    edt_tools_name: TEdit;
    open_button: TSpeedButton;
    open_dialog2: TOpenDialog;
    Panel7: TPanel;
    Button5: TButton;
    Button4: TButton;
    Panel8: TPanel;
    Label22: TLabel;
    clb_plugins: TCheckListBox;
    procedure btn_make_kernel_debug_possible_click(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure btn_cancel_click(Sender: TObject);
    procedure btn_restore_kernel_protection_click(Sender: TObject);
    procedure btn_set_font_click(Sender: TObject);
    procedure btn_select_language_click(Sender: TObject);
    procedure cb_ask_if_table_has_luascript_change(Sender: TObject);
    procedure cb_attach_debugger_to_rosetta_on_process_open_change(Sender: TObject);
    procedure cb_dontusetempdir_change(Sender: TObject);
    procedure cb_debugger_interface_change(Sender: TObject);
    procedure cb_gdb_write_code2_change(Sender: TObject);
    procedure cb_gdb_write_code_change(Sender: TObject);
    procedure cb_kernel_open_process_change(Sender: TObject);
    procedure cb_kernel_query_memory_region_change(Sender: TObject);
    procedure cb_launch_gdb_server_change(Sender: TObject);
    procedure cb_override_default_font_change(Sender: TObject);
    procedure cb_process_watcher_change(Sender: TObject);
    procedure cb_synchronize_symbols_change(Sender: TObject);
    procedure cb_use_intel_pt_change(Sender: TObject);
    procedure cb_use_lldb_for_mac_change(Sender: TObject);
    procedure cb_use_rosetta_debugserver_change(Sender: TObject);
    procedure cb_write_logging_on_change(Sender: TObject);
    procedure check_box1_change(Sender: TObject);
    procedure cb_anormal_show_ntdll_change(Sender: TObject);
    procedure cb_record_ipt_for_find_what_routines_change(Sender: TObject);
    procedure edit_buf_size_key_press(Sender: TObject; var Key: char);
    procedure default1_click(Sender: TObject);
    procedure FormChangeBounds(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure cb_show_disassembler_click(Sender: TObject);
    procedure label3_click(Sender: TObject);
    procedure load_button_click(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_unexpected_breakpoints_option_change(Sender: TObject);
    procedure panel3_click(Sender: TObject);
    procedure panel3_resize(Sender: TObject);
    procedure pc_setting_change(Sender: TObject);
    procedure rb_int3_as_breakpoint_change(Sender: TObject);
    procedure replacewithnops_click(Sender: TObject);
    procedure check_box1_click(Sender: TObject);
    procedure check_box2_click(Sender: TObject);
    procedure cb_updatefound_list_click(Sender: TObject);
    procedure about_label_click(Sender: TObject);
    procedure cb_hide_all_windows_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure cb_kernel_query_memory_region_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Button4Click(Sender: TObject);
    procedure Button5Click(Sender: TObject);
    procedure scroll_box1_click(Sender: TObject);
    procedure spb_down_click(Sender: TObject);
    procedure spb_up_click(Sender: TObject);
    procedure tv_menu_selection_change(Sender: TObject; Node: TTreeNode);
    procedure panel6_resize(Sender: TObject);
    procedure cb_process_icons_click(Sender: TObject);
    procedure tv_menu_selection_collapsing(Sender: TObject; Node: TTreeNode;
      var AllowCollapse: boolean);
    procedure btn_set_tool_shortcut_click(Sender: TObject);
    procedure cb_show_tools_click(Sender: TObject);
    procedure btn_tool_new_click(Sender: TObject);
    procedure lv_tools_click(Sender: TObject);
    procedure edt_application_tool_change(Sender: TObject);
    procedure btn_tool_delete_click(Sender: TObject);
    procedure edt_tools_name_change(Sender: TObject);
    procedure open_button_click(Sender: TObject);
  private
    has_been_shown: boolean;

    tempstate_popup_hide: word;
    temppopupmodifier: dword;
    tempstate_pause: word;
    temp_pausemodifier: dword;
    tempstate_speedhack: word;
    temp_speedhackmodifier: dword;

    tempmodulelist: pchar;
    tempmodulelistsize: integer;
    tempdenylist: boolean;
    tempdenylistglobal: boolean;

    deletedmodules: TStringList;

    has_set_new_language: boolean;
    new_language: string;

    unexpected_exception_handler_changed: boolean;

    has_note_about_debugger_interfaces: boolean;

    procedure set_associations;
    procedure language_menu_item_click(Sender: TObject);
    {$ifdef darwin}
    procedure fix_upside_down_treeview;
    procedure fix_upside_down_treeview_timer(sender: TObject);
{$endif}
  public

    tempdonthidelist: array of string;
    temphideall: boolean;
    laststate_popup_hide: word;
    lastpopupmodifier: dword;
    laststate_pause: word;
    last_pausemodifier: dword;
    laststate_speedhack: word;
    last_speedhackmodifier: dword;
    Loadingsettingsfromregistry: boolean;

    unrandomizersettings: record
      defaultreturn: integer;
      incremental: boolean;
      end;

    procedure cleanup_language_list;
    procedure set_note_about_debugger_interfaces;
    procedure scan_for_languages;

  published
    property SettingsTreeView: TTreeView read tv_menu_selection;
    property SettingsPageControl: TPageControl read pc_setting;

  end;

var
  form_settings: tform_settings;

  {$ifdef net}
  is_debugger_present_location: integer=0;
{$endif}

implementation

uses
  aboutunit, MainUnit, MainUnit2, frmExcludeHideUnit, ModuleSafetyUnit,
  frmProcessWatcherUnit, CustomTypeHandler, processlist, commonTypeDefs,
  frmEditHistoryUnit, Globals, fontSaveLoadRegistry, CETranslator,
  MemoryBrowserFormUnit, DBK32functions, feces, UnexpectedExceptionsHelper,
  cpuidUnit, DPIHelper, symbolsync, ProcessHandlerUnit, GDBServerDebuggerInterface,
  DebuggerInterfaceAPIWrapper, anormalusermodedebuggerinterface;

type
  t_language_entry = class
    foldername: string;
  end;

procedure decimal(var key: char);
begin
  case key of
    chr(8): ;
    chr(16): ;
    '0'..'9': ;
    else
      key := chr(0);
  end;
end;

procedure tform_settings.set_note_about_debugger_interfaces;
begin
  if not has_note_about_debugger_interfaces then
  begin
    gb_debugger_interface.Caption := gb_debugger_interface.Caption + ' ' +
      rs_wont_have_any_effect_until_you_open_a_new_process;
    has_note_about_debugger_interfaces := True;
  end;
end;

procedure tform_settings.set_associations;
begin

end;

resourcestring
  str_process_watcher_will_prevent_unloader =
    'Enabling the process watcher will prevent the unloader from working';
  rs_you_haven_t_selected_any_memory_type_this_will_result_in_chea =
    'You haven''t selected any memory type. This will result in ' + strDebloatEngine +
    ' finding NO memory! Are you stupid?';
  rs_is_not_a_valid_interval = '%s is not a valid interval';
  rs_the_scanbuffer_size_has_to_be_greater_than0 = 'The scanbuffer size has to be greater than 0';
  rs_the_value_for_the_keypoll_interval_is_invalid =
    'the value for the keypoll interval (%s is invalid';
  rs_the_value_for_the_wait_between_hotkey_presses_is_invalid =
    'the value for the wait between hotkey presses (%s is invalid';
  rs_please_boot_with_unsigned_drivers_allowed_f8_during_boot_or =
    'Please boot with unsigned drivers allowed(F8 during boot), or sign the driver yourself';
  rs_requires_deengvm = '(Requires DEENGVM)';
  rs_this_plugin_is_already_loaded = 'This plugin is already loaded';
  rs_idle = 'Idle';
  rs_lowest = 'Lowest';
  rs_lower = 'Lower';
  rs_normal = 'Normal';
  rs_higher = 'Higher';
  rs_highest = 'Highest';
  rs_time_critical = 'TimeCritical';
  rs_general_settings = 'General Settings';
  rs_tools = 'Tools';
  rs_symbols = 'Symbols';
  rs_hotkeys = 'Hotkeys';
  rs_unrandomizer = 'Unrandomizer';
  rs_scan_settings = 'Scan Settings';
  rs_plugins = 'Plugins';
  rs_languages = 'Languages';
  rs_debugger_options = 'Debugger Options';
  rs_lua_options = 'Lua';
  rs_extra = 'Extra';
  rs_signing = 'Signing';
  rs_no_name = 'No Name';
  rs_attach_to_foreground_process = 'Attach to current foreground process';
  rs_popup_hide_debloat_engine = 'Popup/Hide ' + strDebloatEngine;
  rs_pause_the_selected_process = 'Pause the selected process';
  rs_toggle_the_speedhack = 'Toggle the speedhack';
  rs_speedhack_speed = 'Speedhack speed';
  rs_change_type_to = 'Change type to';
  rs_binary = 'Binary';
  rs_byte = 'Byte';
  rs2_bytes = '2 Bytes';
  rs4_bytes = '4 Bytes';
  rs8_bytes = '8 Bytes';
  rsFloat = 'Float';
  rs_double = 'Double';
  rsText = 'Text';
  rs_array_of_byte = 'Array of byte';
  rs_next_scan = 'Next Scan';
  rs_toggle_between_first_last_scan_compare =
    'Toggle between first/last scan compare';
  rs_undo_last_scan = 'Undo last scan';
  rs_cancel_the_current_scan = 'Cancel the current scan';
  rs_debug_run = 'Debug->Run';
  rs_unknown_initial_value = 'Unknown Initial Value';
  rs_increased_value = 'Increased Value';
  rs_decreased_value = 'Decreased Value';
  rs_changed_value = 'Changed Value';
  rs_unchanged_value = 'Unchanged Value';
  rs_new_language_set = 'New language set';
  rs_restart_ce = 'It is recommended to restart ' + strDebloatEngine +
    ' for this change to take effect';
  rs_failure_to_open_registry = 'Failure to open the registry entry';
  rs_spectre_warning =
    'WARNING! Making kernelmode possible will slightly increase the speed of your system, BUT it will make you vulnerable to Spectre attacks'#13#10'Are you ok with this? (You can later re-enable this protection)';
  rs_spectre_restore = 'Your protection has been restored. Please restart your '
    + 'system to make it take effect';
  rs_fail_mm_registry = 'Failure getting the Memory Management registry key';
  rs_spectre_registry_changed =
    'The registry keys has been changed accordingly. ' +
    ' Reboot your system to make it take effect';
  rs_all_custom_types = 'All Custom Types';
  rs_invalid_symbol_sync_timer = 'The provided value for the symbol sync timer is ' + 'invalid';

procedure tform_settings.btnOKClick(Sender: TObject);
var
  processhandle2: Thandle;
  reg: TRegistry;
  bufsize: integer;
  i, j, error: integer;
  ec: dword;
  found: boolean;

  networkupdateinterval, updateinterval, freeze_interval, found_interval: integer;
  collectgarbagetimer, collectgarbageminimumsize: integer;
  repeatDelay: integer;

  stacksize: integer;

  dllpath: Tpathspecifier;

  cpu: string;
  write_log_size: integer;
  s: string;

  symsynctimer: integer;
begin
  try
    {$ifdef cpu64}
    cpu:='64';
{$else}
    cpu := '32';
    {$endif}

    {$ifndef net}

    {$ifdef windows}
    if cb_process_watcher.checked and (frm_process_watcher=nil) then
    begin
      LoadDBK32;
      frm_process_watcher:=tfrm_process_watcher.Create(mainform);
    end;
{$endif}

    {$endif}

    if not ((cb_mem_private.Checked) or (cb_mem_image.Checked) or (cb_mem_mapped.Checked)) then
      if messagedlg(rs_you_haven_t_selected_any_memory_type_this_will_result_in_chea,
        mtWarning, [mbYes, mbNo], 0) <> mrYes then exit;

    write_log_size := StrToInt(edt_write_log_size.Text);

    val(edt_stack_size.Text, stacksize, error);
    if (error <> 0) or (stacksize <= 0) then
      raise Exception.Create(Format(rs_is_not_a_valid_interval, [edt_stack_size.Text]));

    val(edt_lua_collect_timer.Text, collectgarbagetimer, error);
    if (error <> 0) or (collectgarbagetimer <= 0) then
      raise Exception.Create(Format(rs_is_not_a_valid_interval, [edt_lua_collect_timer.Text]));

    val(edt_lua_min_collect_size.Text, collectgarbageminimumsize, error);
    if (error <> 0) or (collectgarbageminimumsize <= 0) then
      raise Exception.Create(Format(rs_is_not_a_valid_interval, [edt_lua_min_collect_size.Text]));

    val(edit_updatefound_interval.Text, found_interval, error);
    if (error <> 0) or (found_interval <= 0) then
      raise Exception.Create(Format(rs_is_not_a_valid_interval, [edit_updatefound_interval.Text]));

    val(edit_update_interval.Text, updateinterval, error);
    if (error <> 0) or (updateinterval <= 0) then
      raise Exception.Create(Format(rs_is_not_a_valid_interval, [edit_update_interval.Text]));

    val(edit_freeze_interval.Text, freeze_interval, error);
    if (error <> 0) or (updateinterval <= 0) then
      raise Exception.Create(Format(rs_is_not_a_valid_interval, [edit_freeze_interval.Text]));

    try
      bufsize := StrToInt(edit_bufsize.Text);
    except
      bufsize := 1024;
    end;

    if bufsize = 0 then raise Exception.Create(rs_the_scanbuffer_size_has_to_be_greater_than0);

    val(edt_repeat_delay.Text, repeatDelay, error);
    if (error <> 0) or (repeatDelay < 0) then
      raise Exception.Create(Format(rs_is_not_a_valid_interval, [edt_repeat_delay.Text]));

    if cb_symbol_sync_interval.Enabled and cb_symbol_sync_interval.Checked then
    begin
      val(edt_symbol_sync_timer.Text, symsynctimer, error);
      if error <> 0 then
        raise Exception.Create(rs_invalid_symbol_sync_timer);
    end;

    buffersize := bufsize * 1024;

    mainform.undo_scan.Visible :=
    {$ifdef net}
false
      {$else}
      cb_show_undo.Checked
    {$endif}
    ;

    reg := Tregistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\' + strDebloatEngine, True) then
      begin

        reg.Writebool('RunAsAdmin', cb_always_attempt_to_launch_as_admin.Checked);

        reg.WriteInteger('Saved Stacksize', stacksize);

        reg.writebool('Show processlist in mainmenu', cb_show_processlist.Checked);
        mainform.Process1.Visible := cb_show_processlist.Checked;

        reg.WriteBool('Disable DarkMode Support', cb_disable_dark_mode_support.Checked);
        reg.WriteBool('Undo', cb_show_undo.Checked);
        reg.WriteInteger('ScanThreadpriority', combothreadpriority.ItemIndex);
        case combothreadpriority.ItemIndex of
          0: scanpriority := tpIdle;
          1: scanpriority := tpLowest;
          2: scanpriority := tpLower;
          3: scanpriority := tpLower;
          4: scanpriority := tpNormal;
          5: scanpriority := tpHigher;
          6: scanpriority := tpHighest;
          7: scanpriority := tpTimeCritical;
        end;

        reg.WriteBool('Show all windows on taskbar', cb_showall_windows.Checked);
        if cb_showall_windows.Checked then
          Application.TaskBarBehavior := tbMultiButton
        else
          Application.TaskBarBehavior := tbSingleButton;

        scan_all_types := [];
        if cb_all_byte.Checked then scan_all_types := scan_all_types + [vt_byte];
        if cb_all_word.Checked then scan_all_types := scan_all_types + [vt_word];
        if cb_all_dword.Checked then scan_all_types := scan_all_types + [vt_dword];
        if cb_all_qword.Checked then scan_all_types := scan_all_types + [vtQword];
        if cb_all_single.Checked then scan_all_types := scan_all_types + [vt_single];
        if cb_all_double.Checked then scan_all_types := scan_all_types + [vt_double];
        if cb_all_custom.Checked then scan_all_types := scan_all_types + [vt_custom];

        reg.writebool('AllByte', cb_all_byte.Checked);
        reg.writebool('AllWord', cb_all_word.Checked);
        reg.writebool('AllDWord', cb_all_dword.Checked);
        reg.writebool('AllQWord', cb_all_qword.Checked);
        reg.writebool('AllFloat', cb_all_single.Checked);
        reg.writebool('AllDouble', cb_all_double.Checked);
        reg.writebool('AllCustom', cb_all_custom.Checked);

        reg.writebool('Can Step Kernelcode', cb_can_step_kernelcode.Checked);

        reg.WriteInteger('Buffersize', bufsize);
        reg.WriteBool('Center on popup', frame_hotkey_config.cb_center_on_popup.Checked);
        reg.WriteInteger('Update interval', updateinterval);
        reg.WriteInteger('Freeze interval', freeze_interval);
        reg.writebool('Show values as signed', cb_show_as_signed.Checked);

        reg.WriteBool('Skip PDB', cb_skip_pdb.Checked);
        skippdb := cb_skip_pdb.Checked;

        reg.WriteBool('Use Intel PT For Debug', cb_use_intel_pt.Checked);
        useintelptfordebug := cb_use_intel_pt.Checked;

        reg.writebool('Hide IPT Capability', cb_hide_ipt_capability.Checked);
        hideiptcapability := cb_hide_ipt_capability.Checked;

        reg.WriteBool('Log IPT buffers inside FindWhat results',
          cb_record_ipt_for_find_what_routines.Checked);
        inteliptlogfindwhatroutines := cb_record_ipt_for_find_what_routines.Checked;

        reg.writeInteger('Max IPT Size', cb_ipt_trace_size.ItemIndex);
        maxiptconfigsize := cb_ipt_trace_size.ItemIndex;

        reg.WriteBool('Replace incomplete opcodes with NOPS', replacewithnops.Checked);
        reg.WriteBool('Ask for replace with NOPS', askforreplacewithnops.Checked);
        reg.WriteBool('Use Anti-debugdetection', checkbox1.Checked);
        reg.WriteBool('Override existing bp''s', cb_override_existing_b_ps.Checked);
        bp_override := cb_override_existing_b_ps.Checked;

        reg.WriteBool('Handle unhandled breakpoints', cb_handle_breakpoints.Checked);
        reg.WriteBool('Fastscan on by default', cb_fast_scan.Checked);

        reg.WriteBool('Hardware breakpoints', rb_debug_as_breakpoint.Checked);
        reg.WriteBool('Software breakpoints', rb_int3_as_breakpoint.Checked);
        reg.Writebool('Exception breakpoints', rb_page_exceptions.Checked);

        reg.WriteBool('Update Foundaddress list', cb_updatefound_list.Checked);
        reg.WriteInteger('Update Foundaddress list Interval', found_interval);

        reg.WriteBool('Simple copy/paste', cbsimplecopypaste.Checked);
        reg.WriteString('AutoAttach', edit_auto_attach.Text);
        reg.writebool('Always AutoAttach', cb_always_auto_attach.Checked);

        i := 1;
        if mi_lua_exec_always.Checked then i := 0
        else
        if mi_lua_exec_signed_only.Checked then i := 1
        else
        if mi_lua_exec_ask.Checked then i := 2
        else
        if mi_lua_exec_never.Checked then i := 3;

        reg.WriteInteger('LuaScriptAction', i);

        {$ifndef net}
        mainform.update_foundlisttimer.Interval := found_interval;
        {$endif}

        reg.WriteBool('Save window positions', cb_save_window_pos.Checked);
        reg.WriteBool('Show main menu', cb_show_main_menu.Checked);
        reg.WriteBool('Get process icons', cb_process_icons.Checked);
        get_process_icons := cb_process_icons.Checked;

        reg.WriteBool('Ask to clear list on process opening', cb_ask_to_clear_list_on_open.Checked);
        reg.WriteBool('Pointer appending', cb_old_pointer_add_method.Checked);

        reg.writebool('skip PAGE_NOCACHE', cb_skip_page_nocache.Checked);
        reg.writebool('skip PAGE_WRITECOMBINE', cb_skip_page_writecombine.Checked);
        reg.writebool('Pause when scanning on by default',
          cb_pause_when_scanning_on_by_default.Checked);
        reg.writebool('Save memoryregion scansettings',
          cb_save_memoryregion_scan_settings.Checked);

        reg.WriteInteger('Repeat Delay', repeatDelay);
        Globals.repeatDelay := repeatDelay;

        reg.WriteBool('Hide all windows', frame_hotkey_config.cb_hide_all_windows.Checked);
        reg.WriteBool('Really hide all windows', temphideall);

        {$ifndef net}
        setlength(donthidelist, length(tempdonthidelist));
        for i := 0 to length(tempdonthidelist) - 1 do
        begin
          donthidelist[i] := tempdonthidelist[i];
          reg.writestring('Do not hide ' + IntToStr(i), tempdonthidelist[i]);
        end;

        reg.writestring('Do not hide ' + IntToStr(length(tempdonthidelist)), '');
        reg.WriteBool('MEM_PRIVATE', cb_mem_private.Checked);
        reg.WriteBool('MEM_IMAGE', cb_mem_image.Checked);
        reg.WriteBool('MEM_MAPPED', cb_mem_mapped.Checked);
        onlyfront := not temphideall;

        reg.WriteBool('SymbolSync', cb_synchronize_symbols.Checked);
        reg.WriteBool('SymbolSync_ClearSymbolsOnNewProcess',
          cb_clear_symbols_on_process_open.Checked);
        reg.WriteBool('SymbolSync_DontDeleteSymbols', cb_dont_delete_symbols.Checked);
        reg.WriteBool('SymbolSync_SynchronizePeriodically', cb_symbol_sync_interval.Checked);
        if cb_symbol_sync_interval.Checked then
          reg.WriteInteger('SymbolSync_SynchronizeInterval', symsynctimer);

        sync_symbols := cb_synchronize_symbols.Checked;
        symsync_clear_symbol_list_when_opening_a_different_process := cb_clear_symbols_on_process_open.Checked;
        symsync_dont_delete_symbols_when_synchronizing := cb_dont_delete_symbols.Checked;

        if cb_symbol_sync_interval.Checked then
        begin
          symsync_Interval := symsynctimer;
          if sync_symbols then
            enable_symbol_sync_thread
          else
            disable_symbol_sync_thread;
        end
        else
          disable_symbol_sync_thread;

        if frm_module_safety <> nil then
        begin
          if ModuleList <> nil then
            freememandnil(ModuleList);

          ModuleList := tempmodulelist;
          module_list_size := tempmodulelistsize;
          tempmodulelist := nil;
          deny_list := tempdenylist;
          deny_list_global := tempdenylistglobal;

          reg.
          {$ifdef windows}
WriteBinaryData
          {$else}
            WriteString
          {$endif}
          ('Module List',
            {$ifndef windows}
            bintohexs(
            {$endif}
            ModuleList^, module_list_size)
          {$ifndef windows}
            )
          {$endif}
          ;

          reg.writeInteger('modulelistsize', module_list_size);
          reg.WriteBool('Global Denylist', deny_list_global);
          reg.WriteBool('ModuleList as Denylist', deny_list);
        end;

        try
          reg.WriteInteger('hotkey poll interval', StrToInt(
            frame_hotkey_config.edt_keypoll_interval.Text));
          hotkey_poll_interval := StrToInt(frame_hotkey_config.edt_keypoll_interval.Text);
        except
          raise Exception.Create(Format(rs_the_value_for_the_keypoll_interval_is_invalid,
            [frame_hotkey_config.edt_keypoll_interval.Text]));
        end;

        try
          reg.WriteInteger('Time between hotkeypress', StrToInt(
            frame_hotkey_config.edt_hotkey_delay.Text));
          hotkey_idletime := StrToInt(frame_hotkey_config.edt_hotkey_delay.Text);
        except
          raise Exception.Create(Format(
            rs_the_value_for_the_wait_between_hotkey_presses_is_invalid,
            [frame_hotkey_config.edt_hotkey_delay.Text]));
        end;

        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Attach to foregroundprocess Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[0][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Show ' + strDebloatEngine + ' Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[1][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Pause process Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[2][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Toggle speedhack Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[3][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;

        reg.
        {$ifdef windows}
WriteFloat
        {$else}
          WriteString
        {$endif}
        ('Speedhack 1 speed',
          {$ifndef windows}
          FloatToStr(
          {$endif}
          frame_hotkey_config.newspeedhackspeed1.speed
          {$ifndef windows}
          )
          {$endif}
          );
        reg.WriteBool('Speedhack 1 disablewhenreleased',
          frame_hotkey_config.newspeedhackspeed1.disablewhenreleased);
        reg.
        {$ifdef windows}
WriteFloat
        {$else}
          WriteString
        {$endif}
        ('Speedhack 2 speed',
          {$ifndef windows}
          FloatToStr(
          {$endif}
          frame_hotkey_config.newspeedhackspeed2.speed
          {$ifndef windows}
          )
          {$endif}
          );
        reg.WriteBool('Speedhack 2 disablewhenreleased',
          frame_hotkey_config.newspeedhackspeed2.disablewhenreleased);
        reg.
        {$ifdef windows}
WriteFloat
        {$else}
          WriteString
        {$endif}
        ('Speedhack 3 speed',
          {$ifndef windows}
          FloatToStr(
          {$endif}
          frame_hotkey_config.newspeedhackspeed3.speed
          {$ifndef windows}
          )
          {$endif}
          );
        reg.WriteBool('Speedhack 3 disablewhenreleased',
          frame_hotkey_config.newspeedhackspeed3.disablewhenreleased);
        reg.
        {$ifdef windows}
WriteFloat
        {$else}
          WriteString
        {$endif}
        ('Speedhack 4 speed',
          {$ifndef windows}
          FloatToStr(
          {$endif}
          frame_hotkey_config.newspeedhackspeed4.speed
          {$ifndef windows}
          )
          {$endif}
          );
        reg.WriteBool('Speedhack 4 disablewhenreleased',
          frame_hotkey_config.newspeedhackspeed4.disablewhenreleased);
        reg.
        {$ifdef windows}
WriteFloat
        {$else}
          WriteString
        {$endif}
        ('Speedhack 5 speed',
          {$ifndef windows}
          FloatToStr(
          {$endif}
          frame_hotkey_config.newspeedhackspeed5.speed
          {$ifndef windows}
          )
          {$endif}
          );
        reg.WriteBool('Speedhack 5 disablewhenreleased',
          frame_hotkey_config.newspeedhackspeed5.disablewhenreleased);

        mainunit2.speedhackspeed1 := frame_hotkey_config.newspeedhackspeed1;
        mainunit2.speedhackspeed2 := frame_hotkey_config.newspeedhackspeed2;
        mainunit2.speedhackspeed3 := frame_hotkey_config.newspeedhackspeed3;
        mainunit2.speedhackspeed4 := frame_hotkey_config.newspeedhackspeed4;
        mainunit2.speedhackspeed5 := frame_hotkey_config.newspeedhackspeed5;

        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Set Speedhack speed 1 Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[4][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Set Speedhack speed 2 Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[5][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Set Speedhack speed 3 Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[6][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Set Speedhack speed 4 Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[7][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Set Speedhack speed 5 Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[8][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;

        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Increase Speedhack speed',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[9][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteFloat
        {$else}
          WriteString
        {$endif}
        ('Increase Speedhack delta',
          {$ifndef windows}
          FloatToStr(
          {$endif}
          frame_hotkey_config.speedupdelta
          {$ifndef windows}
          )
          {$endif}
          );

        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Decrease Speedhack speed',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[10][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteFloat
        {$else}
          WriteString
        {$endif}
        ('Decrease Speedhack delta',
          {$ifndef windows}
          FloatToStr(
          {$endif}
          frame_hotkey_config.slowdowndelta
          {$ifndef windows}
          )
          {$endif}
          );

        mainunit2.speedupdelta := frame_hotkey_config.speedupdelta;
        mainunit2.slowdowndelta := frame_hotkey_config.slowdowndelta;

        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Binary Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[11][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Byte Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[12][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('2 Bytes Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[13][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('4 Bytes Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[14][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('8 Bytes Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[15][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Float Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[16][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Double Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[17][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Text Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[18][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Array of Byte Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[19][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('New Scan Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[20][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('New Scan-Exact Value',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[21][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Unknown Initial Value Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[22][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Next Scan-Exact Value',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[23][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Increased Value Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[24][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Decreased Value Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[25][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Changed Value Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[26][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Unchanged Value Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[27][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Same as first scan Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[28][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;

        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Undo Last scan Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[29][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Cancel scan Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[30][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;
        reg.
        {$ifdef windows}
WriteBinaryData
        {$else}
          WriteString
        {$endif}
        ('Debug->Run Hotkey',
          {$ifndef windows}
          bintohexs(
          {$endif}
          frame_hotkey_config.newhotkeys[31][0], 10)
        {$ifndef windows}
          )
        {$endif}
        ;

        for i := 0 to cehotkeycount - 1 do
        begin
          found := False;

          for j := 0 to length(hotkeythread.hotkeylist) - 1 do
          begin
            if (hotkeythread.hotkeylist[j].id = i) and (hotkeythread.hotkeylist[j].handler2) then
            begin

              hotkeythread.hotkeylist[j].keys := frame_hotkey_config.newhotkeys[i];
              found := True;
              break;
            end;
          end;

          if not found then
          begin
            j := length(hotkeythread.hotkeylist);
            setlength(hotkeythread.hotkeylist, j + 1);
            hotkeythread.hotkeylist[j].keys := frame_hotkey_config.newhotkeys[i];
            hotkeythread.hotkeylist[j].windowtonotify := mainform.Handle;
            hotkeythread.hotkeylist[j].id := i;
            hotkeythread.hotkeylist[j].handler2 := True;
          end;

          check_key_combo(frame_hotkey_config.newhotkeys[i]);
        end;

        {$endif}
        dontusetempdir := cb_dontusetempdir.Checked;
        tempdiralternative := trim(edt_temp_scan_folder.Text);

        tempdiralternative := IncludeTrailingPathDelimiter(tempdiralternative);

        reg.WriteBool('Don''t use tempdir', dontusetempdir);
        reg.WriteString('Scanfolder', tempdiralternative);

        reg.WriteBool('Use dbk32 QueryMemoryRegionEx', cb_kernel_query_memory_region.Checked);
        reg.WriteBool('Use dbk32 ReadWriteProcessMemory',
          cb_kernel_read_write_process_memory.Checked);
        reg.WriteBool('Use dbk32 OpenProcess', cb_kernel_open_process.Checked);

        reg.WriteBool('Use Processwatcher', cb_process_watcher.Checked);
        reg.WriteBool('Use Anormal Debugger', cb_use_anormal_debugger.Checked);
        if cb_anormal_show_ntdll <> nil then
          reg.WriteBool('Anormal Show Ntdll Noise', cb_anormal_show_ntdll.Checked);
        reg.WriteBool('Use VEH Debugger', cb_use_veh_debugger.Checked);
        reg.WriteBool('VEH Real context on thread creation event',
          cb_veh_real_context_on_thread_creation.Checked);
        veh_real_context_on_thread_creation := cb_veh_real_context_on_thread_creation.Checked;
        reg.WriteBool('Use Windows Debugger', cb_use_windows_debugger.Checked);
        reg.WriteBool('Use Global Debug Routines', cb_global_debug.Checked);
        reg.WriteBool('Use DEENGVM Debugger', cb_use_deengvm_debugger.Checked);
        reg.WriteBool('Use GDBServer Debugger', cb_use_gdb_server.Checked);

        {$ifdef darwin}
        reg.writeBool('UseRosettaDebugserver', cb_use_rosetta_debugserver.checked);
        reg.writeBool('AttachDebuggerToRosettaOnProcessOpen', cb_attach_debugger_to_rosetta_on_process_open.checked);
        reg.writeBool('AskToAttachToRosetta', cb_ask_to_attach_to_rosetta.checked);
        reg.WriteString('RosettaDebugserverLaunchCommand',edt_rosetta_debugserver_launch_command.text);
        reg.WriteString('RosettaDebugserverPort',edt_rosetta_debugserver_port.text);
        if (current_debugger_interface is tgdb_server_debugger_interface) and isProcessTranslated(processid) then
          gdb_write_process_memory_code_only:=true;
{$endif}

        reg.writeBool('DEENGVMBP Trigger COW', cb_deengvm_debug_trigger_cow.Checked);
        reg.writeBool('DEENGVMBP This Process Only',
          cb_deengvm_debug_targeted_process_only.Checked);
        reg.writeBool('DEENGVMBP Kernelmode', cb_deengvm_debug_kernelmode_breaks.Checked);

        deengvmbp_options.trigger_cow := cb_deengvm_debug_trigger_cow.Checked;
        deengvmbp_options.targeted_process_only := cb_deengvm_debug_targeted_process_only.Checked;
        deengvmbp_options.kernelmode_breaks := cb_deengvm_debug_kernelmode_breaks.Checked;

        waitafterguiupdate := cb_wait_after_gui_update.Checked;
        reg.WriteBool('Wait After Gui Update', waitafterguiupdate);

        {$ifdef darwin}
        reg.WriteBool('Use TaskLevel debugger', rb_mac_debug_task_level.checked);

        useTaskLevelDebug:=rb_mac_debug_task_level.checked;
{$endif}

        if mi_unexpected_breakpoints_ignore.Checked then i := 0;
        if mi_unexpected_breakpoints_break.Checked then i := 1;
        if mi_unexpected_breakpoints_break_when_inside_region.Checked then i := 2;

        reg.WriteInteger('Unexpected Breakpoint Behaviour', i);

        if unexpected_exception_handler_changed then
        begin
          case i of
            0: unexpected_exception_action := uea_ignore;
            1: unexpected_exception_action := uea_break;
            2: unexpected_exception_action := uea_break_if_in_region;
          end;
        end;

        if (not reg.ValueExists('Add Allocated Memory As Watched')) or
          (reg.ReadBool('Add Allocated Memory As Watched') <> cb_allocs_add_to_watched_regions.Checked) then
          allocs_add_to_unexpected_exception_list := cb_allocs_add_to_watched_regions.Checked;

        reg.WriteBool('Add Allocated Memory As Watched', cb_allocs_add_to_watched_regions.Checked);

        unrandomizersettings.defaultreturn := StrToInt(edt_default.Text);
        unrandomizersettings.incremental := cb_incremental.Checked;
        reg.WriteInteger('Unrandomizer: default value', unrandomizersettings.defaultreturn);
        reg.WriteBool('Unrandomizer: incremental', unrandomizersettings.incremental);

        reg.writebool('Show tools menu', cb_show_tools.Checked);
        mainform.ools1.Visible := cb_show_tools.Checked;

        reg.writebool('WriteLogging', cb_write_logging_on.Checked);
        reg.WriteInteger('WriteLoggingSize', write_log_size);

        log_writes := cb_write_logging_on.Checked;
        set_max_write_log_size(write_log_size);

        reg.WriteBool('Show Language MenuItem', cb_show_language_menu_item.Checked);
        MainForm.mi_languages.Visible := cb_show_language_menu_item.Checked and
          (lb_languages.Count > 1);

        reg.WriteBool('DPI Aware', cb_dpi_aware.Checked);
        reg.writebool('Override Default Font', cb_override_default_font.Checked);

        reg.writebool('Never Change Protection', cb_never_change_protection.Checked);
        skip_virtual_protect_ex := cb_never_change_protection.Checked;

        reg.writebool('Always Force Load', cb_always_force_load.Checked);
        alwaysforceload := cb_always_force_load.Checked;

        {$ifdef privatebuild}
        reg.WriteBool('DoNotOpenProcessHandles', cb_dont_open_handle.Checked);
        DoNotOpenProcessHandles:=cb_dont_open_handle.Checked;

        reg.WriteBool('ProcessWatcherOpensHandles', cb_process_watcher_opens_handles.Checked);
        ProcessWatcherOpensHandles:=cb_process_watcher_opens_handles.Checked;

        reg.WriteBool('ProcessWatcherOpensHandles', cb_process_watcher_opens_handles.Checked);

        reg.WriteBool('useapctoinjectdll', cb_inject_dll_with_apc.Checked);
        use_ap_cto_inject_dll:=cb_inject_dll_with_apc.checked;
{$else}
        use_ap_cto_inject_dll := False;
        {$endif}

        reg.WriteBool('Always Sign Table', cb_always_sign_table.Checked);
        reg.WriteBool('Always Ask For Password', cb_always_ask_for_password.Checked);

        reg.WriteBool('collectgarbage passive', cb_lua_passive_garbage_collection.Checked);
        reg.WriteBool('collectgarbage active', cb_lua_garbage_collect_all.Checked);
        reg.WriteInteger('collectgarbage timer', collectgarbagetimer);
        reg.WriteBool('collectgarbage only when bigger', cb_lua_only_collect_when_larger.Checked);
        reg.WriteInteger('collectgarbage minsize', collectgarbageminimumsize);

        reg.WriteBool('use thread to freeze', cb_use_thread_for_freeze.Checked);

        mainform.freeze_timer.Interval := freeze_interval;
        mainForm.UseThreadToFreeze := cb_use_thread_for_freeze.Checked;

        if cb_override_default_font.Checked then
        begin
          if reg.OpenKey('\Software\' + strDebloatEngine + '\Font', True) then
            save_font_to_registry(font_dialog1.Font, reg);
        end;

      end
      else
        messagedlg(rs_failure_to_open_registry, mtError, [mbOK], 0);

      if cb_lua_garbage_collect_all.Checked then
      begin
        mainform.t_lua_gc_active.interval := collectgarbagetimer * 1000;

        if cb_lua_only_collect_when_larger.Checked then
          luagc_min_size := collectgarbageminimumsize
        else
          luagc_min_size := 0;
      end;
      mainform.t_lua_gc_active.Enabled := cb_lua_garbage_collect_all.Checked;
      mainform.t_lua_gc_passive.Enabled := cb_lua_passive_garbage_collection.Checked;

      {$ifndef net}

      reg.DeleteKey('\Software\' + strDebloatEngine + '\Tools');
      if Reg.OpenKey('\Software\' + strDebloatEngine + '\Tools', True) then
      begin
        for i := 0 to lv_tools.Items.Count - 1 do
        begin
          reg.WriteString(format('%.8x A', [i]), lv_tools.Items[i].Caption);
          reg.WriteString(format('%.8x B', [i]), lv_tools.Items[i].subitems[0]);
          reg.WriteInteger(format('%.8x C', [i]), ptrUint(lv_tools.Items[i].Data));
        end;
      end;
      update_tools_menu;

      for i := 0 to deletedmodules.Count - 1 do
      begin
        j := pluginhandler.get_plugin_id(deletedmodules[i]);
        if j <> -1 then
          pluginhandler.DisablePlugin(j);
      end;

      reg.DeleteKey('\Software\' + strDebloatEngine + '\Plugins' + cpu);
      if Reg.OpenKey('\Software\' + strDebloatEngine + '\Plugins' + cpu, True) then
      begin
        for i := 0 to clb_plugins.Count - 1 do
        begin
          dllpath := Tpathspecifier(clb_plugins.Items.Objects[i]);

          reg.WriteString(format('%.8x A', [i]), dllpath.path);
          reg.WriteBool(format('%.8x B', [i]), clb_plugins.Checked[i]);
        end;
      end;

      for i := 0 to clb_plugins.Count - 1 do
      begin
        dllpath := Tpathspecifier(clb_plugins.Items.Objects[i]);
        if dllpath <> nil then
        begin

          j := pluginhandler.get_plugin_id(dllpath.path);

          if j = -1 then
            j := pluginhandler.load_plugin(dllpath.path);

          if clb_plugins.Checked[i] then
          begin

            pluginhandler.enable_plugin(j);
          end
          else
            pluginhandler.DisablePlugin(j);
        end;
      end;
      {$endif}

    finally
      reg.CloseKey;
      reg.Free;
    end;

    set_associations;

    {$ifndef net}
    mainform.UpdateTimer.Interval := updateinterval;
    {$else}
    mainform.UpdateTimer.Interval:=networkupdateinterval;
{$endif}

    saved_stack_size := stacksize;

    Skip_PAGE_NOCACHE := cb_skip_page_nocache.Checked;
    Skip_PAGE_WRITECOMBINE := cb_skip_page_writecombine.Checked;

    {$ifndef net}
    Scan_MEM_PRIVATE := cb_mem_private.Checked;
    Scan_MEM_IMAGE := cb_mem_image.Checked;
    Scan_MEM_MAPPED := cb_mem_mapped.Checked;
    {$endif}

    if rb_debug_as_breakpoint.Checked then
      prefered_breakpoint_method := bpm_debug_register
    else
    if rb_int3_as_breakpoint.Checked then
      prefered_breakpoint_method := bpm_int3
    else
    if rb_page_exceptions.Checked then
      prefered_breakpoint_method := bpm_exception;

    laststate_popup_hide := tempstate_popup_hide;
    lastpopupmodifier := temppopupmodifier;
    laststate_pause := tempstate_pause;
    last_pausemodifier := temp_pausemodifier;
    laststate_speedhack := tempstate_speedhack;
    last_speedhackmodifier := temp_speedhackmodifier;

    mainform.autoattachlist.DelimitedText := form_settings.edit_auto_attach.Text;

    if cb_show_main_menu.Checked then
      mainform.Menu := mainform.MainMenu1
    else
      mainform.Menu := nil;

    modalresult := mrOk;

  except
    on e: Exception do
      MessageDlg(e.message, mtError, [mbOK], 0);
  end;

end;

procedure tform_settings.btn_make_kernel_debug_possible_click(Sender: TObject);
var
  reg: TRegistry;
begin
  if not requiresAdmin('Registry access to system config data') then exit;

  if messagedlg(rs_spectre_warning, mtWarning, [mbYes, mbNo], 0, mbNo) = mrYes then
  begin
    reg := tregistry.Create;
    try
      Reg.RootKey := HKEY_LOCAL_MACHINE;
      if Reg.OpenKey('\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management',
        False) then
      begin
        reg.WriteInteger('FeatureSettingsOverride', 3);
        reg.WriteInteger('FeatureSettingsOverrideMask', 3);

        messagedlg(rs_spectre_registry_changed, mtInformation, [mbOK], 0);
      end
      else
        messagedlg(rs_fail_mm_registry, mtError, [mbOK], 0);

    finally
      reg.Free;
    end;

  end;
end;

procedure tform_settings.btn_cancel_click(Sender: TObject);
begin

end;

procedure tform_settings.btn_restore_kernel_protection_click(Sender: TObject);
var
  reg: TRegistry;
begin
  if not requiresAdmin('Registry access to system config data') then exit;

  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_LOCAL_MACHINE;
    if Reg.OpenKey('\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management',
      False) then
    begin
      if reg.ValueExists('FeatureSettingsOverride') then
        reg.DeleteValue('FeatureSettingsOverride');

      if reg.ValueExists('FeatureSettingsOverrideMask') then
        reg.DeleteValue('FeatureSettingsOverrideMask');

      messagedlg(rs_spectre_restore, mtInformation, [mbOK], 0);
    end
    else
      messagedlg(rs_fail_mm_registry, mtError, [mbOK], 0);
  finally
    reg.Free;
  end;
end;

procedure tform_settings.btn_set_font_click(Sender: TObject);
begin
  if font_dialog1.Execute then
  begin
    cb_override_default_font.Font.Assign(font_dialog1.Font);
    btn_set_font.Font.Assign(font_dialog1.Font);
  end;
end;

procedure tform_settings.btn_select_language_click(Sender: TObject);
var
  l: t_language_entry;
  prefered_language: string;
  ini: TIniFile;
  old: string;

  settingsvis: boolean;
  index: integer;
begin
  index := lb_languages.ItemIndex;

  if index <> -1 then
  begin
    l := t_language_entry(lb_languages.Items.Objects[index]);
    if l <> nil then
      prefered_language := l.foldername
    else
      prefered_language := '*';

    try
      ini := TIniFile.Create(debloat_engine_dir +
        {$ifdef darwin}
'..'+DirectorySeparator+
        {$endif}
        'Languages' + DirectorySeparator + 'language.ini');
      try
        old := ini.ReadString('Language', 'PreferedLanguage', '');
        ini.WriteString('Language', 'PreferedLanguage', prefered_language);
        has_set_new_language := True;
        new_language := prefered_language;

        scan_for_languages;

        do_translation;

        if uppercase(old) <> uppercase(prefered_language) then
          MessageDlg(rs_new_language_set, rs_restart_ce, mtInformation, [mbOK], 0);

      finally
        ini.Free;
      end;
    except
    end;
  end;
end;

procedure tform_settings.cb_ask_if_table_has_luascript_change(Sender: TObject);
begin

end;

procedure tform_settings.cb_attach_debugger_to_rosetta_on_process_open_change(Sender: TObject);
begin
  cb_ask_to_attach_to_rosetta.Enabled := cb_attach_debugger_to_rosetta_on_process_open.Checked;
end;

procedure tform_settings.cb_dontusetempdir_change(Sender: TObject);
begin
  label2.Enabled := cb_dontusetempdir.Checked;
  edt_temp_scan_folder.Enabled := cb_dontusetempdir.Checked;
  loadButton.Enabled := cb_dontusetempdir.Checked;
end;

procedure tform_settings.cb_debugger_interface_change(Sender: TObject);
begin
  if (pc_debug_config = nil) or (rb_int3_as_breakpoint = nil) or (rb_page_exceptions = nil) or
    (True) then
    exit;
  rb_int3_as_breakpoint.Enabled := not False;

  if cb_use_anormal_debugger.Checked then
    pc_debug_config.ActivePageIndex := 1
  else
  if False then
  begin
    rb_debug_as_breakpoint.Checked := True;
    pc_debug_config.ActivePageIndex := 2;

    if Sender <> nil then
    try
      ForceLoadDriverViaKdmapper;
    except
      on e: Exception do
        OutputDebugString(PChar('ForceLoadDriverViaKdmapper raised: ' + e.Message));
    end;
  end
  else
  if cb_use_mac_debugger.Checked then
  begin
    pc_debug_config.ActivePageIndex := 3;
    pc_debug_config.TabIndex := 3;
  end
  else
  if cb_use_deengvm_debugger.Checked then
  begin
    pc_debug_config.ActivePageIndex := 4;
    pc_debug_config.TabIndex := 4;
    if Sender <> nil then
    try
      ForceLoadDriverViaKdmapper;
    except
      on e: Exception do
        OutputDebugString(PChar('ForceLoadDriverViaKdmapper raised: ' + e.Message));
    end;
  end;

  rb_page_exceptions.Enabled := not False;
  if rb_page_exceptions.Checked and not rb_page_exceptions.Enabled then
    rb_debug_as_breakpoint.Checked := True;
end;

procedure tform_settings.cb_gdb_write_code2_change(Sender: TObject);
begin
  cb_gdb_write_code.OnChange := nil;
  cb_gdb_write_code.Checked := cb_gdb_write_code2.Checked;
  cb_gdb_write_code.OnChange := cb_gdb_write_code_change;
end;

procedure tform_settings.cb_gdb_write_code_change(Sender: TObject);
begin
  cb_gdb_write_code2.OnChange := nil;
  cb_gdb_write_code2.Checked := cb_gdb_write_code.Checked;
  cb_gdb_write_code2.OnChange := cb_gdb_write_code2_change;
end;

procedure tform_settings.cb_kernel_open_process_change(Sender: TObject);
begin
  cb_dont_open_handle.Enabled := cb_kernel_open_process.Checked;
end;

procedure tform_settings.cb_kernel_query_memory_region_change(Sender: TObject);
begin

end;

procedure tform_settings.cb_launch_gdb_server_change(Sender: TObject);
begin
  Label26.Enabled := cb_launch_gdb_server.Checked;
  edt_gdb_server_command.Enabled := cb_launch_gdb_server.Checked;
  edt_gdb_port.Enabled := cb_launch_gdb_server.Checked;
  Label27.Enabled := cb_launch_gdb_server.Checked;
end;

procedure tform_settings.cb_override_default_font_change(Sender: TObject);
begin
  btn_set_font.Enabled := cb_override_default_font.Checked;
end;

procedure tform_settings.cb_process_watcher_change(Sender: TObject);
begin
  cb_process_watcher_opens_handles.Enabled := cb_process_watcher.Checked;
end;

procedure tform_settings.cb_synchronize_symbols_change(Sender: TObject);
begin
  cb_symbol_sync_interval.Enabled := cb_synchronize_symbols.Checked;
  cb_clear_symbols_on_process_open.Enabled := cb_synchronize_symbols.Checked;
  cb_dont_delete_symbols.Enabled := cb_synchronize_symbols.Checked;
end;

procedure tform_settings.cb_use_intel_pt_change(Sender: TObject);
begin
  cb_record_ipt_for_find_what_routines.Visible := cb_use_intel_pt.Checked;
  lbl_max_ipt_size.Visible := cb_use_intel_pt.Checked;
  cb_ipt_trace_size.Visible := cb_use_intel_pt.Checked;

  cb_hide_ipt_capability.Visible := not cb_use_intel_pt.Checked;
end;

procedure tform_settings.cb_use_lldb_for_mac_change(Sender: TObject);
begin

end;

procedure tform_settings.cb_use_rosetta_debugserver_change(Sender: TObject);
begin
  cb_attach_debugger_to_rosetta_on_process_open.Enabled := cb_use_rosetta_debugserver.Checked;
  cb_ask_to_attach_to_rosetta.Enabled := cb_use_rosetta_debugserver.Checked;
  lbl_rosetta_launch_command.Enabled := cb_use_rosetta_debugserver.Checked;
  lbl_rosetta_port.Enabled := cb_use_rosetta_debugserver.Checked;
  edt_rosetta_debugserver_launch_command.Enabled := cb_use_rosetta_debugserver.Checked;
  edt_rosetta_debugserver_port.Enabled := cb_use_rosetta_debugserver.Checked;
  cb_gdb_write_code2.Enabled := cb_use_rosetta_debugserver.Checked;
end;

procedure tform_settings.cb_write_logging_on_change(Sender: TObject);
begin
  label8.Enabled := cb_write_logging_on.Checked;
  edt_write_log_size.Enabled := cb_write_logging_on.Checked;
end;

procedure tform_settings.check_box1_change(Sender: TObject);
begin
  prevent_debugger_detection := checkbox1.Checked;
end;

procedure tform_settings.cb_anormal_show_ntdll_change(Sender: TObject);
begin
  if cb_anormal_show_ntdll = nil then Exit;
  anormalusermodedebuggerinterface.anormal_show_ntdll_noise := cb_anormal_show_ntdll.Checked;
end;

procedure tform_settings.cb_record_ipt_for_find_what_routines_change(Sender: TObject);
begin

end;

procedure tform_settings.edit_buf_size_key_press(Sender: TObject; var Key: char);
begin
  decimal(key);
end;

procedure tform_settings.default1_click(Sender: TObject);
begin
  edit_bufsize.Text := '512';
end;

procedure tform_settings.FormChangeBounds(Sender: TObject);
var
  off: integer;
begin
  OnChangeBounds := nil;
  if top < 0 then
  begin
    position := poDesigned;
    if Height > screen.WorkAreaHeight then
      Height := screen.WorkAreaHeight;

    top := 0;
  end;
  OnChangeBounds := FormChangeBounds;
end;

procedure tform_settings.FormDestroy(Sender: TObject);
begin
  form_settings := nil;
  if has_been_shown then
    SaveFormPosition(self);
end;

{$ifdef darwin}
procedure tform_settings.fix_upside_down_treeview_timer(sender: TObject);
begin

  tv_menu_selection.Showroot:=true;
  tv_menu_selection.Showroot:=false;

  ttimer(sender).free;
end;

procedure tform_settings.fix_upside_down_treeview;
var t: TTimer;
begin
  t:=ttimer.create(self);
  t.Interval:=1;
  t.OnTimer:=fix_upside_down_treeview_timer;
end;

{$endif}

procedure tform_settings.FormShow(Sender: TObject);

  function check_association(ext: string): boolean;
  var
    reg: TRegistry;
    temp: string;
  begin
    reg := TRegistry.Create;
    reg.RootKey := HKEY_CLASSES_ROOT;
    reg.LazyWrite := False;

    try
      reg.OpenKey(ext + '\shell\open\command', False);
    except
      Result := False;
      reg.Free;
      exit;
    end;

    temp := reg.ReadString('');
    if temp <> application.ExeName + ' "%1"' then
    begin
      Result := False;
      reg.CloseKey;
      reg.Free;
      exit;
    end;

    Result := True;
  end;

var
  reg: TRegistry;
  i, j: integer;
  m: dword;

  fd: TFontData;
begin
  has_been_shown := True;
  {$ifdef darwin}
  fix_upside_down_treeview;
{$endif}

  tempstate_popup_hide := laststate_popup_hide;
  temppopupmodifier := lastpopupmodifier;
  tempstate_pause := laststate_pause;
  temp_pausemodifier := last_pausemodifier;
  tempstate_speedhack := laststate_speedhack;
  temp_speedhackmodifier := last_speedhackmodifier;

  {$ifndef net}
  setlength(tempdonthidelist, length(donthidelist));
  for i := 0 to length(donthidelist) - 1 do
    tempdonthidelist[i] := donthidelist[i];
  {$endif net}

  label1.Enabled := not mainform.btn_next_scan.Enabled;
  edit_bufsize.Enabled := not mainform.btn_next_scan.Enabled;

  ZeroMemory(@frame_hotkey_config.newhotkeys, cehotkeycount * sizeof(t_key_combo));

  for i := 0 to length(hotkeythread.hotkeylist) - 1 do
    if hotkeythread.hotkeylist[i].handler2 and inrange(hotkeythread.hotkeylist[i].id,
      0, cehotkeycount - 1) then
    begin
      if hotkeythread.hotkeylist[i].keys[0] <> 0 then
        frame_hotkey_config.newhotkeys[hotkeythread.hotkeylist[i].id] :=
          hotkeythread.hotkeylist[i].keys;
    end;

  frame_hotkey_config.newspeedhackspeed1 := speedhackspeed1;
  frame_hotkey_config.newspeedhackspeed2 := speedhackspeed2;
  frame_hotkey_config.newspeedhackspeed3 := speedhackspeed3;
  frame_hotkey_config.newspeedhackspeed4 := speedhackspeed4;
  frame_hotkey_config.newspeedhackspeed5 := speedhackspeed5;

  frame_hotkey_config.speedupdelta := speedupdelta;
  frame_hotkey_config.slowdowndelta := slowdowndelta;

  cb_debugger_interface_change(nil);

  cb_veh_real_context_on_thread_creation.AutoSize := False;
  cb_veh_real_context_on_thread_creation.AutoSize := True;

  j := tv_menu_selection.Width;
  for i := 0 to tv_menu_selection.Items.Count - 1 do
    j := max(j, tv_menu_selection.Canvas.TextWidth(' ' + tv_menu_selection.Items[i].Text + ' ') +
      tv_menu_selection.BorderWidth + tv_menu_selection.Indent * 2);

  tv_menu_selection.Width := j;

  {$ifdef windows}
  if WindowsVersion>=wvVista then
    m:=sendmessage(edt_stack_size.Handle, EM_GETMARGINS, 0,0)
  else
{$endif}
  m := 0;

  i := max(edt_stack_size.ClientWidth, canvas.TextWidth('4096') + (m shr 16) + (m and $ffff));
  edt_stack_size.clientwidth := i;

  i := max(edt_lua_collect_timer.ClientWidth, canvas.TextWidth('64 ') + (m shr 16) + (m and $ffff));
  edt_lua_collect_timer.clientWidth := i;

  i := max(edt_lua_collect_timer.ClientWidth, canvas.TextWidth('256 ') + (m shr 16) + (m and $ffff));
  edt_lua_min_collect_size.clientWidth := i;

  autosize := False;

  if font_dialog1.Font.Height = 0 then
  begin

    fd := GetFontData(font.handle);

    font_dialog1.Font.Height := fd.Height;
    font_dialog1.Font.Pitch := fd.Pitch;
    font_dialog1.Font.Style := fd.Style;
    font_dialog1.Font.CharSet := fd.CharSet;
    font_dialog1.Font.Quality := fd.Quality;
    font_dialog1.Font.Name := fd.Name;
    font_dialog1.Font.Orientation := fd.Orientation;
    font_dialog1.Font.color := font.color;

  end;

  unexpected_exception_handler_changed := False;

  DPIHelper.adjust_combobox_size(cb_ipt_trace_size, canvas);

end;

procedure tform_settings.cb_show_disassembler_click(Sender: TObject);
begin

end;

procedure tform_settings.label3_click(Sender: TObject);
begin

end;

procedure tform_settings.load_button_click(Sender: TObject);
begin
  if SelectDirectoryDialog1.Execute then
    edt_temp_scan_folder.Text := SelectDirectoryDialog1.FileName;
end;

procedure tform_settings.MenuItem1Click(Sender: TObject);
begin
  scan_for_languages;
end;

procedure tform_settings.mi_unexpected_breakpoints_option_change(Sender: TObject);
begin
  unexpected_exception_handler_changed := True;
end;

procedure tform_settings.panel3_click(Sender: TObject);
begin

end;

procedure tform_settings.panel3_resize(Sender: TObject);
begin
  spb_down.top := panel4.top - spb_down.Height;
end;

procedure tform_settings.pc_setting_change(Sender: TObject);
begin

end;

procedure tform_settings.rb_int3_as_breakpoint_change(Sender: TObject);
begin

end;

procedure tform_settings.replacewithnops_click(Sender: TObject);
begin
  askforreplacewithnops.Enabled := replacewithnops.Checked;
end;

procedure tform_settings.check_box1_click(Sender: TObject);
begin

end;

procedure tform_settings.check_box2_click(Sender: TObject);
begin

end;

procedure tform_settings.cb_updatefound_list_click(Sender: TObject);
begin
  if cb_updatefound_list.Checked then
  begin
    label18.Enabled := True;
    edit_updatefound_interval.Enabled := True;
    Label19.Enabled := True;
  end
  else
  begin
    label18.Enabled := False;
    edit_updatefound_interval.Enabled := False;
    Label19.Enabled := False;
  end;
end;

procedure tform_settings.about_label_click(Sender: TObject);
begin
  with tabout.Create(self) do
  begin
    showmodal;
    Free;
  end;

end;

procedure tform_settings.cb_hide_all_windows_click(Sender: TObject);
begin
  frame_hotkey_config.btn_exclude_processes.Enabled :=
    frame_hotkey_config.cb_hide_all_windows.Checked;
end;

procedure tform_settings.cleanup_language_list;
var
  i: integer;
  e: t_language_entry;
begin
  for i := 0 to lb_languages.Count - 1 do
  begin
    e := t_language_entry(lb_languages.Items.Objects[i]);
    if e <> nil then
      e.Free;
    lb_languages.Items.Objects[i] := nil;
  end;

  lb_languages.Clear;

  for i := mainform.mi_languages.Count - 1 downto 0 do
    mainform.mi_languages.Items[i].Free;
end;

procedure tform_settings.scan_for_languages;
var
  i: integer;
  index: integer;
  f: TStringList;
  n: string;
  e: t_language_entry;
  ini: TIniFile;

  curr: string;
  mi: TMenuItem;
begin
  n := '';
  cleanup_language_list;

  curr := current_translation;
  if has_set_new_language then
  begin
    if new_language <> '*' then
      curr := new_language
    else
      curr := '';
  end;

  if curr = '' then
  begin
    lb_languages.Items.Add('>>English');
    lbl_current_language.Caption := 'English';
  end
  else
    lb_languages.Items.Add('English');

  mi := TMenuItem.Create(mainform.MainMenu1);
  mi.Caption := 'English';
  mi.Tag := 0;
  mi.RadioItem := True;
  if curr = '' then
    mi.Checked := True;
  mi.OnClick := language_menu_item_click;

  mainform.mi_languages.Add(mi);

  f := TStringList.Create;
  {$ifdef darwin}
  OutputDebugString('ScanForLanguages: Looking in '+debloat_engine_dir+{$ifdef darwin}PathDelim+'..'+{$endif}PathDelim+'Languages');
{$endif}
  FindAllDirectories(f, debloat_engine_dir +
    {$ifdef darwin}
PathDelim+'..'+
    {$endif}
    PathDelim + 'Languages', False);

  index := 1;
  for i := 0 to f.Count - 1 do
  begin
    n := f[i];
    if not (fileexists(n + pathsep + 'debloatengine.po') or
      fileexists(n + PathDelim + 'debloatengine-x86_64.po') or
      fileexists(n + PathDelim + 'debloatengine-i386.po')) then
      continue;

    e := t_language_entry.Create;
    e.foldername := ExtractFileName(n);

    if FileExists(f[i] + PathDelim + 'name.txt') then
      n := ReadFileToString(f[i] + PathDelim + 'name.txt')
    else
      n := e.foldername;

    mi := TMenuItem.Create(mainform.MainMenu1);
    mi.Caption := n;
    mi.Tag := index;
    Inc(index);
    mi.RadioItem := True;
    if uppercase(e.foldername) = uppercase(curr) then
    begin
      if (self <> nil) and (lbl_current_language <> nil) then
        lbl_current_language.Caption := n;

      n := '>>' + n;
      mi.Checked := True;
    end;

    mi.OnClick := language_menu_item_click;
    lb_languages.Items.AddObject(n, e);
    mainform.mi_languages.Add(mi);

  end;

  if not tv_menu_selection.Items[6].Visible then
    tv_menu_selection.Items[6].Visible := lb_languages.Count > 1;

  f.Free;
end;

procedure tform_settings.language_menu_item_click(Sender: TObject);
var
  mi: TMenuItem;
begin
  if Sender is TMenuItem then
  begin
    mi := TMenuItem(Sender);
    lb_languages.ItemIndex := mi.Tag;
    btn_select_language.Click;
  end;
end;

procedure tform_settings.FormCreate(Sender: TObject);
var
  i: integer;
  {$ifdef windows}
  os_ver_info: TOSVersionInfo;
{$endif}

  reg: Tregistry;
  v, m: integer;

  kva_shadow_info: dword;
  rl: DWORD;
begin
  tv_menu_selection.Items[0].Data := general_settings;
  tv_menu_selection.Items[1].Data := ts_tools;
  tv_menu_selection.Items[2].Data := ts_symbols;
  tv_menu_selection.Items[3].Data := ts_hotkeys;
  tv_menu_selection.Items[4].Data := Unrandomizer;
  tv_menu_selection.Items[5].Data := scan_settings;
  tv_menu_selection.Items[6].Data := Plugins;
  tv_menu_selection.Items[7].Data := Languages;
  tv_menu_selection.Items[8].Data := self.Assembler;
  tv_menu_selection.Items[9].Data := ts_lua;
  tv_menu_selection.Items[10].Data := Extra;
  tv_menu_selection.Items[11].Data := ts_signing;

  tv_menu_selection.Items[7].Visible := False;
  tv_menu_selection.Items[11].Visible :=
  {$ifdef windows}
can_sign_tables
    {$else}
    False
  {$endif}
  ;

  {$ifdef altname}
  tv_menu_selection.Items[10].Visible:=false;
{$endif}

  pc_setting.ShowTabs := False;

  scan_for_languages;

  combothreadpriority.Items.Clear;
  with combothreadpriority.items do
  begin
    add(rs_idle);
    add(rs_lowest);
    add(rs_lower);
    add(rs_normal);
    add(rs_higher);
    add(rs_highest);
    add(rs_time_critical);
  end;
  combothreadpriority.ItemIndex := 4;

  cb_all_dword.Checked := True;
  cb_all_single.Checked := True;
  cb_all_double.Checked := True;

  with frame_hotkey_config.ListBox1.items do
  begin
    Clear;
    add(rs_attach_to_foreground_process);
    add(rs_popup_hide_debloat_engine);
    add(rs_pause_the_selected_process);
    add(rs_toggle_the_speedhack);
    add(rs_speedhack_speed + ' 1');
    add(rs_speedhack_speed + ' 2');
    add(rs_speedhack_speed + ' 3');
    add(rs_speedhack_speed + ' 4');
    add(rs_speedhack_speed + ' 5');
    add(rs_speedhack_speed + ' +');
    add(rs_speedhack_speed + ' -');
    add(rs_change_type_to + ' ' + rs_binary);
    add(rs_change_type_to + ' ' + rs_byte);
    add(rs_change_type_to + ' ' + rs2_bytes);
    add(rs_change_type_to + ' ' + rs4_bytes);
    add(rs_change_type_to + ' ' + rs8_bytes);
    add(rs_change_type_to + ' ' + rsFloat);
    add(rs_change_type_to + ' ' + rs_double);
    add(rs_change_type_to + ' ' + rsText);
    add(rs_change_type_to + ' ' + rs_array_of_byte);
    add(str_new_scan);
    add(str_new_scan + '-' + strexactvalue);
    add(str_new_scan + '-' + rs_unknown_initial_value);
    add(rs_next_scan + '-' + strexactvalue);
    add(rs_next_scan + '-' + rs_increased_value);
    add(rs_next_scan + '-' + rs_decreased_value);
    add(rs_next_scan + '-' + rs_changed_value);
    add(rs_next_scan + '-' + rs_unchanged_value);
    add(rs_toggle_between_first_last_scan_compare);
    add(rs_undo_last_scan);
    add(rs_cancel_the_current_scan);
    add(rs_debug_run);
  end;

  tv_menu_selection.Items[0].Text := rs_general_settings;
  tv_menu_selection.Items[1].Text := rs_tools;
  tv_menu_selection.Items[2].Text := rs_symbols;
  tv_menu_selection.Items[3].Text := rs_hotkeys;
  tv_menu_selection.Items[4].Text := rs_unrandomizer;
  tv_menu_selection.Items[5].Text := rs_scan_settings;
  tv_menu_selection.Items[6].Text := rs_plugins;
  tv_menu_selection.Items[7].Text := rs_languages;
  tv_menu_selection.Items[8].Text := rs_debugger_options;
  tv_menu_selection.Items[9].Text := rs_lua_options;
  tv_menu_selection.Items[10].Text := rs_extra;
  tv_menu_selection.Items[11].Text := rs_signing;

  about_label.left := about_label.parent.ClientWidth - about_label.Width;
  about_label.top := about_label.parent.clientheight - about_label.Height;

  laststate_popup_hide := vk_next;
  lastpopupmodifier := MOD_CONTROL or MOD_ALT;

  laststate_pause := Ord('P');
  last_pausemodifier := MOD_CONTROL or MOD_ALT;

  laststate_speedhack := Ord('S');
  laststate_speedhack := MOD_CONTROL or MOD_ALT;

  deletedmodules := TStringList.Create;

  if Is64bitOS then
  begin

  end;

  {$ifdef windows}
  cb_use_intel_pt.enabled:=system_supports_intel_pt;
  cb_hide_ipt_capability.visible:=system_supports_intel_pt;
{$else}
  cb_use_intel_pt.Visible := False;
  cb_hide_ipt_capability.Visible := False;
  {$endif}

  {$ifdef windows}
  for i:=0 to pc_setting.PageCount-1 do
    pc_setting.Pages[i].TabVisible:=false;

  pc_setting.ActivePageIndex:=0;

  for i:=0 to pc_debug_config.PageCount-1 do
    pc_debug_config.Pages[i].TabVisible:=false;
{$else}
  pc_debug_config.ShowTabs := False;
  {$endif}

  tv_menu_selection.FullExpand;

  {$ifdef privatebuild}
  cb_dont_open_handle.visible:=true;
  cb_process_watcher_opens_handles.visible:=true;
  cb_inject_dll_with_apc.visible:=true;
{$endif}

  if load_form_position(self) then
    autosize := False;

  {$ifdef darwin}
  cb_use_anormal_debugger.enabled:=false;
  cb_use_anormal_debugger.visible:=false;
  cb_use_veh_debugger.enabled:=false;
  cb_use_veh_debugger.visible:=false;
  cb_use_windows_debugger.enabled:=false;
  cb_use_windows_debugger.visible:=false;

  cb_use_deengvm_debugger.enabled:=false;
  cb_use_deengvm_debugger.visible:=false;
  panel11.visible:=false;

  cb_use_mac_debugger.checked:=true;

{$else}
  cb_use_mac_debugger.Visible := False;
  {$endif}

  pc_setting.ActivePageIndex := 0;
end;

procedure tform_settings.cb_kernel_query_memory_region_click(Sender: TObject);
begin
  if (cb_kernel_query_memory_region.Checked) or (cb_kernel_read_write_process_memory.Checked) then
  begin
    cb_kernel_open_process.Checked := True;
    cb_kernel_open_process.Enabled := False;
  end
  else
    cb_kernel_open_process.Enabled := True;

end;

procedure tform_settings.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  deletedmodules.Clear;
end;

procedure tform_settings.Button4Click(Sender: TObject);
var
  pluginname: string;
  fullpath: Tpathspecifier;
  i: integer;
  s: string;
begin
  {$ifndef net}

  if opendialog1.Execute then
  begin
    s := uppercase(ExtractFileName(opendialog1.FileName));
    for i := 0 to clb_plugins.Count - 1 do
      if uppercase(extractfilename(Tpathspecifier(clb_plugins.Items.Objects[i]).path)) = s then
        raise Exception.Create(rs_this_plugin_is_already_loaded);

    pluginname := pluginhandler.get_plugin_name(opendialog1.FileName);
    fullpath := Tpathspecifier.Create;
    fullpath.path := opendialog1.filename;
    clb_plugins.Items.AddObject(extractfilename(opendialog1.FileName) + ':' + pluginname, fullpath);
  end;
  {$endif}
end;

procedure tform_settings.Button5Click(Sender: TObject);
var
  modulename: string;
  dllpath: Tpathspecifier;
  pluginid: integer;
begin

  if clb_plugins.ItemIndex <> -1 then
  begin
    dllpath := Tpathspecifier(clb_plugins.Items.Objects[clb_plugins.ItemIndex]);
    modulename := extractfilename(dllpath.path);
    deletedmodules.add(modulename);

    clb_plugins.Items.Delete(clb_plugins.ItemIndex);

    pluginid := pluginhandler.get_plugin_id(dllpath.path);
    pluginhandler.unload_plugin(pluginid);

    dllpath.Free;
  end;

end;

procedure tform_settings.scroll_box1_click(Sender: TObject);
begin

end;

procedure tform_settings.spb_up_click(Sender: TObject);
var
  i: integer;
  li: TListItem;
begin

  if lv_tools.ItemIndex >= 1 then
    lv_tools.items.Move(lv_tools.ItemIndex, lv_tools.ItemIndex - 1);
end;

procedure tform_settings.spb_down_click(Sender: TObject);
begin
  if (lv_tools.ItemIndex <> -1) and (lv_tools.ItemIndex < lv_tools.items.Count - 1) then
    lv_tools.items.Move(lv_tools.ItemIndex, lv_tools.ItemIndex + 1);
end;

procedure tform_settings.tv_menu_selection_change(Sender: TObject; Node: TTreeNode);
var
  w, h: integer;
begin
  if node.Data <> nil then
    pc_setting.ActivePage := TTabSheet(node.Data);

  if pc_setting.ActivePage = self.Assembler then
  begin
    groupbox2.AutoSize := True;

    pc_debug_config.PageIndex := 0;
    w := groupbox2.Width;
    h := groupbox2.Height;

    pc_debug_config.PageIndex := 1;
    w := max(groupbox2.Width, w);
    h := max(groupbox2.Height, h);

    pc_debug_config.PageIndex := 2;
    w := max(groupbox2.Width, w);
    h := max(groupbox2.Height, h);

    {$ifdef darwin}
    pc_debug_config.PageIndex:=3;
    w:=max(groupbox2.Width, w);
    h:=max(groupbox2.Height, h);

{$endif}

    groupbox2.AutoSize := False;

    cb_debugger_interface_change(nil);

    groupbox2.Width := w;
    groupbox2.Height := h;

  end;
end;

procedure tform_settings.panel6_resize(Sender: TObject);
begin

end;

procedure tform_settings.cb_process_icons_click(Sender: TObject);
begin

end;

procedure tform_settings.tv_menu_selection_collapsing(Sender: TObject;
  Node: TTreeNode; var AllowCollapse: boolean);
begin
  AllowCollapse := False;
end;

procedure tform_settings.btn_set_tool_shortcut_click(Sender: TObject);
var
  x: tshortcut;
begin

  if lv_tools.Selected = nil then exit;

  with t_form_hotkey.Create(self) do
  begin
    if ShowModal = mrOk then
    begin
      x := key;

      if (modifier and MOD_ALT) > 0 then
        x := x or scAlt;

      if (modifier and MOD_CONTROL) > 0 then
        x := x or scCtrl;

      if (modifier and MOD_SHIFT) > 0 then
        x := x or scShift;

      lbl_shortcut_text.Caption := ShortCutToText(x);
      lv_tools.Selected.Data := pointer(ptrUint(x));
      lv_tools.Selected.SubItems[1] := lbl_shortcut_text.Caption;
    end;

    Free;
  end;
end;

procedure tform_settings.cb_show_tools_click(Sender: TObject);
begin
  lv_tools.Enabled := cb_show_tools.Checked;
  lbl_tools_name.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  edt_tools_name.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  lbl_application_tool.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  edt_application_tool.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  open_button.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  lbl_shortcut.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  lbl_shortcut_text.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  btn_set_tool_shortcut.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);
  btn_tool_new.Enabled := cb_show_tools.Checked;
  btn_tool_delete.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);

  if (lv_tools.Selected <> nil) then
  begin
    edt_tools_name.Text := lv_tools.Selected.Caption;
    edt_application_tool.Text := lv_tools.Selected.SubItems[0];
    lbl_shortcut_text.Caption := lv_tools.Selected.SubItems[1];
  end;

end;

procedure tform_settings.btn_tool_new_click(Sender: TObject);
var
  li: tlistitem;
begin
  li := lv_tools.Items.Add;
  li.Data := nil;
  li.Caption := rs_no_name;
  li.SubItems.Add('');
  li.SubItems.Add('');
  li.Selected := True;
  lv_tools.OnClick(lv_tools);

  edt_tools_name.SetFocus;
  edt_tools_name.SelectAll;
end;

procedure tform_settings.lv_tools_click(Sender: TObject);
begin
  lbl_tools_name.Enabled := lv_tools.Selected <> nil;
  edt_tools_name.Enabled := lv_tools.Selected <> nil;
  lbl_application_tool.Enabled := lv_tools.Selected <> nil;
  edt_application_tool.Enabled := lv_tools.Selected <> nil;
  lbl_shortcut.Enabled := lv_tools.Selected <> nil;
  lbl_shortcut_text.Enabled := lv_tools.Selected <> nil;
  btn_set_tool_shortcut.Enabled := lv_tools.Selected <> nil;
  btn_tool_delete.Enabled := lv_tools.Selected <> nil;
  open_button.Enabled := cb_show_tools.Checked and (lv_tools.Selected <> nil);

  if lv_tools.Selected <> nil then
  begin
    edt_tools_name.Text := lv_tools.Selected.Caption;
    edt_application_tool.Text := lv_tools.Selected.SubItems[0];
    lbl_shortcut_text.Caption := lv_tools.Selected.SubItems[1];
    edt_tools_name.SetFocus;
  end;

  spb_down.Enabled := lv_tools.selected <> nil;
  spb_up.Enabled := spb_down.Enabled;

end;

procedure tform_settings.edt_application_tool_change(Sender: TObject);
begin
  lv_tools.Selected.subitems[0] := edt_application_tool.Text;
end;

procedure tform_settings.btn_tool_delete_click(Sender: TObject);
begin
  if lv_tools.Selected <> nil then
    lv_tools.Selected.Delete;

  lv_tools.OnClick(lv_tools);
end;

procedure tform_settings.edt_tools_name_change(Sender: TObject);
begin
  lv_tools.Selected.Caption := edt_tools_name.Text;
end;

procedure tform_settings.open_button_click(Sender: TObject);
begin
  if open_dialog2.Execute then
    edt_application_tool.Text := open_dialog2.FileName;

end;

initialization
  {$i formsettingsunit.lrs}

end.
