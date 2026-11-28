unit cepluginsdk;

{$MODE Delphi}

interface

uses windows, sysutils;

type
  TColor = dword;
  PColor = ^TColor;

{$ifndef fpc}

type ptruint = dword;
type pptruint = ^ptruint'
{$endif}

const plugin_version_sdk = 6;

type t_auto_assembler_phase = (aa_initialize = 0, aa_phase1 = 1, aa_phase2 = 2, aa_finalize = 3);
type t_plugin_type = (pt_address_list = 0, pt_memory_view = 1, pt_on_debug_event = 2, pt_processwatcher_event = 3, pt_function_pointerchange = 4, pt_main_menu = 5, pt_disassembler_context = 6, pt_disassembler_render_line = 7, pt_auto_assembler = 8);

type TDWordArray = array[0..0] of DWord;
     PDWordArray = ^TDWordArray;

type
  t_continue_option = (co_run = 0, co_stepinto = 1, co_stepover = 2, co_runtill = 3);

type
  t_breakpoint_method = (bpm_int3, bpm_debug_register);

type
  t_break_option = (bo_Break = 0, bo_ChangeRegister = 1, bo_find_code = 2, bo_find_what_code_accesses = 3, bo_BreakAndTrace = 4);
  t_break_point_action = t_break_option;

type
  t_breakpoint_trigger = (bpt_execute = 0, bpt_access = 1, bpt_write = 2);

type
  tregistermodification_bp32 = record
    address: uint_ptr;
    change_eax: BOOL;
    change_ebx: BOOL;
    change_ecx: BOOL;
    change_edx: BOOL;
    change_esi: BOOL;
    change_edi: BOOL;
    change_ebp: BOOL;
    change_esp: BOOL;
    change_eip: BOOL;
    change_cf: BOOL;
    change_pf: BOOL;
    change_af: BOOL;
    change_zf: BOOL;
    change_sf: BOOL;
    change_of: BOOL;
    new_eax: dword;
    new_ebx: dword;
    new_ecx: dword;
    new_edx: dword;
    new_esi: dword;
    new_edi: dword;
    new_ebp: dword;
    new_esp: dword;
    new_eip: dword;
    new_cf: BOOL;
    new_pf: BOOL;
    new_af: BOOL;
    new_zf: BOOL;
    new_sf: BOOL;
    new_of: BOOL;
  end;

type
  p_register_modification_bp32 = ^tregistermodification_bp32;

type
  tregistermodification_bp64 = record
    address: uint_ptr;
    change_eax: BOOL;
    change_ebx: BOOL;
    change_ecx: BOOL;
    change_edx: BOOL;
    change_esi: BOOL;
    change_edi: BOOL;
    change_ebp: BOOL;
    change_esp: BOOL;
    change_eip: BOOL;
    change_r8: BOOL;
    change_r9: BOOL;
    change_r10: BOOL;
    change_r11: BOOL;
    change_r12: BOOL;
    change_r13: BOOL;
    change_r14: BOOL;
    change_r15: BOOL;
    change_cf: BOOL;
    change_pf: BOOL;
    change_af: BOOL;
    change_zf: BOOL;
    change_sf: BOOL;
    change_of: BOOL;
    new_eax: ptrUint;
    new_ebx: ptrUint;
    new_ecx: ptrUint;
    new_edx: ptrUint;
    new_esi: ptrUint;
    new_edi: ptrUint;
    new_ebp: ptrUint;
    new_esp: ptrUint;
    new_eip: ptrUint;
    new_r8: ptrUint;
    new_r9: ptrUint;
    new_r10: ptrUint;
    new_r11: ptrUint;
    new_r12: ptrUint;
    new_r13: ptrUint;
    new_r14: ptrUint;
    new_r15: ptrUint;
    new_cf: BOOL;
    new_pf: BOOL;
    new_af: BOOL;
    new_zf: BOOL;
    new_sf: BOOL;
    new_of: BOOL;
  end;

type
  p_register_modification_bp64 = ^tregistermodification_bp64;

{$ifdef CPU64}
type
  t_register_modification_bp = tregistermodification_bp64;

type
  p_register_modification_bp = p_register_modification_bp64;
{$else}
type
  t_register_modification_bp = tregistermodification_bp32;

type
  p_register_modification_bp = p_register_modification_bp32;
{$endif}

 type t_selected_record = record
   interpretedaddress: pchar;
   address: ptruint;
   is_pointer: boolean;
   countoffsets: integer;
   offsets: PDWordArray;
   description: pchar;
   valuetype: byte;
   size: byte;
 end;
 type p_selected_record = ^t_selected_record;

 type t_plugin0_selected_record = record
   interpretedaddress: pchar;
   address: dword;
   is_pointer: BOOL;
   countoffsets: integer;
   offsets: PDWordArray;
   description: pchar;
   valuetype: byte;
   size: byte;
 end;
 type p_plugin0_selected_record = ^t_plugin0_selected_record;
 type t_pluginfunction0 = function(selected_record: p_plugin0_selected_record):bool; stdcall;
 type t_pluginfunction1 = function(disassembleraddress: pptruint; selected_disassembler_address: pptruint; hexviewaddress:pptruint ):bool; stdcall;
 type t_plugin_function2 = function(debugevent: PDebugEvent):integer; stdcall;
 type t_plugin_function3 = function(processid: dword; peprocess:ptruint; created: BOOL):integer; stdcall;
 type t_plugin_function4 = function(section: integer):boolean; stdcall;
 type t_pluginfunction5 = procedure; stdcall;
 type t_pluginfunction6_on_popup = function(selected_address: ptruint; addressofname: pointer; show: pbool):bool; stdcall;
 type t_pluginfunction6 = function(selected_address: pptruint):bool; stdcall;
 type t_plugin_function7 = procedure(address: ptruint; address_string_pointer: pointer; bytestringpointer: pointer; opcodestringpointer: pointer; specialstringpointer: pointer; textcolor: PColor); stdcall;
 type t_plugin_function8 = procedure(line: ppchar; phase: t_auto_assembler_phase; id:integer); stdcall;

type Tfunction0 = record
  name: pchar;
  callbackroutine: pointer;
end;
type Tfunction1 = record
  name: pchar;
  callbackroutine: t_pluginfunction1;
  shortcut: pchar;
end;
type t_function2 = record
  callbackroutine: pointer;
end;
type Tfunction6 = record
  name: pchar;
  callbackroutine: pointer;
  callbackroutine_on_context: pointer;
  shortcut: pchar;
end;
type t_function3 = t_function2;
type t_function4 = t_function2;
type t_function5 = record
  name: pchar;
  callbackroutine: t_pluginfunction5;
  shortcut: pchar;
end;
type t_function7 = t_function2;
type t_function8 = t_function2;

type p_function0 = ^TFunction0;
type p_function1 = ^TFunction1;
type p_function2 = ^t_function2;
type p_function3 = ^t_function3;
type p_function4 = ^t_function4;
type p_function5 = ^t_function5;
type p_function6 = ^TFunction6;
type p_function7 = ^t_function7;
type p_function8 = ^t_function8;

type Tce_showmessage = procedure (s: pchar); stdcall;
type Tce_registerfunction = function (pluginid: integer; functiontype:t_plugin_type; init: pointer):integer; stdcall;
type Tce_unregisterfunction = function (pluginid, functionid: integer): BOOL; stdcall;
type tce_auto_assembler = function (s: pchar):BOOL; stdcall;
type Tce_assembler = function(address:ptruint; instruction: pchar; output: PByteArray; maxlength: integer; actualsize: pinteger):BOOL; stdcall;
type Tce_disassembler = function(address: ptruint; output: pchar; maxsize: integer): BOOL; stdcall;

type tce_change_registers_at_address = function(address:ptruint; changereg: p_register_modification_bp):BOOL; stdcall;

type tce_inject_dll = function(dllname: pchar; function_to_call: pchar):BOOL; stdcall;

type Tce_freezemem = function (address: ptruint; size: integer):integer; stdcall;
type Tce_unfreezemem = function (id: integer):BOOL; stdcall;
type Tce_processlist = function(listbuffer: pchar; listsize: integer):BOOL; stdcall;
type Tce_reloadsettings = function:BOOL; stdcall;
type Tce_getaddressfrompointer = function(baseaddress: ptruint; offset_count: integer; offsets: PDwordArray):dword; stdcall;

type tce_generate_api_hook_script = function(address, addresstojumpto, addresstogetnewcalladdress, script: pchar; maxscriptsize: integer): BOOL; stdcall;
type tce_sym_address_to_name = function(address:ptruint; name: pchar; maxnamesize: integer):BOOL; stdcall;
type tce_sym_name_to_address = function(name: pchar; address: Pptruint):BOOL; stdcall;

type tce_get_main_window_handle = function:thandle; stdcall;

type t_read_process_memory = function (hProcess: THandle; const lpBaseAddress: Pointer; lpBuffer: Pointer;
  nSize: DWORD; var lpNumberOfBytesRead: DWORD): BOOL; stdcall;

type t_write_process_memory = function (hProcess: THandle; const lpBaseAddress: Pointer; lpBuffer: Pointer;
  nSize: DWORD; var lpNumberOfBytesWritten: DWORD): BOOL; stdcall;

type t_get_process_name_from_pe_process = function(peprocess:ptruint; buffer:pchar;buffersize:dword):integer; stdcall;
type t_open_process = function(dwDesiredAccess: DWORD; bInheritHandle: BOOL; dwProcessId: DWORD): THandle; stdcall;

type t_load_dbk32 = procedure; stdcall;
type t_load_deengv_mifneeded = function: BOOL; stdcall;
type t_previous_opcode = function(address:ptruint): dword; stdcall;
type t_next_opcode = function(address:ptruint): dword; stdcall;
type tload_module = function(modulepath: pchar; exportlist: pchar; maxsize: pinteger): BOOL; stdcall;
type t_disassemble_ex = function(address: pptruint; output: pchar; maxsize: integer): BOOL; stdcall;
type taa_add_extra_command = procedure(command:pchar);
type taa_remove_extra_command = procedure(command:pchar);

type tcreate_table_entry = function: pointer; stdcall;
type tget_table_entry = function(description: pchar): pointer; stdcall;
type tmemrec_set_description = function(memrec: pointer; description: pchar): BOOL; stdcall;
type tmemrec_get_description = function(memrec: pointer): pchar; stdcall;
type tmemrec_get_address = function(memrec: pointer; address: pptruint; offsets: PDwordArray; maxoffsets: integer; needed_offsets: pinteger): BOOL; stdcall;
type tmemrec_set_address = function(memrec: pointer; address: pchar; offsets: PDwordArray; offset_count: integer): BOOL; stdcall;
type tmemrec_get_type = function(memrec: pointer): integer; stdcall;
type tmemrec_set_type = function(memrec: pointer; vtype: integer): BOOL; stdcall;
type tmemrec_get_value = function(memrec: pointer; value: pchar; maxsize: integer): BOOL; stdcall;
type tmemrec_set_value = function(memrec: pointer; value: pchar): BOOL; stdcall;
type tmemrec_get_script = function(memrec: pointer): pchar; stdcall;
type tmemrec_set_script = function(memrec: pointer; script: pchar): BOOL; stdcall;
type tmemrec_is_frozen = function(memrec: pointer): BOOL; stdcall;
type Tmemrec_freeze = function(memrec: pointer; direction: integer): BOOL; stdcall;
type Tmemrec_unfreeze = function(memrec: pointer): BOOL; stdcall;
type tmemrec_set_color = function(memrec: pointer; color: TColor): BOOL; stdcall;
type Tmemrec_appendtoentry = function(memrec1: pointer; memrec2: pointer): BOOL; stdcall;
type Tmemrec_delete = function(memrec: pointer): BOOL; stdcall;
type tget_process_id_from_process_name = function(name: pchar): DWORD; stdcall;
type topen_processex = function(pid: dword): BOOL; stdcall;
type tdebug_processex = function(debuggerinterface: integer): BOOL; stdcall;
type Tpause = procedure; stdcall;
type Tunpause = procedure; stdcall;

type tdebug_set_breakpoint = function(address: ptruint; size: integer; trigger: t_breakpoint_trigger): BOOL; stdcall;
type tdebug_remove_breakpoint = function(address: ptruint): BOOL; stdcall;
type tdebug_continue_from_breakpoint = function(continue_option: t_continue_option): BOOL; stdcall;

type tclose_ce = procedure; stdcall;
type thide_all_ce_windows = procedure; stdcall;
type tunhide_main_c_ewindow = procedure; stdcall;
type tcreate_form = function(visible: boolean): pointer; stdcall;
type tform_center_screen = procedure(f: pointer); stdcall;
type Tform_hide = procedure(f: pointer); stdcall;
type Tform_show = procedure(f: pointer); stdcall;
type tform_on_close = procedure(frm: pointer; f: pointer); stdcall;

type tcreate_panel = function(owner: pointer): pointer; stdcall;
type tcreate_group_box = function(owner: pointer): pointer; stdcall;
type tcreate_button = function(owner: pointer): pointer; stdcall;
type tcreate_image = function(owner: pointer): pointer; stdcall;
type timage_load_image_from_file = function(image: pointer; filename: pchar): BOOL; stdcall;
type Timage_transparent = procedure(image: pointer; transparent: boolean); stdcall;
type Timage_stretch = procedure(image: pointer; stretch: boolean); stdcall;

type tcreate_label = function(owner: pointer): pointer; stdcall;
type tcreate_edit = function(owner: pointer): pointer; stdcall;
type tcreate_memo = function(owner: pointer): pointer; stdcall;
type tcreate_timer = function(owner: pointer): pointer; stdcall;
type ttimer_set_interval = procedure(timer: pointer; interval: integer); stdcall;
type ttimer_on_timer = procedure(t: pointer; f: pointer); stdcall;
type tcontrol_set_caption = procedure(control: pointer; caption: pchar); stdcall;
type tcontrol_get_caption = function(control: pointer; caption: pchar; maxsize: integer): BOOL; stdcall;
type tcontrol_set_position = procedure(control: pointer; x, y: integer); stdcall;
type tcontrol_get_x = function(control: pointer): integer; stdcall;
type tcontrol_get_y = function(control: pointer): integer; stdcall;
type tcontrol_set_size = procedure(control: pointer; width, height: integer); stdcall;
type tcontrol_get_width = function(control: pointer): integer; stdcall;
type tcontrol_get_height = function(control: pointer): integer; stdcall;
type tcontrol_set_align = procedure(control: pointer; align: integer); stdcall;
type tcontrol_on_click = procedure(c: pointer; f: pointer); stdcall;

type t_object_destroy = procedure(o: pointer); stdcall;
type tmessage_dialog = function(message: pchar; messagetype: integer; buttoncombination: integer): integer; stdcall;
type tspeedhack_set_speed = function(speed: single): BOOL; stdcall;

type t_userdefined_interrupt_hook = function(interruptnr: integer; newCS: word; newEIP: system.qword; addressofjumpback: system.qword):boolean; stdcall;
type t_execute_kernel_code = function(address: system.qword; parameters: system.qword): BOOL; stdcall;
type t_get_loaded_state = function: BOOLEAN; stdcall;
type t_get_lua_state = function: pointer; stdcall;

type t_plugin_func = function(parameters: pointer): pointer;
type t_main_thread_call = function(func: t_plugin_func; parameters: pointer): pointer; stdcall;

type t_plugin_version = record
  version : integer;
  pluginname: pchar;
end;

type t_exported_functions = record
  sizeof_t_exported_functions: integer;
  showmessage: Tce_showmessage;
  registerfunction: Tce_registerfunction;
  unregisterfunction: Tce_unregisterfunction;
  opened_process_id: ^dword;
  opened_process_handle: ^thandle;

  get_main_window_handle: pointer;
  auto_assemble: tce_auto_assembler;

  assembler: Tce_assembler;
  disassembler: Tce_disassembler;
  change_registers_at_address: tce_change_registers_at_address;
  inject_dll: tce_inject_dll;
  freeze_mem: Tce_freezemem;
  unfreezemem: Tce_unfreezemem;
  fixmem: pointer;
  processlist: Tce_processlist;
  reloadsettings: Tce_reloadsettings;
  get_address_from_pointer: Tce_getaddressfrompointer;

  ReadProcessMemory     :ppointer;
  WriteProcessMemory    :ppointer;
  GetThreadContext      :ppointer;
  SetThreadContext      :ppointer;
  SuspendThread         :ppointer;
  ResumeThread          :ppointer;
  OpenProcess           :ppointer;
  WaitForDebugEvent     :ppointer;
  ContinueDebugEvent    :ppointer;
  DebugActiveProcess    :ppointer;
  stop_debugging         :ppointer;
  stop_register_change    :ppointer;
  VirtualProtect        :ppointer;
  VirtualProtectEx      :ppointer;
  VirtualQueryEx        :ppointer;
  VirtualAllocEx        :ppointer;
  CreateRemoteThread    :ppointer;
  OpenThread            :ppointer;
  GetPEProcess          :ppointer;
  GetPEThread           :ppointer;
  GetThreadsProcessOffset:ppointer;
  GetThreadListEntryOffset:ppointer;
  get_processname_offset  :ppointer;
  GetDebugportOffset    :ppointer;
  GetPhysicalAddress    :ppointer;
  protect_me             :ppointer;
  GetCR4                :ppointer;
  GetCR3                :ppointer;
  set_cr3                :ppointer;
  GetSDT                :ppointer;
  GetSDTShadow          :ppointer;
  set_alternate_debug_method: ppointer;
  get_alternate_debug_method: ppointer;
  DebugProcess          :ppointer;
  change_reg_on_bp         :ppointer;
  retrieve_debug_data     :ppointer;
  StartProcessWatch     :ppointer;
  WaitForProcessListData:ppointer;
  GetProcessNameFromID  :ppointer;
  GetProcessNameFromPEProcess:ppointer;
  kernel_open_process       :ppointer;
  kernel_read_process_memory :ppointer;
  kernel_write_process_memory:ppointer;
  kernel_virtual_alloc_ex    :ppointer;
  IsValidHandle           :ppointer;
  GetIDTCurrentThread     :ppointer;
  GetIDTs                 :ppointer;
  MakeWritable            :ppointer;
  GetLoadedState          :t_get_loaded_state;
  DBKSuspendThread        :ppointer;
  DBKResumeThread         :ppointer;
  DBKSuspendProcess       :ppointer;
  DBKResumeProcess        :ppointer;
  KernelAlloc             :ppointer;
  GetKProcAddress         :ppointer;
  CreateToolhelp32Snapshot:ppointer;
  Process32First          :ppointer;
  Process32Next           :ppointer;
  Thread32First           :ppointer;
  Thread32Next            :ppointer;
  Module32First           :ppointer;
  Module32Next            :ppointer;
  Heap32ListFirst         :ppointer;
  Heap32ListNext          :ppointer;

  mainform                :pointer;
  memory_browser           :pointer;

  sym_name_to_address         : tce_sym_name_to_address;
  sym_address_to_name         : tce_sym_address_to_name;
  ce_generate_api_hook_script  : tce_generate_api_hook_script;

  LoadDBK32         : t_load_dbk32;
  loaddeengvmifneeded  : t_load_deengv_mifneeded;
  previous_opcode    : t_previous_opcode;
  next_opcode        : t_next_opcode;
  disassemble_ex     : t_disassemble_ex;
  loadModule        : tload_module;

  aa_add_extra_command: taa_add_extra_command;
  aa_remove_extra_command:taa_remove_extra_command;

  create_table_entry: tcreate_table_entry;
  get_table_entry: tget_table_entry;
  memrec_set_description: tmemrec_set_description;
  memrec_get_description: tmemrec_get_description;
  memrec_get_address: tmemrec_get_address;
  memrec_set_address: tmemrec_set_address;
  memrec_get_type: tmemrec_get_type;
  memrec_set_type: tmemrec_set_type;
  memrec_get_value: tmemrec_get_value;
  memrec_set_value: tmemrec_set_value;
  memrec_get_script: tmemrec_get_script;
  memrec_set_script: tmemrec_set_script;
  memrec_isfrozen: tmemrec_is_frozen;
  memrec_freeze: Tmemrec_freeze;
  memrec_unfreeze: Tmemrec_unfreeze;
  memrec_set_color: tmemrec_set_color;
  memrec_appendtoentry: Tmemrec_appendtoentry;
  memrec_delete: Tmemrec_delete;

  get_process_id_from_process_name: tget_process_id_from_process_name;
  open_process_ex: topen_processex;
  debug_process_ex: tdebug_processex;
  pause: Tpause;
  unpause: Tunpause;

  debug_set_breakpoint: tdebug_set_breakpoint;
  debug_remove_breakpoint: tdebug_remove_breakpoint;
  debug_continue_from_breakpoint: tdebug_continue_from_breakpoint;

  close_ce: tclose_ce;
  hide_all_ce_windows: thide_all_ce_windows;
  unhide_main_c_ewindow: tunhide_main_c_ewindow;
  createForm: tcreate_form;
  form_center_screen: tform_center_screen;
  form_hide: Tform_hide;
  form_show: Tform_show;
  form_on_close: tform_on_close;

  createPanel: tcreate_panel;
  create_group_box: tcreate_group_box;
  createButton: tcreate_button;
  createImage: tcreate_image;
  image_load_image_from_file: timage_load_image_from_file;
  image_transparent: Timage_transparent;
  image_stretch: Timage_stretch;

  createLabel: tcreate_label;
  create_edit: tcreate_edit;
  create_memo: tcreate_memo;
  createTimer: tcreate_timer;
  timer_set_interval: ttimer_set_interval;
  timer_on_timer: ttimer_on_timer;
  control_set_caption: tcontrol_set_caption;
  control_get_caption: tcontrol_get_caption;
  control_set_position: tcontrol_set_position;
  control_get_x: tcontrol_get_x;
  control_get_y: tcontrol_get_y;
  control_set_size: tcontrol_set_size;
  control_get_width: tcontrol_get_width;
  control_get_height: tcontrol_get_height;
  control_set_align: tcontrol_set_align;
  control_on_click: tcontrol_on_click;

  object_destroy: t_object_destroy;
  messageDialog: tmessage_dialog;
  speedhack_set_speed: tspeedhack_set_speed;

  ExecuteKernelCode: t_execute_kernel_code;
  UserdefinedInterruptHook: t_userdefined_interrupt_hook;
  get_lua_state: t_get_lua_state;
  main_thread_call: t_main_thread_call;

end;

type p_exported_functions = ^t_exported_functions;

implementation

end.
