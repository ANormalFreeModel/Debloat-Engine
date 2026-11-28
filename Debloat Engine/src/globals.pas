unit Globals;

{$mode delphi}

interface

uses
  Classes, SysUtils, commonTypeDefs, syncobjs, Graphics, betterControls;

var

  mtid: TThreadID;

  overridefont: TFont;
  aprilfools: boolean;

  scan_all_types: t_variable_types = [vt_dword, vt_single, vt_double];

  buffersize: dword = 512 * 1024;

  Skip_PAGE_NOCACHE: boolean = False;
  Skip_PAGE_WRITECOMBINE: boolean = True;
  Scan_MEM_PRIVATE: boolean = True;
  Scan_MEM_IMAGE: boolean = True;
  Scan_MEM_MAPPED: boolean = False;

  repeatDelay: integer = 0;
  delay_after_debugger_attach: dword = 0;

  scan_dirtyonly: boolean = True;
  scan_pagedonly: boolean = True;
  fetch_symbols: boolean = True;

  network_rpm_cache_timeout: single = 1.0;

  systemtype: integer;
  {$if defined(CPU386) or defined(CPUX86_64)}
  old8087CW: word;
  {$endif}
  process_selected: boolean;

  tables_dir: string;
  debloat_engine_dir: string;
  WindowsDir: string;

  username: string;

  nrofbits: integer;
  Bitscan: array of byte;
  tempbits: array of byte;

  bitoffsetchange: integer;

  foundaddress_b: array of t_bit_address;
  foundaddress_bswitch: array of t_bit_address;

  tempbytearray: array of byte;
  tempwordarray: array of word;
  tempdwordarray: array of dword;
  tempsinglearray: array of single;
  tempdoublearray: array of double;
  tempint64array: array of int64;

  previousmemory: array of byte;

  helpstr, helpstr2: string;
  bytes: array of integer;
  bytearray: array of byte;

  Memory: ^byte;
  memory2: ^byte;

  advanced: boolean;

  saved_stack_size: dword = 4096;

  overridedebug: boolean;

  totalbytes: dword;
  currentbyte: dword;

  windowlist: array of thandle;
  lastforeground, lastactive: thandle;
  donthidelist: array of string;
  onlyfront: boolean;
  allwindowsareback: boolean;

  hookedin: boolean;
  keysfilemapping: THandle;

  le: dword;
  ownprocesshandle: THandle;
  stealthhook: thandle;

  iswin2kplus: boolean;
  scanpriority: TThreadPriority;

  use_ap_cto_inject_dll: boolean = False;

  tempdir: pchar;
  dontusetempdir: boolean;
  tempdiralternative: string;

  veh_real_context_on_thread_creation: boolean;
  waitafterguiupdate: boolean;

  fontmultiplication: single = 1.0;
  is_trainer: boolean = False;
  is_exe_trainer: boolean = False;

  luagc_min_size: dword;

  system_supports_writable_executable_memory: boolean ={$ifdef windows}true{$else}False{$endif};
  skip_virtual_protect_ex: boolean;
  alwaysforceload: boolean;

  allocs_add_to_unexpected_exception_list: boolean;

  warn_on_nearby_allocation_failure: boolean = True;
  nearby_allocation_failure_fatal: boolean = True;

  {$ifdef darwin}
  speedhack_hook_mach_absolute_time:boolean;
  {$endif}

  {$ifdef USELAZFREETYPE}
  use_original_rendering_system: boolean;
  {$endif}

  deengvmbp_options: record
    trigger_cow: boolean;
    targeted_process_only: boolean;
    kernelmode_breaks: boolean;
    end;
  deengvm_watch_bp_active: boolean;

  force_cr3_virtual_query_ex: boolean;

  skippdb: boolean;

  system_supports_intel_pt: boolean = False;
  useintelptfordebug: boolean;
  inteliptlogfindwhatroutines: boolean;
  maxiptconfigsize: integer;
  hideiptcapability: boolean;
  running_as_admin: boolean;
  ask_about_running_as_admin: boolean;

  sync_symbols: boolean;
  symsync_clear_symbol_list_when_opening_a_different_process: boolean;
  symsync_dont_delete_symbols_when_synchronizing: boolean;
  symsync_Interval: integer;

  GDBReadProcessMemory: boolean;
  GDBWriteProcessMemory: boolean;
  gdb_write_process_memory_code_only: boolean;

  cedebugsymbolspresent: boolean;
  threadsafetycheck: boolean;

implementation

end.
