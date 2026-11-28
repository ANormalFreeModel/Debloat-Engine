unit MainUnit;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef darwin}
  LResources, LCLIntf, LCLProc, MacOSAll, MacOSXPosix, LMessages, Classes, Forms, Controls, Messages,
  ComCtrls, stdctrls, sysutils, graphics, menus, dialogs, extctrls, math, buttons,
  ImgList, ActnList, registry, Clipbrd, NewKernelHandler, Assemblerunit,
  symbolhandler, autoassembler, addresslist, CustomTypeHandler, MemoryRecordUnit, memscan,
  SaveFirstScan, foundlisthelper, disassembler, tablist, simpleaobscanner, frmSelectionlistunit,
  lua, LuaHandler, lauxlib, lualib, CEDebugger, debughelper , speedhack2, groupscancommandparser,
  frmautoinjectunit, commonTypeDefs, unrandomizer, savedscanhandler, luafile, hotkeyhandler,
  genericHotkey, LazLogger, lcltype, syncobjs, SyncObjs2, FrmMemoryRecordDropdownSettingsUnit,
  ceguicomponents, formdesignerunit, xmlutils, vartypestrings, plugin, byteinterpreter,
  MenuItemExtra, frmgroupscanalgoritmgeneratorunit

  , macport, LCLVersion, UTF8Process, macportdefines, fgl, networkInterfaceApi,
  networkInterface,

  betterControls;
  {$endif}

  {$ifdef windows}
  jwaWindows, Windows, LCLIntf, LCLProc, Messages, SysUtils, Classes, SyncObjs,
  SyncObjs2, Graphics,
  Controls, Forms, ComCtrls, StdCtrls, Menus, Buttons, shellapi,
  imagehlp, ExtCtrls, Dialogs, Clipbrd, CEDebugger, assemblerunit,
  hotkeyhandler, registry, Math, ImgList, commctrl, NewKernelHandler,
  unrandomizer, symbolhandler, ActnList, LResources, hypermode, memscan,
  autoassembler, plugin, savefirstscan, menuitemExtra, speedhack2, AccessCheck,
  foundlisthelper, disassembler, peinfounit, PEInfoFunctions,
  simpleaobscanner, pointervaluelist, ManualModuleLoader, debughelper,
  frmRegistersunit, ctypes, addresslist, addresslisthandlerunit, memoryrecordunit,
  windows7taskbar, tablist, DebuggerInterface, tableconverter,
  customtypehandler, lua, luahandler, lauxlib, lualib, frmSelectionlistunit,
  htmlhelp, win32int, fileaccess, formdesignerunit,
  ceguicomponents, frmautoinjectunit, cesupport, trainergenerator, genericHotkey,
  luafile, xmplayer_server, sharedMemory{$ifdef windows}, win32proc{$endif},
  vmxfunctions, FileUtil, networkInterfaceApi, networkconfig, d3dhookUnit, PNGcomn,
  FPimage, byteinterpreter, frmgroupscanalgoritmgeneratorunit, vartypestrings,
  groupscancommandparser, GraphType, IntfGraphics, RemoteMemoryManager,
  DBK64SecondaryLoader, savedscanhandler, debuggertypedefinitions, networkInterface,
  FrmMemoryRecordDropdownSettingsUnit, xmlutils, zstream, zstreamext, commonTypeDefs,
  VirtualQueryExCache, LazLogger, LazUTF8, LCLVersion, fgl, betterControls;
  {$endif}

const
  copypasteversion = 4;

const
  wm_freedebugger = WM_USER + 1;

const
  wm_pluginsync = WM_USER + 3;

  wm_showerror = WM_USER + 4;

type
  t_process_opened_event = procedure(processid: THandle; processhandle: DWORD; caption: string) of object;

  t_scan_state = record
    alignsizechangedbyuser: boolean;
    compare_to_saved_scan: boolean;
    currently_selected_saved_resultname: string;

    compare_to_column: integer;

    cb_compare_to_saved_scan: record
      visible: boolean;
    end;
    lblcompare_to_saved_scan: record
      Caption: string;
      Visible: boolean;
    end;

    from_address: record
      Text: string;
    end;

    to_address: record
      Text: string;
    end;

    cb_read_only: record
      Checked: boolean;
    end;

    cb_fast_scan: record
      Checked: boolean;
    end;

    cb_unicode: record
      checked: boolean;
      visible: boolean;
    end;

    cbcodepage: record
      checked: boolean;
      visible: boolean;
    end;

    cb_not: record
      checked: boolean;
      visible: boolean;
    end;

    cb_lua_formula: record
      checked: boolean;
      visible: boolean;
    end;

    cb_new_lua_state: record
      checked: boolean;
      visible: boolean;
    end;

    cb_repeat_until_stopped: record
      checked: boolean;
      visible: boolean;
    end;

    cb_case_sensitive: record
      checked: boolean;
      visible: boolean;
    end;

    edt_alignment: record
      Text: string;
      Enabled: boolean;
    end;

    rb_fsm_aligned:record
      checked: boolean;
    end;

    cbpercentage: record
      exists: boolean;
      Checked: boolean;
    end;

    float_panel: record
      Visible: boolean;
      rounded: boolean;
      roundedextreme: boolean;
      truncated: boolean;
    end;

    rb_bit: record
      Visible: boolean;
      Enabled: boolean;
      Checked: boolean;
    end;

    rb_dec: record
      Visible: boolean;
      Enabled: boolean;
      Checked: boolean;
    end;

    cb_hexadecimal: record
      Visible: boolean;
      Checked: boolean;
      Enabled: boolean;
    end;

    gb_scan_options_enabled: boolean;

    scantype: record
      options: string;
      ItemIndex: integer;
      Enabled: boolean;
      dropdowncount: integer;
    end;

    vartype: record
      ItemIndex: integer;
      Enabled: boolean;
    end;

    memscan: t_mem_scan;
    foundlist: t_found_list;

    scanvalue: record
      Visible: boolean;
      Text: string;
    end;

    scanvalue2: record
      exists: boolean;
      Text: string;
    end;

    firstscanstate: record
      Caption: string;
      Enabled: boolean;
    end;

    nextscanstate: record
      Enabled: boolean;
    end;

    btnFirst: record
      tag: integer;
    end;

    foundlist3: record
      ItemIndex: integer;
    end;
    foundlist_display_override: integer;

    cb_float_simple: record
      Checked: boolean;
    end;

  end;
  p_scan_state = ^t_scan_state;

type
  TFlash = class(TThread)
  public
    procedure Execute; override;
    procedure col;
  end;

type
  t_toggle_windows = class(TThread)
  private
  public
    constructor Create(CreateSuspended: boolean);
    procedure Execute; override;
  end;

type
  t_auto_attach_thread = class(TThread)
  private
    fInterval: integer;
  public
    current_process_list: TStringList;
    procedure autoattachcheck;
    constructor Create(CreateSuspended: boolean);
    procedure Execute; override;
  published
    property Interval: integer read fInterval write fInterval;
  end;

type
  grouptype = array[1..6] of boolean;

type

  t_freeze_thread = class(TThread)
  private
    fAddressList: TAddresslist;
    freeze_interval: integer;
    procedure apply_freeze;
  public
    procedure Execute; override;
    constructor Create(AddressList: TAddresslist; interval: integer);
  end;

  TMainForm = class(TForm)
    act_open_lua_engine: TAction;
    act_open_dissect_structure: TAction;
    btn_set_speedhack2: TButton;
    btn_add_address_manually: TButton;
    btn_memory_view: TButton;
    cb_case_sensitive: TCheckBox;
    cb_copy_on_write: TCheckBox;
    cb_executable: TCheckBox;
    cb_fast_scan: TCheckBox;
    cb_float_simple: TCheckBox;
    cb_hexadecimal: TCheckBox;
    cb_pause_while_scanning: TCheckBox;
    cb_speedhack: TCheckBox;
    cb_unicode: TCheckBox;
    cb_unrandomizer: TCheckBox;
    cb_writable: TCheckBox;
    cbpercentage: TCheckBox;
    cb_not: TCheckBox;
    cbCodePage: TCheckBox;
    cb_repeat_until_stopped: TCheckBox;
    cb_compare_to_saved_scan: TCheckBox;
    cb_lua_formula: TCheckBox;
    cb_new_lua_state: TCheckBox;
    cb_present_memory_only: TCheckBox;
    ColorDialog1: TColorDialog;
    CreateGroup: TMenuItem;
    from_address: TEdit;
    andlabel: TLabel;
    lblcompare_to_saved_scan: TLabel;
    mi_test_access_violation_thread: TMenuItem;
    mi_trigger_access_violation: TMenuItem;
    MenuItem16: TMenuItem;
    MenuItem17: TMenuItem;
    MenuItem18: TMenuItem;
    mi_clear_working_set: TMenuItem;
    mi_network_read_use_proc_mem: TMenuItem;
    mi_network_read_use_ptrace: TMenuItem;
    mi_network_read_use_vmread: TMenuItem;
    mi_network_write_use_proc_mem: TMenuItem;
    mi_network_write_use_ptrace: TMenuItem;
    mi_network_write_use_vm_write: TMenuItem;
    mi_delete_saved_scan_results: TMenuItem;
    mi_only_show_current_compare_to_column: TMenuItem;
    mi_load_recent: TMenuItem;
    mi_always_hide_children: TMenuItem;
    mi_found_list_preferences: TMenuItem;
    N2: TMenuItem;
    mf_image_list: TImageList;
    lbl_signed: TLabel;
    main_menu2: TMainMenu;
    mi_tutorial64: TMenuItem;
    MenuItem14: TMenuItem;
    MenuItem15: TMenuItem;
    Copyselectedaddresses1: TMenuItem;
    mi_auto_assemble_error_message: TMenuItem;
    mi_lua_documentation: TMenuItem;
    mi_forgot_scan: TMenuItem;
    mi_dot_net: TMenuItem;
    mi_get_dot_net_object_list: TMenuItem;
    mi_deengvm_find_what_writes_or_accesses: TMenuItem;
    pm_present_memory_only: TPopupMenu;
    sep2: TMenuItem;
    mi_change_value_back: TMenuItem;
    mi_sign_table: TMenuItem;
    mi_save_file: TMenuItem;
    mi_async_script: TMenuItem;
    mi_fl_find_what_accesses: TMenuItem;
    MenuItem13: TMenuItem;
    mi_fl_find_what_writes: TMenuItem;
    mi_languages: TMenuItem;
    scan_text2: TLabel;
    scanvalue2: TEdit;
    sb_clear_active_memory: TSpeedButton;
    t_lua_gc_passive: TTimer;
    t_lua_gc_active: TTimer;
    to_address: TEdit;
    edit_sh2: TEdit;
    edt_alignment: TEdit;
    Foundlist3: TListView;
    Label1: TLabel;
    Label2: TLabel;
    Label54: TLabel;
    lbl_sh0: TLabel;
    lbl_sh20: TLabel;
    MenuItem1: TMenuItem;
    MenuItem10: TMenuItem;
    MenuItem11: TMenuItem;
    mi_enable_lcl_debug: TMenuItem;
    mi_disassemble: TMenuItem;
    mi_bind_deactivation: TMenuItem;
    mi_scan_dirty_only: TMenuItem;
    mi_scan_paged_only: TMenuItem;
    mi_generate_pointermap: TMenuItem;
    mi_display_hex: TMenuItem;
    mi_network: TMenuItem;
    mi_compression: TMenuItem;
    mi_manual_expand_collapse: TMenuItem;
    mi_set_dropdown_options: TMenuItem;
    miSave: TMenuItem;
    mi_snapshothandler: TMenuItem;
    mi_setup_snapshot_keys: TMenuItem;
    mi_display_default: TMenuItem;
    mi_display_byte: TMenuItem;
    mi_display2_byte: TMenuItem;
    mi_display4_byte: TMenuItem;
    mi_display_float: TMenuItem;
    mi_display_double: TMenuItem;
    mi_display8_byte: TMenuItem;
    MenuItem19: TMenuItem;
    mi_show_previous_value: TMenuItem;
    MenuItem4: TMenuItem;
    mi_show_custom_type_debug: TMenuItem;
    mi_show_as_signed: TMenuItem;
    mi_open_file: TMenuItem;
    MenuItem8: TMenuItem;
    mi_tutorial: TMenuItem;
    mi_lock_mouse_in_game: TMenuItem;
    mi_change_value: TMenuItem;
    mi_add_address: TMenuItem;
    mi_allow_collapse: TMenuItem;
    mi_set_crosshair: TMenuItem;
    mi_wireframe: TMenuItem;
    mi_zbuffer: TMenuItem;
    mi_hook_d3d: TMenuItem;
    mi3d: TMenuItem;
    mi_undo_value: TMenuItem;
    mi_preset_writable: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    mi_show_lua_script: TMenuItem;
    MenuItem5: TMenuItem;
    mi_preset_all: TMenuItem;
    mi_add_file: TMenuItem;
    MenuItem9: TMenuItem;
    mi_resync_forms_with_lua: TMenuItem;
    mi_create_lua_form: TMenuItem;
    mi_lua_forms_seperator: TMenuItem;
    mi_table: TMenuItem;
    mi_save_scanresults: TMenuItem;
    MenuItem6: TMenuItem;
    MenuItem7: TMenuItem;
    mi_show_as_binary: TMenuItem;
    mi_zero_terminate: TMenuItem;
    mi_reset_range: TMenuItem;
    mi_change_color: TMenuItem;
    mi_groupconfig: TMenuItem;
    mi_define_new_custom_type_lua: TMenuItem;
    mi_delete_custom_type: TMenuItem;
    mi_hide_children: TMenuItem;
    mi_bind_activation: TMenuItem;
    mi_recursive_set_value: TMenuItem;
    mi_define_new_custom_type: TMenuItem;
    mi_edit_custom_type: TMenuItem;
    mi_rename_tab: TMenuItem;
    mi_tablist_seperator: TMenuItem;
    mi_close_tab: TMenuItem;
    mi_add_tab: TMenuItem;
    mi_freeze_positive: TMenuItem;
    mi_freeze_negative: TMenuItem;
    Panel1: TPanel;
    Panel10: TPanel;
    Panel14: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel6: TPanel;
    Panel8: TPanel;
    Panel9: TPanel;
    pnl_float: TPanel;
    pnl_scan_options: TPanel;
    pnl_scan_value_options: TPanel;
    pm_tablist: TPopupMenu;
    pm_value_type: TPopupMenu;
    pm_reset_range: TPopupMenu;
    pm_scan_region: TPopupMenu;
    rb_bit: TRadioButton;
    rb_dec: TRadioButton;
    rb_fsm_aligned: TRadioButton;
    rbfsm_last_digts: TRadioButton;
    rt1: TRadioButton;
    rt2: TRadioButton;
    rt3: TRadioButton;
    settings_button: TSpeedButton;
    tb_speed: TTrackBar;
    UpdateTimer: TTimer;
    freeze_timer: TTimer;
    PopupMenu2: TPopupMenu;
    Deletethisrecord1: TMenuItem;
    Browsethismemoryregion1: TMenuItem;
    Calculatenewvaluepart21: TMenuItem;
    Freezealladdresses2: TMenuItem;
    sep1: TMenuItem;
    N1: TMenuItem;
    N4: TMenuItem;
    Copy1: TMenuItem;
    Paste1: TMenuItem;
    Cut1: TMenuItem;
    Setbreakpoint1: TMenuItem;
    set_hotkey1: TMenuItem;
    N5: TMenuItem;
    Panel4: TPanel;
    advancedbutton: TSpeedButton;
    comment_button: TSpeedButton;
    Panel5: TPanel;
    ProcessLabel: TLabel;
    foundcountlabel: TLabel;
    scan_text: TLabel;
    lbl_scan_type: TLabel;
    lbl_value_type: TLabel;
    LoadButton: TSpeedButton;
    SaveButton: TSpeedButton;
    Label6: TLabel;
    SpeedButton2: TSpeedButton;
    speed_button3: TSpeedButton;
    gb_scan_options: TGroupBox;
    btn_new_scan: TButton;
    btn_next_scan: TButton;
    ScanType: TComboBox;
    VarType: TComboBox;
    ProgressBar: TProgressBar;
    undo_scan: TButton;
    scanvalue: TEdit;
    foundlistpopup: TPopupMenu;
    Browsethismemoryarrea1: TMenuItem;
    Removeselectedaddresses1: TMenuItem;
    Selectallitems1: TMenuItem;
    OpenDialog1: TOpenDialog;
    SaveDialog1: TSaveDialog;
    top_disabler: TTimer;
    emptypopup: TPopupMenu;
    ccpmenu: TPopupMenu;
    Cut2: TMenuItem;
    Copy2: TMenuItem;
    Paste2: TMenuItem;
    Splitter1: TSplitter;
    Findoutwhataccessesthisaddress1: TMenuItem;
    Showashexadecimal1: TMenuItem;
    Panel7: TPanel;
    sb_open_process: TSpeedButton;
    Change1: TMenuItem;
    Description1: TMenuItem;
    Address1: TMenuItem;
    Type1: TMenuItem;
    Value1: TMenuItem;
    Changescript1: TMenuItem;
    ActionList1: TActionList;
    act_save: TAction;
    act_open: TAction;
    act_auto_assemble: TAction;
    Forcerechecksymbols1: TMenuItem;
    Smarteditaddresses1: TMenuItem;
    Pointerscanforthisaddress1: TMenuItem;
    Plugins1: TMenuItem;
    update_foundlisttimer: TTimer;
    Browsethismemoryregioninthedisassembler1: TMenuItem;
    auto_attach_timer: TTimer;
    btnFirst: TButton;
    btnNext: TButton;
    logo_panel: TPanel;
    MainMenu1: TMainMenu;
    File1: TMenuItem;
    Process1: TMenuItem;
    mi_help: TMenuItem;
    Edit3: TMenuItem;
    mi_about: TMenuItem;
    open_process1: TMenuItem;
    Save1: TMenuItem;
    Load1: TMenuItem;
    Settings1: TMenuItem;
    N6: TMenuItem;
    a1: TMenuItem;
    b1: TMenuItem;
    c1: TMenuItem;
    d1: TMenuItem;
    e1: TMenuItem;
    create_process1: TMenuItem;
    New1: TMenuItem;
    N7: TMenuItem;
    ools1: TMenuItem;
    N8: TMenuItem;
    Helpindex1: TMenuItem;
    Plugins2: TMenuItem;
    act_memory_view: TAction;
    act_open_processlist: TAction;
    procedure act_open_dissect_structure_execute(Sender: TObject);
    procedure act_open_lua_engine_execute(Sender: TObject);
    procedure address1_click(Sender: TObject);
    procedure cb_compare_to_saved_scan_change(Sender: TObject);
    procedure cb_lua_formula_change(Sender: TObject);
    procedure cb_percentage_on_change(Sender: TObject);
    procedure cb_code_page_change(Sender: TObject);
    procedure cb_repeat_until_stopped_change(Sender: TObject);
    procedure cb_unicode_change(Sender: TObject);
    procedure copyselectedaddresses1_click(Sender: TObject);
    procedure enable_lcl_click(Sender: TObject);
    procedure cb_fast_scan_change(Sender: TObject);
    procedure description1_click(Sender: TObject);
    procedure edt_alignment_key_press(Sender: TObject; var Key: char);
    procedure FormDropFiles(Sender: TObject; const FileNames: array of string);
    procedure foundlist3_column_click(Sender: TObject; Column: TListColumn);
    procedure foundlist3_custom_draw_item(Sender: TCustomListView;
      Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
    procedure foundlist3_custom_draw_sub_item(Sender: TCustomListView;
      Item: TListItem; SubItem: Integer; State: TCustomDrawState;
      var DefaultDraw: Boolean);
    procedure create_group_click(Sender: TObject);
    procedure gb_scan_options_change_bounds(Sender: TObject);
    procedure label3_click(Sender: TObject);
    procedure mi_test_access_violation_thread_click(Sender: TObject);
    procedure mi_trigger_access_violation_click(Sender: TObject);
    procedure mi_tutorial64_click(Sender: TObject);
    procedure menu_item15_click(Sender: TObject);
    procedure menu_item16_click(Sender: TObject);
    procedure mi_clear_working_set_click(Sender: TObject);
    procedure mi_delete_saved_scan_results_click(Sender: TObject);
    procedure mi_found_list_preferences_click(Sender: TObject);
    procedure mi_auto_assemble_error_message_click(Sender: TObject);
    procedure mi_help_click(Sender: TObject);
    procedure mi_lua_documentation_click(Sender: TObject);
    procedure mi_forgot_scan_click(Sender: TObject);
    procedure mi_get_dot_net_object_list_click(Sender: TObject);
    procedure mi_change_value_back_click(Sender: TObject);
    procedure mi_deengvm_find_what_writes_or_accesses_click(Sender: TObject);
    procedure mi_always_hide_children_click(Sender: TObject);
    procedure mi_network_click(Sender: TObject);
    procedure mi_network_read_use_proc_mem_click(Sender: TObject);
    procedure mi_only_show_current_compare_to_column_click(Sender: TObject);
    procedure mi_sign_table_click(Sender: TObject);
    procedure mi_async_script_click(Sender: TObject);
    procedure mi_fl_find_what_accesses_click(Sender: TObject);
    procedure mi_bind_deactivation_click(Sender: TObject);
    procedure mi_disassemble_click(Sender: TObject);
    procedure mi_fl_find_what_writes_click(Sender: TObject);
    procedure mi_save_file_click(Sender: TObject);
    procedure mi_scan_dirty_only_click(Sender: TObject);
    procedure mi_compression_click(Sender: TObject);
    procedure mi_generate_pointermap_click(Sender: TObject);
    procedure mi_manual_expand_collapse_click(Sender: TObject);
    procedure mi_save_click(Sender: TObject);
    procedure mi3d_click(Sender: TObject);
    procedure mi_change_display_type_click(Sender: TObject);
    procedure mi_open_file_click(Sender: TObject);
    procedure mi_scan_paged_only_click(Sender: TObject);
    procedure mi_set_dropdown_options_click(Sender: TObject);
    procedure mi_show_as_signed_click(Sender: TObject);
    procedure mi_show_custom_type_debug_click(Sender: TObject);
    procedure mi_show_previous_value_click(Sender: TObject);
    procedure mi_snapshothandler_click(Sender: TObject);
    procedure mi_tutorial_click(Sender: TObject);
    procedure mi_change_value_click(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_show_lua_script_click(Sender: TObject);
    procedure mi_add_address_click(Sender: TObject);
    procedure mi_allow_collapse_click(Sender: TObject);
    procedure mi_hook_d3d_click(Sender: TObject);
    procedure mi_lock_mouse_in_game_click(Sender: TObject);
    procedure mi_preset_all_click(Sender: TObject);
    procedure mi_add_file_click(Sender: TObject);
    procedure MenuItem9Click(Sender: TObject);
    procedure mi_preset_writable_click(Sender: TObject);
    procedure mi_resync_forms_with_lua_click(Sender: TObject);
    procedure mi_create_lua_form_click(Sender: TObject);
    procedure menu_item7_click(Sender: TObject);
    procedure mi_set_crosshair_click(Sender: TObject);
    procedure mi_table_click(Sender: TObject);
    procedure mi_reset_range_click(Sender: TObject);
    procedure mi_change_color_click(Sender: TObject);
    procedure mi_define_new_custom_type_lua_click(Sender: TObject);
    procedure mi_delete_custom_type_click(Sender: TObject);
    procedure mi_bind_activation_click(Sender: TObject);
    procedure mi_edit_custom_type_click(Sender: TObject);
    procedure mi_hide_children_click(Sender: TObject);
    procedure mi_define_new_custom_type_click(Sender: TObject);
    procedure mi_recursive_set_value_click(Sender: TObject);
    procedure mi_rename_tab_click(Sender: TObject);
    procedure mi_add_tab_click(Sender: TObject);
    procedure mi_close_tab_click(Sender: TObject);
    procedure mi_freeze_negative_click(Sender: TObject);
    procedure mi_freeze_positive_click(Sender: TObject);
    procedure mi_save_scanresults_click(Sender: TObject);
    procedure mi_show_as_binary_click(Sender: TObject);
    procedure mi_undo_value_click(Sender: TObject);
    procedure mi_wireframe_click(Sender: TObject);
    procedure mi_zbuffer_click(Sender: TObject);
    procedure mi_zero_terminate_click(Sender: TObject);
    procedure panel5_resize(Sender: TObject);
    procedure pm_tablist_popup(Sender: TObject);
    procedure pm_value_type_popup(Sender: TObject);
    procedure rb_fsm_aligned_change(Sender: TObject);
    procedure rt_change(Sender: TObject);
    procedure save1_click(Sender: TObject);
    procedure show_process_list_button_click(Sender: TObject);
    procedure btn_new_scan_click(Sender: TObject);
    procedure btn_next_scan_click(Sender: TObject);
    procedure btn_memory_view_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure address_key_press(Sender: TObject; var Key: char);
    procedure found_list_dbl_click(Sender: TObject);
    procedure browsethismemoryarrea1_click(Sender: TObject);
    procedure t_lua_gc_active_timer(Sender: TObject);
    procedure t_lua_gc_passive_timer(Sender: TObject);
    procedure update_timer_timer(Sender: TObject);
    procedure freeze_timer_timer(Sender: TObject);
    procedure browsethismemoryregion1_click(Sender: TObject);
    procedure deletethisrecord1_click(Sender: TObject);
    procedure scanvalueold_key_press(Sender: TObject; var Key: char);
    procedure calculatenewvaluepart21_click(Sender: TObject);
    procedure btn_add_address_manually_click(Sender: TObject);
    procedure scan_type_change(Sender: TObject);
    procedure value1_click(Sender: TObject);
    procedure var_type_change(Sender: TObject);
    procedure var_type_drop_down(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure SpeedButton2Click(Sender: TObject);
    procedure speed_button3_click(Sender: TObject);
    procedure selectallitems1_click(Sender: TObject);
    procedure freezealladdresses2_click(Sender: TObject);
    procedure popup_menu2_popup(Sender: TObject);
    procedure foundlistpopup_popup(Sender: TObject);
    procedure removeselectedaddresses1_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var c_action: TCloseAction);
    procedure comment_button_click(Sender: TObject);
    procedure copy1_click(Sender: TObject);
    procedure cut1_click(Sender: TObject);
    procedure paste1_click(Sender: TObject);
    procedure setbreakpoint1_click(Sender: TObject);
    procedure top_disabler_timer(Sender: TObject);
    procedure advancedbutton_click(Sender: TObject);
    procedure cb_hexadecimal_click(Sender: TObject);
    procedure set_hotkey1_click(Sender: TObject);
    procedure undo_scan_click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure rb_bit_click(Sender: TObject);
    procedure rb_dec_click(Sender: TObject);
    procedure cut2_click(Sender: TObject);
    procedure copy2_click(Sender: TObject);
    procedure paste2_click(Sender: TObject);
    procedure ccpmenu_popup(Sender: TObject);
    procedure Splitter1Moved(Sender: TObject);
    procedure settings_click(Sender: TObject);
    procedure cb_case_sensitive_click(Sender: TObject);
    procedure logo_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure findoutwhataccessesthisaddress1_click(Sender: TObject);
    procedure open_processlist1_click(Sender: TObject);
    procedure close_debloat_engine1_click(Sender: TObject);
    procedure showashexadecimal1_click(Sender: TObject);
    procedure open_memorybrowser1_click(Sender: TObject);
    procedure cb_pause_while_scanning_click(Sender: TObject);
    procedure process_label_dbl_click(Sender: TObject);
    procedure process_label_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure cb_unrandomizer_click(Sender: TObject);
    procedure cb_unrandomizer_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure act_open_execute(Sender: TObject);
    procedure act_save_execute(Sender: TObject);
    procedure act_auto_assemble_execute(Sender: TObject);
    procedure changescript1_click(Sender: TObject);
    procedure forcerechecksymbols1_click(Sender: TObject);
    procedure smarteditaddresses1_click(Sender: TObject);
    procedure pointerscanforthisaddress1_click(Sender: TObject);
    procedure foundlist3_data(Sender: TObject; Item: TListItem);
    procedure update_foundlisttimer_timer(Sender: TObject);
    procedure foundlist3_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure browsethismemoryregioninthedisassembler1_click(Sender: TObject);
    procedure auto_attach_timer_timer(Sender: TObject);
    procedure btnFirstClick(Sender: TObject);
    procedure btnNextClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure tb_speed_change(Sender: TObject);
    procedure btn_set_speedhack2_click(Sender: TObject);
    procedure cb_speedhack_change(Sender: TObject);
    procedure process1_click(Sender: TObject);
    procedure mi_about_click(Sender: TObject);
    procedure create_process1_click(Sender: TObject);
    procedure helpindex1_click(Sender: TObject);
    procedure new1_click(Sender: TObject);
    procedure file1_click(Sender: TObject);
    procedure act_open_processlist_execute(Sender: TObject);
    procedure type1_click(Sender: TObject);
  private
    repeatscantimer: TTimer;
    one_time_only: boolean;

    scantimestart, scantimefinish: int64;

    tabcounter: integer;
    scantablist: t_tablist;

    oldscanvalue2text: string;
    aaa: single;
    hotkeypressed: integer;

    cancelbutton: TButton;
    cancelbuttonenabler: TTimer;

    groupconfigbutton: TButton;

    oldwidth, oldheight: integer;
    newaddress: ptrUint;
    isbit: boolean;
    tempbitmap: Tbitmap;
    dontrunshow: boolean;

    last_was_hex: boolean;
    dontconvert: boolean;
    flash_process_button: TFlash;
    oldvartype: integer;

    unrandomize: Tunrandomize;

    reinterpretcheck: integer;

    ffoundcount: int64;
    foundlist_display_override: integer;

    save_first_scan_thread: t_save_first_scan_thread;

    foundlist: t_found_list;

    compare_to_saved_scan: boolean;
    f_active_previous_result_column: integer;
    currently_selected_saved_resultname: string;

    previous_result_list: Tlist;

    last_scan_type: integer;
    oldhandle: thandle;

    alignsizechangedbyuser: boolean;
    scantypechangedbyhotkey: boolean;

    f_is_protected: boolean;
    f_on_process_opened: t_process_opened_event;

    overlayid: integer;
    lastAdded: record
      Address: string;
      vartype: t_variable_type;
      custom_type_name: string;
    end;

    foundlist_colors: record
      normal_value_color: TColor;
      changed_value_color: TColor;
      StaticColor: TColor;
      dynamic_color: TColor;
      compare_to_header_color: TColor;
    end;

    save_got_canceled: boolean;

    user_defined_table_name: string;

    speedhack_disable_timer: TTimer;
    boundsupdater: TTimer;

    freeze_thread: t_freeze_thread;

    show_static_as_static: boolean;
    address_list_override_font_size: boolean;

    RecentFiles: Tstringlist;

    inside_set_active_previous_result: boolean;

    exceptionerrorcs: TCriticalSection;
    currentexceptionerror: string;
    showing_exception: boolean;

    trace_exceptions: boolean;

    procedure update_network_option(sender: TObject);
    procedure update_network_options;

    procedure clear_recent_files(Sender:TObject);
    procedure recent_files_click(Sender:TObject);
    procedure check_for_speedhack_key(sender: TObject);

    procedure do_new_scan;
    procedure set_expected_table_name;

    function check_if_saved: boolean;
    procedure checkpaste;
    procedure hotkey(var message: TMessage); {$ifdef windows}message WM_HOTKEY;{$endif}

    procedure mem_scan_start(sender: TObject);
    procedure mem_scan_done(sender: TObject);
    procedure plugin_sync(var m: TMessage); message wm_pluginsync;
    procedure ShowError;
    procedure Edit;
    procedure paste(simple_copy_paste: boolean);
    procedure copy_selected_records;

    procedure exceptionhandler(Sender: TObject; E: Exception);
    procedure toggle_window;
    procedure adjustbringtofronttext;

    procedure scan_epilogue(canceled: boolean);
    procedure CancelbuttonClick(Sender: TObject);
    procedure cancelbuttonenabler_interval(Sender: TObject);
    procedure repeat_scan_timer_timer(sender: TObject);

    procedure change_script_callback(memrec: t_memory_record; script: string; scriptchanged: boolean);

    procedure process_item_click(Sender: TObject);

    function get_rounding_type: t_rounding_type;
    procedure set_rounding_type(rt: t_rounding_type);
    function get_scan_start: ptruint;
    procedure set_scan_start(newscanstart: ptruint);
    function get_scan_stop: ptruint;
    procedure set_scan_stop(newscanstop: ptruint);
    function get_fastscan: boolean;
    procedure set_fast_scan(state: boolean);

    function get_selected_variable_type: t_variable_type;
    procedure setfoundcount(x: int64);

    procedure addresslist_drop_by_listview(Sender: TObject; node: TTreenode;
      attachmode: TNodeAttachMode);

    procedure save_current_state(scanstate: p_scan_state; skipuservalues: boolean = false);
    procedure setup_initial_scan_tab_state(scanstate: p_scan_state; is_first_entry: boolean);
    procedure scan_tab_list_tab_change(Sender: TObject; oldselection: integer);

    procedure update_float_related_positions;

    procedure create_custom_type(customtype: t_custom_type; script: string;
      scriptchanged: boolean; lua: boolean = False);

    procedure load_custom_types_from_registry;

    procedure set_gb_scan_options_enabled(state: boolean);
    procedure cb_safer_physical_memory_change(sender: tobject);

    function onhelp(Command: word; Data: PtrInt; var CallHelp: boolean): boolean;
    procedure save_intial_tables_dir(dir: string);

    function convertvalue(ovartype, nvartype: integer; oldvalue: string;
      washexadecimal, is_hexadecimal: boolean): string;

    procedure rename_file_click(Sender: TObject);
    procedure save_file_click(Sender: TObject);
    procedure delete_file_click(Sender: TObject);

    procedure edit_form_click(Sender: TObject);
    procedure restore_and_show_form_click(Sender: TObject);
    procedure delete_form_click(Sender: TObject);
    procedure form_designer_close(Sender: TObject; var CloseAction: TCloseAction);

    procedure set_is_protected(p: boolean);

    procedure d3dclicktest(_overlayid: integer; x, y: integer);

    procedure create_group_config_button;
    procedure destroy_group_config_button;

    procedure bounds_update(sender: TObject);
    procedure spawn_bounds_updater;

    procedure memscan_gui_update(sender: TObject; total_addresses_to_scan: qword; currently_scanned: qword; foundcount: qword);

    function get_use_thread_to_freeze: boolean;
    procedure set_use_thread_to_freeze(state: boolean);

    procedure recent_files_update(filepath: string);

    procedure reload_previous_results;
    procedure cleanup_previous_results;
  public
    addresslist: TAddresslist;

    itemshavechanged: boolean;

    debugproc: boolean;
    autoopen: boolean;

    Priority: Dword;
    memimage: TMemorystream;

    canceled: boolean;

    originalheight: integer;
    originalwidth: integer;

    fronttext: string;

    editedsincelastsave: boolean;

    autoattachlist: TStringList;
    extraautoattachlist: TStringList;
    oldcodelistcount: integer;

    memscan: t_mem_scan;
    LuaForms: TList;
    lua_files: t_lua_file_list;
    InternalLuaFiles: t_lua_file_list;
    frmLuaTableScript: tfrm_auto_inject;

    cbsaferPhysicalMemory: TCheckbox;
    mustClose: boolean;

    imgSignature: TImage;

    {$ifdef darwin}
    cbDirty: TCheckbox;
    {$endif}

    procedure set_active_previous_result_column(c: integer);
    procedure Hotkey2(command: integer);

    procedure updated3dgui;
    procedure refresh_custom_types;

    procedure autoattachcheck(pl: TStringList = nil);
    function openprocess_prologue: boolean;
    procedure open_process_epilogue(oldprocessname: string; oldprocess: dword;
      oldprocesshandle: dword; autoattachopen: boolean = False);

    procedure changed_handle(Sender: TObject);
    procedure plugintype0click(Sender: TObject);
    procedure plugintype5click(Sender: TObject);
    procedure on_tools_click(Sender: TObject);
    procedure add_to_record(Line: integer; node: TTreenode = nil;
      attachmode: TNodeAttachMode = naAdd);
    procedure add_auto_assemble_script(script: string);
    procedure reinterpret_addresses;

    procedure ClearList;

    procedure create_scan_value2;
    procedure destroy_scan_value2;

    procedure create_cb_percentage;
    procedure destroy_cb_percentage;

    procedure update_scan_type;
    procedure enable_gui(isnextscan: boolean);
    procedure disable_gui;
    procedure spawn_cancel_button;
    procedure destroy_cancel_button;

    function address_list_auto_assembler_edit(Sender: TObject; memrec: t_memory_record): boolean;
    procedure create_formdesigner;
    procedure UpdateMenu;

    procedure do_groupconfig_button_click(sender: tobject);

    function get_var_type: t_variable_type;
    function get_var_type2: t_variable_type;
    procedure set_var_type(vt: t_variable_type);

    function get_scan_type: t_scan_option;
    function get_scan_type2: t_scan_option;

    procedure deengvm_find_what_writes_or_accesses(address: ptruint);

    property foundcount: int64 read ffoundcount write setfoundcount;
    property RoundingType: t_rounding_type read get_rounding_type write set_rounding_type;
    property ScanStart: ptruint read get_scan_start write set_scan_start;
    property ScanStop: ptruint read get_scan_stop write set_scan_stop;
    property fast_scan: boolean read get_fastscan write set_fast_scan;

    property SelectedVariableType: t_variable_type read get_selected_variable_type;
    property isProtected: boolean read f_is_protected write set_is_protected;

    property ActivePreviousResultColumn: integer read f_active_previous_result_column write set_active_previous_result_column;
  published
    property Progressbar1: TProgressBar read Progressbar write ProgressBar;
    property About1: TMenuItem read mi_about write mi_about;
    property Help1: TMenuItem read mi_help write mi_help;
    property OnProcessOpened: t_process_opened_event read f_on_process_opened write f_on_process_opened;
    property UseThreadToFreeze: boolean read get_use_thread_to_freeze write set_use_thread_to_freeze;
  end;

var
  MainForm: TMainForm;
  toggle_windows: t_toggle_windows;
  auto_attach_thread: t_auto_attach_thread;

resourcestring
  str_physical_memory = 'Physical Memory';

implementation

uses cefuncproc, MainUnit2, ProcessWindowUnit, MemoryBrowserFormUnit, TypePopup, HotKeys,
  aboutunit, formhotkeyunit, formDifferentBitSizeUnit,
  CommentsUnit, formsettingsunit, formAddressChangeUnit, Changeoffsetunit,
  FoundCodeUnit, AdvancedOptionsUnit, frmProcessWatcherUnit,
  formPointerOrPointeeUnit, OpenSave, formmemoryregionsunit, formProcessInfo,
  PasteTableentryFRM, pointerscannerfrm, PointerscannerSettingsFrm,
  frmFloatingPointPanelUnit, pluginexports {$ifdef windows}, DBK32functions, frmUltimapUnit,
  frmSetCrosshairUnit{$endif}, StructuresFrm2 {$ifdef windows} , frmMemoryViewExUnit,
  frmD3DHookSnapshotConfigUnit, frmSaveSnapshotsUnit, frmsnapshothandlerUnit,
  frmNetworkDataCompressionUnit{$endif}, ProcessHandlerUnit, processlist, pointeraddresslist,
  PointerscanresultReader, Parsers, Globals {$ifdef windows}, GnuAssembler, xinput{$endif} , DPIHelper,
  multilineinputqueryunit {$ifdef windows}, winsapi{$endif} , LuaClass, Filehandler{$ifdef windows}, feces{$endif}
  {$ifdef windows}, frmDEENGVMWatchConfigUnit, frmDotNetObjectListUnit{$endif} , ceregistry , UnexpectedExceptionsHelper
  , frmFoundlistPreferencesUnit, fontSaveLoadRegistry, strutils, iptlogdisplay,
  libcepack, symbolsync, debloatecoins, selfprotection;

resourcestring
  rs_invalid_start_address = 'Invalid start address: %s';
  rs_invalid_stop_address = 'Invalid stop address: %s';
  rs_this_button_will_try_to_cancel_the_current_scan_click_twice_t =
    'This button will try to cancel the current scan. Click twice to force an exit';
  rsCancel = 'Cancel';
  str_window_failed_to_hide = 'A window failed to hide';
  str_accessed = 'The following opcodes accessed the selected address';
  str_opcode_read = 'The following opcodes read from the selected address';
  str_opcode_changed = 'The following opcodes changed the selected address';
  str_ask_to_save = 'You haven''t saved your last changes yet. Save Now?';
  str_scantextcaptiontotext = 'Text:';
  str_scantextcaptionto_value = 'Value:';
  strsearch_for_text = 'Search for text';
  str_search_for_array = 'Search for this array';
  rsValue = 'Value %';
  rs_between = 'between %';
  rs_at_least_xx = 'at least xx%';
  rs_and = 'and';
  str_confirm_process_termination =
    'This will close the current process. Are you sure you want to do this?';
  strError = 'Error';
  str_errorwhile_opening_process = 'Error while opening this process';
  str_error_while_opening_process_mac = '. Have you disabled ''System Integrity Protection''(SIP) yet?';
  str_keep_list = 'Keep the current address list/code list?';
  str_info_about_table = 'Info about this table:';

  str_safer_physical_memory = 'Safer memory access';
  rs_there_are_one_or_more_auto_assembler_entries_or_code_changes =
    'There are one or more auto assembler entries or code changes enabled in this table. Do you want them disabled? (without '
    + 'executing the disable part)';
  rs_load_the_associated_table = 'Load the associated table? (%s)';
  rs_group = 'Group %s';
  rs_groups = 'Groups';
  rs_what_do_you_want_the_groupname_to_be = 'What do you want the groupname to be?';
  rs_do_you_want_the_group_with_address = 'Do you want a header with address support ?';
  rs_are_you_sure_you_want_to_delete_this_form = 'Are you sure you want to delete this form?';
  rs_rename_file = 'Rename file';
  rs_give_the_new_filename = 'Give the new filename';
  rs_restore_and_show = 'Restore and show';
  rsEdit = 'Edit';
  rsDelete = 'Delete';
  rs_rename = 'Rename';
  rs_save_to_disk = 'Save to disk';
  rs_are_you_sure_you_want_to_delete = 'Are you sure you want to delete %s?';
  rs_what_will_be_the_new_name_for_this_tab = 'What will be the new name for this tab?';
  rs_scan = 'Scan';
  rs_scanresult = 'Scanresult';
  rs_save_scan_results = 'Save scan results';
  rs_what_name_do_you_want_to_give_to_these_scanresults =
    'What name do you want to give to these scanresults?';
  str_click_to_go_home = 'Click here to go to the '+strDebloatEngine+' homepage';
  rs_lua_script_cheat_table = 'Lua script: '+str_cheat_table;
  str_change_description1 = 'Description';
  str_change_description2 = 'Change the description to:';

  str_not_the_same_size1 = 'The text you entered isn''t the same size as the original. Continue?';
  str_not_the_same_size2 = 'Not the same size!';
  str_add0 = 'Do you want to add a ''0''-terminator at the end?';
  str_not_a_valid_notation = 'This is not a valid notation';
  str_not_same_ammountof_bytes =
    'The number of bytes you typed is not the same as the previous ammount. Continue?';
  str_not_a_valid_binary_notation = ' is not a valid binary notation!';

  strValue = 'Value';
  str_change1_value = 'Change this value to:';
  str_change_more_values = 'Change these values to:';

  str_selected_address_is_a_pointer =
    'The selected address is a pointer. Are you sure? (the base pointer will get the address)';
  str_more_pointers = 'There are more pointers selected. Do you want to change them as well?';
  str_more_pointers2 =
    'You have selected one or more pointers. Do you want to change them as well?';
  str_not_a_valid_value = 'This is not an valid value';
  rs_the_record_with_description_has_as_interpretable_address_t =
    'The record with description ''%s'' has as interpretable address ''%s''. The recalculation will change it to %s. Do you '
    + 'want to edit it to the new address?';
  rs_saved_scan_results = 'Saved scan results';
  rs_select_the_saved_scan_result_from_the_list_below =
    'Select the saved scan result from the list below';
  rs_select_the_saved_scan_result_to_delete_from_the_list_below =
    'Select the saved scan result to delete from the list below';
  rs_comparing_to = 'Comparing to %s';
  rs_hex = 'Hex';
  rs_do_you_want_to_go_to_the_debloat_engine_website =
    'Do you want to go to the '+strDebloatEngine+' website?';

  strdeleteall = 'Are you sure you want to delete all addresses?';
  stralreadyin = 'This address is already in the list';
  stralreadyinlistmultiple = 'One or more addresses where already in the list';
  strsethotkey = 'Set a hotkey';
  strshowasdecimal = 'Show as decimal value';
  strshowashex = 'Show as hexadecimal value';
  str_freeze_address_in_list = 'Freeze the address in this list';
  str_freeze_all_addresses = 'Freeze all addresses in this list';
  str_unfreeze_all_addresses = 'Unfreeze all addresses in this list';
  str_unfreeze_address_in_list = 'Unfreeze the address in this list';
  str_delete_address = 'Delete this address';
  str_delete_these_addresses = 'Delete these addresses';
  str_recalculate_address = 'Recalculate address';
  str_recalculate_selected_addresses = 'Recalculate selected addresses';
  str_recalculate_all_addresses = 'Recalculate all addresses';

  str_remove_from_group = 'Remove from group ';

  str_change_script = 'Change script';
  str_enable_cheat = 'Enable '+str_cheat;
  str_disable_cheat = 'Disable '+str_cheat;

  str_force_recheck = 'Force recheck symbols';
  rs_set_change_hotkeys = 'Set/Change hotkeys';
  rs_set_hotkeys = 'Set hotkeys';
  rs_show_as_decimal = 'Show as decimal';
  rs_show_as_binary = 'Show as binary';
  rs_show_as_hexadecimal = 'Show as hexadecimal';
  rs_remove_selected_addresses = 'Remove selected addresses';
  rs_remove_selected_address = 'Remove selected address';
  rs_this_list_is_huge =
    'This list is huge and deleting multiple items will require CE to traverse the whole list and can take a while. Are you sure?';
  rs_find_out_what_accesses_this_pointer = 'Find out what accesses this pointer';
  rs_find_what_accesses_the_address_pointed_at_by_this_pointer =
    'Find what accesses the address pointed at by this pointer';
  rs_find_out_what_writes_this_pointer = 'Find out what writes this pointer';
  rs_find_what_writes_the_address_pointed_at_by_this_pointer =
    'Find what writes the address pointed at by this pointer';

  strconfirm_undo = 'Do you really want to go back to the results of the previous scan?';

  str_hide_foreground = 'will hide the foreground window';
  str_hide_all = 'will hide all windows';
  str_un_hide_foreground = 'will bring the foreground window back';
  str_unhide_all = 'will bring all windows back';
  rs_brings_debloat_engine_to_front = 'brings '+strDebloatEngine+' to front';

  strhappybirthday = 'Let''s sing Happy Birthday for Dark Byte today!';
  str_x_mess = 'Merry christmas and happy new year';
  str_newyear = 'And what are your good intentions for this year?;-)';
  strfuture = 'Wow,I never imagined people would use '+strDebloatEngine+' up to today';
  rs_expired = 'EXPIRED';
  strdontbother =
    'Don''t even bother. '+strDebloatEngine+' uses the main thread to receive messages when the scan is done, freeze it and CE will crash!';
  rs_the_process_isn_t_fully_opened_indicating_a_invalid_process =
    'The process isn''t fully opened. Indicating a invalid ProcessID. You still want to find out the EPROCESS? (BSOD is '
    + 'possible)';
  rs_unrandomizer_info =
    'This will scan for and change some routines that are commonly used to generate a random value so they always return the same. Please be aware that there ' + 'is a chance it overwrites the wrong routines causing the program to crash, or that the program uses an unknown random generator. Continue?';

  str_unknown_extension = 'Unknown extension';
  rs_do_you_wish_to_merge_the_current_table_with_this_table =
    'Do you wish to merge the current table with this table?';
  rs_do_you_want_to_protect_this_trainer_file_from_editing =
    'Do you want to protect this trainer file from editing?';
  rs_auto_assemble_edit = 'Auto Assemble edit: %s';
  rs_edit_addresses = 'Edit addresses';
  rs_scan_error = 'Scan error:%s';
  rs_shown = 'shown';
  rs_terminating_scan = 'Terminating scan...';
  rs_this_button_will_force_cancel_a_scan_expect_memory_leaks =
    'This button will force cancel a scan. Expect memory leaks';
  rs_force_termination = 'Force termination';
  rs_you_are_low_on_diskspace_on_the_folder_where_the_scanresults =
    'You are low on diskspace on the folder where the scanresults are stored. Scanning might fail. Are you sure you want to '
    + 'continue?';
  rs_is_not_a_valid_speed = '%s is not a valid speed';
  rs_are_you_sure_you_want_to_erase_the_data_in_the_current_table =
    'Are you sure you want to erase the data in the current table?';

  rs_saved = 'Saved';
  rs_previous = 'Previous';

  rs_decimal = 'Decimal';
  rs_hexadecimal = 'Hexadecimal';
  rs_is_not_a_valid_x = '%s is not a valid xml name';
  rs_mu_generate_groupscan_command = 'Generate groupscan command';
  rs_try_tutorial = 'Do you want to try out the tutorial?';
  rs_unspecified_error = 'Unspecified error';
  rs_groupscan_data_invalid = 'groupscan data invalid';
  rs_groupscan_result_with_no_groupscanparser = 'Groupscan result with no groupscanparser';
  rs_failed_to_load = 'failed to load';
  rs_failure_setting_the_debug_privilege = 'Failure setting the debug privilege. Debugging may be limited.';
  rs_failure_setting_the_se_tcb_privilege_privilege = 'Failure setting the SeTcbPrivilege privilege. Debugging may be limited.';
  rs_failure_setting_the_load_driver_privilege = 'Failure setting the load driver privilege. Debugging may be limited.';
  rs_failure_setting_the_create_global_privilege = 'Failure setting the CreateGlobal privilege.';
  rs_current_process = 'Current process';
  rs_busy = '<busy>';
  rs_file_in_use = '<File in use>';
  rs_please_wait = '<Processing>';
  rs_ce_error = 'CE Error:';
  rs_part = ' part ';
  rs_change_value = 'Change value';
  rs_give_the_new_value_for_the_selected_address_es = 'Give the new value for the selected address(es)';
  rs_overlay = 'overlay ';
  rs_was_clicked_at_positon = ' was clicked at positon ';
  rsWidth = '   -   width=';
  rsHeight = ' , height=';
  rs_unable_to_scan_fix_your_scan_settings = 'Unable to scan. Fix your scan settings and restart '+strDebloatEngine;
  rs_custom_lua_type = 'Custom LUA type';
  rs_custom_type_name = 'Custom Type Name';
  rs_language = 'Language';
  rs_choose_language = 'Which language do you wish to use?';
  rs_invalid_scan_folder = '%s is not accessible like it should.  Please '
    +'configure a proper location in the settings';
  rs_processing = '<Processing>';
  rs_compare_to_saved_scan = 'Compare to first/saved scan';
  rsModified = 'Modified';
  rs_requires_deengvm_capable_cpu = 'This function requires an CPU with '
    +'virtualization support. If your system has that then make sure that '
    +'you''re currently not running inside a virtual machine. (Windows has '
    +'some security features that can run programs inside a VM)';
  rs_requires_ept = 'This function requires that your CPU supports ''Intel Extended '
    +'Page Table (EPT) or AMD Nested Paging'' which your CPU lacks';
  rs_requires_deengvmept = 'DEENGVM find routines needs DEENGVM for EPT/NP page hooking. '
    +'Loading DEENGVM can potentially cause a system freeze. Are you sure?';
  rs_deengvm_watch_failed = 'deengvm_watch failed';
  rs_are_you_sure = 'Are you sure?';
  rs_clear_recent_files = 'Empty Recent Files List';
  rs_first = 'First';
  rs_enable_speed_hack = 'Enable '+str_speed_hack;
  rs_previous_value_list = 'Previous value list';
  rs_select_the_saved_result = 'Select the saved results you wish to use';
  rs_network_option = 'Network option :';
  rs_clearing_means_slowness = 'Clearing the assigned memory for this process '
    +'will cause it to obtain all the memory it needs again which can cause a '
    +'temporary slowdown in the target. Make sure the value you''re interested '
    +'in gets accessed once before you scan. Continue?';

const
  VARTYPE_INDEX_BINARY = 0;
  VARTYPE_INDEX_BYTE = 1;
  VARTYPE_INDEX_WORD = 2;
  VARTYPE_INDEX_DWORD = 3;
  VARTYPE_INDEX_QWORD = 4;
  VARTYPE_INDEX_SINGLE = 5;
  VARTYPE_INDEX_DOUBLE = 6;
  VARTYPE_INDEX_TEXT = 7;
  VARTYPE_INDEX_AOB = 8;
  VARTYPE_INDEX_ALL = 9;
  VARTYPE_INDEX_GROUPED = 10;
  VARTYPE_INDEX_CUSTOMBASE = 11;

var
  ncol: TColor;

procedure TFlash.Col;
begin
  if ncol = graphics.cldefault then
    mainform.panel7.Color := mainform.Color
  else
    mainform.panel7.Color := ncol;
end;

procedure TFlash.Execute;
var
  red, green: byte;
  decreasered: boolean;
begin

{$ifndef ceasinjecteddll}
  decreasered := True;
  red := 254;
  green := 0;
  while not terminated do
  begin
    if decreasered then
    begin
      Dec(red, 2);
      Inc(green, 2);
      if green >= 250 then
        decreasered := False;
    end
    else
    begin
      Inc(red, 2);
      Dec(green, 2);
      if red >= 254 then
        decreasered := True;
    end;
    ncol := (green shl 8) + red;

    if not terminated then
      synchronize(@col);

    sleep(10);
  end;

{$endif}
  ncol := graphics.cldefault;
  synchronize(@col);
end;

constructor t_toggle_windows.Create(CreateSuspended: boolean);
begin
  freeonterminate := True;
  inherited Create(CreateSuspended);
end;

procedure t_toggle_windows.Execute;
begin
  toggle_other_windows;
  toggle_windows := nil;
end;

procedure t_freeze_thread.apply_freeze;
begin
  faddresslist.apply_freeze;
end;

procedure t_freeze_thread.Execute;
begin
  while not terminated do
  begin
    synchronize(@apply_freeze);
    sleep(freeze_interval);
  end;
end;

constructor t_freeze_thread.Create(AddressList: TAddresslist; interval: integer);
begin
  fAddressList := addressList;
  freeze_interval := interval;
  inherited create(false);
end;

procedure TMainForm.recent_files_update(filepath: string);
var i: integer;
begin
  i := recentfiles.IndexOf(filepath);
  if i <> -1 then
  begin
    recentfiles.Delete(i);
    recentfiles.Insert(0, filepath);
  end
  else
  begin
    recentfiles.insert(0, filepath);
    while recentfiles.count>20 do
      recentfiles.Delete(recentfiles.count-1);
  end;
  cereg.writeStrings('Recent Files', recentfiles);
end;

function TMainForm.get_use_thread_to_freeze: boolean;
begin
  result := freeze_thread <> nil;
end;

procedure TMainForm.set_use_thread_to_freeze(state: boolean);
begin
  if freeze_thread <> nil then
  begin
    if state then
    begin
      if freeze_thread.freeze_interval <> freeze_timer.interval then
        freeze_thread.freeze_interval := freeze_timer.interval;
    end
    else
      freeandnil(freeze_thread);
  end
  else
  begin
    if state then
      freeze_thread := t_freeze_thread.Create(addresslist, freeze_timer.interval);
  end;

  freeze_timer.enabled := not state;
end;

procedure TMainForm.set_is_protected(p: boolean);
var
  i: integer;
begin
  f_is_protected := p;

  if p then
  begin

    FreeAndNil(advanced_options);
    FreeAndNil(actionlist1);

    for i := 0 to ControlCount - 1 do
      Controls[i].Visible := False;

    mainform.menu := nil;

    addresslist.PopupMenu := nil;
    addresslist.Enabled := False;

    Visible := False;

    mi_table.Enabled := False;
    while mi_table.Count > 0 do
      mi_table.Delete(0);

    FreeAndNil(changescript1);

    frmLuaTableScript.assemblescreen.ClearAll;
    frmLuaTableScript.assemblescreen.Text := 'wut?';
  end;
end;

procedure TMainForm.check_for_speedhack_key(sender: TObject);
var
  s: integer;
  down: boolean;
begin
  s := ttimer(sender).tag;
  down := false;

  case s of
    1: down := check_key_combo(speedhackspeed1.keycombo);
    2: down := check_key_combo(speedhackspeed2.keycombo);
    3: down := check_key_combo(speedhackspeed3.keycombo);
    4: down := check_key_combo(speedhackspeed4.keycombo);
    5: down := check_key_combo(speedhackspeed5.keycombo);
  end;

  if not down then
  begin
    edit_sh2.Text := '1';
    btn_set_speedhack2.Click;
    ttimer(sender).enabled := false;
  end;
end;

procedure TMainForm.Hotkey2(command: integer);
type
  p_notify_event = ^TNotifyEvent;
var
  i: integer;
  a, b: single;
  s: string;

  hk: t_memory_record_hotkey;
  gh: t_generic_hotkey;

  h_other_win : THandle;
  other_thread_id : DWORD;
  CurrentThreadID : DWORD;
  lock_time_out: DWORD;
  pid: dword;
begin

    case command of
      0:
      begin
        {$ifdef windows}
        GetWindowThreadProcessId(GetForegroundWindow, pid);
        ce_open_process(pid);
        {$endif}
      end;
      1:
      begin
        {$ifdef windows}
        if advanced_options.Pausebutton.Down then
        begin
          errorbeep;
          exit;
        end;

        h_other_win := GetForegroundWindow;
        GetWindowThreadProcessID( h_other_win, other_thread_id);
        CurrentThreadID := GetCurrentThreadID;

        if CurrentThreadID <> other_thread_id then
        begin
          AttachThreadInput( CurrentThreadID, other_thread_id, true);
          SystemParametersInfo(SPI_GETFOREGROUNDLOCKTIMEOUT, 0, @lock_time_out, 0);
          SystemParametersInfo(SPI_SETFOREGROUNDLOCKTIMEOUT, 0, nil, 0);
          AllowSetForegroundWindow(ASFW_ANY);
        end;

        beep;

        if form_settings.frame_hotkey_config.cb_hide_all_windows.Checked then
        begin
          toggle_window;

          if form_settings.frame_hotkey_config.cb_center_on_popup.Checked then
            if not allwindowsareback then
              setwindowpos(mainform.Handle, HWND_NOTOPMOST, (screen.Width div 2) -
                (mainform.Width div 2), (screen.Height div 2) -
                (mainform.Height div 2), mainform.Width, mainform.Height,
                SWP_NOZORDER or SWP_NOACTIVATE);

          if not allwindowsareback then
          begin
            application.BringToFront;
            if CurrentThreadID <> other_thread_id then
            begin
              SystemParametersInfo(SPI_SETFOREGROUNDLOCKTIMEOUT, 0, @lock_time_out, 0);
              AttachThreadInput( CurrentThreadID, other_thread_id, false);
            end;
          end
          else
            setforegroundwindow(lastforeground);

          adjustbringtofronttext;
          exit;
        end;

        application.BringToFront;
        SetForegroundWindow(mainform.Handle);

        mainform.SetFocus;

        if CurrentThreadID <> other_thread_id then
        begin
          SystemParametersInfo(SPI_SETFOREGROUNDLOCKTIMEOUT, 0, @lock_time_out, 0);
          AttachThreadInput( CurrentThreadID, other_thread_id, false);
        end;

        if form_settings.frame_hotkey_config.cb_center_on_popup.Checked then
          setwindowpos(mainform.Handle, HWND_NOTOPMOST, (screen.Width div 2) -
            (mainform.Width div 2), (screen.Height div 2) -
            (mainform.Height div 2), mainform.Width, mainform.Height,
            SWP_NOZORDER or SWP_NOACTIVATE);

        formstyle := fsStayOnTop;
        {$endif}
      end;

      2:
      begin
        with advanced_options do
        begin
          pausedbyhotkey := True;
          pausebutton.down := not pausebutton.down;
          pausebutton.Click;
          pausedbyhotkey := False;
        end;
      end;

      3:
      begin
        if cb_speedhack.Enabled then
        begin
          try
            cb_speedhack.Checked := not cb_speedhack.Checked;
            btn_set_speedhack2.Click;
            beep;
          except
            errorbeep;
          end;
        end;
      end;

      4:
      begin
        if cb_speedhack.Enabled then
        begin
          try
            cb_speedhack.Checked := True;

            if cb_speedhack.Checked then
            begin
              edit_sh2.Text := format('%.3f', [speedhackspeed1.speed]);
              btn_set_speedhack2.Click;

              if speedhackspeed1.disablewhenreleased then
              begin
                if speedhack_disable_timer = nil then
                begin
                  speedhack_disable_timer := TTimer.create(self);
                  speedhack_disable_timer.OnTimer := @check_for_speedhack_key;
                end;

                speedhack_disable_timer.Interval := hotkey_poll_interval;
                speedhack_disable_timer.Tag := 1;
                speedhack_disable_timer.enabled := true;
              end;

            end;
          except
            errorbeep;
          end;
        end;
      end;

      5:
      begin
        if cb_speedhack.Enabled then
        begin
          cb_speedhack.Checked := True;
          if cb_speedhack.Checked then
          begin
            edit_sh2.Text := format('%.3f', [speedhackspeed2.speed]);
            btn_set_speedhack2.Click;

            if speedhackspeed2.disablewhenreleased then
            begin
              if speedhack_disable_timer = nil then
              begin
                speedhack_disable_timer := TTimer.create(self);
                speedhack_disable_timer.OnTimer := @check_for_speedhack_key;
              end;

              speedhack_disable_timer.Interval := hotkey_poll_interval;
              speedhack_disable_timer.Tag := 2;
              speedhack_disable_timer.enabled := true;
            end;
          end;
        end;
      end;

      6:
      begin
        if cb_speedhack.Enabled then
        begin
          cb_speedhack.Checked := True;
          if cb_speedhack.Checked then
          begin
            edit_sh2.Text := format('%.3f', [speedhackspeed3.speed]);
            btn_set_speedhack2.Click;

            if speedhackspeed3.disablewhenreleased then
            begin
              if speedhack_disable_timer = nil then
              begin
                speedhack_disable_timer := TTimer.create(self);
                speedhack_disable_timer.OnTimer := @check_for_speedhack_key;
              end;

              speedhack_disable_timer.Interval := hotkey_poll_interval;
              speedhack_disable_timer.Tag := 3;
              speedhack_disable_timer.enabled := true;
            end;
          end;
        end;
      end;

      7:
      begin
        if cb_speedhack.Enabled then
        begin
          cb_speedhack.Checked := True;
          if cb_speedhack.Checked then
          begin
            edit_sh2.Text := format('%.3f', [speedhackspeed4.speed]);
            btn_set_speedhack2.Click;

            if speedhackspeed4.disablewhenreleased then
            begin
              if speedhack_disable_timer = nil then
              begin
                speedhack_disable_timer := TTimer.create(self);
                speedhack_disable_timer.OnTimer := @check_for_speedhack_key;
              end;

              speedhack_disable_timer.Interval := hotkey_poll_interval;
              speedhack_disable_timer.Tag := 4;
              speedhack_disable_timer.enabled := true;
            end;
          end;
        end;
      end;

      8:
      begin
        if cb_speedhack.Enabled then
        begin
          cb_speedhack.Checked := True;
          if cb_speedhack.Checked then
          begin
            edit_sh2.Text := format('%.3f', [speedhackspeed5.speed]);
            btn_set_speedhack2.Click;

            if speedhackspeed5.disablewhenreleased then
            begin
              if speedhack_disable_timer = nil then
              begin
                speedhack_disable_timer := TTimer.create(self);
                speedhack_disable_timer.OnTimer := @check_for_speedhack_key;
              end;

              speedhack_disable_timer.Interval := hotkey_poll_interval;
              speedhack_disable_timer.Tag := 5;
              speedhack_disable_timer.enabled := true;
            end;
          end;
        end;
      end;

      9:
      begin
        try
          if cb_speedhack.Enabled then
          begin
            cb_speedhack.Checked := True;
            if cb_speedhack.Checked then
            begin
              a := strtofloat(edit_sh2.Text);
              a := a + speedupdelta;
              edit_sh2.Text := format('%.3f', [a]);
              btn_set_speedhack2.Click;
            end;
          end;
        except

        end;
      end;

      10:
      begin
        try
          if cb_speedhack.Enabled then
          begin
            cb_speedhack.Checked := True;
            if cb_speedhack.Checked then
            begin
              b := strtofloat(edit_sh2.Text);
              b := b - slowdowndelta;
              edit_sh2.Text := format('%.3f', [b]);
              btn_set_speedhack2.Click;
            end;
          end;
        except

        end;
      end;

      11..19:
      begin
        if vartype.Enabled then
          vartype.ItemIndex := command-11
        else
        begin
          errorbeep;
        end;
      end;

      20:
      begin

        if not btn_new_scan.Enabled then
          exit;

        i := vartype.ItemIndex;

        if btn_new_scan.Caption = str_new_scan then
          btn_new_scan.Click;

        vartype.ItemIndex := i;
        vartype.OnChange(vartype);
      end;

      21:
      begin

        if not btn_new_scan.Enabled then
          exit;

        i := vartype.ItemIndex;
        s := scanvalue.Text;
        if s = '' then
          exit;

        if btn_new_scan.Caption = str_new_scan then
          btn_new_scan.Click;

        vartype.ItemIndex := i;
        vartype.OnChange(vartype);

        scanvalue.Text := s;
        btn_new_scan.Click;
      end;

      22:
      begin

        if not btn_new_scan.Enabled then
          exit;

        i := vartype.ItemIndex;

        if btn_new_scan.Caption = str_new_scan then
          btn_new_scan.Click;

        vartype.ItemIndex := i;
        vartype.OnChange(vartype);

        scantype.ItemIndex := scantype.Items.IndexOf(str_unknown_initial_value);
        scantype.OnChange(scantype);

        btn_new_scan.Click;
      end;

      23:
      begin

        if not btn_new_scan.Enabled then
          exit;

        if btn_next_scan.Enabled then
        begin
          scantype.ItemIndex := scantype.Items.IndexOf(StrExactValue);
          scantype.OnChange(scantype);

          btn_next_scan.click;
        end
        else
          Errorbeep;
      end;

      24:
      begin

        if not btn_new_scan.Enabled then
          exit;

        if btn_next_scan.Enabled then
        begin
          scantype.ItemIndex := scantype.Items.IndexOf(str_increased_value);
          scantype.OnChange(scantype);

          btn_next_scan.click;
        end
        else
          Errorbeep;
      end;

      25:
      begin

        if not btn_new_scan.Enabled then
          exit;

        if btn_next_scan.Enabled then
        begin
          scantype.ItemIndex := scantype.Items.IndexOf(str_decreased_value);
          scantype.OnChange(scantype);

          btn_next_scan.click;
        end
        else
          Errorbeep;
      end;

      26:
      begin

        if not btn_new_scan.Enabled then
          exit;

        if btn_next_scan.Enabled then
        begin
          i := scantype.Items.IndexOf(str_changed_value);
          if i <> -1 then
          begin
            scantype.ItemIndex := i;
            scantype.OnChange(scantype);

            btn_next_scan.click;
          end;
        end
        else
          Errorbeep;
      end;

      27:
      begin

        if not btn_new_scan.Enabled then
          exit;

        if btn_next_scan.Enabled then
        begin
          i := scantype.Items.IndexOf(str_unchanged_value);
          if i <> -1 then
          begin
            scantype.ItemIndex := i;
            scantype.OnChange(scantype);

            btn_next_scan.click;
          end;
        end
        else
          Errorbeep;
      end;

      28:
      begin
        if cb_compare_to_saved_scan.enabled then
          cb_compare_to_saved_scan.checked := not cb_compare_to_saved_scan.checked;
      end;

      29:
      begin

        if not btn_new_scan.Enabled then
          exit;

        if undo_scan.Enabled then
          undo_scan_click(nil)
        else
          Errorbeep;
      end;

      30:
      begin
        if cancelbutton <> nil then
          cancelbutton.Click;
      end;

      31:
      begin

        if memory_browser.mi_debug_run.enabled then
          memory_browser.mi_debug_run.Click;

      end;

    end;

end;

procedure TMainForm.hotkey(var message: TMessage);
begin
  {$ifdef windows}

  if (form_hotkey <> nil) and (form_hotkey.Visible) then
    exit;

  if message.wparam = 0 then
  begin
    try
      unregisterhotkey(mainform.handle, 0);

      if advanced_options.Pausebutton.Down then
      begin
        beep;
        sleep(100);
        beep;
        sleep(100);
        beep;
        sleep(100);
        exit;
      end;

      beep;

      if form_settings.frame_hotkey_config.cb_hide_all_windows.Checked then
      begin
        toggle_window;

        if form_settings.frame_hotkey_config.cb_center_on_popup.Checked then
          if not allwindowsareback then
            setwindowpos(mainform.Handle, HWND_NOTOPMOST, (screen.Width div 2) -
              (mainform.Width div 2), (screen.Height div 2) - (mainform.Height div
              2), mainform.Width, mainform.Height, SWP_NOZORDER or SWP_NOACTIVATE);

        if not allwindowsareback then
          application.BringToFront
        else
        begin
          setforegroundwindow(lastforeground);
        end;

        adjustbringtofronttext;
        exit;
      end;

      application.BringToFront;

      if form_settings.frame_hotkey_config.cb_center_on_popup.Checked then
        setwindowpos(mainform.Handle, HWND_NOTOPMOST, (screen.Width div 2) -
          (mainform.Width div 2), (screen.Height div 2) - (mainform.Height div
          2), mainform.Width, mainform.Height, SWP_NOZORDER or SWP_NOACTIVATE);

      formstyle := fsStayOnTop;

    finally
      registerhotkey(mainform.handle, 0, message.lparamlo, message.LParamHi);
    end;
  end;

  if message.WParam = 2 then
  begin

    try
      unregisterhotkey(mainform.handle, 2);
      if cb_speedhack.Enabled then
      begin
        beep;
        cb_speedhack.Checked := not cb_speedhack.Checked;
      end;
    finally
      registerhotkey(mainform.handle, 2, message.lparamlo, message.LParamHi);
    end;

  end;
  {$endif}
end;

procedure TMainForm.plugin_sync(var m: TMessage);
var
  func: t_plugin_func;
  params: pointer;
begin
  func := t_plugin_func(pointer(m.wparam));
  params := pointer(m.lparam);

  m.Result := ptruint(func(params));
end;

procedure TMainForm.ShowError;
var fn: string;
  nosaveerror: boolean;
  s: string;
  path: string;
begin

  try
    nosaveerror := false;
    fn := ExtractFileName(SaveDialog1.filename);
    if fn = '' then
    begin
      fn := 'noname.ct';
      path := opendialog1.InitialDir;
    end
    else
    begin
      if lowercase(ExtractFileExt(fn)) <> '.ct' then
        fn := fn+'.ct';

      path := ExtractFilePath(SaveDialog1.filename);
    end;

    fn := 'ExceptionAutoSave_'+fn;
    fn := path+fn;
    save_table(fn);
    nosaveerror := true;
  except
  end;

  if nosaveerror then
  begin
    s := currentexceptionerror+#13#10+'The current table has been saved to '+fn;
    MessageDlg(s, mterror, [mbok], 0);
  end
  else
  begin
    MessageDlg(currentexceptionerror, mterror, [mbok], 0);
  end;

end;

function TMainForm.get_selected_variable_type: t_variable_type;
begin
  Result := get_var_type2;
end;

function TMainForm.get_scan_start: ptruint;
begin
  try
    Result := symhandler.get_address_from_name(from_address.Text);
  except
    raise Exception.Create(Format(rs_invalid_start_address, [from_address.Text]));
  end;
end;

procedure TMainForm.set_scan_start(newscanstart: ptruint);
begin
  from_address.Text := inttohex(newscanstart, 8);
end;

function TMainForm.get_scan_stop: ptruint;
begin
  try
    Result := symhandler.get_address_from_name(to_address.Text);
  except
    raise Exception.Create(Format(rs_invalid_stop_address, [to_address.Text]));
  end;
end;

procedure TMainForm.set_scan_stop(newscanstop: ptruint);
begin
  to_address.Text := inttohex(newscanstop, 8);
end;

function TMainForm.get_fastscan: boolean;
begin
  Result := cb_fast_scan.Enabled and cb_fast_scan.Checked;
end;

procedure TMainForm.set_fast_scan(state: boolean);
begin
  cb_fast_scan.Checked := state;
end;

function TMainForm.get_rounding_type: t_rounding_type;
begin
  Result := rt_truncated;
  if rt1.Checked then
    Result := rt_rounded
  else
  if rt2.Checked then
    Result := rt_extremerounded
  else
  if rt3.Checked then
    Result := rt_truncated;
end;

procedure TMainForm.set_rounding_type(rt: t_rounding_type);
begin
  case rt of
    rt_rounded: rt1.Checked;
    rt_extremerounded: rt2.Checked;
    rt_truncated: rt3.Checked;
  end;
end;

procedure TMainForm.setfoundcount(x: int64);
var
  xdouble: double;
begin
  ffoundcount := x;
  xdouble := x;
  foundcountlabel.Caption := Format('%.0n', [xdouble]);
end;

procedure TMainForm.destroy_cancel_button;
begin
  if cancelbutton <> nil then
    FreeAndNil(cancelbutton);
  if cancelbuttonenabler <> nil then
    FreeAndNil(cancelbuttonenabler);
end;

procedure TMainForm.spawn_cancel_button;
begin
  cancelbutton := TButton.Create(self);
  with cancelbutton do
  begin
    Anchors := btn_new_scan.Anchors;
    top := btn_new_scan.top;
    left := btn_new_scan.left;
    Width := (btn_next_scan.left + btn_next_scan.Width) - left;
    Height := btn_new_scan.Height;
    Caption := rsCancel;
    onclick := @cancelbuttonclick;
    Enabled := False;
    tag := 0;

    Hint := rs_this_button_will_try_to_cancel_the_current_scan_click_twice_t;
    ParentShowHint := False;
    ShowHint := True;

    cancelbutton.Anchors := [];
    cancelbutton.AnchorSideLeft.Control := btn_new_scan;
    cancelbutton.AnchorSideLeft.Side := asrLeft;
    cancelbutton.Anchors := [akLeft, akTop];
    cancelbutton.name := 'CancelButton';

    parent := panel5;
  end;

  cancelbuttonenabler := TTimer.Create(self);

  with cancelbuttonenabler do
  begin
    interval := 2000;
    OnTimer := @cancelbuttonenabler_interval;
    Enabled := True;
  end;
end;

procedure TMainForm.disable_gui;
begin
  set_gb_scan_options_enabled(False);

  scanvalue.Enabled := False;
  if scanvalue2 <> nil then
  begin
    scanvalue2.Enabled := False;
    andlabel.Enabled := False;
    scan_text2.Enabled := False;
  end;

  vartype.Enabled := False;
  scantype.Enabled := False;
  scan_text.Enabled := False;
  lbl_scan_type.Enabled := False;
  lbl_value_type.Enabled := False;
  cb_hexadecimal.Enabled := False;
  cb_case_sensitive.Enabled := False;

  btn_new_scan.Enabled := False;
  btn_next_scan.Enabled := False;
  undo_scan.Enabled := False;

  cb_not.Enabled := false;
  cb_lua_formula.enabled := false;
  cb_new_lua_state.enabled := false;

  mi_add_tab.enabled := false;
  if scantablist <> nil then
    scantablist.Enabled := false;
end;

procedure TMainForm.enable_gui(isnextscan: boolean);
var
  scanstarted: boolean;
begin

  scanstarted := btn_new_scan.Caption = str_new_scan;

  if not scanstarted then
  begin
    set_gb_scan_options_enabled(True);
  end;

  scanvalue.Enabled := True;
  if scanvalue2 <> nil then
  begin
    scanvalue2.Enabled := True;
    andlabel.Enabled := True;
    scan_text2.Enabled := True;
  end;
  btn_new_scan.Enabled := True;

  undo_scan.Enabled := isnextscan and (memscan <> nil) and memscan.canUndo;
  btn_next_scan.Enabled := scanstarted;
  vartype.Enabled := not scanstarted;
  scantype.Enabled := True;
  scan_text.Enabled := True;
  lbl_scan_type.Enabled := True;
  lbl_value_type.Enabled := True;
  cb_hexadecimal.Enabled := True;
  cb_case_sensitive.Enabled := True;
  cb_not.enabled := true;
  cb_lua_formula.enabled := true;
  cb_new_lua_state.enabled := true;

  scanvalue.Visible := True;
  scan_text.Visible := True;

  update_scan_type;
  Scantype.ItemIndex := 0;

  set_expected_table_name;

  cb_speedhack.Enabled := True;
  cb_unrandomizer.Enabled := True;

  mi_add_tab.enabled := true;
  if scantablist <> nil then
    scantablist.Enabled := true;

end;

procedure TMainForm.toggle_window;
var
  c: integer;
begin
  toggle_windows := t_toggle_windows.Create(False);
  c := 0;
  while toggle_windows <> nil do
  begin
    if c = 500 then
    begin
      freeandnil(toggle_windows);
      raise Exception.Create(str_window_failed_to_hide);
    end;
    sleep(10);
    Inc(c);
  end;
end;

procedure TMainForm.exceptionhandler(Sender: TObject; E: Exception);
var
  s: string;
  op: string;
begin
  s := {$ifdef THREADNAMESUPPORT}GetThreadName+': '+{$endif}'Unhandled exception: '+e.message+' (Exception class '+ e.ClassName+')';

  {$ifdef windows}
  if e is EAccessViolation then
  begin
    case EAccessViolation(e).ExceptionRecord^.ExceptionInformation[0] of
      0: op := 'read';
      1: op := 'write to';
      8: op := 'execute';
      else op := 'do something weird with';
    end;

    s := s+' (tried to '+op+' address '+inttohex(qword(EAccessViolation(e).ExceptionRecord^.ExceptionInformation[1]), 8)+')';
  end;
  {$endif}

  if trace_exceptions then
  begin
    DebugLn(s);

    DumpExceptionBackTrace;

    s := s+#13#10'Please send the cedebug.txt file to Dark Byte. Thanks';
  end;

  if showing_exception then exit;

  if exceptionerrorcs.TryEnter then
  begin
    if not showing_exception then
    begin
      currentexceptionerror := s;

      showing_exception := true;
      if MainThreadID = GetCurrentThreadId then
        showerror
      else
        tthread.Synchronize(nil, @showerror);

      showing_exception := false;
    end;

    exceptionerrorcs.leave;
  end;
end;

function TMainForm.check_if_saved: boolean;
var
  help: word;
begin
  Result := not editedsincelastsave;

  if itemshavechanged then
    Result := False;

  if not Result then
  begin
    help := messagedlg(str_ask_to_save, mtConfirmation, mbYesNoCancel, 0);
    case help of
      mrCancel: Result := False;
      mrYes:
      begin

        SaveButton.click;
        result := not save_got_canceled;
      end;
      else
        Result := True;
    end;
  end;
end;

procedure TMainForm.cb_percentage_on_change(Sender: TObject);
begin
  if cbpercentage.Checked then
  begin
    create_scan_value2;
    scan_text.Caption := rsValue;
    scan_text2.Caption := rsValue;
  end
  else
  begin
    if ScanType.Text <> str_value_between then
    begin
      scan_text.Caption := str_scantextcaptionto_value;
      destroy_scan_value2;
    end
    else
    begin
      scan_text.Caption := str_scantextcaptionto_value;
      scan_text2.Caption := str_scantextcaptionto_value;
    end;
  end;
end;

procedure TMainForm.create_cb_percentage;
begin
  cbpercentage.visible := true;

  if ScanType.Text = str_value_between then
    cbpercentage.Caption := rs_between
  else
    cbpercentage.Caption := rs_at_least_xx;

  update_float_related_positions;
end;

procedure TMainForm.destroy_cb_percentage;
begin
  cbpercentage.Visible := false;
end;

procedure TMainForm.create_scan_value2;
begin
  scan_text2.Caption := scan_text.Caption;

  andlabel.Visible := true;
  scanvalue2.visible := true;
  scan_text2.visible := true;

  panel5.OnResize(panel5);
end;

procedure TMainForm.destroy_scan_value2;
begin
  scanvalue2.visible := false;
  scan_text2.visible := false;
  andlabel.visible := false;
end;

procedure TMainForm.update_scan_type;
var
  OldText: string;
  OldIndex: integer;
  hexvis: boolean;
  floatvis: boolean;
  t: TStringList;
  old, old2: TNotifyEvent;
  ct: t_custom_type;
begin
  old := scantype.OnChange;
  old2 := scantype.OnSelect;
  scantype.OnChange := nil;
  scantype.OnSelect := nil;
  ct := t_custom_type(vartype.Items.Objects[vartype.itemindex]);

  try
    OldIndex := Scantype.ItemIndex;
    OldText := Scantype.Text;
    hexvis := True;
    floatvis := False;

    ScanType.Items.Clear;

    scan_text.Caption := str_scantextcaptionto_value;

    if (varType.ItemIndex in [VARTYPE_INDEX_BYTE, VARTYPE_INDEX_WORD, VARTYPE_INDEX_DWORD, VARTYPE_INDEX_QWORD,
                              VARTYPE_INDEX_SINGLE, VARTYPE_INDEX_DOUBLE, VARTYPE_INDEX_ALL, VARTYPE_INDEX_GROUPED]) or
       (vartype.ItemIndex >= VARTYPE_INDEX_CUSTOMBASE) then
    begin
      if (ct <> nil) and ct.script_uses_string then
      begin
        scan_text.Caption := str_scantextcaptiontotext;
        ScanType.Items.Add(strsearch_for_text);
        hexvis := False;
      end
      else
      begin

        if (vartype.ItemIndex in [VARTYPE_INDEX_SINGLE, VARTYPE_INDEX_DOUBLE, VARTYPE_INDEX_ALL, VARTYPE_INDEX_GROUPED]) or (vartype.ItemIndex >= VARTYPE_INDEX_CUSTOMBASE) then
        begin

          if (ct = nil) or (ct.script_uses_float) then
          begin
            if oldindex = 0 then
              floatvis := True;

            if vartype.ItemIndex <> VARTYPE_INDEX_ALL then
              hexvis := False;
          end;
        end;

        ScanType.Items.Add(strExactValue);
        ScanType.Items.Add(strbigger_than);
        ScanType.Items.Add(str_smaller_than);
        ScanType.Items.Add(str_value_between);

        if btn_next_scan.Enabled then
        begin
          scantype.Items.Add(str_increased_value);
          Scantype.Items.Add(str_increased_value_by);
          ScanType.Items.Add(str_decreased_value);
          ScanType.Items.Add(str_decreased_value_by);
          ScanType.Items.add(str_changed_value);
          ScanType.Items.Add(str_unchanged_value);
          ScanType.Items.Add(str_ignore_value);

          cb_compare_to_saved_scan.visible := true;
          t := tstringlist.create;
          if memscan.getsavedresults(t)>1 then
            cb_compare_to_saved_scan.caption := rs_compare_to_saved_scan
          else
            cb_compare_to_saved_scan.caption := str_compare_to_first_scan;

          t.free;
        end
        else
        begin
          ScanType.Items.Add(str_unknown_initial_value);

        end;
      end;
    end
    else

      case varType.ItemIndex of
        VARTYPE_INDEX_BINARY:
        begin
          ScanType.Items.Add(strExact);

        end;

        VARTYPE_INDEX_TEXT:
        begin
          scan_text.Caption := str_scantextcaptiontotext;
          ScanType.Items.Add(strsearch_for_text);

          hexvis := False;
        end;

        VARTYPE_INDEX_AOB:
        begin
          scan_text.Caption := vartype.Items[8];
          ScanType.Items.Add(str_search_for_array);

        end;

      end;
    Scantype.DropDownCount := Scantype.items.Count;

    if (oldtext = str_unknown_initial_value) and (btn_next_scan.Enabled) then
      scantype.ItemIndex := 0
    else
      scantype.ItemIndex := oldindex;

    if (scantype.Text = str_increased_value_by) or (scantype.Text = str_decreased_value_by) or
      (scantype.Text = str_value_between) then
    begin
      if btn_next_scan.Enabled then
        create_cb_percentage;

    end
    else
    begin
      destroy_cb_percentage;

    end;

    if scantype.Text = str_value_between then
      create_scan_value2
    else
      destroy_scan_value2;

    if (scantype.Text = str_increased_value) or (scantype.Text = str_decreased_value) or
      (scantype.Text = str_changed_value) or (scantype.Text = str_unchanged_value) or
      (scantype.Text = str_unknown_initial_value) or (scantype.Text = str_ignore_value) then
    begin
      scan_text.Visible := False;
      Scanvalue.Visible := False;
      cb_hexadecimal.Visible := False;
      cb_not.visible := false;
    end
    else
    begin
      scan_text.Visible := True;
      Scanvalue.Visible := True;
      cb_hexadecimal.Visible := hexvis;

      cb_not.Visible := not ((vartype.itemindex in [VARTYPE_INDEX_BINARY, VARTYPE_INDEX_TEXT, VARTYPE_INDEX_AOB, VARTYPE_INDEX_GROUPED]) or ((ct <> nil) and ct.script_uses_string));
    end;

    pnl_float.Visible := floatvis;

    if rb_bit.Visible then
      cb_hexadecimal.Visible := False;

    pnl_scan_value_options.visible := (cb_hexadecimal.Visible or rb_dec.visible or rb_bit.Visible);

    if (scantype.ItemIndex <> -1) and (scantype.ItemIndex < scantype.Items.Count) then
    begin
      if not ((scantype.items[scantype.ItemIndex] = str_compare_to_saved_scan) or
        (scantype.items[scantype.ItemIndex] = str_compare_to_last_scan)) then
        last_scan_type := scantype.ItemIndex;
    end;

    if (not cb_hexadecimal.Visible) and (cb_hexadecimal.checked) then
    begin
      cb_hexadecimal.checked := hexvis;
    end;

    update_float_related_positions;

    cb_repeat_until_stopped.visible := get_scan_type = so_unchanged;

    cb_lua_formula.visible := (get_scan_type = so_exact_value) and (get_var_type in [vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double, vt_custom, vt_all]) and ((ct = nil) or (not ct.script_uses_string));
    cb_new_lua_state.visible := cb_lua_formula.checked;
  finally
    scantype.OnChange := old;
    scantype.OnSelect := old2;
  end;
end;

procedure TMainForm.reinterpret_addresses;
begin
  if addresslist <> nil then
    addresslist.reinterpret_addresses;
end;

procedure TMainForm.add_auto_assemble_script(script: string);
begin
  addresslist.add_auto_assemble_script(script);
end;

procedure TMainForm.add_to_record(Line: integer; node: TTreenode = nil;
  attachmode: TNodeAttachMode = naAdd);
var
  Address: ptrUint;
  startbit: integer;
  i, l: integer;

  vt: t_variable_type;
  tempvartype: t_variable_type;
  addressstring: string;
  newaddresstring: string;

  ct: t_custom_type;
  customname: string;
  m: t_memory_record;
  ga: p_group_address;

  gcp: t_groupscan_command_parser;

  extra: dword;
  value: string;
begin
  if (foundlist = nil) or (addresslist = nil) or (memscan = nil) then exit;

  try

  customname := '';
  l := 0;
  startbit := 0;
  extra := 0;
  ct := nil;
  gcp := nil;
  ga := nil;

  vt := get_var_type;
  if vt = vt_binary then
  begin
    startbit := foundlist.get_start_bit(line);
    l := memscan.Getbinarysize;
  end
  else
  if vt = vt_all then
  begin
    address := foundlist.GetAddress(line, extra, Value);

    if extra >= $1000 then
    begin
      ct := t_custom_type(custom_types[extra - $1000]);
      customname := ct.Name;
      vt := vt_custom;
    end
    else
    begin
      ct := nil;
      vt := t_variable_type(foundlist.get_start_bit(line));
    end;

  end
  else
  if vt = vt_custom then
  begin
    ct := t_custom_type(vartype.items.objects[vartype.ItemIndex]);
    customname := ct.Name;
  end
  else
  begin
    startbit := 0;
    l := foundlist.GetVarLength;
  end;
  address := foundlist.GetAddress(line);

  if foundlist.in_module(line) then
    addressString := foundlist.get_module_name_plus_offset(line)
  else
    addressstring := inttohex(address, 8);

  if vt = vt_grouped then
  begin
    ga := foundlist.get_group_address(line);
    if ga = nil then
      raise exception.create(rs_groupscan_data_invalid);

    gcp := foundlist.get_gcp;
    if gcp = nil then
      raise exception.create(rs_groupscan_result_with_no_groupscanparser);

    for i := 0 to length(gcp.elements)-1 do
    begin
      if gcp.elements[i].picked then
      begin
        if gcp.elements[i].customtype <> nil then
          customname := gcp.elements[i].customtype.name
        else
          customname := '';

        l := gcp.elements[i].bytesize;

        vt := gcp.elements[i].vartype;
        if vt = vtUnicodeString then
        begin
          vt := vtString;
          l := l div 2;
        end;

        newaddresstring := addressstring+'+'+inttohex(ga^.offsets[i], 1);
        addresslist.addaddress(str_no_description, newaddresstring, [], 0, vt, customname, l, 0, gcp.elements[i].vartype = vtUnicodeString, node, attachmode);
      end;
    end;

  end
  else
  begin
    m := addresslist.addaddress(str_no_description, addressString, [], 0,
      vt, customname, l, startbit, False, node, attachmode);

    m.show_as_hex := foundlist.is_hexadecimal;

    if m.VarType = vt_binary then
      m.Extra.bit_data.showasbinary := rb_bit.Checked
    else
    if (m.VarType = vtString) then
    begin
      m.Extra.stringData.unicode := foundlist.isUnicode;
      m.Extra.stringData.codepage := memscan.codePage;
    end;
  end;

  except end;
end;

procedure TMainForm.set_expected_table_name;
var
  fname: string;
  expectedfilename: string;
begin
  if user_defined_table_name <> '' then exit;

  Fname := copy(processlabel.Caption, pos('-', processlabel.Caption) + 1,
    length(processLabel.Caption));

  if (length(fname)>3) and (FName[length(FName) - 3] = '.') then
    expectedFilename := copy(FName, 1, length(FName) - 4)
  else
    expectedFilename := FName;

  savedialog1.FileName := expectedFilename;
  Opendialog1.FileName := expectedFilename;
end;

function TMainForm.openprocess_prologue: boolean;
begin
  if (processid <> 0) and Globals.sync_symbols then
    sync_symbols_now;

  Result := False;

  if flash_process_button <> nil then
  begin
    flash_process_button.Terminate;
    FreeAndNil(flash_process_button);
  end;

  canceled := False;
  Result := True;
end;

procedure TMainForm.open_process_epilogue(oldprocessname: string; oldprocess: dword; oldprocesshandle: dword; autoattachopen: boolean);
var
  i, j: integer;
  fname, expectedfilename: string;
  path: string;

  wasActive: boolean;
  do_not_open_associated_table: boolean;
begin
  if MainThreadID <> GetCurrentThreadId then
  begin
    currentexceptionerror := 'openProcessEpilogue wasn''t called from the main GUI thread. Do not do this!';
    tthread.Synchronize(nil, @ShowError);
    exit;
  end;

  try
    if getConnection <> nil then
      update_network_options;
  except end;

  do_not_open_associated_table := false;

  outputdebugstring('openProcessEpilogue called');

  try

  if (oldprocess <> processid) and sync_symbols and symsync_clear_symbol_list_when_opening_a_different_process then
    symhandler.delete_all_userdefined_symbols;

  if sync_symbols then
    sync_symbols_now(true);

  symhandler.reinitialize(true);

  reinterpret_addresses;

  mi_network.visible := processhandler.is_network;

  if oldprocess = 0 then
    memory_browser.setcodeanddatabase;

  outputdebugstring('After setcodeanddatabase');

  if processid = $FFFFFFFF then
  begin
    if ProcessHandler.ProcessHandle <> QWORD(-2) then
      processlabel.Caption := str_physical_memory;

    cb_pause_while_scanning.visible := false;

    if cbsaferPhysicalMemory = nil then
    begin
      cbsaferPhysicalMemory := tcheckbox.create(self);
      cbsaferPhysicalMemory.Caption := str_safer_physical_memory;
      cbsaferPhysicalMemory.Checked := {$ifdef windows}dbk32functions.saferQueryPhysicalMemory{$else}false{$endif};
      cbsaferPhysicalMemory.AnchorSame(akTop, cb_pause_while_scanning);
      cbsaferPhysicalMemory.AnchorSame(akLeft, cb_pause_while_scanning);
      cbsaferPhysicalMemory.AnchorSame(akRight, cb_pause_while_scanning);
      cbsaferPhysicalMemory.AnchorSame(akBottom, cb_pause_while_scanning);
      cbsaferPhysicalMemory.BorderSpacing.Assign(cb_pause_while_scanning.BorderSpacing);
      cbsaferPhysicalMemory.OnChange := @cb_safer_physical_memory_change;
      cbsaferPhysicalMemory.Parent := cb_pause_while_scanning.Parent;
      cbsaferPhysicalMemory.Name := 'cbsaferPhysicalMemory';
    end;
  end
  else
  begin
    if cbSaferPhysicalMemory <> nil then
    begin
      freeandnil(cbsaferPhysicalMemory);
      cb_pause_while_scanning.Visible := true;
    end;
  end;

  if (processhandle = 0) then
  begin
    outputdebugstring('processhandle is 0, so disabling gui');

    if btn_new_scan.Caption = str_new_scan then
      btn_new_scan.click;

    foundcount := 0;
    if foundlist <> nil then
      foundlist.Clear;

    btn_new_scan.Caption := str_first_scan;

    set_gb_scan_options_enabled(False);

    scanvalue.Enabled := False;
    btn_new_scan.Enabled := False;
    btn_next_scan.Enabled := False;
    vartype.Enabled := False;
    scantype.Enabled := False;
    scan_text.Enabled := False;
    lbl_scan_type.Enabled := False;
    lbl_value_type.Enabled := False;

    scanvalue.Visible := False;
    scan_text.Visible := False;
    scanvalue.Text := '';
    cb_hexadecimal.Enabled := False;
    cb_case_sensitive.Enabled := False;
    cb_not.Visible := false;

    update_scan_type;
    Scantype.ItemIndex := 0;

    cb_speedhack.Enabled := False;
    cb_unrandomizer.Enabled := False;

    if processid <> $FFFFFFFF then
    begin
      processlabel.Caption := strError;
      MessageDlg(str_errorwhile_opening_process{$ifdef darwin}+str_error_while_opening_process_mac{$endif}, mtError, [mbok], 0);
      exit;
    end
    else
    begin
      if processhandle <> qword(-2) then
        processlabel.Caption := str_physical_memory;
    end;

    update_scan_type;

    if scantablist <> nil then
      for i := 0 to scantablist.Count - 1 do
        save_current_state(p_scan_state(scantablist.TabData[i]), true);

  end;

  if (processID = oldProcess) then
    exit;

  outputdebugstring('oldprocessid != processid');

  cb_speedhack.Enabled := True;
  cb_unrandomizer.Enabled := True;

  if not autoattachopen then
  begin
    if (addresslist.Count > 0) or (advanced_options.count > 0) then
    begin
      if form_settings.cb_ask_to_clear_list_on_open.checked and (messagedlg(str_keep_list, mtConfirmation, [mbYes, mbNo], 0) = mrNo) then
      begin
        user_defined_table_name := '';
        ClearList;
      end
      else
      begin
        wasActive := False;
        do_not_open_associated_table := true;

        for i := 0 to addresslist.Count - 1 do
          if (addresslist[i].VarType = vt_auto_assembler) and (addresslist[i].active) then
          begin
            wasActive := True;
            break;
          end;

        if not wasActive then
        begin
          for i := 0 to advanced_options.count - 1 do
            if (advanced_options.code[i] <> nil) and advanced_options.code[i].changed then
            begin
              wasActive := True;
              break;
            end;
        end;

        if wasactive then
        begin
          if (messagedlg(rs_there_are_one_or_more_auto_assembler_entries_or_code_changes,
            mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
          begin
            addresslist.disable_all_without_execute;

            for i := 0 to advanced_options.count - 1 do
              if (advanced_options.code[i] <> nil) then advanced_options.code[i].changed := False;
          end;

        end;
      end;

    end;
  end
  else
  begin
    if (oldprocess <> 0) and (processid <> oldprocess) then
    begin
      cb_speedhack.Checked := false;
      addresslist.disable_all_without_execute;
      for i := 0 to advanced_options.count - 1 do
        if advanced_options.code[i] <> nil then advanced_options.code[i].changed := False;
    end;
  end;

  enable_gui(btn_next_scan.Enabled);

  Fname := copy(processlabel.Caption, pos('-', processlabel.Caption) +
    1, length(processLabel.Caption));

  if (length(fname)>3) and (FName[length(FName) - 3] = '.') then
    expectedFilename := copy(FName, 1, length(FName) - 4) + '.ct'
  else
    expectedFilename := FName + '.ct';

  if not (autoattachopen or do_not_open_associated_table) then
  begin
    path := '';

    if fileexists(tables_dir +  pathdelim + expectedfilename) then
      path := tables_dir +  pathdelim + expectedfilename
    else
    if fileexists(expectedfilename) then
      path := expectedfilename
    else if fileexists(debloat_engine_dir + expectedfilename) then
      path := debloat_engine_dir + expectedfilename
    else if fileexists( IncludeTrailingPathDelimiter(opendialog1.InitialDir)+expectedfilename) then
      path := IncludeTrailingPathDelimiter(opendialog1.InitialDir)+expectedfilename
    else if fileexists( IncludeTrailingPathDelimiter(extractfilepath(opendialog1.FileName))+expectedfilename) then
      path := IncludeTrailingPathDelimiter(extractfilepath(opendialog1.FileName))+expectedfilename;

    if path <> '' then
    begin
      if messagedlg(Format(rs_load_the_associated_table, [expectedFilename]),
        mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      begin
        autoopen := True;
        if fileexists(path) then
          opendialog1.FileName := path;

        LoadButton.Click;
      end;
    end;
  end;
  update_scan_type;

  if scantablist <> nil then
    for i := 0 to scantablist.Count - 1 do
      save_current_state(p_scan_state(scantablist.TabData[i]), true);

  {$ifdef darwin}
  if form_settings.cb_use_rosetta_debugserver.checked and form_settings.cb_attach_debugger_to_rosetta_on_process_open.checked and isProcessTranslated(processid) then
  begin
    if (not form_settings.cb_ask_to_attach_to_rosetta.Checked) or (MessageDlg('The selected process is running under Rosetta. To be able to edit programcode the debugger needs to be attached. Attach the debugger now?', mtConfirmation, [mbyes, mbno], 0) = mryes) then
      startdebuggerifneeded(false);
  end;
  {$endif}

  except end;

  outputdebugstring('openProcessEpilogue exit');

  if (processid <> 0) and (processid <> $FFFFFFFF) then
  begin
    try if gb_scan_options <> nil then set_gb_scan_options_enabled(True); except end;
    try if scanvalue <> nil then begin scanvalue.Enabled := True; scanvalue.Visible := True; end; except end;
    try if scantype <> nil then scantype.Enabled := True; except end;
    try if vartype <> nil then vartype.Enabled := True; except end;
    try if scan_text <> nil then begin scan_text.Enabled := True; scan_text.Visible := True; end; except end;
    try if cb_hexadecimal <> nil then cb_hexadecimal.Enabled := True; except end;
    try if cb_case_sensitive <> nil then cb_case_sensitive.Enabled := True; except end;
    try if cb_not <> nil then cb_not.Enabled := True; except end;
    try if cb_lua_formula <> nil then cb_lua_formula.Enabled := True; except end;
    try if cb_new_lua_state <> nil then cb_new_lua_state.Enabled := True; except end;
    try if lbl_scan_type <> nil then lbl_scan_type.Enabled := True; except end;
    try if lbl_value_type <> nil then lbl_value_type.Enabled := True; except end;
    try if btn_new_scan <> nil then btn_new_scan.Enabled := True; except end;
    try if cb_speedhack <> nil then cb_speedhack.Enabled := True; except end;
    try if cb_unrandomizer <> nil then cb_unrandomizer.Enabled := True; except end;
    try if (vartype <> nil) and (vartype.ItemIndex < 0) then vartype.ItemIndex := 3; except end;
    try if (scantype <> nil) and (scantype.ItemIndex < 0) then scantype.ItemIndex := 0; except end;
  end;

  if assigned(f_on_process_opened) then
    f_on_process_opened(processid, processhandle, processlabel.Caption);
end;

procedure TMainForm.show_process_list_button_click(Sender: TObject);
var
  oldprocess: Dword;
  resu: integer;
  oldprocesshandle: thandle;
  oldprocessname: string;
begin
  if not openprocess_prologue then
    exit;

  oldprocessname := copy(mainform.ProcessLabel.Caption, pos(
    '-', mainform.ProcessLabel.Caption) + 1, length(mainform.ProcessLabel.Caption));

  oldprocess := processID;
  oldprocesshandle := processhandle;

  if Processwindow = nil then
    ProcessWindow := t_process_window.Create(application);

  resu := ProcessWindow.ShowModal;

  if resu = mrCancel then
    exit;

  open_process_epilogue(oldprocessname, oldprocess, oldprocesshandle);
end;

procedure TMainForm.rb_fsm_aligned_change(Sender: TObject);
begin
  if rbfsm_last_digts.Checked then
    alignsizechangedbyuser := False;

  VarType.OnChange(vartype);
end;

procedure TMainForm.rt_change(Sender: TObject);
begin
  cereg.writeInteger('Last Rounding Type', TComponent(sender).tag);
end;

procedure TMainForm.save1_click(Sender: TObject);
var
  protect: boolean;
begin
  protect := False;
  if (savedialog1.FileName = '') then
    act_save.Execute
  else
    save_table(savedialog1.FileName);
end;

procedure TMainForm.description1_click(Sender: TObject);
begin
  addresslist.do_description_change;
end;

procedure TMainForm.edt_alignment_key_press(Sender: TObject; var Key: char);
begin
  if rb_fsm_aligned.Checked then
    alignsizechangedbyuser := True;
end;

procedure TMainForm.FormDropFiles(Sender: TObject; const FileNames: array of string);
var
  merge: boolean;
  app: word;
  ext: string;
begin
  merge := false;
  if length(filenames) > 0 then
  begin
    ext := ExtractFileExt(filenames[0]);
    if lowercase(ext) <> '.ct' then exit;

    if not (fsVisible in formstate) then exit;

    if check_if_saved then
    begin
      if ((addresslist.Count > 0) or (advanced_options.count > 0) or (dissected_structs.count>0))then
      begin
        app := messagedlg(rs_do_you_wish_to_merge_the_current_table_with_this_table, mtConfirmation, mbYesNoCancel, 0);
        case app of
          mrCancel: exit;
          mrYes: merge := True;
          mrNo: merge := False;
        end;
      end;

      load_table(filenames[0], merge);
      reinterpret_addresses;

      if not merge then
      begin
        Savedialog1.FileName := filenames[0];
        Opendialog1.FileName := filenames[0];
      end;
    end;
  end;
end;

procedure TMainForm.foundlist3_column_click(Sender: TObject; Column: TListColumn);
begin
  if column.index >= 1 then
    set_active_previous_result_column(column.index);
end;

procedure TMainForm.foundlist3_custom_draw_item(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: boolean);
var
  s: string;
begin
  if item.Selected then
  begin
    foundlist3.Canvas.Brush.Color := clHighlight;
    foundlist3.Canvas.Font.Color := clHighlightText;
  end
  else
  begin
    foundlist3.Canvas.Brush.Color := foundlist3.Color;
    foundlist3.Canvas.Font.Color := foundlist_colors.dynamic_color;
  end;

  if (foundlist <> nil) and (not item.Selected) and foundlist.in_module(item.index) then
    foundlist3.Canvas.Font.Color := foundlist_colors.StaticColor;
end;

procedure TMainForm.foundlist3_custom_draw_sub_item(Sender: TCustomListView;
  Item: TListItem; SubItem: Integer; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var r: trect;
  ts: TTextStyle;
  drawn:boolean;

  fc: TColor;

  _changed: boolean;

  subitem_compare_index: integer;

  sic: integer;
begin
  if subitem = 0 then exit;
  subitem := subitem-1;

  if item.Selected then
  begin
    sender.Canvas.Brush.Color := clHighlight;
    sender.Canvas.Font.Color := clHighlightText;
  end
  else
  begin
    sender.Canvas.Brush.Color := sender.Color;
    sender.Canvas.Font.Color := foundlist_colors.normal_value_color;
  end;

  drawn := false;
  if mi_show_previous_value.checked and (previous_result_list.count>0) then
  begin
    sic := item.SubItems.count;
    subitem_compare_index := ActivePreviousResultColumn-1;

    if (subitem_compare_index >= sic) or (subitem >= sic) or (sic = 0) then
      exit;

    if subitem = 0 then
    begin
      _changed := (item.subItems[subitem_compare_index] <> rs_please_wait) and (item.subitems[0] <> item.subitems[subitem_compare_index]);
    end
    else
    begin
      _changed := (item.subItems[subitem] <> rs_please_wait) and (item.subitems[0] <> item.subitems[subitem]);
    end;

    if _changed then
    begin
      sender.Canvas.Font.color := foundlist_colors.changed_value_color;
      sender.canvas.font.Style := sender.canvas.font.Style+[fsBold];
      sender.canvas.Refresh;

      drawn := true;

      {$ifdef darwin}
      {$endif}
    end;
  end;
  if (not drawn) and (not item.Selected) then
    sender.Canvas.Font.color := foundlist_colors.normal_value_color;
end;

procedure TMainForm.address1_click(Sender: TObject);
begin
  addresslist.do_address_change;
end;

procedure TMainForm.cb_compare_to_saved_scan_change(Sender: TObject);
var
  s: tstringlist;
  l: tfrm_selection_list;
  i, selindex: integer;

  str: string;
begin
  if cb_compare_to_saved_scan.checked then
  begin
    s := TStringList.Create;
    try
      selindex := -1;
      if (memscan.getsavedresults(s) > 1) then
      begin
        l := tfrm_selection_list.Create(self, s);
        l.Caption := rs_saved_scan_results;
        l.label1.Caption := rs_select_the_saved_scan_result_from_the_list_below;
        l.ItemIndex := 0;

        selindex := l.ItemIndex;

        if (l.showmodal = mrOk) and (l.ItemIndex <> -1) then
          currently_selected_saved_resultname := l.selected
        else
          exit;
      end
      else
        currently_selected_saved_resultname := rs_first;

    finally
      freeandnil(s);
    end;

    for i := 0 to previous_result_list.count-1 do
    begin
      str := uppercase(t_saved_scan_handler(previous_result_list[i]).name);
      if str = uppercase(currently_selected_saved_resultname) then
      begin
        ActivePreviousResultColumn := i+2;
        foundlist3.Refresh;
        exit;
      end;
    end;

    if selindex <> -1 then
      ActivePreviousResultColumn := 2+selindex;
  end
  else
  begin
    compare_to_saved_scan := False;
    lblcompare_to_saved_scan.Visible := False;

    ActivePreviousResultColumn := 2;
    foundlist3.Refresh;
  end;
end;

procedure TMainForm.cb_lua_formula_change(Sender: TObject);
begin
  cb_new_lua_state.visible := cb_lua_formula.Visible and cb_lua_formula.Checked;
end;

procedure TMainForm.cb_code_page_change(Sender: TObject);
begin
  if cbCodePage.checked then cb_unicode.Checked := false;
end;

procedure TMainForm.cb_repeat_until_stopped_change(Sender: TObject);
begin
  if (not cb_repeat_until_stopped.checked) and (repeatscantimer <> nil) then
    freeandnil(repeatscantimer);
end;

procedure TMainForm.cb_unicode_change(Sender: TObject);
begin
  if cb_unicode.checked then cbCodePage.checked := false;
end;

procedure TMainForm.copyselectedaddresses1_click(Sender: TObject);
var
  i: ptruint;
  address: ptruint;
  temp: string;
begin
  temp := '';

  if foundlist3.SelCount = 1 then
    begin
      address := foundlist.GetAddress(foundlist3.itemIndex);
      clipboard.AsText := symhandler.get_name_from_address(address)
    end
  else
  if foundlist3.SelCount > 1 then
  begin
    for i := 0 to foundlist3.Items.count-1 do
    begin
      if foundlist3.items[i].Selected then
      begin
        address := foundlist.GetAddress(i);
        temp := temp + symhandler.get_name_from_address(address) + sLineBreak;
      end
    end;
    clipboard.AsText := temp;
  end;
end;

procedure TMainForm.enable_lcl_click(Sender: TObject);
var llf: TLazLoggerFile;
begin
  llf := GetDebugLogger;
  if llf <> nil then
  begin
    llf.CloseLogFileBetweenWrites := true;
    if mi_enable_lcl_debug.checked then
    begin
      deletefile('cedebug.txt');

      llf.LogName := 'cedebug.txt';
      llf.Init;

      DebugLn('First log message: '+DateToStr(now));
    end
    else
      llf.Finish;
  end;

  trace_exceptions := mi_enable_lcl_debug.checked;

  mi_trigger_access_violation.visible := trace_exceptions;
  mi_test_access_violation_thread.visible := trace_exceptions;

end;

procedure TMainForm.act_open_dissect_structure_execute(Sender: TObject);
var address: ptruint;
  i: integer;
  f: tfrm_structures2;
  found: boolean;
  c: t_struct_column;
begin

  if frm_structures2.count>0 then
  begin
    if addresslist.Focused and (addresslist.selected_record <> nil) and
       (not addresslist.selected_record.is_group_header or addresslist.selected_record.is_address_group_header) and
       (addresslist.selected_record.VarType <> vt_auto_assembler)
 then
    begin
      found := false;

      address := addresslist.selected_record.get_real_address;
      f := tfrm_structures2(frm_structures2[0]);
      for i := 0 to f.columnCount-1 do
        if f.columns[i].Address = address then
        begin
          found := true;
          f.columns[i].focus;
          break;
        end;

      if not found then
      begin
        c := f.addColumn;
        c.Address := address;
        c.focus;
      end;
    end;

    tfrm_structures2(frm_structures2[0]).show;
  end
  else
  begin
    with tfrm_structures2.create(application) do
    begin
      initialaddress := memory_browser.hexview.address;

      if (addresslist.selected_record <> nil) and
         (not addresslist.selected_record.is_group_header or addresslist.selected_record.is_address_group_header) and
         (addresslist.selected_record.VarType <> vt_auto_assembler)
 then
        initialaddress := addresslist.selected_record.get_real_address;

      show;
    end;
  end;
end;

procedure TMainForm.act_open_lua_engine_execute(Sender: TObject);
begin
  memory_browser.mi_lua_engine.Click;
end;

procedure TMainForm.cb_fast_scan_change(Sender: TObject);
begin
  edt_alignment.Enabled := cb_fast_scan.Checked and cb_fast_scan.Enabled;
  rb_fsm_aligned.Enabled := edt_alignment.Enabled;
  rbfsm_last_digts.Enabled := edt_alignment.Enabled;

  alignsizechangedbyuser := False;
  VarType.OnChange(vartype);
end;

procedure TMainForm.create_group_click(Sender: TObject);
var
  groupname: string;
  i: integer;
  Count: integer;
  with_address: boolean;
begin
  Count := 0;
  for i := 0 to addresslist.Items.Count - 1 do
    if t_memory_record(addresslist.Items[i].Data).is_group_header then
      Inc(Count);

  groupname := Format(rs_group, [IntToStr(Count + 1)]);

  if InputQuery(rs_groups, rs_what_do_you_want_the_groupname_to_be, groupname) then
  begin
    with_address := (messagedlg(rs_do_you_want_the_group_with_address, mtConfirmation, [mbYes, mbNo], 0) = mrYes);
    addresslist.CreateGroup(groupname, with_address);
  end;
end;

procedure TMainForm.gb_scan_options_change_bounds(Sender: TObject);
begin
  spawn_bounds_updater;
end;

procedure TMainForm.label3_click(Sender: TObject);
begin

end;

procedure trigger_av(AData : Pointer);
var p: pbyte;
begin
  p := pbyte($ce);
  p^ := p^+$ce;

  beep;

end;

type t_test_thread = class(tthread)
  procedure Execute; override;
end;

procedure t_test_thread.Execute;
begin
  SetThreadDebugName(ThreadID, 'Crashy thread');
  trigger_av(nil);

end;

procedure TMainForm.mi_test_access_violation_thread_click(Sender: TObject);
var m: Tmethod;

  t: t_test_thread;
begin
  t := t_test_thread.Create(true);

  t.Start;

end;

procedure TMainForm.mi_trigger_access_violation_click(Sender: TObject);
begin
  trigger_av(nil);
  showmessage('Weeee! Fuck You!');
end;

procedure TMainForm.menu_item16_click(Sender: TObject);
{$ifdef darwin}
var p: TProcessUTF8;
  path: string;
{$endif}
begin
  {$ifdef darwin}
  p := TProcessUTF8.Create(self);
  path := ExtractFilePath(application.ExeName)+'tutorial-aarch64.app/Contents/MacOS/tutorial-aarch64';
  p.Executable := (path);
  p.Execute;
  {$endif}
end;

procedure TMainForm.mi_clear_working_set_click(Sender: TObject);
begin
  {$ifdef windows}
  if assigned(EmptyWorkingSet) then
  begin
    if messagedlg(rs_clearing_means_slowness, mtInformation, [mbyes, mbno], 0) =
      mryes then
      EmptyWorkingSet(processhandle);
  end;
  {$endif}
end;

procedure TMainForm.mi_tutorial64_click(Sender: TObject);
{$ifdef darwin}
var p: TProcessUTF8;
  path: string;
{$endif}
begin
  {$ifdef darwin}
  p := TProcessUTF8.Create(self);
  path := ExtractFilePath(application.ExeName)+'tutorial-x86_64.app/Contents/MacOS/tutorial-x86_64';

  OutputDebugString('path='+path);
  p.Executable := (path);
  p.Execute;
  {$else}
  shellexecute(0, 'open', pchar(debloat_engine_dir+{$ifdef altname}'rtmtutorial-x86_64.exe'{$else}'Tutorial-x86_64.exe'{$endif}), nil, nil, sw_show);
  {$endif}
end;

procedure TMainForm.menu_item15_click(Sender: TObject);
var nexttut: string;
    filename: string;
begin
  filename := 'gtutorial-'+{$ifdef cpu32}'i386'{$else}'x86_64'{$endif}+'.exe';
  nexttut := ExtractFilePath(application.ExeName)+filename;

  if fileexists(nexttut) then
  begin
    ShellExecute(0, PChar('open'), PChar(nexttut), PChar(''), PChar(extractfilepath(nexttut)), SW_SHOW);
    exit;
  end;

  nexttut := ExtractFileDir(application.ExeName);

  if ExtractFileName(nexttut) = 'bin' then
  begin
    nexttut := ExtractFilePath(nexttut)+'tutorial\graphical\'+filename;

    if fileexists(nexttut) then
    begin
      ShellExecute(0, PChar('open'), PChar(nexttut), PChar(''), PChar(extractfilepath(nexttut)), SW_SHOW);
      exit;
    end;
  end;
end;

procedure TMainForm.mi_delete_saved_scan_results_click(Sender: TObject);
var
  s: tstringlist;
  l: tfrm_selection_list;
  i: integer;

  tobedeleted: string;
begin
  tobedeleted := '';
  s := tstringlist.create;
  i := memscan.getsavedresults(s);
  if i = 1 then exit;

  s.Delete(0);
  l := tfrm_selection_list.Create(self, s);
  l.Caption := rs_saved_scan_results;
  l.label1.Caption := rs_select_the_saved_scan_result_from_the_list_below;
  l.ItemIndex := 0;

  if (l.showmodal = mrOk) and (l.ItemIndex <> -1) then
    tobedeleted := l.selected;

  s.free;

  if compare_to_saved_scan and (currently_selected_saved_resultname = tobedeleted) then
    cb_compare_to_saved_scan.checked := false;

  if tobedeleted <> '' then
    memscan.delete_saved_result(tobedeleted);

  reload_previous_results;
end;

procedure TMainForm.mi_found_list_preferences_click(Sender: TObject);
var
  f: tfrm_foundlist_preferences;
  reg: TRegistry;
begin
  f := tfrm_foundlist_preferences.Create(self);

  f.Font.assign(foundlist3.font);
  f.normal_value_color := foundlist_colors.normal_value_color;
  f.changed_value_color := foundlist_colors.changed_value_color;
  f.BackgroundColor := foundlist3.color;
  f.StaticColor := foundlist_colors.StaticColor;
  f.dynamic_color := foundlist_colors.dynamic_color;
  f.show_static_as_static := show_static_as_static;
  f.compare_to_header_color := foundlist_colors.compare_to_header_color;
  f.use_this_font_size := address_list_override_font_size;
  if f.showmodal = mrok then
  begin
    foundlist3.font.Assign(f.font);
    foundlist3.Color := f.BackgroundColor;

    foundlist_colors.normal_value_color := f.normal_value_color;
    foundlist_colors.changed_value_color := f.changed_value_color;
    foundlist_colors.StaticColor := f.StaticColor;
    foundlist_colors.dynamic_color := f.dynamic_color;
    foundlist_colors.compare_to_header_color := f.compare_to_header_color;;
    show_static_as_static := f.show_static_as_static;
    address_list_override_font_size := f.use_this_font_size;

    reg := Tregistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;

      if Reg.OpenKey('\Software\'+strDebloatEngine+'\FoundList'+darkmodestring, True) then
      begin
        reg.WriteInteger('FoundList.NormalValueColor', foundlist_colors.normal_value_color);
        reg.WriteInteger('FoundList.ChangedValueColor', foundlist_colors.changed_value_color);
        reg.WriteInteger('FoundList.StaticColor', foundlist_colors.StaticColor);
        reg.WriteInteger('FoundList.DynamicColor', foundlist_colors.dynamic_color);
        reg.WriteInteger('FoundList.BackgroundColor', foundlist3.Color);
        reg.WriteInteger('FoundList.CompareToHeaderColor', foundlist_colors.compare_to_header_color);
        reg.WriteBool('FoundList.ShowStaticAsStatic', show_static_as_static);
        reg.WriteBool('FoundList.OverrideFontSize', address_list_override_font_size);

        save_font_to_registry(foundlist3.font, reg);
      end;
    finally
      reg.free;
    end;
  end;

  f.free;

end;

procedure TMainForm.mi_auto_assemble_error_message_click(Sender: TObject);
begin
  clipboard.AsText := mi_auto_assemble_error_message.Caption;
  addresslist.do_value_change;
end;

procedure TMainForm.mi_help_click(Sender: TObject);
begin
  mi_enable_lcl_debug.visible := mi_enable_lcl_debug.checked or (ssCtrl in GetKeyShiftState);
end;

procedure TMainForm.mi_lua_documentation_click(Sender: TObject);
begin
  {$ifdef darwin}
  OpenDocument(pchar(ExtractFilePath(application.ExeName)+'../Lua/celua.txt'));
  {$else}
  ShellExecute(0, 'open', pchar(ExtractFilePath(application.ExeName)+'celua.txt'), nil, nil, SW_SHOW);
  {$endif}

end;

procedure TMainForm.mi_forgot_scan_click(Sender: TObject);
begin
  if (foundlist.count = 0) or (memscan.last_scan_was_region_scan) then exit;

  cleanup_previous_results;

  foundlist.Deinitialize;

  if cb_pause_while_scanning.Checked then
  begin
    advanced_options.Pausebutton.down := True;
    advanced_options.Pausebutton.Click;
  end;

  ProgressBar.min := 0;
  ProgressBar.max := 1000;
  ProgressBar.position := 0;

  last_scan_type := scantype.ItemIndex;
  memscan.next_scan(so_forgot, rt_rounded, '', '', false, false, false, false, false, false, '');
  disable_gui;
  spawn_cancel_button;
end;

procedure TMainForm.mi_get_dot_net_object_list_click(Sender: TObject);
begin
  {$ifdef windows}
  if frm_dot_net_object_list = nil then
    frm_dot_net_object_list := tfrm_dot_net_object_list.create(self);

  frm_dot_net_object_list.show;
  frm_dot_net_object_list.loadlist;
  {$endif}
end;

procedure TMainForm.mi_sign_table_click(Sender: TObject);
begin
  {$ifdef windows}
  if Opendialog1.Execute then
    sign_table_file(opendialog1.filename);
  {$endif}
end;

 {$ifdef windows}
var t: t_remote_memory_manager;
  {$endif}

procedure TMainForm.mi_scan_dirty_only_click(Sender: TObject);
begin
  scan_dirtyonly := mi_scan_dirty_only.checked;
end;

procedure TMainForm.mi_compression_click(Sender: TObject);
begin
  {$ifdef windows}
  if frm_network_data_compression = nil then
    frm_network_data_compression := tfrm_network_data_compression.create(self);

  frm_network_data_compression.show;
  {$endif}
end;

procedure TMainForm.mi_manual_expand_collapse_click(Sender: TObject);
begin
  mi_manual_expand_collapse.Checked := not mi_manual_expand_collapse.Checked;

  if addresslist.selected_record <> nil then
  begin
    if mi_manual_expand_collapse.Checked then
      addresslist.selected_record.options :=
        addresslist.selected_record.options + [mo_manual_expand_collapse]
    else
      addresslist.selected_record.options :=
        addresslist.selected_record.options - [mo_manual_expand_collapse];
  end;
end;

procedure TMainForm.mi_save_click(Sender: TObject);
begin
  if fileexists(savedialog1.FileName) then
  begin
    save_table(savedialog1.FileName, false);

    recent_files_update(savedialog1.filename);
  end
  else
    act_save.Execute;
end;

procedure TMainForm.mi3d_click(Sender: TObject);
begin
  {$ifdef windows}
  mi_hook_d3d.checked := (d3d_hook <> nil) and (d3d_hook.processid = processid);

  mi_lock_mouse_in_game.enabled := mi_hook_d3d.checked;
  mi_set_crosshair.enabled := mi_hook_d3d.checked;

  if not mi_hook_d3d.checked then
    mi_lock_mouse_in_game.checked := false;

  {$endif}
end;

procedure TMainForm.mi_change_display_type_click(Sender: TObject);
begin
  foundlist_display_override := TMenuItem(sender).Tag;
  foundlist3.Refresh;
end;

procedure TMainForm.mi_open_file_click(Sender: TObject);
var
  oldprocess: Dword;
  resu: integer;
  oldprocesshandle: thandle;
  oldprocessname: string;
begin
  if not openprocess_prologue then
    exit;

  oldprocessname := copy(mainform.ProcessLabel.Caption, pos(
    '-', mainform.ProcessLabel.Caption) + 1, length(mainform.ProcessLabel.Caption));

  oldprocess := processID;
  oldprocesshandle := processhandle;

  if Processwindow = nil then
    ProcessWindow := t_process_window.Create(application);

  ProcessWindow.mi_open_file.click;

  if ProcessWindow.modalresult = mrOK then
    open_process_epilogue(oldprocessname, oldprocess, oldprocesshandle);
end;

procedure TMainForm.mi_scan_paged_only_click(Sender: TObject);
begin
  scan_pagedonly := mi_scan_paged_only.checked;
end;

procedure TMainForm.mi_set_dropdown_options_click(Sender: TObject);
var f: t_frm_memory_record_dropdown_settings;
  memrec: t_memory_record;
begin
  if addresslist.selected_record <> nil then
  begin
    memrec := addresslist.selected_record;
    f := t_frm_memory_record_dropdown_settings.create(memrec, addresslist);
    f.ShowModal;
  end;
end;

procedure TMainForm.mi_show_as_signed_click(Sender: TObject);
var
  i: integer;
  newstate: boolean;
begin
  if addresslist.selected_record <> nil then
  begin
    newstate := not addresslist.selected_record.show_as_signed;

    for i := 0 to addresslist.Count - 1 do
      if addresslist[i].isSelected then
        addresslist[i].show_as_signed := newstate;
  end;

end;

procedure TMainForm.MenuItem1Click(Sender: TObject);
begin
  addresslist.SelectAll;
end;

procedure TMainForm.mi_show_lua_script_click(Sender: TObject);
begin
  frmLuaTableScript.Show;
end;

procedure TMainForm.mi_add_address_click(Sender: TObject);
begin
  speed_button3.Click;
end;

procedure TMainForm.mi_allow_collapse_click(Sender: TObject);
begin
  mi_allow_collapse.Checked := not mi_allow_collapse.Checked;

  if addresslist.selected_record <> nil then
  begin
    if mi_allow_collapse.Checked then
      addresslist.selected_record.options := addresslist.selected_record.options + [mo_allow_manual_collapse_and_expand]
    else
      addresslist.selected_record.options := addresslist.selected_record.options - [mo_allow_manual_collapse_and_expand];
  end;
end;

procedure TMainForm.updated3dgui;
begin
  {$ifdef windows}
  mi_set_crosshair.Enabled := d3d_hook <> nil;
  mi_wireframe.Enabled := d3d_hook <> nil;
  mi_zbuffer.Enabled := d3d_hook <> nil;
  mi_lock_mouse_in_game.enabled := d3d_hook <> nil;
  {$endif}
end;

procedure TMainForm.mi_hook_d3d_click(Sender: TObject);
begin
  {$ifdef windows}
  if MessageDlg('Are you sure you wish to hook Direct3D?', mtConfirmation, [mbyes, mbno], 0) = mryes then
  begin
    safed3dhook;
    updated3dgui;
  end;
  {$endif}
end;

procedure TMainForm.mi_snapshothandler_click(Sender: TObject);
begin
  {$ifdef windows}
  if frm_snapshot_handler = nil then
  begin
    frm_snapshot_handler := tfrm_snapshot_handler.Create(application);
    frm_snapshot_handler.show;
    if d3d_hook <> nil then
      frm_snapshot_handler.mi_config.click;
  end
  else
    frm_snapshot_handler.show;
  {$endif}
end;

procedure TMainForm.mi_lock_mouse_in_game_click(Sender: TObject);
begin
  {$ifdef windows}
  safed3dhook;
  updated3dgui;

  if d3d_hook <> nil then
    d3d_hook.set_mouse_clip(mi_lock_mouse_in_game.checked);
  {$endif}
end;

procedure TMainForm.mi_preset_all_click(Sender: TObject);
begin
  cb_writable.State := cbGrayed;
  cb_copy_on_write.state := cbGrayed;
  cb_executable.state := cbGrayed;
  {$ifdef darwin}
  cbDirty.state := cbGrayed;
  {$endif}

end;

procedure TMainForm.mi_add_file_click(Sender: TObject);
var
  f: TOpendialog;

  lf: t_luafile;
  s: TMemorystream;
  i: integer;
begin
  f := TOpendialog.Create(self);
  try
    f.Options := f.options+[ofAllowMultiSelect, ofFileMustExist];
    if f.Execute then
    begin
      s := TMemorystream.Create;

      for i := 0 to f.Files.Count-1 do
      begin
        s.clear;
        s.LoadFromFile(f.Files[i]);
        lf := t_luafile.Create(extractfilename(f.files[i]), s);
        lua_files.add(lf);
      end;
      freeandnil(s);
    end;

  finally
    if f <> nil then
      freeandnil(f);
  end;
end;

procedure TMainForm.MenuItem9Click(Sender: TObject);

begin
  {$ifdef windows}
  if frm_trainer_generator = nil then
    frm_trainer_generator := tfrm_trainer_generator.Create(self);

  if frm_trainer_generator.canceled then
  begin
    frm_trainer_generator.Close;
    exit;
  end;

  frm_trainer_generator.Show;
  {$endif}
end;

procedure TMainForm.mi_preset_writable_click(Sender: TObject);
begin
  cb_writable.State := cbchecked;
  cb_copy_on_write.state := cbGrayed;
  cb_executable.state := cbGrayed;
  {$ifdef darwin}
  cbDirty.state := cbGrayed;
  {$endif}
end;

procedure TMainForm.mi_resync_forms_with_lua_click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to LuaForms.Count - 1 do
    tce_form(LuaForms[i]).resync_with_lua;

end;

procedure TMainForm.delete_form_click(Sender: TObject);
var
  f: tce_form;
begin
  if messagedlg(rs_are_you_sure_you_want_to_delete_this_form, mtConfirmation,
    [mbYes, mbNo], 0) = mrYes then
  begin
    if LuaForms.Count = 1 then
      if form_designer <> nil then
        form_designer.Close;

    f := tce_form(LuaForms[TMenuItem(Sender).Tag]);
    f.Free;

    LuaForms.Delete(TMenuItem(Sender).Tag);

    UpdateMenu;

  end;
end;

procedure TMainForm.edit_form_click(Sender: TObject);
var
  f: tce_form;
begin
  f := tce_form(LuaForms[TMenuItem(Sender).Tag]);

  if form_designer = nil then
    create_formdesigner;

  form_designer.designForm(f);

  form_designer.Show;

  f.Show;
end;

procedure TMainForm.restore_and_show_form_click(Sender: TObject);
var
  f: tce_form;
begin
  f := tce_form(LuaForms[TMenuItem(Sender).Tag]);
  if f.designsurface <> nil then
    f.designsurface.Active := False;

  f.restore_to_design_state;
  f.Show;
end;

procedure TMainForm.form_designer_close(Sender: TObject; var CloseAction: TCloseAction);
var
  i: integer;
  f: tce_form;
begin
  for i := 0 to LuaForms.Count - 1 do
  begin
    f := tce_form(LuaForms[i]);
    f.Active := False;
    if f.designsurface <> nil then
      FreeAndNil(f.designsurface);
  end;

  closeAction := caFree;
  form_designer := nil;
end;

procedure TMainForm.rename_file_click(Sender: TObject);
var
  lf: t_luafile;
  newname: string;
begin
  lf := lua_files[TMenuItem(Sender).Tag];
  newname := lf.Name;
  InputQuery(rs_rename_file, rs_give_the_new_filename, newname);

  if IsXmlName(newname, true) then
    lf.name := newname
  else
    MessageDlg(Format(rs_is_not_a_valid_x, [newname]), mtError, [mbok], 0);
end;

procedure TMainForm.save_file_click(Sender: TObject);
var
  lf: t_luafile;
  f: TSavedialog;
begin
  lf := lua_files[TMenuItem(Sender).Tag];

  f := tsavedialog.Create(self);
  try
    f.filename := lf.Name;
    if f.Execute then
      lf.stream.SaveToFile(f.filename);
  finally
    freeandnil(f);
  end;
end;

procedure TMainForm.delete_file_click(Sender: TObject);
var
  lf: t_luafile;
begin
  lf := lua_files[TMenuItem(Sender).Tag];
  lua_files.Delete(TMenuItem(Sender).Tag);

  lf.Free;
  UpdateMenu;

end;

procedure TMainForm.UpdateMenu;
var
  i: integer;
  mi: tmenuitem;
  f: tce_form;
  lf: t_luafile;

  submenu: TMenuItem;

  m: tmemorystream;
  b: tbitmap;
begin
  mi_lua_forms_seperator.Visible := True;

  while mi_table.Count > 5 do
  begin
    if mi_table.Items[4] <> mi_lua_forms_seperator then
      mi_table[4].Free
    else
      break;
  end;

  for i := 0 to LuaForms.Count - 1 do
  begin
    mi := tmenuitem.Create(mi_table);

    f := tce_form(LuaForms[i]);

    mi.Caption := f.Name;
    mi.ImageIndex := 16;
    mi_table.Insert(4, mi);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := rs_restore_and_show;
    submenu.OnClick := @restore_and_show_form_click;
    submenu.Tag := i;
    submenu.default := True;
    mi.Add(submenu);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := rsEdit;
    submenu.ImageIndex := 17;
    submenu.OnClick := @edit_form_click;
    submenu.Tag := i;
    mi.Add(submenu);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := '-';
    submenu.Tag := i;
    mi.Add(submenu);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := rsDelete;
    submenu.ImageIndex := 22;
    submenu.OnClick := @delete_form_click;
    submenu.Tag := i;
    mi.Add(submenu);
  end;

  while mi_table.Count > mi_table.indexOf(mi_add_file) + 1 do
    mi_table[mi_table.indexOf(mi_add_file) + 1].free;

  for i := 0 to lua_files.Count - 1 do
  begin
    mi := tmenuitem.Create(mi_table);
    lf := lua_files[i];
    mi.Caption := lf.Name;

    mi_table.add(mi);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := rs_rename;
    submenu.ImageIndex := 17;
    submenu.OnClick := @rename_file_click;
    submenu.Tag := i;
    mi.Add(submenu);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := rs_save_to_disk;
    submenu.ImageIndex := 4;
    submenu.OnClick := @save_file_click;
    submenu.Tag := i;
    mi.Add(submenu);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := '-';
    mi.Add(submenu);

    submenu := tmenuitem.Create(mi);
    submenu.Caption := rsDelete;
    submenu.ImageIndex := 22;
    submenu.OnClick := @delete_file_click;
    submenu.Tag := i;
    mi.Add(submenu);

  end;

end;

procedure TMainForm.create_formdesigner;
begin
  if form_designer = nil then
  begin
    form_designer := t_form_designer.Create(self);
    form_designer.autosize := False;
    form_designer.on_close2 := @form_designer_close;
  end;
end;

procedure TMainForm.mi_create_lua_form_click(Sender: TObject);
var
  f: tce_form;
  i, j, k: integer;

  s: string;

  br: TRect;
begin
  f := tce_form.CreateNew(nil);
  f.DesignTimePPI := screen.PixelsPerInch;
  f.autosize := False;

  j := 1;
  for i := 0 to LuaForms.Count - 1 do
  begin
    s := copy(tce_form(LuaForms[i]).Name, 1, 3);
    if s = 'UDF' then
    begin
      s := tce_form(LuaForms[i]).Name;
      s := copy(s, 4, length(s));
      if TryStrToInt(s, k) then
      begin
        if k >= j then
          j := k + 1;
      end;
    end;
  end;

  f.Name := 'UDF' + IntToStr(j);
  luaforms.add(f);

  if form_designer = nil then
    create_formdesigner;

  form_designer.designForm(f);

  form_designer.Show;

  f.clientwidth := ScaleX(200, 96);
  f.clientheight := ScaleY(200, 96);

  f.Show;

  f.left := form_designer.left;

  LCLIntf.GetWindowRect(form_designer.handle, br);
  f.top := br.Bottom + 5;

  updatemenu;
end;

procedure TMainForm.menu_item7_click(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.mi_set_crosshair_click(Sender: TObject);
begin
  {$ifdef windows}
  if frm_set_crosshair = nil then
    frm_set_crosshair := tfrm_set_crosshair.Create(self);

  frm_set_crosshair.Show;
  {$endif}
end;

procedure TMainForm.mi_table_click(Sender: TObject);
begin
  UpdateMenu;
end;

procedure TMainForm.mi_reset_range_click(Sender: TObject);
begin
  {$ifdef cpu64}
  from_address.Text := '0000000000010000';
  to_address.Text := '00007FFFFFFEFFFF';
  {$else}
  from_address.Text := '00000000';
  if Is64bitOS then
    to_address.Text := 'ffffffff'
  else
    to_address.Text := '7fffffff';
  {$endif}
end;

procedure TMainForm.mi_change_color_click(Sender: TObject);
var
  i: integer;
begin
  if (addresslist.SelCount > 0) then
  begin
    colordialog1.Color := addresslist.selected_record.Color;
    if (colordialog1.Execute) then
      for i := 0 to addresslist.Count - 1 do
        if addresslist[i].isSelected then
          addresslist[i].color := colordialog1.Color;
  end;
end;

procedure TMainForm.mi_bind_activation_click(Sender: TObject);
begin
  mi_bind_activation.Checked := not mi_bind_activation.Checked;

  if addresslist.selected_record <> nil then
  begin
    if mi_bind_activation.Checked then
      addresslist.selected_record.options := addresslist.selected_record.options + [mo_activate_children_as_well]
    else
      addresslist.selected_record.options := addresslist.selected_record.options - [mo_activate_children_as_well];
  end;
end;

procedure TMainForm.mi_bind_deactivation_click(Sender: TObject);
begin
  mi_bind_deactivation.Checked := not mi_bind_deactivation.Checked;

  if addresslist.selected_record <> nil then
  begin
    if mi_bind_deactivation.Checked then
      addresslist.selected_record.options := addresslist.selected_record.options + [mo_deactivate_children_as_well]
    else
      addresslist.selected_record.options := addresslist.selected_record.options - [mo_deactivate_children_as_well];
  end;
end;

procedure TMainForm.mi_disassemble_click(Sender: TObject);
begin
  if addresslist.selected_record <> nil then
  begin
    memory_browser.disassemblerview.selected_address := addresslist.selected_record.get_real_address;
    memory_browser.Show;
  end;
end;

procedure TMainForm.mi_hide_children_click(Sender: TObject);
begin
  mi_hide_children.Checked := not mi_hide_children.Checked;

  if addresslist.selected_record <> nil then
  begin
    if mi_hide_children.Checked then
      addresslist.selected_record.options :=
        addresslist.selected_record.options + [mo_hide_children]
    else
      addresslist.selected_record.options :=
        addresslist.selected_record.options - [mo_hide_children];
  end;
end;

procedure TMainForm.set_gb_scan_options_enabled(state: boolean);
procedure setstaterecursive(c: TWinControl);
var i: integer;
begin
  c.enabled := state;
  for i := 0 to c.ControlCount-1 do
  begin
    if (c.Controls[i] is TWinControl) then
      setstaterecursive(twincontrol(c.controls[i]))
    else
      c.controls[i].enabled := state;
  end;

end;
begin
  setstaterecursive(gb_scan_options);
end;

procedure TMainForm.load_custom_types_from_registry;
var
  reg: TRegistry;
  custom_types: TStringList;
  i: integer;
  islua: boolean;
  oldpos: integer;
begin
  reg := tregistry.Create;
  oldpos := vartype.ItemIndex;
  vartype.OnChange := nil;
  try
    if reg.OpenKey('\Software\'+strDebloatEngine+'\CustomTypes\', False) then
    begin
      custom_types := TStringList.Create;
      try
        reg.GetKeyNames(custom_types);

        for i := 0 to custom_types.Count - 1 do
        begin
          if reg.OpenKey('\Software\'+strDebloatEngine+'\CustomTypes\' + custom_types[i], False) then
          begin
            try
              islua := False;
              if reg.ValueExists('lua') then
                islua := reg.ReadBool('lua');

              create_custom_type(nil, reg.ReadString('Script'), True, islua);
            except
              outputdebugstring('The custom type script ''' + custom_types[i] +
                ''' could not be loaded');
            end;
          end;
        end;

      except
      end;
      freeandnil(custom_types);
    end;
    freeandnil(reg);
    refresh_custom_types;
  finally
    vartype.itemindex := oldpos;
    vartype.OnChange := @var_type_change;
  end;
end;

procedure TMainForm.refresh_custom_types;
var
  i: integer;
begin
  vartype.items.BeginUpdate;
  try
    while VarType.Items.Count > 11 do
      vartype.items.Delete(11);

    for i := 0 to custom_types.Count - 1 do
      vartype.Items.AddObject(t_custom_type(custom_types[i]).Name, tobject(custom_types[i]));

    if (vartype.ItemIndex = -1) or (vartype.ItemIndex >= VarType.Items.Count) then
      vartype.ItemIndex := 3;

  finally
    vartype.items.EndUpdate;
  end;

  vartype.DropDownCount := vartype.items.Count;

  addresslist.refresh_custom_types;
end;

procedure TMainForm.mi_delete_custom_type_click(Sender: TObject);
var
  reg: TRegistry;
  ct: t_custom_type;
begin
  ct := t_custom_type(vartype.Items.Objects[vartype.ItemIndex]);
  if (ct <> nil) and ((ct.custom_type_type = ctt_auto_assembler) or
    (ct.custom_type_type = ctt_lua_script)) then
  begin
    if messagedlg(Format(rs_are_you_sure_you_want_to_delete, [ct.Name]),
      mtConfirmation, [mbNo, mbYes], 0) = mrYes then
    begin
      reg := tregistry.Create;
      reg.DeleteKey('\Software\'+strDebloatEngine+'\CustomTypes\' + ct.Name);
      ct.remove;
      refresh_custom_types;
    end;
  end;
end;

procedure TMainForm.create_custom_type(customtype: t_custom_type;
  script: string; scriptchanged: boolean; lua: boolean = False);
var
  reg: TRegistry;
  ct: t_custom_type;
  oldname: string;
  i: integer;
begin

  ct := nil;
  if scriptchanged then
  begin
    if customtype = nil then
    begin
      if not lua then
        ct := t_custom_type.create_type_from_auto_assembler_script(script)
      else
        ct := t_custom_type.create_type_from_lua_script(script);
    end
    else
    begin

      ct := customtype;
      oldname := ct.Name;
      ct.setScript(script, lua);

      if oldname <> ct.Name then
      begin
        reg := Tregistry.Create;
        reg.DeleteKey('\Software\'+strDebloatEngine+'\CustomTypes\' + oldname);
        freeandnil(reg);
      end;
    end;

    reg := Tregistry.Create;
    if Reg.OpenKey('\Software\'+strDebloatEngine+'\CustomTypes\' + ct.Name, True) then
    begin
      reg.WriteString('Script', script);
      if lua then
        reg.WriteBool('lua', True);

    end;

    freeandnil(reg);

    refresh_custom_types;

    if (ct <> nil) then
    begin
      for i := 0 to vartype.Items.Count - 1 do
        if t_custom_type(vartype.items.objects[i]) = ct then
        begin
          vartype.ItemIndex := i;
          if assigned(vartype.OnChange) then
            vartype.OnChange(vartype);
          break;
        end;
    end;

  end;
end;

procedure TMainForm.mi_edit_custom_type_click(Sender: TObject);
var
  ct: t_custom_type;
begin
  ct := t_custom_type(vartype.Items.Objects[vartype.ItemIndex]);
  if (ct <> nil) and ((ct.custom_type_type = ctt_auto_assembler) or
    (ct.custom_type_type = ctt_lua_script)) then
  begin

    with tfrm_auto_inject.Create(self) do
    begin
      injectintomyself := True;
      custom_type_script := True;
      custom_type_callback := @create_custom_type;
      CustomType := ct;
      if ct.custom_type_type = ctt_lua_script then
        script_mode := sm_lua;

      assemblescreen.Lines.Text := CustomType.script;

      Show;
    end;

  end;
end;

procedure TMainForm.mi_define_new_custom_type_lua_click(Sender: TObject);
var
  fbn, n: string;
begin
  n := 'Custom LUA type';
  fbn := 'customvaluetype';
  if custom_types.Count > 0 then
  begin
    n := n + ' ' + IntToStr(custom_types.Count + 1);
    fbn := fbn + IntToStr(custom_types.Count + 1);
  end;

  with tfrm_auto_inject.Create(self) do
  begin
    injectintomyself := True;
    custom_type_script := True;
    custom_type_callback := @create_custom_type;
    CustomType := nil;
    script_mode := sm_lua;

    with assemblescreen.Lines do
    begin
      Add('--Note: keep the function base name unique.');
      Add('local typename="' + n + '" --shown as the typename in ce');
      Add('local bytecount=4  --number of bytes of this type');
      Add('local functionbasename="' + fbn + '"');
      Add('local usesfloat=false');
      Add('local usesstring=false');
      Add('');
      Add('function ' + fbn + '_bytestovalue(b1,b2,b3,b4,address)');
      Add('--Add extra byte parameters as required');
      Add('return 123');
      Add('');
      Add('end');
      Add('');
      Add('function ' + fbn + '_valuetobytes(i,address)');
      Add('');
      Add('--return the bytes to write (usually only used when you change the value)');
      Add('return 0,0,0,0');
      Add('');
      Add('end');
      Add('return typename, bytecount, functionbasename, usesfloat, usesstring');
    end;
    Show;

  end;
end;

procedure TMainForm.mi_define_new_custom_type_click(Sender: TObject);
var
  fbn, n: string;
begin
  n := 'Custom Type Name';
  if custom_types.Count > 0 then
    n := n + ' ' + IntToStr(custom_types.Count + 1);

  with tfrm_auto_inject.Create(self) do
  begin
    injectintomyself := True;
    custom_type_script := True;
    custom_type_callback := @create_custom_type;
    CustomType := nil;

    with assemblescreen.Lines do
    begin
      Add('alloc(ConvertRoutine,1024)');
      Add('alloc(ConvertBackRoutine,1024)');
      Add('alloc(TypeName,256)');
      Add('alloc(ByteSize,4)');
      Add('alloc(UsesFloat,1)');
      Add('alloc(UsesString,1)');
      Add('alloc(MaxStringSize,2)');
      Add('alloc(CallMethod,1)');
      Add('');
      Add('TypeName:');
      Add('db ''' + n + ''',0');
      Add('');
      Add('ByteSize:');
      Add('dd 4');
      Add('');
      Add('UsesFloat:');
      Add('db 0 //Change to 1 if this custom type should be treated as a float');
      Add('');
      Add('UsesString:');
      Add('db 0');
      Add('');
      Add('MaxStringSize:');
      Add('dw #100');
      Add('');
      Add('CallMethod:');
      Add('db 1 //Remove or change to 0 for legacy call mechanism');
      Add('');
      Add('//The convert routine should hold a routine that converts the data to an integer (in eax)');
      Add('//function declared as: cdecl int ConvertRoutine(unsigned char *input, PTR_UINT address);');
      Add('//Note: Keep in mind that this routine can be called by multiple threads at the same time.');
      Add('ConvertRoutine:');
      Add('//jmp dllname.functionname');
      add('[64-bit]');
      Add('//or manual:');
      Add('//parameters: (64-bit)');
      {$ifdef windows}
      Add('//rcx=address of input');
      Add('//rdx=address');
      Add('mov eax,[rcx] //eax now contains the bytes ''input'' pointed to');
      {$else}
      Add('//rdi=address of input');
      Add('//rsi=address');
      Add('mov eax,[rdi] //eax now contains the bytes ''input'' pointed to');
      {$endif}
      Add('');
      Add('ret');
      add('[/64-bit]');
      add('');
      {$ifndef darwin}
      add('[32-bit]');
      Add('//jmp dllname.functionname');
      Add('//or manual:');
      Add('//parameters: (32-bit)');
      Add('push ebp');
      Add('mov ebp,esp');
      Add('//[ebp+8]=address of input');
      Add('//[ebp+c]=address');
      Add('//example:');
      Add('mov eax,[ebp+8] //place the address that contains the bytes into eax');
      Add('mov eax,[eax] //place the bytes into eax so it''s handled as a normal 4 byte value');
      Add('');
      Add('pop ebp');
      Add('ret');
      add('[/32-bit]');
      {$endif}

      Add('');
      Add('//The convert back routine should hold a routine that converts the given integer back to a row of bytes (e.g when the user wats to write a new value)');
      Add('//function declared as: cdecl void ConvertBackRoutine(int i, PTR_UINT address, unsigned char *output);');
      Add('ConvertBackRoutine:');
      Add('//jmp dllname.functionname');
      Add('//or manual:');
      Add('[64-bit]');
      Add('//parameters: (64-bit)');
      {$ifdef windows}
      Add('//ecx=input (integer)');
      Add('//rdx=address');
      Add('//r8=address of output');
      Add('//example:');
      Add('mov [r8],ecx //place the integer at the 4 bytes pointed to by r8');
      {$else}
      Add('//edi=input (integer)');
      Add('//rsi=address');
      Add('//rdx=address of output');
      Add('//example:');
      Add('mov [rsi],edi //place the integer at the 4 bytes pointed to by rdx');
      {$endif}

      Add('');
      Add('ret');
      Add('[/64-bit]');
      add('');
{$ifndef darwin}
      Add('[32-bit]');
      Add('//parameters: (32-bit)');
      Add('push ebp');
      Add('mov ebp,esp');
      Add('//[ebp+8]=input');
      Add('//[ebp+c]=address');
      Add('//[ebp+10]=address of output');
      Add('//example:');
      Add('push eax');
      Add('push ebx');
      Add('mov eax,[ebp+8] //load the value into eax');
      Add('mov ebx,[ebp+10] //load the output address into ebx');
      Add('mov [ebx],eax //write the value into the address');
      Add('pop ebx');
      Add('pop eax');

      Add('');
      Add('pop ebp');
      Add('ret');
      add('[/32-bit]');
{$endif}
      Add('');
    end;

    Show;
  end;

end;

procedure TMainForm.mi_recursive_set_value_click(Sender: TObject);
begin
  mi_recursive_set_value.Checked := not mi_recursive_set_value.Checked;

  if addresslist.selected_record <> nil then
  begin
    if mi_recursive_set_value.Checked then
      addresslist.selected_record.options :=
        addresslist.selected_record.options + [mo_recursive_set_value]
    else
      addresslist.selected_record.options :=
        addresslist.selected_record.options - [mo_recursive_set_value];
  end;
end;

procedure TMainForm.mi_rename_tab_click(Sender: TObject);
var
  s: string;
begin
  s := scantablist.TabText[scantablist.selected_tab];
  if InputQuery(rs_debloat_engine, rs_what_will_be_the_new_name_for_this_tab, s) then
    scantablist.TabText[scantablist.selected_tab] := s;
end;

procedure TMainForm.save_current_state(scanstate: p_scan_state; skipuservalues: boolean = false);
begin
  scanstate^.alignsizechangedbyuser := alignsizechangedbyuser;

  scanstate^.compare_to_saved_scan := compare_to_saved_scan;
  scanstate^.currently_selected_saved_resultname := currently_selected_saved_resultname;
  scanstate^.compare_to_column := ActivePreviousResultColumn;

  scanstate^.cb_compare_to_saved_scan.visible := cb_compare_to_saved_scan.Visible;

  scanstate^.lblcompare_to_saved_scan.Caption := lblcompare_to_saved_scan.Caption;
  scanstate^.lblcompare_to_saved_scan.Visible := lblcompare_to_saved_scan.Visible;

  if not skipuservalues then
  begin
    scanstate^.from_address.Text := from_address.Text;
    scanstate^.to_address.Text := to_address.Text;
  end;

  scanstate^.cb_fast_scan.Checked := cb_fast_scan.Checked;

  if not skipuservalues then
    scanstate^.edt_alignment.Text := edt_alignment.Text;

  scanstate^.edt_alignment.enabled := edt_alignment.enabled;

  scanstate^.rb_fsm_aligned.checked := rb_fsm_aligned.checked;

  if not skipuservalues then
    scanstate^.scanvalue.Text := scanvalue.Text;

  scanstate^.scanvalue.Visible := scanvalue.Visible;

  if scanvalue2 <> nil then
  begin
    scanstate^.scanvalue2.exists := True;
    if not skipuservalues then
      scanstate^.scanvalue2.Text := scanvalue2.Text;
  end
  else
    scanstate^.scanvalue2.exists := False;

  scanstate^.scantype.options := scantype.Items.Text;
  scanstate^.scantype.Enabled := scantype.Enabled;
  scanstate^.scantype.ItemIndex := scantype.ItemIndex;
  scanstate^.scantype.dropdowncount := scantype.DropDownCount;

  scanstate^.vartype.Enabled := vartype.Enabled;
  scanstate^.vartype.ItemIndex := vartype.ItemIndex;

  scanstate^.firstscanstate.Caption := btn_new_scan.Caption;
  scanstate^.firstscanstate.Enabled := btn_new_scan.Enabled;
  scanstate^.nextscanstate.Enabled := btn_next_scan.Enabled;

  scanstate^.gb_scan_options_enabled := gb_scan_options.Enabled;

  scanstate^.float_panel.Visible := pnl_float.Visible;
  scanstate^.float_panel.rounded := rt1.Checked;
  scanstate^.float_panel.roundedextreme := rt2.Checked;
  scanstate^.float_panel.truncated := rt3.Checked;

  scanstate^.rb_bit.Visible := rb_bit.Visible;
  scanstate^.rb_bit.Enabled := rb_bit.Enabled;
  scanstate^.rb_bit.Checked := rb_bit.Checked;

  scanstate^.rb_dec.Visible := rb_dec.Visible;
  scanstate^.rb_dec.Enabled := rb_dec.Enabled;
  scanstate^.rb_dec.Checked := rb_dec.Checked;

  scanstate^.cb_hexadecimal.Visible := cb_hexadecimal.Visible;
  scanstate^.cb_hexadecimal.Checked := cb_hexadecimal.Checked;
  scanstate^.cb_hexadecimal.Enabled := cb_hexadecimal.Enabled;

  scanstate^.cb_unicode.Visible := cb_unicode.visible;
  scanstate^.cb_unicode.checked := cb_unicode.checked;

  scanstate^.cb_repeat_until_stopped.visible := cb_repeat_until_stopped.visible;
  scanstate^.cb_repeat_until_stopped.checked := cb_repeat_until_stopped.Checked;

  scanstate^.cbcodepage.Visible := cbcodepage.visible;
  scanstate^.cbcodepage.checked := cbcodepage.checked;
  scanstate^.cb_case_sensitive.Visible := cb_case_sensitive.visible;
  scanstate^.cb_case_sensitive.checked := cb_case_sensitive.checked;
  scanstate^.cb_not.visible := cb_not.visible;
  scanstate^.cb_not.checked := cb_not.checked;
  scanstate^.cb_lua_formula.visible := cb_lua_formula.Visible;
  scanstate^.cb_lua_formula.checked := cb_lua_formula.Checked;
  scanstate^.cb_new_lua_state.visible := cb_new_lua_state.Visible;
  scanstate^.cb_new_lua_state.checked := cb_new_lua_state.checked;

  if cbpercentage <> nil then
  begin
    scanstate^.cbpercentage.exists := False;
    scanstate^.cbpercentage.Checked := cbpercentage.Checked;
  end
  else
    scanstate^.cbpercentage.exists := False;

  scanstate^.btnFirst.tag := btnFirst.tag;
  scanstate^.foundlist3.ItemIndex := foundlist3.ItemIndex;

  scanstate^.foundlist_display_override := foundlist_display_override;

  scanstate^.cb_not.Checked := cb_not.checked;
  scanstate^.cb_float_simple.Checked := cb_float_simple.checked

end;

procedure TMainForm.setup_initial_scan_tab_state(scanstate: p_scan_state;
  is_first_entry: boolean);
begin
  ZeroMemory(scanstate, sizeof(t_scan_state));

  if is_first_entry then
  begin
    scanstate^.memscan := memscan;
    scanstate^.foundlist := foundlist;
  end
  else
  begin
    scanstate^.memscan := t_mem_scan.Create(ProgressBar);
    scanstate^.memscan.gui_scanner := true;
    scanstate^.memscan.on_gui_update := @memscan_gui_update;
    scanstate^.foundlist := t_found_list.Create(foundlist3, scanstate^.memscan);
    scanstate^.memscan.on_initial_scan_done := memscan.on_initial_scan_done;
    scanstate^.memscan.on_scan_done := memscan.on_scan_done;
    scanstate^.memscan.on_scan_start := memscan.on_scan_start;
  end;

  save_current_state(scanstate);
  reload_previous_results;
  ActivePreviousResultColumn := 2;
end;

procedure TMainForm.scan_tab_list_tab_change(Sender: TObject; oldselection: integer);
var
  oldstate, newstate: p_scan_state;
begin
  oldstate := scantablist.TabData[oldselection];
  newstate := scantablist.TabData[scantablist.selected_tab];

  save_current_state(oldstate);

  if newstate <> nil then
  begin
    mainform.BeginFormUpdate;
    foundlist3.beginupdate;
    foundlist.Deinitialize;

    foundlist_display_override := 0;

    scantype.OnChange := nil;
    vartype.onchange := nil;
    rb_bit.OnClick := nil;
    rb_dec.Onclick := nil;
    cb_hexadecimal.OnClick := nil;

    scanvalue.Text := newstate^.scanvalue.Text;
    scanvalue.Visible := newstate^.scanvalue.Visible;

    if newstate^.scanvalue2.exists then
    begin
      create_scan_value2;
      scanvalue2.Text := newstate^.scanvalue2.Text;
    end
    else
    begin
      destroy_scan_value2;
    end;

    alignsizechangedbyuser := newstate^.alignsizechangedbyuser;
    compare_to_saved_scan := newstate^.compare_to_saved_scan;
    currently_selected_saved_resultname := newstate^.currently_selected_saved_resultname;

    cb_compare_to_saved_scan.visible := newstate^.cb_compare_to_saved_scan.visible;

    lblcompare_to_saved_scan.Caption := newstate^.lblcompare_to_saved_scan.Caption;
    lblcompare_to_saved_scan.Visible := newstate^.lblcompare_to_saved_scan.Visible;

    scantype.items.Text := newstate^.scantype.options;
    scantype.Enabled := newstate^.scantype.Enabled;
    scantype.ItemIndex := newstate^.scantype.ItemIndex;
    scantype.DropDownCount := newstate^.scantype.dropdowncount;

    vartype.Enabled := newstate^.vartype.Enabled;
    vartype.ItemIndex := newstate^.vartype.ItemIndex;

    btn_new_scan.Caption := newstate^.firstscanstate.Caption;
    btn_new_scan.Enabled := newstate^.firstscanstate.Enabled;

    btn_next_scan.Enabled := newstate^.nextscanstate.Enabled;

    set_gb_scan_options_enabled(newstate^.gb_scan_options_enabled);

    cb_fast_scan.OnChange := nil;
    cb_fast_scan.Checked := newstate^.cb_fast_scan.Checked;
    cb_fast_scan.OnChange := @cb_fast_scan_change;

    edt_alignment.Text := newstate^.edt_alignment.Text;
    edt_alignment.Enabled := newstate^.edt_alignment.enabled;
    rb_fsm_aligned.checked := newstate^.rb_fsm_aligned.checked;
    if not rb_fsm_aligned.checked then
      rbfsm_last_digts.checked := true;

    pnl_float.Visible := newstate^.float_panel.Visible;
    rt1.Checked := newstate^.float_panel.rounded;
    rt2.Checked := newstate^.float_panel.roundedextreme;
    rt3.Checked := newstate^.float_panel.truncated;

    rb_bit.Visible := newstate^.rb_bit.Visible;
    rb_bit.Enabled := newstate^.rb_bit.Enabled;
    rb_bit.Checked := newstate^.rb_bit.Checked;

    rb_dec.Visible := newstate^.rb_dec.Visible;
    rb_dec.Enabled := newstate^.rb_dec.Enabled;
    rb_dec.Checked := newstate^.rb_dec.Checked;

    cb_hexadecimal.Visible := newstate^.cb_hexadecimal.Visible;
    cb_hexadecimal.Checked := newstate^.cb_hexadecimal.Checked;
    cb_hexadecimal.Enabled := newstate^.cb_hexadecimal.Enabled;

    if newstate^.cbpercentage.exists then
    begin
      create_cb_percentage;
      cbpercentage.Checked := newstate^.cbpercentage.Checked;
    end
    else
      destroy_cb_percentage;

    btnFirst.tag := newstate^.btnFirst.tag;

    scantype.OnChange := @scan_type_change;
    VarType.OnChange := @var_type_change;
    rb_bit.OnClick := @rb_bit_click;
    rb_dec.Onclick := @rb_dec_click;
    cb_hexadecimal.OnClick := @cb_hexadecimal_click;

    memscan := newstate^.memscan;
    foundlist := newstate^.foundlist;

    if VarType.itemindex = 10 then
    begin
      create_group_config_button;
      scantype.Visible := false;
      lbl_scan_type.Visible := false;
    end
    else
    begin
      destroy_group_config_button;
      scantype.Visible := true;
      lbl_scan_type.Visible := true;
    end;

    update_scan_type;

    foundcount := foundlist.Initialize(get_var_type, memscan.customtype);

    cb_unicode.Visible := newstate^.cb_unicode.visible;
    cb_unicode.checked := newstate^.cb_unicode.checked;
    cbCodePage.Visible := newstate^.cbCodePage.visible;
    cbCodePage.checked := newstate^.cbCodePage.checked;
    cb_case_sensitive.Visible := newstate^.cb_case_sensitive.visible;
    cb_case_sensitive.checked := newstate^.cb_case_sensitive.checked;

    cb_repeat_until_stopped.visible := newstate^.cb_repeat_until_stopped.visible;
    cb_repeat_until_stopped.Checked := newstate^.cb_repeat_until_stopped.checked;
    cb_not.visible := newstate^.cb_not.visible;
    cb_not.checked := newstate^.cb_not.Checked;
    cb_lua_formula.visible := newstate^.cb_lua_formula.visible;
    cb_lua_formula.checked := newstate^.cb_lua_formula.checked;
    cb_new_lua_state.visible := newstate^.cb_new_lua_state.visible;
    cb_new_lua_state.Checked := newstate^.cb_new_lua_state.checked;

    if newstate^.foundlist3.ItemIndex = -1 then
      newstate^.foundlist3.ItemIndex := 0;

    if (newstate^.foundlist3.ItemIndex < foundcount) then
    begin
      foundlist3.multiselect := false;
      foundlist3.ItemIndex := newstate^.foundlist3.ItemIndex;
      foundlist3.Items[newstate^.foundlist3.ItemIndex].Selected := True;
      foundlist3.Items[newstate^.foundlist3.ItemIndex].MakeVisible(False);
      foundlist3.Items[newstate^.foundlist3.ItemIndex].Top := 0;
      foundlist3.multiselect := true;
    end;

    foundlist_display_override := newstate^.foundlist_display_override;

    cb_not.Checked := newstate^.cb_not.checked;
    cb_float_simple.checked := newstate^.cb_float_simple.Checked;

    update_float_related_positions;

    reload_previous_results;
    ActivePreviousResultColumn := newstate^.compare_to_column;

    foundlist3.endupdate;

    mainform.EndFormUpdate;

  end;
end;

procedure TMainForm.mi_add_tab_click(Sender: TObject);
var
  i: integer;
  c: array of tcontrol;
  foundlistheightdiff: integer;
  newstate: p_scan_state;

  scantabtopcontrol: TControl;
begin

  if scantablist = nil then
  begin
    foundlistheightdiff := btn_memory_view.top - (foundlist3.top + foundlist3.Height);

    scantablist := t_tablist.Create(self);
    scantablist.Name := 'ScantabList';

    scantabtopcontrol := panel7;
    if scantabtopcontrol.top+scantabtopcontrol.Height<ProgressBar.Top+ProgressBar.Height then
      scantabtopcontrol := ProgressBar;

    scantablist.AnchorSideTop.Control := scantabtopcontrol;
    scantablist.AnchorSideTop.Side := asrBottom;

    scantablist.AnchorSideLeft.Control := panel5;
    scantablist.AnchorSideLeft.Side := asrLeft;

    scantablist.AnchorSideRight.Control := logo_panel;
    if scantabtopcontrol.Top+scantabtopcontrol.Height<(logo_panel.Height-4) then
      scantablist.AnchorSideRight.Side := asrLeft
    else
      scantablist.AnchorSideRight.Side := asrRight;

    scantablist.BorderSpacing.Top := 4;

    scantablist.PopupMenu := pm_tablist;
    scantablist.color := panel5.GetRGBColorResolvingParent;
    scantablist.Parent := panel5;
    scantablist.Anchors := [akTop, akLeft, akRight];

    scantablist.Height := scantablist.Canvas.TextHeight('WwJjDdQq')+4;

    label6.AnchorSideTop.Control := scantablist;

    i := scantablist.AddTab(rs_scan + ' 1');

    getmem(newstate, sizeof(t_scan_state));
    setup_initial_scan_tab_state(newstate, True);
    scantablist.TabData[i] := newstate;

    i := scantablist.AddTab(rs_scan + ' 2');
    getmem(newstate, sizeof(t_scan_state));
    setup_initial_scan_tab_state(newstate, False);
    scantablist.TabData[i] := newstate;

    scantablist.on_tab_change := @scan_tab_list_tab_change;
    scantablist.selected_tab := i;

    tabcounter := 3;

    scantablist.Brush.Color := panel5.color;

    foundlist3.Height := btn_memory_view.top - foundlist3.top - foundlistheightdiff;

    scantype.Top := scantype.top+scantablist.Height+4;
  end
  else
  begin
    i := scantablist.addtab(rs_scan + ' ' + IntToStr(tabcounter));
    getmem(newstate, sizeof(t_scan_state));
    setup_initial_scan_tab_state(newstate, False);
    scantablist.TabData[i] := newstate;

    scantablist.selected_tab := i;
    Inc(tabcounter);
  end;

  if btn_next_scan.Enabled then
    btn_new_scan.click;

end;

procedure TMainForm.mi_close_tab_click(Sender: TObject);
var
  oldscanstate: p_scan_state;
  oldindex: integer;
begin
  if (scantablist <> nil) and (scantablist.Count > 1) then
  begin
    oldindex := scantablist.selected_tab;
    oldscanstate := scantablist.TabData[scantablist.selected_tab];

    if oldindex < scantablist.Count - 1 then
      scantablist.selected_tab := oldindex + 1
    else
      scantablist.selected_tab := oldindex - 1;

    scantablist.RemoveTab(oldindex);

    freeandnil(oldscanstate^.foundlist);
    freeandnil(oldscanstate^.memscan);
    freememandnil(oldscanstate);
  end;
end;

procedure TMainForm.update_float_related_positions;
begin
  if pnl_float.visible then
  begin
    cb_float_simple.visible := true;
  end
  else
  begin

    cb_float_simple.visible := (get_var_type in [vt_single, vt_double, vt_all]) and (get_scan_type <> so_unknown_value);
  end;

end;

procedure TMainForm.mi_freeze_negative_click(Sender: TObject);
begin
  addresslist.activate_selected(ft_allow_decrease);
end;

procedure TMainForm.mi_freeze_positive_click(Sender: TObject);
begin
  addresslist.activate_selected(ft_allow_increase);
end;

procedure TMainForm.mi_save_scanresults_click(Sender: TObject);
var
  n: string;
begin
  if memscan.nextscan_count > 0 then
  begin
    n := rs_scanresult + ' ' + IntToStr(memscan.nextscan_count + 1);
    if inputquery(rs_save_scan_results, rs_what_name_do_you_want_to_give_to_these_scanresults, n) then
    begin
      memscan.saveresults(n);
      cb_compare_to_saved_scan.caption := rs_compare_to_saved_scan;
      reload_previous_results;
    end;
  end;
end;

procedure TMainForm.mi_show_as_binary_click(Sender: TObject);
begin
  if (addresslist.selected_record <> nil) and
    (addresslist.selected_record.vartype = vt_binary) then
    addresslist.selected_record.extra.bit_data.showasbinary := not
      addresslist.selected_record.extra.bit_data.showasbinary;
end;

procedure TMainForm.mi_undo_value_click(Sender: TObject);
begin
  if (addresslist.selected_record <> nil) and (addresslist.selected_record.canUndo) then
    addresslist.selected_record.undo_set_value;
end;

procedure TMainForm.mi_wireframe_click(Sender: TObject);
begin
  {$ifdef windows}
  safed3dhook;
  if d3d_hook <> nil then
    d3d_hook.set_wireframe_mode(mi_wireframe.Checked);

  updated3dgui;
  {$endif}
end;

procedure TMainForm.mi_zbuffer_click(Sender: TObject);
begin
  {$ifdef windows}
  safed3dhook;
  if d3d_hook <> nil then
    d3d_hook.set_disabled_z_buffer(mi_zbuffer.Checked);

  updated3dgui;
  {$endif}
end;

procedure TMainForm.mi_zero_terminate_click(Sender: TObject);
begin
  if (addresslist.selected_record <> nil) and
    (addresslist.selected_record.VarType = vtString) then
    addresslist.selected_record.Extra.stringData.zero_terminate := not
      addresslist.selected_record.Extra.stringData.zero_terminate;
end;

procedure TMainForm.panel5_resize(Sender: TObject);
var
  widthleft, w, aw: integer;
  i: integer;

  f: double;
begin
  if sender <> nil then
  begin
    w := (panel5.clientwidth-scanvalue.left)-5;
    aw := andlabel.width+8;
    scanvalue2.width := (w div 2) - (aw div 2);
  end;

  widthleft := foundlist3.clientwidth-foundlist3.Columns[0].Width;

  if mi_show_previous_value.checked then
  begin
    if mi_only_show_current_compare_to_column.checked then
    begin
      w := widthleft div 2;
      foundlist3.columns[1].width := ceil(w*1.1);
      for i := 2 to foundlist3.columns.count-1 do
      begin
        if foundlist3.columns[i].visible then
          foundlist3.columns[i].width := trunc(w*0.9);
      end;
    end
    else
    begin

      if (widthleft>0) and (foundlist3.ColumnCount>1) then
        w := widthleft div (foundlist3.ColumnCount-1)
      else
        w := 4;

      f := w*1.1;
      foundlist3.columns[1].width := ceil(f);

      widthleft := widthleft-foundlist3.columns[1].width;
      if (widthleft>0) and (foundlist3.ColumnCount>2) then
        w := widthleft div (foundlist3.ColumnCount-2)
      else
        w := 4;

      for i := 2 to foundlist3.ColumnCount-1 do
        foundlist3.columns[i].width := TWidth(w);
    end;
  end
  else
  begin
    foundlist3.columns[1].width := widthleft;
  end;

end;

procedure TMainForm.pm_tablist_popup(Sender: TObject);
var
  x, y: integer;
begin
  if scantablist <> nil then
  begin
    x := scantablist.ScreenToClient(mouse.cursorpos).x;
    y := scantablist.ScreenToClient(mouse.cursorpos).y;
    mi_close_tab.Visible := scantablist.get_tab_index_at(x, y) <> -1;
    mi_tablist_seperator.Visible := mi_close_tab.Visible;
    mi_rename_tab.Visible := mi_close_tab.Visible;
  end;
end;

procedure TMainForm.pm_value_type_popup(Sender: TObject);
begin
  mi_edit_custom_type.Visible := (vartype.ItemIndex <> -1) and
    (vartype.items.objects[vartype.ItemIndex] <> nil);
  mi_delete_custom_type.Visible := mi_edit_custom_type.Visible;

  mi_show_custom_type_debug.visible := mi_edit_custom_type.Visible and (GetKeyState(VK_SHIFT) and 32768 = 32768);

end;

procedure TMainForm.mi_show_custom_type_debug_click(Sender: TObject);
var ct: t_custom_type;
begin
  ct := t_custom_type(vartype.items.objects[vartype.ItemIndex]);
  ct.showDebugInfo;
end;

procedure TMainForm.mi_show_previous_value_click(Sender: TObject);
var
  reg: Tregistry;
  i: integer;
begin

  if mi_show_previous_value.checked then
  begin
    mi_only_show_current_compare_to_column.enabled := true;
    if mi_only_show_current_compare_to_column.checked then
    begin
      foundlist3.Column[2].visible := true;
      for i := 3 to foundlist3.columncount-1 do
        foundlist3.column[i].Visible := false;
    end
    else
    begin
      for i := 2 to foundlist3.columncount-1 do
        foundlist3.column[i].Visible := true;
    end;
  end
  else
  begin
    mi_only_show_current_compare_to_column.checked := false;
    mi_only_show_current_compare_to_column.enabled := false;
    for i := 2 to foundlist3.columncount-1 do
      foundlist3.column[i].Visible := false;
  end;

  panel5_resize(nil);

  cereg.writeBool('Show previous value column', mi_show_previous_value.checked);
end;

procedure TMainForm.do_new_scan;
var c: TListColumn;
begin
  if save_first_scan_thread <> nil then
  begin
    save_first_scan_thread.Terminate;
    save_first_scan_thread.WaitFor;
    FreeAndNil(save_first_scan_thread);
  end;

  cleanup_previous_results;
  c := foundlist3.Columns.Add;
  c.caption := rs_previous;
  c.tag := foundlist_colors.compare_to_header_color;
  f_active_previous_result_column := 2;

  fast_scan := form_settings.cb_fast_scan.Checked;

  vartype.Visible := True;

  foundcount := 0;
  foundlist.Clear;

  btn_new_scan.Caption := str_first_scan;

  btn_next_scan.Enabled := False;
  vartype.Enabled := True;

  scanvalue.Visible := True;
  scan_text.Visible := True;

  update_scan_type;
  Scantype.ItemIndex := 0;

  set_gb_scan_options_enabled(True);

  var_type_change(vartype);

  if scanvalue.Visible and scanvalue.Enabled then
  begin
    scanvalue.SetFocus;
    scanvalue.SelectAll;
  end;

  compare_to_saved_scan := False;
  lblcompare_to_saved_scan.Visible := False;
  cb_compare_to_saved_scan.Checked := false;
  cb_compare_to_saved_scan.Caption := str_compare_to_first_scan;
  cb_compare_to_saved_scan.Visible := false;

  mi_display_default.checked := true;
  foundlist_display_override := 0;

  {$ifdef windows}
  if form_settings.cb_pause_when_scanning_on_by_default.checked then
    cb_pause_while_scanning.Checked := true;
  {$endif}

  cbpercentage.checked := false;
end;

procedure TMainForm.btn_new_scan_click(Sender: TObject);
begin
  btnFirst.click;
end;

procedure TMainForm.btn_next_scan_click(Sender: TObject);
begin
  btnNext.click;
end;

procedure TMainForm.btn_memory_view_click(Sender: TObject);
begin
  memory_browser.Show;
  if memory_browser.WindowState = wsMinimized then
    memory_browser.WindowState := wsNormal;
end;

function TMainForm.onhelp(Command: word; Data: PtrInt; var CallHelp: boolean): boolean;
var
  wikipath: string;
  wikiurl: string;
begin
  callhelp := False;
  Result := True;

  wikipath := 'https://wiki.debloatengine.org/index.php';
  wikiurl := '';

  if command = HELP_CONTEXT then
  begin
    case data of
      1:    wikiurl := '?';
      2:    wikiurl := '?title=Help_File:AboutLong';
      4:    wikiurl := '?title=Tutorials:AttachToProcess';
      11:   wikiurl := '?title=Help_File:Table_Extras';
      12:   wikiurl := '?title=Help_File:Memory_view';
      19:   wikiurl := '?title=Cheat_Engine:Lua';
      1089: wikiurl := '?title=Cheat_Engine:Auto_Assembler';
    end;

    {$ifdef windows}
    if wikiurl = '' then
      HtmlHelpA(Win32WidgetSet.AppHandle, PChar(debloat_engine_dir + 'debloatengine.chm'), HH_HELP_CONTEXT, Data)
    else
    {$endif}
      ShellExecute(0, 'open', pchar(wikipath+wikiurl), nil, nil, SW_SHOW);

  end;

end;

procedure TMainForm.FormCreate(Sender: TObject);
var
  tokenhandle: thandle;
  {$ifdef windows}
  tp: TTokenPrivileges;
  prev: TTokenPrivileges;
  {$endif}

  ReturnLength: Dword;

  different_width: integer;
  x: array of integer;

  errormode: dword;
  minworkingsize, maxworkingsize: ptruint;

  po_directory, Lang, FallbackLang: string;

  rs: TResourceStream;

  i: integer;

  dir: string;
  createlog: boolean;
  s: string;
begin
  exceptionerrorcs := TCriticalSection.Create;
  mtid := MainThreadID;

  tthread.NameThreadForDebugging('Main GUI Thread', GetCurrentThreadId);

  previous_result_list := Tlist.Create;

  {$if (LCL_FULLVERSION > 1060400) and (lcl_fullversion <=1080200)}
  Foundlist3.Dragmode := dmManual;
  {$endif}

  lastAdded.vartype := vt_dword;

  mi_sign_table.visible := {$ifdef windows}can_sign_tables{$else}false{$endif};

  vartype.Items.Clear;
  vartype.items.add(rs_vt_binary);
  vartype.items.add(rs_vt_byte);
  vartype.items.add(rs_vt_word);
  vartype.items.add(rs_vt_dword);
  vartype.items.add(rs_vt_qword);
  vartype.items.add(rs_vt_single);
  vartype.items.add(rs_vt_double);
  vartype.items.add(rs_vt_string);
  vartype.items.add(rs_vt_byte_array);
  vartype.items.add(rs_vt_all);
  vartype.items.add(rs_vt_grouped);
  vartype.ItemIndex := 3;

  {$ifdef windows}
  {$ifdef cpu64}
  if WindowsVersion = wvVista then
    foundlist3.OnCustomDrawItem := nil;
  {$endif}
  {$endif}

  {$if defined(CPU386) or defined(CPUX86_64)}
  Set8087CW($133f);
  SetSSECSR($1f80);
  {$endif}

  {$ifdef windows}
  if (WindowsVersion >= wv7) and assigned(change_window_message_filter) then
  try
   change_window_message_filter(73, 1);
   change_window_message_filter(WM_DROPFILES, 1);
  except;
  end;
  {$endif}

  lua_files := t_lua_file_list.Create;
  LuaForms := TList.Create;
  try
    lua_do_script('package.path = package.path .. [[;' + tables_dir + '\?.lua]]');
  except
    OutputDebugString('LUA_DoScript failure: package.path');
  end;

  InternalLuaFiles := t_lua_file_list.Create;

  rs := TResourceStream.Create(HInstance, 'BUILDIN_ACTIVATE', RT_RCDATA);
  InternalLuaFiles.Add(t_luafile.Create('Activate', rs));
  freeandnil(rs);

  rs := TResourceStream.Create(HInstance, 'BUILDIN_DEACTIVATE', RT_RCDATA);
  InternalLuaFiles.Add(t_luafile.Create('Deactivate', rs));
  freeandnil(rs);

  dir := cereg.readString('Initial tables dir');
  if dir = '' then dir := tables_dir;

  SaveDialog1.InitialDir := dir;
  OpenDialog1.InitialDir := dir;

  s := ChangeFileExt(application.exename, '.DBG');
  if FileExists(s) then
    cedebugsymbolspresent := true;
  createlog := false;
  mi_enable_lcl_debug.Checked := False;
  mi_enable_lcl_debug.Visible := False;

  application.OnHelp := @onhelp;

  Forms.Application.ShowButtonGlyphs := sbgNever;
  application.OnException := @exceptionhandler;
  {$ifdef windows}
  errormode := SetErrorMode(0);
  setErrorMode(errormode or SEM_FAILCRITICALERRORS or SEM_NOOPENFILEERRORBOX);
  {$endif}

  frmLuaTableScript := tfrm_auto_inject.Create(self);
  frmLuaTableScript.script_mode := sm_lua;

  frmLuaTableScript.Caption := rs_lua_script_cheat_table;
  frmLuaTableScript.Save1.OnClick := miSave.onclick;
  frmLuaTableScript.save_as1.OnClick := save1.OnClick;
  frmLuaTableScript.Name := 'frmLuaTableScript';

  hotkeypressed := -1;

  tokenhandle := 0;
  {$ifdef windows}
  if ownprocesshandle <> 0 then
  begin
    if OpenProcessToken(ownprocesshandle, TOKEN_QUERY or TOKEN_ADJUST_PRIVILEGES,
      tokenhandle) then
    begin
      ZeroMemory(@tp, sizeof(tp));

      if lookupPrivilegeValue(nil, 'SeDebugPrivilege', tp.Privileges[0].Luid) then
      begin
        tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
        tp.PrivilegeCount := 1;
        if not AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp),
          prev, returnlength) then
          ShowMessage(rs_failure_setting_the_debug_privilege);
      end;

      if lookupPrivilegeValue(nil, 'SeTcbPrivilege', tp.Privileges[0].Luid) then
      begin
        tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
        tp.PrivilegeCount := 1;
        if not AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp),
          prev, returnlength) then
          ShowMessage(rs_failure_setting_the_se_tcb_privilege_privilege);
      end;

      if lookupPrivilegeValue(nil, 'SeTcbPrivilege', tp.Privileges[0].Luid) then
      begin
        tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
        tp.PrivilegeCount := 1;
        if not AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp),
          prev, returnlength) then
          ShowMessage(rs_failure_setting_the_se_tcb_privilege_privilege);
      end;

      ZeroMemory(@tp, sizeof(tp));
      if lookupPrivilegeValue(nil, SE_LOAD_DRIVER_NAME, tp.Privileges[0].Luid) then
      begin
        tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
        tp.PrivilegeCount := 1;
        if not AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp),
          prev, returnlength) then
          ShowMessage(rs_failure_setting_the_load_driver_privilege);
      end;

      if GetSystemType >= 7 then
      begin
        ZeroMemory(@tp, sizeof(tp));
        if lookupPrivilegeValue(nil, 'SeCreateGlobalPrivilege',
          tp.Privileges[0].Luid) then
        begin
          tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
          tp.PrivilegeCount := 1;
          if not AdjustTokenPrivileges(tokenhandle, False, tp,
            sizeof(tp), prev, returnlength) then
            ShowMessage(rs_failure_setting_the_create_global_privilege);
        end;

        {$ifdef cpu64}
        ZeroMemory(@tp, sizeof(tp));
        ZeroMemory(@prev, sizeof(prev));

        if lookupPrivilegeValue(nil, SE_LOCK_MEMORY_NAME, tp.Privileges[0].Luid) then
        begin
          tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
          tp.PrivilegeCount := 1;
          AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);

        end;

        {$endif}
      end;

      ZeroMemory(@tp, sizeof(tp));
      ZeroMemory(@prev, sizeof(prev));
      if lookupPrivilegeValue(nil, 'SeIncreaseWorkingSetPrivilege',
        tp.Privileges[0].Luid) then
      begin
        tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
        tp.PrivilegeCount := 1;
        AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
      end;

    end;

    ZeroMemory(@tp, sizeof(tp));
    ZeroMemory(@prev, sizeof(prev));
    if lookupPrivilegeValue(nil, 'SeSecurityPrivilege', tp.Privileges[0].Luid) then
    begin
      tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
      tp.PrivilegeCount := 1;
      AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
    end;

    ZeroMemory(@tp, sizeof(tp));
    ZeroMemory(@prev, sizeof(prev));
    if lookupPrivilegeValue(nil, 'SeTakeOwnershipPrivilege', tp.Privileges[0].Luid) then
    begin
      tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
      tp.PrivilegeCount := 1;
      AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
    end;

    ZeroMemory(@tp, sizeof(tp));
    ZeroMemory(@prev, sizeof(prev));
    if lookupPrivilegeValue(nil, 'SeManageVolumePrivilege', tp.Privileges[0].Luid) then
    begin
      tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
      tp.PrivilegeCount := 1;
      AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
    end;

    ZeroMemory(@tp, sizeof(tp));
    ZeroMemory(@prev, sizeof(prev));
    if lookupPrivilegeValue(nil, 'SeBackupPrivilege', tp.Privileges[0].Luid) then
    begin
      tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
      tp.PrivilegeCount := 1;
      AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
    end;

    ZeroMemory(@tp, sizeof(tp));
    ZeroMemory(@prev, sizeof(prev));
    if lookupPrivilegeValue(nil, 'SeCreatePagefilePrivilege', tp.Privileges[0].Luid) then
    begin
      tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
      tp.PrivilegeCount := 1;
      AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
    end;

    ZeroMemory(@tp, sizeof(tp));
    ZeroMemory(@prev, sizeof(prev));
    if lookupPrivilegeValue(nil, 'SeShutdownPrivilege', tp.Privileges[0].Luid) then
    begin
      tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
      tp.PrivilegeCount := 1;
      AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
    end;

    ZeroMemory(@tp, sizeof(tp));
    ZeroMemory(@prev, sizeof(prev));
    if lookupPrivilegeValue(nil, 'SeRestorePrivilege', tp.Privileges[0].Luid) then
    begin
      tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
      tp.PrivilegeCount := 1;
      AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp), prev, returnlength);
    end;

    if GetProcessWorkingSetSize(ownprocesshandle, minworkingsize, maxworkingsize) then
      SetProcessWorkingSetSize(ownprocesshandle, 16 * 1024 * 1024, 64 * 1024 * 1024);

  end;

  {$endif}

  tempbitmap := TBitmap.Create;

  scanvalue.Text := '';

  mi_reset_range.click;

  isbit := False;
  {$if defined(CPU386) or defined(CPUX86_64)}
  old8087CW := Get8087CW;
  Set8087CW($133f);
  SetSSECSR($1f80);
  {$endif}

  debugproc := False;

  originalwidth := screen.Width;
  originalheight := screen.Height;

  Memimage := TMemorystream.Create;

  oldwidth := screen.Width;
  oldheight := screen.Height;

  ProcessHandler.ProcessHandle := 0;

  newaddress := 0;

  VarType.ItemIndex := 3;
  oldvartype := 3;

  update_scan_type;
  ScanType.ItemIndex := 0;

  btn_new_scan.Caption := str_first_scan;
  hookedin := False;

  different_width := logo_panel.left - (clientwidth - logo_panel.Width);
  btn_add_address_manually.Left := clientwidth - btn_add_address_manually.Width;
  comment_button.left := clientwidth - comment_button.Width;
  logo_panel.left := clientwidth - logo_panel.Width;
  ProgressBar.Width := ProgressBar.Width - different_width;
  undo_scan.left := undo_scan.left - different_width;

  autoattachlist := TStringList.Create;
  autoattachlist.CaseSensitive := False;
  autoattachlist.Delimiter := ';';

  extraautoattachlist := TStringList.Create;
  extraautoattachlist.CaseSensitive := False;
  extraautoattachlist.Delimiter := ';';
  extraautoattachlist.Duplicates := dupIgnore;

  randomize;

{$ifdef ceasinjectabledll}
  sb_open_process.Enabled := False;
  processid := getcurrentprocessid;
  processhandle := getcurrentprocess;
  enable_gui;
  processlabel.Caption := Inttohex(processid, 8) + ' : ' + rs_current_process;
{$endif}

  oldhandle := mainform.handle;

  addresslist := TAddresslist.Create(self);
  addresslist.Width := 500;
  addresslist.Height := 150;
  addresslist.top := 50;
  addresslist.parent := panel1;
  addresslist.PopupMenu := popupmenu2;
  addresslist.on_drop_by_listview := @addresslist_drop_by_listview;
  addresslist.on_auto_assembler_edit := @address_list_auto_assembler_edit;
  addresslist.Align := alClient;
  addresslist.AutoSize := true;
  addresslist.set_color_theme(clBlack, clWhite);

  symhandler.load_common_module_list;

  setlength(x, 7);
  if load_form_position(self, x) then
  begin
    autosize := false;
    addresslist.headers.Sections[0].Width := x[0];
    addresslist.headers.Sections[1].Width := x[1];
    addresslist.headers.Sections[2].Width := x[2];
    addresslist.headers.Sections[3].Width := x[3];
    addresslist.headers.Sections[4].Width := x[4];
    panel5.Height := x[5];
    foundlist3.columns[0].Width := x[6];
  end;

  mainform := self;

  pluginhandler := t_plugin_handler.Create;

  load_custom_types_from_registry;

  {$ifdef windows}
  x_input_messages(true);
  {$endif}

  luaclass_new_class(lua_vm, self);
  lua_setglobal(lua_vm, 'MainForm');

  luaclass_new_class(lua_vm, addresslist);
  lua_setglobal(lua_vm, 'AddressList');

  mi_enable_lcl_debug.checked := createlog;
  allocs_add_to_unexpected_exception_list := cereg.readBool('Add Allocated Memory As Watched');
  case cereg.readInteger('Unexpected Breakpoint Behaviour', 0) of
    0: unexpected_exception_action := uea_ignore;
    1: unexpected_exception_action := uea_break;
    2: unexpected_exception_action := uea_break_if_in_region;
  end;

  RecentFiles := tstringlist.Create;
  cereg.readStrings('Recent Files', RecentFiles);

  cb_speedhack.caption := rs_enable_speed_hack;

  {$ifdef darwin}
  cbDirty := TCheckBox.create(self);
  cbDirty.parent := panel2;
  cbDirty.AllowGrayed := true;

  cbDirty.AnchorSideTop.Control := cb_copy_on_write;
  cbDirty.AnchorSideTop.Side := asrTop;

  cbDirty.AnchorSideLeft.Control := cb_executable;
  cbDirty.AnchorSideLeft.Side := asrLeft;
  cbDirty.Caption := rsModified;
  cbDirty.State := cbGrayed;

  mi3d.Visible := false;

  cut1.ShortCut := TextToShortCut('Meta+X');
  copy1.ShortCut := TextToShortCut('Meta+C');
  paste1.ShortCut := TextToShortCut('Meta+V');
  menuitem1.ShortCut := TextToShortCut('Meta+A');

  mi_tutorial.Visible := false;
  menuitem15.Visible := false;

  if MacIsArm64 then
    MenuItem16.visible := true;

  cb_present_memory_only.Visible := false;
  sb_clear_active_memory.visible := false;

  {$endif}
end;

procedure TMainForm.changed_handle(Sender: TObject);
begin

  hotkey_target_window_handle_changed(oldhandle, mainform.handle);
  oldhandle := mainform.handle;
end;

procedure TMainForm.address_key_press(Sender: TObject; var Key: char);
begin
  hexadecimal(key);
end;

procedure TMainForm.found_list_dbl_click(Sender: TObject);
var i: integer;
begin
  if foundList3.SelCount > 0 then
  begin
    if FoundList3.itemindex <> -1 then
      add_to_record(FoundList3.ItemIndex)
    else
    begin
      if foundlist3.selected <> nil then
        add_to_record(FoundList3.selected.index)
      else
      begin
        if foundList3.Items.Count<100 then
        begin
          for i := 0 to foundList3.items.count-1 do
            if foundlist3.Items[i].Selected then
              add_to_record(i);
        end
        else
          if foundList3.Items.Count>0 then
            add_to_record(0);
      end;
    end;

  end;
end;

procedure TMainForm.browsethismemoryarrea1_click(Sender: TObject);
var
  b: dword;
  s: string;
begin
  if (foundlist3.ItemIndex <> -1) then
  begin
    memory_browser.memoryaddress := foundlist.GetAddress(foundlist3.ItemIndex, b, s);
    memory_browser.Show;
  end;
end;

procedure TMainForm.t_lua_gc_active_timer(Sender: TObject);
begin
  if (lua_gc(lua_vm, LUA_GCCOUNT, 0)<luagc_min_size) then exit;

  lua_gc(lua_vm, LUA_GCCOLLECT, 0);
  lua_gc(lua_vm, LUA_GCCOLLECT, 0);
end;

procedure TMainForm.t_lua_gc_passive_timer(Sender: TObject);
begin
  lua_gc(lua_vm, LUA_GCSTEP, 500);
end;

procedure TMainForm.update_timer_timer(Sender: TObject);
begin
  try
    if addresslist <> nil then
      addresslist.Refresh;

    Inc(reinterpretcheck);
    if reinterpretcheck mod 15 = 0 then
      reinterpret_addresses;
  except
    on e: exception do
    begin
      UpdateTimer.Enabled := false;

      MessageDlg('UpdateTimer Error:'+e.message, mtError, [mbok], 0);
    end;
  end;
end;

procedure TMainForm.freeze_timer_timer(Sender: TObject);
var i: integer;
begin
  try
    if addresslist <> nil then
      addresslist.apply_freeze;
  except
    on e:exception do
    begin
      OutputDebugString('FreezeTimerTimer:'+e.message);
    end;
  end;
end;

var
  differentsizesanswer: boolean;
  terminatewith0answer: boolean;
  askfordifferentsizesonce: boolean;
  asked: boolean;

procedure TMainForm.browsethismemoryregion1_click(Sender: TObject);
begin
  if addresslist.selected_record <> nil then
  begin
    memory_browser.hexview.address := addresslist.selected_record.get_real_address;
    memory_browser.Show;
  end;
end;

procedure TMainForm.deletethisrecord1_click(Sender: TObject);
begin
  addresslist.DeleteSelected;
end;

procedure TMainForm.scanvalueold_key_press(Sender: TObject; var Key: char);
begin
  checkpaste;

  if key = chr(13) then
  begin
    if btn_next_scan.Enabled then
      btn_next_scan.Click
    else
      btn_new_scan.Click;

    key := #0;
    exit;
  end;
end;

procedure TMainForm.calculatenewvaluepart21_click(Sender: TObject);
var
  _newaddress: ptrUint;
  calculate: int64;
  i, j, err: integer;
  selectedi: integer;

  firstispointer: boolean;
  re: string;
  ok: boolean;

  res: integer;

  sel: t_memory_record;
  tempaddress: ptrUint;

  updatelist: Tlist;
  tn: TTreenode;
  minlevel: integer;

begin
  if (addresslist.Count = 0) or (addresslist.SelCount = 0) then
    exit;

  res := -1;

  i := 0;
  selectedi := addresslist.SelCount;

  firstispointer := False;

  sel := addresslist.selected_record;
  if sel = nil then
    sel := addresslist[0];

  if sel.is_pointer then
    if messagedlg(str_selected_address_is_a_pointer, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      exit
    else
      firstispointer := True;

  if selectedi > 1 then
  begin
    for i := 0 to addresslist.Count - 1 do
      if (addresslist[i] <> sel) and (addresslist[i].isselected) and
        (addresslist[i].is_pointer) then
      begin
        if firstispointer then
          re := str_more_pointers
        else
          re := str_more_pointers2;

        break;
      end;
  end
  else
  begin
    for i := 0 to addresslist.Count - 1 do
      if (addresslist[i] <> sel) and (addresslist[i].is_pointer) then
      begin
        if firstispointer then
          re := str_more_pointers
        else
          re := str_more_pointers2;

        break;
      end;
  end;

  _newaddress := sel.get_real_address;
  if (foundlist3.SelCount > 0) then
    _newaddress := foundlist.GetAddress(foundlist3.ItemIndex);

  change_offset := t_change_offset.Create(self);

  change_offset.from_address := sel.get_base_address;

  change_offset.to_address := _newaddress;
  if change_offset.showmodal = mrCancel then
    exit;

  if change_offset.error > 0 then
    raise Exception.Create(str_not_a_valid_value);
  calculate := change_offset.offset;

  updatelist := TList.create;
  if (addresslist.SelCount = 1) then
  begin
    tn := addresslist.selected_record.treenode.parent;
    if tn = nil then
    begin
      for i := 0 to addresslist.count-1 do
        updatelist.Add(addresslist[i]);
    end
    else
    begin

      tn := tn.Items[0];
      minlevel := tn.level;

      while (tn <> nil) and (tn.level >= minlevel) do
      begin
        updatelist.add(tn.data);
        tn := tn.GetNext;
      end;

    end;
  end
  else
  begin
    for i := 0 to addresslist.count-1 do
      if addresslist[i].isSelected then
        updatelist.add(addresslist[i]);
  end;

  for i := 0 to updatelist.count-1 do
  begin
    if not t_memory_record(updatelist[i]).is_offset then
    begin
      tempaddress := t_memory_record(updatelist[i]).get_base_address;
      Inc(tempaddress, calculate);
      t_memory_record(updatelist[i]).interpretableaddress := symhandler.get_name_from_address(tempaddress, True, True, False);
    end;
  end;

  freeandnil(updatelist);
  addresslist.reinterpret_addresses;
end;

procedure TMainForm.btn_add_address_manually_click(Sender: TObject);
var mr: t_memory_record;
begin
  mr := addresslist.add_address_manually(lastAdded.Address, lastAdded.vartype, lastAdded.custom_type_name);
  if mr <> nil then
  begin
    lastAdded.Address := mr.interpretableaddress;
    lastAdded.vartype := mr.VarType;
    lastAdded.custom_type_name := mr.custom_type_name;
  end;
end;

procedure TMainForm.scan_type_change(Sender: TObject);
begin
  update_scan_type;
end;

procedure TMainForm.value1_click(Sender: TObject);
begin
  addresslist.do_value_change;
end;

function TMainForm.convertvalue(ovartype, nvartype: integer; oldvalue: string;
  washexadecimal, is_hexadecimal: boolean): string;
var
  s: string;
  oldvaluei: qword;
  oldvaluef: double absolute oldvaluei;
  oldvalueba: pbyte;

  newvaluei: qword;
  newvaluef: double absolute newvaluei;
  newvalueba: pbyte;

  i: integer;

  ba: TBytes;

  wasfloat: boolean;
  wasaob: boolean;

  hasbytes: boolean;
  puretext: boolean;
begin
  if ovartype = nvartype then
  begin
    Result := oldvalue;
    exit;
  end;

  Result := '';
  oldvalueba := @oldvaluei;
  newvalueba := @newvaluei;

  try
    puretext := False;
    wasfloat := False;
    wasaob := False;
    oldvaluei := 0;

    try
      case ovartype of
        0:
        begin
          if rb_dec.Checked then
            oldvaluei := str_to_q_word_ex(scanvalue.Text)
          else
          begin
            s := trim(oldvalue);
            for i := 1 to length(s) do
              if not (s[i] in ['0', '1']) then
                s[i] := '0';

            oldvaluei := parsers.bin_to_int(s);
          end;
        end;

        1..4:
        begin
          if washexadecimal then
          begin
            oldvaluei := str_to_q_word_ex('$' + oldvalue);
          end
          else
            oldvaluei := str_to_q_word_ex(oldvalue);
        end;

        5, 6, 9:
        begin
          try
            oldvaluei := StrToInt(oldvalue);
          except
            oldvaluef := strtofloat(oldvalue);
            wasfloat := True;
          end;
        end;

        7:
        begin
          try
            oldvaluei := str_to_q_word_ex(oldvalue);
          except
            oldvaluef := StrToFloat(oldvalue);
            wasfloat := True;
          end;

        end;

        8:
        begin
          setlength(ba, 0);
          convert_string_to_bytes(oldvalue, washexadecimal, ba);

          oldvaluei := 0;
          for i := 0 to min(7, length(ba) - 1) do
          begin
            if ba[i] < 0 then
              ba[i] := 0;

            oldvalueba[i] := ba[i];
          end;

          wasaob := True;
        end;

        else
        begin
          if ovartype >= 11 then
          begin
            if washexadecimal then
            begin
              oldvaluei := str_to_q_word_ex('$' + oldvalue);
            end
            else
              oldvaluei := str_to_q_word_ex(oldvalue);
          end;
        end;
      end;
    except
      if nvartype = 8 then
        puretext := True
      else
      begin
        Result := '';
        exit;
      end;
    end;

    case nvartype of
      0:
      begin
        if wasfloat then
          oldvaluei := trunc(oldvaluef);

        if rb_dec.Checked then
          Result := IntToStr(oldvaluei)
        else
          Result := parsers.IntToBin(oldvaluei);

      end;

      1..4:
      begin
        if wasfloat then
          oldvaluei := trunc(oldvaluef);

        if is_hexadecimal then
          Result := inttohex(oldvaluei, 1)
        else
          Result := IntToStr(oldvaluei);
      end;

      5..6, 9:
      begin
        if wasfloat then
          Result := oldvalue
        else
        begin
          if wasaob then
          begin
            try
              Result := floattostr(oldvaluef);
            except

            end;
          end
          else
            Result := IntToStr(oldvaluei);
        end;
      end;

      7:
      begin
        if wasaob then
        begin
          s := '';
          for i := 0 to length(ba) - 1 do
          begin
            if ba[i] < 0 then
              ba[i] := 0;

            if ba[i] >= 32 then
              s := s + chr(ba[i])
            else
              s := s + '.';

            Result := s;
          end;
        end
        else
          Result := oldvalue;
      end;

      8:
      begin
        s := '';

        if (puretext) then
        begin
          for i := 1 to length(oldvalue) do
          begin
            if is_hexadecimal then
              s := s + inttohex(pbyte(@oldvalue[i])^, 2) + ' '
            else
              s := s + IntToStr(pbyte(@oldvalue[i])^) + ' ';
          end;
        end
        else
        begin

          hasbytes := False;
          for i := 7 downto 0 do
          begin
            if hasbytes or (oldvalueba[i] <> 0) then
            begin
              hasBytes := True;
              if is_hexadecimal then
                s := inttohex(oldvalueba[i], 2) + ' ' + s
              else
                s := IntToStr(oldvalueba[i]) + ' ' + s;
            end;
          end;

          trim(s);
        end;

        Result := s;
      end;

      else
      begin
        if nvartype >= 11 then
        begin
          if wasfloat then
            oldvaluei := trunc(oldvaluef);

          if is_hexadecimal then
            Result := inttohex(oldvaluei, 1)
          else
            Result := IntToStr(oldvaluei);
        end;
      end;

    end;

  except
  end;

end;

procedure TMainForm.create_group_config_button;
begin
  if groupconfigbutton = nil then
  begin
    groupconfigbutton := Tbutton.create(self);
    groupconfigbutton.Name := 'groupconfigbutton';
    groupconfigbutton.caption := rs_mu_generate_groupscan_command;
    groupconfigbutton.parent := scantype.Parent;
    groupconfigbutton.Left := scantype.left;
    groupconfigbutton.top := scantype.top;
    groupconfigbutton.width := scantype.width;
    groupconfigbutton.height := scantype.height;

    groupconfigbutton.AnchorSideTop.Side := asrBottom;
    groupconfigbutton.AnchorSideTop.Control := scanvalue;
    groupconfigbutton.BorderSpacing.Top := scantype.top-(scanvalue.Top+scanvalue.Height);

    groupconfigbutton.AnchorSideLeft.Control := VarType;
    groupconfigbutton.AnchorSideLeft.Side := asrLeft;
    groupconfigbutton.AnchorSideRight.Control := VarType;
    groupconfigbutton.AnchorSideRight.Side := asrRight;

    groupconfigbutton.Anchors := [akTop, akLeft, akRight];

    vartype.AnchorSideTop.Control := groupconfigbutton;
    panel9.AnchorSideTop.Control := groupconfigbutton;

    groupconfigbutton.OnClick := @do_groupconfig_button_click;

    foundlist3.BringToFront;
  end;
end;

procedure TMainForm.destroy_group_config_button;
begin
  if groupconfigbutton <> nil then
  begin
    vartype.AnchorSideTop.Control := ScanType;
    panel9.AnchorSideTop.Control := ScanType;
    freeandnil(groupconfigbutton);
  end;
end;

procedure TMainForm.var_type_change(Sender: TObject);
var
  a: int64;
  pa: ^int64;
  pb: ^dword;
  b: double;
  d: single;
  i: integer;
  hexvis: boolean;
  decbitvis: boolean;
  hextext: string;
  casevis: boolean;

  oldscantype: integer;
  temp: string;

  new_vartype: integer;
  unicodevis: boolean;
  tc: tbitmap;

  alignsize: integer;

  _oldvartype, _newvartype: integer;

  washex: boolean;
  oldvalue: string;

  ct: t_custom_type;
begin
  oldscantype := scantype.ItemIndex;
  new_vartype := vartype.ItemIndex;

  _oldvartype := oldvartype;
  _newvartype := new_vartype;
  washex := cb_hexadecimal.Checked;
  oldvalue := scanvalue.Text;

  dontconvert := True;

  hexvis := True;
  unicodevis := False;

  hextext := rs_hex;
  casevis := False;

  decbitvis := False;
  ct := t_custom_type(vartype.Items.Objects[vartype.ItemIndex]);

  if rb_fsm_aligned.Checked and (not alignsizechangedbyuser) then
  begin
    if ct <> nil then
    begin
      if rb_fsm_aligned.Checked then
        edt_alignment.Text := inttohex(ct.prefered_alignment, 1);
    end
    else
    begin
      try
        case new_vartype of
          VARTYPE_INDEX_BINARY, VARTYPE_INDEX_BYTE, VARTYPE_INDEX_TEXT, VARTYPE_INDEX_AOB, VARTYPE_INDEX_ALL: alignsize := 1;
          VARTYPE_INDEX_WORD: alignsize := 2;
          else
            alignsize := 4;
        end;

        if rb_fsm_aligned.Checked then
          edt_alignment.Text := inttohex(alignsize, 1);
      except
      end;
    end;

  end;

  oldvartype := vartype.ItemIndex;

  if not (oldscantype in [smallerthan, bigger_than, value_between,
    exact_value, Advanced_Scan]) then
    scantype.ItemIndex := 0;

  if (new_vartype in [VARTYPE_INDEX_BYTE, VARTYPE_INDEX_WORD, VARTYPE_INDEX_DWORD, VARTYPE_INDEX_QWORD, VARTYPE_INDEX_ALL]) or (new_vartype >= VARTYPE_INDEX_CUSTOMBASE) then
  begin
    if (ct <> nil) and (ct.script_uses_string) then
    begin
      scantype.ItemIndex := 0;
      casevis := True;
      if _oldvartype <> VARTYPE_INDEX_TEXT then
        cb_case_sensitive.Checked := True;

      cb_case_sensitive.ShowHint := False;
      cb_hexadecimal.Enabled := btn_new_scan.Enabled;
      hexvis := False;
    end
    else
    begin
      casevis := False;
      hexvis := True;
      scanvalue.MaxLength := 0;
      cb_hexadecimal.Enabled := btn_new_scan.Enabled;
    end;
  end
  else

    case new_vartype of
      VARTYPE_INDEX_BINARY:
      begin
        rb_dec.Checked := True;
        cb_hexadecimal.Checked := False;
        cb_hexadecimal.Visible := False;
        decbitvis := True;
        Scantype.ItemIndex := 0;
      end;

      VARTYPE_INDEX_SINGLE:
      begin
        casevis := False;

        cb_hexadecimal.Checked := False;
        cb_hexadecimal.Enabled := False;
        scanvalue.MaxLength := 0;
      end;

      VARTYPE_INDEX_DOUBLE:
      begin
        hexvis := False;
        temp := scanvalue.Text;

        cb_hexadecimal.Checked := False;
        cb_hexadecimal.Enabled := False;
        scanvalue.MaxLength := 0;
      end;

      VARTYPE_INDEX_TEXT:
      begin
        scantype.ItemIndex := 0;
        casevis := True;
        if _oldvartype <> VARTYPE_INDEX_TEXT then
          cb_case_sensitive.Checked := True;

        cb_case_sensitive.ShowHint := False;
        unicodevis := True;

        cb_hexadecimal.Enabled := btn_new_scan.Enabled;
        hexvis := False;
      end;

      VARTYPE_INDEX_AOB:
      begin
        scantype.ItemIndex := 0;
        scanvalue.MaxLength := 0;
        cb_hexadecimal.Enabled := btn_new_scan.Enabled;
        cb_hexadecimal.Checked := True;

      end;

    end;

  cb_hexadecimal.Caption := hextext;

  scantype.visible := new_vartype <> 10;
  lbl_scan_type.visible := new_vartype <> 10;

  if new_vartype = 10 then
  begin
    create_group_config_button;
  end
  else
  begin
    destroy_group_config_button;
  end;

  cb_hexadecimal.Visible := hexvis;
  rb_dec.Visible := decbitvis;
  rb_bit.Visible := decbitvis;

  pnl_scan_value_options.visible := (cb_hexadecimal.Visible or rb_dec.visible or rb_bit.Visible);

  cb_unicode.Visible := unicodevis;
  cbCodePage.visible := unicodevis;

  cb_case_sensitive.Visible := casevis;

  cb_fast_scan.Enabled := btn_new_scan.Enabled and (not btn_next_scan.Enabled);

  update_scan_type;
  dontconvert := False;

  oldvartype := vartype.ItemIndex;

  for i := 0 to panel5.ControlCount - 1 do
  begin
    panel5.Controls[i].Refresh;
    panel5.Controls[i].Repaint;
    panel5.Controls[i].Invalidate;
  end;

  if decbitvis then
    cb_hexadecimal.Visible := False;

  scanvalue.Text := convertvalue(_oldvartype, _newvartype, oldvalue,
    washex, cb_hexadecimal.Checked);

  panel5.OnResize(panel5);

  if ScanType.itemindex = -1 then
    ScanType.itemindex := 0;

  if pnl_scan_value_options.visible then
  begin
    if foundlist3.width>pnl_scan_value_options.left then
      foundlist3.width := foundlist3.width-(foundlist3.width-pnl_scan_value_options.left)-2;
  end;

end;

procedure TMainForm.var_type_drop_down(Sender: TObject);
begin
  vartype.DropDownCount := vartype.items.Count;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  CanClose := mustclose or check_if_saved;
end;

procedure TMainForm.SpeedButton2Click(Sender: TObject);
begin
  if messagedlg(strdeleteall, mtConfirmation, [mbNo, mbYes], 0) = mrYes then
    addresslist.Clear;
end;

procedure TMainForm.addresslist_drop_by_listview(Sender: TObject;
  node: TTreenode; attachmode: TNodeAttachMode);
var
  i: integer;
begin

  for i := 0 to foundlist3.Items.Count - 1 do
    if foundlist3.Items[i].Selected then
    begin
      try
        add_to_record(i, node, attachmode);
      except
      end;
    end;

  if node <> nil then node.Expand(false);
end;

procedure TMainForm.speed_button3_click(Sender: TObject);
begin
  addresslist_drop_by_listview(addresslist, nil, naAdd);
end;

procedure TMainForm.selectallitems1_click(Sender: TObject);
var
  i: integer;
begin
  foundlist3.BeginUpdate;
  try

    for i := 0 to foundlist3.Items.Count - 1 do
    begin
      foundlist3.Items[i].Selected := True;
    end;
  finally
    foundlist3.EndUpdate;
  end;

end;

procedure TMainForm.freezealladdresses2_click(Sender: TObject);
begin
  if addresslist.selected_record <> nil then
  begin
    if addresslist.selected_record.active then
      addresslist.deactivate_selected
    else
      addresslist.activate_selected;
  end;
end;

procedure TMainForm.popup_menu2_popup(Sender: TObject);

var
  i: integer;

  selectionCount: integer;
  selected_record: t_memory_record;

begin
  set_hotkey1.Caption := rs_set_change_hotkeys;

  selected_record := addresslist.selected_record;
  selectionCount := 0;
  for i := 0 to addresslist.Count - 1 do
    if addresslist.mem_rec_items[i].isSelected then
      Inc(selectioncount);

  mi_zero_terminate.Visible := (selected_record <> nil) and (selected_record.VarType = vtString);
  mi_zero_terminate.Checked := (mi_zero_terminate.Visible) and
    (selected_record.Extra.stringData.zero_terminate);

  DeleteThisRecord1.Visible := (addresslist.selected_record <> nil);
  Change1.Visible := (addresslist.selected_record <> nil) and
    (not (addresslist.selected_record.vartype = vt_auto_assembler));
  address1.visible := (addresslist.selected_record <> nil) and (not addresslist.selected_record.is_group_header or addresslist.selected_record.is_address_group_header);
  Type1.visible := (addresslist.selected_record <> nil) and (not addresslist.selected_record.is_group_header);
  Value1.visible := (addresslist.selected_record <> nil);
  Smarteditaddresses1.visible := (addresslist.selected_record <> nil) and (not addresslist.selected_record.is_group_header or addresslist.selected_record.is_address_group_header);

  BrowseThisMemoryRegion1.Visible := (addresslist.selected_record <> nil) and (not addresslist.selected_record.is_group_header or addresslist.selected_record.is_address_group_header) and (not (addresslist.selected_record.vartype = vt_auto_assembler));
  mi_disassemble.Visible := Browsethismemoryregion1.Visible;

  ShowAsHexadecimal1.Visible :=
    (addresslist.selected_record <> nil) and (addresslist.selected_record.VarType in
    [vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double, vt_custom, vt_byte_array]) and
    (not addresslist.selected_record.is_group_header);

  mi_show_as_signed.visible := (addresslist.selected_record <> nil) and (not addresslist.selected_record.show_as_hex) and (addresslist.selected_record.VarType <> vt_auto_assembler) and (not addresslist.selected_record.is_group_header);
  mi_show_as_signed.Checked := (addresslist.selected_record <> nil) and (addresslist.selected_record.show_as_signed);

  if (addresslist.selected_record <> nil) and (addresslist.selected_record.VarType =
    vt_binary) then
  begin
    if addresslist.selected_record.Extra.bit_data.showasbinary then
      mi_show_as_binary.Caption := rs_show_as_decimal
    else
      mi_show_as_binary.Caption := rs_show_as_binary;

    mi_show_as_binary.Visible := True;
  end
  else
    mi_show_as_binary.Visible := False;

  if (addresslist.selected_record <> nil) then
  begin
    if not addresslist.selected_record.show_as_hex then
      ShowAsHexadecimal1.Caption := rs_show_as_hexadecimal
    else
      ShowAsHexadecimal1.Caption := rs_show_as_decimal;
  end;

  set_hotkey1.Visible := (addresslist.selected_record <> nil);
  if set_hotkey1.visible and addresslist.selected_record.has_hotkeys then
    set_hotkey1.caption := rs_set_change_hotkeys
  else
    set_hotkey1.caption := rs_set_hotkeys;

  Freezealladdresses2.Visible := (addresslist.selected_record <> nil);

  Changescript1.Visible := (addresslist.selected_record <> nil) and
    (addresslist.selected_record.VarType = vt_auto_assembler);

  mi_async_script.visible := Changescript1.Visible;
  if mi_async_script.visible then
    mi_async_script.Checked := addresslist.selected_record.Async;

  n5.Visible := (addresslist.selected_record <> nil);

  Pointerscanforthisaddress1.Visible := BrowseThisMemoryRegion1.Visible;

  mi_generate_pointermap.Visible := processid <> 0;

  Findoutwhataccessesthisaddress1.Visible := BrowseThisMemoryRegion1.Visible;
  Setbreakpoint1.Visible := BrowseThisMemoryRegion1.Visible;

  sep1.Visible := BrowseThisMemoryRegion1.Visible;
  Calculatenewvaluepart21.Visible := (addresslist.Count > 0);
  Forcerechecksymbols1.Visible := addresslist.Count > 0;

  if (addresslist.selected_record <> nil) and
    (addresslist.selected_record.vartype = vt_auto_assembler) then
    Calculatenewvaluepart21.Visible := False;

  n4.Visible := (addresslist.Count > 0) or (mi_generate_pointermap.visible);

  n1.Visible := True;
  CreateGroup.Visible := True;

  if (selected_record <> nil) and selected_record.treenode.HasChildren then
  begin
    mi_groupconfig.Visible := True;
    mi_hide_children.Checked := mo_hide_children in selected_record.options;
    mi_bind_activation.Checked := mo_activate_children_as_well in selected_record.options;
    mi_bind_deactivation.checked := mo_deactivate_children_as_well in selected_record.options;
    mi_recursive_set_value.Checked := mo_recursive_set_value in selected_record.options;
    mi_allow_collapse.checked := mo_allow_manual_collapse_and_expand in selected_record.options;
    mi_manual_expand_collapse.checked := mo_manual_expand_collapse in selected_record.options;
    mi_always_hide_children.checked := mo_always_hide_children in selected_record.options;
  end
  else
    mi_groupconfig.Visible := False;

  mi_change_color.Visible := addresslist.selcount > 0;

  mi_undo_value.Visible := (addresslist.selected_record <> nil) and
    (addresslist.selected_record.canUndo);

  mi_set_dropdown_options.visible := addresslist.selcount > 0;

  mi_deengvm_find_what_writes_or_accesses.visible := {$ifdef windows}Findoutwhataccessesthisaddress1.Visible and isDEENGVMCapable{$else}false{$endif};
  sep2.Visible := mi_deengvm_find_what_writes_or_accesses.Visible;

  mi_deengvm_find_what_writes_or_accesses.enabled := {$ifdef windows}dbk_loaded or isRunningDEENGVM{$else}false{$endif};

  if (selected_record <> nil) and (selected_record.VarType = vt_auto_assembler) then
  begin
    mi_auto_assemble_error_message.visible := selected_record.last_aa_execution_failed;
    if selected_record.last_aa_execution_failed then
      mi_auto_assemble_error_message.Caption := '<<'+selected_record.last_aa_execution_failed_reason+'>>';
  end
  else
  begin
    mi_auto_assemble_error_message.visible := false;
    mi_auto_assemble_error_message.Caption := '';
  end;
end;

procedure TMainForm.foundlistpopup_popup(Sender: TObject);
var bytesize: integer;
  i, last: integer;
  mi: TMenuItem;
begin

  Browsethismemoryregioninthedisassembler1.Enabled := Foundlist3.SelCount >= 1;

  if foundlist3.Items.Count = 0 then
  begin
    Removeselectedaddresses1.Enabled := False;
    Browsethismemoryarrea1.Enabled := False;
    Selectallitems1.Enabled := False;
  end
  else
  begin
    Removeselectedaddresses1.Enabled := True;
    Browsethismemoryarrea1.Enabled := True;

    Selectallitems1.Enabled := foundlist3.Items.Count < 5000;
  end;

  if Foundlist3.SelCount > 1 then
    Removeselectedaddresses1.Caption := rs_remove_selected_addresses
  else
    Removeselectedaddresses1.Caption := rs_remove_selected_address;

  if Foundlist3.selcount = 0 then
  begin
    Removeselectedaddresses1.Enabled := False;
    Browsethismemoryarrea1.Enabled := False;
  end
  else
  begin
    Removeselectedaddresses1.Enabled := True;
    Browsethismemoryarrea1.Enabled := True;
  end;

  if Removeselectedaddresses1.enabled then
    Removeselectedaddresses1.enabled := not (get_var_type in [vt_binary, vt_byte_array, vt_all]);

  mi_change_value.enabled := Browsethismemoryarrea1.enabled;
  mi_change_value_back.enabled := Browsethismemoryarrea1.enabled and (previous_result_list.count>0);
  mi_add_address.enabled := Browsethismemoryarrea1.enabled;

  if memscan <> nil then
    bytesize := memscan.Getbinarysize div 8
  else
    bytesize := 1;

  MenuItem19.visible := (foundlist3.Items.Count>0) and (memscan <> nil);

  mi_display_default.visible := (foundlist3.Items.Count>0) and (memscan <> nil);

  mi_display_byte.visible := (foundlist3.Items.Count>0) and (memscan <> nil) and (bytesize >= 1);
  mi_display2_byte.visible := (foundlist3.Items.Count>0) and (memscan <> nil) and (bytesize >= 2);
  mi_display4_byte.visible := (foundlist3.Items.Count>0) and (memscan <> nil) and (bytesize >= 4);
  mi_display8_byte.visible := (foundlist3.Items.Count>0) and (memscan <> nil) and (bytesize >= 8);
  mi_display_float.visible := (foundlist3.Items.Count>0) and (memscan <> nil) and (bytesize >= 4);
  mi_display_double.visible := (foundlist3.Items.Count>0) and (memscan <> nil) and (bytesize >= 8);
  mi_display_hex.visible := (foundlist3.Items.Count>0) and (memscan <> nil) and (bytesize >= 1);

  if foundlist <> nil then
  begin
    if foundlist.is_hexadecimal then
      mi_display_hex.caption := rs_decimal
    else
      mi_display_hex.caption := rs_hexadecimal
  end;

  if (foundlist3.Items.Count>0) and (memscan <> nil) then
  begin
    last := foundlistpopup.Items.IndexOf(mi_display_double)+1;

    while foundlistpopup.Items.Count>last do
      foundlistpopup.Items.Delete(last);

    for i := 0 to custom_types.Count-1 do
    begin
      if t_custom_type(custom_types[i]).bytesize <= bytesize then
      begin
        mi := TMenuItem.Create(foundlistpopup);
        mi.Caption := t_custom_type(custom_types[i]).name;
        mi.RadioItem := mi_display_double.RadioItem;
        mi.AutoCheck := mi_display_double.AutoCheck;
        mi.GroupIndex := mi_display_double.GroupIndex;
        mi.OnClick := @mi_change_display_type_click;
        mi.tag := 1000+i;
        foundlistpopup.Items.Add(mi);

        if foundlist_display_override = mi.tag then
          mi.Checked := true;
      end;
    end;

    menuitem14.visible := (not memscan.last_scan_was_region_scan) and (memscan.VarType in [vt_all, vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double]);;
    mi_forgot_scan.visible := (not memscan.last_scan_was_region_scan) and (memscan.VarType in [vt_all, vt_byte, vt_word, vt_dword, vtQword, vt_single, vt_double]);;
  end
  else
  begin
    menuitem14.visible := false;
    mi_forgot_scan.visible := false;
  end;

  mi_fl_find_what_accesses.enabled := Browsethismemoryarrea1.enabled;
  mi_fl_find_what_writes.enabled := Browsethismemoryarrea1.enabled;

end;

procedure TMainForm.removeselectedaddresses1_click(Sender: TObject);
var
  e, i, j: integer;
  bit: byte;
  selected: array of integer;
begin
  if save_first_scan_thread <> nil then
  begin
    save_first_scan_thread.WaitFor;
    FreeAndNil(save_first_scan_thread);
  end;

  for i := 0 to previous_result_list.count-1 do
    t_saved_scan_handler(previous_result_list[i]).deinitialize;

  if foundlist3.selcount = 1 then
  begin
    foundlist.delete_address(foundlist3.ItemIndex);
  end
  else if foundlist3.selcount > 1 then
  begin
    if foundlist3.items.Count > 100000 then
      if messagedlg(rs_this_list_is_huge, mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        exit;

    screen.Cursor := crhourglass;

    foundlist3.Items.BeginUpdate;
    try
      j := 0;
      setlength(selected, foundlist3.selcount);
      for i := 0 to foundlist3.items.Count - 1 do
      begin
        if foundlist3.items[i].Selected then
        begin
          selected[j] := i;
          Inc(j);
        end;
      end;

      for i := length(selected) - 1 downto 0 do
        foundlist.delete_address(selected[i]);

    finally
      screen.Cursor := crDefault;
      foundlist3.Items.EndUpdate;
    end;
  end;

  foundcount := foundlist.Reinitialize;

  for i := 0 to previous_result_list.count-1 do
    t_saved_scan_handler(previous_result_list[i]).reinitialize;

end;

procedure TMainForm.FormClose(Sender: TObject; var c_action: TCloseAction);
var
  i: integer;
  reg: Tregistry;
  crashcounter: integer;

  h: thandle;

begin
  if sync_symbols and (processid <> 0) then
    sync_symbols_now;

  i := 0;
  while i<screen.CustomFormCount do
  begin
    if (screen.CustomForms[i] is tce_form) then
    begin
      screen.CustomForms[i].Free;
    end
    else
      inc(i);
  end;

  {$ifdef windows}
  if adwindow <> nil then
    FreeAndNil(adwindow);
  {$endif}

  if form_designer <> nil then
    form_designer.Close;

  if unrandomize <> nil then
    FreeAndNil(unrandomize);

  cb_speedhack.Checked := False;

  if flash_process_button <> nil then
  begin
    flash_process_button.Terminate;
    flash_process_button.WaitFor;
    FreeAndNil(flash_process_button);
  end;
  {$ifdef windows}
  try

    if pointer(@DebugActiveProcessStop) <> pointer(@debug_active_process_stop_prostitute) then
    begin
      crashcounter := 0;
      if advanced_options <> nil then
      begin
        if advanced_options.Pausebutton.Down then
        begin
          advanced_options.Pausebutton.Down := False;
          advanced_options.Pausebutton.Click;
        end;
      end;

      if debuggerthread <> nil then
      begin
        debuggerthread.Terminate;
        debuggerthread.WaitFor;
        debuggerthread.Free;
        debuggerthread := nil;
      end;
    end;
  except

  end;
  {$endif}

  if frm_process_watcher <> nil then
    freeandnil(frm_process_watcher);

  try
    if tempbitmap <> nil then
      freeandnil(tempbitmap);

    shutdown;

  except

  end;

  if advanced_options <> nil then
  begin
    if advanced_options.Pausebutton.Down then
    begin
      with advanced_options do
      begin
        pausebutton.down := not pausebutton.down;
        pausebutton.Click;
      end;
    end;
  end;

  if length(windowlist) > 0 then
  begin
    toggle_window;
    setforegroundwindow(lastforeground);
    setactivewindow(lastactive);
  end;

  if autoattachlist <> nil then
    FreeAndNil(autoattachlist);

  if speedhack <> nil then
    FreeAndNil(speedhack);

  if pluginhandler <> nil then
  begin
    pluginhandler.free;
    pluginhandler := nil;
  end;

  if form_settings.cb_save_memoryregion_scan_settings.checked then
  begin
    reg := tregistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\'+strDebloatEngine, true) then
      begin
        reg.WriteInteger('scan CopyOnWrite', integer(cb_copy_on_write.State));
        reg.WriteInteger('scan Executable', integer(cb_executable.State));
        reg.WriteInteger('scan Writable', integer(cb_writable.State));

        reg.WriteBool('scan PresentMemoryOnly', cb_present_memory_only.checked);
      end;
    except

    end;

    reg.free;
  end;
end;

procedure TMainForm.comment_button_click(Sender: TObject);
begin
  comments.Show;
end;

procedure TMainForm.copy_selected_records;
begin
  clipboard.astext := addresslist.get_table_xml_as_text(True);
end;

procedure TMainForm.paste(simple_copy_paste: boolean);

var
  s: string;
begin
  s := clipboard.AsText;
  addresslist.add_table_xml_as_text(s, simple_copy_paste);
end;

procedure TMainForm.copy1_click(Sender: TObject);
begin

  copy_selected_records;
end;

procedure TMainForm.cut1_click(Sender: TObject);
begin
  copy_selected_records;
  addresslist.DeleteSelected(False);
end;

procedure TMainForm.paste1_click(Sender: TObject);
begin
  Paste(form_settings.cbsimplecopypaste.Checked);
end;

procedure TMainForm.deengvm_find_what_writes_or_accesses(address: ptruint);
var
  res: word;
  id: integer;

  fcd: t_found_code_dialog;
  unlockaddress: qword;
  canuseept: boolean;

  PA: qword;
begin
  {$ifdef windows}
  if not isRunningDEENGVM then
    LoadDBK32;

  canuseept := has_ept_support;
  if (not isDEENGVMCapable) then
  begin
    messagedlg(rs_requires_deengvm_capable_cpu, mtError, [mbok], 0);
    exit;
  end;

  if not canuseept then
  begin
    messagedlg(rs_requires_ept, mtError, [mbok], 0);
    exit;
  end;

  if loaddeengvmifneeded(rs_requires_deengvmept) then
  begin

    if addresslist.selected_record <> nil then
    begin
      if addresslist.selected_record.is_pointer then
      begin
        with tform_pointer_or_pointee.Create(self) do
        begin
          btn_find_what_writes_pointer.Caption := rs_find_out_what_accesses_this_pointer;
          btn_find_what_writes_pointee.Caption := rs_find_what_accesses_the_address_pointed_at_by_this_pointer;

          res := showmodal;
          if res = mrNo then
            address := addresslist.selected_record.get_real_address
          else
          if res = mrYes then
            address := symhandler.get_address_from_name(
              addresslist.selected_record.interpretableaddress)
          else
            exit;
        end;
      end;

      if frm_deengvm_watch_config = nil then
        frm_deengvm_watch_config := tfrm_deengvm_watch_config.create(self);

      frm_deengvm_watch_config.address := address;

      if frm_deengvm_watch_config.showmodal = mrok then
      begin

        if frm_deengvm_watch_config.LockPage then
        begin
          LoadDBK32;
          unlockaddress := LockMemory(processid, address and QWORD($fffffffffffff000), 4096)
        end
        else
          unlockaddress := 0;

        case frm_deengvm_watch_config.watchtype of
          0: id := deengvm_watch_writes(frm_deengvm_watch_config.PhysicalAddress, addresslist.selected_record.bytesize, frm_deengvm_watch_config.Options, frm_deengvm_watch_config.MaxEntries);
          1: id := deengvm_watch_reads(frm_deengvm_watch_config.PhysicalAddress, addresslist.selected_record.bytesize, frm_deengvm_watch_config.Options, frm_deengvm_watch_config.MaxEntries);
          2: id := deengvm_watch_executes(frm_deengvm_watch_config.PhysicalAddress, addresslist.selected_record.bytesize, frm_deengvm_watch_config.Options, frm_deengvm_watch_config.MaxEntries);
          else
            id := -1;
        end;

        if (id <> -1) then
        begin

          fcd := t_found_code_dialog.Create(self);
          fcd.multipleRip := frm_deengvm_watch_config.cb_multiple_rip.Checked;
          fcd.debuggerinterfacewatchid := id;
          fcd.deengvmwatch_unlock := unlockaddress;
          case frm_deengvm_watch_config.watchtype of
            0: fcd.caption := Format(rs_the_following_opcodes_accessed, [inttohex(address, 8)]);
            1: fcd.caption := Format(rs_the_following_opcodes_write_to, [inttohex(address, 8)]);
            2: fcd.caption := Format(rs_the_following_addresses_execute, [inttohex(address, 8)]);
          end;

          fcd.show;
        end
        else
        begin
          MessageDlg(rs_deengvm_watch_failed, mtError, [mbok], 0);
          if unlockaddress <> 0 then
            UnlockMemory(unlockaddress);
        end;

      end;
      freeandnil(frm_deengvm_watch_config);

    end;
  end;

  {$endif}
end;

procedure TMainForm.mi_deengvm_find_what_writes_or_accesses_click(Sender: TObject);
var address: ptruint;
begin
  address := addresslist.selected_record.get_real_address;
  deengvm_find_what_writes_or_accesses(address);
end;

procedure TMainForm.mi_always_hide_children_click(Sender: TObject);
begin
  mi_always_hide_children.Checked := not mi_always_hide_children.Checked;

  if addresslist.selected_record <> nil then
  begin
    if mi_always_hide_children.Checked then
      addresslist.selected_record.options := addresslist.selected_record.options + [mo_always_hide_children]
    else
      addresslist.selected_record.options := addresslist.selected_record.options - [mo_always_hide_children];
  end;
end;

procedure TMainForm.mi_network_click(Sender: TObject);
begin
  update_network_options;
end;

type
  tce_server_option_menu_item_data = class
    data: tce_server_option;
  end;

  tce_server_option_menu_item_value = class
    value: string;
  end;

procedure TMainForm.update_network_option(sender: TObject);
var
  mi: TMenuItem absolute sender;
  data:  tce_server_option_menu_item_data;
  value: tce_server_option_menu_item_value;
  v: string;
  c: tce_connection;
begin

  if (sender is TMenuItem) then
  begin
    if tobject(mi.tag) is tce_server_option_menu_item_value then
    begin
      value := tce_server_option_menu_item_value(mi.tag);
      data := tce_server_option_menu_item_data(mi.Parent.Tag);

      v := value.value;

      c := getConnection;
      if c <> nil then
      begin
        c.setOption(data.data.optname, v);
      end;
    end
    else
    begin
      data := tce_server_option_menu_item_data(mi.tag);
      if data.data.optiontype = net_boolean then
      begin
        if mi.checked then v := '1' else v := '0';
      end
      else
      begin
        v := data.data.currentvalue;
        if InputQuery(rs_network_option+data.data.optname, rs_change_value, v) <> true
 then exit;
      end;

      c := getConnection;
      if c <> nil then
      begin
        c.setOption(data.data.optname, v);
        data.data.currentvalue := c.getOption(data.data.optname);

        mi.OnClick := nil;
        if data.data.optiontype = net_boolean then
          mi.checked := data.data.currentvalue = '1'
        else
          mi.caption := data.data.optdescription+' : '+data.data.currentvalue;

        mi.OnClick := @update_network_option;
      end;
    end;
  end;
end;

procedure TMainForm.update_network_options;
var
  i, j: integer;
  ol: tce_server_options;

  mi: TMenuItem;
  smi: TMenuItem;
  data: tce_server_option_menu_item_data;
  value: tce_server_option_menu_item_value;
  sl: TStringlist;

  v: array of string;
begin
  while mi_network.Count>3 do
  begin
    if tobject(mi_network.items[3].Tag) is TObject then
      TObject(mi_network.items[3].Tag).free;

    mi_network.Items[3].Free;
  end;

  ol := [];
  getConnection.getOptions(ol);

  for i := 0 to length(ol)-1 do
  begin
    mi := TMenuItem.Create(self);
    mi.Caption := ol[i].optdescription;

    data := tce_server_option_menu_item_data.create;
    data.data := ol[i];
    mi.Tag := ptruint(data);

    if ol[i].optiontype = net_parent then
    begin
    end
    else
    begin
      mi.onclick := @update_network_option;
      if ol[i].optiontype = net_boolean then
      begin
        mi.AutoCheck := true;
        mi.checked := ol[i].currentvalue = '1';
      end
      else
      begin

        if ol[i].acceptablevalues <> '' then
        begin
          mi.onclick := nil;
          sl := TStringList.Create;
          sl.LineBreak := ';';
          sl.Text := ol[i].acceptablevalues;

          for j := 0 to sl.Count-1 do
          begin
            v := sl[j].Split('=');
            value := tce_server_option_menu_item_value.Create;
            value.value := v[0];

            smi := TMenuItem.create(self);
            smi.Caption := v[1];
            smi.RadioItem := true;
            smi.GroupIndex := i+1;
            smi.checked := ol[i].currentvalue = v[0];
            smi.tag := ptruint(value);
            smi.AutoCheck := true;

            smi.onclick := @update_network_option;

            mi.Add(smi);
          end;

          sl.free;
        end
        else
          mi.caption := mi.caption+' : '+ol[i].currentvalue;
      end;
    end;

    if ol[i].parentoptname <> '' then
    begin
      for j := 0 to mi_network.count-1 do
      begin
        if (tobject(mi_network.items[j].Tag) is tce_server_option_menu_item_data) and (tce_server_option_menu_item_data(mi_network.items[j].Tag).data.optname = ol[i].parentoptname) then
        begin
          mi_network.items[j].Add(mi);
          break;
        end;
      end;
    end
    else
      mi_network.Add(mi);
  end;

end;

procedure TMainForm.mi_network_read_use_proc_mem_click(Sender: TObject);
begin

end;

procedure TMainForm.mi_only_show_current_compare_to_column_click(Sender: TObject);
begin
  ActivePreviousResultColumn := ActivePreviousResultColumn;
  cereg.writeBool('Only show current compare column', mi_only_show_current_compare_to_column.Checked);

  panel5_resize(nil);
end;

procedure TMainForm.findoutwhataccessesthisaddress1_click(Sender: TObject);
var
  address: ptrUint;
  res: word;
begin
  if addresslist.selected_record <> nil then
  begin
    address := addresslist.selected_record.get_real_address;
    if (not startdebuggerifneeded) then
      exit;

    if addresslist.selected_record.is_pointer then
    begin
      with tform_pointer_or_pointee.Create(self) do
      begin
        btn_find_what_writes_pointer.Caption := rs_find_out_what_accesses_this_pointer;
        btn_find_what_writes_pointee.Caption := rs_find_what_accesses_the_address_pointed_at_by_this_pointer;

        res := showmodal;
        if res = mrNo then
          address := addresslist.selected_record.get_real_address
        else
        if res = mrYes then
        begin
          addresslist.selected_record.parse_address_string(addresslist.selected_record.interpretableaddress, address);
        end
        else
          exit;
      end;
    end;

    DebuggerThread.find_what_accesses(address, addresslist.selected_record.bytesize);

  end;
end;

procedure TMainForm.setbreakpoint1_click(Sender: TObject);
var
  address: ptrUint;
  res: word;
begin
  OutputDebugString('Setbreakpoint1Click');

  if addresslist.selected_record <> nil then
  begin
    address := addresslist.selected_record.get_real_address;

    if (not startdebuggerifneeded) then
      exit;

    if addresslist.selected_record.is_pointer then
    begin
      with tform_pointer_or_pointee.Create(self) do
      begin
        btn_find_what_writes_pointer.Caption := rs_find_out_what_writes_this_pointer;
        btn_find_what_writes_pointee.Caption := rs_find_what_writes_the_address_pointed_at_by_this_pointer;

        res := showmodal;
        if res = mrNo then
          address := addresslist.selected_record.get_real_address
        else
        if res = mrYes then
        begin
          addresslist.selected_record.parse_address_string(addresslist.selected_record.interpretableaddress, address);
        end
        else
          exit;
      end;
    end;

    DebuggerThread.find_what_writes(address, addresslist.selected_record.bytesize);

  end;
end;

procedure TMainForm.top_disabler_timer(Sender: TObject);
begin
  setwindowpos(mainform.Handle, HWND_NOTOPMOST, mainform.left, mainform.top,
    mainform.Width, mainform.Height, SWP_SHOWWINDOW);
  top_disabler.Enabled := False;
end;

procedure TMainForm.advancedbutton_click(Sender: TObject);
begin
  advanced_options.Show;
end;

procedure TMainForm.cb_hexadecimal_click(Sender: TObject);
var
  x: qword;
  i: integer;
begin

  if dontconvert then
    exit;

  if cb_hexadecimal.Checked then
  begin
    val(scanvalue.Text, x, i);
    case get_var_type of
      vt_byte: scanvalue.Text := IntToHex(byte(x), 2);
      vt_word: scanvalue.Text := inttohex(word(x), 4);
      vt_dword: scanvalue.Text := inttohex(dword(x), 8);
      vtQword: scanvalue.Text := inttohex(qword(x), 16);
    end;

  end
  else
  begin
    case get_var_type of
      vt_byte, vt_word, vt_dword, vtQWord:
      begin
        if length(scanvalue.Text) > 0 then
        begin
          if scanvalue.Text[1] = '-' then
            val('-$' + copy(scanvalue.Text, 2, length(scanvalue.Text)), x, i)
          else
            val('$' + scanvalue.Text, x, i);

          scanvalue.Text := IntToStr(x);
        end;
      end;
    end;
  end;
end;

procedure TMainForm.set_hotkey1_click(Sender: TObject);
begin
  if addresslist.selected_record = nil then exit;
  if addresslist.selected_record.is_being_edited then
    exit;

  with t_hot_key_form.Create(self) do
  begin
    memrec := addresslist.selected_record;
    if memrec <> nil then
    begin
      memrec.beginEdit;
      Show;
    end;
  end;
end;

procedure TMainForm.undo_scan_click(Sender: TObject);
var
  i, j: integer;
  error: integer;
  a, b: string;

begin

  if (sender = undo_scan) or (messagedlg(strconfirm_undo, mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
  begin
    foundlist3.BeginUpdate;
    cleanup_previous_results;

    foundlist.Deinitialize;
    memscan.undo_last_scan;
    foundcount := foundlist.Initialize(get_var_type, memscan.CustomType);

    reload_previous_results;

    undo_scan.Enabled := False;
    foundlist3.EndUpdate;
  end;
end;

procedure TMainForm.adjustbringtofronttext;
var
  hk: string;
  reg: TRegistry;

begin
  if form_settings.frame_hotkey_config.cb_hide_all_windows.Checked then
  begin
    if allwindowsareback then
    begin
      if onlyfront then
        fronttext := str_hide_foreground
      else
        fronttext := str_hide_all;
    end
    else
    begin
      if onlyfront then
        fronttext := str_un_hide_foreground
      else
        fronttext := str_unhide_all;
    end;

  end
  else
    fronttext := rs_brings_debloat_engine_to_front;

  hk := cereg.readString('BringToFrontHotkey');
end;

procedure TMainForm.FormShow(Sender: TObject);

var
  reg: tregistry;
  modifier: dword;
  key: dword;
  hk: string;
  year, month, day: word;
  temp: string;

  i, j: integer;
  outputfile: textfile;
  go: boolean;
  loadt: boolean;

  firsttime: boolean;
  x: array of integer;

  t: tcomponent;

  ReferenceControl: TControl;
  ReferenceSide : TAnchorSideReference;

  c: TControl;

  cleanrun: boolean;

  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
  extrasize: integer;
  s: string;

begin
  if one_time_only then
    exit;

  try
    application.MessageBox(
      'Forked and some segments recoded by AnormalFreeModel' + sLineBreak +
      'Credits to the original owner Dark Byte (Eric Heijnen)',
      'Credits',
      MB_OK or MB_ICONINFORMATION);
  except
  end;

  fontmultiplication := ProcessLabel.Height/15;

  screen.HintFont := font;

  one_time_only := True;
  {$if defined(CPU386) or defined(CPUX86_64)}
  Set8087CW($133f);
  SetSSECSR($1f80);
  {$endif}

  loadt := False;
  edit_sh2.Text := format('%.1f', [1.0]);

  reg := Tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;

    if not Reg.OpenKey('\Software\'+strDebloatEngine, False) then
    begin
      if Reg.OpenKey('\Software\'+strDebloatEngine, True) then
      begin
        reg.WriteBool('Undo', True);
        reg.writeBool('Advanced', True);

        reg.WriteInteger('ScanThreadpriority',
          form_settings.combothreadpriority.ItemIndex);
      end;
    end;
  except

  end;

  if reg.ValueExists('First Time User') then
    firsttime := reg.ReadBool('First Time User')
  else
    firsttime := True;

  if firsttime then
  begin
    reg.WriteBool('First Time User', False);

    if form_settings.lb_languages.Count>1 then
    begin
      i := show_selection_list(self, rs_language, rs_choose_language, form_settings.lb_languages.Items, s);
      if i <> -1 then
      begin
        form_settings.lb_languages.ItemIndex := i;
        form_settings.btn_select_language.Click;
      end;
    end;

    if messagedlg(rs_try_tutorial, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    {$ifdef darwin}
      mi_tutorial64.click;
    {$else}
      {$ifdef cpu32}
      mi_tutorial.Click;
      {$else}
      mi_tutorial64.Click;
      {$endif}
    {$endif}
  end;

  if reg.ValueExists('Show previous value column') then
  begin
    mi_show_previous_value.checked := reg.ReadBool('Show previous value column');
    mi_show_previous_value_click(mi_show_previous_value);
  end;

  if reg.ValueExists('Only show current compare column') then
    mi_only_show_current_compare_to_column.checked := reg.ReadBool('Only show current compare column');

  fronttext := rs_brings_debloat_engine_to_front;

  if dontrunshow then
    exit;

  panel7.DoubleBuffered := True;
  flash_process_button := tflash.Create(False);

  dontrunshow := True;
  decodedate(now, year, month, day);
  if (month = 7) and (day = 1) then
    ShowMessage(strhappybirthday);
  if (month = 1) and (day = 1) then
  begin
    if not reg.ValueExists('ShownHappyNewYear'+inttostr(year)) then
    begin
      ShowMessage(str_newyear);
      reg.WriteBool('ShownHappyNewYear'+inttostr(year), true);
    end;
  end;
  if (month = 1) and (day = 1) and (year >= 2030) then
    ShowMessage(strFuture);

  if (month = 4) and (day = 1) then
    aprilfools := True;

  {$ifdef windows}
  if aprilfools then
  begin
    if copy(c_enorm, 1, 5) = 'Cheat' then
    begin
      c_enorm[3] := 'E';
      c_enorm[4] := 'A';
      caption := c_enorm;
    end;
    enable_cheat_e_coin_system;
  end;
  {$endif}

  overridedebug := False;

  if (GetSystemType < 4) then
  begin
    with form_settings do
    begin
      cb_kernel_query_memory_region.Enabled := False;
      cb_kernel_read_write_process_memory.Enabled := False;
      cb_kernel_open_process.Enabled := False;
      cb_process_watcher.Enabled := False;
      cb_global_debug.Enabled := False;

      taunt_old_os_user.Visible := True;
    end;
  end;

  var_type_change(vartype);
  adjustbringtofronttext;

  if auto_attach_timer.Enabled then
    autoattachcheck
  else
    auto_attach_thread := t_auto_attach_thread.Create(false);

  cleanrun := autosize;
  autosize := false;

  memscan := t_mem_scan.Create(ProgressBar);
  memscan.gui_scanner := true;
  memscan.on_gui_update := @memscan_gui_update;
  memscan.on_initial_scan_done := @mem_scan_done;
  memscan.on_scan_start := @mem_scan_start;

  foundlist := t_found_list.Create(foundlist3, memscan);

  sb_open_process.BorderSpacing.Around := ScaleX(sb_open_process.BorderSpacing.Around, 96);
  loadbutton.BorderSpacing.Top := sb_open_process.BorderSpacing.Around;

  sb_open_process.Width := scalex(sb_open_process.Width, 96);
  sb_open_process.Height := scaley(sb_open_process.Height, 96);

  LoadButton.Width := scalex(LoadButton.Width, 96);
  LoadButton.Height := scaley(LoadButton.Height, 96);

  SaveButton.Width := scalex(SaveButton.Width, 96);
  SaveButton.Height := scaley(SaveButton.Height, 96);

  SpeedButton2.Width := scalex(SpeedButton2.Width, 96);
  SpeedButton2.Height := scaley(SpeedButton2.Height, 96);

  speed_button3.Width := scalex(speed_button3.Width, 96);
  speed_button3.Height := scaley(speed_button3.Height, 96);

  if panel7.Height>ProgressBar.Top+ProgressBar.Height then
    label6.AnchorSideTop.Control := panel7
  else
    label6.AnchorSideTop.Control := ProgressBar;

  panel5_resize(panel5);

  {$ifdef windows}
  if WindowsVersion >= wvVista then
  begin
    i := sendmessage(scanvalue.Handle, EM_GETMARGINS, 0, 0);
    i := (i shr 16)+(i and $ffff);
  end
  else
  {$endif}
    i := 8;

  edit_sh2.Constraints.MinWidth := canvas.TextWidth('500.0 ')+i;

  edt_alignment.Constraints.MinWidth := canvas.TextWidth('XXXX');
  edt_alignment.Constraints.MaxWidth := canvas.TextWidth('XXXXX');

  panel6.clientheight := cb_pause_while_scanning.top+cb_pause_while_scanning.height+2;
  gb_scan_options.ClientHeight := panel6.top+panel6.height+2;

  from_address.font.name := 'Courier';
  to_address.font.name := 'Courier';
  i := GetFontData(font.Handle).Height;
  from_address.Font.Height := i;
  to_address.Font.Height := i;

  if Reg.OpenKey('\Software\'+strDebloatEngine+'\FoundList'+darkmodestring, false) then
  begin
    if reg.ValueExists('FoundList.NormalValueColor') then foundlist_colors.normal_value_color := reg.ReadInteger('FoundList.NormalValueColor');
    if reg.ValueExists('FoundList.ChangedValueColor') then foundlist_colors.changed_value_color := reg.ReadInteger('FoundList.ChangedValueColor');
    if reg.ValueExists('FoundList.StaticColor') then foundlist_colors.StaticColor := reg.ReadInteger('FoundList.StaticColor');
    if reg.ValueExists('FoundList.DynamicColor') then foundlist_colors.dynamic_color := reg.ReadInteger('FoundList.DynamicColor');
    if reg.ValueExists('FoundList.BackgroundColor') then foundlist3.color := reg.ReadInteger('FoundList.BackgroundColor');
    if reg.ValueExists('FoundList.CompareToHeaderColor') then foundlist_colors.compare_to_header_color := reg.ReadInteger('FoundList.CompareToHeaderColor');
    if reg.ValueExists('FoundList.ShowStaticAsStatic') then show_static_as_static := reg.ReadBool('FoundList.ShowStaticAsStatic');
    if reg.ValueExists('FoundList.OverrideFontSize') then address_list_override_font_size := reg.ReadBool('FoundList.OverrideFontSize');

    load_font_from_registry(foundlist3.font, reg);
    if not address_list_override_font_size then Foundlist3.Font.Height := i;
  end
  else
  begin
    foundlist_colors.normal_value_color := clWhite;
    foundlist_colors.changed_value_color := clRed;
    foundlist_colors.StaticColor := clLime;
    foundlist_colors.dynamic_color := clWhite;
    foundlist_colors.compare_to_header_color := clLime;

    show_static_as_static := true;
    Foundlist3.Font.Height := i;
  end;
  freeandnil(reg);

  btn_new_scan.autosize := true;
  btn_next_scan.AutoSize := true;
  btn_new_scan.autosize := false;
  btn_next_scan.AutoSize := false;

  i := max(btn_new_scan.Width, btn_next_scan.Width);
  btn_new_scan.width := i;
  btn_next_scan.width := i;

  btn_add_address_manually.autosize := true;
  btn_add_address_manually.autosize := false;
  btn_memory_view.autosize := true;
  btn_memory_view.autosize := false;
  i := max(btn_add_address_manually.Width, btn_memory_view.Width);
  btn_add_address_manually.width := i;
  btn_memory_view.width := i;

  i := canvas.TextHeight('ygGxX');
  btn_add_address_manually.ClientHeight := i+4;
  btn_memory_view.ClientHeight := i+4;

  {$ifdef windows}
  cbi.cbSize := sizeof(cbi);
  if GetComboBoxInfo(vartype.handle, @cbi) then
    extrasize := cbi.rcButton.Right-cbi.rcButton.Left+cbi.rcItem.Left
  else
  {$endif}
    extrasize := 16;

  i := Canvas.TextWidth(rs_mu_generate_groupscan_command)+extrasize;
  i := max(i, Canvas.TextWidth(strExactValue)+extrasize);
  i := max(i, Canvas.TextWidth(strbigger_than)+extrasize);
  i := max(i, Canvas.TextWidth(str_smaller_than)+extrasize);
  i := max(i, Canvas.TextWidth(str_value_between)+extrasize);
  i := max(i, Canvas.TextWidth(str_unknown_initial_value)+extrasize);
  i := max(i, Canvas.TextWidth(str_increased_value)+extrasize);
  i := max(i, Canvas.TextWidth(str_increased_value_by)+extrasize);
  i := max(i, Canvas.TextWidth(str_decreased_value)+extrasize);
  i := max(i, Canvas.TextWidth(str_decreased_value_by)+extrasize);
  i := max(i, Canvas.TextWidth(str_changed_value)+extrasize);
  i := max(i, Canvas.TextWidth(str_unchanged_value)+extrasize);
  i := max(i, Canvas.TextWidth(str_compare_to_last_scan)+extrasize);
  i := max(i, Canvas.TextWidth(str_compare_to_first_scan)+extrasize);
  i := max(i, Canvas.TextWidth(str_compare_to_saved_scan)+extrasize);

  vartype.Constraints.MinWidth := i;

  i := foundlist3.width;
  if undo_scan.visible and (undo_scan.left<btn_next_scan.Left+btn_next_scan.Width) then
  begin
    j := (btn_next_scan.Left+btn_next_scan.Width)-undo_scan.left;
    i := foundlist3.width-j;
  end;

  pnl_float.Visible := true;
  panel9.Constraints.MinWidth := panel9.Width;
  pnl_float.Visible := false;

  pnl_scan_options.Constraints.MinHeight := gb_scan_options.Top-panel9.top;
  panel10.Constraints.MinWidth := max(panel14.Width, panel10.Width);

  pnl_scan_value_options.Constraints.MinHeight := rb_bit.Height+rb_dec.height;
  pnl_scan_value_options.Constraints.MinWidth := max(rb_dec.width, rb_bit.width);

  if i>pnl_scan_value_options.left then
    i := pnl_scan_value_options.left-4;

  if i>lbl_value_type.left then
    i := lbl_value_type.left-4;

  if i>gb_scan_options.left then
    i := gb_scan_options.left-4;

  if i+speed_button3.Width>gb_scan_options.left then
    dec(i, (i+speed_button3.Width)-gb_scan_options.left)
  else
  begin
    gb_scan_options.AnchorSideLeft.Control := speed_button3;
    gb_scan_options.AnchorSideLeft.Side := asrRight;
    gb_scan_options.Anchors := gb_scan_options.Anchors+[akLeft];
  end;

  if i<0 then
  begin
    clientwidth := clientwidth+(-i);
    foundlist3.width := 1;
  end
  else
    foundlist3.width := i;

  if speedbutton2.top<btn_memory_view.Top then
    foundlist3.AnchorSideBottom.Control := speedbutton2;

  lblcompare_to_saved_scan.left := btn_new_scan.left-(lblcompare_to_saved_scan.Width div 2)+((btn_next_scan.left+btn_next_scan.Width-btn_new_scan.left) div 2);

  ProgressBar.height := scaley(ProgressBar.height, 96);

  i := ((logo_panel.Top+logo_panel.height)-scanvalue.top)+2;
  if i>0 then
    scan_text.BorderSpacing.Top := scan_text.BorderSpacing.Top+i;

  if pnl_scan_value_options.top+pnl_scan_value_options.Height>scanvalue.top+scanvalue.height then
    scantype.AnchorSideTop.Control := pnl_scan_value_options
  else
  begin
    scantype.AnchorSideTop.Control := scanvalue;
    scantype.BorderSpacing.Top := 2;
  end;

  panel9.borderspacing.Top := (scantype.height div 2)-(cb_not.Height div 2);

  if cleanrun then
  begin
    foundlist3.Column[0].AutoSize := true;
    foundlist3.Column[1].AutoSize := true;
    foundlist3.Column[2].AutoSize := true;

    j := max(foundlist3.canvas.textwidth('DDDDDDDDDDDDD'), foundlist3.Column[0].Width);

    foundlist3.Column[0].AutoSize := false;
    foundlist3.Column[0].Width := j;

    i := j+foundlist3.Column[1].Width+foundlist3.Column[2].Width;

    foundlist3.Column[1].AutoSize := false;
    foundlist3.Column[2].AutoSize := false;

    if foundlist3.clientWidth<i then
      width := width+(i-foundlist3.clientWidth);

    i := panel5.Height+splitter1.height+addresslist.headers.Height+btn_new_scan.Height*4;
    if clientheight<i then
      clientheight := i;

    self.position := poDesigned;
    self.position := poScreenCenter;

    i := addresslist.headers.Canvas.TextWidth(addresslist.headers.Sections[0].Text+' ');
    if i>addresslist.headers.Sections[0].Width then addresslist.headers.Sections[0].Width := i;

    i := max(addresslist.headers.Canvas.TextWidth(addresslist.headers.Sections[1].Text), addresslist.headers.Canvas.TextWidth(str_no_description));
    if i>addresslist.headers.Sections[1].Width then addresslist.headers.Sections[1].Width := i;

    i := max(addresslist.headers.Canvas.TextWidth(addresslist.headers.Sections[2].Text), addresslist.headers.Canvas.TextWidth('P->DDDDDDDDDDDD'));
    if i>addresslist.headers.Sections[2].Width then addresslist.headers.Sections[2].Width := i;

    i := max(addresslist.headers.Canvas.TextWidth(addresslist.headers.Sections[3].Text), addresslist.headers.Canvas.TextWidth(rs_vt_byte_array));
    if i>addresslist.headers.Sections[3].Width then addresslist.headers.Sections[3].Width := i;

    panel5.height := gb_scan_options.top+gb_scan_options.Height;

    i := 12*addresslist.Items.Owner.DefaultItemHeight;
    j := addresslist.height;
    if i>j then
    begin
      i := clientheight+(i-addresslist.height);
      clientheight := i;
    end;
  end;

  panel5.OnResize(panel5);

  gb_scan_options_change_bounds(panel5);

  btn_set_speedhack2.AutoSize := false;
  btn_set_speedhack2.Height := btn_add_address_manually.Height;

  scantype.Anchors := [akRight];
  scantype.AnchorSideTop.Control := nil;
  scantype.Anchors := [akRight, akTop];

  if not memscan.can_write_results then
    MessageDlg(Format(rs_invalid_scan_folder, [memscan.get_scan_folder]), mtError, [mbOk], 0);

  case cereg.readInteger('Last Rounding Type', 1) of
    0: rt1.checked := true;
    1: rt2.checked := true;
    2: rt3.checked := true;
  end;

  ActivePreviousResultColumn := 2;

  if running_as_admin then
    caption := caption+' (Admin)';

  ask_about_running_as_admin := true;

end;

procedure TMainForm.rb_bit_click(Sender: TObject);
begin

  if not isbit then
  begin
    isbit := True;
    try
      if scanvalue.Text = '' then
        scanvalue.Text := '0'
      else
        scanvalue.Text := parsers.inttobin(str_to_q_word_ex(scanvalue.Text));
      if scanvalue.Text = '' then
        scanvalue.Text := '0';
    except

    end;
  end;

end;

procedure TMainForm.rb_dec_click(Sender: TObject);
begin
  if isbit then
  begin
    isbit := False;
    scanvalue.Text := IntToStr(parsers.bin_to_int(scanvalue.Text));
  end;
end;

procedure TMainForm.cut2_click(Sender: TObject);
var e: TEdit;
begin
  e := nil;
  if scanvalue.Focused then e := scanvalue;
  if (scanvalue2 <> nil) and scanvalue2.Focused then e := scanvalue2;
  if e = nil then exit;

  if e.SelLength > 0 then
    e.CutToClipboard;
end;

procedure TMainForm.copy2_click(Sender: TObject);
var e: tedit;
begin
  e := nil;
  if scanvalue.Focused then e := scanvalue;
  if (scanvalue2 <> nil) and scanvalue2.Focused then e := scanvalue2;

  if e = nil then exit;

  if e.SelLength > 0 then
    e.CopyToClipboard;
end;

procedure TMainForm.paste2_click(Sender: TObject);
var
  cb: TClipboard;
  i: integer;
  allow: boolean;
  e: tedit;
begin
  cb := tclipboard.Create;
  try
    if cb.HasFormat(CF_TEXT) then
    begin
      e := nil;
      if scanvalue.Focused then e := scanvalue;
      if (scanvalue2 <> nil) and scanvalue2.Focused then e := scanvalue2;

      if e = nil then exit;

      e.PasteFromClipboard;
    end;
  finally
    cb.Free;
  end;
end;

procedure TMainForm.checkpaste;
var
  cb: TClipboard;
  i: integer;
  allow: boolean;
begin
  cb := tclipboard.Create;
  Paste2.Enabled := cb.HasFormat(CF_TEXT);
  cb.Free;
end;

procedure TMainForm.ccpmenu_popup(Sender: TObject);
begin
  checkpaste;
end;

procedure TMainForm.Splitter1Moved(Sender: TObject);
begin
  panel5.Repaint;
end;

procedure TMainForm.settings_click(Sender: TObject);
var

  old_scan_done, old_initial_scan_done, old_scan_start: TNotifyEvent;
  old_kernel_query_memory_region, old_kernel_read_write_process_memory, old_kernel_open_process: boolean;
begin

  suspend_hotkey_handler;

  old_kernel_query_memory_region := form_settings.cb_kernel_query_memory_region.Checked;
  old_kernel_read_write_process_memory := form_settings.cb_kernel_read_write_process_memory.Checked;
  old_kernel_open_process := form_settings.cb_kernel_open_process.Checked;

  if form_settings.ShowModal <> mrOk then
  begin
    resume_hotkey_handler;
    load_settings_from_registry(true, true);
    exit;
  end;

  resume_hotkey_handler;

  {$ifdef windows}

  if old_kernel_query_memory_region <> form_settings.cb_kernel_query_memory_region.Checked then
  begin
    if form_settings.cb_kernel_query_memory_region.Checked then
      use_dbk_query_memory_region
    else
      dont_use_dbk_query_memory_region;
  end;

  if old_kernel_read_write_process_memory <> form_settings.cb_kernel_read_write_process_memory.Checked then
  begin
    if form_settings.cb_kernel_read_write_process_memory.Checked then
      use_dbk_read_write_memory
    else
      dont_use_dbk_read_write_memory;
  end;

  if old_kernel_open_process <> form_settings.cb_kernel_open_process.Checked then
  begin
    if form_settings.cb_kernel_open_process.Checked then
      use_dbk_open_process
    else
      dont_use_dbk_open_process;
  end;
  {$endif}

  adjustbringtofronttext;

  if not btn_next_scan.Enabled then
  begin
    if memscan <> nil then
    begin
      old_scan_done := memscan.on_scan_done;
      old_scan_start := memscan.on_scan_start;
      old_initial_scan_done := memscan.on_initial_scan_done;
      memscan.Free;
    end
    else
    begin
      old_scan_done := nil;
      old_scan_start := @mem_scan_start;
      old_initial_scan_done := @mem_scan_done;
    end;

    memscan := t_mem_scan.Create(ProgressBar);
    memscan.gui_scanner := true;
    memscan.on_scan_start := @mem_scan_start;
    memscan.on_gui_update := @memscan_gui_update;
    memscan.on_scan_done := old_scan_done;
    memscan.on_scan_start := old_scan_start;
    memscan.on_initial_scan_done := old_initial_scan_done;
  end;
end;

procedure TMainForm.cb_case_sensitive_click(Sender: TObject);
begin
  cb_hexadecimal.Checked := cb_case_sensitive.Checked;
end;

procedure TMainForm.logo_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  if button = mbright then
    mi_about.click;
end;

procedure TMainForm.open_processlist1_click(Sender: TObject);
begin
  sb_open_process.Click;
end;

procedure TMainForm.close_debloat_engine1_click(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.showashexadecimal1_click(Sender: TObject);
var
  i: integer;
  newstate: boolean;
begin
  if addresslist.selected_record <> nil then
  begin
    newstate := not addresslist.selected_record.show_as_hex;

    for i := 0 to addresslist.Count - 1 do
      if addresslist[i].isSelected then
        addresslist[i].show_as_hex := newstate;
  end;
end;

procedure TMainForm.open_memorybrowser1_click(Sender: TObject);
begin
  btn_memory_view.click;
end;

procedure TMainForm.cb_safer_physical_memory_change(sender: tobject);
begin
  {$ifdef windows}
  DBK32functions.saferQueryPhysicalMemory := cbsaferPhysicalMemory.checked;
  {$endif}
end;

procedure TMainForm.cb_pause_while_scanning_click(Sender: TObject);

begin
  if (cb_pause_while_scanning.Checked) and (processid = getcurrentprocessid) then
  begin
    cb_pause_while_scanning.Checked := False;
    messagedlg(strdontbother, mtError, [mbOK], 0);
  end;
end;

procedure TMainForm.process_label_dbl_click(Sender: TObject);
var
  peprocess: dword;
  needed: dword;
  x: dword;
  processInfo: TProcessBasicInformation;

  buf: PChar;
begin
  {$ifdef windows}
  if form_settings.cb_kernel_open_process.Checked then
  begin
    if processid = 0 then
      exit;

    if not IsValidHandle(processhandle) then
      if messagedlg(rs_the_process_isn_t_fully_opened_indicating_a_invalid_process,
        mtWarning, [mbYes, mbNo], 0) <> mrYes then
        exit;

    peprocess := GetPEProcess(processid);
    ShowMessage('PEProcess=' + IntToHex(peprocess, 8));
    memory_browser.memoryaddress := peprocess;

  end;
  {$endif}
end;

procedure TMainForm.process_label_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
  {$ifdef windows}
  if assigned(newkernelhandler.IsValidHandle) then
  begin
    if (button = mbright) and (dbk_loaded) and newkernelhandler.IsValidHandle(processhandle) then
    begin
      outputdebugstring('(button = mbright) and (DBKLoaded) and IsValidHandle(processhandle)');
      tfrm_process_info.Create(self).Show;
    end;
  end
  else
    outputdebugstring('IsValidHandle is unassigned');
  {$endif}
end;

procedure TMainForm.cb_unrandomizer_click(Sender: TObject);
begin
  if cb_unrandomizer.Checked then
  begin
    if (messagedlg(rs_unrandomizer_info, mtWarning, [mbYes, mbNo], 0) = mrYes) then
    begin
      unrandomize := tunrandomize.Create(True);
      with unrandomize do
      begin

        progressbar := tprogressbar.Create(self);
        progressbar.AnchorSideLeft.control := cb_unrandomizer;
        progressbar.AnchorSideLeft.side := asrLeft;

        progressbar.AnchorSideRight.control := cb_unrandomizer;
        progressbar.AnchorSideRight.side := asrRight;

        progressbar.AnchorSideTop.control := cb_unrandomizer;
        progressbar.AnchorSideTop.side := asrTop;

        progressbar.AnchorSideBottom.control := cb_unrandomizer;
        progressbar.AnchorSideBottom.side := asrBottom;

        progressbar.Anchors := [akTop, akLeft, akRight, akBottom];

        progressbar.parent := self;
        cb_unrandomizer.Enabled := False;
        start;
      end;
    end
    else
      cb_unrandomizer.Checked := False;
  end
  else
  begin
    if unrandomize <> nil then
      FreeAndNil(unrandomize);
  end;
end;

procedure TMainForm.cb_unrandomizer_mouse_down(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
begin
  if cb_unrandomizer.Checked and (button = mbright) then
  begin
    unrandomize.showaddresses;
  end;
end;

procedure TMainForm.save_intial_tables_dir(dir: string);
var
  reg: tregistry;
begin
  reg := Tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\'+strDebloatEngine, True) then
      reg.WriteString('Initial tables dir', dir);

  finally
    reg.Free;
  end;
end;

procedure TMainForm.act_open_execute(Sender: TObject);
var
  merge: boolean;
  app: word;
  Extension, oldFileName: string;

begin

  merge := False;
  if not autoopen then
    if not check_if_saved then
      exit;

  oldFileName := Opendialog1.FileName;
  if autoopen or Opendialog1.Execute then
  begin
    save_intial_tables_dir(extractfilepath(Opendialog1.filename));

    autoopen := False;
    Extension := uppercase(extractfileext(opendialog1.filename));
    if (Extension <> '.XML') and
      (Extension <> '.CT') and (Extension <> '.CETRAINER') then
      raise Exception.Create(str_unknown_extension);

    if ((addresslist.Count > 0) or (advanced_options.count > 0) or (dissected_structs.count>0)) and
      (Extension <> '.EXE') then
    begin
      app := messagedlg(rs_do_you_wish_to_merge_the_current_table_with_this_table,
        mtConfirmation, mbYesNoCancel, 0);
      case app of
        mrCancel: exit;
        mrYes: merge := True;
        mrNo: merge := False;
      end;

    end;

    try
      load_table(Opendialog1.filename, merge);
      SaveDialog1.filename := Opendialog1.filename;
      SaveDialog1.InitialDir := opendialog1.InitialDir;

      user_defined_table_name := Opendialog1.filename;
      reinterpret_addresses;

      recent_files_update(Opendialog1.filename);
    except
      on e:exception do
        MessageDlg('This table failed to load: '+e.message, mtError, [mbok], 0);
    end;
  end
  else Opendialog1.FileName := oldFileName;

  if (advanced_options <> nil) and (advanced_options.count>0) then
    advanced_options.Show;
end;

procedure TMainForm.act_save_execute(Sender: TObject);
var
  protect: boolean;
  oldFileName: string;
begin
  save_got_canceled := true;
  protect := False;
  if (savedialog1.FileName = '') and (opendialog1.filename <> '') then
  begin
    savedialog1.FileName := ChangeFileExt(opendialog1.FileName, '');
  end;

  oldFileName := Savedialog1.FileName;
  if Savedialog1.Execute then
  begin
    if uppercase(ExtractFileExt(savedialog1.FileName)) = '.CETRAINER' then
      protect := MessageDlg(rs_do_you_want_to_protect_this_trainer_file_from_editing,
        mtConfirmation, [mbYes, mbNo], 0) = mrYes;

    save_table(savedialog1.FileName, protect);

    save_got_canceled := false;
    opendialog1.FileName := savedialog1.filename;
    opendialog1.InitialDir := savedialog1.InitialDir;
    save_intial_tables_dir(extractfilepath(savedialog1.filename));

    user_defined_table_name := savedialog1.filename;

    recent_files_update(savedialog1.filename);
  end
  else Savedialog1.FileName := oldFileName;
end;

procedure TMainForm.act_auto_assemble_execute(Sender: TObject);
begin
  tfrm_auto_inject.Create(self).Show;
end;

procedure TMainForm.change_script_callback(memrec: t_memory_record; script: string; scriptchanged: boolean);
begin
  if scriptchanged then
    memrec.auto_assembler_data.script.Text := script;

  memrec.endEdit;
end;

function TMainForm.address_list_auto_assembler_edit(Sender: TObject; memrec: t_memory_record): boolean;
var
  x: tfrm_auto_inject;
  y: array of integer;
begin
  result := false;
  if memrec.async_processing then exit;

  if memrec.is_being_edited then
  begin
    if memrec.auto_assemble_window <> nil then
    begin
      if memrec.auto_assemble_window.WindowState <> wsNormal then
        memrec.auto_assemble_window.WindowState := wsNormal;

      memrec.auto_assemble_window.show;
      memrec.auto_assemble_window.BringToFront;
    end;
  end
  else
  begin
    x := tfrm_auto_inject.Create(self);
    x.memrec := memrec;
    with x do
    begin
      new1.Enabled := False;
      mi_new_tab.Visible := false;

      editscript := True;
      editscript2 := True;

      memrec.beginEdit;
      memrec.auto_assemble_window := x;
      callbackroutine := @change_script_callback;

      assemblescreen.Text := memrec.auto_assembler_data.script.Text;

      setlength(y, 0);
      load_form_position(x, y);

      Caption := Format(rs_auto_assemble_edit, [memrec.Description]);
      Show;

    end;

  end;

end;

procedure TMainForm.mi_async_script_click(Sender: TObject);
begin
  if (addresslist.selected_record <> nil) and
    (addresslist.selected_record.VarType = vt_auto_assembler) then
     addresslist.selected_record.Async := mi_async_script.Checked;
end;

procedure TMainForm.changescript1_click(Sender: TObject);
begin
  if (addresslist.selected_record <> nil) and
    (addresslist.selected_record.VarType = vt_auto_assembler) then
    address_list_auto_assembler_edit(addresslist, addresslist.selected_record);
end;

procedure TMainForm.forcerechecksymbols1_click(Sender: TObject);
begin
  outputdebugstring('Forcerechecksymbols');
  symhandler.reinitialize;
  symhandler.waitforsymbolsloaded;
  addresslist.reinterpret_addresses;
end;

procedure TMainForm.Edit;
var
  frm_paste_tableentry: tfrm_paste_tableentry;
  replace_find: string;
  replace_with: string;
  changeoffsetstring: string;
  changepointerlastoffsetstring: string;
  change_offset: int64;
  changepointerlastoffset: int64;
  i: integer;
  hasselected: boolean;
  childrenaswell: boolean;
  relativeaswell: boolean;
  checkifrelative: boolean = true;
  s: string;
begin
  if addresslist.Count = 0 then
    exit;

  relativeaswell := false;

  frm_paste_tableentry := tfrm_paste_tableentry.Create(self);
  try
    frm_paste_tableentry.Caption := rs_edit_addresses;
    frm_paste_tableentry.Button1.Caption := rsEdit;

    if frm_paste_tableentry.showmodal = mrCancel then
      exit;
    replace_find := frm_paste_tableentry.edt_find.Text;
    replace_with := frm_paste_tableentry.edt_replace.Text;

    changeoffsetstring := '$' + stringreplace(frm_paste_tableentry.edt_offset.Text, '-', '-$', [rfReplaceAll]);
    changeoffsetstring := stringreplace(changeoffsetstring, '$-', '-', [rfReplaceAll]);
    changepointerlastoffsetstring := '$'+stringreplace(frm_paste_tableentry.edt_pointer_last_offset.Text, '-', '-$', [rfReplaceAll]);
    changepointerlastoffsetstring := stringreplace(changepointerlastoffsetstring, '$-', '-', [rfReplaceAll]);

    if not TryStrToInt64(changeoffsetstring, change_offset) then change_offset := 0;
    if not TryStrToInt64(changepointerlastoffsetstring, changepointerlastoffset) then changepointerlastoffset := 0;

    childrenaswell := frm_paste_tableentry.cb_children_as_well.checked;
  finally
    frm_paste_tableentry.Free;
  end;

  hasselected := False;
  for i := 0 to addresslist.Count - 1 do
  begin
    if addresslist[i].isselected then
    begin
      hasselected := True;
      break;
    end;
  end;

  for i := 0 to addresslist.Count - 1 do
  begin
    if (hasselected and addresslist[i].isSelected) or (not hasselected) then
    begin
      if checkifrelative and (addresslist[i].interpretableaddress <> '') then
      begin
        s := trim(addresslist[i].interpretableaddress);
        if (s <> '') and (s[1] in ['-', '+']) then
        begin
          relativeaswell := messagedlg(rs_adjust_m_rwith_relative_address, mtConfirmation, [mbyes, mbno], 0) = mryes;
          checkifrelative := false;
        end;
      end;

      addresslist[i].adjust_addressby(change_offset, changepointerlastoffset, childrenaswell, relativeaswell);
      addresslist[i].replace_description(replace_find, replace_with, childrenaswell);
    end;
  end;
end;

procedure TMainForm.smarteditaddresses1_click(Sender: TObject);
begin
  edit;
end;

procedure TMainForm.mi_generate_pointermap_click(Sender: TObject);
var
  frm_pointer_scanner: TfrmPointerScanner;
  old_settings_form: tfrm_pointer_scanner_settings;
begin
  frm_pointer_scanner := tfrmpointerscanner.Create(self);
  frm_pointer_scanner.Show;

  old_settings_form := frmpointerscannersettings;

  frmpointerscannersettings := tfrm_pointer_scanner_settings.Create(self);

  if processhandler.is64Bit then
    frmpointerscannersettings.edt_reverse_stop.text := '00007FFFFFFEFFFF'
  else
  begin
    if Is64bitOS then
      frmpointerscannersettings.edt_reverse_stop.text := 'FFFFFFFF'
    else
      frmpointerscannersettings.edt_reverse_stop.text := '7FFFFFFF';
  end;

  frmpointerscannersettings.cb_alligned.checked := true;
  frmpointerscannersettings.cb_connect_to_node.checked := false;

  frmpointerscannersettings.rb_generate_pointermap.checked := true;
  frmpointerscannersettings.btnOk.Click;

  frm_pointer_scanner.SkipNextScanSettings := true;
  frm_pointer_scanner.method3_fastspeedandaveragememoryusage1.Click;

  freeandnil(frmpointerscannersettings);

  frmpointerscannersettings := old_settings_form;
end;

procedure TMainForm.pointerscanforthisaddress1_click(Sender: TObject);
var
  address: ptrUint;
  Count: dword;
  j: integer;
  check: boolean;
  i: integer;
  findpointeroffsets: boolean;

  frm_pointer_scanner: TfrmPointerScanner;
  memrec: t_memory_record;
begin
  if addresslist.selected_record <> nil then
  begin
    memrec := addresslist.selected_record;
    findpointeroffsets := False;

    address := memrec.get_real_address;

    frm_pointer_scanner := tfrmpointerscanner.Create(self);
    frm_pointer_scanner.Show;

    if frmpointerscannersettings = nil then
      frmpointerscannersettings := tfrm_pointer_scanner_settings.Create(self);

    frmpointerscannersettings.cb_address.Text := inttohex(address, 8);
    frmpointerscannersettings.cb_compare_to_other_pointermaps.Checked := false;
    frmpointerscannersettings.cb_use_loaded_pointermap.checked := false;

    if findpointeroffsets then
    begin

      frmpointerscannersettings.cb_must_end_with_specific_offset.Checked := True;
      t_offset_entry(frmpointerscannersettings.offsetlist[0]).offset := memrec.offsets[0].offset;

      for i := 1 to memrec.offset_count - 1 do
      begin
        frmpointerscannersettings.btn_add_offset.Click;
        t_offset_entry(frmpointerscannersettings.offsetlist[i]).offset := memrec.offsets[i].offset;
      end;
    end;

    frmpointerscannersettings.rb_find_address.checked := true;
    frm_pointer_scanner.method3_fastspeedandaveragememoryusage1.Click;

  end;
end;

procedure TMainForm.on_tools_click(Sender: TObject);
begin
  shellexecute(0, 'open', PChar(
    form_settings.lv_tools.Items[TMenuItem(Sender).Tag].SubItems[0]), nil, nil, SW_SHOW);
end;

procedure TMainForm.plugintype5click(Sender: TObject);
var
  x: t_pluginfunction_type5;
begin
  x := t_pluginfunction_type5(tmenuitem(Sender).Tag);
  if x <> nil then
    x.callback();
end;

procedure TMainForm.plugintype0click(Sender: TObject);
var
  selected_record: p_plugin0_selected_record;
var
  x: t_pluginfunction_type0;
  interpretableaddress: string[255];
  description: string[255];
  i: integer;
  offsets: PDwordArray;

  a, b, c, d, e, f, g, h, j: dword;

  t: t_variable_type;
begin
  if addresslist.selected_record = nil then
    exit;

  interpretableaddress := ' ';
  description := ' ';

  getmem(selected_record, sizeof(t_plugin0_selected_record));

  interpretableaddress := addresslist.selected_record.interpretableaddress;

  selected_record^.interpretedaddress := @interpretableaddress[1];

  selected_record^.address := addresslist.selected_record.get_real_address;
  selected_record^.is_pointer := addresslist.selected_record.is_pointer;
  selected_record^.countoffsets := addresslist.selected_record.offset_count;

  getmem(offsets, selected_record^.countoffsets * 4);
  selected_record^.offsets := offsets;
  for i := 0 to selected_record^.countoffsets - 1 do
    pdword(selected_record^.offsets)[i] := addresslist.selected_record.offsets[i].offset;

  description := addresslist.selected_record.Description;
  selected_record^.description := @description[1];

  selected_record^.valuetype := integer(addresslist.selected_record.VarType);
  selected_record^.size := addresslist.selected_record.bytesize;

  x := t_pluginfunction_type0(tmenuitem(Sender).Tag);
  if x <> nil then
  begin

    interpretableaddress[length(interpretableaddress) + 1] := #0;
    description[length(description) + 1] := #0;

    if x.callback(selected_record) then
    begin

      interpretableaddress[255] := #0;
      description[255] := #0;

      pbyte(@interpretableaddress[0])^ := StrLen(@interpretableaddress[1]);
      pbyte(@description[0])^ := StrLen(@description[1]);

      addresslist.selected_record.interpretableaddress := interpretableaddress;

      addresslist.selected_record.Description := description;
      byte(t) := selected_record^.valuetype;
      addresslist.selected_record.VarType := t;

      freememandnil(offsets);
      addresslist.selected_record.reinterpret_address;
    end;
  end;

  addresslist.selected_record.refresh;

end;

procedure TMainForm.foundlist3_data(Sender: TObject; Item: TListItem);
var
  extra: dword;
  Value, s, PreviousValue: string;
  Address: ptruint;
  addressString: string;
  valuetype: t_variable_type;

  ss_vt: t_variable_type;
  p: pointer;
  invalid: boolean;
  ct: t_custom_type;

  part: integer;
  error: string;

  hexadecimal: boolean;

  previous_value_list: tstringlist = nil;
  i: integer;
begin
  ct := foundlist.CustomType;

  part := 0;

  try
    valuetype := foundlist.vartype;
    address := foundlist.GetAddress(item.index, extra, Value);

    if (address = 0) then
    begin
      item.Caption := rs_processing;
      for i := 1 to foundlist3.ColumnCount-1 do
        item.subitems.add(rs_processing);

      exit;
    end;

    if show_static_as_static then
      AddressString := foundlist.get_module_name_plus_offset(item.index)
    else
      AddressString := inttohex(address, 8);

    hexadecimal := foundlist.is_hexadecimal;

    if foundlist_display_override <> 0 then
    begin
      if foundlist_display_override = 7 then
        hexadecimal := not hexadecimal
      else
      begin
        case foundlist_display_override of
          1: valuetype := vt_byte;
          2: valuetype := vt_word;
          3: valuetype := vt_dword;
          4: valuetype := vtQword;
          5: valuetype := vt_single;
          6: valuetype := vt_double;
        end;
        hexadecimal := false;
      end;

      if foundlist_display_override >= 1000 then
      begin
        if (foundlist_display_override-1000)<custom_types.count then
        begin

          if t_custom_type(custom_types[foundlist_display_override-1000]).bytesize <= memscan.Getbinarysize then
          begin
            valuetype := vt_custom;
            ct := t_custom_type(custom_types[foundlist_display_override-1000]);
          end;
        end;
      end;

      if valuetype = vt_all then
        value := read_and_parse_address(address, t_variable_type(extra), ct, hexadecimal)
      else
        value := read_and_parse_address(address, valuetype, ct, hexadecimal);
    end;

    PreviousValue := value;

    if foundlist.vartype = vt_binary then
    begin
      AddressString := AddressString + '^' + IntToStr(extra);
    end
    else
    if foundlist.vartype = vt_all then
    begin
      if extra >= $1000 then
      begin
        ct := t_custom_type(custom_types[extra - $1000]);
        valuetype := vt_custom;
        AddressString := AddressString + ':' + ct.Name;
      end
      else
      begin
        valuetype := t_variable_type(extra);

        case valuetype of
          vt_byte: AddressString := AddressString + ':1';
          vt_word: AddressString := AddressString + ':2';
          vt_dword: AddressString := AddressString + ':4';
          vtQword: AddressString := AddressString + ':8';
          vt_single: AddressString := AddressString + ':s';
          vt_double: AddressString := AddressString + ':d';
        end;
      end;
    end;

    if mi_show_previous_value.checked and (previous_result_list <> nil) then
    begin
      PreviousValue := '';
      previous_value_list := tstringlist.create;
      invalid := false;
      case foundlist.vartype of
        vt_byte: ss_vt := vt_byte;
        vt_word: ss_vt := vt_word;
        vt_dword: ss_vt := vt_dword;
        vt_single: ss_vt := vt_single;
        vt_double: ss_vt := vt_double;
        vtQword: ss_vt := vtQword;
        vt_custom: ss_vt := vt_custom;
        vt_all: ss_vt := vt_all;
        else
          invalid := true;

      end;

      if not invalid then
      begin

        for i := 0 to previous_result_list.count-1 do
        begin
          if foundlist3.columns[i+2].Visible then
          begin

            if not t_saved_scan_handler(previous_result_list[i]).get_string_from_address(address, s, hexadecimal, foundlist.isSigned, valuetype, ct) then
            begin
              if t_saved_scan_handler(previous_result_list[i]).last_fail = 1 then
                s := rs_please_wait
              else
                s := rs_busy+' : '+inttostr(t_saved_scan_handler(previous_result_list[i]).last_fail);
            end;
          end
          else
            s := '';

          previous_value_list.add(s);

          {$ifdef darwin}
          if i+2 = f_active_previous_result_column then
            PreviousValue := s;
          {$endif}
        end;
      end;
    end;

    part := 3;

    {$ifdef darwin}
    if (previousvalue <> rs_please_wait) and (value <> previousvalue) then
      value := '* '+value+' *';
    {$endif}

    item.Caption := AddressString;
    item.subitems.add(Value);
    if previous_value_list <> nil then
    begin
      for i := 0 to previous_value_list.count-1 do
        item.subitems.add(previous_value_list[i]);
    end;

  except
    on e: exception do
    begin

      error := rs_ce_error+inttostr(item.index)+rs_part+inttostr(part)+':'+e.message;

      if part in [0, 3] then
      begin
        item.Caption := error;
        item.subitems.add(e.message);
        item.subitems.add('');
      end;

      if part = 1 then
      begin
        item.Caption := AddressString;
        item.subitems.add(error);
        item.subitems.add(e.message);
      end;

      if part = 2 then
      begin
        item.Caption := AddressString;
        item.subitems.add(Value);
        item.subitems.add(error);
      end;

      if previous_result_list <> nil then
        for i := 1 to previous_result_list.count-1 do
          item.subitems.add('');
    end;
  end;

  if previous_value_list <> nil then
    freeandnil(previous_value_list);
end;

procedure TMainForm.update_foundlisttimer_timer(Sender: TObject);
begin

  if foundlist <> nil then
    foundlist.refetch_value_list;
end;

procedure TMainForm.foundlist3_key_down(Sender: TObject; var Key: word;
  Shift: TShiftState);
var
  i: integer;
begin

  foundlistpopup_popup(sender);
  if ((key = Ord('A')) and (ssctrl in Shift) and not (ssalt in Shift)) then
  begin
    if foundlist3.Items.Count < 5000 then
    begin
      for i := 0 to foundlist3.items.Count - 1 do
        foundlist3.Items[i].Selected := True;

    end;
  end;
end;

procedure TMainForm.mi_tutorial_click(Sender: TObject);
begin
  if not fileexists(debloat_engine_dir+{$ifdef altname}'rtmtutorial-i386.exe'{$else}'Tutorial-i386.exe'{$endif}) then
  begin
    if fileexists(debloat_engine_dir+{$ifdef altname}'rtmtutorial-i386.cepack'{$else}'Tutorial-i386.cepack'{$endif}) then
      ceunpackfile(debloat_engine_dir+{$ifdef altname}'rtmtutorial-i386.cepack'{$else}'Tutorial-i386.cepack'{$endif}, debloat_engine_dir+{$ifdef altname}'rtmtutorial-i386.exe'{$else}'Tutorial-i386.exe'{$endif}, false);
  end;

  shellexecute(0, 'open', pchar(debloat_engine_dir+{$ifdef altname}'rtmtutorial-i386.exe'{$else}'Tutorial-i386.exe'{$endif}), nil, nil, sw_show);
end;

procedure TMainForm.mi_fl_find_what_accesses_click(Sender: TObject);
var
  address: ptrUint;
  res: word;
begin
  if foundlist3.Selected <> nil then
  begin
    address := foundlist.GetAddress(foundlist3.Selected.index);
    if (not startdebuggerifneeded) then
      exit;

    DebuggerThread.find_what_accesses(address, memscan.Getbinarysize div 8);
  end;
end;

procedure TMainForm.mi_fl_find_what_writes_click(Sender: TObject);
var
  address: ptrUint;
  extra: dword;
  res: word;
begin
  if foundlist3.Selected <> nil then
  begin
    address := foundlist.GetAddress(foundlist3.Selected.index);
    if (not startdebuggerifneeded) then
      exit;

    DebuggerThread.find_what_writes(address, memscan.Getbinarysize div 8);
  end;

end;

procedure TMainForm.mi_save_file_click(Sender: TObject);
begin
  {$ifdef windows}
  if Processwindow = nil then
    ProcessWindow := t_process_window.Create(application);

  if ProcessWindow.open_dialog2.Execute then
    Filehandler.CommitChanges(ProcessWindow.open_dialog2.filename);
  {$endif}
end;

procedure TMainForm.mi_change_value_back_click(Sender: TObject);
var
  _currently_selected_saved_resultname: string;
  s: tstringlist;
  i: integer;
  a: ptruint;
  p: pointer;

  bytesize: integer;
  x: ptruint;

  savedscan: t_saved_scan_handler;
begin
  if memscan = nil then exit;
  if previous_result_list.count = 0 then exit;
  if get_var_type in [vt_binary, vt_byte_array, vt_all, vt_grouped] then exit;

  bytesize := memscan.Getbinarysize div 8;
  if bytesize = 0 then exit;

  s := tstringlist.create();

  memscan.getsavedresults(s);
  s.insert(0, 'Last Scan');

  i := show_selection_list(self, rs_previous_value_list, rs_select_the_saved_result, s, currently_selected_saved_resultname);
  s.free;
  if i = -1 then exit;
  if i = 0 then currently_selected_saved_resultname := 'TMP';

  savedscan := t_saved_scan_handler.create(memscan.get_scan_folder, currently_selected_saved_resultname);
  savedscan.memscan := memscan;
  savedscan.allow_not_found := true;
  savedscan.allow_random_access := true;

  try
    {$ifdef darwin}
    a := foundlist.GetAddress(foundlist3.Selected.index);
    p := savedscan.getpointertoaddress(a, memscan.VarType, memscan.CustomType);

    if p <> nil then
      WriteProcessMemory(processhandle, pointer(a), p, bytesize, x);

    {$endif}

    for i := 0 to foundlist3.items.Count-1 do
    begin
      if foundlist3.Items[i].Selected then
      begin
        a := foundlist.GetAddress(i);
        p := savedscan.getpointertoaddress(a, memscan.VarType, memscan.CustomType);

        if p <> nil then
          WriteProcessMemory(processhandle, pointer(a), p, bytesize, x);
      end;
    end;
  finally
    savedscan.free;
  end;
end;

procedure TMainForm.mi_change_value_click(Sender: TObject);
var
  a:ptruint;
  extra: dword;
  value, newvalue: string;
  i: integer;
  vt: t_variable_type;
  customtype: t_custom_type;
begin
  customtype := nil;
  if foundlist3.Selected <> nil then
  begin
    foundlist.GetAddress(foundlist3.Selected.index, extra, Value);

    if InputQuery(rs_change_value, rs_give_the_new_value_for_the_selected_address_es, value) then
    begin
      newvalue := value;

      if foundlist.vartype = vt_all then
      begin
        if extra<$1000 then
        begin
          vt := t_variable_type(extra);
        end
        else
        begin
          vt := vt_custom;
          customtype := t_custom_type(custom_types[extra-$1000]);
        end;
      end
      else
      begin
        vt := foundlist.vartype;
        if vt = vt_custom then
          customtype := foundlist.CustomType;
      end;

      if (vt = vtString) and (cb_unicode.checked) then
        vt := vtUnicodeString;

      for i := 0 to foundlist3.items.Count-1 do
      begin
        if foundlist3.Items[i].Selected then
        begin
          a := foundlist.GetAddress(i, extra, Value);

          parse_string_and_write_to_address(newvalue, a, vt, foundlist.is_hexadecimal, customtype);
        end;

      end;

    end;

  end;

end;

var
  _us: string;

var
  advapi: thandle;
  tu: unicodestring;

procedure TMainForm.d3dclicktest(_overlayid: integer; x, y: integer);
var
  w, h: integer;
begin
  {$ifdef windows}
  w := d3d_hook.getwidth;
  h := d3d_hook.getheight;

  ShowMessage(rs_overlay + IntToStr(_overlayid) + rs_was_clicked_at_positon +
    IntToStr(x) + ',' + IntToStr(y) + rsWidth + IntToStr(w) + rsHeight + IntToStr(h));
  {$endif}
end;

procedure TMainForm.browsethismemoryregioninthedisassembler1_click(Sender: TObject);
var
  a, b: dword;
  s: string;
begin
  if (foundlist3.ItemIndex <> -1) then
  begin
    memory_browser.disassemblerview.selected_address :=
      foundlist.GetAddress(foundlist3.ItemIndex, b, s);
    memory_browser.Show;
  end;
end;

procedure t_auto_attach_thread.autoattachcheck;
begin
  MainForm.autoattachcheck(current_process_list);
end;

constructor t_auto_attach_thread.Create(CreateSuspended: boolean);
begin
  Interval := 2000;
  current_process_list := TStringList.Create;
  inherited Create(CreateSuspended);
end;

procedure t_auto_attach_thread.Execute;
begin
  while not terminated do
  begin
    if ((MainForm.autoattachlist = nil) or (form_settings = nil) or (MainForm.extraautoattachlist = nil)) or
       ((MainForm.autoattachlist.Count+MainForm.extraautoattachlist.Count)<1) or
       ((not form_settings.cb_always_auto_attach.Checked) and ((processhandle <> 0) or (processid <> 0))) then
    begin
      sleep(Interval);
      continue;
    end;

    getprocesslist(current_process_list, false, true);
    synchronize(@autoattachcheck);
    sleep(Interval);
  end;
end;

procedure TMainForm.autoattachcheck(pl: TStringList = nil);
var
  i, j, k: integer;
  newPID: dword;
  a: string;
  p: string;

  oldpid: dword;
  oldphandle: thandle;
  attachlist: TStringList;
begin
  attachlist := TStringList.Create;
  try
    attachlist.AddStrings(autoattachlist);
    attachlist.AddStrings(extraautoattachlist);

    if attachlist.Count > 0 then
    begin
      if pl = nil then
      begin
        pl := TStringList.Create;
        getprocesslist(pl, false, true);
      end;

      try
        for i := 0 to attachlist.Count - 1 do
        begin
          a := uppercase(trim(attachlist.Strings[i]));
          for j := pl.Count - 1 downto 0 do
          begin

            p := uppercase(pl.strings[j]);
            if pos(a, p) = 10 then
            begin
              p := '$' + copy(p, 1, 8);
              val(p, newPID, k);
              if k = 0 then
              begin
                if ProcessHandler.processid = newPID then
                  exit;

                if newPID = GetCurrentProcessId then
                  continue;

                openprocess_prologue;

                oldpid := ProcessHandler.processid;
                oldphandle := processhandler.processhandle;

                ProcessHandler.processid := newPID;
                unpause;
                detach_if_possible;

                MainForm.ProcessLabel.Caption := pl.strings[j];
                Open_Process;
                enable_gui(False);

                open_process_epilogue('', oldpid, oldphandle, True);

                symhandler.reinitialize;
                reinterpret_addresses;
                exit;
              end;
            end;
          end;

        end;

      finally
        clean_process_list(pl);
      end;

    end;

  finally
    attachlist.Free;
  end;
end;

procedure TMainForm.auto_attach_timer_timer(Sender: TObject);
begin
  if (autoattachlist = nil) or (form_settings = nil) or (extraautoattachlist = nil) then
    exit;

  if (not form_settings.cb_always_auto_attach.Checked) and
    ((processhandle <> 0) or (processid <> 0)) then
    exit;

  autoattachcheck;
end;

procedure TMainForm.btnFirstClick(Sender: TObject);
var
  svalue2: string;
  percentage: boolean;
  fastscanmethod: t_fast_scan_method;
begin
  {$ifdef windows}
  if aprilfools then decrease_cheat_e_coin_count;

  QueryPerformanceCounter(scantimestart);
  {$endif}

  cleanup_previous_results;

  if (memscan = nil) or (foundlist = nil) then raise exception.create(rs_unable_to_scan_fix_your_scan_settings);

  foundlist.Deinitialize;

  if cbpercentage <> nil then
    percentage := cbpercentage.Checked
  else
    percentage := False;

  if btnFirst.tag = 0 then
  begin

    ProgressBar.min := 0;
    ProgressBar.max := 1000;
    ProgressBar.position := 0;

    if scanvalue2 <> nil then
      svalue2 := scanvalue2.Text
    else
      svalue2 := '';

    last_scan_type := scantype.ItemIndex;

    if cb_pause_while_scanning.Checked then
    begin
      advanced_options.Pausebutton.down := True;
      advanced_options.Pausebutton.Click;
    end;

    case cb_writable.State of
      cbUnchecked: memscan.scan_writable := scan_exclude;
      cbChecked: memscan.scan_writable := scan_include;
      cbGrayed: memscan.scan_writable := scan_dont_care;
    end;

    case cb_executable.State of
      cbUnchecked: memscan.scan_executable := scan_exclude;
      cbChecked: memscan.scan_executable := scan_include;
      cbGrayed: memscan.scan_executable := scan_dont_care;
    end;

    case cb_copy_on_write.State of
      cbUnchecked: memscan.scan_copy_on_write := scan_exclude;
      cbChecked: memscan.scan_copy_on_write := scan_include;
      cbGrayed: memscan.scan_copy_on_write := scan_dont_care;
    end;

    {$ifdef darwin}
    case cbDirty.state of
      cbUnchecked: memscan.scan_dirty := scan_exclude;
      cbChecked: memscan.scan_dirty := scan_include;
      cbGrayed: memscan.scan_dirty := scan_dont_care;
    end;
    {$endif}

    if cb_fast_scan.Checked then
    begin
      if rb_fsm_aligned.Checked then
        fastscanmethod := fsm_aligned
      else
        fastscanmethod := fsm_last_digits;
    end
    else
      fastscanmethod := fsm_not_aligned;

    memscan.floatscan_without_exponents := cb_float_simple.checked;
    memscan.inverse_scan := cb_not.Checked and cb_not.Visible;

    memscan.codePage := cbCodePage.checked;
    if ScanTabList <> nil then
      ScanTabList.Enabled := False;

    memscan.lua_formula := cb_lua_formula.visible and cb_lua_formula.checked;
    memscan.new_lua_state := cb_new_lua_state.Checked;
    memscan.busyform_is_modal := true;
    memscan.working_set_only := (getConnection = nil) and cb_present_memory_only.checked;

    memscan.first_scan(get_scan_type2, get_var_type2, roundingtype,
      scanvalue.Text, svalue2, scanStart, scanStop,
      cb_hexadecimal.Checked, rb_dec.Checked, cb_unicode.Checked, cb_case_sensitive.Checked, fastscanmethod, edt_alignment.Text,
      t_custom_type(vartype.items.objects[vartype.ItemIndex]));

    disable_gui;

    spawn_cancel_button;

  end
  else if btnFirst.tag = 2 then
  begin
    btnFirst.Tag := 0;
    do_new_scan;
    memscan.newscan;
  end;
end;

procedure TMainForm.mem_scan_start(sender: TObject);
begin
  foundlist.Deinitialize;
  cleanup_previous_results;
end;

procedure TMainForm.mem_scan_done(sender: TObject);
var
  i: integer;
  _canceled: boolean;
  actuallyshown: double;
  error: boolean;
  _previous: string;

  c: qword;

  scantime: qword;
begin
  {$ifdef windows}
  QueryPerformanceCounter(scantimefinish);

  scantime := scantimefinish-scantimestart;

  {$ifdef SCANPERF}
  if ssCtrl in GetKeyShiftState then
    showmessage(inttostr(scantime));
  {$endif}
  {$endif}

  if ScanTabList <> nil then
    ScanTabList.Enabled := True;

  i := 0;
  _canceled := False;

  btnFirst.Tag := 2;
  btnFirst.Caption := rs_scan;
  btnNext.tag := 0;
  ProgressBar.Position := 0;

  error := t_mem_scan(sender).hasError;

  if t_mem_scan(sender).hasError then
  begin
    error := true;
    messagedlg(Format(rs_scan_error, [memscan.get_error_string]), mtError, [mbOK], 0);
  end
  else
    error := false;

  enable_gui(memscan.last_scan_type = st_next_scan);
  destroy_cancel_button;

  foundlist.Initialize(get_var_type, memscan.Getbinarysize, cb_hexadecimal.Checked,
    form_settings.cb_show_as_signed.Checked, not rb_bit.Checked, cb_unicode.Checked,
    t_custom_type(VarType.items.objects[vartype.ItemIndex]));

  c := memscan.get_found_count;
  foundcount := c;

  cleanup_previous_results;

  if not compare_to_saved_scan then
    _previous := 'TMP'
  else
    _previous := currently_selected_saved_resultname;

  reload_previous_results;
  for i := 0 to previous_result_list.count-1 do
    if t_saved_scan_handler(previous_result_list[i]).name = _previous then
      ActivePreviousResultColumn := i+2;

  if (foundlist3.items.Count <> foundcount) and (not foundlist.is_unknown_initial_value) then
  begin
    actuallyshown := foundlist3.items.Count;
    foundcountlabel.Caption := foundcountlabel.Caption + ' (' + rs_shown +
      ': ' + Format('%.0n', [actuallyshown]) + ')';
  end;

  if memscan.last_scan_type = st_first_scan then
  begin
    set_gb_scan_options_enabled(False);

    vartype.Enabled := False;
    btn_next_scan.Enabled := True;
    btn_new_scan.Caption := str_new_scan;
  end;

  ProgressBar.Position := 0;
  update_foundlisttimer.Enabled := True;

  Scantype.ItemIndex := last_scan_type;
  update_scan_type;

  if cbpercentage <> nil then
    cb_percentage_on_change(cbpercentage);

  scan_epilogue(_canceled);

  if error and (memscan.last_scan_type = st_first_scan) then
    btn_new_scan.Click;

  if (get_scan_type = so_unchanged) and cb_repeat_until_stopped.visible and cb_repeat_until_stopped.checked then
  begin
    if repeatDelay <> 0 then
    begin
      if repeatScanTimer <> nil then
        freeandnil(repeatscantimer);

      repeatScanTimer := TTimer.create(self);
      repeatscantimer.interval := repeatdelay;
      repeatscantimer.OnTimer := @repeat_scan_timer_timer;

    end
    else
      btnNext.Click;
  end
  else
    beep;

end;

procedure TMainForm.repeat_scan_timer_timer(sender: TObject);
begin
  freeandnil(repeatscantimer);
  if cb_repeat_until_stopped.visible and cb_repeat_until_stopped.checked and (get_scan_type = so_unchanged) then
    btnNext.click;
end;

procedure TMainForm.CancelbuttonClick(Sender: TObject);
begin
  if cancelbutton.tag = 0 then
  begin
    cancelbutton.Caption := rs_terminating_scan;
    cancelbutton.Enabled := False;
    cancelbutton.Tag := 1;
    cancelbutton.Hint := rs_this_button_will_force_cancel_a_scan_expect_memory_leaks;
    cancelbutton.ParentShowHint := False;
    cancelbutton.ShowHint := True;
    memscan.terminate_scan(False);

    cancelbuttonenabler.Enabled := False;
    cancelbuttonenabler.interval := 8000;
    cancelbuttonenabler.tag := 1;
    cancelbuttonenabler.Enabled := True;
  end
  else
  begin
    memscan.terminate_scan(True);
  end;
end;

procedure TMainForm.cancelbuttonenabler_interval(Sender: TObject);
begin
  if cancelbutton <> nil then
    cancelbutton.Enabled := True;

  if cancelbutton.Tag = 1 then
    cancelbutton.Caption := rs_force_termination;
  TTimer(Sender).Enabled := False;
end;

procedure TMainForm.btnNextClick(Sender: TObject);
var
  svalue2: string;
  estimateddiskspaceneeded: qword;
  diskspacefree, totaldiskspace: int64;
  {$ifdef windows}
  totaldiskspacefree: LARGE_INTEGER;{$endif}
  percentage: boolean;
begin
  {$ifdef windows}
  if aprilfools then decrease_cheat_e_coin_count;
  {$endif}

  if cbpercentage <> nil then
    percentage := cbPercentage.Checked
  else
    percentage := False;

  if cb_pause_while_scanning.Checked then
  begin
    advanced_options.Pausebutton.down := True;
    advanced_options.Pausebutton.Click;
  end;

  ProgressBar.min := 0;
  ProgressBar.max := 1000;
  ProgressBar.position := 0;

  if scanvalue2 <> nil then
    svalue2 := scanvalue2.Text
  else
    svalue2 := '';

  last_scan_type := scantype.ItemIndex;

  memscan.floatscan_without_exponents := cb_float_simple.checked;
  memscan.inverse_scan := cb_not.Checked and cb_not.Visible;
  memscan.codePage := cbCodePage.checked;
  memscan.lua_formula := cb_lua_formula.visible and cb_lua_formula.checked;
  memscan.new_lua_state := cb_new_lua_state.checked;

  memscan.busyform_is_modal := not ((get_scan_type = so_unchanged) and cb_repeat_until_stopped.checked);

  if ScanTabList <> nil then
    ScanTabList.Enabled := False;

  memscan.next_scan(get_scan_type2, roundingtype, scanvalue.Text,
    svalue2, cb_hexadecimal.Checked, rb_dec.Checked,
    cb_unicode.Checked, cb_case_sensitive.Checked, percentage, compare_to_saved_scan,
    currently_selected_saved_resultname);
  disable_gui;
  spawn_cancel_button;
end;

procedure TMainForm.scan_epilogue(canceled: boolean);
var
  vtype: t_variable_type;
  i: integer;
  bytes: tbytes;
begin

  vtype := get_var_type;
  if not canceled then
  begin
    case vtype of
      vt_binary: i := memscan.getbinarysize;
      vtString: i := length(scanvalue.Text);
      vt_byte_array:
      begin
        setlength(bytes, 0);
        try
          convert_string_to_bytes(scanvalue.Text, cb_hexadecimal.Checked, bytes);
          i := length(bytes);
        except
          i := 1;
        end;
        setlength(bytes, 0);
      end;
    end;
    foundlist.Initialize(vtype, i, cb_hexadecimal.Checked,
      form_settings.cb_show_as_signed.Checked, not rb_bit.Checked, cb_unicode.Checked,
      memscan.CustomType);
  end
  else
    foundlist.Initialize(vtype, memscan.CustomType);

  try
    if not cb_repeat_until_stopped.checked then
    begin

      if scanvalue.Visible and scanvalue.Enabled then
      begin
        scanvalue.SetFocus;
        scanvalue.SelectAll;
      end
      else
      if not canceled then
      begin
        btn_next_scan.SetFocus;
      end;

    end;
  except

  end;

  if cb_pause_while_scanning.Checked then
  begin
    advanced_options.Pausebutton.down := False;
    advanced_options.Pausebutton.Click;
  end;

end;

procedure TMainForm.FormDestroy(Sender: TObject);
var
  i: integer;
  oldscanstate: p_scan_state;
  x: array of integer;
  reg: tregistry;
begin

  if flash_process_button <> nil then
  begin
    flash_process_button.Terminate;
    flash_process_button.WaitFor;
    flash_process_button.Free;
  end;

  if freeze_thread <> nil then
  begin
    freeze_thread.Terminate;
    freeze_thread.WaitFor;
    freeandnil(freeze_thread);
  end;

  setlength(x, 7);
  x[0] := addresslist.headers.Sections[0].Width;
  x[1] := addresslist.headers.Sections[1].Width;
  x[2] := addresslist.headers.Sections[2].Width;
  x[3] := addresslist.headers.Sections[3].Width;
  x[4] := addresslist.headers.Sections[4].Width;
  x[5] := panel5.Height;
  x[6] := foundlist3.columns[0].Width;

  saveformposition(self, x);

  if foundlist <> nil then
    foundlist.Deinitialize;

  if addresslist <> nil then
    FreeAndNil(addresslist);

  if scantablist = nil then
    if memscan <> nil then
      FreeAndNil(memscan);

  if scantablist <> nil then
  begin
    for i := 0 to scantablist.Count - 1 do
    begin
      if scantablist.selected_tab <> i then
      begin
        oldscanstate := scantablist.TabData[i];
        freeandnil(oldscanstate^.foundlist);
        freeandnil(oldscanstate^.memscan);
        freememandnil(oldscanstate);
      end;
    end;
    FreeAndNil(scantablist);
  end;

end;

procedure TMainForm.tb_speed_change(Sender: TObject);
var
  x: integer;
  y: single;
begin
  x := tb_speed.position;
  case x of
    0: y := 0;
    1: y := 0.25;
    2: y := 0.5;
    3: y := 1;
    4: y := 2;
    5: y := 5;
    6: y := 10;
    7: y := 20;
    8: y := 50;
    9: y := 100;
    10: y := 200;
    11: y := 500;
    else
      y := 1;
  end;

  if x >= 3 then
    edit_sh2.Text := format('%.0f', [y])
  else
  if x >= 2 then
    edit_sh2.Text := format('%.1f', [y])
  else
  if x<2 then
    edit_sh2.Text := format('%.2f', [y]);
end;

procedure TMainForm.btn_set_speedhack2_click(Sender: TObject);
var
  newspeed: single;
  fs: Tformatsettings;
  error: boolean;
begin
  error := False;
  try
    newspeed := StrToFloat(edit_sh2.Text);
  except
    fs := DefaultFormatSettings;
    try
      newspeed := StrToFloat(edit_sh2.Text, fs);
    except
      error := True;
    end;
  end;

  if error or IsInfinite(newspeed) or IsNan(newspeed) then
    raise Exception.Create(Format(rs_is_not_a_valid_speed, [edit_sh2.Text]));

  if speedHack <> nil then
  begin
    {$ifdef windows}
    if speedhack.processid <> processid then
    begin
      FreeAndNil(speedhack);
      speedhack := t_speedhack.Create;
    end;
    {$endif}

    speedhack.setSpeed(newspeed);
  end;
end;

procedure TMainForm.cb_speedhack_change(Sender: TObject);
var ss: TShiftState;
begin
  if cb_speedhack.Checked then
  begin
    try
      if speedhack <> nil then
        FreeAndNil(speedhack);

      speedhack := t_speedhack.Create;
    except
      on e: Exception do
      begin

        cb_speedhack.Checked := False;
        MessageDlg(e.message, mtError, [mbok], 0);
      end;
    end;
  end
  else
  begin
    if speedhack <> nil then
      FreeAndNil(speedhack);
  end;

  panel14.Visible := cb_speedhack.Checked;
end;

procedure TMainForm.process1_click(Sender: TObject);

var
  sl: TStringList;
  mi: array of TMenuItem;
  currentmi: t_menu_item_extra;
  i, j: integer;

  tempicon: Graphics.TIcon;
  tempp: tpicture;
  p: integer;

begin

  sl := TStringList.Create;

  try
    GetProcessList(sl);
    for i := process1.Count - 1 downto 3 do
      process1.Items[i].Free;

    setlength(mi, sl.Count);
    for i := 0 to sl.Count - 1 do
    begin
      j := sl.Count - 1 - i;
      currentmi := t_menu_item_extra.Create(self);
      currentmi.Caption := sl[i];
      {$ifdef windows}
      currentmi.default := dword(ptrUint(p_process_list_info(sl.Objects[i])^.processid)) = ProcessID;
      currentmi.Data := pointer(ptrUint(p_process_list_info(sl.Objects[i])^.processid));
      {$else}
      if TryStrToInt('$'+copy(sl[i], 1, pos('-', sl[i])), p) then
      begin
        currentmi.Data := pointer(p);
        currentmi.default := p = processid;
      end;
      {$endif}

      currentmi.OnClick := @process_item_click;

      {$IFDEF WINDOWS}
      if p_process_list_info(sl.Objects[i])^.process_icon > 0 then
      begin
        tempicon := Graphics.TIcon.Create;
        tempicon.handle := p_process_list_info(sl.Objects[i])^.process_icon;

        tempp := TPicture.create;
        tempp.Icon := tempicon;
        currentmi.Bitmap := tempp.bitmap;

        tempp.free;
        tempicon.free;
      end
      else
      {$ENDIF}
        currentmi.ImageIndex := -1;

      mi[j] := currentmi;
      process1.Add(currentmi);
    end;

  finally
    clean_process_list(sl);
    sl.Free;
  end;

end;

procedure TMainForm.process_item_click(Sender: TObject);
var
  pid: dword;
  oldprocess: Dword;
  oldprocesshandle: thandle;
  oldprocessname: string;
begin

  if openprocess_prologue then
  begin
    oldprocessname := copy(mainform.ProcessLabel.Caption, pos(
      '-', mainform.ProcessLabel.Caption) + 1, length(mainform.ProcessLabel.Caption));
    oldprocess := processID;
    oldprocesshandle := processhandle;
    if (Sender is t_menu_item_extra) then
    begin
      pid := dword(ptrUint(t_menu_item_extra(Sender).Data));

      unpause;
      detach_if_possible;

      with t_process_window.Create(self) do
      begin
        pwop(inttohex(pid, 8));
        ProcessLabel.Caption := t_menu_item_extra(Sender).Caption;
        Free;
      end;

      open_process_epilogue(oldprocessname, oldprocess, oldprocesshandle);

    end;
  end;
end;

procedure TMainForm.mi_about_click(Sender: TObject);
begin
  About := TAbout.Create(self);
  About.showmodal;
end;

procedure TMainForm.create_process1_click(Sender: TObject);
var
  x: dword;
  oldprocess: Dword;
  oldprocesshandle: thandle;
  oldprocessname: string;
begin
  if openprocess_prologue then
  begin

    oldprocessname := copy(mainform.ProcessLabel.Caption, pos(
      '-', mainform.ProcessLabel.Caption) + 1, length(mainform.ProcessLabel.Caption));
    oldprocess := processID;
    oldprocesshandle := processhandle;
    with t_process_window.Create(self) do
    begin
      mi_create_process.Click;
      Free;
    end;

    if processid <> oldprocess then
      open_process_epilogue(oldprocessname, oldprocess, oldprocesshandle);

  end;
end;

procedure TMainForm.helpindex1_click(Sender: TObject);
begin
  ShellExecute(0, 'open', 'https://wiki.debloatengine.org/index.php', nil, nil, SW_SHOW);
end;

procedure TMainForm.new1_click(Sender: TObject);
begin
  if MessageDlg(rs_are_you_sure_you_want_to_erase_the_data_in_the_current_table,
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    clearlist;
end;

procedure TMainForm.ClearList;
begin
  Comments.Memo1.Clear;
  comments.Memo1.Lines.Add(str_info_about_table);
  advanced_options.clear;
  addresslist.Clear;
end;

procedure TMainForm.clear_recent_files(Sender:TObject);
begin
  if MessageDlg(rs_are_you_sure, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    recentfiles.Clear;
    cereg.writeStrings('Recent Files', recentfiles);
  end;
end;

procedure TMainForm.recent_files_click(Sender:TObject);
var filename: string;
begin
  if check_if_saved then
  begin
    filename := RecentFiles[tmenuitem(sender).Tag];
    load_table(filename, false);
    SaveDialog1.FileName := filename;
    OpenDialog1.FileName := filename;
    recent_files_update(filename);
  end;
end;

procedure TMainForm.file1_click(Sender: TObject);
var
  i: integer;
  m: TMenuItem;
begin
  mi_save_scanresults.Enabled := memscan.nextscan_count > 0;
  mi_load_recent.Visible := RecentFiles.Count>0;

  mi_load_recent.Clear;
  for i := 0 to RecentFiles.count-1 do
  begin
    m := tmenuitem.Create(mi_load_recent);
    m.Caption := RecentFiles[i];
    m.OnClick := @recent_files_click;
    m.tag := i;

    mi_load_recent.Add(m);
  end;

  m := tmenuitem.Create(mi_load_recent);
  m.Caption := '-';
  mi_load_recent.Add(m);

  m := tmenuitem.Create(mi_load_recent);
  m.Name := 'miEmptyRecentFilesList';
  m.Caption := rs_clear_recent_files;
  m.OnClick := @clear_recent_files;
  mi_load_recent.Add(m);

  mi_delete_saved_scan_results.visible := memscan.saved_scan_count>0;
end;

procedure TMainForm.act_open_processlist_execute(Sender: TObject);
begin
  sb_open_process.Click;
end;

procedure TMainForm.type1_click(Sender: TObject);
begin
  addresslist.doTypeChange;
end;

procedure TMainForm.do_groupconfig_button_click(sender: tobject);
var gcf: tfrm_group_scan_algoritm_generator;
begin
  gcf := tfrm_group_scan_algoritm_generator.create(self);
  try
    gcf.parseParameters(scanvalue.text);
  except
    on e:exception do
    begin
      MessageDlg(e.message, mtError, [mbok], 0);
      exit;
    end;
  end;

  if gcf.showmodal = mrok then
    scanvalue.text := gcf.getparameters;

  gcf.free;
end;

function TMainForm.get_scan_type2: t_scan_option;
begin
  result := get_scan_type;
end;

function TMainForm.get_scan_type: t_scan_option;
begin
  result := so_exact_value;
  begin
    if not (get_var_type in [vt_binary, vtString, vt_byte_array]) then
    begin
      if not btn_next_scan.enabled then
      begin
        case scantype.ItemIndex of
          0: result := so_exact_value;
          1: result := so_bigger_than;
          2: result := so_smaller_than;
          3: result := so_value_between;
          4: result := so_unknown_value;
        end;
      end
      else
      begin
        case scantype.itemindex of
          0: result := so_exact_value;
          1: result := so_bigger_than;
          2: result := so_smaller_than;
          3: result := so_value_between;
          4: result := so_increased_value;
          5: result := so_increased_value_by;
          6: result := so_decreased_value;
          7: result := so_decreased_value_by;
          8: result := so_changed;
          9: result := so_unchanged;
          10: result := so_forgot;
        end;
      end;
    end;
  end;
end;

function TMainForm.get_var_type2: t_variable_type;
begin
  result := get_var_type;

end;

function TMainForm.get_var_type: t_variable_type;
begin
  case VarType.ItemIndex of
    VARTYPE_INDEX_BINARY: result := vt_binary;
    VARTYPE_INDEX_BYTE: result := vt_byte;
    VARTYPE_INDEX_WORD: result := vt_word;
    VARTYPE_INDEX_DWORD: result := vt_dword;
    VARTYPE_INDEX_QWORD: result := vtQword;
    VARTYPE_INDEX_SINGLE: result := vt_single;
    VARTYPE_INDEX_DOUBLE: result := vt_double;
    VARTYPE_INDEX_TEXT: result := vtString;
    VARTYPE_INDEX_AOB: result := vt_byte_array;
    VARTYPE_INDEX_ALL: result := vt_all;
    VARTYPE_INDEX_GROUPED: result := vt_grouped;
    else
      result := vt_custom;
  end;
end;

procedure TMainForm.set_var_type(vt: t_variable_type);
begin
  if vartype.enabled then
  begin
    case vt of
      vt_binary: vartype.itemindex := VARTYPE_INDEX_BINARY;
      vt_byte: vartype.itemindex := VARTYPE_INDEX_BYTE;
      vt_word: vartype.itemindex := VARTYPE_INDEX_WORD;
      vt_dword: vartype.itemindex := VARTYPE_INDEX_DWORD;
      vtQword: vartype.itemindex := VARTYPE_INDEX_QWORD;
      vt_single: vartype.itemindex := VARTYPE_INDEX_SINGLE;
      vt_double: vartype.itemindex := VARTYPE_INDEX_DOUBLE;
      vtString: vartype.itemindex := VARTYPE_INDEX_TEXT;
      vt_byte_array: vartype.itemindex := VARTYPE_INDEX_AOB;
      vt_all: vartype.itemindex := VARTYPE_INDEX_ALL;
      vt_grouped: vartype.itemindex := VARTYPE_INDEX_GROUPED;
    end;

    vartype.OnChange(vartype);
  end;
end;

procedure TMainForm.memscan_gui_update(sender: TObject; total_addresses_to_scan: qword; currently_scanned: qword; foundcount: qword);
begin
  self.foundcount := foundcount;
end;

procedure TMainForm.bounds_update(sender: TObject);
var newminheight: integer;
begin
  newminheight := gb_scan_options.top + gb_scan_options.Height + max(speedbutton2.Height, btn_add_address_manually.height) + 10;

  if newminheight <> panel5.Constraints.MinHeight then
  begin
    gb_scan_options.OnChangeBounds := nil;
    panel5.Constraints.MinHeight := gb_scan_options.top + gb_scan_options.Height + max(speedbutton2.Height, btn_add_address_manually.height) + 10;
    gb_scan_options.OnChangeBounds := @gb_scan_options_change_bounds;
  end;

  boundsupdater.enabled := false;
end;

procedure TMainForm.spawn_bounds_updater;
begin
  if boundsupdater = nil then
  begin
    boundsupdater := TTimer.Create(self);
    boundsupdater.Interval := 500;
    boundsupdater.OnTimer := @bounds_update;
    boundsupdater.Enabled := false;
  end;

  if not boundsupdater.enabled then
    boundsupdater.enabled := true;
end;

procedure TMainForm.reload_previous_results;
var
  l: tstringlist;
  i: integer;
  c: TListColumn;
  ssh: t_saved_scan_handler;

  oldsizes: array of integer;
begin
  oldsizes := [];
  l := nil;
  setlength(oldsizes, foundlist3.ColumnCount);
  for i := 0 to foundlist3.columncount-1 do
    oldsizes[i] := foundlist3.columns[i].Width;

  foundlist3.BeginUpdate;
  try
    cleanup_previous_results;
    if get_var_type in [vt_grouped, vtString, vtUnicodeString, vt_byte_array] then exit;

    l := tstringlist.create;

    c := foundlist3.Columns.Add;
    c.caption := rs_previous;
    if c.index = f_active_previous_result_column then
      c.tag := foundlist_colors.compare_to_header_color;

    c.visible := (c.index >= 2) and mi_show_previous_value.checked and ((not mi_only_show_current_compare_to_column.Checked) or (c.index = f_active_previous_result_column));

    try
      ssh := t_saved_scan_handler.create(memscan.get_scan_folder, 'TMP');
    except
      exit;
    end;
    ssh.memscan := memscan;
    ssh.allow_not_found := true;
    ssh.allow_random_access := true;
    previous_result_list.add(ssh);

    memscan.getsavedresults(l);

    for i := l.count-1 downto 0 do
    begin
      c := foundlist3.Columns.Add;
      c.caption := l[i];
      if c.index = f_active_previous_result_column then
        c.tag := foundlist_colors.compare_to_header_color;

      c.visible := (c.index >= 2) and mi_show_previous_value.checked and ((not mi_only_show_current_compare_to_column.Checked) or (c.index = f_active_previous_result_column));

      ssh := t_saved_scan_handler.create(memscan.get_scan_folder, l[i], true);
      ssh.memscan := memscan;
      ssh.allow_not_found := true;
      ssh.allow_random_access := true;

      previous_result_list.Add(ssh);
    end;
  finally

    if l <> nil then
      freemem(l);

    if foundlist3.ColumnCount = length(oldsizes) then
    begin
      for i := 0 to length(oldsizes)-1 do
        foundlist3.Column[i].Width := oldsizes[i];
    end
    else
      panel5_resize(nil);

    foundlist3.EndUpdate;
  end;

end;

procedure TMainForm.cleanup_previous_results;
var i: integer;
begin
  foundlist3.BeginUpdate;
  for i := 0 to previous_result_list.Count-1 do
  begin
    if previous_result_list[i] <> nil then
      t_saved_scan_handler(previous_result_list[i]).free;
  end;

  previous_result_list.Clear;

  while foundlist3.Columns.count>2 do
    foundlist3.Columns.Delete(2);

  foundlist3.EndUpdate;
end;

procedure TMainForm.set_active_previous_result_column(c: integer);
var
  i: integer;
  {$ifdef darwin}
  s: string;
  {$endif}
begin
  if inside_set_active_previous_result then exit;

  inside_set_active_previous_result := true;

  cb_compare_to_saved_scan.OnChange := nil;

  if (c >= 2) and (c<foundlist3.ColumnCount) then
  begin
    for i := 2 to foundlist3.ColumnCount-1 do
    begin
      foundlist3.Column[i].Tag := 0;

      {$ifdef darwin}
      s := foundlist3.Column[i].caption;
      foundlist3.Column[i].caption := s.DeQuotedString('*');
      {$endif}

      if mi_only_show_current_compare_to_column.Checked then
      begin
        if (i >= 2) then
          foundlist3.Columns[i].Visible := (i = c) and mi_show_previous_value.checked;

      end
      else
        foundlist3.Columns[i].Visible := (i >= 2) and mi_show_previous_value.checked;

    end;

    f_active_previous_result_column := c;

    if not mi_only_show_current_compare_to_column.Checked then
    begin
      foundlist3.Column[c].tag := foundlist_colors.compare_to_header_color;

      {$ifdef darwin}
      s := foundlist3.Column[c].caption;

      foundlist3.Column[c].caption := s.QuotedString('*');
      {$endif}
    end;

    if (c-2)<previous_result_list.count then
      currently_selected_saved_resultname := t_saved_scan_handler(previous_result_list[c-2]).name;

    if c >= 3 then
    begin
      cb_compare_to_saved_scan.checked := true;
      compare_to_saved_scan := True;
      if previous_result_list.count>2 then
      begin
        lblcompare_to_saved_scan.Visible := true;
        lblcompare_to_saved_scan.Caption := '('+currently_selected_saved_resultname+')';
      end
      else
         lblcompare_to_saved_scan.Visible := false;
    end
    else
    begin
      cb_compare_to_saved_scan.checked := false;
      lblcompare_to_saved_scan.Visible := false;
    end;
  end;

  cb_compare_to_saved_scan.OnChange := @cb_compare_to_saved_scan_change;

  foundlist3.Refresh;
  inside_set_active_previous_result := false;
end;

initialization
  DecimalSeparator := '.';
  ThousandSeparator := ',';

  {$i MainUnit.lrs}

end.

open
