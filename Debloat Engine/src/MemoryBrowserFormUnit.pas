unit MemoryBrowserFormUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  LCLType,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,imagehlp,
  {$endif}
  LCLProc, LCLIntf, Messages, SysUtils, Classes, Graphics,
  Controls, Forms, Dialogs, frmMemoryAllocHandlerUnit, Math, StdCtrls, Spin,
  ExtCtrls, CEFuncProc, symbolhandler, Clipbrd, Menus, plugin, CEDebugger, Assemblerunit,
  disassembler, addressparser, Buttons, Contnrs,
  disassemblerviewunit, PEInfoFunctions, DissectCodeThread, stacktrace2,
  NewKernelHandler, ComCtrls, LResources, byteinterpreter, StrUtils, hexviewunit,
  debughelper, debuggertypedefinitions, frmMemviewPreferencesUnit, registry,
  disassemblerComments, multilineinputqueryunit, frmMemoryViewExUnit,
  LastDisassembleData, ProcessHandlerUnit, commonTypeDefs, binutils,
  fontSaveLoadRegistry, LazFileUtils, ceregistry, frmCR3SwitcherUnit,
  betterControls, ScrollBoxEx, contexthandler, iptlogdisplay
  {$ifdef darwin}, macport, macportdefines{$endif};

type

  t_memory_browser = class(TForm)
    aflabel: TLabel;
    cflabel: TLabel;
    cs_label: TLabel;
    dflabel: TLabel;
    disp_qwords: TMenuItem;
    ds_label: TLabel;
    eax_label: TLabel;
    ebp_label: TLabel;
    ebx_label: TLabel;
    ecx_label: TLabel;
    edi_label: TLabel;
    edx_label: TLabel;
    eip_label: TLabel;
    esi_label: TLabel;
    es_label: TLabel;
    esp_label: TLabel;
    fs_label: TLabel;
    gs_label: TLabel;
    mi_clear_cache: TMenuItem;
    mi_ipt_log: TMenuItem;
    mi_show_relative_disassembler: TMenuItem;
    mi_arch_x86: TMenuItem;
    mi_arch_arm: TMenuItem;
    mi_arch_autodetect: TMenuItem;
    MenuItem4: TMenuItem;
    copy_bytes_and_opcodes_and_comments: TMenuItem;
    MenuItem5: TMenuItem;
    MenuItem6: TMenuItem;
    mi_architecture: TMenuItem;
    mi_cr3_switcher: TMenuItem;
    mi_show_section_addresses: TMenuItem;
    mi_open_in_dissect_data: TMenuItem;
    mi_copy_opcodes_only: TMenuItem;
    mi_undo_last_edit: TMenuItem;
    mi_follow_in_hexview: TMenuItem;
    mi_set_specific_breakpoint: TMenuItem;
    mi_watch_bp_hardware: TMenuItem;
    mi_watch_bp_exception: TMenuItem;
    mi_watch_bpdeengvm: TMenuItem;
    N9: TMenuItem;
    mi_set_breakpoint_sw: TMenuItem;
    mi_set_breakpoint_hw: TMenuItem;
    mi_set_breakpoint_pe: TMenuItem;
    mi_set_breakpoint_deengvm_exec: TMenuItem;
    mv_image_list: TImageList;
    MenuItem1: TMenuItem;
    MenuItem10: TMenuItem;
    mi_search_for_accessible_strings: TMenuItem;
    MenuItem12: TMenuItem;
    MenuItem13: TMenuItem;
    MenuItem14: TMenuItem;
    mi_deengvm_findoutwhataddressesthisinstructionaccesses: TMenuItem;
    Showdebugtoolbar1: TMenuItem;
    mi_copy_addresses_only: TMenuItem;
    mi_hide_toolbar: TMenuItem;
    mi_deengvm_activate_cloak: TMenuItem;
    mi_deengvm_disable_cloak: TMenuItem;
    mi_ultimap: TMenuItem;
    MenuItem15: TMenuItem;
    MenuItem16: TMenuItem;
    MenuItem17: TMenuItem;
    MenuItem18: TMenuItem;
    MenuItem19: TMenuItem;
    mi_load_trace: TMenuItem;
    dispChar: TMenuItem;
    disp_shorts: TMenuItem;
    disp_longs: TMenuItem;
    mi_text_encoding: TMenuItem;
    mi_watch_memory_page_access: TMenuItem;
    mi_set_unset_bookmark: TMenuItem;
    mi_goto_bookmark: TMenuItem;
    mi_user_write_integer: TMenuItem;
    mi_ultimap2: TMenuItem;
    mi_watch_list: TMenuItem;
    mi_stack_trace_sep: TMenuItem;
    mi_compare_structures: TMenuItem;
    mi_code_filter: TMenuItem;
    mi_exception_ignore_list: TMenuItem;
    N19: TMenuItem;
    mi_unexpected_exception_break_never: TMenuItem;
    mi_unexpected_exception_break_always: TMenuItem;
    mi_unexpected_exception_break_if_in_region: TMenuItem;
    mi_exception_region_seperator: TMenuItem;
    mi_exception_region_manage_list: TMenuItem;
    mi_exception_region_auto_add_allocs: TMenuItem;
    mi_break_on_exceptions: TMenuItem;
    mi_run_unhandled: TMenuItem;
    mi_change_protection_rwe: TMenuItem;
    mi_change_protection_re: TMenuItem;
    mi_change_protection_rw: TMenuItem;
    mi_change_protection_r: TMenuItem;
    mi_text_encoding_code_page: TMenuItem;
    mi_sv_copy: TMenuItem;
    mi_show_relative: TMenuItem;
    mi_hv_back: TMenuItem;
    mi_hv_follow: TMenuItem;
    mi_add_ref: TMenuItem;
    mi_text_encoding_utf8: TMenuItem;
    mi_debug_set_address: TMenuItem;
    mi_gnu_assembler: TMenuItem;
    mi_binutils_select: TMenuItem;
    mi_bin_utils: TMenuItem;
    mi_set_bookmark0: TMenuItem;
    mi_goto_bookmark0: TMenuItem;
    mi_set_bookmark1: TMenuItem;
    mi_set_bookmark2: TMenuItem;
    mi_set_bookmark3: TMenuItem;
    mi_set_bookmark4: TMenuItem;
    mi_set_bookmark5: TMenuItem;
    mi_set_bookmark6: TMenuItem;
    mi_set_bookmark7: TMenuItem;
    mi_set_bookmark8: TMenuItem;
    mi_set_bookmark9: TMenuItem;
    mi_goto_bookmark1: TMenuItem;
    mi_goto_bookmark2: TMenuItem;
    mi_goto_bookmark3: TMenuItem;
    mi_goto_bookmark4: TMenuItem;
    mi_goto_bookmark5: TMenuItem;
    mi_goto_bookmark6: TMenuItem;
    mi_goto_bookmark7: TMenuItem;
    mi_goto_bookmark8: TMenuItem;
    mi_goto_bookmark9: TMenuItem;
    mi_text_encoding_ascii: TMenuItem;
    mi_text_encoding16: TMenuItem;
    mi_referenced_functions: TMenuItem;
    mi_user_defined_header: TMenuItem;
    mi_show_indisassembler: TMenuItem;
    mi_show_in_hexview: TMenuItem;
    mi_copy_bytes_only: TMenuItem;
    mi_dissect_data2: TMenuItem;
    mi_pointer_spider: TMenuItem;
    MenuItem9: TMenuItem;
    mi_disassembly32: TMenuItem;
    mi_disassembly64: TMenuItem;
    mi_disassembly_autodetect: TMenuItem;
    mi_disassembler_type: TMenuItem;
    mi_add_ebp: TMenuItem;
    mi_add_esp: TMenuItem;
    mi_find_what_writes: TMenuItem;
    mi_select_current_function: TMenuItem;
    MenuItem3: TMenuItem;
    mi_data_break_point_menu: TMenuItem;
    mi_watch_access: TMenuItem;
    mi_watch_write: TMenuItem;
    MenuItem7: TMenuItem;
    mi_break_and_trace: TMenuItem;
    mi_find_what_accesses: TMenuItem;
    mi_delete_bp: TMenuItem;
    mi_lock: TMenuItem;
    mi_show_difference: TMenuItem;
    mi_userdefined_comment: TMenuItem;
    mi_sep_every4_bytes: TMenuItem;
    mi_sep_every8_bytes: TMenuItem;
    mi_sep_every2_bytes: TMenuItem;
    mi_seperators: TMenuItem;
    mi_conditional_break: TMenuItem;
    mi_text_preferences: TMenuItem;
    mi_lua_engine: TMenuItem;
    mi_paging: TMenuItem;
    mi_debug_events: TMenuItem;
    mi_lock_rowsize: TMenuItem;
    memorypopup: TPopupMenu;
    Goto1: TMenuItem;
    debuggerpopup: TPopupMenu;
    oflabel: TLabel;
    pnl_general_registers: TPanel;
    pnl_extra_registers: TPanel;
    pnl_flags: TPanel;
    pflabel: TLabel;
    pm_registers: TPopupMenu;
    pm_debug_toolbar: TPopupMenu;
    sb_show_floats: TButton;
    sflabel: TLabel;
    ss_label: TLabel;
    Timer2: TTimer;
    Panel1: TPanel;
    Panel4: TPanel;
    mi_replace_with_nops: TMenuItem;
    Gotoaddress1: TMenuItem;
    Search1: TMenuItem;
    Change1: TMenuItem;
    Addthisaddresstothelist1: TMenuItem;
    mi_add_to_the_codelist: TMenuItem;
    N1: TMenuItem;
    N2: TMenuItem;
    Splitter1: TSplitter;
    Panel5: TPanel;
    register_view: TPanel;
    MainMenu1: TMainMenu;
    File1: TMenuItem;
    Loadsymbolfile1: TMenuItem;
    Debug1: TMenuItem;
    mi_debug_step: TMenuItem;
    mi_debug_step_over: TMenuItem;
    mi_debug_run_till: TMenuItem;
    mi_debug_toggle_breakpoint: TMenuItem;
    tb_debug: TToolBar;
    tb_run: TToolButton;
    tb_step_into: TToolButton;
    tb_step_over: TToolButton;
    tbSeparator1: TToolButton;
    tb_step_out: TToolButton;
    tbSeparator2: TToolButton;
    tb_toggle_breakpoint: TToolButton;
    tb_run_till: TToolButton;
    tbSeparator3: TToolButton;
    tb_run_unhandled: TToolButton;
    View1: TMenuItem;
    Stacktrace1: TMenuItem;
    ScrollBox1: TScrollBox;
    lbl_registers: TLabel;
    s_registers: TShape;
    lbl_flags: TLabel;
    sFlags: TShape;
    lbl_special: TLabel;
    s_special: TShape;
    mi_debug_run: TMenuItem;
    Threadlist1: TMenuItem;
    Assemble1: TMenuItem;
    N3: TMenuItem;
    mi_debug_break: TMenuItem;
    Extra1: TMenuItem;
    Reservememory1: TMenuItem;
    Savedisassemledoutput1: TMenuItem;
    Savememoryregion1: TMenuItem;
    Loadmemolryregion1: TMenuItem;
    N4: TMenuItem;
    open_memory: TOpenDialog;
    Debugstrings1: TMenuItem;
    create_thread1: TMenuItem;
    memory_regions1: TMenuItem;
    fill_memory1: TMenuItem;
    Disectwindow1: TMenuItem;
    SaveDialog1: TSaveDialog;
    Heaps1: TMenuItem;
    N5: TMenuItem;
    N6: TMenuItem;
    enumeratedllsand_symbols1: TMenuItem;
    inject_dll1: TMenuItem;
    open_dll_dialog: TOpenDialog;
    auto_inject1: TMenuItem;
    Dissectcode1: TMenuItem;
    N7: TMenuItem;
    N8: TMenuItem;
    Findstaticpointers1: TMenuItem;
    Scanforcodecaves1: TMenuItem;
    Changestateofregisteratthislocation1: TMenuItem;
    mi_togglebreakpoint: TMenuItem;
    Breakpointlist1: TMenuItem;
    Makepagewritable1: TMenuItem;
    Dissectdata1: TMenuItem;
    N10: TMenuItem;
    mi_show_symbols: TMenuItem;
    mi_dissect_data: TMenuItem;
    N11: TMenuItem;
    N12: TMenuItem;
    mi_show_module_addresses: TMenuItem;
    mi_userdefined_symbols: TMenuItem;
    Kerneltools1: TMenuItem;
    Allocatenonpagedmemory1: TMenuItem;
    Getaddress1: TMenuItem;
    Search2: TMenuItem;
    Assemblycode1: TMenuItem;
    Findmemory1: TMenuItem;
    Driverlist1: TMenuItem;
    Plugins1: TMenuItem;
    Sericedescriptortable1: TMenuItem;
    N13: TMenuItem;
    Cut1: TMenuItem;
    Pastefromclipboard1: TMenuItem;
    N14: TMenuItem;
    Setsymbolsearchpath1: TMenuItem;
    mi_kernelmode_symbols: TMenuItem;
    Breakandtraceinstructions1: TMenuItem;
    gd_tlist1: TMenuItem;
    id_tlist1: TMenuItem;
    Newwindow1: TMenuItem;
    Follow1: TMenuItem;
    Copytoclipboard1: TMenuItem;
    copyBytes: TMenuItem;
    copy_opcodes: TMenuItem;
    copy_bytes_and_opcodes: TMenuItem;
    dissect_p_eheaders1: TMenuItem;
    Back1: TMenuItem;
    Showvaluesofstaticaddresses1: TMenuItem;
    Findoutwhataddressesthisinstructionaccesses1: TMenuItem;
    display_type1: TMenuItem;
    N15: TMenuItem;
    disp_bytes: TMenuItem;
    disp_words: TMenuItem;
    disp_dwords: TMenuItem;
    disp_float: TMenuItem;
    disp_double: TMenuItem;
    disp_ints: TMenuItem;
    Jumplines1: TMenuItem;
    Showjumplines1: TMenuItem;
    Onlyshowjumplineswithinrange1: TMenuItem;
    Watchmemoryallocations1: TMenuItem;
    Continueanddetachdebugger1: TMenuItem;
    N16: TMenuItem;
    Panel3: TPanel;
    Splitter3: TSplitter;
    pnl_stacktrace: TPanel;
    pm_stacktrace: TPopupMenu;
    All1: TMenuItem;
    Modulesonly1: TMenuItem;
    Nonsystemmodulesonly1: TMenuItem;
    lv_stacktrace_data: TListView;
    N17: TMenuItem;
    Maxstacktracesize1: TMenuItem;
    Splitter2: TSplitter;
    Referencedstrings1: TMenuItem;
    N18: TMenuItem;
    stacktrace2: TMenuItem;
    mi_debug_execute_till_return: TMenuItem;
    zflabel: TLabel;
    procedure debug1_click(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure goto_bookmark_click(Sender: TObject);
    procedure makepagewritable1_click(Sender: TObject);
    procedure memorypopup_popup(Sender: TObject);
    procedure menu_item10_click(Sender: TObject);
    procedure mi_clear_cache_click(Sender: TObject);
    procedure mi_search_for_accessible_strings_click(Sender: TObject);
    procedure menu_item12_click(Sender: TObject);
    procedure menu_item14_click(Sender: TObject);
    procedure menu_item8_click(Sender: TObject);
    procedure mi_arch_change_click(Sender: TObject);
    procedure mi_cr3_switcher_click(Sender: TObject);
    procedure mi_deengvm_findoutwhataddressesthisinstructionaccesses_click(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);
    procedure mi_ipt_log_click(Sender: TObject);
    procedure mi_open_in_dissect_data_click(Sender: TObject);
    procedure mi_show_relative_disassembler_click(Sender: TObject);
    procedure mi_show_section_addresses_click(Sender: TObject);
    procedure mi_undo_last_edit_click(Sender: TObject);
    procedure mi_follow_in_hexview_click(Sender: TObject);
    procedure mi_set_specific_breakpoint_click(Sender: TObject);
    procedure mi_set_breakpoint_click(Sender: TObject);
    procedure mi_code_filter_click(Sender: TObject);
    procedure mi_deengvm_activate_cloak_click(Sender: TObject);
    procedure mi_deengvm_disable_cloak_click(Sender: TObject);
    procedure mi_hide_toolbar_click(Sender: TObject);
    procedure mi_ultimap_click(Sender: TObject);
    procedure menu_item17_click(Sender: TObject);
    procedure menu_item18_click(Sender: TObject);
    procedure mi_load_trace_click(Sender: TObject);
    procedure mi_watch_memory_page_access_click(Sender: TObject);
    procedure mi_user_write_integer_click(Sender: TObject);
    procedure mi_ultimap2_click(Sender: TObject);
    procedure mi_watch_list_click(Sender: TObject);
    procedure mi_compare_structures_click(Sender: TObject);
    procedure mi_add_ref_click(Sender: TObject);
    procedure mi_break_on_exceptions_click(Sender: TObject);
    procedure mi_change_protection_click(Sender: TObject);
    procedure mi_exception_ignore_list_click(Sender: TObject);
    procedure mi_exception_region_auto_add_allocs_click(Sender: TObject);
    procedure mi_exception_region_manage_list_click(Sender: TObject);
    procedure mi_hv_back_click(Sender: TObject);
    procedure mi_hv_follow_click(Sender: TObject);
    procedure mi_debug_set_address_click(Sender: TObject);
    procedure mi_gnu_assembler_click(Sender: TObject);
    procedure mi_binutils_select_click(Sender: TObject);
    procedure mi_run_unhandled_click(Sender: TObject);
    procedure mi_show_relative_click(Sender: TObject);
    procedure mi_sv_copy_click(Sender: TObject);
    procedure mi_unexpected_exception_break_option_click(Sender: TObject);
    procedure pm_registers_popup(Sender: TObject);
    procedure pm_stacktrace_popup(Sender: TObject);
    procedure register_view_resize(Sender: TObject);
    procedure set_bookmark_click(Sender: TObject);
    procedure mi_text_encoding_click(Sender: TObject);
    procedure mi_referenced_functions_click(Sender: TObject);
    procedure mi_show_indisassembler_click(Sender: TObject);
    procedure mi_copy_bytes_only_click(Sender: TObject);
    procedure mi_dissect_data2_click(Sender: TObject);
    procedure mi_pointer_spider_click(Sender: TObject);
    procedure mi_select_current_function_click(Sender: TObject);
    procedure mi_data_break_point_menu_click(Sender: TObject);
    procedure mi_watch_access_click(Sender: TObject);
    procedure mi_watch_write_click(Sender: TObject);
    procedure mi_break_and_trace_click(Sender: TObject);
    procedure MenuItem9Click(Sender: TObject);
    procedure mi_add_esp_click(Sender: TObject);
    procedure mi_conditional_break_click(Sender: TObject);
    procedure mi_delete_bp_click(Sender: TObject);
    procedure mi_disassembly_autodetect_click(Sender: TObject);
    procedure mi_find_what_accesses_click(Sender: TObject);
    procedure mi_find_what_writes_click(Sender: TObject);
    procedure mi_sep_click(Sender: TObject);
    procedure mi_show_in_hexview_click(Sender: TObject);
    procedure mi_text_preferences_click(Sender: TObject);
    procedure mi_debug_events_click(Sender: TObject);
    procedure mi_lua_engine_click(Sender: TObject);
    procedure mi_paging_click(Sender: TObject);
    procedure mi_userdefined_comment_click(Sender: TObject);
    procedure mi_user_defined_header_click(Sender: TObject);
    procedure panel5_click(Sender: TObject);
    procedure register_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure mi_lock_rowsize_click(Sender: TObject);
    procedure showdebugtoolbar1_click(Sender: TObject);
    procedure Splitter1Moved(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure goto1_click(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure splitter2_moved(Sender: TObject);
    procedure timer2_timer(Sender: TObject);
    procedure mi_replace_with_nops_click(Sender: TObject);

    procedure f_control1_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure f_control1_key_press(Sender: TObject; var Key: char);
    procedure gotoaddress1_click(Sender: TObject);
    procedure search1_click(Sender: TObject);
    procedure change1_click(Sender: TObject);
    procedure addthisaddresstothelist1_click(Sender: TObject);
    procedure mi_add_to_the_codelist_click(Sender: TObject);
    procedure splitter1_can_resize(Sender: TObject; var NewSize: integer;
      var Accept: boolean);
    procedure scroll_bar2_scroll(Sender: TObject; ScrollCode: TScrollCode;
      var ScrollPos: integer);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure mi_debug_run_click(Sender: TObject);
    procedure mi_debug_step_click(Sender: TObject);
    procedure mi_debug_step_over_click(Sender: TObject);
    procedure mi_debug_run_till_click(Sender: TObject);
    procedure stacktrace1_click(Sender: TObject);
    procedure threadlist1_click(Sender: TObject);
    procedure assemble1_click(Sender: TObject);
    procedure hex_edit_key_press(Sender: TObject; var Key: char);
    procedure hex_edit_exit(Sender: TObject);
    procedure hex_edit_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure register_label_dbl_click(Sender: TObject);
    procedure mi_debug_break_click(Sender: TObject);
    procedure reservememory1_click(Sender: TObject);
    procedure savememoryregion1_click(Sender: TObject);
    procedure loadmemolryregion1_click(Sender: TObject);
    procedure hex_edit_dbl_click(Sender: TObject);
    procedure debugstrings1_click(Sender: TObject);
    procedure text_edit_exit(Sender: TObject);
    procedure text_edit_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure create_thread1_click(Sender: TObject);
    procedure memory_regions1_click(Sender: TObject);
    procedure text_edit_key_press(Sender: TObject; var Key: char);
    procedure fill_memory1_click(Sender: TObject);
    procedure disectwindow1_click(Sender: TObject);
    procedure savedisassemledoutput1_click(Sender: TObject);
    procedure heaps1_click(Sender: TObject);
    procedure enumeratedllsand_symbols1_click(Sender: TObject);
    procedure inject_dll1_click(Sender: TObject);
    procedure auto_inject1_click(Sender: TObject);
    procedure dissectcode1_click(Sender: TObject);
    procedure createjumptocodecave1_click(Sender: TObject);
    procedure findstaticpointers1_click(Sender: TObject);
    procedure scanforcodecaves1_click(Sender: TObject);
    procedure changestateofregisteratthislocation1_click(Sender: TObject);
    procedure mi_togglebreakpoint_click(Sender: TObject);
    procedure breakpointlist1_click(Sender: TObject);
    procedure dissectdata1_click(Sender: TObject);
    procedure mi_show_symbols_click(Sender: TObject);
    procedure mi_dissect_data_click(Sender: TObject);
    procedure mi_show_module_addresses_click(Sender: TObject);
    procedure mi_userdefined_symbols_click(Sender: TObject);
    procedure allocatenonpagedmemory1_click(Sender: TObject);
    procedure getaddress1_click(Sender: TObject);
    procedure findmemory1_click(Sender: TObject);
    procedure assemblycode1_click(Sender: TObject);
    procedure driverlist1_click(Sender: TObject);
    procedure sericedescriptortable1_click(Sender: TObject);
    procedure mb_canvas_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure cut1_click(Sender: TObject);
    procedure pastefromclipboard1_click(Sender: TObject);
    procedure setsymbolsearchpath1_click(Sender: TObject);
    procedure mi_kernelmode_symbols_click(Sender: TObject);
    procedure breakandtraceinstructions1_click(Sender: TObject);
    procedure debuggerpopup_popup(Sender: TObject);
    procedure gd_tlist1_click(Sender: TObject);
    procedure id_tlist1_click(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure newwindow1_click(Sender: TObject);
    procedure follow1_click(Sender: TObject);
    procedure copy_bytes_and_opcodes_click(Sender: TObject);
    procedure dissect_p_eheaders1_click(Sender: TObject);
    procedure back1_click(Sender: TObject);
    procedure showvaluesofstaticaddresses1_click(Sender: TObject);
    procedure findoutwhataddressesthisinstructionaccesses1_click(Sender: TObject);
    procedure sb_show_floats_click(Sender: TObject);
    procedure script_console1_click(Sender: TObject);
    procedure display_type_click(Sender: TObject);
    procedure showjumplines1_click(Sender: TObject);
    procedure onlyshowjumplineswithinrange1_click(Sender: TObject);
    procedure view1_click(Sender: TObject);
    procedure watchmemoryallocations1_click(Sender: TObject);
    procedure maxstacktracesize1_click(Sender: TObject);
    procedure all1_click(Sender: TObject);
    procedure modulesonly1_click(Sender: TObject);
    procedure nonsystemmodulesonly1_click(Sender: TObject);
    procedure referencedstrings1_click(Sender: TObject);
    procedure stacktrace2_click(Sender: TObject);
    procedure mi_debug_execute_till_return_click(Sender: TObject);
    procedure lv_stacktrace_data_data(Sender: TObject; Item: TListItem);
    procedure lv_stacktrace_data_dbl_click(Sender: TObject);
  private

    has_been_shown: boolean;

    r8_label: TLabel;
    r9_label: TLabel;
    r10_label: TLabel;
    r11_label: TLabel;
    r12_label: TLabel;
    r13_label: TLabel;
    r14_label: TLabel;
    r15_label: TLabel;

    xlabel: array [16..31] of tlabel;

    posloadedfromreg: boolean;
    displaytype: t_display_type;

    editing: boolean;
    editing2: boolean;

    srow, scolumn: integer;

    memorylabelcount: integer;
    addresslabelcount: integer;
    addresslabel: array of TLabel;
    memorylabel: array of TLabel;
    memory_label_a: array of TLabel;
    memory_label_vertical_lines: integer;
    memory_label_horizontal_lines: integer;

    addressestext: array of string[8];
    memorytext: array of string[2];
    memorystring: array of string;
    lengthof8bytes: integer;

    Lines: integer;
    oldlines: integer;
    Highlightcolor: Tcolor;

    f_accessed_register_color: TColor;
    f_changed_register_color: TColor;

    numberofaddresses: integer;

    part: integer;

    lastmodulelistupdate: integer;

    disassembler_history: TStringList;
    memorybrowser_history: TStringList;
    assembler_history: TStringList;

    lastspecialwidth: integer;
    f_show_values: boolean;
    f_show_debug_panels: boolean;
    f_stacktrace_size: integer;

    strace: TStringList;

    last_breakpoint_condition: record
      script: string;
      easy: boolean;
      end;

    bookmarks: array [0..9] of record
      addressString: string;
      last_address: ptruint;
      set_mi: TMenuItem;
      goto_mi: TMenuItem;
      end;

    current_binutils: t_bin_utils;

    stack_reference: ptruint;

    adjustedsize: boolean;
    registerpanelfont: TFont;

    overridebreakpointmethod: boolean;
    prefered_f5_breakpoint_method: t_breakpoint_method;

    follow_register: p_context_element_register;

    f_cr3: qword;
    fcr3switcher: tfrm_cr3_switcher;

    procedure show_debug_toolbar;
    procedure hide_debug_toolbar;

    procedure cr3switcher_cr3_change(Sender: TObject);
    procedure set_stacktrace_size(size: integer);
    procedure set_show_debug_panels(state: boolean);
    function get_show_values: boolean;
    procedure set_show_values(newstate: boolean);

    procedure disassemblerview_dbl_click(Sender: TObject);
    procedure set_hexview_address(a: ptrUint);
    function get_hexview_address: ptrUint;
    procedure hexview_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure apply_follow_register;
    procedure set_cr3(newcr3: qword);
    function ReadProcessMemory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer;
      nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL;

    procedure setCaption(c: string);
    function getCaption: string;
  public
    FSymbolsLoaded: boolean;

    thhandle: Thandle;

    disassemblerview: t_disassemblerview;
    hexview: t_hex_view;

    context: pointer;
    contexthandler: t_context_info;

    laststack: pbytearray;

    disassembler: boolean;
    cancelsearch: boolean;

    ischild: boolean;

    frmiptlog: tfrm_ipt_log_display;

    showdebugpaneltimer: TTimer;

    procedure show_debug_paneltimertimer(Sender: TObject);

    procedure set_register_panel_font(f: TFont);

    procedure findwhat_thiscode_accesses(address: ptrUint);
    procedure deengvm_findwhat_thiscode_accesses(address: ptrUint);

    procedure assemble_popup(x: string);

    procedure plugintype1click(Sender: TObject);
    procedure plugintype6click(Sender: TObject);
    procedure setcodeanddatabase;
    procedure get_entry_point_and_data_base(var code: ptrUint; var Data: ptrUint);
    property showvalues: boolean read get_show_values write set_show_values;
    property showDebugPanels: boolean read f_show_debug_panels write set_show_debug_panels;
    property stacktraceSize: integer read f_stacktrace_size write set_stacktrace_size;
    property memoryaddress: ptrUint read get_hexview_address write set_hexview_address;
    procedure reload_stacktrace;
    function get_returnaddress: ptrUint;

    procedure on_memory_viewer_running;

    procedure update_debug_context(threadhandle: THandle; threadid: dword;
      changeSelection: boolean = True; _debuggerthread: t_debuggerthread = nil);
    procedure mi_lock_on_click(Sender: TObject);
    procedure mi_lock_memview_click(Sender: TObject);

    procedure mi_difference_click(Sender: TObject);
    procedure mi_stop_difference_click(Sender: TObject);
    procedure Scrollboxscroll(Sender: TObject);

    procedure createcr3switcher;
    property cr3switcher: tfrm_cr3_switcher read fcr3switcher;
  published

    property Run1: TMenuItem read mi_debug_run;
    property Step1: TMenuItem read mi_debug_step;
    property StepOver1: TMenuItem read mi_debug_step_over;
    property Executetillreturn1: TMenuItem read mi_debug_execute_till_return;
    property RunTill1: TMenuItem read mi_debug_run_till;
    property miSetAddress: TMenuItem read mi_debug_set_address;
    property Setbreakpoint1: TMenuItem read mi_debug_toggle_breakpoint;
    property Showsymbols1: TMenuItem read mi_show_symbols;
    property Kernelmodesymbols1: TMenuItem read mi_kernelmode_symbols;
    property Showmoduleaddresses1: TMenuItem read mi_show_module_addresses;
    property Symbolhandler1: TMenuItem read mi_userdefined_symbols;
    property AccessedRegisterColor: TColor read f_accessed_register_color
      write f_accessed_register_color;
    property ChangedRegisterColor: TColor read f_changed_register_color
      write f_changed_register_color;
    property CR3: QWORD read f_cr3 write set_cr3;
    property Caption: string read getCaption write setCaption;
  end;

var
  memory_browser: t_memory_browser;
  mbchildcount: integer;

  memory_browsers: TList;

implementation

uses Valuechange, MainUnit, debugeventhandler, findwindowunit,
  frmstacktraceunit, frmBreakThreadUnit, FormDebugStringsUnit,
  frmDissectWindowUnit, frmEnumerateDLLsUnit, frmThreadlistunit,
  formmemoryregionsunit, frmHeapsUnit, frmFindstaticsUnit,
  frmModifyRegistersUnit, savedisassemblyfrm, frmBreakpointlistunit,
  AdvancedOptionsUnit, frmautoinjectunit, formsettingsunit,
  frmSaveMemoryRegionUnit, frmLoadMemoryunit, inputboxtopunit,
  formAddToCodeList, frmFillMemoryUnit, frmCodecaveScannerUnit, FoundCodeUnit,
  frmSelectionlistunit, symbolconfigunit, frmFloatingPointPanelUnit,
  frmTracerUnit, dissectcodeunit, DriverList, formChangedAddresses, PEInfounit,
  frmGDTunit, frmIDTunit, frmDisassemblyscanunit, ServiceDescriptorTables,
  frmReferencedStringsUnit, frmReferencedFunctionsUnit, Structuresfrm,
  StructuresFrm2, pointerscannerfrm, frmDebugEventsUnit, frmPagingUnit,
  frmluaengineunit, disassemblerviewlinesunit, frmBreakpointConditionUnit,
  frmStringMapUnit, frmStringPointerScanUnit, frmFilePatcherUnit,
  frmUltimapUnit, frmUltimap2Unit, frmAssemblyScanUnit, MemoryQuery,
  AccessedMemory, Parsers, GnuAssembler, frmEditHistoryUnit, frmWatchlistUnit,
  vmxfunctions, frmstructurecompareunit, globals, UnexpectedExceptionsHelper,
  frmExceptionRegionListUnit, frmExceptionIgnoreListUnit, frmcodefilterunit,
  frmDEENGVMWatchConfigUnit, DBK32functions, DPIHelper, DebuggerInterface,
  DebuggerInterfaceAPIWrapper, BreakpointTypeDef, CustomTypeHandler,
  frmSourceDisplayUnit, sourcecodehandler, tcclib, mainunit2, GDBServerDebuggerInterface
  {$ifdef ONEBYTEJUMPS}, autoassemblerexeptionhandler{$endif};

resourcestring
  rs_unlink_from_other_hexview = 'Unlink from other hexview';
  rs_link_with_other_hexview = 'Link with other hexview';
  rs_stop_showing_the_difference = 'Stop showing the difference';
  rs_show_difference = 'Show difference';
  rs_between = 'Between %s';
  rs_how_long_should_a_change_be_shown = 'How long should a change be shown?';
  rs_change_display_fader = 'Change display fader';
  rs_goto_address = 'Goto Address';
  rs_fill_in_the_address_you_want_to_go_to = 'Fill in the address you want to go to';
  rs_memory_viewer_running = 'Memory Viewer - Running';
  rs_debloat_engine_single_linge_assembler = 'Single-line assembler';
  rs_type_your_assembler_code_here_address = 'Type your assembler code here: (address=%s)';
  rs_the_generated_code_is_byte_s_long_but_the_selected_opcode_is_b =
    'The generated code is %s byte(s) long, but the selected opcode is %s byte(s) long! Do you want to replace the '
    + 'incomplete opcode(s) with NOP''s?';
  rs_i_don_t_understand_what_you_mean_with = 'I don''t understand what you mean with %s';
  rs_change_register = 'Change register';
  rs_what_is_the_new_value_of = 'What is the new value of %s?';
  rs0_or1 = '(0 or 1)';
  rs_is_not_a_valid_value = '%s is not a valid value';
  rs_allocate_memory = 'Allocate memory';
  rs_how_much_memory_do_you_want_to_add_to_this_process =
    'How much memory do you want to add to this process?';
  rs_how_much_is = 'How much is %s?';
  rs_error_allocating_memory = 'Error allocating memory!';
  rs_at_least_bytes_have_been_allocated_at_do_you_want_to_go_there_n =
    'At least %s bytes have been allocated at %s%sDo you want to go there now?';
  rs_create_remote_thread = 'Create remote thread';
  rs_what_will_be_the_startaddress_of_this_thread =
    'What will be the startaddress of this thread?';
  rs_please_enter_a_valid_hexadecimal_addres = 'Please enter a valid hexadecimal addres';
  rs_you_want_to_give_an_additional32_bit_parameter_will_show_up_i =
    'You want to give an additional 32-bit parameter? (Will show up in (R)/(E)BX)';
  rs_please_enter_a_valid_hexadecimal_value = 'Please enter a valid hexadecimal value';
  rs_please_target_a_process_first = 'Please target a process first';
  rs_please_target_another_process =
    'Start another version of ' + strDebloatEngine + ' and attach to that instead';
  rs_do_you_want_to_execute_a_function_of_the_dll =
    'Do you want to execute a function of the dll?';
  rs_inject_dll = 'Inject dll';
  rs_select_the_function_you_want_to_execute = 'Select the function you want to execute';
  rs_dll_injected = 'DLL Injected';
  rs_how_much_memory_do_you_wish_to_allocate = 'How much memory do you wish to allocate?';
  rs_at_least_bytes_have_been_allocated_at_go_there_now =
    'At least %s bytes have been allocated at %s. Go there now?';
  rs_get_kernel_address = 'Get kernel address';
  rs_give_the_name_of_the_function_you_want_to_find_case_sensitive =
    'Give the name of the function you want to find (Case sensitive,certain words can cause blue screens)';
  rs_assembly_scan = 'Assembly scan';
  rs_input_the_assembly_code_to_find_wilcards_supported =
    'Input the assembly code to find. Wildcards( *) supported.';
  rs_symbol_handler = 'Symbol handler';
  rs_please_specify_the_new_symbol_searchpath_seperates_paths =
    'Please specify the new symbol searchpath (; separates paths)';
  rs_memory_browser = 'MemoryBrowser';
  rs_return_address = 'Return Address';
  rs_parameters = 'Parameters';
  rs_address = 'Address';
  rsValue = 'Value';
  rsStacktrace = 'Stacktrace';
  rs_new_size = 'New size';
  rs_max_stacktrace_size = 'Max stacktrace size';
  rs_need_to_run_dissect_code =
    'You will need to run the dissect code routine first before this window is usable. Run it now?';
  rs_memory_viewer_currently_debugging_thread = 'Memory Viewer - Currently debugging thread %s';
  rs_restore_with_orginal_code = 'Restore with original code';
  rs_replace_with_code_that_does_nothing = 'Replace with code that does nothing';
  rsComment = 'Comment';
  rs_comment_for = 'Comment for %s';
  rs_header_for = 'Header for %s';
  rs_s_shows_the_autoguess_value = '(%s shows the autoguess value)';
  rs_mb_bookmark = 'Bookmark %d';
  rs_mb_bookmark2 = 'Bookmark %d: %s';
  rs_mb_creation_of_the_remote_thread_failed = 'Creation of the remote thread failed';
  rs_mb_thread_created = 'Thread Created';
  rs_because_of_unhandled_exeption = 'Because of unhandled exception %s';
  rs_something_happened = 'something happened';
  rs_set_breakpoint = 'Set breakpoint';
  rs_remove_breakpoint = 'Remove breakpoint';
  rs_inject_dylib = 'Inject DYLIB';
  rs_set_custom_alignment = 'Set custom alignment';

function t_memory_browser.get_show_values: boolean;
begin
  Result := f_show_values;
end;

procedure t_memory_browser.set_show_values(newstate: boolean);
begin
  Showvaluesofstaticaddresses1.Checked := newstate;
  f_show_values := newstate;
  if disassemblerview <> nil then
    disassemblerview.set_comments_tab(f_show_values);
end;

procedure t_memory_browser.set_show_debug_panels(state: boolean);
var
  oldstackwidth: integer;
  oldpanel3width: integer;

  cw: integer;
  ew: integer;
begin

  oldstackwidth := pnl_stacktrace.Width;
  oldpanel3width := panel3.Width;

  f_show_debug_panels := state;

  register_view.Visible := state;
  pnl_stacktrace.Visible := state;

  splitter2.Visible := state;
  splitter3.Visible := state;

  pnl_stacktrace.Width := oldstackwidth;
end;

procedure t_memory_browser.set_stacktrace_size(size: integer);
var
  x: ptrUint;
begin
  if (context = nil) or (contexthandler = nil) then exit;
  f_stacktrace_size := size;

  if laststack <> nil then
    freememandnil(laststack);

  laststack := getmem(size);
  readprocessmemory(processhandle,
    pointer(contexthandler.stack_pointer_register^.getValue(context)), laststack, size, x);

  reload_stacktrace;
end;

procedure t_memory_browser.setCaption(c: string);
var
  cr3pos, cr3posend: integer;
begin
  cr3pos := pos(' (CR3 ', c);
  if (f_cr3 <> 0) and (cr3pos = 0) then
    c := c + ' (CR3 ' + inttohex(f_cr3, 8) + ')';

  if (f_cr3 = 0) and (cr3pos <> 0) then
  begin
    cr3posend := Pos(')', c, cr3pos + 1);
    if cr3posend > 0 then
      c := copy(c, 1, cr3pos - 1) + copy(c, cr3posend + 1);
  end;

  inherited Caption := c;
end;

function t_memory_browser.getCaption: string;
begin
  Result := inherited Caption;
end;

function t_memory_browser.ReadProcessMemory(hProcess: THandle;
  lpBaseAddress, lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL;
begin
  if f_cr3 = 0 then
    Result :=
      {$ifdef windows}
newkernelhandler.
      {$endif}
      {$ifdef darwin}
macport.
      {$endif}
      ReadProcessMemory(hProcess, lpBaseAddress, lpBuffer, nsize, lpNumberOfBytesRead)
  {$ifdef windows}
  else
    result:=ReadProcessMemoryCR3(f_cr3,lpBaseAddress, lpBuffer, nsize, lpNumberOfBytesRead)
  {$endif}
  ;
end;

procedure t_memory_browser.Splitter1Moved(Sender: TObject);
begin
  disassemblerview.Update;
end;

procedure t_memory_browser.mi_lock_rowsize_click(Sender: TObject);
var
  rs: string;
  waslocked: boolean;
  newsize: integer;
begin
  waslocked := hexview.locked_row_size <> 0;

  hexview.lock_rowsize;
  rs := IntToStr(hexview.locked_row_size);

  if InputQuery('Alignment', 'Enter the custom alignment (<=0 is automatic)', rs) then
  begin
    try
      newsize := StrToInt(rs);
      if newsize <= 0 then newsize := 0;

      hexview.locked_row_size := newsize;
    except
      if not waslocked then
        hexview.unlock_rowsize;
    end;
  end
  else
  begin
    if not waslocked then
      hexview.unlock_rowsize;
  end;

end;

procedure t_memory_browser.show_debug_toolbar;
begin
  tb_debug.Visible := True;
  tb_debug.Tag := 0;
  Showdebugtoolbar1.Checked := True;
  showDebugPanels := True;
end;

procedure t_memory_browser.hide_debug_toolbar;
begin
  tb_debug.Visible := False;
  Showdebugtoolbar1.Checked := False;
  showDebugPanels := False;
end;

procedure t_memory_browser.showdebugtoolbar1_click(Sender: TObject);
begin
  if not tb_debug.Visible then show_debug_toolbar
  else
    hide_debug_toolbar;
end;

procedure t_memory_browser.register_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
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

procedure t_memory_browser.mi_debug_events_click(Sender: TObject);
begin
  if frm_debug_events = nil then
    frm_debug_events := tfrm_debug_events.Create(application);

  frm_debug_events.Show;
end;

procedure t_memory_browser.mi_lua_engine_click(Sender: TObject);
begin

  if frm_lua_engine = nil then
    frm_lua_engine := tfrm_lua_engine.Create(memory_browser);

  frm_lua_engine.Show;

end;

procedure t_memory_browser.mi_paging_click(Sender: TObject);
begin
  tfrm_paging.Create(application).Show;
end;

procedure t_memory_browser.mi_userdefined_comment_click(Sender: TObject);
var
  s: TStringList;
begin
  s := TStringList.Create;
  try
    s.Text := dassemblercomments.comments[disassemblerview.selected_address];
    if multiline_input_query(Format(rs_comment_for,
      [inttohex(disassemblerview.selected_address, 8)]), Format(rs_comment_for,
      [inttohex(disassemblerview.selected_address, 8)]) + ' ' + rs_s_shows_the_autoguess_value, s) then
      dassemblercomments.comments[disassemblerview.selected_address] := utf8toansi(s.Text);
  finally
    s.Free;
  end;

  disassemblerview.Refresh;
end;

procedure t_memory_browser.mi_user_defined_header_click(Sender: TObject);
var
  s: TStringList;
begin
  s := TStringList.Create;
  try
    s.Text := ansitoutf8(dassemblercomments.comment_header[disassemblerview.selected_address]);
    if multiline_input_query(rs_header_for, Format(rs_comment_for,
      [inttohex(disassemblerview.selected_address, 8)]) + ' ' + rs_s_shows_the_autoguess_value, s) then
      dassemblercomments.comment_header[disassemblerview.selected_address] := utf8toansi(s.Text);
  finally
    s.Free;
  end;

  disassemblerview.Refresh;
end;

procedure t_memory_browser.panel5_click(Sender: TObject);
begin

end;

procedure t_memory_browser.mi_lock_on_click(Sender: TObject);
begin
  hexview.unlock;
end;

procedure t_memory_browser.mi_lock_memview_click(Sender: TObject);
begin
  hexview.Lock(t_memory_browser(memory_browsers[(Sender as TMenuItem).tag]).hexview);
end;

procedure t_memory_browser.mi_difference_click(Sender: TObject);
begin
  hexview.show_difference(t_memory_browser(memory_browsers[(Sender as TMenuItem).tag]).hexview);
end;

procedure t_memory_browser.mi_stop_difference_click(Sender: TObject);
begin
  hexview.end_difference_view;
end;

procedure t_memory_browser.memorypopup_popup(Sender: TObject);
var
  m: t_memory_browser;
  mi: menus.tmenuitem;
  i, j: integer;

  islocked: boolean;
  a, a2: ptruint;
  hasbp: boolean;

  mbi: TMEMORYBASICINFORMATION;
begin
  mi_clear_cache.Visible := (current_debugger_interface <> nil) and
    (current_debugger_interface is tgdb_server_debugger_interface) and GDBReadProcessMemory;

  for i := 0 to custom_types.Count - 1 do
  begin
    j := disp_double.MenuIndex + 1 + i;
    if j < display_type1.Count then
      mi := display_type1.Items[j]
    else
    begin
      mi := tmenuitem.Create(memorypopup);
      mi.OnClick := display_type_click;
      mi.AutoCheck := True;
      mi.RadioItem := True;
      mi.GroupIndex := 3;
      display_type1.Add(mi);
    end;

    mi.Caption := t_custom_type(custom_types[i]).Name;
    mi.tag := $1000 + i;
  end;

  while display_type1.Count > disp_double.MenuIndex + custom_types.Count + 1 do
    display_type1.Delete(disp_double.MenuIndex + custom_types.Count + 1);

  mi_show_difference.Clear;
  mi_lock.Clear;

  islocked := hexview.isLocked;
  if isLocked then
  begin
    mi_lock.OnClick := mi_lock_on_click;
    mi_lock.Caption := rs_unlink_from_other_hexview;
  end
  else
  begin
    mi_lock.OnClick := nil;
    mi_lock.Caption := rs_link_with_other_hexview;
  end;

  if hexview.is_showing_difference then
  begin
    mi_show_difference.Caption := rs_stop_showing_the_difference;
    mi_show_difference.onclick := mi_stop_difference_click;
  end
  else
  begin
    mi_show_difference.Caption := rs_show_difference;
    mi_show_difference.onclick := nil;
  end;

  mi_lock.Enabled := memory_browsers.Count > 1;

  for i := 0 to memory_browsers.Count - 1 do
  begin
    m := memory_browsers[i];
    if m <> self then
    begin
      if not hexview.is_showing_difference then
      begin
        mi_clear_cache := TMenuItem.Create(mi_show_difference);
        mi_clear_cache.Caption := Format(rs_between, [m.Caption]);
        mi_clear_cache.OnClick := mi_difference_click;
        mi_clear_cache.tag := i;
        mi_show_difference.Add(mi_clear_cache);
      end;

      if not islocked then
      begin
        mi_clear_cache := TMenuItem.Create(mi_lock);
        mi_clear_cache.Caption := m.Caption;
        mi_clear_cache.OnClick := mi_lock_memview_click;
        mi_clear_cache.tag := i;
        mi_lock.add(mi_clear_cache);
      end;
    end;

  end;

  if (hexview.hasSelection) then
  begin
    hexview.get_selection_range(a, a2);

    hasbp := (debuggerthread <> nil) and (debuggerthread.is_breakpoint(a, a2) <> nil);
    mi_data_break_point_menu.Visible := (not ischild) and (not hasbp);
    mi_watch_write.Visible := not hasbp;
    mi_watch_access.Visible := not hasbp;
    MenuItem7.Visible := not hasbp;
    mi_break_and_trace.Visible := not hasbp;
    mi_delete_bp.Visible := hasbp;

    mi_hv_follow.Visible := hexview.CanFollow;
    Addthisaddresstothelist1.Visible := True;
  end
  else
  begin
    mi_data_break_point_menu.Visible := False;
    mi_watch_write.Visible := False;
    mi_watch_access.Visible := False;
    MenuItem7.Visible := False;
    mi_break_and_trace.Visible := False;
    mi_delete_bp.Visible := False;

    Addthisaddresstothelist1.Visible := False;
  end;

  mi_hv_back.Visible := hexview.has_back_list;
  mi_show_relative.Checked := hexview.use_relative_base;

  mi_change_protection_rwe.Checked := False;
  mi_change_protection_re.Checked := False;
  mi_change_protection_rw.Checked := False;
  mi_change_protection_r.Checked := False;
  if VirtualQueryEx(processhandle, pointer(hexview.Address), mbi, sizeof(mbi)) = sizeof(mbi) then
  begin
    mi_change_protection_rwe.Checked :=
      ((mbi.Protect and PAGE_EXECUTE_READWRITE) = PAGE_EXECUTE_READWRITE) or
      ((mbi.Protect and PAGE_EXECUTE_WRITECOPY) = PAGE_EXECUTE_WRITECOPY);
    mi_change_protection_re.Checked :=
      ((mbi.Protect and PAGE_EXECUTE) = PAGE_EXECUTE) or
      ((mbi.Protect and PAGE_EXECUTE_READ) = PAGE_EXECUTE_READ);
    mi_change_protection_rw.Checked :=
      ((mbi.Protect and PAGE_READWRITE) = PAGE_READWRITE) or
      ((mbi.Protect and PAGE_WRITECOPY) = PAGE_WRITECOPY);
    mi_change_protection_r.Checked := ((mbi.Protect and PAGE_READONLY) = PAGE_READONLY);
  end;

  mi_watch_bp_hardware.Enabled := (current_debugger_interface = nil) or
    (dbc_hardware_breakpoint in current_debugger_interface.debugger_capabilities);
  mi_watch_bp_exception.Enabled := (current_debugger_interface = nil) or
    (dbc_software_breakpoint in current_debugger_interface.debugger_capabilities);
  mi_watch_bpdeengvm.Enabled := (current_debugger_interface = nil) or
    (dbc_exception_breakpoint in current_debugger_interface.debugger_capabilities);
  mi_watch_bpdeengvm.Visible :=
  {$ifdef windows}
has_ept_support
    {$else}
    False
  {$endif}
  ;

  if hexview.locked_row_size <> 0 then
    mi_lock_rowsize.Caption := rs_set_custom_alignment + ' (' + IntToStr(hexview.locked_row_size) + ')'
  else
    mi_lock_rowsize.Caption := rs_set_custom_alignment;

  mi_change_protection_rwe.Enabled := system_supports_writable_executable_memory;
  mi_change_protection_rwe.Visible := system_supports_writable_executable_memory;

end;

procedure t_memory_browser.menu_item10_click(Sender: TObject);
begin
  if frm_string_map = nil then
    frm_string_map := tfrm_string_map.Create(application);

  frm_string_map.Show;
end;

procedure t_memory_browser.mi_clear_cache_click(Sender: TObject);
begin
  if (current_debugger_interface is tgdb_server_debugger_interface) then
    tgdb_server_debugger_interface(current_debugger_interface).clear_rpm_cache_page(
      hexview.Address);
end;

procedure t_memory_browser.mi_search_for_accessible_strings_click(Sender: TObject);
begin
  if frm_string_pointer_scan = nil then
    frm_string_pointer_scan := tfrm_string_pointer_scan.Create(memory_browser);

  frm_string_pointer_scan.rb_stringscan.Checked := True;
  frm_string_pointer_scan.edt_base.Text := inttohex(hexview.address, 8);

  frm_string_pointer_scan.Show;
end;

procedure t_memory_browser.menu_item12_click(Sender: TObject);
var
  f: tfrm_file_patcher;
begin
  f := tfrm_file_patcher.Create(self);
  f.showmodal;
  f.Free;
end;

procedure t_memory_browser.menu_item14_click(Sender: TObject);
begin
  enable_windows_symbols(True);
end;

procedure t_memory_browser.menu_item8_click(Sender: TObject);
begin

end;

procedure t_memory_browser.set_cr3(newcr3: qword);
var
  oldcr3: qword;
begin
  oldcr3 := f_cr3;
  if debuggerthread <> nil then debuggerthread.execlocation := 4120;

  f_cr3 := newcr3;
  disassemblerview.cr3 := f_cr3;
  if debuggerthread <> nil then debuggerthread.execlocation := 4121;
  hexview.cr3 := f_cr3;
  if debuggerthread <> nil then debuggerthread.execlocation := 4122;

  if (newcr3 <> oldcr3) then
  begin
    if debuggerthread <> nil then debuggerthread.execlocation := 4123;
    createcr3switcher;
    if debuggerthread <> nil then debuggerthread.execlocation := 4124;
    fcr3switcher.add_cr3_to_list(newcr3);
    if debuggerthread <> nil then debuggerthread.execlocation := 4125;
    fcr3switcher.Show;
    if debuggerthread <> nil then debuggerthread.execlocation := 4126;
  end;

  Caption := Caption;
end;

procedure t_memory_browser.cr3switcher_cr3_change(Sender: TObject);
begin

  cr3 := cr3switcher.cr3;
end;

procedure t_memory_browser.createcr3switcher;
begin
  if fcr3switcher = nil then
  begin
    fcr3switcher := tfrm_cr3_switcher.Create(self);
    fcr3switcher.on_cr3_change := cr3switcher_cr3_change;
  end;
end;

procedure t_memory_browser.mi_cr3_switcher_click(Sender: TObject);
begin

  createcr3switcher;
  fcr3switcher.Show;
end;

procedure t_memory_browser.mi_deengvm_findoutwhataddressesthisinstructionaccesses_click(
  Sender: TObject);
begin
  deengvm_findwhat_thiscode_accesses(disassemblerview.selected_address);
end;

procedure t_memory_browser.MenuItem4Click(Sender: TObject);
begin
  if tb_debug.Visible then hide_debug_toolbar;
  tb_debug.Tag := -1;
end;

procedure t_memory_browser.mi_ipt_log_click(Sender: TObject);
var
  log: pointer;
  logsize: integer;
begin
  {$IFDEF WINDOWS}
  log:=nil;
  if (debuggerthread<>nil) and (debuggerthread.CurrentThread<>nil) then
  begin

    if not debuggerthread.CurrentThread.get_last_ipt_log(log,logsize) then
    begin
      if not useintelptfordebug then
      begin
        if messagedlg('This will require the IPT feature to be enabled in the debugger. Activate it now? (You will need a new break to record a log)', mtConfirmation, [mbyes,mbno],0)=mryes then
        begin
          useintelptfordebug:=true;
          debuggerthread.init_intel_pt_tracing;
        end;
      end
      else
      begin
        if debuggerthread.init_intel_pt_tracing then
          messagedlg('Error retrieving the IPT log. Try again later', mtError, [mbok],0)
        else
          messagedlg('Error activating the IPT log', mtError, [mbok],0)
      end;
      exit;
    end;

    if frmiptlog=nil then
    begin
      frmiptlog:=tfrm_ipt_log_display.Create(memory_browser);
      frmiptlog.OnClose:=nil;
    end;

    frmiptlog.show;
    if log<>nil then
    begin
      frmiptlog.loadlog(debuggerthread.CurrentThread.ThreadId.ToHexString+'-'+GetTickCount.ToHexString,log,logsize, contexthandler.instruction_pointer_register^.getValue(context));
      freemem(log);
    end;

  end;
  {$ENDIF}

end;

procedure t_memory_browser.mi_open_in_dissect_data_click(Sender: TObject);
begin

  with tfrm_structures2.Create(application) do
  begin
    initialaddress := hexview.SelectionStart;
    Show;
  end;

end;

procedure t_memory_browser.mi_show_relative_disassembler_click(Sender: TObject);
begin
  if mi_show_relative_disassembler.Checked then
  begin
    if disassemblerview.selected_address <> 0 then
    begin
      disassemblerview.relative_base := disassemblerview.selected_address;
      disassemblerview.use_relative_base := True;
    end
    else
    begin
      disassemblerview.relative_base := disassemblerview.top_address;
      disassemblerview.use_relative_base := True;
    end;
  end
  else
    disassemblerview.use_relative_base := False;

  disassemblerview.update;
end;

procedure t_memory_browser.mi_undo_last_edit_click(Sender: TObject);
begin
  if log_writes then
  begin
    undowrite(disassemblerview.selected_address);
  end;
end;

procedure t_memory_browser.apply_follow_register;
begin
  if (follow_register <> nil) and (context <> nil) then
    hexview.address := follow_register^.getValue(context);
end;

procedure t_memory_browser.mi_follow_in_hexview_click(Sender: TObject);
begin
  if mi_follow_in_hexview.Checked then
    follow_register := p_context_element_register(pm_registers.PopupComponent.Tag)
  else
    follow_register := nil;
end;

procedure t_memory_browser.mi_set_specific_breakpoint_click(Sender: TObject);
begin

end;

procedure t_memory_browser.mi_set_breakpoint_click(Sender: TObject);
var
  bpm: t_breakpoint_method;
begin
  if startdebuggerifneeded(True) then
  begin
    case tmenuitem(Sender).tag of
      0: bpm := bpm_debug_register;
      1: bpm := bpm_int3;
      2: bpm := bpm_exception;
      3: bpm := bpm_deengvm;
    end;

    overridebreakpointmethod := True;
    prefered_f5_breakpoint_method := bpm;

    try
      DebuggerThread.set_on_execute_breakpoint(disassemblerview.selected_address, bpm);
      disassemblerview.Update;
    except
      on e: Exception do MessageDlg(e.message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure t_memory_browser.mi_code_filter_click(Sender: TObject);
begin
  if frm_code_filter = nil then
    frm_code_filter := tfrm_code_filter.Create(application);

  frm_code_filter.Show;
end;

procedure t_memory_browser.mi_deengvm_activate_cloak_click(Sender: TObject);
var
  PA, VA: qword;
begin
  {$ifdef windows}
  if isRunningDEENGVM and has_ept_support and (not hasCloakedRegionInRange(disassemblerview.selected_address,1,VA,PA)) then
  begin
    VA:=disassemblerview.selected_address;

    if GetPhysicalAddress(processhandle,pointer(VA),PA) then
      deengvm_cloak_activate(PA,VA)
    else
      MessageDlg('Failed obtaining the physical address of this memory', mtError, [mbok],0);
  end;
  {$endif}
end;

procedure t_memory_browser.mi_deengvm_disable_cloak_click(Sender: TObject);
var
  PA, VA: Qword;
begin
  {$ifdef windows}
  if isRunningDEENGVM and has_ept_support and (hasCloakedRegionInRange(disassemblerview.selected_address,1,VA,PA)) then
    deengvm_cloak_deactivate(PA);
  {$endif}
end;

procedure t_memory_browser.mi_hide_toolbar_click(Sender: TObject);
begin
  if tb_debug.Visible then hide_debug_toolbar;
end;

procedure t_memory_browser.mi_ultimap_click(Sender: TObject);
begin
  if frm_ultimap = nil then
    frm_ultimap := tfrm_ultimap.Create(application);

  frm_ultimap.Show;
end;

procedure t_memory_browser.menu_item17_click(Sender: TObject);
begin

end;

procedure t_memory_browser.menu_item18_click(Sender: TObject);
begin
  tfrm_memory_view_ex.Create(self).Show;
end;

procedure t_memory_browser.mi_load_trace_click(Sender: TObject);
var
  t: tfrm_tracer;
begin
  t := tfrm_tracer.Create(self, False, True);

  try
    t.miLoad.Click;
  except
    on e: Exception do
    begin
      t.Free;
      messagedlg(e.Message, mtError, [mbOK], 0);
      exit;
    end;
  end;

  t.Show;

end;

procedure t_memory_browser.mi_watch_memory_page_access_click(Sender: TObject);
begin
  if frm_accessed_memory = nil then
    frm_accessed_memory := tfrm_accessed_memory.Create(application);

  frm_accessed_memory.Show;
end;

procedure t_memory_browser.mi_user_write_integer_click(Sender: TObject);
begin
  if frm_edit_history = nil then
    frm_edit_history := tfrm_edit_history.Create(application);

  frm_edit_history.Show;

end;

procedure t_memory_browser.mi_ultimap2_click(Sender: TObject);
begin
  if frm_ultimap2 = nil then
    frm_ultimap2 := tfrm_ultimap2.Create(application);

  frm_ultimap2.Show;
end;

procedure t_memory_browser.mi_watch_list_click(Sender: TObject);
begin
  if frm_watchlist = nil then
    frm_watchlist := tfrm_watchlist.Create(Application);

  frm_watchlist.update_context(context);
  frm_watchlist.Show;
end;

procedure t_memory_browser.mi_compare_structures_click(Sender: TObject);
begin
  if frm_structure_compare = nil then
    frm_structure_compare := tfrm_structure_compare.Create(application);

  frm_structure_compare.Show;
end;

procedure t_memory_browser.mi_debug_set_address_click(Sender: TObject);
begin
  if (debuggerthread <> nil) and (debuggerthread.is_waiting_to_continue) then
  begin
    debuggerthread.CurrentThread.context.
    {$ifdef cpu32}
eip
    {$else}
      Rip
    {$endif}
    := disassemblerview.selected_address;
    debuggerthread.CurrentThread.setContext;
    debuggerthread.CurrentThread.update_memory_browser_context;
    update_debug_context(debuggerthread.CurrentThread.Handle,
      debuggerthread.CurrentThread.ThreadId);
  end;

end;

procedure t_memory_browser.mi_gnu_assembler_click(Sender: TObject);
var
  gnua: tfrm_auto_inject;
begin
  gnua := tfrm_auto_inject.Create(self);
  gnua.script_mode := sm_gnu_assembler;
  gnua.Show;
end;

procedure t_memory_browser.mi_binutils_select_click(Sender: TObject);
var
  id: integer;
begin
  if (Sender is TMenuItem) then
  begin
    id := tmenuitem(Sender).tag;
    if (id < 0) or (id >= binutilslist.Count) then
    begin
      default_binutils := nil;
      mi_disassembler_type.Enabled := True;
    end
    else
    begin
      default_binutils := t_bin_utils(binutilslist[id]);
      mi_disassembler_type.Enabled := False;
    end;
  end;
end;

procedure t_memory_browser.mi_run_unhandled_click(Sender: TObject);
begin
  if debuggerthread <> nil then
    debuggerthread.continue_debugging(co_run, 0, False);

  on_memory_viewer_running;
  Caption := rs_memory_viewer_running;
end;

procedure t_memory_browser.mi_show_relative_click(Sender: TObject);
begin
  if mi_show_relative.Checked then
  begin
    if hexview.HasSelection then
    begin
      hexview.relative_base := hexview.SelectionStart;
      hexview.use_relative_base := True;
    end
    else
    begin
      hexview.relative_base := hexview.top_address;
      hexview.use_relative_base := True;
    end;
  end
  else
    hexview.use_relative_base := False;

  hexview.update;
end;

procedure t_memory_browser.mi_sv_copy_click(Sender: TObject);
var
  i, j: integer;
  s: TStringList;
  str: string;
begin
  s := TStringList.Create;
  try

    for i := 0 to lv_stacktrace_data.Items.Count - 1 do
    begin
      if lv_stacktrace_data.Items[i].Selected then
      begin
        str := PadRight(lv_stacktrace_data.items[i].Caption, 20);

        for j := 0 to lv_stacktrace_data.items[i].SubItems.Count - 1 do
          str := str + ' - ' + PadRight(lv_stacktrace_data.items[i].SubItems[j], 20);

        s.add(str);
      end;

    end;

    clipboard.AsText := s.Text;

  finally
    s.Free;
  end;

end;

procedure t_memory_browser.mi_unexpected_exception_break_option_click(Sender: TObject);
begin
  case TMenuItem(Sender).tag of
    0: unexpected_exception_action := uea_ignore;
    1: unexpected_exception_action := uea_break;
    2: unexpected_exception_action := uea_break_if_in_region;
  end;
end;

procedure t_memory_browser.pm_registers_popup(Sender: TObject);
begin
  mi_follow_in_hexview.Checked := (follow_register <> nil) and (pm_registers.PopupComponent <> nil) and
    (pm_registers.PopupComponent.Tag = ptruint(follow_register));
end;

procedure t_memory_browser.pm_stacktrace_popup(Sender: TObject);
var
  i: integer;
  x: ptruint;
  s: string;
  haserror: boolean = True;
begin
  if processhandler.is64Bit then
  begin
    mi_add_esp.Caption := '(rsp+*)';
    mi_add_ebp.Caption := '(rbp+*)';
  end else
  begin
    mi_add_esp.Caption := '(esp+*)';
    mi_add_ebp.Caption := '(ebp+*)';
  end;

  if lv_stacktrace_data.Selected <> nil then
  begin
    s := lv_stacktrace_data.Selected.Caption;
    i := pos('(', s);
    if i > 0 then
      s := copy(s, 1, i - 1);

    x := symhandler.get_address_from_name(s, False, haserror);

    if not haserror then
      mi_add_ref.Caption := format('(ref+*) Ref will be %x', [x]);
  end;
end;

procedure t_memory_browser.register_view_resize(Sender: TObject);
begin
  {$ifndef darwin}
  if scrollbox1.VertScrollBar.IsScrollBarVisible then
    sb_show_floats.Left := scrollbox1.VertScrollBar.ClientSizeWithBar - sb_show_floats.Width
  else
    sb_show_floats.Left := scrollbox1.VertScrollBar.ClientSizeWithoutBar - sb_show_floats.Width;
  {$endif}
end;

procedure t_memory_browser.mi_add_ref_click(Sender: TObject);
var
  i: integer;
  s: string;
  haserror: boolean = True;
  x: ptruint;
begin
  if lv_stacktrace_data.Selected <> nil then
  begin
    s := lv_stacktrace_data.Selected.Caption;
    i := pos('(', s);
    if i > 0 then
      s := copy(s, 1, i - 1);

    x := symhandler.get_address_from_name(s, False, haserror);

    if not haserror then
    begin
      stack_reference := x;
      reload_stacktrace;
    end;
  end
  else
  begin
    mi_add_esp.Checked := True;
    reload_stacktrace;
  end;
end;

procedure t_memory_browser.mi_break_on_exceptions_click(Sender: TObject);
var
  n: TNotifyEvent;
begin
  mi_exception_region_seperator.Visible := unexpected_exception_action in
    [uea_break, uea_break_if_in_region];
  mi_exception_region_auto_add_allocs.Visible := unexpected_exception_action = uea_break_if_in_region;
  mi_exception_region_manage_list.Visible := unexpected_exception_action = uea_break_if_in_region;
  mi_exception_ignore_list.Visible := unexpected_exception_action in
    [uea_break, uea_break_if_in_region];

  n := mi_exception_region_auto_add_allocs.OnClick;
  mi_exception_region_auto_add_allocs.OnClick := nil;
  mi_exception_region_auto_add_allocs.Checked := allocs_add_to_unexpected_exception_list;
  mi_exception_region_auto_add_allocs.OnClick := n;

  mi_unexpected_exception_break_never.Checked := unexpected_exception_action = uea_ignore;
  mi_unexpected_exception_break_always.Checked := unexpected_exception_action = uea_break;
  mi_unexpected_exception_break_if_in_region.Checked :=
    unexpected_exception_action = uea_break_if_in_region;

end;

procedure t_memory_browser.mi_change_protection_click(Sender: TObject);
var
  protection: dword;
  oldprotect: dword;

  l: integer;
begin

  case (Sender as TMenuItem).Tag of
    0: protection := PAGE_EXECUTE_READWRITE;
    1: protection := PAGE_EXECUTE_READ;
    2: protection := PAGE_READWRITE;
    3: protection := PAGE_READONLY;
    else
      protection := PAGE_EXECUTE_READWRITE;
  end;

  l := max(1, hexview.SelectionStop - hexview.SelectionStart + 1);

  if hexview.HasSelection then
    VirtualProtectEx(processhandle, pointer(hexview.SelectionStart), l, protection, oldprotect)
  else
    VirtualProtectEx(processhandle, pointer(hexview.Address), l, protection, oldprotect);

end;

procedure t_memory_browser.mi_exception_ignore_list_click(Sender: TObject);
begin
  if frm_exception_ignore_list = nil then
    frm_exception_ignore_list := tfrm_exception_ignore_list.Create(self);

  frm_exception_ignore_list.Show;
end;

procedure t_memory_browser.mi_exception_region_auto_add_allocs_click(Sender: TObject);
var
  n: TNotifyEvent;
begin
  if frm_exception_region_list <> nil then
  begin
    n := frm_exception_region_list.cb_auto_add_allocs.OnChange;
    frm_exception_region_list.cb_auto_add_allocs.OnChange := nil;
    frm_exception_region_list.cb_auto_add_allocs.Checked :=
      mi_exception_region_auto_add_allocs.Checked;
    frm_exception_region_list.cb_auto_add_allocs.OnChange := n;
  end;

  allocs_add_to_unexpected_exception_list := mi_exception_region_auto_add_allocs.Checked;
end;

procedure t_memory_browser.mi_exception_region_manage_list_click(Sender: TObject);
begin
  if frm_exception_region_list = nil then
    frm_exception_region_list := tfrm_exception_region_list.Create(self);

  frm_exception_region_list.Show;
end;

procedure t_memory_browser.mi_hv_back_click(Sender: TObject);
begin
  hexview.back;
end;

procedure t_memory_browser.mi_hv_follow_click(Sender: TObject);
begin
  hexview.follow;
end;

procedure t_memory_browser.set_bookmark_click(Sender: TObject);
var
  id: integer;
begin
  if (Sender = nil) or (not (Sender is TMenuItem)) then exit;
  id := TMenuItem(Sender).Tag;

  if (id < 0) or (id > 9) then exit;

  if disassemblerview.selected_address = bookmarks[id].last_address then
  begin

    bookmarks[id].addressString := '';
    bookmarks[id].last_address := 0;
    bookmarks[id].set_mi.Caption := format(rs_mb_bookmark, [id]);
    bookmarks[id].goto_mi.Caption := bookmarks[id].set_mi.Caption;
  end
  else
  begin

    bookmarks[id].addressString := symhandler.get_name_from_address(
      disassemblerview.selected_address);
    bookmarks[id].last_address := disassemblerview.selected_address;
    bookmarks[id].set_mi.Caption := format(rs_mb_bookmark2, [id, bookmarks[id].addressString]);
    bookmarks[id].goto_mi.Caption := bookmarks[id].set_mi.Caption;
  end;
end;

procedure t_memory_browser.goto_bookmark_click(Sender: TObject);
var
  err: boolean;
  id: integer;
  newaddress: ptruint;
  s: string;
begin
  if (Sender = nil) or (not (Sender is TComponent)) then exit;
  id := TComponent(Sender).Tag;

  if (id < 0) or (id > 9) then exit;
  if bookmarks[id].addressString = '' then exit;

  s := bookmarks[id].addressString;
  newaddress := symhandler.get_address_from_name(s, False, err);
  if err then
    newaddress := bookmarks[id].last_address;

  disassemblerview.selected_address := newaddress;
end;

procedure t_memory_browser.makepagewritable1_click(Sender: TObject);
begin
end;

procedure t_memory_browser.FormActivate(Sender: TObject);
begin
  disassemblerview.last_form_active_event := getTickCount64;
end;

procedure t_memory_browser.debug1_click(Sender: TObject);
var
  attached: boolean;
begin

  attached := debuggerthread <> nil;
  mi_debug_run.Enabled := attached;
  mi_debug_step.Enabled := attached;
  mi_debug_step_over.Enabled := attached;
  mi_debug_execute_till_return.Enabled := attached;
  mi_debug_run_till.Enabled := attached;
  mi_debug_set_address.Enabled := attached;
end;

procedure t_memory_browser.mi_text_encoding_click(Sender: TObject);
begin
  if mi_text_encoding_ascii.Checked then
    hexview.CharEncoding := ce_ascii
  else
  if mi_text_encoding_code_page.Checked then
    hexview.CharEncoding := ce_codepage
  else
  if mi_text_encoding_utf8.Checked then
    hexview.CharEncoding := ceUtf8
  else
    hexview.CharEncoding := ceUtf16;
end;

procedure t_memory_browser.mi_copy_bytes_only_click(Sender: TObject);
var
  start, stop: ptruint;
  l, i: integer;
  x: string;
  x2: ptrUint;
  buf: pbytearray;

  Result: string;
begin

  start := minX(disassemblerview.selected_address, disassemblerview.selected_address2);
  stop := maxX(disassemblerview.selected_address, disassemblerview.selected_address2);

  disassemble(stop, x);

  l := stop - start;

  if l < 65535 then
  begin
    getmem(buf, l);
    try
      if readprocessmemory(processhandle, pointer(start), buf, l, x2) then
      begin
        Result := '';
        for i := 0 to l - 1 do
          Result := Result + inttohex(buf[i], 2) + ' ';

        Clipboard.AsText := copy(Result, 1, length(Result) - 1);
      end;
    finally
      freememandnil(buf);

    end;
  end;
end;

procedure t_memory_browser.mi_dissect_data2_click(Sender: TObject);
begin
  if frm_structures2.Count > 0 then
  begin

    tfrm_structures2(frm_structures2[0]).Show;
  end
  else
  begin

    with tfrm_structures2.Create(application) do
    begin
      initialaddress := memoryaddress;
      Show;

      if initialaddress = 0 then
        addColumn;
    end;
  end;
end;

procedure t_memory_browser.mi_pointer_spider_click(Sender: TObject);
begin
  if frm_string_pointer_scan = nil then
    frm_string_pointer_scan := tfrm_string_pointer_scan.Create(application);

  frm_string_pointer_scan.rb_datascan.Checked := True;
  frm_string_pointer_scan.edt_base.Text := inttohex(hexview.address, 8);

  frm_string_pointer_scan.Show;
end;

procedure t_memory_browser.mi_select_current_function_click(Sender: TObject);
var
  start, stop: ptrUint;
  pa, a: ptruint;

  d: t_disassembler;
  s: string;
  infloop: integer;
begin

  d := t_disassembler.Create;
  try
    start := disassemblerview.selected_address;

    stop := start;
    a := stop;

    infloop := 0;
    while infloop < 100000 do
    begin
      Inc(infloop);

      pa := a;
      d.disassemble(a, s);

      if (length(d.LastDisassembleData.Bytes) >= 2) and (d.LastDisassembleData.Bytes[0] = 0) and
        (d.LastDisassembleData.Bytes[1] = 0) then
      begin
        stop := pa;
        break;
      end;

      if (d.LastDisassembleData.opcode = '??') or (d.LastDisassembleData.opcode = 'ret') or
        (d.LastDisassembleData.opcode = 'int 3') or (d.LastDisassembleData.opcode = 'nop') then
      begin
        stop := pa;
        break;
      end;

      if (d.LastDisassembleData.isjump) and (not d.LastDisassembleData.iscall) then
      begin

        if d.LastDisassembleData.parameter_value_type = dvt_address then
        begin
          if isAddress(d.LastDisassembleData.parameterValue) then
          begin
            if d.LastDisassembleData.parameterValue < start then
            begin
              start := d.LastDisassembleData.parameterValue;
              continue;
            end;

            if d.LastDisassembleData.parameterValue > pa then
            begin
              stop := d.LastDisassembleData.parameterValue;
              a := stop;
              continue;
            end;

            if (d.LastDisassembleData.parameterValue <= a) and
              (d.LastDisassembleData.opcode = 'jmp') then
            begin
              stop := pa;
              break;
            end;
          end;

        end;
      end;

    end;

    infloop := 0;

    pa := start;
    d.disassemble(pa, s);

    while infloop < 100000 do
    begin
      Inc(infloop);

      a := previous_opcode(pa);
      pa := a;
      d.disassemble(a, s);

      if (length(d.LastDisassembleData.Bytes) >= 2) and (d.LastDisassembleData.Bytes[0] = 0) and
        (d.LastDisassembleData.Bytes[1] = 0) then
      begin
        start := a;
        break;
      end;

      if (d.LastDisassembleData.opcode = '??') or (d.LastDisassembleData.opcode = 'ret') or
        (d.LastDisassembleData.opcode = 'int 3') then
      begin
        start := a;
        break;
      end;

      if processhandler.is64Bit then
      begin

        if (pa mod $10 = 0) and (d.LastDisassembleData.opcode = 'sub') then
        begin
          if pos('rsp,', lowercase(d.LastDisassembleData.parameters)) > 0 then
          begin
            start := pa;
            break;
          end;
        end;
      end
      else
      begin

        if (d.LastDisassembleData.opcode = 'push') then
        begin
          if lowercase(d.LastDisassembleData.parameters) = 'ebp' then
          begin
            start := pa;
            break;
          end;
        end;
      end;

    end;

  finally
    d.Free;
  end;

  disassemblerview.selected_address := start;
  disassemblerview.selected_address2 := stop;
end;

procedure t_memory_browser.mi_data_break_point_menu_click(Sender: TObject);
begin

end;

procedure t_memory_browser.mi_watch_access_click(Sender: TObject);
var
  a, a2: ptruint;
  bpm: t_breakpoint_method;
begin
  try
    if (startdebuggerifneeded(True)) and (hexview.hasSelection) then
    begin
      hexview.get_selection_range(a, a2);

      bpm := bpm_debug_register;
      if mi_watch_bp_exception.Checked then
        bpm := bpm_exception
      else
      if mi_watch_bpdeengvm.Checked then
        bpm := bpm_deengvm;

      DebuggerThread.set_on_access_breakpoint(a, 1 + (a2 - a), bpm);
      hexview.Update;
    end;
  except
    on e: Exception do
      messagedlg(e.message, mtError, [mbOK], 0);
  end;

end;

procedure t_memory_browser.mi_watch_write_click(Sender: TObject);
var
  a, a2: ptruint;
  bpm: t_breakpoint_method;
begin
  try
    if (startdebuggerifneeded(True)) and (hexview.hasSelection) then
    begin
      hexview.get_selection_range(a, a2);

      bpm := bpm_debug_register;
      if mi_watch_bp_exception.Checked then
        bpm := bpm_exception
      else
      if mi_watch_bpdeengvm.Checked then
        bpm := bpm_deengvm;

      DebuggerThread.set_on_write_breakpoint(a, 1 + (a2 - a), bpm);
      hexview.Update;
    end;
  except
    on e: Exception do
      messagedlg(e.message, mtError, [mbOK], 0);
  end;

end;

procedure t_memory_browser.mi_break_and_trace_click(Sender: TObject);
var
  bpm: t_breakpoint_method;
begin
  bpm := bpm_debug_register;
  if mi_watch_bp_exception.Checked then
    bpm := bpm_exception
  else
  if mi_watch_bpdeengvm.Checked then
    bpm := bpm_deengvm;

  tfrm_tracer.create_with_breakpoint_method_set(self, True, False, bpm).Show;
end;

procedure t_memory_browser.MenuItem9Click(Sender: TObject);
var
  stime: string;
begin
  stime := IntToStr(hexview.fadetimer);
  if InputQuery(rs_how_long_should_a_change_be_shown, rs_change_display_fader, stime) then
    hexview.fadeTimer := StrToInt(stime);
end;

procedure t_memory_browser.mi_add_esp_click(Sender: TObject);
begin
  reload_stacktrace;
end;

procedure t_memory_browser.mi_conditional_break_click(Sender: TObject);
var
  script: string;
  easy: boolean;
  bp: PBreakpoint;
begin
  bp := debuggerthread.is_breakpoint(disassemblerview.selected_address);
  if bp <> nil then
  begin
    Inc(bp.referencecount);
    try
      with tfrm_breakpoint_condition.Create(self) do
      begin
        script := debuggerthread.getbreakpointcondition(bp, easy);

        if script = '' then
        begin
          script := last_breakpoint_condition.script;
          easy := last_breakpoint_condition.easy;

          if script = '' then
            easy := True;
        end;

        if easy then
          edt_easy.Text := script
        else
          m_complex.Text := script;

        rb_easy.Checked := easy;
        rb_complex.Checked := not easy;

        if showmodal = mrOk then
        begin
          easy := rb_easy.Checked;
          if easy then
            script := edt_easy.Text
          else
            script := m_complex.Text;

          last_breakpoint_condition.script := script;
          last_breakpoint_condition.easy := easy;

          debuggerthread.setbreakpointcondition(bp, easy, script);
        end;

        Free;
      end;

    finally
      Dec(bp.referencecount);
    end;

  end;
end;

procedure t_memory_browser.mi_delete_bp_click(Sender: TObject);
var
  bp: PBreakpoint;
  a, a2: ptruint;
begin
  if (debuggerthread <> nil) then
  begin
    hexview.get_selection_range(a, a2);

    debuggerthread.lock_bp_list;
    try
      repeat
        bp := debuggerthread.is_breakpoint(a, a2);
        if bp <> nil then
          debuggerthread.remove_breakpoint(bp);
      until bp = nil;

    finally
      debuggerthread.unlock_bp_list;
    end;
    hexview.update;
  end;
end;

procedure t_memory_browser.mi_arch_change_click(Sender: TObject);
begin
  if mi_arch_autodetect.Checked then
    visible_disassembler.architecture := darchAutoDetect
  else
  if mi_arch_x86.Checked then
    visible_disassembler.architecture := darchX86
  else
    visible_disassembler.architecture := darchArm;

  disassemblerview.Update;

  if ssCtrl in GetKeyShiftState then
  begin
    case visible_disassembler.architecture of
      darchX86: processhandler.system_architecture := arch_x86;
      darchArm: processhandler.system_architecture := arch_arm;
    end;
  end;
end;

procedure t_memory_browser.mi_disassembly_autodetect_click(Sender: TObject);
begin
  if mi_disassembly_autodetect.Checked then
    visible_disassembler.is64bitOverride := False
  else
  if mi_disassembly32.Checked then
  begin
    visible_disassembler.is64bitOverride := True;
    visible_disassembler.is64bitOverridestate := False;
  end
  else
  begin
    visible_disassembler.is64bitOverride := True;
    visible_disassembler.is64bitOverridestate := True;
  end;

  default_disassembler.is64bitOverride := visible_disassembler.is64bitoverride;
  default_disassembler.is64bitOverridestate := visible_disassembler.is64bitOverridestate;

  disassemblerview.update;

  if ssCtrl in GetKeyShiftState then
  begin
    if mi_disassembly32.Checked then
      processhandler.is64Bit := False
    else
      processhandler.is64Bit := True;
  end;

end;

procedure t_memory_browser.mi_find_what_accesses_click(Sender: TObject);
var
  a, a2: ptruint;
  bpm: t_breakpoint_method;
begin
  if (startdebuggerifneeded(True)) and (hexview.hasSelection) then
  begin
    hexview.get_selection_range(a, a2);

    bpm := bpm_debug_register;
    if mi_watch_bp_exception.Checked then
      bpm := bpm_exception
    else
    if mi_watch_bpdeengvm.Checked then
      bpm := bpm_deengvm;

    DebuggerThread.find_what_accesses(a, 1 + (a2 - a), bpm);
    hexview.Update;
  end;
end;

procedure t_memory_browser.mi_find_what_writes_click(Sender: TObject);
var
  a, a2: ptruint;
  bpm: t_breakpoint_method;
begin
  if (startdebuggerifneeded(True)) and (hexview.hasSelection) then
  begin
    hexview.get_selection_range(a, a2);

    bpm := bpm_debug_register;
    if mi_watch_bp_exception.Checked then
      bpm := bpm_exception
    else
    if mi_watch_bpdeengvm.Checked then
      bpm := bpm_deengvm;

    DebuggerThread.find_what_writes(a, 1 + (a2 - a), bpm);
    hexview.Update;
  end;

end;

procedure t_memory_browser.mi_sep_click(Sender: TObject);
begin
  hexview.bytes_per_seperator := TMenuItem(Sender).Tag;
end;

procedure t_memory_browser.mi_show_in_hexview_click(Sender: TObject);
begin
  hexview.address := p_context_element_register(pm_registers.PopupComponent.Tag)^.getValue(context);
end;

procedure t_memory_browser.mi_text_preferences_click(Sender: TObject);
var
  x: tfrm_memview_preferences;
  i: t_disassembler_view_colors_state;
  reg: tregistry;
  fd: TFontData;
begin

  with tfrm_memview_preferences.Create(self) do
  begin
    fd := Graphics.GetFontData(disassemblerview.font.handle);
    font_dialog1.font.Name := fd.Name;
    font_dialog1.font.Height := fd.Height;
    font_dialog1.font.Pitch := fd.Pitch;
    font_dialog1.font.Style := fd.Style;
    font_dialog1.font.CharSet := fd.CharSet;
    font_dialog1.font.Quality := fd.Quality;
    font_dialog1.font.Orientation := fd.Orientation;

    btn_font.Caption := font_dialog1.Font.Name + ' ' + IntToStr(font_dialog1.Font.Size);

    fd := Graphics.GetFontData(hexview.hex_font.handle);
    font_dialog2.font.Name := fd.Name;
    font_dialog2.font.Height := fd.Height;
    font_dialog2.font.Pitch := fd.Pitch;
    font_dialog2.font.Style := fd.Style;
    font_dialog2.font.CharSet := fd.CharSet;
    font_dialog2.font.Quality := hexview.hex_font.Quality;

    font_dialog2.font.Orientation := fd.Orientation;
    cb_font_quality.ItemIndex := integer(hexview.hex_font.Quality);
    btn_hex_font.Caption := font_dialog2.Font.Name + ' ' + IntToStr(font_dialog2.Font.Size);

    fd := Graphics.GetFontData(scrollbox1.Font.Reference.Handle);
    font_dialog3.font.Name := fd.Name;
    font_dialog3.font.Height := fd.Height;
    font_dialog3.font.Pitch := fd.Pitch;
    font_dialog3.font.Style := fd.Style;
    font_dialog3.font.CharSet := fd.CharSet;
    font_dialog3.font.Quality := scrollbox1.Font.Quality;
    font_dialog3.font.Orientation := fd.Orientation;
    btn_register_view_font.Caption := font_dialog3.Font.Name + ' ' + IntToStr(font_dialog3.Font.Size);

    colors := disassemblerview.colors;

    cb_color_group_change(cb_color_group);

    lbl_call.font.color := disassemblerview.jl_call_color;
    lbl_unconditional_jump.font.color := disassemblerview.jl_un_conditional_jump_color;
    lbl_conditional_jump.font.color := disassemblerview.jl_conditional_jump_color;
    jl_thickness := disassemblerview.jl_thickness;
    jl_spacing := disassemblerview.jl_spacing;
    space_above_lines := disassemblerview.space_above_lines;
    space_below_lines := disassemblerview.space_below_lines;
    hex_space_between_lines := hexview.space_between_lines;
    cb_show_status_bar.Checked := hexview.statusbar.Visible;

    {$ifdef USELAZFREETYPE}
    cb_original_rendering_system.checked:=use_original_rendering_system;
    {$endif}

    cb_center_disassembler_when_outside_view.Checked :=
      disassemblerview.center_on_address_change_outside_view;

    lbl_hex_normal.font.color := hexview.normal_font_color;
    lbl_hex_normal.color := hexview.normal_background_color;
    lbl_hex_static.font.color := hexview.static_font_color;
    lbl_hex_static.color := hexview.static_background_color;
    lbl_hex_highlighted.font.color := hexview.highlighted_font_color;
    lbl_hex_highlighted.color := hexview.highlighted_background_color;
    lbl_hex_editing.font.color := hexview.editing_font_color;
    lbl_hex_editing.color := hexview.editing_background_color;
    lbl_hex_secondary_editing.font.color := hexview.secondaryediting_font_color;
    lbl_hex_secondary_editing.color := hexview.secondaryediting_background_color;
    lbl_hex_breakpoint.font.color := hexview.breakpoint_font_color;
    lbl_hex_breakpoint.color := hexview.breakpoint_background_color;
    lbl_hex_different.font.color := hexview.different_font_color;
    lbl_hex_different.color := hexview.different_background_color;

    lbl_hex_top_line.Font.color := hexview.toplinecolor;
    lbl_hex_seperator.Font.color := hexview.seperator_color;
    lbl_hex_cursor.Font.color := hexview.cursorcolor;
    lbl_hex_fadecolor.font.color := hexview.normal_font_color;
    lbl_hex_fadecolor.color := hexview.fade_color;

    lbl_reg_high_light_change.color := f_changed_register_color;
    lbl_reg_high_light_access.color := f_accessed_register_color;

    if showmodal = mrOk then
    begin

      {$ifdef USELAZFREETYPE}
      use_original_rendering_system:=cb_original_rendering_system.checked;
      {$endif}
      disassemblerview.Font.Assign(font_dialog1.Font);
      disassemblerview.Font.style := [];
      disassemblerview.colors := colors;
      disassemblerview.jl_call_color := lbl_call.font.color;
      disassemblerview.jl_un_conditional_jump_color := lbl_unconditional_jump.font.color;
      disassemblerview.jl_conditional_jump_color := lbl_conditional_jump.font.color;
      disassemblerview.space_above_lines := space_above_lines;
      disassemblerview.space_below_lines := space_below_lines;

      disassemblerview.jl_thickness := jl_thickness;
      disassemblerview.jl_spacing := jl_spacing;

      disassemblerview.center_on_address_change_outside_view :=
        cb_center_disassembler_when_outside_view.Checked;

      hexview.hex_font := font_dialog2.Font;

      hexview.normal_font_color := lbl_hex_normal.font.color;
      hexview.normal_background_color := lbl_hex_normal.color;
      hexview.static_font_color := lbl_hex_static.font.color;
      hexview.static_background_color := lbl_hex_static.color;
      hexview.highlighted_font_color := lbl_hex_highlighted.font.color;
      hexview.highlighted_background_color := lbl_hex_highlighted.color;
      hexview.editing_font_color := lbl_hex_editing.font.color;
      hexview.editing_background_color := lbl_hex_editing.color;
      hexview.secondaryediting_font_color := lbl_hex_secondary_editing.font.color;
      hexview.secondaryediting_background_color := lbl_hex_secondary_editing.color;
      hexview.breakpoint_font_color := lbl_hex_breakpoint.font.color;
      hexview.breakpoint_background_color := lbl_hex_breakpoint.color;
      hexview.different_font_color := lbl_hex_different.font.color;
      hexview.different_background_color := lbl_hex_different.color;

      hexview.toplinecolor := lbl_hex_top_line.Font.color;
      hexview.seperator_color := lbl_hex_seperator.Font.color;
      hexview.cursorcolor := lbl_hex_cursor.Font.color;
      hexview.fade_color := lbl_hex_fadecolor.color;

      f_changed_register_color := lbl_reg_high_light_change.color;
      f_accessed_register_color := lbl_reg_high_light_access.color;

      hexview.space_between_lines := hex_space_between_lines;
      hexview.statusbar.Visible := cb_show_status_bar.Checked;
      hexview.OnResize(hexview);

      scrollbox1.Font := font_dialog3.font;
      set_register_panel_font(font_dialog3.font);

      Free;
    end
    else
    begin
      Free;
      exit;
    end;
  end;

  disassemblerview.reinitialize;

  {$ifdef USELAZFREETYPE}
  cereg.writeBool('OriginalRenderingSystem', use_original_rendering_system);
  {$endif}

  reg := Tregistry.Create;
  try

    if reg.OpenKey('\Software\' + strDebloatEngine + '\Disassemblerview ' + IntToStr(
      screen.PixelsPerInch) + darkmodestring + '\', True) then
    begin
      reg.
      {$ifdef windows}
WriteBinaryData
      {$else}
        WriteString
      {$endif}
      ('colors',
        {$ifndef windows}
        bintohexs(
        {$endif}
        disassemblerview.colors, sizeof(disassemblerview.colors))
      {$ifndef windows}
        )
      {$endif}
      ;

      reg.WriteInteger('AccessedRegisterColor', integer(f_accessed_register_color));
      reg.WriteInteger('ChangedRegisterColor', integer(f_changed_register_color));

      reg.WriteInteger('jlCallColor', integer(disassemblerview.jl_call_color));
      reg.WriteInteger('jlUnconditionalJumpColor',
        integer(disassemblerview.jl_un_conditional_jump_color));
      reg.WriteInteger('jlConditionalJumpColor',
        integer(disassemblerview.jl_conditional_jump_color));

      reg.writeInteger('spaceAboveLines', disassemblerview.space_above_lines);
      reg.writeInteger('spaceBelowLines', disassemblerview.space_below_lines);
      reg.writeInteger('jlThickness', disassemblerview.jl_thickness);
      reg.writeInteger('jlSpacing', disassemblerview.jl_spacing);

      reg.WriteBool('CenterOnAddressChangeOutsideView',
        disassemblerview.center_on_address_change_outside_view);
    end;

    if reg.OpenKey('\Software\' + strDebloatEngine + '\Disassemblerview ' + IntToStr(
      screen.PixelsPerInch) + '\Font' + darkmodestring, True) then
      save_font_to_registry(disassemblerview.font, reg);

    if reg.OpenKey('\Software\' + strDebloatEngine + '\Hexview ' + IntToStr(
      screen.PixelsPerInch), True) then
    begin
      reg.writeInteger('spaceBetweenLines', hexview.space_between_lines);
      reg.WriteBool('showStatusBar', hexview.statusbar.Visible);
    end;

    if reg.openkey('\Software\' + strDebloatEngine + '\Hexview' + darkmodestring, True) then
    begin
      reg.
      {$ifdef windows}
WriteBinaryData
      {$else}
        WriteString
      {$endif}
      ('colors',
        {$ifndef windows}
        bintohexs(
        {$endif}
        hexview.colors, sizeof(hexview.colors))
      {$ifndef windows}
        )
      {$endif}
      ;
      reg.WriteInteger('SeperaterColor', hexview.fseperator_color);
      reg.WriteInteger('CursorColor', hexview.fcursorcolor);
      reg.WriteInteger('TopLineColor', hexview.ftoplinecolor);
      reg.WriteInteger('FadeColor', hexview.ffade_color);
    end;

    if reg.OpenKey('\Software\' + strDebloatEngine + '\Hexview ' + IntToStr(
      screen.PixelsPerInch) + '\Font' + darkmodestring, True) then
      save_font_to_registry(hexview.hex_font, reg);

    if reg.OpenKey('\Software\' + strDebloatEngine + '\RegisterView ' + IntToStr(
      screen.PixelsPerInch) + '\Font' + darkmodestring, True) then
      save_font_to_registry(scrollbox1.Font, reg);

  finally
    reg.Free;
  end;
end;

procedure t_memory_browser.FormShow(Sender: TObject);
var
  w: integer;
  addressSize: integer;
  byteSize: integer;
  opcode_size: integer;

  lineheight: integer;
begin
  registerpanelfont.Assign(scrollbox1.Font);

  if not posloadedfromreg then
  begin
    autosize := False;
    w := 0;
    addressSize := canvas.TextWidth('XXXXXXXXXXXXXXXX  ');
    byteSize := canvas.TextWidth('XX XX XX XX XX XX XX XX ');
    opcode_size := canvas.TextWidth('XXXX     XXX,[XXXXXXXXXXXXXXXX+XXX*X]          ');
    disassemblerview.setheaderWidth(0, addressSize);
    disassemblerview.setheaderWidth(1, byteSize);
    disassemblerview.setheaderWidth(2, opcode_size);

    lineheight := canvas.TextHeight('jxZyYqQ');

    Width := max(mainform.Width, addressSize + byteSize + opcode_size + 2 * addressSize);
    Height := ScaleY(600, 96);

    panel1.Height := clientheight div 2;

    disassemblerview.setheaderWidth(3, max(32, disassemblerview.Width -
      (disassemblerview.getheaderWidth(0) + disassemblerview.getheaderWidth(1) +
      disassemblerview.getheaderWidth(2)) - 32));

    position := poDesigned;
    position := poScreenCenter;

    posloadedfromreg := True;
  end;

  if disassemblerview <> nil then
    disassemblerview.Update;

  Sericedescriptortable1.Visible := not Is64bitOS;
  gd_tlist1.Visible := not Is64bitOS;
  id_tlist1.Visible := not Is64bitOS;

  scrollbox1.Font.Height := GetFontData(font.handle).Height;
  if scrollbox1.Font.Height > -13 then
    scrollbox1.Font.Height := -13;

  if hexview <> nil then
    hexview.statusbar.Height := Canvas.TextHeight('BLAy9qrSTt') + 3 + hexview.statusbar.BorderWidth;

  if not adjustedsize then
  begin
    tb_debug.ButtonHeight := scaley(tb_debug.ButtonHeight, DesignTimePPI);

    adjustedsize := True;
  end;

  {$ifdef darwin}

  BoundsRect:=BoundsRect;
  {$endif}

  has_been_shown := True;
end;

procedure t_memory_browser.disassemblerview_dbl_click(Sender: TObject);
var
  m: TPoint;
  a: ptruint;
  lni: p_line_number_info;
  f: tfrm_source_display;
begin

  m := disassemblerview.ScreenToClient(mouse.cursorpos);

  a := disassemblerview.get_referenced_by_line_at_pos(m);
  if a <> 0 then
  begin
    disassemblerview.selected_address := a;
    exit;
  end;

  lni := disassemblerview.get_source_code_at_pos(m);
  if lni <> nil then
  begin
    f := get_source_view_form(lni);
    if f <> nil then
      f.Show();
    exit;
  end;

  if m.x > (disassemblerview.getheaderWidth(0) + disassemblerview.getheaderWidth(
    1) + disassemblerview.getheaderWidth(2)) then
  begin
    mi_userdefined_comment.click;
    exit;
  end;

  assemble1.Click;
end;

procedure t_memory_browser.FormCreate(Sender: TObject);
var
  x: array of integer;
  reg: tregistry;
  f: TFont;
  i: integer;
  c: tcolor;
begin

  registerpanelfont := tfont.Create;

  memory_browsers.Add(self);

  bookmarks[0].set_mi := mi_set_bookmark0;
  bookmarks[1].set_mi := mi_set_bookmark1;
  bookmarks[2].set_mi := mi_set_bookmark2;
  bookmarks[3].set_mi := mi_set_bookmark3;
  bookmarks[4].set_mi := mi_set_bookmark4;
  bookmarks[5].set_mi := mi_set_bookmark5;
  bookmarks[6].set_mi := mi_set_bookmark6;
  bookmarks[7].set_mi := mi_set_bookmark7;
  bookmarks[8].set_mi := mi_set_bookmark8;
  bookmarks[9].set_mi := mi_set_bookmark9;

  bookmarks[0].goto_mi := mi_goto_bookmark0;
  bookmarks[1].goto_mi := mi_goto_bookmark1;
  bookmarks[2].goto_mi := mi_goto_bookmark2;
  bookmarks[3].goto_mi := mi_goto_bookmark3;
  bookmarks[4].goto_mi := mi_goto_bookmark4;
  bookmarks[5].goto_mi := mi_goto_bookmark5;
  bookmarks[6].goto_mi := mi_goto_bookmark6;
  bookmarks[7].goto_mi := mi_goto_bookmark7;
  bookmarks[8].goto_mi := mi_goto_bookmark8;
  bookmarks[9].goto_mi := mi_goto_bookmark9;

  scrollbox1.Font := mainform.font;
  scrollbox1.Font.Name := 'Courier New';
  scrollbox1.Font.Size := 13;

  displaytype := dt_byte;

  strace := TStringList.Create;

  disassembler := True;

  disassemblerview := t_disassemblerview.Create(self);
  disassemblerview.font := mainform.font;
  disassemblerview.Align := alClient;
  disassemblerview.Parent := panel5;
  disassemblerview.PopupMenu := debuggerpopup;
  disassemblerview.OnKeyDown := f_control1_key_down;
  disassemblerview.OnDblClick := disassemblerview_dbl_click;
  disassemblerview.top_address := $00400000;
  disassemblerview.Name := 'DisassemblerView';

  if GetFontData(disassemblerview.font.handle).Height > -13 then
    disassemblerview.font.Height := -13;

  hexview := t_hex_view.Create(self);
  hexview.Align := alClient;
  hexview.parent := panel3;
  hexview.popupmenu := memorypopup;

  hexview.OnKeyDown := hexview_key_down;
  hexview.Name := 'HexadecimalView';

  {$ifdef USELAZFREETYPE}
;
  use_original_rendering_system:=cereg.readBool('OriginalRenderingSystem');
  {$endif}

  f := TFont.Create;
  reg := Tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\Disassemblerview ' + IntToStr(
      screen.PixelsPerInch) + '\Font' + darkmodestring, False) then
    begin
      load_font_from_registry(f, reg);
      disassemblerview.font := f;
    end;

    if reg.OpenKey('\Software\' + strDebloatEngine + '\Disassemblerview ' + IntToStr(
      screen.PixelsPerInch) + darkmodestring + '\', False) then
    begin
      if reg.ValueExists('colors') then
      begin
        {$ifdef windows}
        reg.ReadBinaryData('colors', disassemblerview.colors, sizeof(disassemblerview.colors));
        {$else}
        HexToBin(PChar(reg.ReadString('colors')), PChar(@disassemblerview.colors),
          sizeof(disassemblerview.colors));
        {$endif}
      end;

      if reg.ValueExists('AccessedRegisterColor') then
        f_accessed_register_color := tcolor(reg.ReadInteger('AccessedRegisterColor'));

      if reg.ValueExists('ChangedRegisterColor') then
        f_changed_register_color := tcolor(reg.ReadInteger('ChangedRegisterColor'));

      if reg.ValueExists('jlCallColor') then
        disassemblerview.jl_call_color := tcolor(reg.ReadInteger('jlCallColor'));

      if reg.ValueExists('jlUnconditionalJumpColor') then
        disassemblerview.jl_un_conditional_jump_color :=
          tcolor(reg.ReadInteger('jlUnconditionalJumpColor'));

      if reg.ValueExists('jlConditionalJumpColor') then
        disassemblerview.jl_conditional_jump_color :=
          tcolor(reg.ReadInteger('jlConditionalJumpColor'));

      if reg.ValueExists('spaceAboveLines') then
        disassemblerview.space_above_lines := reg.ReadInteger('spaceAboveLines');

      if reg.ValueExists('spaceBelowLines') then
        disassemblerview.space_below_lines := reg.ReadInteger('spaceBelowLines');

      if reg.ValueExists('jlThickness') then
        disassemblerview.jl_thickness := reg.ReadInteger('jlThickness');

      if reg.ValueExists('jlSpacing') then
        disassemblerview.jl_spacing := reg.ReadInteger('jlSpacing');

      if reg.ValueExists('CenterOnAddressChangeOutsideView') then
        disassemblerview.center_on_address_change_outside_view :=
          reg.ReadBool('CenterOnAddressChangeOutsideView');

      disassemblerview.reinitialize;
    end;

    if reg.OpenKey('\Software\' + strDebloatEngine + '\Hexview ' + IntToStr(
      screen.PixelsPerInch), False) then
    begin
      if reg.ValueExists('spaceBetweenLines') then
        hexview.space_between_lines := reg.ReadInteger('spaceBetweenLines');

      if reg.ValueExists('showStatusBar') then
        hexview.statusbar.Visible := reg.ReadBool('showStatusBar');

    end;

    if reg.openkey('\Software\' + strDebloatEngine + '\Hexview' + darkmodestring, True) then
    begin
      if reg.ValueExists('colors') then
      begin
        {$ifdef windows}
        reg.ReadBinaryData('colors', hexview.colors, sizeof(hexview.colors));
        {$else}
        HexToBin(PChar(reg.ReadString('colors')), PChar(@hexview.colors), sizeof(hexview.colors));
        {$endif}
      end;

      if reg.ValueExists('SeperaterColor') then
        hexview.fseperator_color := reg.ReadInteger('SeperaterColor');
      if reg.ValueExists('CursorColor') then  hexview.fcursorcolor := reg.ReadInteger('CursorColor');
      if reg.ValueExists('TopLineColor') then
        hexview.ftoplinecolor := reg.ReadInteger('TopLineColor');
      if reg.ValueExists('FadeColor') then  hexview.ffade_color := reg.ReadInteger('FadeColor');
    end;

    if reg.OpenKey('\Software\' + strDebloatEngine + '\Hexview ' + IntToStr(
      screen.PixelsPerInch) + '\Font' + darkmodestring, False) then
    begin
      load_font_from_registry(f, reg);
      hexview.hex_font := f;
    end;

    if reg.OpenKey('\Software\' + strDebloatEngine + '\RegisterView ' + IntToStr(
      screen.PixelsPerInch) + '\Font' + darkmodestring, False) then
    begin
      load_font_from_registry(f, reg);

      set_register_panel_font(f);
    end
    else
    begin
      f.Assign(scrollbox1.font);
      f.size := 12;
      set_register_panel_font(f);
    end;

  finally
    f.Free;
    reg.Free;
  end;

  memoryaddress := $00400000;
  memorylabelcount := 0;

  Highlightcolor := clHighlight;

  disassembler_history := TStringList.Create;
  memorybrowser_history := TStringList.Create;
  assembler_history := TStringList.Create;

  showvalues := True;
  sb_show_floats.left := scrollbox1.Clientwidth - sb_show_floats.Width;

  f_stacktrace_size := 4096;

  setlength(x, 0);

  if load_form_position(self, x) then
  begin
    disassemblerview.setheaderWidth(0, x[0]);
    disassemblerview.setheaderWidth(1, x[1]);
    disassemblerview.setheaderWidth(2, x[2]);
    disassemblerview.setheaderWidth(3, x[3]);

    if length(x) >= 6 then
    begin
      panel1.Height := x[4];
      register_view.Width := x[5];
    end;

    if length(x) >= 8 then
    begin
      mi_show_symbols.Checked := x[6] = 1;
      mi_show_module_addresses.Checked := (x[7] and 1) = 1;
      mi_show_section_addresses.Checked := (x[7] and 2) = 2;

      symhandler.showsymbols := mi_show_symbols.Checked;
      symhandler.showmodules := mi_show_module_addresses.Checked;
      symhandler.showsections := mi_show_section_addresses.Checked;
    end;

    if length(x) >= 10 then
    begin
      if x[9] <> 0 then
        hexview.locked_row_size := x[9];
    end;

    if length(x) >= 11 then
    begin
      mi_kernelmode_symbols.Checked := x[10] = 1;
      symhandler.kernelsymbols := mi_kernelmode_symbols.Checked;
    end;

    if length(x) >= 12 then
      pnl_stacktrace.Width := x[11];

    setlength(x, 0);
    posloadedfromreg := True;
  end;

  scrollbox1.on_v_scroll := Scrollboxscroll;

  disassemblerview.reinitialize;
  follow_register := nil;

  {$ifdef darwin}
  inject_dll1.Caption:=rs_inject_dylib;
  mi_change_protection_rwe.enabled:=false;
  mi_change_protection_rwe.visible:=false;
  {$endif}

  if should_apps_use_dark_mode() then
  begin
    f_accessed_register_color := clBlue;
    f_changed_register_color := clred;
  end
  else
  begin
    f_accessed_register_color := clAqua;
    f_changed_register_color := clred;
  end;

  lbl_registers.font.color := clWindowtext;
  s_registers.pen.color := clWindowtext;

  lbl_flags.font.color := clWindowtext;
  sFlags.pen.color := clWindowtext;

  lbl_special.font.color := clWindowtext;
  s_special.Pen.color := clWindowtext;

end;

procedure t_memory_browser.Scrollboxscroll(Sender: TObject);
begin

end;

procedure t_memory_browser.goto1_click(Sender: TObject);
var
  newaddress: string;
  canceled: boolean;
  old: ptruint;
begin
  old := hexview.SelectionStart;
  if old = 0 then old := memoryaddress;

  newaddress := input_box_top(rs_goto_address, rs_fill_in_the_address_you_want_to_go_to,
    IntTohex(old, 8), True, canceled, memorybrowser_history);

  if (canceled) then
    exit;

  try
    hexview.address := getaddress(newaddress);
  except
    try
      hexview.address := symhandler.get_address_from_name(newaddress);
    except
      on e: Exception do
      begin
        MessageDlg(e.message, mtError, [mbOK], 0);
        exit;
      end
    end;
  end;

  if old <> hexview.address then
    hexview.history.Push(pointer(old));

  hexview.SetFocus;
end;

procedure t_memory_browser.FormResize(Sender: TObject);
begin

  if disassemblerview <> nil then
    disassemblerview.Update;

end;

procedure t_memory_browser.splitter2_moved(Sender: TObject);
begin

end;

procedure t_memory_browser.timer2_timer(Sender: TObject);
var
  mm: TMemoryManager;
  h: THeapStatus;
  rollover: integer;
  timetaken: qword;
  before, after, diff: int64;
begin
  if Visible then
  begin
    try
      GetMemoryManager(mm);

      timetaken := GetTickCount64;

      if hexview <> nil then
      begin

        hexview.update;

      end;

      if disassemblerview <> nil then
      begin

        disassemblerview.Update;

      end;

      if processhandler.is_network then
        rollover := 250
      else
        rollover := 50;

      lastmodulelistupdate := (lastmodulelistupdate + 1) mod rollover;
      if lastmodulelistupdate = 0 then
        if symhandler <> nil then
        begin

          symhandler.load_module_list;

        end;

      timetaken := GetTickCount64 - timetaken;
      if (timetaken > timer2.interval) and (timer2.interval < 5000) then
      begin
        timer2.Enabled := False;
        timer2.interval := timer2.interval + 100;
        timer2.Enabled := True;
      end;

      if (timetaken < timer2.interval) and (timer2.Interval > 200) then
        timer2.interval := max(250, timer2.interval - 100);

    except
      on e: Exception do
      begin
        outputdebugstring('memorybrowser timer2 error: ' + e.message);
        timer2.Enabled := False;
        MessageDlg('Error in memview update timer:' + e.message, mtError, [mbOK], 0);
      end;
    end;
  end;
end;

procedure t_memory_browser.mi_replace_with_nops_click(Sender: TObject);
var
  codelength: dword;
  written: dword;
  bla: string;
  i, j: integer;
  nops: array of byte;
  a, a2: ptrUint;
  original: dword;

  mbi: _MEMORY_BASIC_INFORMATION;

  e: boolean;
begin
  a := disassemblerview.selected_address;

  for i := 0 to advanced_options.Count - 1 do
  begin
    if advanced_options.code[i] <> nil then
    begin
      a2 := symhandler.get_address_from_name(advanced_options.code[i].symbolname, False, e);
      if not e then
      begin
        if InRangeX(disassemblerview.selected_address, a2,
          a2 + length(advanced_options.code[i].actualopcode) - 1) then
        begin
          for j := 0 to advanced_options.Count - 1 do
            advanced_options.Selected[j] := False;

          advanced_options.Selected[i] := True;
          advanced_options.lv_codelist.ItemIndex := i;

          if advanced_options.code[i].changed then
            advanced_options.mi_restore_with_original.OnClick(
              advanced_options.mi_restore_with_original)
          else
            advanced_options.mi_replace_with_nops.onclick(advanced_options.mi_replace_with_nops);

          exit;
        end;
      end;

    end;
  end;

  disassemble(a, bla);
  codelength := a - disassemblerview.selected_address;

  if advanced_options.add_to_code_list(disassemblerview.selected_address, codelength, True) then
  begin
    setlength(nops, codelength);
    for i := 0 to codelength - 1 do
      nops[i] := $90;

    zeromemory(@mbi, sizeof(mbi));
    Virtualqueryex(processhandle, pointer(disassemblerview.selected_address), mbi, sizeof(mbi));

    original := 0;

    RewriteCode(processhandle, disassemblerview.selected_address, @nops[0], codelength);
    hexview.update;
    disassemblerview.Update;
    ;
  end;
end;

procedure t_memory_browser.hexview_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
var
  a: qword;
  psize: integer;
  gotoaddress: qword;
  x: ptruint;
begin
  if shift = [ssCtrl] then
  begin
    case key of
      vk_space:
      begin
        if hexview.HasSelection then
        begin
          psize := 1 + hexview.SelectionStop - hexview.selectionstart;
          if psize >= 4 then
          begin
            key := 0;
            if psize > 8 then psize := 8;

            if ReadProcessMemory(processhandle, pointer(hexview.SelectionStart),
              @gotoaddress, processhandler.pointersize, x) then
              disassemblerview.selected_address := gotoaddress;

            exit;
          end;
        end;

        disassemblerview.selected_address := memoryaddress;
        key := 0;
      end;

      Ord('G'):
      begin
        goto1.click;
        key := 0;
      end;

      Ord('C'):
      begin
        Cut1.OnClick(Cut1);
        key := 0;
      end;

      Ord('V'):
      begin
        Pastefromclipboard1.OnClick(Pastefromclipboard1);
        key := 0;
      end;

      Ord('F'):
      begin
        search1.OnClick(self);
      end;
    end;
  end
  else
  if shift = [] then
  begin
    if key = vk_f3 then
    begin
      if findwindow <> nil then
      begin
        findwindow.edit_start.Text := inttohex(memoryaddress + 1, 8);
        findwindow.first_scan := False;
        findwindow.btnOK.Click;
      end else
      begin
        search1.OnClick(self);
      end;
    end;

  end;
end;

procedure t_memory_browser.f_control1_key_down(Sender: TObject; var Key: word;
  Shift: TShiftState);
var
  rct: trect;
  ignore: string;
  i: integer;

  a, b: ptrUint;
begin

  case key of
    vk_delete:
      mi_replace_with_nops.Click;

    vk_return:
    begin

      if shift = [] then
        assemble1.Click;
    end;

    vk_space:
    begin
      key := 0;
      if shift = [] then
        follow1.Click
      else
      if shift = [ssShift] then
        back1.click
      else
      if shift = [ssCtrl] then
        memoryaddress := disassemblerview.selected_address;
    end;

    VK_BACK:
    begin
      key := 0;
      back1.click;
    end;

    Ord('A')..Ord('Z'), Ord('0')..Ord('9'):
    begin
      if key = Ord('C') then
      begin
        if shift = [ssCtrl] then
        begin

          with tfrm_savedisassembly.Create(self) do
          begin
            a := minX(disassemblerview.selected_address, disassemblerview.selected_address2);
            b := maxX(disassemblerview.selected_address, disassemblerview.selected_address2);

            disassemble(b);
            edit1.Text := inttohex(a, 8);
            edit2.Text := inttohex(b - 1, 8);
            copymode := True;
            showmodal;
            Free;
            exit;
          end;

        end;
      end;

      if key = Ord('G') then
      begin
        if ssCtrl in shift then
        begin
          gotoaddress1.Click;
          disassemblerview.Update;
          exit;
        end;
      end;

      if (key = Ord('Z')) and (ssCtrl in shift) then
        undo_last_write;

      if (ssalt in shift) or (ssctrl in shift) then exit;

      try
        assemble_popup(lowercase(chr(key)));
      except
        on e: Exception do
        begin
          MessageDlg(e.message, mtError, [mbOK], 0);
          exit;
        end;

      end;
    end;
  end;

  disassemblerview.Update;

end;

procedure t_memory_browser.f_control1_key_press(Sender: TObject; var Key: char);
begin

end;

procedure t_memory_browser.gotoaddress1_click(Sender: TObject);
var
  newaddress: string;
  oldoptions: dword;
  canceled: boolean;
  old_address: ptrUint;
begin
  newaddress := input_box_top(rs_goto_address, rs_fill_in_the_address_you_want_to_go_to,
    IntTohex(disassemblerview.selected_address, 8), True, canceled, memorybrowser_history);

  if (canceled) then
    exit;

  try
    try
      disassemblerview.selected_address := symhandler.get_address_from_name(newaddress);
    except
      disassemblerview.selected_address := getaddress(newaddress);
    end;
  except
    on e: Exception do
      MessageDlg(e.Message, mtError, [mbOK], 0);
  end;
end;

procedure t_memory_browser.search1_click(Sender: TObject);
begin

  if findwindow = nil then findwindow := t_find_window.Create(self);
  findwindow.first_scan := True;
  findwindow.edit_start.Text := inttohex(hexview.SelectionStart, 8);

  findwindow.ShowModal;
end;

procedure t_memory_browser.change1_click(Sender: TObject);
begin
  hexview.change_selected;
end;

procedure t_memory_browser.addthisaddresstothelist1_click(Sender: TObject);
var
  i: integer;
  ad: ptrUint;
begin

  hexview.add_selected_address_to_cheat_table;

end;

procedure t_memory_browser.mi_add_to_the_codelist_click(Sender: TObject);
var

  desc: string;
begin

  frm_add_to_code_list := tfrm_add_to_code_list.Create(self);
  frm_add_to_code_list.add_to_code_list := True;
  frm_add_to_code_list.from_address := disassemblerview.selected_address;
  frm_add_to_code_list.to_address := disassemblerview.selected_address;
  disassemble(frm_add_to_code_list.to_address, desc);
  Dec(frm_add_to_code_list.to_address);
  frm_add_to_code_list.showmodal;
end;

procedure t_memory_browser.splitter1_can_resize(Sender: TObject; var NewSize: integer;
  var Accept: boolean);
begin

  if newsize < 80 then
  begin
    newsize := 80;
    accept := False;
  end;

  if newsize > memory_browser.Height - 80 then
  begin
    newsize := memory_browser.Height - 80;
    accept := False;
  end;
  accept := True;

end;

procedure t_memory_browser.scroll_bar2_scroll(Sender: TObject; ScrollCode: TScrollCode;
  var ScrollPos: integer);
begin

end;

procedure t_memory_browser.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if ischild then
  begin

    action := cafree;
  end
  else
  begin

    if (debuggerthread <> nil) and (mi_debug_run.Enabled) then mi_debug_run.click;

    if frm_floating_point_panel <> nil then
      frm_floating_point_panel.Visible := False;

    if WindowState = wsMinimized then
      WindowState := wsNormal;
  end;
end;

procedure t_memory_browser.mi_debug_run_click(Sender: TObject);
begin
  if mi_debug_run.Enabled then
  begin
    if debuggerthread <> nil then
      debuggerthread.continue_debugging(co_run);

    on_memory_viewer_running;
    Caption := rs_memory_viewer_running;

    reload_stacktrace;
  end;
end;

procedure t_memory_browser.mi_debug_step_click(Sender: TObject);
begin
  begin
    if debuggerthread <> nil then
      debuggerthread.continue_debugging(co_stepinto);

    on_memory_viewer_running;
    Caption := rs_memory_viewer_running;

    reload_stacktrace;
  end;
end;

procedure t_memory_browser.mi_debug_step_over_click(Sender: TObject);
var
  x: ptrUint;
  i, j: integer;
  s, s1, s2, temp: string;
  int3: byte;
  original, a, written: dword;
begin
  debuggerthread.continue_debugging(co_stepover);
  reload_stacktrace;
  on_memory_viewer_running;
  Caption := rs_memory_viewer_running;
end;

procedure t_memory_browser.mi_debug_run_till_click(Sender: TObject);
var
  x: ptrUint;
  i: integer;
  temp: string;
  int3: byte;
  original, a, written: dword;
begin
  begin
    if debuggerthread <> nil then
      debuggerthread.continue_debugging(co_runtill, disassemblerview.selected_address);

    on_memory_viewer_running;
    Caption := rs_memory_viewer_running;
  end;

end;

procedure t_memory_browser.stacktrace1_click(Sender: TObject);
begin
  if frm_stacktrace = nil then
    frm_stacktrace := tfrm_stacktrace.Create(application);

  frm_stacktrace.Show;
end;

procedure t_memory_browser.threadlist1_click(Sender: TObject);
begin

  if frm_threadlist = nil then
    frm_threadlist := tfrm_threadlist.Create(self);

  frm_threadlist.Show;
end;

procedure t_memory_browser.assemble_popup(x: string);
var
  assemblercode, desc, s: string;
  totalbytes: t_assembler_bytes;
  bytes: t_assembler_bytes;
  a, b, original, written: ptrUint;
  originalsize: ptrUint;
  replace: boolean;
  c: word;

  res: word;
  i: integer;
  canceled: boolean;

  localdisassembler: t_disassembler;
  bytelength: dword;

  p: dword;

  gnascript: TStringList;
  vpe: boolean;

  address: ptruint;

  oldbp: PBreakpoint = nil;

  {$ifdef ONEBYTEJUMPS}
    isjmp1: boolean;
    jmp1target: ptruint;
  {$endif}
begin

  address := disassemblerview.selected_address;
  try

    if debuggerthread <> nil then
    begin
      debuggerthread.lock_bp_list;
      oldbp := debuggerthread.is_breakpoint(Address);

      if (oldbp <> nil) and (oldbp^.breakpoint_method <> bpm_int3) then
        oldbp := nil;

      if oldbp = nil then
        debuggerthread.unlock_bp_list;
    end;

    originalsize := Address;

    localdisassembler := t_disassembler.Create;
    try
      localdisassembler.disassemble(originalsize, desc);
      assemblercode := localdisassembler.LastDisassembleData.prefix +
        localdisassembler.LastDisassembleData.opcode + ' ' + localdisassembler.LastDisassembleData.parameters;
    finally
      localdisassembler.Free;
    end;

    Dec(originalsize, Address);

    if x <> '' then assemblercode := x;

    assemblercode := input_box_top(rs_debloat_engine_single_linge_assembler,
      Format(rs_type_your_assembler_code_here_address, [inttohex(Address, 8)]),
      assemblercode, x = '', canceled
      {$ifndef darwin}
      , assembler_history
      {$endif}
      );
    if not canceled then
    begin

      if default_binutils <> nil then
      begin

        gnascript := TStringList.Create;
        try
          gnascript.add('.msection sline 0x' + inttohex(Address, 8));
          gnascript.Add(assemblercode);
          gnuassemble(gnascript);
        finally
          gnascript.Free;
        end;

        exit;
      end;

      {$ifdef ONEBYTEJUMPS}
      s:=lowercase(trim(assemblercode));
      if s.StartsWith('jmp1 ') then
      begin
        isjmp1:=true;
        s:=copy(s,6);

        jmp1target:=symhandler.get_address_from_name(s);

        assemblercode:='db cc';
      end
      else
        isjmp1:=false;
      {$endif}

      if Assemble(assemblercode, Address, bytes) then
      begin
        if originalsize <> length(bytes) then
        begin
          if form_settings.replacewithnops.Checked then
          begin
            if form_settings.askforreplacewithnops.Checked then
            begin
              c := messagedlg(Format(
                rs_the_generated_code_is_byte_s_long_but_the_selected_opcode_is_b,
                [IntToStr(length(bytes)), IntToStr(originalsize)]), mtConfirmation, mbYesNoCancel, 0);
              replace := c = mrYes;
              if c = mrCancel then exit;
            end else
              replace := True;

            if replace then
            begin
              while originalsize > length(bytes) do
              begin
                setlength(bytes, length(bytes) + 1);
                bytes[length(bytes) - 1] := $90;
              end;

              a := Address + length(bytes);

              b := Address;
              while b < a do disassemble(b, desc);

              a := b - Address;
              while length(bytes) < a do
              begin
                setlength(bytes, length(bytes) + 1);
                bytes[length(bytes) - 1] := $90;
              end;
            end;

          end;
        end;

        {$ifdef ONEBYTEJUMPS}
        if isjmp1 then
        begin
          initialize_auto_assembler_exception_handler;
          auto_assembler_exception_handler_add_change_rip_entry(address, jmp1target);

          auto_assembler_exception_handler_apply_changes;
        end;
        {$endif}

        original := 0;

        bytelength := length(bytes);

        if oldbp <> nil then
          debuggerthread.unset_breakpoint(oldbp);

        a := 0;
        if f_cr3 = 0 then
        begin
          if system_supports_writable_executable_memory or skip_virtual_protect_ex then
            vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
              pointer(Address), bytelength, PAGE_EXECUTE_READWRITE, p)
          else
          begin
            outputdebugstring('First making memory writable');
            if processid <> GetCurrentProcessId then
            begin
              if (current_debugger_interface is tgdb_server_debugger_interface) then
                tgdb_server_debugger_interface(current_debugger_interface).suspend_process
              else
                ntsuspendProcess(processhandle);
            end;
            vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
              pointer(Address), bytelength, PAGE_READWRITE, p);
          end;

          if (current_debugger_interface is tgdb_server_debugger_interface) and
            gdb_write_process_memory_code_only then
            tgdb_server_debugger_interface(current_debugger_interface).writeBytes(address,
              @bytes[0], bytelength)
          else
            WriteProcessMemoryWithCloakSupport(processhandle, pointer(Address),
              @bytes[0], bytelength, a);

          if vpe then
          begin
            VirtualProtectEx(processhandle, pointer(Address), bytelength, p, p);
            outputdebugstring('restoring back to the original protection: ' + p.ToString);
          end;

          if (not (system_supports_writable_executable_memory or skip_virtual_protect_ex)) and
            (processid <> GetCurrentProcessId) then
          begin
            if (current_debugger_interface is tgdb_server_debugger_interface) then
              tgdb_server_debugger_interface(current_debugger_interface).resume_process
            else
              ntresumeProcess(processhandle);
          end;
        end
        else
        begin
          {$ifdef windows}
          write_process_memory_cr3(f_cr3, pointer(address),@bytes[0], bytelength,a);
          {$endif}
        end;

        if (a > 0) and (oldbp <> nil) then
        begin
          oldbp^.originalbyte := bytes[0];
          debuggerthread.SetBreakpoint(oldbp);
        end;

        hexview.update;
        disassemblerview.Update;

        {$ifdef darwin}
        SetFocus;
        disassemblerview.SetFocus;
        {$endif}
      end else
        raise Exception.Create(Format(rs_i_don_t_understand_what_you_mean_with, [assemblercode]));

    end;

  finally
    if oldbp <> nil then
      debuggerthread.unlock_bp_list;
  end;
end;

procedure t_memory_browser.assemble1_click(Sender: TObject);
begin
  try
    assemble_popup('');
  except
    on e: Exception do
      MessageDlg(e.message, mtError, [mbOK], 0);
  end;
end;

procedure t_memory_browser.hex_edit_key_press(Sender: TObject; var Key: char);
begin
  case key of
    chr(8): ;
    chr(16): ;
    'A'..'F': ;
    'a'..'f': key := uppercase(key)[1];
    '0'..'9': ;
    else
      key := chr(0);
  end;

  if editing then key := #0;
  editing := False;
end;

procedure t_memory_browser.hex_edit_exit(Sender: TObject);
begin

end;

procedure t_memory_browser.hex_edit_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
begin
end;

procedure t_memory_browser.mi_show_indisassembler_click(Sender: TObject);
begin
  if context <> nil then
    disassemblerview.selected_address :=
      p_context_element_register(pm_registers.PopupComponent.Tag)^.getValue(context);
end;

procedure t_memory_browser.register_label_dbl_click(Sender: TObject);
var
  x: dword;
  i: integer;
  regname, input: string;
  Value: qword;
  rbase: string;
  context: PContext;
  labeltext: string;

  r: p_context_element_register;
begin
  regname := '';
  labeltext := tlabel(Sender).Caption;

  if (debuggerthread <> nil) and (debuggerthread.is_waiting_to_continue) then
  begin
    r := p_context_element_register(tlabel(Sender).Tag);
    regname := r^.Name;

    input := r^.get_value_string(debuggerthread.CurrentThread.context);
    if inputquery(rs_change_register, Format(rs_what_is_the_new_value_of, [regname]), input) then
    begin
      if debuggerthread.CurrentThread <> nil then
      begin
        r^.setValue(debuggerthread.CurrentThread.context, input);
        tlabel(Sender).Caption := padleft(regname,
          contexthandler.general_purpose_register_max_char_count) + ' ' + r^.get_full_value_string(
          debuggerthread.CurrentThread.context);
      end;
    end;
  end;

end;

procedure t_memory_browser.mi_debug_break_click(Sender: TObject);
var
  threadlist: TList;
  needform: boolean;
  threadhandle: thandle;
  i: integer;
begin
  if not startdebuggerifneeded then exit;

  threadhandle := 0;
  needform := False;
  threadlist := debuggerthread.lock_threadlist;
  try
    if threadlist.Count = 1 then
    begin
      threadhandle := t_debug_thread_handler(threadlist[0]).handle;

    end
    else
    if threadlist.Count > 1 then
      needform := True
    else
      exit;

  finally
    debuggerthread.unlock_threadlist;
  end;

  if needform then
  begin

    frmbreakthread := tfrmbreakthread.Create(self);
    if frmbreakthread.showmodal = mrOk then  threadhandle := frmbreakthread.threadhandle
    else
    begin
      frmbreakthread.Free;
      frmbreakthread := nil;
      exit;
    end;

    frmbreakthread.Free;
    frmbreakthread := nil;

  end;

  if threadhandle <> 0 then
  begin
    threadlist := debuggerthread.lock_threadlist;
    try

      for i := 0 to threadlist.Count - 1 do
        if t_debug_thread_handler(threadlist[i]).handle = threadhandle then
        begin
          t_debug_thread_handler(threadlist[i]).break_thread;
          exit;
        end;
    finally
      debuggerthread.unlock_threadlist;
    end;
  end;
end;

procedure t_memory_browser.reservememory1_click(Sender: TObject);
var
  Count: string;
  memsize: dword;
  baseaddress: pointer;
  x: dword;
  s: string;
begin
  {$ifdef darwin}
  count:=getPageSize.ToString;
  {$else}
  Count := '4096';
  {$endif}
  try
    if inputquery(rs_allocate_memory, rs_how_much_memory_do_you_want_to_add_to_this_process,
      Count) then
    begin
      try
        memsize := StrToInt(Count);
      except
        raise Exception.Create(Format(rs_how_much_is, [Count]));
      end;

      baseaddress := nil;

      if not system_supports_writable_executable_memory then
        baseaddress := VirtualAllocEx(processhandle, nil, memsize, MEM_COMMIT or
          MEM_RESERVE, PAGE_EXECUTE)
      else
        baseaddress := VirtualAllocEx(processhandle, nil, memsize, MEM_COMMIT or
          MEM_RESERVE, PAGE_EXECUTE_READWRITE);

      if baseaddress = nil then
        raise Exception.Create(rs_error_allocating_memory);

      if allocs_add_to_unexpected_exception_list then
        add_unexpected_exception_region(ptruint(baseaddress), memsize);

      if (disassemblerview.selected_address <> 0) and (memsize > 7) and
        (messagedlg(Format(rs_at_least_bytes_have_been_allocated_at_do_you_want_to_go_there_n,
        [IntToStr(memsize), IntToHex(ptrUint(baseaddress), 8), #13 + #10]),
        mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
        disassemblerview.selected_address := ptrUint(baseaddress);

    end;

  except
    on e: Exception do
      MessageDlg(e.message, mtError, [mbOK], 0);
  end;
end;

procedure t_memory_browser.savememoryregion1_click(Sender: TObject);
begin
  if frm_save_memory_region = nil then
    frm_save_memory_region := tfrm_save_memory_region.Create(self);

  if (disassemblerview.selected_address <> disassemblerview.selected_address2) then
  begin
    frm_save_memory_region.edit_from.Text :=
      inttohex(minX(disassemblerview.selected_address, disassemblerview.selected_address2), 8);
    frm_save_memory_region.edit_to.Text :=
      inttohex(maxX(disassemblerview.selected_address, disassemblerview.selected_address2), 8);
  end
  else if (hexview.SelectionStart <> hexview.SelectionStop) then
  begin
    frm_save_memory_region.edit_from.Text :=
      inttohex(minX(hexview.SelectionStart, hexview.SelectionStop), 8);
    frm_save_memory_region.edit_to.Text :=
      inttohex(maxX(hexview.SelectionStart, hexview.SelectionStop), 8);
  end
  else
  begin

  end;

  frm_save_memory_region.Show;
end;

procedure t_memory_browser.loadmemolryregion1_click(Sender: TObject);
begin

  if open_memory.Execute then
  begin
    tfrm_load_memory.Create(self).Showmodal(open_memory.filename);
  end;
end;

procedure t_memory_browser.hex_edit_dbl_click(Sender: TObject);
begin
  change1.Click;
end;

procedure t_memory_browser.debugstrings1_click(Sender: TObject);
begin
  {$ifndef net}

  if startdebuggerifneeded then
    form_debug_strings.Show;
  {$endif}
end;

procedure t_memory_browser.text_edit_exit(Sender: TObject);
var
  bt: byte;
  aw: dword;
begin
end;

procedure t_memory_browser.text_edit_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
begin
end;

procedure t_memory_browser.create_thread1_click(Sender: TObject);
var
  startaddress: ptrUint;
  parameter: ptrUint;
  ThreadID: dword;
  start: string;
  param: string;
begin
  start := IntToHex(disassemblerview.selected_address, 8);
  param := '0';
  if not InputQuery(rs_create_remote_thread, rs_what_will_be_the_startaddress_of_this_thread,
    start) then exit;
  try
    startaddress := str_to_q_word_ex('$' + start);
  except
    raise Exception.Create(rs_please_enter_a_valid_hexadecimal_addres);
  end;

  if not InputQuery(rs_create_remote_thread,
    rs_you_want_to_give_an_additional32_bit_parameter_will_show_up_i, param) then exit;
  try
    parameter := StrToInt('$' + param);
  except
    raise Exception.Create(rs_please_enter_a_valid_hexadecimal_value);
  end;

  if CreateRemoteThread(processhandle, nil, 0, pointer(startaddress), pointer(
    parameter), 0, threadid) = 0 then
    MessageDlg(rs_mb_creation_of_the_remote_thread_failed, mtError, [mbOK], 0)
  else
    ShowMessage(rs_mb_thread_created);

end;

procedure t_memory_browser.memory_regions1_click(Sender: TObject);
begin
  form_memory_regions := t_form_memory_regions.Create(self);
  form_memory_regions.Show;
end;

procedure t_memory_browser.text_edit_key_press(Sender: TObject; var Key: char);
begin

end;

procedure t_memory_browser.fill_memory1_click(Sender: TObject);
begin

  frm_fill_memory := tfrm_fill_memory.Create(self);
  with frm_fill_memory do
  begin
    edit1.Text := IntToHex(disassemblerview.selected_address, 8);
    edit2.Text := IntToHex(disassemblerview.selected_address + 1, 8);
    frm_fill_memory.showmodal;
  end;

end;

procedure t_memory_browser.disectwindow1_click(Sender: TObject);
begin

  {$ifndef net}
  frmdissect_window := tfrmdissect_window.Create(self);
  frmdissect_window.showmodal;
  {$endif}
end;

procedure t_memory_browser.savedisassemledoutput1_click(Sender: TObject);
var
  x, y: string;
  start, stop: ptrUint;
  output: textfile;
begin

  with tfrm_savedisassembly.Create(self) do
  begin
    start := minX(disassemblerview.selected_address, disassemblerview.selected_address2);
    stop := maxX(disassemblerview.selected_address, disassemblerview.selected_address2);
    disassemble(stop);
    edit1.Text := inttohex(start, 8);
    edit2.Text := inttohex(stop, 8);
    Show;
  end;
end;

procedure t_memory_browser.heaps1_click(Sender: TObject);
begin
  if processid = 0 then
  begin
    messagedlg(rs_please_target_a_process_first, mtError, [mbOK], 0);
    exit;
  end;

  if processid = GetCurrentProcessId then
  begin
    messagedlg(rs_please_target_another_process, mtError, [mbOK], 0);
    exit;
  end;

  if (frm_memory_alloc_handler <> nil) and (frm_memory_alloc_handler.hookedprocessid <> processid) then
    FreeAndNil(frm_memory_alloc_handler);

  if frm_heaps = nil then
    frm_heaps := tfrm_heaps.Create(self);

  frm_heaps.Show;
end;

procedure t_memory_browser.enumeratedllsand_symbols1_click(Sender: TObject);
begin
  symhandler.reinitialize;

  if frm_enumerate_dl_ls = nil then
    frm_enumerate_dl_ls := tfrm_enumerate_dl_ls.Create(application);

  frm_enumerate_dl_ls.Show;
  frm_enumerate_dl_ls.enumerate;
end;

procedure t_memory_browser.inject_dll1_click(Sender: TObject);
var
  dll: string;
  functionname: string;
  dll_list: TStringList;
begin

  functionname := '';
  dll := '';

  {$ifdef darwin}
  open_dll_dialog.DefaultExt:='.dylib';
  open_dll_dialog.Filter:='Dylib-files (*.dylib)|*.dylib|All files (*.*)|*.*';
  {$endif}

  if open_dll_dialog.Execute then
  begin
    dll := utf8toansi(open_dll_dialog.Filename);
    {$ifdef windows}
    if MessageDlg(rs_do_you_want_to_execute_a_function_of_the_dll, mtConfirmation	, [mbyes, mbno], 0)=mryes then
    begin
      dll_list:=tstringlist.Create;

      try
        try
          peinfo_getExportList(open_dll_dialog.filename, dll_list);

          with tfrm_selection_list.create(self,dll_list) do
          begin
            caption:=rs_inject_dll;
            label1.caption:=rs_select_the_function_you_want_to_execute;
            if showmodal=mrok then
              if itemindex<>-1 then
                functionname:=selected;

            free;
          end;
        except

        end;
      finally
        dll_list.free;
      end;
    end;
    {$else}
    functionname := '';
    {$endif}

    try
      inject_dll(dll, functionname);
      symhandler.reinitialize(True);
      ShowMessage(rs_dll_injected);
    except
      on e: Exception do
        MessageDlg(e.message, mtError, [mbOK], 0);
    end;
  end;

end;

procedure t_memory_browser.auto_inject1_click(Sender: TObject);
begin
  tfrm_auto_inject.Create(self).Show;
end;

procedure t_memory_browser.dissectcode1_click(Sender: TObject);
begin

  {$ifndef net}
  if frm_dissect_code = nil then
    frm_dissect_code := tfrm_dissect_code.Create(self);

  if disassemblerview.selected_address2 <> disassemblerview.selected_address then
  begin
    frm_dissect_code.edt_custom_range_start.Text :=
      inttohex(MinX(disassemblerview.selected_address, disassemblerview.selected_address2), 8);
    frm_dissect_code.edt_custom_range_stop.Text :=
      inttohex(MaxX(disassemblerview.selected_address, disassemblerview.selected_address2), 8);
  end
  else
  begin
    frm_dissect_code.edt_custom_range_start.Text := '';
    frm_dissect_code.edt_custom_range_stop.Text := '';
  end;

  frm_dissect_code.Show;
  {$endif}
end;

procedure t_memory_browser.createjumptocodecave1_click(Sender: TObject);
begin

end;

procedure t_memory_browser.findstaticpointers1_click(Sender: TObject);
begin

  {$ifndef net}
  if frm_find_statics = nil then
    frm_find_statics := tfrm_find_statics.Create(self);

  frm_find_statics.Show;
  {$endif}
end;

procedure t_memory_browser.scanforcodecaves1_click(Sender: TObject);
begin

  if frm_codecave_scanner = nil then
    frm_codecave_scanner := tfrm_codecave_scanner.Create(self);

  frm_codecave_scanner.Show;
end;

procedure t_memory_browser.changestateofregisteratthislocation1_click(Sender: TObject);
begin
  tfrm_modify_registers.Create(self, disassemblerview.selected_address).showmodal;
end;

procedure t_memory_browser.mi_togglebreakpoint_click(Sender: TObject);
var
  bpm: t_breakpoint_method;
  b: byte;
  PA: qword;
  bo: integer;
begin

  if deengvm_isBreakpoint(disassemblerview.selected_address, PA, BO, b) then
  begin
    if bo = 1 then
    begin
      deengvm_cloak_removechangeregonbp(PA);
      disassemblerview.Update;
      exit;
    end;

    if bo = 4 then
    begin
      deengvm_cloak_traceonbp_remove(PA);
      disassemblerview.Update;
      exit;
    end;
  end;

  try
    if startdebuggerifneeded(True) then
    begin
      if overridebreakpointmethod then
        bpm := prefered_f5_breakpoint_method
      else
        bpm := prefered_breakpoint_method;

      DebuggerThread.toggle_on_execute_breakpoint(disassemblerview.selected_address, bpm);
      disassemblerview.Update;

      apply_source_code_debug_update;

    end;
  except
    on e: Exception do MessageDlg(e.message, mtError, [mbOK], 0);
  end;
end;

procedure t_memory_browser.breakpointlist1_click(Sender: TObject);
begin
  if frmBreakpointlist = nil then
  begin
    frmBreakpointlist := tfrm_breakpointlist.Create(self);
    frmBreakpointlist.Show;
  end
  else
    frmBreakpointlist.bringtofront;
end;

procedure t_memory_browser.dissectdata1_click(Sender: TObject);
begin

  {$ifndef net}
  with tfrmpointerscanner.Create(self) do
    Show;
  {$endif}
end;

procedure t_memory_browser.mi_show_symbols_click(Sender: TObject);
begin
  symhandler.showsymbols := mi_show_symbols.Checked;
  disassemblerview.Update;
end;

procedure t_memory_browser.mi_show_module_addresses_click(Sender: TObject);
begin
  symhandler.showmodules := mi_show_module_addresses.Checked;
  disassemblerview.Update;
end;

procedure t_memory_browser.mi_show_section_addresses_click(Sender: TObject);
begin
  symhandler.showsections := mi_show_section_addresses.Checked;
  disassemblerview.Update;
end;

procedure t_memory_browser.mi_dissect_data_click(Sender: TObject);
begin
end;

procedure t_memory_browser.mi_userdefined_symbols_click(Sender: TObject);
begin
  if frm_symbolhandler = nil then
    frm_symbolhandler := tfrm_symbolhandler.Create(self);

  frm_symbolhandler.Show;
end;

procedure t_memory_browser.allocatenonpagedmemory1_click(Sender: TObject);
var
  Count: string;
  memsize: integer;
  baseaddress: pointer;
  x: dword;
  s: string;
begin
  {$ifdef windows}
{$ifndef net}
  count:='4096';
  if inputquery(rs_allocate_memory, rs_how_much_memory_do_you_wish_to_allocate, count) then
  begin
    try
      memsize:=StrToInt(count);
    except
      raise exception.Create(Format(rs_how_much_is, [count]));
    end;

    baseaddress:=nil;
    baseaddress:=KernelAlloc(memsize);
    if baseaddress=nil then
      raise exception.Create(rs_error_allocating_memory);

    if messagedlg(Format(rs_at_least_bytes_have_been_allocated_at_go_there_now, [IntToStr(memsize), IntToHex(ptrUint(baseaddress), 8)]), mtinformation, [mbyes, mbno], 0) = mryes then
      disassemblerview.selected_address:=ptrUint(baseaddress);
  end;
  {$endif}
  {$endif}
end;

procedure t_memory_browser.getaddress1_click(Sender: TObject);
var
  p: pointer;
  s: string;
  ws: widestring;
  pws: pwidechar;
begin
  {$ifdef windows}
  if inputquery(rs_get_kernel_address, rs_give_the_name_of_the_function_you_want_to_find_case_sensitive, s) then
  begin
    ws:=s;
    pws:=@ws[1];
    p:=GetKProcAddress(pws);

    disassemblerview.selected_address:=ptrUint(p);
  end;
  {$endif}
end;

procedure t_memory_browser.findmemory1_click(Sender: TObject);
begin
  search1.Click;
end;

procedure t_memory_browser.assemblycode1_click(Sender: TObject);
var
  from_address: ptruint;
  to_address: ptruint;
begin
  if frm_assembly_scan = nil then
    frm_assembly_scan := tfrm_assembly_scan.Create(self);

  frm_assembly_scan.edt_from.Text := inttohex(disassemblerview.top_address, 8);

  if processhandler.is64Bit then
    frm_assembly_scan.edt_to.Text := 'FFFFFFFFFFFFFFFF'
  else
    frm_assembly_scan.edt_to.Text := 'FFFFFFFF';

  if frm_assembly_scan.ShowModal = mrOk then
  begin
    if frm_assembly_scan.m_assembler_search.Lines.Count = 0 then exit;
    with tfrm_disassemblyscan.Create(self) do
    begin
      startaddress := frm_assembly_scan.startaddress;
      stop_address := frm_assembly_scan.stop_address;
      stringstofind := frm_assembly_scan.m_assembler_search.Lines;
      Show;
    end;

  end;
end;

procedure t_memory_browser.driverlist1_click(Sender: TObject);
begin
  {$ifndef net}

  with tfrm_driverlist.Create(self) do
    Show;
  {$endif}
end;

procedure t_memory_browser.plugintype6click(Sender: TObject);
var
  x: t_pluginfunction_type6;
  selected_address: ptrUint;
begin
  x := t_pluginfunction_type6(tmenuitem(Sender).Tag);
  if x <> nil then
  begin
    selected_address := disassemblerview.selected_address;
    x.callback(@selected_address);
    disassemblerview.selected_address := selected_address;
  end;
end;

procedure t_memory_browser.plugintype1click(Sender: TObject);
var
  x: t_pluginfunction_type1;
  address: ptrUint;
  hexviewaddress: ptrUint;
  seladdress: ptruint;
begin
  x := t_pluginfunction_type1(tmenuitem(Sender).Tag);
  if x <> nil then
  begin
    address := disassemblerview.top_address;
    hexviewaddress := memoryaddress;
    seladdress := disassemblerview.selected_address;
    if x.callback(@address, @seladdress, @hexviewaddress) then
    begin
      disassemblerview.top_address := address;
      disassemblerview.selected_address := seladdress;
      memoryaddress := hexviewaddress;
    end;
  end;
end;

procedure t_memory_browser.sericedescriptortable1_click(Sender: TObject);
begin
  {$ifndef net}

  if frm_service_descriptor_tables = nil then
    frm_service_descriptor_tables := tfrm_service_descriptor_tables.Create(self);

  frm_service_descriptor_tables.Show;
  {$endif}
end;

procedure t_memory_browser.mb_canvas_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
end;

procedure t_memory_browser.cut1_click(Sender: TObject);
begin
  hexview.CopySelectionToClipboard;
end;

procedure t_memory_browser.pastefromclipboard1_click(Sender: TObject);
begin
  hexview.PasteFromClipboard;
end;

procedure t_memory_browser.setsymbolsearchpath1_click(Sender: TObject);
var
  searchpath: string;
begin
  searchpath := symhandler.getsearchpath;
  if inputquery(rs_symbol_handler, rs_please_specify_the_new_symbol_searchpath_seperates_paths,
    searchpath) then
  begin
    symhandler.setsearchpath(searchpath);

    symhandler.reinitialize(True);
  end;
end;

procedure t_memory_browser.mi_kernelmode_symbols_click(Sender: TObject);
begin
  {$ifndef net}

  mi_kernelmode_symbols.Checked := not mi_kernelmode_symbols.Checked;

  symhandler.kernelsymbols := mi_kernelmode_symbols.Checked;
  symhandler.reinitialize(True);

  {$endif}
end;

procedure t_memory_browser.breakandtraceinstructions1_click(Sender: TObject);
var
  f: tfrm_tracer;
begin
  f := tfrm_tracer.Create(self);
  f.Show;
  f.mi_new_trace.Click;
end;

procedure t_memory_browser.debuggerpopup_popup(Sender: TObject);
var
  x: ptrUint;
  i: integer;
  a, a2: ptruint;
  inadvancedoptions: boolean;
  e: boolean;
  VA, PA: QWORD;
  BO: integer;
  bpm: t_breakpoint_method;
  b: byte;
  deengvmbp: boolean;

  bp: PBreakpoint = nil;
begin

  Breakandtraceinstructions1.Enabled := processhandle <> 0;
  mi_togglebreakpoint.Enabled := processhandle <> 0;
  Changestateofregisteratthislocation1.Enabled := processhandle <> 0;
  Findoutwhataddressesthisinstructionaccesses1.Enabled := processhandle <> 0;

  follow1.Visible := is_jump_or_call(disassemblerview.selected_address, x);
  back1.Visible := disassemblerview.has_back_list;

  pluginhandler.handledisassembler_context_popup(disassemblerview.selected_address);

  mi_conditional_break.Enabled := (debuggerthread <> nil) and
    (debuggerthread.is_breakpoint(disassemblerview.selected_address) <> nil);
  mi_conditional_break.Visible := mi_conditional_break.Enabled;

  mi_deengvm_activate_cloak.Visible :=
  {$ifdef windows}
isRunningDEENGVM and has_ept_support and (not hasCloakedRegionInRange(disassemblerview.selected_address, 1, VA,PA))
    {$else}
    False
  {$endif}
  ;
  mi_deengvm_activate_cloak.Enabled := mi_deengvm_activate_cloak.Visible;

  mi_deengvm_disable_cloak.Visible :=
  {$ifdef windows}
isRunningDEENGVM and has_ept_support and (hasCloakedRegionInRange(disassemblerview.selected_address, 1, VA,PA))
    {$else}
    False
  {$endif}
  ;
  mi_deengvm_disable_cloak.Enabled := mi_deengvm_disable_cloak.Visible;

  mi_togglebreakpoint.Visible := (not ischild);

  if mi_togglebreakpoint.Visible then
  begin
    deengvmbp := deengvm_isBreakpoint(disassemblerview.selected_address, PA, BO, b);
    if deengvmbp then
      outputdebugstring('DEENGVMBP=true')
    else
      outputdebugstring('DEENGVMBP=false');

    if (debuggerthread <> nil) then
      bp := debuggerthread.is_breakpoint(disassemblerview.selected_address);

    if ((debuggerthread = nil) or (bp = nil)) and (not deengvmbp) then
    begin
      if overridebreakpointmethod then
        bpm := prefered_f5_breakpoint_method
      else
        bpm := prefered_breakpoint_method;

      mi_togglebreakpoint.Caption := rs_set_breakpoint + ' (' + breakpoint_method_to_string(bpm) + ')';

      Changestateofregisteratthislocation1.Visible := True;
      mi_set_specific_breakpoint.Visible := True;
      Breakandtraceinstructions1.Visible := True;
      Findoutwhataddressesthisinstructionaccesses1.Visible := True;
    end
    else
    begin
      mi_togglebreakpoint.Caption := rs_remove_breakpoint;
      Changestateofregisteratthislocation1.Visible :=
        (bp <> nil) and (bp^.breakpoint_action = bo_ChangeRegister);
      mi_set_specific_breakpoint.Visible := False;
      Breakandtraceinstructions1.Visible := False;
      Findoutwhataddressesthisinstructionaccesses1.Visible := False;
    end;
  end
  else
  begin
    Changestateofregisteratthislocation1.Visible := False;
    mi_set_specific_breakpoint.Visible := False;
    Breakandtraceinstructions1.Visible := False;
    Findoutwhataddressesthisinstructionaccesses1.Visible := False;
  end;

  Changestateofregisteratthislocation1.Enabled := Changestateofregisteratthislocation1.Visible;

  inadvancedoptions := False;

  for i := 0 to advanced_options.Count - 1 do
  begin
    if advanced_options.code[i] <> nil then
    begin
      a := symhandler.get_address_from_name(advanced_options.code[i].symbolname, False, e);
      if not e then
      begin
        if InRangeX(disassemblerview.selected_address, a,
          a + length(advanced_options.code[i].actualopcode) - 1) then
        begin
          inadvancedoptions := True;

          if advanced_options.code[i].changed then
          begin
            mi_replace_with_nops.Caption := rs_restore_with_orginal_code;
            mi_replace_with_nops.imageindex := 44;
          end
          else
          begin
            mi_replace_with_nops.Caption := rs_replace_with_code_that_does_nothing;
            mi_replace_with_nops.imageindex := 42;
          end;

          break;
        end;
      end;
    end;
  end;

  if not inadvancedoptions then
    mi_replace_with_nops.Caption := rs_replace_with_code_that_does_nothing;

  mi_add_to_the_codelist.Visible := not inadvancedoptions;

  mi_deengvm_findoutwhataddressesthisinstructionaccesses.Visible :=
  {$ifdef windows}
isDEENGVMCapable and mi_set_specific_breakpoint.visible
    {$else}
    False
  {$endif}
  ;
  mi_deengvm_findoutwhataddressesthisinstructionaccesses.Enabled :=
    mi_deengvm_findoutwhataddressesthisinstructionaccesses.Visible;
  menuitem5.Visible := mi_deengvm_findoutwhataddressesthisinstructionaccesses.Visible;
  menuitem6.Visible := mi_deengvm_findoutwhataddressesthisinstructionaccesses.Visible;

  mi_set_breakpoint_hw.Enabled := (current_debugger_interface = nil) or
    (dbc_hardware_breakpoint in current_debugger_interface.debugger_capabilities);
  mi_set_breakpoint_sw.Enabled := ((current_debugger_interface = nil) and (not False)) or
    ((current_debugger_interface <> nil) and (dbc_software_breakpoint in
    current_debugger_interface.debugger_capabilities));
  mi_set_breakpoint_pe.Enabled := ((current_debugger_interface = nil) and (not False)) or
    ((current_debugger_interface <> nil) and (dbc_exception_breakpoint in
    current_debugger_interface.debugger_capabilities));
  mi_set_breakpoint_deengvm_exec.Enabled :=
    ((current_debugger_interface = nil) and (False)) or
    ((current_debugger_interface <> nil) and (dbc_deengvm_breakpoint in
    current_debugger_interface.debugger_capabilities));

  mi_set_breakpoint_deengvm_exec.Visible :=
  {$ifdef windows}
has_ept_support
    {$else}
    False
  {$endif}
  ;

  if log_writes then
  begin
    a := minX(disassemblerview.selected_address, disassemblerview.selected_address2);
    a2 := maxX(disassemblerview.selected_address, disassemblerview.selected_address2);

    if a2 = a then
      disassemble(a2);

    mi_undo_last_edit.Visible := has_address_been_changed_range(a, a2);
  end
  else
    mi_undo_last_edit.Visible := False;
end;

procedure t_memory_browser.gd_tlist1_click(Sender: TObject);
begin

  tfrm_gd_tinfo.Create(self).Show;
end;

procedure t_memory_browser.id_tlist1_click(Sender: TObject);
begin

  tfrm_idt.Create(self).Show;
end;

procedure t_memory_browser.FormDestroy(Sender: TObject);
var
  h0, h1, h2, h3: integer;
  params: array of integer;

  reg: TRegistry;

  v: integer;
begin
  memory_browsers.Remove(self);

  if strace <> nil then
    strace.Free;

  if disassembler_history <> nil then
    FreeAndNil(disassembler_history);

  if memorybrowser_history <> nil then
    FreeAndNil(memorybrowser_history);

  if assembler_history <> nil then
    FreeAndNil(assembler_history);

  if has_been_shown then
  begin
    if self.disassemblerview <> nil then
    begin
      setlength(params, 12);

      params[0] := self.disassemblerview.getheaderwidth(0);
      params[1] := self.disassemblerview.getheaderwidth(1);
      params[2] := self.disassemblerview.getheaderwidth(2);
      params[3] := self.disassemblerview.getheaderwidth(3);
      params[4] := self.panel1.Height;
      params[5] := self.register_view.Width;
      params[6] := StrToInt(BoolToStr(self.mi_show_symbols.Checked, '1', '0'));

      v := 0;
      if self.mi_show_module_addresses.Checked then v := v or 1;
      if self.mi_show_section_addresses.Checked then v := v or 2;
      params[7] := v;

      params[9] := self.hexview.locked_row_size;
      params[10] := StrToInt(BoolToStr(self.Kernelmodesymbols1.Checked, '1', '0'));

      params[11] := pnl_stacktrace.Width;

      saveformposition(self, params);
    end;
  end;

  if self.disassemblerview <> nil then
    FreeAndNil(self.disassemblerview);

  if self.hexview <> nil then
    FreeAndNil(self.hexview);

end;

procedure t_memory_browser.newwindow1_click(Sender: TObject);
var
  s: string;
  ns: string;
  i: integer;
begin
  with t_memory_browser.Create(application) do
  begin
    Inc(mbchildcount);

    debug1.Visible := False;
    debug1.Enabled := False;

    sb_show_floats.Visible := False;
    mi_debug_toggle_breakpoint.Visible := False;

    s := Name;
    ns := '';
    for i := length(s) downto 1 do
    begin
      if s[i] in ['0'..'9'] then
        ns := s[i] + ns
      else
        break;
    end;

    Caption := Caption + '* (' + ns + ')';

    Kerneltools1.Enabled := memory_browser.Kerneltools1.Enabled;
    mi_cr3_switcher.Visible := Kerneltools1.Enabled;
    ischild := True;
    Show;
  end;
end;

procedure t_memory_browser.follow1_click(Sender: TObject);
var
  address: ptrUint;
begin
  if is_jump_or_call(disassemblerview.selected_address, address) then
    disassemblerview.selected_address := address;
end;

procedure t_memory_browser.copy_bytes_and_opcodes_click(Sender: TObject);
var
  a, b: ptrUint;
  _tag: integer;
begin

  _tag := (Sender as tmenuitem).Tag;
  if _tag = 0 then raise Exception.Create('Build environment corrupted');

  with tfrm_savedisassembly.Create(self) do
  begin

    a := minX(disassemblerview.selected_address, disassemblerview.selected_address2);
    b := maxX(disassemblerview.selected_address, disassemblerview.selected_address2);

    disassemble(b);
    edit1.Text := inttohex(a, 8);
    edit2.Text := inttohex(b - 1, 8);
    copymode := True;

    cb_address.Checked := not (_tag in [4, 7]);
    cb_bytes.Checked := _tag in [1, 2, 4, 6];
    cb_opcode.Checked := _tag in [1, 3, 6, 7];
    cb_comment.Checked := (_tag = 1);

    button1.click;
    wait_till_done;

    Free;
  end;

end;

procedure t_memory_browser.dissect_p_eheaders1_click(Sender: TObject);
begin

  with tfrm_pe_info.Create(self) do
    Show;
end;

procedure t_memory_browser.get_entry_point_and_data_base(var code: ptrUint; var Data: ptrUint);
var
  ModuleList: TStringList = nil;
  base: ptrUint;
  header: pointer = nil;
  headersize: dword;
  br: ptrUint;
  d: ptruint;
  sectionlist: TStringList;
  i: integer;
begin
  code := $00400000;
  Data := $00400000;

  ModuleList := TStringList.Create;
  symhandler.get_module_list(ModuleList);
  outputdebugstring('Retrieved the module list');

  if ModuleList.Count > 0 then
  begin
    base := ptrUint(ModuleList.Objects[0]);
    Data := base;
    code := base;

    outputdebugstring('Base=' + inttohex(base, 8));

    getmem(header, 4096);
    try
      if readprocessmemory(processhandle, pointer(base), header, 4096, br) then
      begin
        headersize := peinfo_getheadersize(header);

        if headersize > 0 then
        begin
          OutputDebugString('headersize=' + IntToStr(headersize));
          if headersize > 1024 * 512 then exit;

          freememandnil(header);
          getmem(header, headersize);
          if not readprocessmemory(processhandle, pointer(base), header, headersize, br) then exit;

          Outputdebugstring('calling peinfo_getEntryPoint');
          code := base + peinfo_get_entry_point(header, headersize);

          OutputDebugString('calling peinfo_getdatabase');
          d := peinfo_getdatabase(header, headersize);
          if d = 0 then
          begin
            {$ifndef darwin}
            sectionlist := TStringList.Create;
            if peinfo_get_section_list(base, sectionList) then
            begin
              for i := 0 to sectionlist.Count - 1 do
              begin
                if sectionlist[i] = '.data' then
                  Data := t_section_info(sectionlist.Objects[i]).virtualAddress;

                t_section_info(sectionlist.Objects[i]).Free;
              end;
            end;

            sectionlist.Free;
            {$endif}
          end
          else
            Data := base + d;
        end;

      end;
    finally
      if header <> nil then
        freememandnil(header);

      header := nil;
    end;
  end;
  ModuleList.Free;
end;

procedure t_memory_browser.setcodeanddatabase;
var
  code, Data: ptrUint;
begin
  if processid = $ffffffff then
  begin
    code := 0;
    Data := 0;
  end
  else
    get_entry_point_and_data_base(code, Data);

  disassemblerview.selected_address := code;
  memoryaddress := Data;

end;

procedure t_memory_browser.back1_click(Sender: TObject);
begin
  disassemblerview.GoBack;
end;

procedure t_memory_browser.showvaluesofstaticaddresses1_click(Sender: TObject);
begin
  showvalues := not showvalues;
end;

procedure t_memory_browser.findwhat_thiscode_accesses(address: ptrUint);
begin
  if not startdebuggerifneeded then exit;
  if debuggerthread <> nil then
    debuggerthread.find_what_code_accesses(address);
end;

procedure t_memory_browser.deengvm_findwhat_thiscode_accesses(address: ptruint);
const
  IA32_VMX_BASIC_MSR = $480;
  IA32_VMX_TRUE_PROCBASED_CTLS_MSR = $48e;
  IA32_VMX_PROCBASED_CTLS_MSR = $482;
  IA32_VMX_PROCBASED_CTLS2_MSR = $48b;
var
  address2: ptrUint;
  res: word;
  id: integer;

  frm_changed_addresses: tfrm_changed_addresses;
  unlockaddress: qword;
  canuseept: boolean;

  s: string;
  procbased1flags: dword;
  i: integer;
begin
  {$ifdef windows}
  LoadDBK32;
  canuseept:=has_ept_support;

  if not canuseept then
  begin
    messagedlg('This function requires that your CPU supports ''Extended Page Table (EPT)'' which your CPU lacks', mtError,[mbok],0);
    exit;
  end;

  if loaddeengvmifneeded('DEENGVM find routines needs DEENGVM for EPT page hooking. Loading DEENGVM can potentially cause a system freeze. Are you sure?') then
  begin
    if not loaddeengvmifneeded then exit;

    address2:=address;
    s:=disassemble(address2);

    if frm_deengvm_watch_config_find_what_code_accesses=nil then
      frm_deengvm_watch_config_find_what_code_accesses:=tfrm_deengvm_execute_watch_config.create(self);

    frm_deengvm_watch_config_find_what_code_accesses.address:=address;
    frm_deengvm_watch_config_find_what_code_accesses.rb_execute_access.checked:=true;
    frm_deengvm_watch_config_find_what_code_accesses.gb_access_type.visible:=false;

    frm_deengvm_watch_config_find_what_code_accesses.cb_multiple_rip.checked:=true;
    frm_deengvm_watch_config_find_what_code_accesses.cb_multiple_rip.Visible:=false;
    frm_deengvm_watch_config_find_what_code_accesses.cb_whole_page.Visible:=false;

    if frm_deengvm_watch_config_find_what_code_accesses.showmodal=mrok then
    begin
      if frm_deengvm_watch_config_find_what_code_accesses.LockPage then
        unlockaddress:=LockMemory(processid, address and QWORD($fffffffffffff000),4096)
      else
        unlockaddress:=0;

      id:=deengvm_watch_executes(frm_deengvm_watch_config_find_what_code_accesses.PhysicalAddress, address2-address, frm_deengvm_watch_config_find_what_code_accesses.Options, frm_deengvm_watch_config_find_what_code_accesses.MaxEntries);

      if (id<>-1) then
      begin

        frm_changed_addresses:=tfrm_changed_addresses.Create(application);

        if frm_deengvm_watch_config_find_what_code_accesses.LockPage then
          unlockaddress:=LockMemory(processid, address and QWORD($fffffffffffff000),4096)
        else
          unlockaddress:=0;

        frm_changed_addresses.address:=address;

        frm_changed_addresses.debuggerinterfacewatchid:=id;
        frm_changed_addresses.deengvmwatch_unlock:=unlockaddress;
        if default_disassembler.LastDisassembleData.isfloat then
          frm_changed_addresses.cb_display_type.ItemIndex:=3;

        if uppercase(default_disassembler.LastDisassembleData.opcode)='RET' then
        begin
          if processhandler.is64Bit then
            s:='[RSP]'
          else
            s:='[ESP]';
        end
        else
        begin
          i:=pos('[',s)+1;
          if i<>0 then
            s:=copy(s,i,pos(']',s)-i)
          else
          begin

            if processhandler.is64Bit then
              s:='RDI'
            else
              s:='EDI';
          end;
        end;

        frm_changed_addresses.equation:=s;

        frm_changed_addresses.show;
      end
      else
        MessageDlg('deengvm_watch failed', mtError, [mbok],0);

    end;
  end;
  {$endif}
end;

procedure t_memory_browser.findoutwhataddressesthisinstructionaccesses1_click(Sender: TObject);
begin
  try
    findwhat_thiscode_accesses(disassemblerview.selected_address);

  except
    on e: Exception do
    begin
      MessageDlg(e.message, mtError, [mbOK], 0);
    end;
  end;
end;

procedure t_memory_browser.sb_show_floats_click(Sender: TObject);
var
  x: tpoint;
  z: trect;
  newleft: integer;
begin

  if frm_floating_point_panel = nil then
    frm_floating_point_panel := tfrm_floating_point_panel.Create(self);

  newleft := left + Width;
  if newleft + frm_floating_point_panel.Width > screen.Width then
    newleft := screen.Width - frm_floating_point_panel.Width;

  frm_floating_point_panel.Left := newleft;
  frm_floating_point_panel.Top := self.top + (self.ClientOrigin.y - self.top) -
    (frm_floating_point_panel.ClientOrigin.y - frm_floating_point_panel.top);
  frm_floating_point_panel.ClientHeight := scrollbox1.Height;

  frm_floating_point_panel.set_context_pointer(debuggerthread.CurrentThread.context);

  frm_floating_point_panel.Show;
end;

procedure t_memory_browser.script_console1_click(Sender: TObject);
begin

end;

procedure t_memory_browser.display_type_click(Sender: TObject);
var
  x: tmenuitem;
begin

  if (Sender is TMenuItem) then
  begin
    x := TMenuItem(Sender);
    case x.tag of
      0: hexview.DisplayType := dt_byte;
      1: hexview.DisplayType := dt_byte_dec;
      2: hexview.DisplayType := dt_word;
      3: hexview.DisplayType := dt_word_dec;
      4: hexview.DisplayType := dtDword;
      5: hexview.DisplayType := dt_dword_dec;
      6: hexview.DisplayType := dt_qword;
      7: hexview.DisplayType := dt_qword_dec;
      8: hexview.DisplayType := dtsingle;
      9: hexview.DisplayType := dtDouble;
      else
      begin
        if x.tag >= $1000 then
        begin
          hexview.CustomType := t_custom_type(custom_types[x.tag - $1000]);
          hexview.DisplayType := dt_custom;
        end;

      end;
    end;
  end;
end;

procedure t_memory_browser.showjumplines1_click(Sender: TObject);
begin
  showjumplines1.Checked := not showjumplines1.Checked;
  disassemblerview.show_jumplines := showjumplines1.Checked;

  Onlyshowjumplineswithinrange1.Enabled := showjumplines1.Checked;
end;

procedure t_memory_browser.onlyshowjumplineswithinrange1_click(Sender: TObject);
begin
  Onlyshowjumplineswithinrange1.Checked := not Onlyshowjumplineswithinrange1.Checked;
  if Onlyshowjumplineswithinrange1.Checked then
    disassemblerview.show_jumpline_state := jls_only_within_range
  else
    disassemblerview.show_jumpline_state := jls_all;

end;

procedure t_memory_browser.view1_click(Sender: TObject);
begin
  mi_ipt_log.Visible := system_supports_intel_pt and not hideiptcapability;
  mi_ipt_log.Enabled := debuggerthread <> nil;
end;

procedure t_memory_browser.watchmemoryallocations1_click(Sender: TObject);
begin
  if processid = 0 then
  begin
    MessageDlg(rs_please_target_a_process_first, mtError, [mbOK], 0);
    exit;
  end;

  if processid = GetCurrentProcessId then
  begin
    MessageDlg(rs_please_target_another_process, mtError, [mbOK], 0);
    exit;
  end;

  if (frm_memory_alloc_handler <> nil) and (frm_memory_alloc_handler.hookedprocessid <> processid) then
    FreeAndNil(frm_memory_alloc_handler);

  if frm_memory_alloc_handler = nil then
    frm_memory_alloc_handler := tfrm_memory_alloc_handler.Create(self);

  frm_memory_alloc_handler.Show;
end;

procedure t_memory_browser.reload_stacktrace;
var
  s: pptrUintarray;
  x: ptrUint;

  i: integer;
  address, bytes, details: string;
  li: tlistitem;
  c: TListcolumn;

  refname: string;
  refaddress: ptruint;
begin

  lv_stacktrace_data.Items.BeginUpdate;
  try
    if stacktrace2.Checked then
    begin

      if lv_stacktrace_data.columns.Count = 3 then
      begin
        lv_stacktrace_data.Columns.BeginUpdate;
        try
          lv_stacktrace_data.Columns.Clear;
          c := lv_stacktrace_data.Columns.Add;
          c.Caption := rs_return_address;
          c.Width := lv_stacktrace_data.Canvas.TextWidth('DDDDDDDD');
          c.AutoSize := True;

          c := lv_stacktrace_data.Columns.Add;
          c.Caption := rs_parameters;
          c.Width := 200;
          c.AutoSize := True;

        finally
          lv_stacktrace_data.Columns.EndUpdate;
        end;
      end;

      if frm_stacktrace = nil then
        frm_stacktrace := tfrm_stacktrace.Create(self);

      lv_stacktrace_data.Items.Count := frm_stacktrace.ListView1.Items.Count;
    end
    else
    begin

      if lv_stacktrace_data.columns.Count <> 3 then
      begin
        lv_stacktrace_data.Columns.BeginUpdate;
        try
          lv_stacktrace_data.Columns.Clear;
          c := lv_stacktrace_data.Columns.Add;
          c.Caption := rs_address;
          c.Width := 80;
          c := lv_stacktrace_data.Columns.Add;
          if processhandler.is64bit then
          begin
            c.Caption := 'QWORD';
            c.Width := 160;
          end
          else
          begin
            c.Caption := 'DWORD';
            c.Width := 80;
          end;

          c := lv_stacktrace_data.Columns.Add;
          c.Caption := rsValue;
          c.Width := 100;
          c.AutoSize := True;
        finally
          lv_stacktrace_data.Columns.EndUpdate;
        end;
      end;

      if not all1.Checked then
      begin

        getmem(s, f_stacktrace_size);
        try

          readprocessmemory(processhandle,
            pointer(contexthandler.stack_pointer_register^.getValue(context)), s, f_stacktrace_size, x);
          strace.Clear;

          if mi_add_esp.Checked then
          begin
            refname := lowercase(contexthandler.stack_pointer_register^.Name);
            refaddress := contexthandler.stack_pointer_register^.getValue(context);
          end
          else
          if (processhandler.system_architecture = arch_x86) and mi_add_ebp.Checked then
          begin
            refname := 'rbp';
            if not processhandler.is64Bit then
              refname[1] := 'e';

            refaddress := contexthandler.getRegister(refname)^.getValue(context);
          end
          else
          if mi_add_ref.Checked then
          begin
            refname := ' ';
            refaddress := stack_reference;
          end;

          if processhandler.system_architecture = arch_x86 then
            ce_stacktrace(contexthandler.stack_pointer_register^.getValue(context),
              pcontext(context)^.
              {$ifdef cpu64}
rbp
              {$else}
              ebp
              {$endif}
              , contexthandler.instruction_pointer_register^.getValue(context), pbytearray(s), x,
              strace, False, Nonsystemmodulesonly1.Checked or modulesonly1.Checked,
              Nonsystemmodulesonly1.Checked, 0, refaddress, refname);

          lv_stacktrace_data.Items.Count := strace.Count;
        finally
          freememandnil(s);

        end;
      end else
      begin
        lv_stacktrace_data.Items.Count := (f_stacktrace_size div processhandler.pointersize) - 1;
      end;

    end;
  finally
    lv_stacktrace_data.Refresh;
    lv_stacktrace_data.Items.EndUpdate;
  end;

end;

procedure t_memory_browser.maxstacktracesize1_click(Sender: TObject);
var
  s: string;
begin
  s := IntToStr(stacktraceSize);
  InputQuery(rsStacktrace, rs_new_size + ':', s);
  try
    stacktraceSize := StrToInt(s);
    Maxstacktracesize1.Caption := rs_max_stacktrace_size + ': ' + IntToStr(stacktracesize);
  except
  end;
end;

procedure t_memory_browser.all1_click(Sender: TObject);
begin
  all1.Checked := True;
  Modulesonly1.Checked := False;
  Nonsystemmodulesonly1.Checked := False;
  stacktrace2.Checked := False;
  reload_stacktrace;
end;

procedure t_memory_browser.modulesonly1_click(Sender: TObject);
begin
  all1.Checked := False;
  Modulesonly1.Checked := True;
  Nonsystemmodulesonly1.Checked := False;
  stacktrace2.Checked := False;
  reload_stacktrace;
end;

procedure t_memory_browser.nonsystemmodulesonly1_click(Sender: TObject);
begin
  all1.Checked := False;
  Modulesonly1.Checked := False;
  Nonsystemmodulesonly1.Checked := True;
  stacktrace2.Checked := False;
  reload_stacktrace;
end;

procedure t_memory_browser.stacktrace2_click(Sender: TObject);
begin
  all1.Checked := False;
  Modulesonly1.Checked := False;
  Nonsystemmodulesonly1.Checked := False;
  stacktrace2.Checked := True;
  reload_stacktrace;
end;

procedure t_memory_browser.mi_referenced_functions_click(Sender: TObject);
begin
  if (dissectcode = nil) then
  begin
    if MessageDlg(rs_need_to_run_dissect_code, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      dissectcode1_click(Sender);
      frm_dissect_code.ondone := od_open_refered_functions_list;
      frm_dissect_code.btn_start.click;
    end;
  end else
  begin
    if frm_referenced_functions = nil then
      frm_referenced_functions := tfrm_referenced_functions.Create(self);

    frm_referenced_functions.Show;
  end;
end;

procedure t_memory_browser.referencedstrings1_click(Sender: TObject);
begin

  if (dissectcode = nil) then
  begin
    if MessageDlg(rs_need_to_run_dissect_code, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      dissectcode1_click(Sender);
      frm_dissect_code.ondone := od_open_refered_string_list;
      frm_dissect_code.btn_start.click;
    end;
  end else
  begin
    if frm_referenced_strings = nil then
      frm_referenced_strings := tfrm_referenced_strings.Create(self);

    frm_referenced_strings.Show;
  end;
end;

function t_memory_browser.get_returnaddress: ptrUint;
var
  haserror: boolean;
  stack: array [0..1023] of ptrUint;
  x: ptrUint;
  i: integer;
begin

  Result := 0;

  if frm_stacktrace = nil then
    frm_stacktrace := tfrm_stacktrace.Create(self);

  if frm_stacktrace.ListView1.Items.Count > 0 then
  begin
    Result := symhandler.get_address_from_name(frm_stacktrace.ListView1.Items[0].SubItems[2],
      False, haserror);
    if haserror then Result := 0;
  end;

  if Result = 0 then
  begin

    ReadProcessMemory(processhandle,
      pointer(contexthandler.stack_pointer_register^.getValue(context)), @stack[0], 4096, x);
    for i := 0 to (x div processhandler.pointersize) do
    begin
      if symhandler.in_module(stack[i]) and is_executable_address(stack[i]) then
      begin
        Result := stack[i];
        exit;
      end;
    end;
  end;
end;

procedure t_memory_browser.mi_debug_execute_till_return_click(Sender: TObject);
var
  x: ptrUint;
begin
  begin
    x := get_returnaddress;
    if x > 0 then
    begin
      disassemblerview.selected_address := x;
      mi_debug_run_till.Click;
    end else
      beep;
  end;
end;

procedure t_memory_browser.lv_stacktrace_data_data(Sender: TObject; Item: TListItem);
var
  x: dword;
  Value: ptrUint;
  a: ptrUint;
  address, bytes, details: string;
  v: t_variable_type;
  pref: string;

  offset: ptrint;
  offsetstring: string;

  refname: string;
begin

  if stacktrace2.Checked then
  begin

    if frm_stacktrace = nil then
    begin
      frm_stacktrace := tfrm_stacktrace.Create(self);
    end;

    if item.Index < frm_stacktrace.ListView1.Items.Count then
    begin
      item.Data := frm_stacktrace.ListView1.Items[item.index].Data;
      item.Caption := frm_stacktrace.ListView1.Items[item.index].SubItems[2];
      item.SubItems.Add(frm_stacktrace.ListView1.Items[item.index].SubItems[3]);
    end;
  end
  else
  if all1.Checked then
  begin

    a := contexthandler.stack_pointer_register^.getValue(context) + item.Index *
      processhandler.pointersize;

    if laststack <> nil then
    begin
      if processhandler.is64bit then
      begin
        pref := 'r';
        Value := ptruint(pqword(ptruint(laststack) + item.Index * processhandler.pointersize)^);
        item.SubItems.Add(inttohex(Value, 16));
      end
      else
      begin
        pref := 'e';
        Value := ptruint(pdword(ptruint(laststack) + item.Index * processhandler.pointersize)^);
        item.SubItems.Add(inttohex(Value, 8));
      end;

      if mi_add_esp.Checked then
        offsetstring := '(' + pref + 'sp+' + inttohex(item.Index * processhandler.pointersize, 1) + ')'
      else
      begin

        if mi_add_ref.Checked then
        begin
          offset := a - stack_reference;
          refname := ' ';
        end
        else
        begin
          if processhandler.system_architecture = arch_x86 then
          begin
            offset := a - PCONTEXT(context)^.
            {$ifdef cpu64}
rbp
              {$else}
              Ebp
            {$endif}
            ;
            refname := pref + 'bp';
          end
          else
          begin
            offset := a - stack_reference;
            refname := ' ';
          end;

        end;

        if offset < 0 then
          offsetstring := '(' + refname + '-' + inttohex(-offset, 1) + ')'
        else
          offsetstring := '(' + refname + '+' + inttohex(offset, 1) + ')';
      end;

      item.Caption := inttohex(a, 8) + offsetstring;

      v := find_type_of_data(a, pointer(ptruint(laststack) + item.Index * processhandler.pointersize),
        StacktraceSize - item.Index * processhandler.pointersize);
      if v in [vt_byte..vtQword] then
      begin

        if processhandler.is64bit then
          v := vtQword
        else
          v := vt_dword;
      end;

      item.SubItems.Add(DataToString(pbytearray(ptruint(laststack) + item.Index *
        processhandler.pointersize), processhandler.pointersize, v));
    end;
  end else
  begin

    if strace <> nil then
    begin
      if item.index < strace.Count then
      begin
        seperatestacktraceline(strace[item.index], address, bytes, details);
        item.Caption := address;
        item.SubItems.Add(bytes);
        item.SubItems.Add(details);
      end;
    end;
  end;
end;

procedure t_memory_browser.lv_stacktrace_data_dbl_click(Sender: TObject);
var
  hasError: boolean;
  x: ptrUint;

  column: integer;
  cursorpos: tpoint;
  tvrect: trect;
  i: integer;

  currentleft: integer;
  s: string;
  ksh: TShiftState;

  pointed: TListItem;
  mp: tpoint;
begin
  mp := mouse.CursorPos;
  mp := lv_stacktrace_data.ScreenToControl(mp);

  pointed := lv_stacktrace_data.GetItemAt(mp.x, mp.y);

  if pointed = nil then
    pointed := lv_stacktrace_data.Selected;

  if pointed = nil then exit;

  if stacktrace2.Checked then
  begin

    disassemblerview.selected_address := ptruint(pointed.Data);
  end
  else
  begin

    cursorpos := mp;

    column := 0;

    currentleft := 0;
    for i := 0 to lv_stacktrace_data.Columns.Count - 1 do
    begin
      if (cursorpos.X > currentleft) and
        (cursorpos.X < (currentleft + lv_stacktrace_data.Columns[i].Width)) then
      begin
        column := i;
        break;
      end;
      Inc(currentleft, lv_stacktrace_data.Columns[i].Width);
    end;

    if column = 0 then
    begin
      s := pointed.Caption;
      i := pos('(', s);
      if i > 0 then
        s := copy(s, 1, i - 1);

    end
    else
      s := pointed.SubItems[column - 1];

    x := symhandler.get_address_from_name(s, False, haserror);
    if not haserror then
    begin
      ksh := GetKeyShiftState;
      if ssShift in ksh then
      begin
        disassemblerview.selected_address := x;
      end
      else
      if ssCtrl in ksh then
      begin
        hexview.add_to_back_list(pointer(memoryaddress));
        memoryaddress := x;
      end
      else
      if is_executable_address(x) then
      begin
        disassemblerview.selected_address := x;
      end
      else
      begin
        hexview.add_to_back_list(pointer(memoryaddress));
        memoryaddress := x;
      end;
    end;

  end;
end;

procedure t_memory_browser.set_hexview_address(a: ptrUint);
begin
  if hexview <> nil then
    hexview.address := a;
end;

function t_memory_browser.get_hexview_address: ptrUint;
begin
  if hexview <> nil then
    Result := hexview.address
  else
    Result := 0;
end;

procedure t_memory_browser.on_memory_viewer_running;
var
  attached: boolean;
begin

  attached := debuggerthread <> nil;
  tb_run.Enabled := attached;
  tb_step_into.Enabled := attached;
  tb_step_over.Enabled := attached;
  tb_step_out.Enabled := attached;
  tb_run_till.Enabled := attached;
  mi_debug_run.Enabled := attached;
  mi_run_unhandled.Enabled := False;
  mi_run_unhandled.Visible := False;
  mi_debug_step.Enabled := attached;
  mi_debug_step_over.Enabled := attached;
  mi_debug_run_till.Enabled := attached;
  mi_debug_set_address.Enabled := attached;
  stacktrace1.Enabled := attached;
  mi_debug_execute_till_return.Enabled := attached;

  apply_source_code_debug_update;

end;

procedure set_control_font_keep_color(c: TWinControl; f: TFont);
var
  i: integer;
  oldc: tcolor;
  tc: TControl;
  tw: TWinControl absolute tc;
begin
  oldc := c.font.color;
  c.Font.Assign(f);
  c.font.color := oldc;

  for i := 0 to c.ControlCount - 1 do
  begin
    tc := c.Controls[i];
    if (tc is TWinControl) and (tw.Controlcount > 0) then
      set_control_font_keep_color(tw, f);

    if tc is TControl then
    begin
      oldc := tc.font.color;
      tc.Font.Assign(f);
      tc.font.color := oldc;
    end;
  end;
end;

procedure t_memory_browser.set_register_panel_font(f: TFont);
begin
  registerpanelfont.Assign(f);
  scrollbox1.ControlCount;
  set_control_font_keep_color(scrollbox1, f);
end;

procedure t_memory_browser.show_debug_paneltimertimer(Sender: TObject);
begin
  showdebugpaneltimer.Enabled := False;
  showDebugPanels := True;
  register_view.ClientWidth := lbl_flags.left + lbl_flags.Width + 16 + scrollbox1.VertScrollBar.Size;
  scrollbox1.HorzScrollBar.Visible := False;
  scrollbox1.Invalidate;
end;

procedure t_memory_browser.update_debug_context(threadhandle: THandle;
  threadid: dword; changeselection: boolean = True; _debuggerthread: t_debuggerthread = nil);
var
  temp: string = '';
  temp2: string;
  Regstart: string = '';
  charcount: integer = 8;
  bs: dword;
  x: ptrUint;
  stackaddress: PtrUInt;
  i: integer = 0;
  a: ptruint;
  a64: int64;
  d: t_disassembler;

  params: string;
  accessedreglist: TStringList = nil;

  old_context_handler: t_context_info;

  l: TLabel;
  gprlist, flaglist, speciallist: p_context_element_register_list;

  cer: p_context_element_register;

  iptlog: pointer;
  iptlogsize: integer;
begin
  if _debuggerthread <> nil then debuggerthread.execlocation := 41301;

  old_context_handler := contexthandler;
  contexthandler := get_best_context_handler;

  if processhandler.system_architecture = arch_x86 then
  begin
    a := contexthandler.instruction_pointer_register^.getValue(context);
    d := t_disassembler.Create;

    d.disassemble(a, temp);
    params := d.LastDisassembleData.parameters;
    accessedreglist := TStringList.Create;
    accessedreglist.Sorted := True;
    accessedreglist.Duplicates := dupIgnore;
    get_register_list_from_params(params, accessedreglist);

    d.Free;
    d := nil;
  end;

  if frm_threadlist <> nil then
    frm_threadlist.fill_threadlist;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41302;

  if contexthandler <> old_context_handler then
  begin

    self.BeginFormUpdate;
    try
      while pnl_general_registers.ControlCount > 0 do
        pnl_general_registers.Controls[0].Free;

      while pnl_flags.ControlCount > 0 do
        pnl_flags.Controls[0].Free;

      while pnl_extra_registers.ControlCount > 0 do
        pnl_extra_registers.Controls[0].Free;

      gprlist := contexthandler.get_general_purpose_registers;
      if gprlist <> nil then
      begin
        lbl_registers.Visible := True;
        s_registers.Visible := True;
        pnl_general_registers.Visible := True;

        for i := 0 to length(gprlist^) - 1 do
        begin
          l := tlabel.Create(self);
          l.Caption := gprlist^[i].Name;
          l.parent := pnl_general_registers;
          l.Cursor := crHandPoint;
          l.Tag := ptruint(@gprlist^[i]);
          l.PopupMenu := pm_registers;
          l.onclick := register_label_dbl_click;
          l.OnMouseDown := register_mouse_down;
        end;
      end
      else
      begin
        lbl_registers.Visible := False;
        s_registers.Visible := False;
        pnl_general_registers.Visible := False;
      end;

      flaglist := contexthandler.get_general_purpose_flags;
      if flaglist <> nil then
      begin
        lbl_flags.Visible := True;
        sflags.Visible := True;
        pnl_flags.Visible := True;

        for i := 0 to length(flaglist^) - 1 do
        begin
          l := tlabel.Create(self);
          l.Caption := flaglist^[i].Name;
          l.parent := pnl_flags;
          l.Cursor := crHandPoint;
          l.Tag := ptruint(@flaglist^[i]);
          l.PopupMenu := pm_registers;
          l.onclick := register_label_dbl_click;
          l.OnMouseDown := register_mouse_down;
        end;
      end
      else
      begin
        lbl_flags.Visible := False;
        sflags.Visible := False;
        pnl_flags.Visible := False;
      end;

      speciallist := contexthandler.get_specialized_registers;
      if speciallist <> nil then
      begin
        lbl_special.Visible := True;
        s_special.Visible := True;
        pnl_extra_registers.Visible := True;

        for i := 0 to length(speciallist^) - 1 do
        begin
          l := tlabel.Create(self);
          l.Caption := flaglist^[i].Name;
          l.parent := pnl_extra_registers;
          l.Cursor := crHandPoint;
          l.Tag := ptruint(@speciallist^[i]);
          l.PopupMenu := pm_registers;
          l.onclick := register_label_dbl_click;
          l.OnMouseDown := register_mouse_down;
        end;
      end
      else
      begin
        lbl_special.Visible := False;
        s_special.Visible := False;
        pnl_extra_registers.Visible := False;
      end;

    finally
      EndFormUpdate;
    end;

  end;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41303;

  if (accessedreglist <> nil) then
  begin
    for i := 0 to pnl_general_registers.ControlCount - 1 do
    begin
      l := tlabel(pnl_general_registers.Controls[i]);
      if accessedreglist.IndexOf(p_context_element_register(l.Tag).Name) >= 0 then
        l.color := f_accessed_register_color
      else
        l.color := clNone;
    end;

  end;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41304;

  if (not tb_debug.Visible) and (tb_debug.Tag <> -1) then
    show_debug_toolbar;

  mi_debug_run.Enabled := True;
  tb_run.Enabled := True;

  if debuggerthread = nil then exit;

  mi_run_unhandled.Enabled := (debuggerthread.CurrentThread <> nil) and
    debuggerthread.CurrentThread.is_unhandled_exception;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41305;
  mi_run_unhandled.Visible := mi_run_unhandled.Enabled;
  tb_run_unhandled.Enabled := mi_run_unhandled.Enabled;
  tb_run_unhandled.Visible := mi_run_unhandled.Enabled;

  mi_debug_step.Enabled := True;
  tb_step_into.Enabled := True;
  mi_debug_step_over.Enabled := True;
  tb_step_over.Enabled := True;
  mi_debug_run_till.Enabled := True;
  tb_run_till.Enabled := True;
  tb_step_out.Enabled := True;
  mi_debug_set_address.Enabled := True;
  stacktrace1.Enabled := True;
  mi_debug_execute_till_return.Enabled := True;

  if threadid <> 0 then
    Caption := Format(rs_memory_viewer_currently_debugging_thread, [inttohex(threadid, 1)]);

  if (debuggerthread.CurrentThread <> nil) and
    debuggerthread.CurrentThread.is_unhandled_exception then
    Caption := Caption + ' ' + format(rs_because_of_unhandled_exeption,
      [exception_code_to_string(debuggerthread.CurrentThread.last_unhandled_exception_code)]);

  if (frm_stacktrace <> nil) then
  begin
    if (threadhandle = 0) and (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) then
      threadhandle := debuggerthread.CurrentThread.handle;

    frm_stacktrace.stacktrace(threadhandle, context);
  end;

  if changeselection then
  begin
    disassemblerview.selected_address :=
      contexthandler.instruction_pointer_register^.getValue(context);
  end;

  if pnl_general_registers.Visible then
  begin
    for i := 0 to pnl_general_registers.ControlCount - 1 do
    begin
      l := tlabel(pnl_general_registers.Controls[i]);
      cer := p_context_element_register(l.tag);

      temp := padleft(cer^.Name, contexthandler.general_purpose_register_max_char_count) + ' ' +
        cer^.get_full_value_string(context);
      if temp <> l.Caption then
      begin
        l.Font.Color := f_changed_register_color;
        l.Caption := temp;
      end
      else
        l.Font.Color := clWindowText;
    end;
  end;

  if pnl_flags.Visible then
  begin
    for i := 0 to pnl_flags.ControlCount - 1 do
    begin
      l := tlabel(pnl_flags.Controls[i]);
      cer := p_context_element_register(l.tag);
      temp := padleft(cer^.Name, contexthandler.general_purpose_flag_max_char_count) +
        ' ' + cer^.get_flag(context).ToString;
      if temp <> l.Caption then
      begin
        l.Font.Color := f_changed_register_color;
        l.Caption := temp;
      end
      else
        l.Font.Color := clWindowText;
    end;
  end;

  if pnl_extra_registers.Visible then
  begin
    for i := 0 to pnl_extra_registers.ControlCount - 1 do
    begin
      l := tlabel(pnl_extra_registers.Controls[i]);
      cer := p_context_element_register(l.tag);
      temp := padleft(cer^.Name, contexthandler.general_purpose_register_max_char_count) + ' ' +
        cer^.get_value_string(context);
      if temp <> l.Caption then
      begin
        l.Font.Color := f_changed_register_color;
        l.Caption := temp;
      end
      else
        l.Font.Color := clWindowText;
    end;
  end;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41308;

  sb_show_floats.BringToFront;

  if not register_view.Visible then
  begin
    showdebugpaneltimer := ttimer.Create(self);
    showDebugPaneltimer.interval := 1;
    showDebugPaneltimer.OnTimer := show_debug_paneltimertimer;
    showDebugPaneltimer.Enabled := True;

  end;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41309;

  if laststack = nil then
    getmem(laststack, stacktraceSize + 64);

  i := 0;
  stackaddress := contexthandler.stack_pointer_register^.getValue(context);
  while i < stacktracesize do
  begin
    bs := 4096 - ((stackaddress + i) mod 4096);
    bs := min(stacktraceSize - i, bs);

    readprocessmemory(processhandle, pointer(stackaddress + i),
      pointer(ptruint(laststack) + i), bs, x);

    Inc(i, bs);
  end;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41310;

  reload_stacktrace;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41311;

  if frm_floating_point_panel <> nil then
    frm_floating_point_panel.set_context_pointer(context);

  if not memory_browser.Visible then
    memory_browser.Show;

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41312;

  if (frm_watchlist <> nil) and (frm_watchlist.Visible) then
    frm_watchlist.update_context(context);

  if accessedreglist <> nil then
    FreeAndNil(accessedreglist);

  if _debuggerthread <> nil then _debuggerthread.execlocation := 41313;

  {$IFDEF WINDOWS}
  if (debuggerthread<>nil) and debuggerthread.using_ipt and (frmiptlog<>nil) and (frmiptlog.visible) and (debuggerthread.CurrentThread<>nil) then
  begin
    debuggerthread.CurrentThread.get_last_ipt_log(iptlog,iptlogsize);
    frmiptlog.loadlog('',iptlog, iptlogsize);
    freemem(iptlog);
  end;
  {$ENDIF}

  register_view.OnResize(register_view);

  apply_follow_register;
  apply_source_code_debug_update;
end;

initialization
  memory_browsers := TList.Create;

  {$i MemoryBrowserFormUnit.lrs}

finalization
  if memory_browsers <> nil then
    FreeAndNil(memory_browsers);

end.
