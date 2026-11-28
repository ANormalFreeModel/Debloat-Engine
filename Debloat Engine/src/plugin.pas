unit plugin;

{$MODE Delphi}

interface

uses lclproc,
  {$ifdef darwin}
     macport, dynlibs,
  {$endif}
  {$ifdef windows}
     windows,
  {$endif}
  Classes, SysUtils, LCLIntf, CheckLst, Menus, Dialogs, CEFuncProc,
  NewKernelHandler, Graphics, syncobjs, commonTypeDefs, betterControls;

const
  current_plugin_version = 6;

type
  t_plugin_version = record
    version: dword;
    pluginname: pchar;
  end;

type
  p_plugin_version = ^t_plugin_version;

type
  t_plugin_dot_net_init_result = packed record
    Name: pchar;
    GetVersion: pointer;
    enable_plugin: pointer;
    DisablePlugin: pointer;
    version: dword;

  end;

  t_exported_functions_dot_net_v1 = record
    sizeof_exported_functions: integer;
    get_lua_state: pointer;
    LuaRegister: pointer;
    lua_push_class_instance: pointer;
    ProcessMessages: pointer;
    CheckSynchronize: pointer;
  end;

  t_exported_functions5 = record
    sizeof_exported_functions: integer;
    ShowMessage: pointer;
    registerfunction: pointer;
    unregisterfunction: pointer;
    opened_process_id: ^dword;
    opened_process_handle: ^thandle;

    get_main_window_handle: pointer;
    auto_assemble: pointer;
    assembler: pointer;
    disassembler: pointer;
    change_registers_at_address: pointer;
    inject_dll: pointer;
    freeze_mem: pointer;
    unfreezemem: pointer;
    fixmem: pointer;
    processlist: pointer;
    reloadsettings: pointer;
    get_address_from_pointer: pointer;

    ReadProcessMemory: pointer;
    WriteProcessMemory: pointer;
    GetThreadContext: pointer;
    SetThreadContext: pointer;
    SuspendThread: pointer;
    ResumeThread: pointer;
    OpenProcess: pointer;
    WaitForDebugEvent: pointer;
    ContinueDebugEvent: pointer;
    DebugActiveProcess: pointer;
    stop_debugging: pointer;
    stop_register_change: pointer;
    VirtualProtect: pointer;
    VirtualProtectEx: pointer;
    VirtualQueryEx: pointer;
    VirtualAllocEx: pointer;
    CreateRemoteThread: pointer;
    OpenThread: pointer;
    GetPEProcess: pointer;
    GetPEThread: pointer;
    GetThreadsProcessOffset: pointer;
    GetThreadListEntryOffset: pointer;
    get_processname_offset: pointer;
    GetDebugportOffset: pointer;
    GetPhysicalAddress: pointer;
    protect_me: pointer;
    GetCR4: pointer;
    GetCR3: pointer;
    set_cr3: pointer;
    GetSDT: pointer;
    GetSDTShadow: pointer;
    set_alternate_debug_method: pointer;
    get_alternate_debug_method: pointer;
    DebugProcess: pointer;
    change_reg_on_bp: pointer;
    retrieve_debug_data: pointer;
    StartProcessWatch: pointer;
    WaitForProcessListData: pointer;
    GetProcessNameFromID: pointer;
    GetProcessNameFromPEProcess: pointer;
    kernel_open_process: pointer;
    kernel_read_process_memory: pointer;
    kernel_write_process_memory: pointer;
    kernel_virtual_alloc_ex: pointer;
    IsValidHandle: pointer;
    GetIDTCurrentThread: pointer;
    GetIDTs: pointer;
    MakeWritable: pointer;
    GetLoadedState: pointer;
    DBKSuspendThread: pointer;
    DBKResumeThread: pointer;
    DBKSuspendProcess: pointer;
    DBKResumeProcess: pointer;
    KernelAlloc: pointer;
    GetKProcAddress: pointer;
    CreateToolhelp32Snapshot: pointer;
    Process32First: pointer;
    Process32Next: pointer;
    Thread32First: pointer;
    Thread32Next: pointer;
    Module32First: pointer;
    Module32Next: pointer;
    Heap32ListFirst: pointer;
    Heap32ListNext: pointer;

    mainform: pointer;
    memory_browser: pointer;

    sym_name_to_address: pointer;
    sym_address_to_name: pointer;
    sym_generate_api_hook_script: pointer;

    LoadDBK32: pointer;
    loaddeengvmifneeded: pointer;
    previous_opcode: pointer;
    next_opcode: pointer;
    disassemble_ex: pointer;
    loadModule: pointer;
    aa_add_extra_command: pointer;
    aa_remove_extra_command: pointer;

    create_table_entry: pointer;
    get_table_entry: pointer;
    memrec_set_description: pointer;
    memrec_get_description: pointer;
    memrec_get_address: pointer;
    memrec_set_address: pointer;
    memrec_get_type: pointer;
    memrec_set_type: pointer;
    memrec_get_value: pointer;
    memrec_set_value: pointer;
    memrec_get_script: pointer;
    memrec_set_script: pointer;
    memrec_isfrozen: pointer;
    memrec_freeze: pointer;
    memrec_unfreeze: pointer;
    memrec_set_color: pointer;
    memrec_appendtoentry: pointer;
    memrec_delete: pointer;

    get_process_id_from_process_name: pointer;
    open_process_ex: pointer;
    debug_process_ex: pointer;
    pause: pointer;
    unpause: pointer;

    debug_set_breakpoint: pointer;
    debug_remove_breakpoint: pointer;
    debug_continue_from_breakpoint: pointer;

    close_ce: pointer;
    hide_all_ce_windows: pointer;
    unhide_main_c_ewindow: pointer;
    createForm: pointer;
    form_center_screen: pointer;
    form_hide: pointer;
    form_show: pointer;
    form_on_close: pointer;

    createPanel: pointer;
    create_group_box: pointer;
    createButton: pointer;
    createImage: pointer;
    image_load_image_from_file: pointer;
    image_transparent: pointer;
    image_stretch: pointer;

    createLabel: pointer;
    create_edit: pointer;
    create_memo: pointer;
    createTimer: pointer;
    timer_set_interval: pointer;
    timer_on_timer: pointer;
    control_set_caption: pointer;
    control_get_caption: pointer;
    control_set_position: pointer;
    control_get_x: pointer;
    control_get_y: pointer;
    control_set_size: pointer;
    control_get_width: pointer;
    control_get_height: pointer;
    control_set_align: pointer;
    control_on_click: pointer;

    object_destroy: pointer;
    messageDialog: pointer;
    speedhack_set_speed: pointer;

    ExecuteKernelCode: pointer;
    UserdefinedInterruptHook: pointer;
    get_lua_state: pointer;
    main_thread_call: pointer;
  end;

type
  p_exported_functions5 = ^t_exported_functions5;

type
  t_exported_functions = t_exported_functions5;

type
  t_exported_functions4 = record
    sizeof_exported_functions: integer;
    ShowMessage: pointer;
    registerfunction: pointer;
    unregisterfunction: pointer;
    opened_process_id: ^dword;
    opened_process_handle: ^thandle;

    get_main_window_handle: pointer;
    auto_assemble: pointer;
    assembler: pointer;
    disassembler: pointer;
    change_registers_at_address: pointer;
    inject_dll: pointer;
    freeze_mem: pointer;
    unfreezemem: pointer;
    fixmem: pointer;
    processlist: pointer;
    reloadsettings: pointer;
    get_address_from_pointer: pointer;

    ReadProcessMemory: pointer;
    WriteProcessMemory: pointer;
    GetThreadContext: pointer;
    SetThreadContext: pointer;
    SuspendThread: pointer;
    ResumeThread: pointer;
    OpenProcess: pointer;
    WaitForDebugEvent: pointer;
    ContinueDebugEvent: pointer;
    DebugActiveProcess: pointer;
    stop_debugging: pointer;
    stop_register_change: pointer;
    VirtualProtect: pointer;
    VirtualProtectEx: pointer;
    VirtualQueryEx: pointer;
    VirtualAllocEx: pointer;
    CreateRemoteThread: pointer;
    OpenThread: pointer;
    GetPEProcess: pointer;
    GetPEThread: pointer;
    GetThreadsProcessOffset: pointer;
    GetThreadListEntryOffset: pointer;
    get_processname_offset: pointer;
    GetDebugportOffset: pointer;
    GetPhysicalAddress: pointer;
    protect_me: pointer;
    GetCR4: pointer;
    GetCR3: pointer;
    set_cr3: pointer;
    GetSDT: pointer;
    GetSDTShadow: pointer;
    set_alternate_debug_method: pointer;
    get_alternate_debug_method: pointer;
    DebugProcess: pointer;
    change_reg_on_bp: pointer;
    retrieve_debug_data: pointer;
    StartProcessWatch: pointer;
    WaitForProcessListData: pointer;
    GetProcessNameFromID: pointer;
    GetProcessNameFromPEProcess: pointer;
    kernel_open_process: pointer;
    kernel_read_process_memory: pointer;
    kernel_write_process_memory: pointer;
    kernel_virtual_alloc_ex: pointer;
    IsValidHandle: pointer;
    GetIDTCurrentThread: pointer;
    GetIDTs: pointer;
    MakeWritable: pointer;
    GetLoadedState: pointer;
    DBKSuspendThread: pointer;
    DBKResumeThread: pointer;
    DBKSuspendProcess: pointer;
    DBKResumeProcess: pointer;
    KernelAlloc: pointer;
    GetKProcAddress: pointer;
    CreateToolhelp32Snapshot: pointer;
    Process32First: pointer;
    Process32Next: pointer;
    Thread32First: pointer;
    Thread32Next: pointer;
    Module32First: pointer;
    Module32Next: pointer;
    Heap32ListFirst: pointer;
    Heap32ListNext: pointer;

    mainform: pointer;
    memory_browser: pointer;

    sym_name_to_address: pointer;
    sym_address_to_name: pointer;
    sym_generate_api_hook_script: pointer;

    LoadDBK32: pointer;
    loaddeengvmifneeded: pointer;
    previous_opcode: pointer;
    next_opcode: pointer;
    disassemble_ex: pointer;
    loadModule: pointer;
    aa_add_extra_command: pointer;
    aa_remove_extra_command: pointer;

    create_table_entry: pointer;
    get_table_entry: pointer;
    memrec_set_description: pointer;
    memrec_get_description: pointer;
    memrec_get_address: pointer;
    memrec_set_address: pointer;
    memrec_get_type: pointer;
    memrec_set_type: pointer;
    memrec_get_value: pointer;
    memrec_set_value: pointer;
    memrec_get_script: pointer;
    memrec_set_script: pointer;
    memrec_isfrozen: pointer;
    memrec_freeze: pointer;
    memrec_unfreeze: pointer;
    memrec_set_color: pointer;
    memrec_appendtoentry: pointer;
    memrec_delete: pointer;

    get_process_id_from_process_name: pointer;
    open_process_ex: pointer;
    debug_process_ex: pointer;
    pause: pointer;
    unpause: pointer;

    debug_set_breakpoint: pointer;
    debug_remove_breakpoint: pointer;
    debug_continue_from_breakpoint: pointer;

    close_ce: pointer;
    hide_all_ce_windows: pointer;
    unhide_main_c_ewindow: pointer;
    createForm: pointer;
    form_center_screen: pointer;
    form_hide: pointer;
    form_show: pointer;
    form_on_close: pointer;

    createPanel: pointer;
    create_group_box: pointer;
    createButton: pointer;
    createImage: pointer;
    image_load_image_from_file: pointer;
    image_transparent: pointer;
    image_stretch: pointer;

    createLabel: pointer;
    create_edit: pointer;
    create_memo: pointer;
    createTimer: pointer;
    timer_set_interval: pointer;
    timer_on_timer: pointer;
    control_set_caption: pointer;
    control_get_caption: pointer;
    control_set_position: pointer;
    control_get_x: pointer;
    control_get_y: pointer;
    control_set_size: pointer;
    control_get_width: pointer;
    control_get_height: pointer;
    control_set_align: pointer;
    control_on_click: pointer;

    object_destroy: pointer;
    messageDialog: pointer;
    speedhack_set_speed: pointer;

  end;

type
  p_exported_functions4 = ^t_exported_functions4;

type
  t_exported_functions3 = record
    sizeof_exported_functions: integer;
    ShowMessage: pointer;
    registerfunction: pointer;
    unregisterfunction: pointer;
    opened_process_id: ^dword;
    opened_process_handle: ^thandle;

    get_main_window_handle: pointer;
    auto_assemble: pointer;
    assembler: pointer;
    disassembler: pointer;
    change_registers_at_address: pointer;
    inject_dll: pointer;
    freeze_mem: pointer;
    unfreezemem: pointer;
    fixmem: pointer;
    processlist: pointer;
    reloadsettings: pointer;
    get_address_from_pointer: pointer;

    ReadProcessMemory: pointer;
    WriteProcessMemory: pointer;
    GetThreadContext: pointer;
    SetThreadContext: pointer;
    SuspendThread: pointer;
    ResumeThread: pointer;
    OpenProcess: pointer;
    WaitForDebugEvent: pointer;
    ContinueDebugEvent: pointer;
    DebugActiveProcess: pointer;
    stop_debugging: pointer;
    stop_register_change: pointer;
    VirtualProtect: pointer;
    VirtualProtectEx: pointer;
    VirtualQueryEx: pointer;
    VirtualAllocEx: pointer;
    CreateRemoteThread: pointer;
    OpenThread: pointer;
    GetPEProcess: pointer;
    GetPEThread: pointer;
    GetThreadsProcessOffset: pointer;
    GetThreadListEntryOffset: pointer;
    get_processname_offset: pointer;
    GetDebugportOffset: pointer;
    GetPhysicalAddress: pointer;
    protect_me: pointer;
    GetCR4: pointer;
    GetCR3: pointer;
    set_cr3: pointer;
    GetSDT: pointer;
    GetSDTShadow: pointer;
    set_alternate_debug_method: pointer;
    get_alternate_debug_method: pointer;
    DebugProcess: pointer;
    change_reg_on_bp: pointer;
    retrieve_debug_data: pointer;
    StartProcessWatch: pointer;
    WaitForProcessListData: pointer;
    GetProcessNameFromID: pointer;
    GetProcessNameFromPEProcess: pointer;
    kernel_open_process: pointer;
    kernel_read_process_memory: pointer;
    kernel_write_process_memory: pointer;
    kernel_virtual_alloc_ex: pointer;
    IsValidHandle: pointer;
    GetIDTCurrentThread: pointer;
    GetIDTs: pointer;
    MakeWritable: pointer;
    GetLoadedState: pointer;
    DBKSuspendThread: pointer;
    DBKResumeThread: pointer;
    DBKSuspendProcess: pointer;
    DBKResumeProcess: pointer;
    KernelAlloc: pointer;
    GetKProcAddress: pointer;
    CreateToolhelp32Snapshot: pointer;
    Process32First: pointer;
    Process32Next: pointer;
    Thread32First: pointer;
    Thread32Next: pointer;
    Module32First: pointer;
    Module32Next: pointer;
    Heap32ListFirst: pointer;
    Heap32ListNext: pointer;

    mainform: pointer;
    memory_browser: pointer;

    sym_name_to_address: pointer;
    sym_address_to_name: pointer;
    sym_generate_api_hook_script: pointer;

    LoadDBK32: pointer;
    loaddeengvmifneeded: pointer;
    previous_opcode: pointer;
    next_opcode: pointer;
    disassemble_ex: pointer;
    loadModule: pointer;
    aa_add_extra_command: pointer;
    aa_remove_extra_command: pointer;

  end;

type
  p_exported_functions3 = ^t_exported_functions3;

type
  t_exported_functions2 = record
    sizeof_exported_functions: integer;
    ShowMessage: pointer;
    registerfunction: pointer;
    unregisterfunction: pointer;
    opened_process_id: ^dword;
    opened_process_handle: ^thandle;

    get_main_window_handle: pointer;
    auto_assemble: pointer;
    assembler: pointer;
    disassembler: pointer;
    change_registers_at_address: pointer;
    inject_dll: pointer;
    freeze_mem: pointer;
    unfreezemem: pointer;
    fixmem: pointer;
    processlist: pointer;
    reloadsettings: pointer;
    get_address_from_pointer: pointer;

    ReadProcessMemory: pointer;
    WriteProcessMemory: pointer;
    GetThreadContext: pointer;
    SetThreadContext: pointer;
    SuspendThread: pointer;
    ResumeThread: pointer;
    OpenProcess: pointer;
    WaitForDebugEvent: pointer;
    ContinueDebugEvent: pointer;
    DebugActiveProcess: pointer;
    stop_debugging: pointer;
    stop_register_change: pointer;
    VirtualProtect: pointer;
    VirtualProtectEx: pointer;
    VirtualQueryEx: pointer;
    VirtualAllocEx: pointer;
    CreateRemoteThread: pointer;
    OpenThread: pointer;
    GetPEProcess: pointer;
    GetPEThread: pointer;
    GetThreadsProcessOffset: pointer;
    GetThreadListEntryOffset: pointer;
    get_processname_offset: pointer;
    GetDebugportOffset: pointer;
    GetPhysicalAddress: pointer;
    protect_me: pointer;
    GetCR4: pointer;
    GetCR3: pointer;
    set_cr3: pointer;
    GetSDT: pointer;
    GetSDTShadow: pointer;
    set_alternate_debug_method: pointer;
    get_alternate_debug_method: pointer;
    DebugProcess: pointer;
    change_reg_on_bp: pointer;
    retrieve_debug_data: pointer;
    StartProcessWatch: pointer;
    WaitForProcessListData: pointer;
    GetProcessNameFromID: pointer;
    GetProcessNameFromPEProcess: pointer;
    kernel_open_process: pointer;
    kernel_read_process_memory: pointer;
    kernel_write_process_memory: pointer;
    kernel_virtual_alloc_ex: pointer;
    IsValidHandle: pointer;
    GetIDTCurrentThread: pointer;
    GetIDTs: pointer;
    MakeWritable: pointer;
    GetLoadedState: pointer;
    DBKSuspendThread: pointer;
    DBKResumeThread: pointer;
    DBKSuspendProcess: pointer;
    DBKResumeProcess: pointer;
    KernelAlloc: pointer;
    GetKProcAddress: pointer;
    CreateToolhelp32Snapshot: pointer;
    Process32First: pointer;
    Process32Next: pointer;
    Thread32First: pointer;
    Thread32Next: pointer;
    Module32First: pointer;
    Module32Next: pointer;
    Heap32ListFirst: pointer;
    Heap32ListNext: pointer;

    mainform: pointer;
    memory_browser: pointer;

    sym_name_to_address: pointer;
    sym_address_to_name: pointer;
    sym_generate_api_hook_script: pointer;
  end;

type
  p_exported_functions2 = ^t_exported_functions2;

type
  t_exported_functions1 = record
    sizeof_exported_functions: integer;
    ShowMessage: pointer;
    registerfunction: pointer;
    unregisterfunction: pointer;
    opened_process_id: ^dword;
    opened_process_handle: ^thandle;

    get_main_window_handle: pointer;
    auto_assemble: pointer;
    assembler: pointer;
    disassembler: pointer;
    change_registers_at_address: pointer;
    inject_dll: pointer;
    freeze_mem: pointer;
    unfreezemem: pointer;
    fixmem: pointer;
    processlist: pointer;
    reloadsettings: pointer;
    get_address_from_pointer: pointer;

    ReadProcessMemory: pointer;
    WriteProcessMemory: pointer;
    GetThreadContext: pointer;
    SetThreadContext: pointer;
    SuspendThread: pointer;
    ResumeThread: pointer;
    OpenProcess: pointer;
    WaitForDebugEvent: pointer;
    ContinueDebugEvent: pointer;
    DebugActiveProcess: pointer;
    stop_debugging: pointer;
    stop_register_change: pointer;
    VirtualProtect: pointer;
    VirtualProtectEx: pointer;
    VirtualQueryEx: pointer;
    VirtualAllocEx: pointer;
    CreateRemoteThread: pointer;
    OpenThread: pointer;
    GetPEProcess: pointer;
    GetPEThread: pointer;
    GetThreadsProcessOffset: pointer;
    GetThreadListEntryOffset: pointer;
    get_processname_offset: pointer;
    GetDebugportOffset: pointer;
    GetPhysicalAddress: pointer;
    protect_me: pointer;
    GetCR4: pointer;
    GetCR3: pointer;
    set_cr3: pointer;
    GetSDT: pointer;
    GetSDTShadow: pointer;
    set_alternate_debug_method: pointer;
    get_alternate_debug_method: pointer;
    DebugProcess: pointer;
    change_reg_on_bp: pointer;
    retrieve_debug_data: pointer;
    StartProcessWatch: pointer;
    WaitForProcessListData: pointer;
    GetProcessNameFromID: pointer;
    GetProcessNameFromPEProcess: pointer;
    kernel_open_process: pointer;
    kernel_read_process_memory: pointer;
    kernel_write_process_memory: pointer;
    kernel_virtual_alloc_ex: pointer;
    IsValidHandle: pointer;
    GetIDTCurrentThread: pointer;
    GetIDTs: pointer;
    MakeWritable: pointer;
    GetLoadedState: pointer;
    DBKSuspendThread: pointer;
    DBKResumeThread: pointer;
    DBKSuspendProcess: pointer;
    DBKResumeProcess: pointer;
    KernelAlloc: pointer;
    GetKProcAddress: pointer;
    CreateToolhelp32Snapshot: pointer;
    Process32First: pointer;
    Process32Next: pointer;
    Thread32First: pointer;
    Thread32Next: pointer;
    Module32First: pointer;
    Module32Next: pointer;
    Heap32ListFirst: pointer;
    Heap32ListNext: pointer;

    mainform: pointer;
    memory_browser: pointer;
    previous_opcode: pointer;
  end;

type
  p_exported_functions1 = ^t_exported_functions1;

type
  p_exported_functions = ^t_exported_functions;

type
  t_get_version = function(var plugin_version: t_plugin_version;
    t_plugin_version_size: integer): BOOL; stdcall;

type
  t_initialize_plugin = function(var exported_functions: t_exported_functions;
    pluginid: dword): BOOL; stdcall;

type
  t_disable_plugin = function: BOOL; stdcall;

type
  t_plugin0_selected_record = record
    interpretedaddress: pchar;
    address: ptrUint;
    is_pointer: BOOL;
    countoffsets: integer;
    offsets: PDWordArray;
    description: pchar;
    valuetype: byte;
    size: byte;
  end;

type
  p_plugin0_selected_record = ^t_plugin0_selected_record;

type
  t_pluginfunction0 = function(selected_record: p_plugin0_selected_record): bool; stdcall;

type
  t_pluginfunction_type0 = class
  public
    pluginid: integer;
    functionid: integer;
    Name: string;
    callback: t_pluginfunction0;
    menuitem: TMenuItem;
  end;

type
  t_pluginfunction1 = function(disassembleraddress: pptruint; selected_disassembler_address: pptruint;
    hexviewaddress: pptruint): bool; stdcall;

type
  t_pluginfunction_type1 = class
  public
    pluginid: integer;
    functionid: integer;
    Name: string;
    callback: t_pluginfunction1;
    menuitem: TMenuItem;
  end;

type
  t_plugin_function2 = function(debugevent: PDebugEvent): integer; stdcall;

type
  t_pluginfunction_type2 = class
  public
    pluginid: integer;
    functionid: integer;
    callback: t_plugin_function2;
  end;

type
  t_plugin_function3 = function(processid: dword; peprocess: ptruint; created: BOOL): integer; stdcall;

type
  t_plugin_function3_version1 = function(processid: dword; peprocess: ptruint): integer; stdcall;

type
  t_pluginfunction_type3 = class
  public
    pluginid: integer;
    functionid: integer;
    callback: t_plugin_function3;
  end;

type
  t_plugin_function4 = function(section: integer): boolean; stdcall;

type
  t_pluginfunction_type4 = class
  public
    pluginid: integer;
    functionid: integer;
    callback: t_plugin_function4;
  end;

type
  t_pluginfunction5 = procedure; stdcall;

type
  t_pluginfunction_type5 = class
  public
    pluginid: integer;
    functionid: integer;
    Name: string;
    callback: t_pluginfunction5;
    menuitem: TMenuItem;
  end;

type
  t_pluginfunction6 = function(selected_address: pptruint): bool; stdcall;

type
  tpluginfuntion6_on_context = function(selected_address: ptruint; addressofname: pointer;
    Show: pbool): bool; stdcall;

type
  tpluginfuntion6_on_context_version5 = function(selected_address: ptruint;
    addressofname: pointer): bool; stdcall;

type
  t_pluginfunction_type6 = class
  public
    pluginid: integer;
    functionid: integer;
    Name: string;
    callback: t_pluginfunction6;
    callback_on_context: tpluginfuntion6_on_context;
    menuitem: TMenuItem;
  end;

type
  t_plugin_function7 = procedure(address: ptruint; address_string_pointer: pointer;
    bytestringpointer: pointer; opcodestringpointer: pointer; specialstringpointer: pointer;
    textcolor: PColor); stdcall;

type
  t_pluginfunction_type7 = class
  public
    pluginid: integer;
    functionid: integer;
    callback: t_plugin_function7;
  end;

type
  t_plugin_function8 = procedure(line: ppchar; phase: integer; id: integer); stdcall;

type
  t_plugin_function8_version5 = procedure(line: ppchar; phase: integer); stdcall;

type
  t_pluginfunction_type8 = class
  public
    pluginid: integer;
    functionid: integer;
    callback: t_plugin_function8;
  end;

type
  t_plugin = record
    dllname: string;
    filepath: string;
    hmodule: thandle;
    Name: string;
    plugin_version: integer;
    dot_net: boolean;
    Enabled: boolean;
    GetVersion: t_get_version;
    enable_plugin: t_initialize_plugin;
    DisablePlugin: t_disable_plugin;
    nextid: integer;
    registered_functions0: array of t_pluginfunction_type0;
    registered_functions1: array of t_pluginfunction_type1;
    registered_functions2: array of t_pluginfunction_type2;
    registered_functions3: array of t_pluginfunction_type3;
    registered_functions4: array of t_pluginfunction_type4;
    registered_functions5: array of t_pluginfunction_type5;
    registered_functions6: array of t_pluginfunction_type6;
    registered_functions7: array of t_pluginfunction_type7;
    registered_functions8: array of t_pluginfunction_type8;
  end;

type
  t_plugin_handler = class
  private
    plugin_cs: TCriticalSection;
    plugins: array of t_plugin;
    function get_dll_file_path(pluginid: integer): string;
    function dot_net_plugin_get_plugin_name(dllname: string): string;
    function dot_net_load_plugin(dllname: string): integer;
  public
    function get_plugin_id(dllname: string): integer;
    function get_plugin_name(dllname: string): string;
    function load_plugin(dllname: string): integer;
    procedure unload_plugin(pluginid: integer);
    procedure fill_check_list_box(clb: TCheckListbox);
    procedure enable_plugin(pluginid: integer);
    procedure DisablePlugin(pluginid: integer);
    procedure handle_auto_assembler_plugin(line: ppchar; phase: integer; id: integer);
    procedure handledisassembler_context_popup(address: ptruint);
    procedure handledisassemblerplugins(address: ptruint; address_string_pointer: pointer;
      bytestringpointer: pointer; opcodestringpointer: pointer; specialstringpointer: pointer;
      textcolor: PColor);
    function handledebuggerplugins(devent: PDebugEvent): integer;
    function handlenewprocessplugins(processid: dword; peprocess: ptruint;
      created: boolean): boolean;
    function handlechangedpointers(section: integer): boolean;
    function registerfunction(pluginid, functiontype: integer; init: pointer): integer;
    function unregisterfunction(pluginid, functionid: integer): boolean;
    property dllfilepath[pluginid: integer]: string read get_dll_file_path;
    constructor Create;
    destructor Destroy; override;
  end;

var
  pluginhandler: t_plugin_handler;
  exported_functions: t_exported_functions;
  exportedfunctionsdotnet: t_exported_functions_dot_net_v1;

  on_api_pointer_change: TNotifyEvent;

implementation

uses {$ifndef macstandalone}MainUnit,{$endif}memorybrowserformunit, formsettingsunit,
  pluginexports, SynHighlighterAA,
  {$ifdef windows}DBK32functions,{$endif} luahandler, processhandlerunit
  {$ifdef windows}, BetterDLLSearchPath{$endif}, dotnethost, PEInfoFunctions, luaclass;

resourcestring
  rs_error_enabling = 'Error enabling %s';
  rs_error_disabling = 'Error disabling %s';
  rs_error_loading_only_dll_files_are_allowed = 'Error loading %s. Only DLL files are allowed';
  rs_error_loading_the_dll_is_missing_the_ce_plugin_get_version_f =
    'Error loading %s. The dll is missing the CEPlugin_GetVersion function';
  rs_is_missing_the_ce_plugin_initialize_plugin_export =
    '%s is missing the CEPlugin_InitializePlugin export';
  rs_is_missing_the_ce_plugin_disable_plugin_export =
    '%s is missing the CEPlugin_DisablePlugin export';
  rs_error_loading_the_dll_is_missing_the_ce_plugin_get_version_e =
    'Error loading %s. The dll is missing the CEPlugin_GetVersion export';
  rs_error_loading_this_dll_requires_a_newer_version_of_ce_to_func =
    'Error loading %s. This dll requires a newer version of ce to function properly';
  rs_error_loading_the_get_version_function_returned_false =
    'Error loading %s. The GetVersion function returned FALSE';
  rs_plug_the_plugin_dll_could_not_be_loaded = 'The plugin dll could not be loaded:';

function t_plugin_handler.get_dll_file_path(pluginid: integer): string;
begin
  plugin_cs.Enter;
  Result := plugins[pluginid].filepath;
  plugin_cs.Leave;
end;

function t_plugin_handler.registerfunction(pluginid, functiontype: integer; init: pointer): integer;
type
  Tfunction0 = record
    Name: pchar;
    callbackroutine: pointer;
  end;
type
  Tfunction1 = record
    Name: pchar;
    callbackroutine: pointer;
    shortcut: pchar;
  end;
type
  t_function2 = record
    callbackroutine: pointer;
  end;
type
  Tfunction6 = record
    Name: pchar;
    callbackroutine: pointer;
    callbackroutine_on_context: pointer;
    shortcut: pchar;
  end;
type
  p_function0 = ^TFunction0;
type
  p_function1 = ^TFunction1;
type
  p_function2 = ^t_function2;
type
  p_function3 = ^t_function2;
type
  p_function4 = ^t_function2;
type
  p_function5 = ^TFunction1;
type
  p_function6 = ^TFunction6;
type
  p_function7 = ^t_function2;
type
  p_function8 = ^t_function2;
var
  i: integer;
  newmenuitem: TMenuItem;
  f0: t_pluginfunction_type0;
  f1: t_pluginfunction_type1;
  f2: t_pluginfunction_type2;
  f3: t_pluginfunction_type3;
  f4: t_pluginfunction_type4;
  f5: t_pluginfunction_type5;
  f6: t_pluginfunction_type6;
  f7: t_pluginfunction_type7;
  f8: t_pluginfunction_type8;
begin
  Result := -1;

  plugin_cs.enter;
  try
    if pluginid >= length(plugins) then exit;

    case functiontype of
      0: begin

        f0 := t_pluginfunction_type0.Create;
        f0.pluginid := pluginid;
        f0.functionid := plugins[pluginid].nextid;
        f0.Name := p_function0(init).Name;
        f0.callback := p_function0(init).callbackroutine;

        if not mainform.Plugins1.Visible then
          mainform.Plugins1.Visible := True;

        newmenuitem := tmenuitem.Create(mainform);
        newmenuitem.Caption := f0.Name;
        newmenuitem.Tag := ptruint(f0);
        newmenuitem.onclick := mainform.plugintype0click;
        mainform.Plugins1.Add(newmenuitem);

        f0.menuitem := newmenuitem;

        setlength(plugins[pluginid].registered_functions0, length(
          plugins[pluginid].registered_functions0) + 1);
        plugins[pluginid].registered_functions0[length(
          plugins[pluginid].registered_functions0) - 1] := f0;

        Result := plugins[pluginid].nextid;
      end;

      1: begin

        f1 := t_pluginfunction_type1.Create;
        f1.pluginid := pluginid;
        f1.functionid := plugins[pluginid].nextid;
        f1.Name := p_function1(init).Name;
        f1.callback := p_function1(init).callbackroutine;

        if not memory_browser.Plugins1.Visible then
          memory_browser.Plugins1.Visible := True;

        newmenuitem := tmenuitem.Create(mainform);
        newmenuitem.Caption := f1.Name;
        newmenuitem.Tag := ptruint(f1);
        newmenuitem.onclick := memory_browser.plugintype1click;

        if plugins[pluginid].plugin_version > 1 then
        begin
          try

            newmenuitem.ShortCut := TextToShortCut(p_function1(init).shortcut);
          except

          end;
        end;
        memory_browser.Plugins1.Add(newmenuitem);

        f1.menuitem := newmenuitem;

        setlength(plugins[pluginid].registered_functions1, length(
          plugins[pluginid].registered_functions1) + 1);
        plugins[pluginid].registered_functions1[length(
          plugins[pluginid].registered_functions1) - 1] := f1;

        Result := plugins[pluginid].nextid;
      end;

      2: begin

        f2 := t_pluginfunction_type2.Create;
        f2.pluginid := pluginid;
        f2.functionid := plugins[pluginid].nextid;
        f2.callback := p_function2(init).callbackroutine;

        setlength(plugins[pluginid].registered_functions2, length(
          plugins[pluginid].registered_functions2) + 1);
        plugins[pluginid].registered_functions2[length(
          plugins[pluginid].registered_functions2) - 1] := f2;

        Result := plugins[pluginid].nextid;
      end;

      3: begin

        f3 := t_pluginfunction_type3.Create;
        f3.pluginid := pluginid;
        f3.functionid := plugins[pluginid].nextid;
        f3.callback := p_function2(init).callbackroutine;

        setlength(plugins[pluginid].registered_functions3,
          length(plugins[pluginid].registered_functions3) + 1);
        plugins[pluginid].registered_functions3[length(
          plugins[pluginid].registered_functions3) - 1] := f3;

        Result := plugins[pluginid].nextid;
      end;

      4: begin

        f4 := t_pluginfunction_type4.Create;
        f4.pluginid := pluginid;
        f4.functionid := plugins[pluginid].nextid;
        f4.callback := p_function2(init).callbackroutine;

        setlength(plugins[pluginid].registered_functions4,
          length(plugins[pluginid].registered_functions4) + 1);
        plugins[pluginid].registered_functions4[length(
          plugins[pluginid].registered_functions4) - 1] := f4;

        Result := plugins[pluginid].nextid;
      end;

      5: begin

        f5 := t_pluginfunction_type5.Create;
        f5.pluginid := pluginid;
        f5.functionid := plugins[pluginid].nextid;
        f5.Name := p_function5(init).Name;
        f5.callback := p_function5(init).callbackroutine;

        if not mainform.Plugins2.Visible then
          mainform.Plugins2.Visible := True;

        newmenuitem := tmenuitem.Create(mainform);
        newmenuitem.Caption := f5.Name;
        newmenuitem.Tag := ptruint(f5);
        newmenuitem.onclick := mainform.plugintype5click;

        try
          newmenuitem.ShortCut := TextToShortCut(p_function5(init).shortcut);
        except

        end;

        mainform.Plugins2.Add(newmenuitem);

        f5.menuitem := newmenuitem;

        setlength(plugins[pluginid].registered_functions5, length(
          plugins[pluginid].registered_functions5) + 1);
        plugins[pluginid].registered_functions5[length(
          plugins[pluginid].registered_functions5) - 1] := f5;

        Result := plugins[pluginid].nextid;

      end;

      6: begin

        f6 := t_pluginfunction_type6.Create;
        f6.pluginid := pluginid;
        f6.functionid := plugins[pluginid].nextid;
        f6.Name := p_function6(init).Name;
        f6.callback := p_function6(init).callbackroutine;
        f6.callback_on_context := p_function6(init).callbackroutine_on_context;

        newmenuitem := tmenuitem.Create(memory_browser);
        newmenuitem.Caption := f6.Name;
        newmenuitem.Tag := ptruint(f6);
        newmenuitem.onclick := memory_browser.plugintype6click;

        memory_browser.debuggerpopup.Items.Add(newmenuitem);
        try
          newmenuitem.ShortCut := TextToShortCut(p_function6(init).shortcut);
        except

        end;

        f6.menuitem := newmenuitem;

        setlength(plugins[pluginid].registered_functions6, length(
          plugins[pluginid].registered_functions6) + 1);
        plugins[pluginid].registered_functions6[length(
          plugins[pluginid].registered_functions6) - 1] := f6;

        Result := plugins[pluginid].nextid;

      end;

      7: begin

        f7 := t_pluginfunction_type7.Create;
        f7.pluginid := pluginid;
        f7.functionid := plugins[pluginid].nextid;
        f7.callback := p_function7(init).callbackroutine;

        setlength(plugins[pluginid].registered_functions7, length(
          plugins[pluginid].registered_functions7) + 1);
        plugins[pluginid].registered_functions7[length(
          plugins[pluginid].registered_functions7) - 1] := f7;

        Result := plugins[pluginid].nextid;
      end;

      8: begin

        f8 := t_pluginfunction_type8.Create;
        f8.pluginid := pluginid;
        f8.functionid := plugins[pluginid].nextid;
        f8.callback := p_function8(init).callbackroutine;

        setlength(plugins[pluginid].registered_functions8, length(
          plugins[pluginid].registered_functions8) + 1);
        plugins[pluginid].registered_functions8[length(
          plugins[pluginid].registered_functions8) - 1] := f8;

        Result := plugins[pluginid].nextid;
      end;

    end;

    Inc(plugins[pluginid].nextid);
  finally
    plugin_cs.leave;
  end;
end;

function t_plugin_handler.unregisterfunction(pluginid, functionid: integer): boolean;
var
  i, j: integer;
  f: ^t_pluginfunction_type0;
begin

  Result := False;
  plugin_cs.enter;
  try
    if pluginid >= length(plugins) then exit;

    for i := 0 to length(plugins[pluginid].registered_functions0) - 1 do
      if plugins[pluginid].registered_functions0[i].functionid = functionid then
      begin
        if plugins[pluginid].registered_functions0[i].menuitem.Parent <> nil then
        begin
          if plugins[pluginid].registered_functions0[i].menuitem.Parent.Count = 1 then
            plugins[pluginid].registered_functions0[i].menuitem.Parent.Visible := False;
        end;
        plugins[pluginid].registered_functions0[i].menuitem.Free;
        plugins[pluginid].registered_functions0[i].Free;

        for j := i to length(plugins[pluginid].registered_functions0) - 2 do
          plugins[pluginid].registered_functions0[j] := plugins[pluginid].registered_functions0[j + 1];

        setlength(plugins[pluginid].registered_functions0, length(
          plugins[pluginid].registered_functions0) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions1) - 1 do
      if plugins[pluginid].registered_functions1[i].functionid = functionid then
      begin
        if plugins[pluginid].registered_functions1[i].menuitem.Parent <> nil then
        begin
          if plugins[pluginid].registered_functions1[i].menuitem.Parent.Count = 1 then
            plugins[pluginid].registered_functions1[i].menuitem.Parent.Visible := False;
        end;
        plugins[pluginid].registered_functions1[i].menuitem.Free;
        plugins[pluginid].registered_functions1[i].Free;

        for j := i to length(plugins[pluginid].registered_functions1) - 2 do
          plugins[pluginid].registered_functions1[j] := plugins[pluginid].registered_functions1[j + 1];

        setlength(plugins[pluginid].registered_functions1, length(
          plugins[pluginid].registered_functions1) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions2) - 1 do
      if plugins[pluginid].registered_functions2[i].functionid = functionid then
      begin
        plugins[pluginid].registered_functions2[i].Free;

        for j := i to length(plugins[pluginid].registered_functions2) - 2 do
          plugins[pluginid].registered_functions2[j] := plugins[pluginid].registered_functions2[j + 1];

        setlength(plugins[pluginid].registered_functions2, length(
          plugins[pluginid].registered_functions2) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions3) - 1 do
      if plugins[pluginid].registered_functions3[i].functionid = functionid then
      begin
        plugins[pluginid].registered_functions3[i].Free;

        for j := i to length(plugins[pluginid].registered_functions3) - 2 do
          plugins[pluginid].registered_functions3[j] := plugins[pluginid].registered_functions3[j + 1];

        setlength(plugins[pluginid].registered_functions3, length(
          plugins[pluginid].registered_functions3) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions4) - 1 do
      if plugins[pluginid].registered_functions4[i].functionid = functionid then
      begin
        plugins[pluginid].registered_functions4[i].Free;

        for j := i to length(plugins[pluginid].registered_functions4) - 2 do
          plugins[pluginid].registered_functions4[j] := plugins[pluginid].registered_functions4[j + 1];

        setlength(plugins[pluginid].registered_functions4, length(
          plugins[pluginid].registered_functions4) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions5) - 1 do
      if plugins[pluginid].registered_functions5[i].functionid = functionid then
      begin
        if plugins[pluginid].registered_functions5[i].menuitem.Parent <> nil then
        begin
          if plugins[pluginid].registered_functions5[i].menuitem.Parent.Count = 1 then
            plugins[pluginid].registered_functions5[i].menuitem.Parent.Visible := False;
        end;
        plugins[pluginid].registered_functions5[i].menuitem.Free;
        plugins[pluginid].registered_functions5[i].Free;

        for j := i to length(plugins[pluginid].registered_functions5) - 2 do
          plugins[pluginid].registered_functions5[j] := plugins[pluginid].registered_functions5[j + 1];

        setlength(plugins[pluginid].registered_functions5, length(
          plugins[pluginid].registered_functions5) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions6) - 1 do
      if plugins[pluginid].registered_functions6[i].functionid = functionid then
      begin
        if plugins[pluginid].registered_functions6[i].menuitem.Parent <> nil then
        begin
          if plugins[pluginid].registered_functions6[i].menuitem.Parent.Count = 1 then
            plugins[pluginid].registered_functions6[i].menuitem.Parent.Visible := False;
        end;
        plugins[pluginid].registered_functions6[i].menuitem.Free;
        plugins[pluginid].registered_functions6[i].Free;

        for j := i to length(plugins[pluginid].registered_functions6) - 2 do
          plugins[pluginid].registered_functions6[j] := plugins[pluginid].registered_functions6[j + 1];

        setlength(plugins[pluginid].registered_functions6, length(
          plugins[pluginid].registered_functions6) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions7) - 1 do
      if plugins[pluginid].registered_functions7[i].functionid = functionid then
      begin
        plugins[pluginid].registered_functions7[i].Free;

        for j := i to length(plugins[pluginid].registered_functions7) - 2 do
          plugins[pluginid].registered_functions7[j] := plugins[pluginid].registered_functions7[j + 1];

        setlength(plugins[pluginid].registered_functions7, length(
          plugins[pluginid].registered_functions7) - 1);

        Result := True;
        exit;
      end;

    for i := 0 to length(plugins[pluginid].registered_functions8) - 1 do
      if plugins[pluginid].registered_functions8[i].functionid = functionid then
      begin
        plugins[pluginid].registered_functions8[i].Free;

        for j := i to length(plugins[pluginid].registered_functions8) - 2 do
          plugins[pluginid].registered_functions8[j] := plugins[pluginid].registered_functions8[j + 1];

        setlength(plugins[pluginid].registered_functions8, length(
          plugins[pluginid].registered_functions8) - 1);

        Result := True;
        exit;
      end;

  finally
    plugin_cs.leave;
  end;
end;

procedure t_plugin_handler.enable_plugin(pluginid: integer);
var
  e: t_exported_functions;
  enet: t_exported_functions_dot_net_v1 absolute e;
  x: boolean;
begin
  e := exported_functions;

  case plugins[pluginid].plugin_version of
    1: e.sizeof_exported_functions := sizeof(t_exported_functions1);
    2: e.sizeof_exported_functions := sizeof(t_exported_functions2);
    3: e.sizeof_exported_functions := sizeof(t_exported_functions3);
    4: e.sizeof_exported_functions := sizeof(t_exported_functions4);
    5: e.sizeof_exported_functions := sizeof(t_exported_functions5);
    else
    begin
      if plugins[pluginid].dot_net then
      begin
        enet := exportedfunctionsdotnet;
        enet.sizeof_exported_functions := sizeof(t_exported_functions_dot_net_v1);
      end
      else
        e.sizeof_exported_functions := sizeof(t_exported_functions);
    end;
  end;

  plugin_cs.Enter;
  try
    if pluginid >= length(plugins) then exit;

    if not plugins[pluginid].Enabled then
    begin
      OutputDebugString('Calling EnablePlugin');

      x := plugins[pluginid].enable_plugin(e, pluginid);

      if not x then raise Exception.Create(Format(rs_error_enabling, [plugins[pluginid].dllname]));
      plugins[pluginid].Enabled := True;
    end;
  finally
    plugin_cs.Leave;
  end;
end;

procedure t_plugin_handler.unload_plugin(pluginid: integer);
begin
  plugin_cs.Enter;
  try
    DisablePlugin(pluginid);

    FreeLibrary(plugins[pluginid].hmodule);
    plugins[pluginid].dllname := '';
    plugins[pluginid].filepath := '';
    plugins[pluginid].Name := '';
  finally
    plugin_cs.Leave;
  end;
end;

procedure t_plugin_handler.DisablePlugin(pluginid: integer);
var
  i: integer;
begin
  plugin_cs.Enter;
  try
    if plugins[pluginid].Enabled then
    begin
      if not plugins[pluginid].DisablePlugin() then
        raise Exception.Create(Format(rs_error_disabling, [plugins[pluginid].dllname]));
      plugins[pluginid].Enabled := False;

      while length(plugins[pluginid].registered_functions0) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions0[0].functionid);

      while length(plugins[pluginid].registered_functions1) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions1[0].functionid);

      while length(plugins[pluginid].registered_functions2) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions2[0].functionid);

      while length(plugins[pluginid].registered_functions3) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions3[0].functionid);

      while length(plugins[pluginid].registered_functions4) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions4[0].functionid);

      while length(plugins[pluginid].registered_functions5) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions5[0].functionid);

      while length(plugins[pluginid].registered_functions6) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions6[0].functionid);

      while length(plugins[pluginid].registered_functions7) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions7[0].functionid);

      while length(plugins[pluginid].registered_functions8) > 0 do
        unregisterfunction(pluginid, plugins[pluginid].registered_functions8[0].functionid);

    end;
  finally
    plugin_cs.Leave;
  end;
end;

function t_plugin_handler.dot_net_plugin_get_plugin_name(dllname: string): string;
var
  PInit: t_plugin_dot_net_init_result;
begin
  dot_net_execute_class_method(dllname, 'CESDK', 'CESDK', 'CEPluginInitialize',
    IntToStr(ptruint(@PInit)));
  Result := PInit.Name;
end;

function t_plugin_handler.get_plugin_name(dllname: string): string;
var
  hmodule: thandle;
  GetVersion: t_get_version;
  plugin_version: t_plugin_version;
  path: widestring;
  isdotnet: boolean;
begin

  Result := '';
  if uppercase(extractfileext(dllname)) <> '.DLL' then
    raise Exception.Create(Format(rs_error_loading_only_dll_files_are_allowed, [dllname]));

  {$ifdef windows}
  if peinfo_isdotnetfile(dllname, isdotnet) then
    if isdotnet then
      exit(dot_net_plugin_get_plugin_name(dllname));
  {$endif}

  hmodule := loadlibrary(PChar(dllname));
  {$ifdef windows}
  if (hmodule=0) and assigned(add_dll_directory) then
  begin
    path:=extractfiledir(dllname);
    add_dll_directory(pwidechar(@path[1]));
    hmodule:=loadlibrary(pchar(dllname));
  end;
  {$endif}

  if hmodule = 0 then
    raise Exception.Create(rs_plug_the_plugin_dll_could_not_be_loaded + IntToStr(getlasterror));

  GetVersion := getprocaddress(hmodule, 'CEPlugin_GetVersion');
  if not assigned(GetVersion) then
    getVersion := getprocaddress(hmodule, 'GetVersion');

  if not assigned(GetVersion) then
    raise Exception.Create(Format(rs_error_loading_the_dll_is_missing_the_ce_plugin_get_version_f,
      [dllname]));

  if (getprocaddress(hmodule, 'CEPlugin_InitializePlugin') = nil) and
    (getprocaddress(hmodule, 'InitializePlugin') = nil) then
    raise Exception.Create(Format(rs_is_missing_the_ce_plugin_initialize_plugin_export, [dllname]));
  if (getprocaddress(hmodule, 'CEPlugin_DisablePlugin') = nil) and
    (getprocaddress(hmodule, 'DisablePlugin') = nil) then
    raise Exception.Create(Format(rs_is_missing_the_ce_plugin_disable_plugin_export, [dllname]));

  if GetVersion(plugin_version, sizeof(t_plugin_version)) then
    Result := plugin_version.pluginname;

  freelibrary(hmodule);
end;

function t_plugin_handler.get_plugin_id(dllname: string): integer;
var
  dname: string;
  i: integer;
begin
  Result := -1;

  dname := uppercase(extractfilename(dllname));
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
    begin
      if uppercase(plugins[i].dllname) = dname then
      begin
        Result := i;
        exit;
      end;
    end;
  finally
    plugin_cs.Leave;
  end;

end;

function t_plugin_handler.dot_net_load_plugin(dllname: string): integer;
var
  initresult: t_plugin_dot_net_init_result;
begin
  dot_net_execute_class_method(dllname, 'CESDK', 'CESDK', 'CEPluginInitialize',
    IntToStr(ptruint(@initresult)));
  if initresult.version > current_plugin_version then
    raise Exception.Create(Format(rs_error_loading_this_dll_requires_a_newer_version_of_ce_to_func,
      [dllname]));

  plugin_cs.enter;
  try
    try
      setlength(plugins, length(plugins) + 1);
      plugins[length(plugins) - 1].dot_net := True;
      plugins[length(plugins) - 1].plugin_version := initresult.version;
      plugins[length(plugins) - 1].dllname := extractfilename(dllname);
      plugins[length(plugins) - 1].filepath := get_relative_file_path(dllname);
      plugins[length(plugins) - 1].hmodule := 0;
      plugins[length(plugins) - 1].Name := initresult.Name;

      plugins[length(plugins) - 1].GetVersion := initresult.GetVersion;
      plugins[length(plugins) - 1].enable_plugin := initresult.enable_plugin;
      plugins[length(plugins) - 1].DisablePlugin := initresult.DisablePlugin;
      plugins[length(plugins) - 1].nextid := 1;

      Result := length(plugins) - 1;
    except
      on e: Exception do
      begin
        setlength(plugins, length(plugins) - 1);
        raise Exception.Create(e.message);
      end;
    end;
  finally
    plugin_cs.leave;
  end;
end;

function t_plugin_handler.load_plugin(dllname: string): integer;
var
  hmodule: thandle;
  GetVersion: t_get_version;
  plugin_version: t_plugin_version;
  s: string;
  i: integer;
  path: widestring;
  isdotnet: boolean;
begin
  Result := -1;
  if uppercase(extractfileext(dllname)) <> '.DLL' then
    raise Exception.Create(Format(rs_error_loading_only_dll_files_are_allowed, [dllname]));

  s := uppercase(extractfilename(dllname));
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
    begin

      if s = uppercase(plugins[length(plugins) - 1].dllname) then
      begin
        Result := i;
        exit;
      end;
    end;
  finally
    plugin_cs.Leave;
  end;

  {$ifdef windows}
  if peinfo_isdotnetfile(dllname, isdotnet) then
    if isdotnet then
      exit(dot_net_load_plugin(dllname));

  {$endif}

  hmodule := loadlibrary(PChar(dllname));
  {$ifdef windows}
  if (hmodule=0) and assigned(add_dll_directory) then
  begin
    path:=ExtractFiledir(dllname);
    add_dll_directory(pwidechar(@path[1]));
    hmodule:=loadlibrary(pchar(dllname));
  end;
  {$endif}

  if hmodule = 0 then
    exit;

  GetVersion := getprocaddress(hmodule, 'CEPlugin_GetVersion');
  if not assigned(GetVersion) then
    GetVersion := getprocaddress(hmodule, 'GetVersion');

  if not assigned(GetVersion) then
    raise Exception.Create(Format(rs_error_loading_the_dll_is_missing_the_ce_plugin_get_version_e,
      [dllname]));
  if GetVersion(plugin_version, sizeof(t_plugin_version)) then
  begin
    if plugin_version.version > current_plugin_version then
      raise Exception.Create(Format(
        rs_error_loading_this_dll_requires_a_newer_version_of_ce_to_func, [dllname]));

    plugin_cs.enter;
    try
      try
        setlength(plugins, length(plugins) + 1);
        plugins[length(plugins) - 1].dot_net := False;
        plugins[length(plugins) - 1].plugin_version := plugin_version.version;
        plugins[length(plugins) - 1].dllname := extractfilename(dllname);
        plugins[length(plugins) - 1].filepath := get_relative_file_path(dllname);
        plugins[length(plugins) - 1].hmodule := hmodule;
        plugins[length(plugins) - 1].Name := plugin_version.pluginname;

        plugins[length(plugins) - 1].GetVersion := getprocaddress(hmodule, 'CEPlugin_GetVersion');
        if not assigned(plugins[length(plugins) - 1].GetVersion) then
          plugins[length(plugins) - 1].GetVersion := GetProcAddress(hmodule, 'GetVersion');

        plugins[length(plugins) - 1].enable_plugin :=
          getprocaddress(hmodule, 'CEPlugin_InitializePlugin');
        if not assigned(plugins[length(plugins) - 1].enable_plugin) then
          plugins[length(plugins) - 1].enable_plugin := GetProcAddress(hmodule, 'InitializePlugin');

        plugins[length(plugins) - 1].DisablePlugin := getprocaddress(hmodule, 'CEPlugin_DisablePlugin');
        if not assigned(plugins[length(plugins) - 1].DisablePlugin) then
          plugins[length(plugins) - 1].DisablePlugin := GetProcAddress(hmodule, 'DisablePlugin');

        plugins[length(plugins) - 1].nextid := 1;

        if not assigned(plugins[length(plugins) - 1].enable_plugin) then
          raise Exception.Create(Format(rs_is_missing_the_ce_plugin_initialize_plugin_export, [dllname]));
        if not assigned(plugins[length(plugins) - 1].DisablePlugin) then
          raise Exception.Create(Format(rs_is_missing_the_ce_plugin_disable_plugin_export, [dllname]));
        Result := length(plugins) - 1;
      except
        on e: Exception do
        begin
          setlength(plugins, length(plugins) - 1);
          raise Exception.Create(e.message);
        end;
      end;
    finally
      plugin_cs.leave;
    end;

  end else
    raise Exception.Create(Format(rs_error_loading_the_get_version_function_returned_false,
      [dllname]));
end;

procedure t_plugin_handler.fill_check_list_box(clb: TCheckListbox);
var
  i, j: integer;
  x: Tpathspecifier;
begin
  if self = nil then exit;
  j := clb.Count;

  for i := 0 to clb.Count - 1 do
    Tpathspecifier(clb.Items.Objects[i]).Free;

  clb.Clear;
  plugin_cs.Enter;
  for i := 0 to length(plugins) - 1 do
  begin
    x := TPathSpecifier.Create;
    x.path := plugins[i].filepath;
    j := clb.Items.AddObject(plugins[i].dllname + ':' + plugins[i].Name, x);
    clb.Checked[j] := plugins[i].Enabled;
  end;
  plugin_cs.Leave;
end;

procedure t_plugin_handler.handle_auto_assembler_plugin(line: ppchar; phase: integer; id: integer);
var
  i, j: integer;
begin
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
      for j := 0 to length(plugins[i].registered_functions8) - 1 do
      begin
        if plugins[i].plugin_version <= 5 then
          t_plugin_function8_version5(plugins[i].registered_functions8[j].callback)(line, phase)
        else
          plugins[i].registered_functions8[j].callback(line, phase, id);

      end;
  finally
    plugin_cs.Leave;
  end;
end;

procedure t_plugin_handler.handledisassembler_context_popup(address: ptruint);
var
  i, j: integer;
  addressofmenuitemstring: pchar;
  s: string;
  Show: bool;
begin
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
      for j := 0 to length(plugins[i].registered_functions6) - 1 do
      begin
        s := plugins[i].registered_functions6[j].menuitem.Caption;
        addressofmenuitemstring := @s[1];
        Show := True;
        if assigned(plugins[i].registered_functions6[j].callback_on_context) then
        begin
          if plugins[i].plugin_version <= 5 then
            tpluginfuntion6_on_context_version5(
              plugins[i].registered_functions6[j].callback_on_context)(address, @addressofmenuitemstring)
          else
            plugins[i].registered_functions6[j].callback_on_context(address,
              @addressofmenuitemstring, @Show);
        end;

        plugins[i].registered_functions6[j].menuitem.Caption := addressofmenuitemstring;
        plugins[i].registered_functions6[j].menuitem.Visible := Show;
      end;
  finally
    plugin_cs.Leave;
  end;
end;

procedure t_plugin_handler.handledisassemblerplugins(address: ptruint;
  address_string_pointer: pointer; bytestringpointer: pointer; opcodestringpointer: pointer;
  specialstringpointer: pointer; textcolor: PColor);
var
  i, j: integer;
begin
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
      for j := 0 to length(plugins[i].registered_functions7) - 1 do
        if assigned(plugins[i].registered_functions7[j].callback) then
          plugins[i].registered_functions7[j].callback(address, address_string_pointer,
            bytestringpointer, opcodestringpointer, specialstringpointer, textcolor);
  finally
    plugin_cs.Leave;
  end;
end;

function t_plugin_handler.handledebuggerplugins(devent: PDebugEvent): integer;
var
  i, j: integer;
begin
  Result := 0;
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
      for j := 0 to length(plugins[i].registered_functions2) - 1 do
        if assigned(plugins[i].registered_functions2[j].callback) then
          if plugins[i].registered_functions2[j].callback(devent) = 1 then Result := 1;
  finally
    plugin_cs.Leave;
  end;
end;

function t_plugin_handler.handlenewprocessplugins(processid: dword; peprocess: ptruint;
  created: boolean): boolean;
var
  i, j: integer;
begin
  Result := True;
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
      for j := 0 to length(plugins[i].registered_functions3) - 1 do
      begin
        if plugins[i].plugin_version = 1 then
          t_plugin_function3_version1(plugins[i].registered_functions3[j].callback)(
            processid, peprocess)
        else
          plugins[i].registered_functions3[j].callback(processid, peprocess, created);
      end;
  finally
    plugin_cs.Leave;
  end;
end;

function t_plugin_handler.handlechangedpointers(section: integer): boolean;
var
  i, j: integer;
begin
  if self = nil then exit(False);

  if assigned(on_api_pointer_change) then
    on_api_pointer_change(nil);

  Result := True;
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
      for j := 0 to length(plugins[i].registered_functions4) - 1 do
        plugins[i].registered_functions4[j].callback(section);
  finally
    plugin_cs.Leave;
  end;
end;

destructor t_plugin_handler.Destroy;
var
  i, j: integer;
begin
  plugin_cs.Enter;
  try
    for i := 0 to length(plugins) - 1 do
    begin
      try
        unload_plugin(i);
      except
      end;
    end;
  finally
    plugin_cs.Leave;
  end;

  inherited Destroy;
end;

constructor t_plugin_handler.Create;
var
  test: pchar;
begin
  plugin_cs := TCriticalSection.Create;
  exported_functions.sizeof_exported_functions := sizeof(t_exported_functions);
  exported_functions.ShowMessage := @ce_showmessage;
  exported_functions.registerfunction := @ce_registerfunction;
  exported_functions.unregisterfunction := @ce_unregisterfunction;
  exported_functions.opened_process_id := @processhandler.processid;
  exported_functions.opened_process_handle := @processhandler.processhandle;

  exported_functions.get_main_window_handle := @ce_get_main_window_handle;
  exported_functions.auto_assemble := @ce_auto_assemble;
  exported_functions.assembler := @ce_assembler;
  exported_functions.disassembler := @ce_disassembler;
  exported_functions.change_registers_at_address := @ce_change_registers_at_address;
  exported_functions.inject_dll := @ce_inject_dll;
  exported_functions.freeze_mem := @ce_freezemem;
  exported_functions.unfreezemem := @ce_unfreezemem;
  exported_functions.fixmem := nil;
  exported_functions.processlist := @ce_processlist;
  exported_functions.reloadsettings := @ce_reloadsettings;
  exported_functions.get_address_from_pointer := @ce_getaddressfrompointer;

  {$ifdef windows}
  exported_functions.ReadProcessMemory:=@@read_process_memory_actual;
  exported_functions.WriteProcessMemory:=@@write_process_memory_actual;
  exported_functions.GetThreadContext:=@@GetThreadContext;
  exported_functions.SetThreadContext:=@@SetThreadContext;
  exported_functions.SuspendThread:=@@SuspendThread;
  exported_functions.ResumeThread:=@@ResumeThread;
  exported_functions.OpenProcess:=@@OpenProcess;
  exported_functions.WaitForDebugEvent:=@@WaitForDebugEvent;
  exported_functions.ContinueDebugEvent:=@@ContinueDebugEvent;
  exported_functions.DebugActiveProcess:=@@DebugActiveProcess;
  exported_functions.stop_debugging:=nil;
  exported_functions.stop_register_change:=nil;
  exported_functions.VirtualProtect:=@@VirtualProtect;
  exported_functions.VirtualProtectEx:=@@VirtualProtectEx;
  exported_functions.VirtualQueryEx:=@@virtual_query_ex_actual;
  exported_functions.VirtualAllocEx:=@@VirtualAllocEx;
  exported_functions.CreateRemoteThread:=@@CreateRemoteThread;
  exported_functions.OpenThread:=@@OpenThread;
  exported_functions.GetPEProcess:=@GetPEProcess;
  exported_functions.GetPEThread:=@GetPEThread;
  exported_functions.GetThreadsProcessOffset:=@GetThreadsProcessOffset;
  exported_functions.GetThreadListEntryOffset:=@GetThreadListEntryOffset;
  exported_functions.get_processname_offset:=nil;
  exported_functions.GetDebugportOffset:=@GetDebugportOffset;
  exported_functions.GetPhysicalAddress:=@GetPhysicalAddress;
  exported_functions.protect_me:=nil;
  exported_functions.GetCR4:=@GetCR4;
  exported_functions.GetCR3:=@GetCR3;
  exported_functions.set_cr3:=nil;
  exported_functions.GetSDT:=@GetSDT;
  exported_functions.GetSDTShadow:=@GetSDTShadow;
  exported_functions.set_alternate_debug_method:=nil;
  exported_functions.get_alternate_debug_method:=nil;
  exported_functions.DebugProcess:=nil;
  exported_functions.change_reg_on_bp:=nil;
  exported_functions.retrieve_debug_data:=nil;
  exported_functions.StartProcessWatch:=@StartProcessWatch;
  exported_functions.WaitForProcessListData:=@WaitForProcessListData;
  exported_functions.GetProcessNameFromID:=@GetProcessNameFromID;
  exported_functions.GetProcessNameFromPEProcess:=@GetProcessNameFromPEProcess;
  exported_functions.kernel_open_process:=@dbk32functions.OP;
  exported_functions.kernel_read_process_memory:=@dbk32functions.RPM;
  exported_functions.kernel_write_process_memory:=@dbk32functions.WPM;
  exported_functions.kernel_virtual_alloc_ex:=@VQE;
  exported_functions.IsValidHandle:=@IsValidHandle;
  exported_functions.GetIDTCurrentThread:=@GetIDTCurrentThread;
  exported_functions.GetIDTs:=@GetIDTs;
  exported_functions.MakeWritable:=@MakeWritable;
  exported_functions.GetLoadedState:=@GetLoadedState;
  exported_functions.DBKSuspendThread:=@DBKSuspendThread;
  exported_functions.DBKResumeThread:=@DBKResumeThread;
  exported_functions.DBKSuspendProcess:=@DBKSuspendProcess;
  exported_functions.DBKResumeProcess:=@DBKResumeProcess;
  exported_functions.KernelAlloc:=@KernelAlloc;
  exported_functions.GetKProcAddress:=@GetKProcAddress;

  exported_functions.CreateToolhelp32Snapshot:=@@CreateToolhelp32Snapshot;
  exported_functions.Process32First:=@@Process32First;
  exported_functions.Process32Next:=@@Process32Next;
  exported_functions.Thread32First:=@@Thread32First;
  exported_functions.Thread32Next:=@@Thread32Next;
  exported_functions.Module32First:=@@Module32First;
  exported_functions.Module32Next:=@@Module32Next;
  exported_functions.Heap32ListFirst:=@@Heap32ListFirst;
  exported_functions.Heap32ListNext:=@@Heap32ListNext;
  {$endif}

  exported_functions.mainform := @mainform;
  exported_functions.memory_browser := @memory_browser;

  exported_functions.sym_name_to_address := @ce_sym_name_to_address;
  exported_functions.sym_address_to_name := @ce_sym_address_to_name;
  exported_functions.sym_generate_api_hook_script := @ce_generate_api_hook_script;

  {$ifdef windows}
  exported_functions.LoadDBK32:=@LoadDBK32;
  exported_functions.loaddeengvmifneeded:=@loaddeengvmifneeded;
  {$endif}
  exported_functions.previous_opcode := @ce_previous_opcode;
  exported_functions.next_opcode := @ce_next_opcode;
  exported_functions.disassemble_ex := @ce_disassemble;
  exported_functions.loadModule := @ce_load_module;

  exported_functions.aa_add_extra_command := @aa_add_extra_command;
  exported_functions.aa_remove_extra_command := @aa_remove_extra_command;

  exported_functions.create_table_entry := @ce_create_table_entry;
  exported_functions.get_table_entry := @ce_get_table_entry;
  exported_functions.memrec_set_description := @ce_memrec_set_description;
  exported_functions.memrec_get_description := @ce_memrec_get_description;
  exported_functions.memrec_get_address := @ce_memrec_get_address;
  exported_functions.memrec_set_address := @ce_memrec_set_address;
  exported_functions.memrec_get_type := @ce_memrec_get_type;
  exported_functions.memrec_set_type := @ce_memrec_set_type;
  exported_functions.memrec_get_value := @ce_memrec_get_value;
  exported_functions.memrec_set_value := @ce_memrec_set_value;
  exported_functions.memrec_get_script := @ce_memrec_get_script;
  exported_functions.memrec_set_script := @ce_memrec_set_script;
  exported_functions.memrec_isfrozen := @ce_memrec_is_frozen;
  exported_functions.memrec_freeze := @ce_memrec_freeze;
  exported_functions.memrec_unfreeze := @ce_memrec_unfreeze;
  exported_functions.memrec_set_color := @ce_memrec_set_color;
  exported_functions.memrec_appendtoentry := @ce_memrec_append_to_entry;
  exported_functions.memrec_delete := @ce_memrec_delete;

  exported_functions.get_process_id_from_process_name := @ce_get_process_id_from_process_name;
  exported_functions.open_process_ex := @ce_open_process;
  exported_functions.debug_process_ex := @ce_debug_process;
  exported_functions.pause := @ce_pause;
  exported_functions.unpause := @ce_unpause;

  exported_functions.debug_set_breakpoint := @ce_debug_set_breakpoint;
  exported_functions.debug_remove_breakpoint := @ce_debug_remove_breakpoint;
  exported_functions.debug_continue_from_breakpoint := @ce_debug_continue_from_breakpoint;

  exported_functions.close_ce := @ce_close_ce;
  exported_functions.hide_all_ce_windows := @ce_hide_all_ce_windows;
  exported_functions.unhide_main_c_ewindow := @ce_unhide_main_c_ewindow;
  exported_functions.createForm := @ce_create_form;
  exported_functions.form_center_screen := @ce_form_center_screen;
  exported_functions.form_hide := @ce_form_hide;
  exported_functions.form_show := @ce_form_show;
  exported_functions.form_on_close := @ce_form_on_close;

  exported_functions.createPanel := @ce_create_panel;
  exported_functions.create_group_box := @ce_create_group_box;
  exported_functions.createButton := @ce_create_button;
  exported_functions.createImage := @ce_create_image;
  exported_functions.image_load_image_from_file := @ce_image_load_image_from_file;
  exported_functions.image_transparent := @ce_image_transparent;
  exported_functions.image_stretch := @ce_image_stretch;

  exported_functions.createLabel := @ce_create_label;
  exported_functions.create_edit := @ce_create_edit;
  exported_functions.create_memo := @ce_create_memo;
  exported_functions.createTimer := @ce_create_timer;
  exported_functions.timer_set_interval := @ce_timer_set_interval;
  exported_functions.timer_on_timer := @ce_timer_on_timer;
  exported_functions.control_set_caption := @ce_control_set_caption;
  exported_functions.control_get_caption := @ce_control_get_caption;
  exported_functions.control_set_position := @ce_control_set_position;
  exported_functions.control_get_x := @ce_control_get_x;
  exported_functions.control_get_y := @ce_control_get_y;
  exported_functions.control_set_size := @ce_control_set_size;
  exported_functions.control_get_width := @ce_control_get_width;
  exported_functions.control_get_height := @ce_control_get_height;
  exported_functions.control_set_align := @ce_control_set_align;
  exported_functions.control_on_click := @ce_control_on_click;

  exported_functions.object_destroy := @ce_object_destroy;
  exported_functions.messageDialog := @ce_message_dialog;
  exported_functions.speedhack_set_speed := @ce_speedhack_set_speed;

  {$ifdef windows}
  exported_functions.ExecuteKernelCode:=@ExecuteKernelCode;
  exported_functions.UserdefinedInterruptHook:=@UserdefinedInterruptHook;
  {$endif}
  exported_functions.get_lua_state := @plugin_GetLuaState;
  exported_functions.main_thread_call := @plugin_sync;

  exportedfunctionsdotnet.sizeof_exported_functions := sizeof(exportedfunctionsdotnet);
  exportedfunctionsdotnet.get_lua_state := @plugin_GetLuaState;
  exportedfunctionsdotnet.LuaRegister := @lua_register;
  exportedfunctionsdotnet.lua_push_class_instance := @luaclass_push_class;
  exportedfunctionsdotnet.ProcessMessages := @plugin_processMessages;
  exportedfunctionsdotnet.CheckSynchronize := @plugin_CheckSynchronize;
end;

end.
