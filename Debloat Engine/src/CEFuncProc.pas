
unit CEFuncProc;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
   mactypes, LCLType,macport,
  {$endif}
  {$ifdef windows}
   jwawindows, windows, WinUtils,
  {$endif}
  zstream, LazUTF8, LCLIntf, StdCtrls, Classes, SysUtils, Dialogs, Forms, Messages,
  Graphics,
  ComCtrls,
  Assemblerunit,
  {$ifdef windows}imagehlp,{$endif}
  registry,
  ExtCtrls,
  LastDisassembleData,

  {$ifdef netclient}
netapis,
  {$else}
  NewKernelHandler,
  {$ifndef standalonetrainer}
  {$ifndef netserver}
  hypermode,
  {$endif}
  {$endif}
  {$endif}
  Math, syncobjs, {$ifdef windows}shellapi,{$endif} ProcessHandlerUnit, Controls, {$ifdef windows}shlobj, ActiveX,{$endif} strutils,
  commontypedefs, {$ifdef windows}Win32Int,{$endif} maps, lua, lualib, lauxlib{$ifdef darwin},macportdefines{$endif}, betterControls;

const
  EFLAGS_CF = (1 shl 0);
  EFLAGS_PF = (1 shl 2);
  EFLAGS_AF = (1 shl 4);
  EFLAGS_ZF = (1 shl 6);
  EFLAGS_SF = (1 shl 7);
  EFLAGS_TF = (1 shl 8);
  EFLAGS_IF = (1 shl 9);
  EFLAGS_DF = (1 shl 10);
  EFLAGS_OF = (1 shl 11);
  EFLAGS_NT = (1 shl 14);
  EFLAGS_RF = (1 shl 16);
  EFLAGS_VM = (1 shl 17);
  EFLAGS_AC = (1 shl 18);
  EFLAGS_ID = (1 shl 21);

function variable_type_to_translated_string(variableType: t_variable_type): string;
function old_var_type_to_new_var_type(i: integer): t_variable_type;
function variable_type_to_string(variableType: t_variable_type): string;
function string_to_variable_type(s: string): t_variable_type;

function is_jump_or_call(address: ptrUint; var addresstojumpto: ptrUint): boolean;

function rewritecode(processhandle: thandle; address: ptrUint; buffer: pointer;
  var size: dword; force: boolean = False): boolean;
function rewritedata(processhandle: thandle; address: ptrUint; buffer: pointer;
  var size: dword): boolean;

function get_user_name_from_pid(ProcessId: DWORD): string;

procedure get_thread_list(threadlist: TStrings);

procedure get_window_list2(ProcessList: TStrings; show_invisible: boolean = True);
procedure GetWindowList(ProcessList: TStrings; show_invisible: boolean = True); overload;
procedure GetWindowList(process_list_box: TListBox; show_invisible: boolean = True); overload;
procedure get_module_list(ModuleList: TStrings; with_system_modules: boolean);
procedure clean_module_list(ModuleList: TStrings);

function AvailMem: SIZE_T;
function isreadable(address: ptrUint): boolean;
function iswritable(address: ptrUint): boolean;

procedure RemoveAddress(address: Dword; bit: byte; vartype: integer);

function get_c_edir: string;
procedure Open_Process;
procedure Shutdown;
function key_to_str(key: word): string;

procedure enable_windows_symbols(warn: boolean = True);

function eflags_set_cf(flagvalue: dword; Value: integer): DWORD;
function eflags_set_pf(flagvalue: dword; Value: integer): DWORD;
function eflags_set_af(flagvalue: dword; Value: integer): DWORD;
function eflags_set_zf(flagvalue: dword; Value: integer): DWORD;
function eflags_set_sf(flagvalue: dword; Value: integer): DWORD;
function eflags_set_tf(flagvalue: dword; Value: integer): DWORD;
function eflags_set_if(flagvalue: dword; Value: integer): DWORD;
function eflags_set_df(flagvalue: dword; Value: integer): DWORD;
function eflags_set_of(flagvalue: dword; Value: integer): DWORD;
function eflags_set_iopl(flagvalue: dword; Value: integer): DWORD;
function eflags_set_nt(flagvalue: dword; Value: integer): DWORD;
function eflags_set_rf(flagvalue: dword; Value: integer): DWORD;
function eflags_set_vm(flagvalue: dword; Value: integer): DWORD;
function eflags_set_ac(flagvalue: dword; Value: integer): DWORD;
function eflags_set_vif(flagvalue: dword; Value: integer): DWORD;
function eflags_set_vip(flagvalue: dword; Value: integer): DWORD;
function eflags_set_id(flagvalue: dword; Value: integer): DWORD;

function get_page_base(address: ptruint): ptruint; inline;

function byte_string_to_text(s: string; hex: boolean): string;
function byte_string_to_double(s: string; hex: boolean): double;
function byte_string_to_single(s: string; hex: boolean): single;
function byte_string_to_int(s: string; hex: boolean): int64;
function var_to_bytes(v: pointer; size: integer): string;
function raw_to_string(const buf: array of byte; vartype: integer; show_as_hex: boolean;
  bufsize: integer): string;

procedure decimal(var key: char);
procedure hexadecimal(var key: char);

function GetSystemType: integer;

procedure toggle_other_windows;

procedure inject_dll(dllname: string; function_to_call: string = '');
function get_relative_file_path(filename: string): string;

function GetCPUCount: integer;
function has_hyperthreading: boolean;
procedure SaveFormPosition(form: TCustomform; const extra: array of integer); overload;
procedure SaveFormPosition(form: TCustomform); overload;
function load_form_position(form: TCustomform; var x: t_window_pos_array): boolean; overload;
function load_form_position(form: TCustomform): boolean; overload;

function heapflagstostring(heapflags: dword): string;
function allocationtypetostring(alloctype: dword): string;
function allocation_protect_to_string(protect: dword): string;

function allocation_protect_to_access_rights(protect: dword): t_access_rights;
function access_rights_to_allocation_protect(ar: t_access_rights): Dword;

function freetypetostring(freetype: dword): string;

function MinX(a, b: ptrUint): ptrUint; inline; overload;
function MaxX(a, b: ptrUint): ptrUint; inline; overload;

function InRangeX(const AValue, AMin, AMax: ptrUint): boolean; inline;
function in_range_q(const AValue, AMin, AMax: qword): boolean; inline;

function get_processname_from_process_id(pid: dword): string;
function get_process_path_from_process_id(pid: dword): string;
procedure getDriverList(list: TStrings);

function escape_string_for_reg_ex(const S: string): string;

function getthreadCount(pid: qword): integer;

function get_stack_start(threadnr: integer = 0): ptruint;
function get_disk_free_from_path(path: string): int64;
procedure protect_me(pid: dword = 0);

procedure errorbeep;

{$ifndef net}
procedure SetLanguage;
function getathreadid(processid: dword): dword;

{$endif}

procedure detach_if_possible;

{$ifdef windows}
procedure Log(s: string);
{$endif}

function requiresAdmin(featurename: string = ''): boolean;
function relaunch_as_admin(params: widestring): boolean;

const
  Exact_value = 0;
  Increased_value = 1;
  Increased_value_by = 2;
  Decreased_value = 3;
  Decreased_value_by = 4;
  Changed_value = 5;
  Unchanged_value = 6;
  Advanced_Scan = 7;
  String_Scan = 8;
  SmallerThan = 9;
  bigger_than = 10;
  Userdefined = 11;
  value_between = 12;
  same_as_first = 13;

  splitvalue = 400000;
  number = 600;

  PAGE_WRITECOMBINE = $400;

type
  memory_recordcet3 = record
    Description: string[50];
    Address: dword;
    VarType: byte;
    Bit: byte;
    Frozen: boolean;
    frozen_value: int64;
    Group: byte;
  end;

type
  memory_record = record
    Description: string;
    Address: ptrUint;
    interpretableaddress: string;
    VarType: byte;
    unicode: boolean;
    is_pointer: boolean;
    pointers: array of tce_pointer;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    OldValue: string;
    Frozendirection: integer;
    Group: byte;
    show_as_hex: boolean;
    autoassemblescript: string;
    allocs: tce_alloc_array;
  end;

type
  memory_record_old = record
    Description: string[50];
    Address: ptrUint;
    VarType: byte;
    Frozen: boolean;
    frozen_value: Dword;
  end;

type
  t_scan_settings = record
    use_hyperscan: boolean;
    scanning: boolean;
    ce_process_id: dword;
    ce_main_thread_id: Dword;
    applicantionhandle: thandle;
    mainformHandle: THandle;
    formscanning_handle: THandle;
    hyperscanwindow: Thandle;
    StartAddress: Dword;
    stop_address: Dword;
    Scantype: integer;
    ValueType: integer;
    roundingtype: tfloatscan;
    scan: byte;
    ReadOnly: boolean;
    fast_scan: boolean;
    Hexadecimal: boolean;
    unicode: boolean;
    percentage: boolean;
    low_memory_usage: boolean;
    Skip_PAGE_NOCACHE: boolean;
    scan_mem_private: boolean;
    scan_mem_image: boolean;
    scan_mem_mapped: boolean;
    scanvalue: string[255];
    scanvalue2: string[255];
    debloat_engine_dir: string[255];
    buffersize: dword;
    priority: integer;
    nrofbits: integer;
    bitstring: string[255];
    bitoffsetchange: integer;
    asktocontinue: boolean;
    hook_direct3d: boolean;
    hook_open_gl: boolean;
    packet_editor: boolean;
    Stealthed: boolean;
    hooknewprocesses: boolean;
  end;

type
  tspeedhackspeed = record
    speed: single;
    disablewhenreleased: boolean;
    keycombo: t_key_combo;
  end;

function bintohexs(var buf; size: integer): string;
function convert_key_combo_to_string(x: t_key_combo): string;

type
  SYSTEM_INFO = record
    case longint of
      0: (dwOemId: DWORD;
        dwPageSize: DWORD;
        lpMinimumApplicationAddress: LPVOID;
        lpMaximumApplicationAddress: LPVOID;
        dwActiveProcessorMask: DWORD_PTR;
        dwNumberOfProcessors: DWORD;
        dwProcessorType: DWORD;
        dwAllocationGranularity: DWORD;
        wProcessorLevel: word;
        wProcessorRevision: word;
      );
      1: (
        wProcessorArchitecture: word;);
  end;

var
  systeminfo: SYSTEM_INFO;

implementation

uses disassembler, CEDebugger, debughelper, symbolhandler, symbolhandlerstructs,
  frmProcessWatcherUnit, formsettingsunit, MemoryBrowserFormUnit,
  savedscanhandler, networkInterface, networkInterfaceApi, vartypestrings,
  processlist, Parsers, Globals, xinput, luahandler, LuaClass, LuaObject,
  UnexpectedExceptionsHelper, LazFileUtils, autoassembler, Clipbrd, mainunit2,
  cpuidUnit, OpenSave, GDBServerDebuggerInterface, DebuggerInterfaceAPIWrapper,
  anormalusermodedebuggerinterface;

resourcestring
  rs_not_supported_in_this_version = 'not supported in this version';
  rs_not_convertable = 'Not convertable';
  rs_left_mb = 'Left MB';
  rs_middle_mb = 'Middle MB';
  rs_right_mb = 'Right MB';
  rs_break = 'Break';
  rs_backspace = 'Backspace';
  rs_shift = 'Shift';
  rs_ctrl = 'Ctrl';
  rs_alt = 'Alt';
  rs_tab = 'Tab';
  rs_clear = 'Clear';
  rs_enter = 'Enter';
  rs_pause = 'Pause';
  rs_caps_lock = 'Caps Lock';
  rs_esc = 'Esc';
  rs_space_bar = 'Space bar';
  rs_page_up = 'Page Up';
  rs_page_down = 'Page Down';
  rs_end = 'End';
  rs_home = 'Home';
  rs_left_arrow = 'Left Arrow';
  rs_up_arrow = 'Up Arrow';
  rs_right_arrow = 'Right Arrow';
  rs_down_arrow = 'Down Arrow';
  rs_select = 'Select';
  rs_print = 'Print';
  rs_execute = 'Execute';
  rs_print_screen = 'Print Screen';
  rs_insert = 'Insert';
  rs_delete_key = 'Delete ';
  rsHelp = 'Help';
  rs_left_windows_key = 'Left Windows key';
  rs_right_windows_key = 'Right Windows key';
  rs_applications_key = 'Applications key';
  rs_numeric = 'numeric';
  rs_num_lock = 'Num Lock';
  rs_scroll_lock = 'Scroll Lock';
  rs_get_proc_address_not_found = 'GetProcAddress not found';
  rs_load_library_a_not_found = 'LoadLibraryA not found';
  rs_failed_to_allocate_memory = 'Failed to allocate memory';
  rs_failed_to_inject_the_dll_loader = 'Failed to inject the dll loader';
  rs_failed_to_execute_the_dll_loader = 'Failed to execute the dll loader';
  rs_the_injection_thread_took_longer_than10_seconds_to_execute =
    'The injection thread took longer than 10 seconds to execute. Injection routine not freed';
  rs_failed_injecting_the_dll = 'Failed injecting the DLL';
  rs_failed_executing_the_function_of_the_dll = 'Failed executing the function of the dll';
  rs_unknown_error_during_injection = 'Unknown error during injection';
  rs_i_can_t_get_the_process_list_you_are_propably_using_windows_nt =
    'I can''t get the process list. You are propably using windows NT. Use the window list instead!';
  rs_no_kernel32_dll_loaded = 'No kernel32.dll loaded';
  rs_separator = 'Separator';
  rs_cefp_dll_injection_failed_symbol_lookup_error = 'Dll injection failed: symbol lookup error';
  rs_cefpi_cant_get_the_process_list_you_are_propably_usein_windows_nt_etc =
    'I can''t get the process list. You are propably using windows NT. Use the window list instead!';
  rs_position = ' Position';
  rs_this_can_take_some_time = 'This can take some time if you are missing the '
    + 'PDB''s and CE will look frozen. Are you sure?';
  rs_ask_to_restart_for_admin = '%s requires administrator rights. ' +
    'Relaunch CE using admin rights?';

function ProcessID: dword;
begin
  Result := ProcessHandler.Processid;
end;

function ProcessHandle: THandle;
begin
  Result := ProcessHandler.ProcessHandle;
end;

procedure errorbeep;
begin
  beep;
  sleep(100);
  beep;
  sleep(100);
  beep;
  sleep(100);
end;

function isreadable(address: ptrUint): boolean;
var
  mbi: _MEMORY_BASIC_INFORMATION;
  i: integer;
begin
  i := VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi));
  Result := (i = sizeof(mbi)) and (mbi.State = mem_commit);
end;

function iswritable(address: ptrUint): boolean;
var
  mbi: _MEMORY_BASIC_INFORMATION;
  i: integer;
begin
  i := VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi));
  Result := (i = sizeof(mbi)) and (mbi.State = mem_commit);
  if Result then Result :=
      {$ifdef windows}
                         ((mbi.Protect and PAGE_EXECUTE_READWRITE)=PAGE_EXECUTE_READWRITE) or
                         ((mbi.Protect and PAGE_EXECUTE_WRITECOPY)=PAGE_EXECUTE_WRITECOPY) or
  {$endif}
      ((mbi.Protect and PAGE_READWRITE) = PAGE_READWRITE);
end;

function raw_to_string(const buf: array of byte; vartype: integer; show_as_hex: boolean;
  bufsize: integer): string;
var
  x: pchar;
  i: integer;
begin

  if bufsize = 0 then
  begin
    Result := '???';
    exit;
  end;

  try
    case vartype of
      0: if bufsize <> 1 then Result := '???'
        else if show_as_hex then Result := inttohex(buf[0], 2)
        else
          Result := IntToStr(buf[0]);
      1: if bufsize <> 2 then Result := '???'
        else if show_as_hex then Result := inttohex(pshortint(@buf[0])^, 2)
        else
          Result := IntToStr(pshortint(@buf[0])^);
      2: if bufsize <> 4 then Result := '???'
        else if show_as_hex then Result := inttohex(pint(@buf[0])^, 4)
        else
          Result := IntToStr(pint(@buf[0])^);
      3: if bufsize <> 4 then Result := '???'
        else
          Result := floattostr(psingle(@buf[0])^);
      4: if bufsize <> 8 then Result := '???'
        else
          Result := floattostr(pdouble(@buf[0])^);
      6: if bufsize <> 4 then Result := '???'
        else if show_as_hex then Result := inttohex(pint64(@buf[0])^, 8)
        else
          Result := IntToStr(pint64(@buf[0])^);
      7:
      begin
        getmem(x, bufsize + 1);
        x[bufsize] := #0;
        Result := x;
        freememandnil(x);
      end;

      8:
      begin
        Result := '';
        for i := 0 to bufsize - 1 do
          Result := Result + '-' + inttohex(buf[bufsize], 2);
      end;

      else
        Result := rs_not_supported_in_this_version;
    end;
  except
    Result := rs_not_convertable;
  end;
end;

function bintohexs(var buf; size: integer): string;
var
  hs: pchar;
begin
  getmem(hs, size * 2 + 1);
  BinToHex(@buf, hs, size);
  hs[size * 2] := #0;
  Result := hs;

  freemem(hs);
end;

function convert_key_combo_to_string(x: t_key_combo): string;
var
  i: integer;
  newstr: string;
begin
  Result := '';
  for i := 0 to 4 do
    if x[i] = 0 then
      break
    else
    begin
      newstr := '';
      case x[i] of
        vk_lbutton: newstr := rs_left_mb;
        vk_mbutton: newstr := rs_middle_mb;
        vk_rbutton: newstr := rs_right_mb;
        VK_XBUTTON1: newstr := 'MB 4';
        VK_XBUTTON2: newstr := 'MB 5';
        VK_CANCEL: newstr := rs_break;
        VK_BACK: newstr := rs_backspace;
        VK_SHIFT: newstr := rs_shift;
        VK_CONTROL: newstr := rs_ctrl;
        VK_MENU: newstr := rs_alt;
        VK_TAB: newstr := rs_tab;
        VK_CLEAR: newstr := rs_clear;
        VK_RETURN: newstr := rs_enter;
        VK_PAUSE: newstr := rs_pause;
        VK_CAPITAL: newstr := rs_caps_lock;
        VK_ESCAPE: newstr := rs_esc;
        VK_SPACE: newstr := rs_space_bar;
        VK_PRIOR: newstr := rs_page_up;
        VK_NEXT: newstr := rs_page_down;
        VK_END: newstr := rs_end;
        VK_HOME: newstr := rs_home;
        VK_LEFT: newstr := rs_left_arrow;
        VK_UP: newstr := rs_up_arrow;
        VK_RIGHT: newstr := rs_right_arrow;
        VK_DOWN: newstr := rs_down_arrow;
        VK_SELECT: newstr := rs_select;
        VK_PRINT: newstr := rs_print;
        VK_EXECUTE: newstr := rs_execute;
        VK_SNAPSHOT: newstr := rs_print_screen;
        VK_INSERT: newstr := rs_insert;
        VK_DELETE: newstr := rs_delete_key;
        VK_HELP: newstr := rsHelp;
        VK_LWIN: newstr := rs_left_windows_key;
        VK_RWIN: newstr := rs_right_windows_key;
        VK_APPS: newstr := rs_applications_key;
        VK_NUMPAD0: newstr := rs_numeric + ' 0';
        VK_NUMPAD1: newstr := rs_numeric + ' 1';
        VK_NUMPAD2: newstr := rs_numeric + ' 2';
        VK_NUMPAD3: newstr := rs_numeric + ' 3';
        VK_NUMPAD4: newstr := rs_numeric + ' 4';
        VK_NUMPAD5: newstr := rs_numeric + ' 5';
        VK_NUMPAD6: newstr := rs_numeric + ' 6';
        VK_NUMPAD7: newstr := rs_numeric + ' 7';
        VK_NUMPAD8: newstr := rs_numeric + ' 8';
        VK_NUMPAD9: newstr := rs_numeric + ' 9';
        VK_MULTIPLY: newstr := rs_numeric + ' *';
        VK_ADD: newstr := rs_numeric + ' +';
        VK_SEPARATOR: newstr := rs_numeric + ' Separator';
        VK_SUBTRACT: newstr := rs_numeric + ' -';
        VK_DECIMAL: newstr := rs_numeric + ' .';
        VK_DIVIDE: newstr := rs_numeric + ' /';
        VK_F1: newstr := 'F1';
        VK_F2: newstr := 'F2';
        VK_F3: newstr := 'F3';
        VK_F4: newstr := 'F4';
        VK_F5: newstr := 'F5';
        VK_F6: newstr := 'F6';
        VK_F7: newstr := 'F7';
        VK_F8: newstr := 'F8';
        VK_F9: newstr := 'F9';
        VK_F10: newstr := 'F10';
        VK_F11: newstr := 'F11';
        VK_F12: newstr := 'F12';
        VK_F13: newstr := 'F13';
        VK_F14: newstr := 'F14';
        VK_F15: newstr := 'F15';
        VK_F16: newstr := 'F16';
        VK_F17: newstr := 'F17';
        VK_F18: newstr := 'F18';
        VK_F19: newstr := 'F19';
        VK_F20: newstr := 'F20';
        VK_F21: newstr := 'F21';
        VK_F22: newstr := 'F22';
        VK_F23: newstr := 'F23';
        VK_F24: newstr := 'F24';
        VK_NUMLOCK: newstr := rs_num_lock;
        VK_SCROLL: newstr := rs_scroll_lock;

        VK_OEM_PLUS: newstr := '=';
        VK_OEM_MINUS: newstr := '-';
        VK_OEM_PERIOD: newstr := '.';
        VK_OEM_COMMA: newstr := ',';
        VK_OEM_1: newstr := ';';
        VK_OEM_2: newstr := '/';
        VK_OEM_3: newstr := '`';
        VK_OEM_4: newstr := '[';
        VK_OEM_5: newstr := '\';
        VK_OEM_6: newstr := ']';
        VK_OEM_7: newstr := '''';

        {$ifdef windows}
        VK_PAD_A : newstr:='[A]';
        VK_PAD_B : newstr:='[B]';
        VK_PAD_X : newstr:='[X]';
        VK_PAD_Y : newstr:='[Y]';
        VK_PAD_RSHOULDER : newstr:='[Right Shoulder]';
        VK_PAD_LSHOULDER : newstr:='[Left Shoulder]';
        VK_PAD_LTRIGGER : newstr:='[Left Trigger]';
        VK_PAD_RTRIGGER : newstr:='[Right Trigger]';
        VK_PAD_DPAD_UP : newstr:='[Up]';
        VK_PAD_DPAD_DOWN : newstr:='[Down]';
        VK_PAD_DPAD_LEFT : newstr:='[Left]';
        VK_PAD_DPAD_RIGHT : newstr:='[Right]';
        VK_PAD_START : newstr:='[Start]';
        VK_PAD_BACK : newstr:='[Back]';
        VK_PAD_LTHUMB_PRESS : newstr:='[Left Thumbstick]';
        VK_PAD_RTHUMB_PRESS : newstr:='[Right Thumbstick]';
        VK_PAD_LTHUMB_UP : newstr:='[Left: Up]';
        VK_PAD_LTHUMB_DOWN : newstr:='[Left: Down]';
        VK_PAD_LTHUMB_RIGHT : newstr:='[Left: Right]';
        VK_PAD_LTHUMB_LEFT : newstr:='[Left: Left]';
        VK_PAD_LTHUMB_UPLEFT : newstr:='[Left: Up Left]';
        VK_PAD_LTHUMB_UPRIGHT : newstr:='[Left: Up Right]';
        VK_PAD_LTHUMB_DOWNRIGHT : newstr:='[Left: Down Right]';
        VK_PAD_LTHUMB_DOWNLEFT : newstr:='[Left: Down Left]';
        VK_PAD_RTHUMB_UP : newstr:='[Right: Up]';
        VK_PAD_RTHUMB_DOWN : newstr:='[Right: Down]';
        VK_PAD_RTHUMB_RIGHT : newstr:='[Right: Right]';
        VK_PAD_RTHUMB_LEFT : newstr:='[Right: Left]';
        VK_PAD_RTHUMB_UPLEFT : newstr:='[Right: Up Left]';
        VK_PAD_RTHUMB_UPRIGHT : newstr:='[Right: Up Right]';
        VK_PAD_RTHUMB_DOWNRIGHT : newstr:='[Right: Down Right]';
        VK_PAD_RTHUMB_DOWNLEFT : newstr:='[Right: Down Left]';
  {$endif}
        48..57: newstr := chr(x[i]);
        65..90: newstr := chr(x[i]);
        else
          newstr := '#' + IntToStr(x[i]);
      end;

      Result := Result + newstr + '+';
    end;

  Result := copy(Result, 1, length(Result) - 1);
end;

{$ifndef standalonetrainer}
procedure fill_memory_process(start: ptrUint; Count: dword; fillvalue: byte);
var
  buf: array of byte;
  original, actualwritten: dword;
begin
  setlength(buf, Count);
  try
    fillmemory(@buf[0], Count, fillvalue);
    rewritedata(processhandle, start, @buf[0], Count);
  finally
    setlength(buf, 0);
  end;
end;

{$endif}

{$ifndef net}
procedure SetLanguage;
begin
  {$ifdef DEU}
if LoadNewResourceModule(LANG_GERMAN) <> 0 then ReinitializeForms
  {$endif}
  {$ifdef RUS}
if LoadNewResourceModule(LANG_RUSSIAN) <> 0 then ReinitializeForms
  {$endif}
  {$ifdef NLD}
if LoadNewResourceModule(LANG_DUTCH) <> 0 then ReinitializeForms
  {$endif}
end;
{$endif}

function getathreadid(processid: dword): dword;
var
  i: integer;
  ths: thandle;
  tE: threadentry32;
begin
  {$ifdef windows}
  if frm_process_watcher<>nil then
  begin

    frm_process_watcher.processes_cs.Enter;
    try
      for i:=0 to length(frm_process_watcher.processes)-1 do
        if frm_process_watcher.processes[i].processid=processid then
        begin
          if length(frm_process_watcher.processes[i].threadlist)>0 then
          begin
            result:=frm_process_watcher.processes[i].threadlist[0].threadid;
            exit;
          end;
        end;
    finally
      frm_process_watcher.processes_cs.Leave;
    end;

  end;
  {$endif}

  ths := CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, processid);
  if ths <> 0 then
  begin
    te.dwSize := sizeof(te);
    if Thread32First(ths, te) then
    begin
      repeat
        if te.th32OwnerProcessID = processid then
        begin
          Result := te.th32ThreadID;
          closehandle(ths);
          exit;
        end;

      until not thread32Next(ths, te);
    end;
  end;

  closehandle(ths);
end;

procedure detach_if_possible;
begin
  if debuggerthread <> nil then
  begin
    debuggerthread.Terminate;
    debuggerthread.WaitFor;
    FreeAndNil(debuggerthread);
  end;

  memory_browser.showDebugPanels := False;
end;

procedure force_load_module(dllname: string; function_to_call: string = ''; callreason: string = '');
var
  s: string;
  functionloc: ptruint;
  tid: dword;
  e: boolean;
begin
  try
    lua_getglobal(lua_vm, 'loadModule');
    lua_pushstring(lua_vm, dllname);
    lua_pushboolean(lua_vm, True);
    lua_pushinteger(lua_vm, 10000);

    if (lua_pcall(lua_vm, 3, 2, 0) <> 0) then
      raise Exception.Create('didn''t even run');

    if lua_isnil(lua_vm, -2) then
    begin
      s := Lua_ToString(lua_vm, -1);
      lua_pop(lua_vm, 2);
      raise Exception.Create(s);
    end
    else
    begin
      lua_pop(lua_vm, 2);

      if function_to_call <> '' then
      begin
        functionloc := symhandler.get_address_from_name(function_to_call, False, e);
        if not e then
          CreateRemoteThread(processhandle, nil, 0, pointer(functionloc), nil, 0, tid);
        ;
      end;
    end;
  except
    on e: Exception do
    begin
      s := 'Force load module failed:' + e.message;
      if callreason <> '' then
        raise Exception.Create(callreason + #13#10 + s)
      else
        raise Exception.Create(s);
    end;
  end;
end;

{$ifdef darwin}
Procedure inject_dll(dllname: string; function_to_call: string='');
var s: tstringlist;
    di: t_disable_info;

    injector: qword;
    returnvalue: qword;
    i: integer;
    x: ptruint;
    r: dword;

    erroraddress: qword;
    a: qword;
    errs: pchar;

    errorstring: string;
    tid: dword;

begin
  outputdebugstring('cefuncproc.InjectDLL('''+dllname+''','''+function_to_call+''')');
  if MacIsArm64 then
  begin
    raise exception.create('module injection is not yet supported on m1');
  end
  else
  begin

    s:=tstringlist.create;
    s.add('[enable]');
    s.add('registersymbol(v1)');
    s.add('registersymbol(v2)');
    s.add('registersymbol(v3)');
    s.add('registersymbol(injector)');
    s.add('registersymbol(errorstr)');
    if processhandler.is64bit then
    begin
      s.add('alloc(v1, 8)');
      s.add('alloc(v2, 8)');
      s.add('alloc(v3, 8)');
      s.add('alloc(errorstr, 8)');
    end
    else
    begin
      s.add('alloc(v1, 4)');
      s.add('alloc(v2, 4)');
      s.add('alloc(v3, 4)');
      s.add('alloc(errorstr, 4)');
    end;

    s.add('alloc(injector,512)');
    s.add('alloc(returnvalue, 4)');
    s.add('label(dllname)');
    s.add('label(error)');
    s.add('label(cleanup)');
    s.add('');
    s.add('injector:');
    if processhandler.is64bit then
    begin

      s.add('mov rax,v1');
      s.add('mov [rax],rsp');
      s.add('push rbp');

      s.add('mov rax,v2');
      s.add('mov [rax],rsp');
    end
    else
    begin

      s.add('mov [v1],esp');
      s.add('push ebp');

      s.add('mov [v2],esp');
    end;

    if processhandler.is64Bit then
    begin
      s.add('mov rdi,dllname');
      s.add('mov rsi,1');
    end
    else
    begin
      s.add('push 1');

      s.add('push dllname');

    end;

    if processhandler.is64Bit then
    begin
      s.add('mov rax,v3');
      s.add('mov [rax],rsp');
    end
    else
      s.add('mov [v3],esp');

    s.add('call dlopen');

    s.add('cmp eax,0');
    s.add('je short error');

    if processhandler.is64Bit then
    begin
      s.add('mov rax,returnvalue');
      s.add('mov dword [rax],1');
      s.adD('jmp short cleanup');
      s.add('error:');
      s.add('mov rax,returnvalue');
      s.add('mov dword [rax],2');
      s.add('call dlerror');
      s.add('mov rsi,errorstr');
      s.add('mov [rsi],rax');
    end
    else
    begin
      s.add('mov dword [returnvalue],1');
      s.adD('jmp short cleanup');
      s.add('error:');
      s.add('mov dword [returnvalue],2');
      s.add('call dlerror');
      s.add('mov [errorstr],eax');
    end;
    s.add('cleanup:');

    if processhandler.is64Bit then
    begin
      s.add('pop rbp');
    end
    else
    begin
      s.add('add esp,8');
      s.add('pop ebp');
    end;

    s.add('ret');
    s.add('');
    s.add('dllname:');
    s.add('db '''+dllname+''',0');
    s.add('');
    s.add('returnvalue:');
    s.add('dd 0');
    s.add('');
    s.add('[disable]');
    s.add('dealloc(injector)');
    s.add('dealloc(returnvalue)');
  end;

  di:=t_disable_info.create;

  if auto_assemble(s,false, true, false, false, di) then
  begin
    injector:=0;
    returnvalue:=0;
    for i:=0 to length(di.allocs)-1 do
      if di.allocs[i].varname='injector' then
        injector:=di.allocs[i].address
      else
      if di.allocs[i].varname='returnvalue' then
        returnvalue:=di.allocs[i].address
      else
      if di.allocs[i].varname='errorstr' then
        erroraddress:=di.allocs[i].address;

    if (injector=0) or (returnvalue=0) then
      raise exception.create('The dllloader script didn''t properly get injected');

    if CreateRemoteThread(processhandle, nil, 0, pointer(injector),0, 0,tid)=0 then raise exception.Create('Creating the injector thread has failed');

    r:=0;
    i:=10000 div 50;

    while r=0 do
    begin
      dec(i);
      if i=0 then raise exception.create('Timeout on dll inject');

      if not readprocessmemory(processhandle, pointer(returnvalue), @r, 4, x) then
        raise exception.create('The process has crashed');

      if GetCurrentThreadID = MainThreadID then
        CheckSynchronize;

      if r=0 then sleep(50);

    end;

    outputdebugstring('library injection code executed successful');

    auto_assemble(s, false, false, false, false, di);

    if r=2 then
    begin
      a:=0;
      errorstring:='(Unknown reason)';
      if readprocessmemory(processhandle, pointer(erroraddress), @a, processhandler.pointersize, x) then
      begin
        getmem(errs,256);
        if readprocessmemory(processhandle, pointer(a), errs, 255,x) then
        begin
          errs[255]:=#0;
          errorstring:=errs;
        end;
        freemem(errs);

      end;
      raise exception.create('The dll injection failed in the dlopen part:'+errorstring);

    end;
  end else raise exception.create('injecting the dllloader script failed');

  s.free;

  outputdebugstring('cefuncproc.InjectDll made it to the end');
end;

{$endif}

{$ifdef windows}

type
  e_inject_dll_function_failure=class(Exception);
  e_inject_error=class(Exception);

Procedure inject_dll(dllname: string; function_to_call: string='');
var load_library_ptr: pointer;
    get_proc_address_ptr: Pointer;

    h: Thandle;

    inject: array [0..4095] of byte;
    x:PtrUInt;

    tid: dword;
    res: dword;

    outp:t_assembler_bytes;
    counter: integer;
    position,position2: ptrUint;

    dll_location: string;
    startaddresS: ptrUint;
    functionloc: ptrUint;
    injectionlocation: pointer;
    threadhandle: thandle;

    c: tce_connection;

    ml: TModuleLoader;

    errs: string;
    serr: boolean;
begin
  if alwaysforceload then
  begin
    force_load_module(dllname,function_to_call);
    exit;
  end;

  try
    c:=getConnection;
    if (c<>nil) and (c.is_network_handle(processhandle)) then
    begin
      if not c.loadModule(processhandle, dllname) then
        raise exception.create('Failed to load '+dllname);
    end
    else
    begin

      h:=LoadLibrary('Kernel32.dll');
      if h=0 then raise exception.Create(rs_no_kernel32_dll_loaded);

      load_library_ptr:=nil;
      get_proc_address_ptr:=nil;
      injectionlocation:=nil;

      try
        try
          get_proc_address_ptr:=pointer(symhandler.get_address_from_name('Kernel32!GetProcAddress',true));
        except
  {$ifdef cpu64}
          if not processhandler.is64Bit then
            raise exception.create(rs_cefp_dll_injection_failed_symbol_lookup_error);
  {$endif}
          get_proc_address_ptr:=GetProcAddress(h,'GetProcAddress');
        end;

        if get_proc_address_ptr=nil then raise exception.Create(rs_get_proc_address_not_found);

        try
          load_library_ptr:=pointer(symhandler.get_address_from_name('Kernel32!LoadLibraryA',true));
        except

          {$ifdef cpu64}
            if not processhandler.is64Bit then
              raise exception.create(rs_cefp_dll_injection_failed_symbol_lookup_error);
          {$endif}
          load_library_ptr:=GetProcAddress(h,'LoadLibraryA');
        end;

        if load_library_ptr=nil then raise exception.Create(rs_load_library_a_not_found);

        injectionlocation:=VirtualAllocEx(processhandle,nil,4096,MEM_RESERVE or MEM_COMMIT,PAGE_EXECUTE_READWRITE);

        if allocs_add_to_unexpected_exception_list then
          add_unexpected_exception_region(ptruint(injectionlocation),4096);

        if injectionlocation=nil then raise exception.Create(rs_failed_to_allocate_memory);

        dll_location:=dllname;

        position:=ptrUint(injectionlocation);
        position2:=0;
        copymemory(@inject[0],pchar(dll_location+#0),length(dll_location)+1);
        inc(position,length(dll_location)+1);
        inc(position2,length(dll_location)+1);

        functionloc:=position;
        copymemory(@inject[position2],pchar(function_to_call+#0),length(function_to_call)+1);
        inc(position,length(function_to_call)+1);
        inc(position2,length(function_to_call)+1);
        startaddress:=position;

        if processhandler.is64bit then
        begin

          assemble('SUB RSP,#40',position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));

          assemble('MOV RCX,'+IntToHex(ptrUint(injectionlocation),8),position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));

        end
        else
        begin

          assemble('PUSH '+IntToHex(ptrUint(injectionlocation),8),position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));
        end;

        assemble('CALL '+IntToHex(ptrUint(load_library_ptr),8),position,outp);
        copymemory(@inject[position2],outp,length(outp));
        inc(position,length(outp));
        inc(position2,length(outp));

        if processhandler.is64bit then
        begin
          assemble('ADD RSP,#40',position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));
        end;

        if processhandler.is64bit then
          assemble('TEST RAX,RAX',position,outp)
        else
          assemble('TEST EAX,EAX',position,outp);
        copymemory(@inject[position2],outp,length(outp));
        inc(position,length(outp));
        inc(position2,length(outp));

        assemble('JNE '+inttohex(position+3+5,8),position,outp);
        copymemory(@inject[position2],outp,length(outp));
        inc(position,length(outp));
        inc(position2,length(outp));

        assemble('MOV EAX,2',position,outp);
        copymemory(@inject[position2],outp,length(outp));
        inc(position,length(outp));
        inc(position2,length(outp));

        assemble('RET',position,outp);
        copymemory(@inject[position2],outp,length(outp));
        inc(position,length(outp));
        inc(position2,length(outp));

        if function_to_call<>'' then
        begin

          if processhandler.is64bit then
          begin

            assemble('SUB RSP,#40',position,outp);
            copymemory(@inject[position2],outp,length(outp));
            inc(position,length(outp));
            inc(position2,length(outp));

            assemble('MOV RCX,'+IntToHex(ptrUint(functionloc),8),position,outp);
            copymemory(@inject[position2],outp,length(outp));
            inc(position,length(outp));
            inc(position2,length(outp));
          end
          else
          begin

            assemble('PUSH '+IntToHex(functionloc,8),position,outp);
            copymemory(@inject[position2],outp,length(outp));
            inc(position,length(outp));
            inc(position2,length(outp));

            assemble('PUSH EAX',position,outp);
            copymemory(@inject[position2],outp,length(outp));
            inc(position,length(outp));
            inc(position2,length(outp));
          end;
          assemble('CALL '+IntToHex(ptrUint(get_proc_address_ptr),8),position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));

          if processhandler.is64bit then
          begin
            assemble('ADD RSP,#40',position,outp);
            copymemory(@inject[position2],outp,length(outp));
            inc(position,length(outp));
            inc(position2,length(outp));
          end;

          if processhandler.is64bit then
            assemble('TEST RAX,RAX',position,outp)
          else
            assemble('TEST EAX,EAX',position,outp);

          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));

          assemble('JNE '+inttohex(position+3+5,8),position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));

          assemble('MOV EAX,3',position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));

          assemble('RET',position,outp);
          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));

          if processhandler.is64bit then
          begin

            assemble('SUB RSP,#40',position,outp);
            copymemory(@inject[position2],outp,length(outp));
            inc(position,length(outp));
            inc(position2,length(outp));
          end;

          if processhandler.is64bit then
            assemble('CALL RAX',position,outp)
          else
            assemble('CALL EAX',position,outp);

          if processhandler.is64bit then
          begin

            assemble('ADD RSP,#40',position,outp);
            copymemory(@inject[position2],outp,length(outp));
            inc(position,length(outp));
            inc(position2,length(outp));
          end;

          copymemory(@inject[position2],outp,length(outp));
          inc(position,length(outp));
          inc(position2,length(outp));
        end;

        assemble('MOV EAX,1',position,outp);
        copymemory(@inject[position2],outp,length(outp));
        inc(position,length(outp));
        inc(position2,length(outp));

        assemble('RET',position,outp);
        copymemory(@inject[position2],outp,length(outp));
        inc(position,length(outp));
        inc(position2,length(outp));

        if not writeprocessmemory(processhandle, injectionlocation, @inject[0], position2, x) then raise exception.Create(rs_failed_to_inject_the_dll_loader);

        if use_ap_cto_inject_dll then
        begin

          x:=getathreadid(processid);
          PostThreadMessage(x,wm_paint,0,0);
          CreateRemoteAPC(x,pointer(startaddress));
          PostThreadMessage(x,wm_paint,0,0);

          sleep(1000);
        end
        else
        begin
          threadhandle:=createremotethread(processhandle,nil,0,pointer(startaddress),nil,0,tid);
          if threadhandle=0 then raise exception.Create(rs_failed_to_execute_the_dll_loader);

          counter:=10000 div 10;
          while (waitforsingleobject(threadhandle,10)=WAIT_TIMEOUT) and (counter>0) do
          begin
            if GetCurrentThreadID = MainThreadID then
              CheckSynchronize;

            dec(counter);
          end;

          try
            if (counter=0) then
              raise exception.Create(rs_the_injection_thread_took_longer_than10_seconds_to_execute);

            if getexitcodethread(threadhandle,res) then
            begin
              case res of
                1:;
                2: raise e_inject_error.Create(utf8toansi(rs_failed_injecting_the_dll));
                3: raise e_inject_dll_function_failure.Create(utf8toansi(rs_failed_executing_the_function_of_the_dll));
                else raise e_inject_error.Create(utf8toansi(rs_unknown_error_during_injection));
              end;
            end
            else
            begin
              OutputDebugString('failure to get the exitcode of the thread.'+inttostr(GetLastError));
            end;

          finally
            closehandle(threadhandle);
          end;
        end;
      finally
        FreeLibrary(h);

        if injectionlocation<>nil then
        begin
          virtualfreeex(processhandle,injectionlocation,0,MEM_RELEASE);
          remove_unexpected_exception_region(ptruint(injectionlocation),0);
        end;
      end;

    end;
  except
    on e:e_inject_error do
    begin
      force_load_module(dllname, function_to_call, 'dllInject failed: '+e.message);
    end;
  end;
end;
{$endif}

procedure toggle_other_windows;
type
  Tprocesslistitem = record
    processid: dword;
    processname: string;
  end;
var
  winhandle: Hwnd;
  winprocess: Dword;
  i, j: integer;
  snap_handle: THandle;
  process_entry: ProcessEntry32;
  Check: boolean;
  processlist: array of Tprocesslistitem;
  hideall, hidethisone: boolean;
begin
  {$ifdef windows}
  setlength(processlist,0);

  hideall:=false;

  allwindowsareback:=false;

  if length(windowlist)<>0 then
  begin
    for i:=0 to length(windowlist)-1 do
      showwindow(windowlist[i],SW_SHOW);

    setlength(windowlist,0);
    allwindowsareback:=true;
    exit;
  end;

  lastactive:=getactivewindow;
  lastforeground:=GetForegroundWindow;

  if onlyfront then
  begin
    GetWindowThreadProcessId(lastforeground,addr(winprocess));
    if getcurrentprocessid=winprocess then
    begin
      beep;
      sleep(100);
      beep;
      sleep(100);
      exit;
    end;

    setlength(windowlist,1);
    windowlist[0]:=lastforeground;
    showwindow(lastforeground,sw_hide);
    exit;
  end;

  if length(donthidelist)>0 then
  begin

    snap_handle:=CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0);
    If snap_handle>0 then
    begin
      process_entry.dwSize:=SizeOf(process_entry);
      Check:=Process32First(snap_handle,process_entry);
      while check do
      begin
        if process_entry.th32ProcessID<>0 then
        begin
          setlength(processlist,length(processlist)+1);
          processlist[length(processlist)-1].processid:=process_entry.th32ProcessID;
          processlist[length(processlist)-1].processname:=lowercase(ExtractFilename(process_entry.szExeFile));
        end;
        check:=Process32Next(snap_handle,process_entry);
      end;
    end else hideall:=true;
  end else hideall:=true;

  winhandle:=getwindow(GetForegroundWindow,GW_HWNDFIRST);

  while winhandle<>0 do
  begin
    GetWindowThreadProcessId(winhandle,addr(winprocess));

    if (winprocess<>getCurrentProcessID) then
    begin
      if isWindowVisible(winhandle) then
      begin
        hidethisone:=true;
        if not hideall then
        begin

          for i:=0 to length(processlist)-1 do
            if processlist[i].processid=winprocess then
            begin

              for j:=0 to length(donthidelist)-1 do
                if processlist[i].processname=donthidelist[j] then
                begin
                  hidethisone:=false;
                  break;
                end;
              break;
            end;
        end;

        if hidethisone then
        begin
          showwindow(winhandle,SW_HIDE);

          setlength(windowlist,length(windowlist)+1);
          windowlist[length(windowlist)-1]:=winhandle;
        end;

      end;
    end;

    winhandle:=getwindow(winhandle,GW_HWNDNEXT);
  end;
  {$else}
  application.BringToFront;
  {$endif}
end;

var
  cached_system_type: integer = -1;

function GetSystemType: integer;
const

  c_os_unknown = 999999;
  c_os_win95 = 0;
  c_os_win98 = 1;
  c_os_win98se = 2;
  c_os_win_me = 3;
  c_os_win_nt = 4;
  c_os_win2000 = 5;
  c_os_win_xp = 6;
  c_os_newer = 7;

  {$IFDEF windows}
var
 os_ver_info : TOSVersionInfo;
 majorVer, minorVer : Integer;
  {$ENDIF}
begin
  {$IFDEF windows}
 if cached_system_type<>-1 then
   exit(cached_system_type);

   if overridedebug then
   begin
     result:=c_os_win_xp;
     exit;
   end;

   os_ver_info.dwOSVersionInfoSize := SizeOf(TOSVersionInfo);
   if GetVersionEx(os_ver_info) then
     begin
       majorVer := os_ver_info.dwMajorVersion;
       minorVer := os_ver_info.dwMinorVersion;
       case os_ver_info.dwPlatformId of
         VER_PLATFORM_WIN32_NT :
           begin
             if majorVer <= 4 then
               result := c_os_win_nt
             else
               if (majorVer = 5) AND (minorVer= 0) then
                 result := c_os_win2000
               else
                 if (majorVer = 5) AND (minorVer = 1) then
                   result := c_os_win_xp
               else if (majorver > 5) then result:=c_os_newer
             else
             result := c_os_unknown;
           end;
       VER_PLATFORM_WIN32_WINDOWS :
         begin
           if (majorVer = 4) AND (minorVer = 0) then
             result := c_os_win95
           else
             if (majorVer = 4) AND (minorVer = 10) then
               begin
                 if os_ver_info.szCSDVersion[1] = 'A' then
                   result := c_os_win98se
                 else
                    result := c_os_win98;
                 end
               else
                 if (majorVer = 4) AND (minorVer = 90) then
                   result := c_os_win_me
                 else
                    result := c_os_unknown;
         end;
       else
        result := c_os_unknown;
     end;
   end
  else
    result := c_os_unknown;

  systemtype:=result;
  {$else}

  Result := c_os_unknown;

  {$ENDIF}
  cached_system_type := Result;
end;

function key_to_str(key: word): string;
begin
  case key of
    VK_BACK: Result := rs_backspace;
    VK_TAB: Result := rs_tab;
    VK_CLEAR: Result := rs_clear;
    VK_RETURN: Result := rs_enter;
    VK_PAUSE: Result := rs_pause;
    VK_CAPITAL: Result := rs_caps_lock;
    VK_ESCAPE: Result := rs_esc;
    VK_SPACE: Result := rs_space_bar;
    VK_PRIOR: Result := rs_page_up;
    VK_NEXT: Result := rs_page_down;
    VK_END: Result := rs_end;
    VK_HOME: Result := rs_home;
    VK_LEFT: Result := rs_left_arrow;
    VK_UP: Result := rs_up_arrow;
    VK_RIGHT: Result := rs_right_arrow;
    VK_DOWN: Result := rs_down_arrow;
    VK_SELECT: Result := rs_select;
    VK_PRINT: Result := rs_print;
    VK_EXECUTE: Result := rs_execute;
    VK_SNAPSHOT: Result := rs_print_screen;
    VK_INSERT: Result := rs_insert;
    VK_DELETE: Result := rs_delete_key;
    VK_HELP: Result := rsHelp;
    VK_LWIN: Result := rs_left_windows_key;
    VK_RWIN: Result := rs_right_windows_key;
    VK_APPS: Result := rs_applications_key;
    VK_NUMPAD0: Result := rs_numeric + ' 0';
    VK_NUMPAD1: Result := rs_numeric + ' 1';
    VK_NUMPAD2: Result := rs_numeric + ' 2';
    VK_NUMPAD3: Result := rs_numeric + ' 3';
    VK_NUMPAD4: Result := rs_numeric + ' 4';
    VK_NUMPAD5: Result := rs_numeric + ' 5';
    VK_NUMPAD6: Result := rs_numeric + ' 6';
    VK_NUMPAD7: Result := rs_numeric + ' 7';
    VK_NUMPAD8: Result := rs_numeric + ' 8';
    VK_NUMPAD9: Result := rs_numeric + ' 9';
    VK_MULTIPLY: Result := rs_numeric + ' *';
    VK_ADD: Result := rs_numeric + ' +';
    VK_SEPARATOR: Result := rs_numeric + ' ' + rs_separator;
    VK_SUBTRACT: Result := rs_numeric + ' -';
    VK_DECIMAL: Result := rs_numeric + ' .';
    VK_DIVIDE: Result := rs_numeric + ' /';
    VK_F1: Result := 'F1';
    VK_F2: Result := 'F2';
    VK_F3: Result := 'F3';
    VK_F4: Result := 'F4';
    VK_F5: Result := 'F5';
    VK_F6: Result := 'F6';
    VK_F7: Result := 'F7';
    VK_F8: Result := 'F8';
    VK_F9: Result := 'F9';
    VK_F10: Result := 'F10';
    VK_F11: Result := 'F11';
    VK_F12: Result := 'F12';
    VK_F13: Result := 'F13';
    VK_F14: Result := 'F14';
    VK_F15: Result := 'F15';
    VK_F16: Result := 'F16';
    VK_F17: Result := 'F17';
    VK_F18: Result := 'F18';
    VK_F19: Result := 'F19';
    VK_F20: Result := 'F20';
    VK_F21: Result := 'F21';
    VK_F22: Result := 'F22';
    VK_F23: Result := 'F23';
    VK_F24: Result := 'F24';
    VK_NUMLOCK: Result := rs_num_lock;
    VK_SCROLL: Result := rs_scroll_lock;
    48..57: Result := chr(key);
    65..90: Result := chr(key);
    else
      Result := '#' + IntToStr(key);
  end;

end;

procedure decimal(var key: char);
begin
end;

procedure hexadecimal(var key: char);
begin
end;

function byte_string_to_text(s: string; hex: boolean): string;
var
  temp: tbytes;
  i, j: integer;
begin
  convert_string_to_bytes(s, hex, temp);
  Result := '';

  for i := 0 to length(temp) - 1 do
    if temp[i] > $13 then
      Result := Result + chr(temp[i]);
end;

function byte_string_to_double(s: string; hex: boolean): double;
var
  temp: tbytes;
  temp2: double;
  p: ^byte;
  i, j: integer;
begin
  convert_string_to_bytes(s, hex, temp);
  p := @temp2;

  if length(temp) < 8 then
  begin
    j := length(temp);
    setlength(temp, 8);
    for i := j to 7 do
      temp[i] := 0;
  end;

  for i := 0 to length(temp) - 1 do
  begin
    if temp[i] = -1 then temp[i] := 0;

    p^ := byte(temp[i]);
    Inc(p);
  end;

  Result := temp2;
end;

function byte_string_to_single(s: string; hex: boolean): single;
var
  temp: tbytes;
  temp2: single;
  p: ^byte;
  i, j: integer;
begin
  convert_string_to_bytes(s, hex, temp);
  p := @temp2;

  if length(temp) < 4 then
  begin
    j := length(temp);
    setlength(temp, 4);
    for i := j to 3 do
      temp[i] := 0;
  end;

  for i := 0 to length(temp) - 1 do
  begin
    if temp[i] = -1 then temp[i] := 0;

    p^ := byte(temp[i]);
    Inc(p);
  end;

  Result := temp2;
end;

function byte_string_to_int(s: string; hex: boolean): int64;
var
  temp: tbytes;
  i: integer;
  power: integer;
begin
  convert_string_to_bytes(s, hex, temp);
  power := 0;
  Result := 0;

  for i := 0 to length(temp) - 1 do
  begin
    Result := Result + (temp[i] * trunc(Math.power(256, power)));
    Inc(power);
  end;
end;

function var_to_bytes(v: pointer; size: integer): string;
var
  p: ^byte;
  j, k: integer;
  res: array of string;
begin
  Result := '';
  p := v;

  setlength(res, size);

  for k := 0 to size - 1 do
  begin
    res[k] := inttohex(p^, 2);
    Inc(p);
  end;

  j := size;
  for k := size - 1 to 1 do
    if res[k] = '00' then Dec(j);

  for k := 0 to j - 1 do
    Result := Result + res[k] + ' ';

  Result := copy(Result, 1, length(Result) - 1);
end;

function eflags_set_cf(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 0)) or (Value shl 0);
end;

function eflags_set_pf(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 2)) or (Value shl 2);
end;

function eflags_set_af(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 4)) or (Value shl 4);
end;

function eflags_set_zf(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 6)) or (Value shl 6);
end;

function eflags_set_sf(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 7)) or (Value shl 7);
end;

function eflags_set_tf(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 8)) or (Value shl 8);
end;

function eflags_set_if(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 9)) or (Value shl 9);
end;

function eflags_set_df(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 10)) or (Value shl 10);
end;

function eflags_set_of(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 11)) or (Value shl 11);
end;

function eflags_set_iopl(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (3 shl 12)) or (Value shl 12);
end;

function eflags_set_nt(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 14)) or (Value shl 14);
end;

function eflags_set_rf(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 16)) or (Value shl 16);
end;

function eflags_set_vm(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 17)) or (Value shl 17);
end;

function eflags_set_ac(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 18)) or (Value shl 18);
end;

function eflags_set_vif(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 19)) or (Value shl 19);
end;

function eflags_set_vip(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 20)) or (Value shl 20);
end;

function eflags_set_id(flagvalue: dword; Value: integer): DWORD;
begin
  Result := flagvalue and (not (1 shl 21)) or (Value shl 21);
end;

function get_page_base(address: ptruint): ptruint; inline;
begin
  Result := address and qword($fffffffffffff000);
end;

function AvailMem: SIZE_T;
  {$IFDEF windows}
var x: _MEMORYSTATUS;
  {$ENDIF}
begin
  {$IFDEF windows}
  x.dwLength:=sizeof(x);
  GlobalMemoryStatus(x);

  if x.dwAvailVirtual>(x.dwAvailPhys+x.dwAvailPageFile) then
    result:=x.dwAvailPhys+x.dwAvailPageFile
  else
    result:=x.dwAvailVirtual;
  {$else}
  Result := -1;
  {$ENDIF}

end;

procedure RemoveAddress(address: Dword; bit: byte; vartype: integer);
type
  bitaddress = record
    address: ptrUint;
    bit: dword;
  end;
var

  Addresses: array [1..number] of ptrUint;
  b_address: array [1..number] of BitAddress;
  Memory: array [1..8 * number] of byte;
  i, j: integer;

  str: pchar;

  found: boolean;
  check, check2: integer;
  new_memory_file, new_address_file, memory_file, address_file: file;
begin
  assignfile(memory_file, debloat_engine_dir + 'Memory.TMP');
  assignfile(address_file, debloat_engine_dir + 'Addresses.TMP');
  reset(memory_file, 1);
  reset(address_file, 1);

  assignfile(new_memory_file, debloat_engine_dir + 'Memory2.TMP');
  assignfile(new_address_file, debloat_engine_dir + 'Address2.TMP');
  rewrite(new_memory_file, 1);
  rewrite(new_address_file, 1);

  blockread(address_file, memory, 7, check);
  blockwrite(new_address_file, memory, 7, check);

  found := False;
  i := 0;

  if vartype = 7 then
  begin
    i := filesize(memory_file);

    getmem(str, i + 1);
    blockread(memory_file, pointer(str)^, i, check);
    str[i] := chr(0);
    blockwrite(new_memory_file, pointer(str)^, i, check);

    check := sizeof(pointer) * number;
    while (check = sizeof(pointer) * number) do
    begin
      blockread(address_file, addresses, sizeof(pointer) * number, check);
      i := 0;
      j := 0;
      while (i < check div sizeof(pointer)) do
      begin
        Inc(i);
        if addresses[i] <> address then
          blockwrite(new_address_file, addresses[i], sizeof(pointer), check2);
      end;
    end;
  end
  else
  if vartype <> 5 then
  begin
    check := sizeof(pointer) * number;
    while ((not found) and (check = sizeof(pointer) * number)) do
    begin
      blockread(address_file, addresses, sizeof(pointer) * number, check);
      i := 0;
      while (not found) and (i < (check div sizeof(pointer))) do
      begin
        Inc(i);
        if addresses[i] = address then
        begin
          found := True;
          break;
        end;
      end;

      if not found then
      begin
        blockwrite(new_address_file, addresses, sizeof(pointer) * number, check2);
        case vartype of
          0: begin
            blockread(memory_file, memory, number, check2);
            blockwrite(new_memory_file, memory, check2, check2);
          end;

          1: begin
            blockread(memory_file, memory, 2 * number, check2);
            blockwrite(new_memory_file, memory, check2, check2);
          end;

          2: begin
            blockread(memory_file, memory, 4 * number, check2);
            blockwrite(new_memory_file, memory, check2, check2);
          end;

          3: begin
            blockread(memory_file, memory, 4 * number, check2);
            blockwrite(new_memory_file, memory, check2, check2);
          end;

          4: begin
            blockread(memory_file, memory, 8 * number, check2);
            blockwrite(new_memory_file, memory, check2, check2);
          end;

          6: begin
            blockread(memory_file, memory, 8 * number, check2);
            blockwrite(new_memory_file, memory, check2, check2);
          end;

        end;
      end;
    end;

    if found then
    begin
      for j := i to number - 1 do
        addresses[j] := addresses[j + 1];

      blockwrite(new_address_file, addresses, check - sizeof(pointer), check2);

      case vartype of
        0: begin
          blockread(memory_file, memory, number, check2);
          for j := i to number - 1 do memory[j] := memory[j + 1];
          blockwrite(new_memory_file, memory, check2 - 1, check2);
        end;

        1: begin
          blockread(memory_file, memory, 2 * number, check2);
          for j := i to number - 4 do
          begin
            memory[j] := memory[j + 2];
            memory[j + 1] := memory[j + 3];
          end;
          blockwrite(new_memory_file, memory, check2 - 2, check2);
        end;

        2: begin
          blockread(memory_file, memory, 4 * number, check2);
          for j := i to number - 8 do
          begin
            memory[j] := memory[j + 4];
            memory[j + 1] := memory[j + 5];
            memory[j + 2] := memory[j + 6];
            memory[j + 3] := memory[j + 7];
          end;

          blockwrite(new_memory_file, memory, check2 - 4, check2);
        end;

        3: begin
          blockread(memory_file, memory, 4 * number, check2);
          for j := i to number - 8 do
          begin
            memory[j] := memory[j + 4];
            memory[j + 1] := memory[j + 5];
            memory[j + 2] := memory[j + 6];
            memory[j + 3] := memory[j + 7];
          end;
          blockwrite(new_memory_file, memory, check2 - 4, check2);
        end;

        4: begin
          blockread(memory_file, memory, 8 * number, check2);
          for j := i to number - 16 do
          begin
            memory[j] := memory[j + 8];
            memory[j + 1] := memory[j + 9];
            memory[j + 2] := memory[j + 10];
            memory[j + 3] := memory[j + 11];
            memory[j + 4] := memory[j + 12];
            memory[j + 5] := memory[j + 13];
            memory[j + 6] := memory[j + 14];
            memory[j + 7] := memory[j + 15];
          end;
          blockwrite(new_memory_file, memory, check2 - 8, check2);
        end;

        6: begin
          blockread(memory_file, memory, 8 * number, check2);
          for j := i to number - 16 do
          begin
            memory[j] := memory[j + 8];
            memory[j + 1] := memory[j + 9];
            memory[j + 2] := memory[j + 10];
            memory[j + 3] := memory[j + 11];
            memory[j + 4] := memory[j + 12];
            memory[j + 5] := memory[j + 13];
            memory[j + 6] := memory[j + 14];
            memory[j + 7] := memory[j + 15];
          end;
          blockwrite(new_memory_file, memory, check2 - 8, check2);
        end;

      end;

      check := sizeof(pointer) * number;
      while (check = sizeof(pointer) * number) do
      begin
        blockread(address_file, addresses, sizeof(pointer) * number, check);
        blockwrite(new_address_file, addresses, check, check);
      end;

      check := sizeof(pointer) * number;
      while (check = sizeof(pointer) * number) do
      begin
        blockread(memory_file, addresses, sizeof(pointer) * number, check);
        blockwrite(new_address_file, addresses, check, check);
      end;
    end;

  end;

  closefile(memory_file);
  closefile(address_file);
  closefile(new_memory_file);
  closefile(new_address_file);

  deletefile(debloat_engine_dir + 'Memory.UNDO');
  deletefile(debloat_engine_dir + 'Addresses.UNDO');
  renamefile(debloat_engine_dir + 'Memory.tmp', debloat_engine_dir + 'Memory.UNDO');
  renamefile(debloat_engine_dir + 'Addresses.tmp', debloat_engine_dir + 'Addresses.UNDO');
  renamefile(debloat_engine_dir + 'Memory2.tmp', debloat_engine_dir + 'Memory.TMP');
  Renamefile(debloat_engine_dir + 'Address2.TMP', debloat_engine_dir + 'Addresses.TMP');

end;

procedure Open_Process;
const

  STEALTH_RIGHTS = PROCESS_VM_READ or PROCESS_VM_WRITE or PROCESS_VM_OPERATION or
    PROCESS_QUERY_LIMITED_INFORMATION;
begin
  {$ifndef netclient}
  if anormal_stealth_mode then
    ProcessHandler.ProcessHandle := NewKernelHandler.OpenProcess(STEALTH_RIGHTS, False, ProcessID)
  else
    ProcessHandler.ProcessHandle :=
      NewKernelHandler.OpenProcess(ifthen(GetSystemType <= 6, $1f0fff, process_all_access),
      False, ProcessID);
  le := GetLastError;
  {$endif}
end;

function get_user_name_from_pid(ProcessId: DWORD): string;

  {$IFDEF windows}
type
  PTOKEN_USER = ^TOKEN_USER;
var
  hToken: THandle;
  cbBuf: cardinal;
  pUser: PTOKEN_USER=nil;
  snu: SID_NAME_USE;
  ProcessHandle: THandle;
  user_size: DWORD=0;
  domain_size: DWORD=0;
  bSuccess: boolean;

  user, domain: string;
  {$ENDIF}
begin
  Result := '';
  {$ifdef darwin}
  result:=GetEnvironmentVariable('USER');
  if result='' then
    result:=GetEnvironmentVariable('USERNAME');
  {$endif}

  {$IFDEF windows}
  pUser:=nil;
  ProcessHandle := OpenProcess(PROCESS_QUERY_INFORMATION, False, ProcessId);
  if ProcessHandle <> 0 then
  begin
    if OpenProcessToken(ProcessHandle, TOKEN_QUERY, hToken) then
    begin
      bSuccess := GetTokenInformation(hToken, TokenUser, nil, 0, cbBuf);
      while (not bSuccess) and (GetLastError = ERROR_INSUFFICIENT_BUFFER) do
      begin
        ReallocMem(pUser, cbBuf);
        bSuccess := GetTokenInformation(hToken, TokenUser, pUser, cbBuf, cbBuf);
      end;
      CloseHandle(hToken);
      if not bSuccess then Exit;

      LookupAccountSid(nil, pUser^.User.Sid, nil, user_size, nil, domain_size, snu);
      if (user_size <> 0) and (domain_size <> 0) then
      begin
        SetLength(User, user_size);
        SetLength(Domain, domain_size);
        if LookupAccountSid(nil, pUser^.User.Sid, PChar(User), user_size,
          PChar(Domain), domain_size, snu) then
        begin
          User := StrPas(PChar(User));
          Domain := StrPas(PChar(Domain));

          result:=user;
        end;
      end;

    end;
    CloseHandle(ProcessHandle);
  end;

  if puser<>nil then
    FreeMemandnil(pUser);
  {$ENDIF}
end;

procedure get_module_list(ModuleList: TStrings; with_system_modules: boolean);
var
  ths: thandle;
  me32: MODULEENTRY32;
  x: pchar;
  moduledata: tmoduledata;
  i: integer;
  already_in_the_list: boolean;
begin
  clean_module_list(ModuleList);

  ths := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE or TH32CS_SNAPMODULE32, processid);
  if ths <> 0 then
  begin
    try
      zeromemory(@me32, sizeof(me32));
      me32.dwSize := sizeof(me32);
      if module32first(ths, me32) then
        repeat
          x := @me32.szModule[0];

          if (with_system_modules) or
            (not symhandler.in_system_module(ptrUint(me32.modBaseAddr))) then
          begin
            already_in_the_list := False;
            for i := 0 to ModuleList.Count - 1 do
            begin
              moduledata := tmoduledata(ModuleList.objects[i]);
              if moduledata.moduleaddress = ptrUint(me32.modBaseAddr) then
              begin
                already_in_the_list := True;
                break;
              end;
            end;

            if not already_in_the_list then
            begin
              moduledata := tmoduledata.Create;
              moduledata.moduleaddress := ptrUint(me32.modBaseAddr);
              moduledata.modulesize := me32.modBaseSize;

              ModuleList.AddObject(x, moduledata);
            end;
          end;
        until not module32next(ths, me32);

    finally
      closehandle(ths);
    end;
  end;
end;

procedure clean_module_list(ModuleList: TStrings);
var
  i: integer;
begin
  for i := 0 to ModuleList.Count - 1 do
    if ModuleList.Objects[i] <> nil then
    begin
      tmoduledata(ModuleList.Objects[i]).Free;
      ModuleList.Objects[i] := nil;
    end;

  ModuleList.Clear;
end;

procedure get_thread_list(threadlist: TStrings);
var
  ths: THandle;
  te32: THREADENTRY32;
begin
  threadlist.Clear;
  ths := CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, processid);
  te32.dwSize := sizeof(te32);
  if Thread32First(ths, te32) then
    repeat
      if te32.th32OwnerProcessID = processid then
        threadlist.AddObject(inttohex(te32.th32ThreadID, 1), TObject(te32.th32ThreadID));

    until not Thread32next(ths, te32);

  closehandle(ths);
end;

function get_base_parent_from_window_handle(winhandle: HWnd): HWND;
var
  last: hwnd;
  i: integer;

  lastwithcaption: hwnd;
  lastcaption: string;

  test: hwnd;
begin
  {$IFDEF windows}
  i:=0;
  while (winhandle<>0) and (i<10000) do
  begin
    last:=winhandle;

    if GetWindowTextLength(last)>0 then
      lastwithcaption:=last;

    winhandle:=getwindow(winhandle, GW_OWNER);
    inc(i);
  end;

  result:=last;
  {$else}
  Result := 0;
  {$ENDIF}

end;

{$IFDEF windows}
function SendMessageTimeout(hWnd: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM; fuFlags, uTimeout: UINT; var lpdwResult: ptruint): LRESULT; stdcall; external 'user32' name 'SendMessageTimeoutA';
{$ENDIF}

procedure get_window_list2(ProcessList: TStrings; show_invisible: boolean = True);
{$IFDEF windows}
type
  t_base_handle_map_entry=record
    entrynr: integer;
    basenr: integer;
  end;

var previouswinhandle, winhandle: Hwnd;
    winprocess: Dword;
    temp: Pchar;
    wintitle: string;

    x: tstringlist;
    i,j:integer;

    process_list_info: p_process_list_info;
    tempptruint: ptruint;

    basehandle: hwnd;
    basehandlelist: TMap;

    basehandlemapentry: t_base_handle_map_entry;

    pidlist: TMap;
    arrayid: integer;
    path,s: string;
    hi: HIcon;

  pl: array of record
    pid: dword;
    windowbases: array of record
      pi:p_process_list_info;
      s: string;
    end;
  end;
  plpos: integer;
  snap_handle: THandle=INVALID_HANDLE_VALUE;
  lppe: NewKernelHandler.TProcessEntry32;

  found :boolean;
{$ENDIF}
begin
  {$IFDEF windows}

  setlength(pl,128);
  plpos:=0;

  zeromemory(@lppe,sizeof(lppe));
  lppe.dwSize:=sizeof(lppe);
  snap_handle:=CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0);
  if Process32First(snap_handle, lppe) then
  repeat
    pl[plpos].pid:=lppe.th32ProcessID;
    inc(plpos);
    if plpos>=length(pl) then setlength(pl,length(pl)*2);
  until not process32next(snap_handle, lppe);

  basehandlelist:=TMap.create(ituPtrSize, sizeof(t_base_handle_map_entry));
  pidlist:=TMap.Create(ituPtrSize,sizeof(integer));
  arrayid:=0;

  getmem(temp,101);
  try
    x:=tstringlist.Create;

    for i:=0 to processlist.count-1 do
      if processlist.Objects[i]<>nil then
      begin
        process_list_info:=p_process_list_info(processlist.Objects[i]);
        if (process_list_info.process_icon<>0) and (process_list_info.process_icon<>HWND(-1)) then
        begin
          if process_list_info^.processID<>GetCurrentProcessId then
            DestroyIcon(process_list_info^.process_icon);
        end;

        freememandnil(process_list_info);
      end;
    processlist.clear;

    winhandle:=getwindow(getforegroundwindow,GW_HWNDFIRST);

    i:=0;
    while (winhandle<>0) and (i<10000) do
    begin
      if IsWindowVisible(winhandle) then
      begin
        GetWindowThreadProcessId(winhandle,addr(winprocess));

        arrayid:=-1;
        if not pidlist.GetData(winprocess, arrayid) then
        begin
          for j:=0 to plpos-1 do
            if pl[j].pid=winprocess then
            begin
              arrayid:=j;
              pidlist.Add(winprocess, arrayid);
            end;
        end;

        if arrayid<>-1 then
        begin
          basehandle:=get_base_parent_from_window_handle(winhandle);

          temp[0]:=#0;
          getwindowtext(basehandle,temp,100);
          temp[100]:=#0;
          wintitle:=WinCPToUTF8(temp);

          if ((not processes_current_user_only) or (get_user_name_from_pid(winprocess)=username)) and (length(wintitle)>0) then
          begin
            if not basehandlelist.GetData(basehandle,basehandlemapentry) then
            begin

              getmem(process_list_info,sizeof(t_process_list_info));
              process_list_info.processID:=winprocess;
              process_list_info.process_icon:=0;

              process_list_info.winhandle:=basehandle;

              found:=false;
              for j:=0 to length(pl[arrayid].windowbases)-1 do
                if pl[arrayid].windowbases[j].s=wintitle then
                begin
                  found:=true;
                  break;
                end;

              if not found then
              begin

                j:=length(pl[arrayid].windowbases);
                setlength(pl[arrayid].windowbases, j+1);

                pl[arrayid].windowbases[j].pi:=process_list_info;
                pl[arrayid].windowbases[j].s:=wintitle;

                basehandlemapentry.entrynr:=arrayid;
                basehandlemapentry.basenr:=j;
                basehandlelist.Add(basehandle, basehandlemapentry);
              end;
            end;

          end;
        end;
      end;

      previouswinhandle:=winhandle;
      winhandle:=getwindow(winhandle,GW_HWNDNEXT);

      if winhandle=previouswinhandle then break;

      inc(i);
    end;

    for i:=0 to plpos-1 do
    begin
      for j:=0 to length(pl[i].windowbases)-1 do
        x.AddObject(IntTohex(pl[i].pid,8)+'-'+pl[i].windowbases[j].s,TObject(pl[i].windowbases[j].pi));
    end;

    processlist.Assign(x);
  finally
    freememandnil(temp);
    freememandnil(pidlist);
    freememandnil(basehandlelist);
    setlength(pl,0);

    if snap_handle<>INVALID_HANDLE_VALUE then
      closehandle(snap_handle);
  end;
  {$else}
  processlist.Clear;
  {$ENDIF}
end;

procedure GetWindowList(ProcessList: TStrings; show_invisible: boolean = True);
var
  previouswinhandle, winhandle: Hwnd;
  winprocess: Dword;
  temp: pchar;
  wintitle: string;

  x: TStringList;
  i, j: integer;

  {$IFDEF WINDOWS}
    process_list_info: p_process_list_info;
  {$ENDIF}
  tempptruint: ptruint;
begin
  {$IFDEF windows}
  getmem(temp,101);
  try
    x:=tstringlist.Create;

    for i:=0 to processlist.count-1 do
      if processlist.Objects[i]<>nil then
      begin
        process_list_info:=p_process_list_info(processlist.Objects[i]);
        if process_list_info.process_icon>0 then
        begin
          if process_list_info^.processID<>GetCurrentProcessId then
            DestroyIcon(process_list_info^.process_icon);
          process_list_info.process_icon:=0;
        end;

        freemem(process_list_info);
        process_list_info:=nil;
      end;
    processlist.clear;

    winhandle:=getwindow(getforegroundwindow,GW_HWNDFIRST);

    i:=0;
    while (winhandle<>0) and (i<10000) do
    begin

      if show_invisible or IsWindowVisible(winhandle) then
      begin
        GetWindowThreadProcessId(winhandle,addr(winprocess));
        temp[0]:=#0;
        getwindowtext(winhandle,temp,100);
        temp[100]:=#0;
        wintitle:=WinCPToUTF8(temp);

        if ((not processes_current_user_only) or (get_user_name_from_pid(winprocess)=username)) and (length(wintitle)>0) then
        begin
          getmem(process_list_info,sizeof(t_process_list_info));
          process_list_info.processID:=winprocess;
          process_list_info.winhandle:=winhandle;
          process_list_info.process_icon:=0;
          x.AddObject(IntTohex(winprocess,8)+'-'+wintitle,TObject(process_list_info));
        end;
      end;

      previouswinhandle:=winhandle;
      winhandle:=getwindow(winhandle,GW_HWNDNEXT);

      if winhandle=previouswinhandle then break;

      inc(i);
    end;

    x.Sort;
    processlist.Assign(x);
  finally
    freemem(temp);
    temp:=nil;
  end;
  {$else}
  processlist.Clear;
  {$ENDIF}
end;

procedure GetWindowList(process_list_box: TListBox; show_invisible: boolean = True);
begin
  GetWindowList(process_list_box.Items, show_invisible);
end;

function get_c_edir: string;
  {$IFDEF windows}
var
  PIDL: PItemIDList;
  Path: LPSTR;
  a_malloc: IMalloc;
  {$ENDIF}
begin
  debloat_engine_dir := ExtractFilePath(application.ExeName);
  Result := debloat_engine_dir;

  {$IFDEF windows}

  Path := StrAlloc(MAX_PATH);
  SHGetSpecialFolderLocation(0, CSIDL_PERSONAL, PIDL);
  if SHGetPathFromIDList(PIDL, Path) then
    tables_dir := WinCPToUTF8(Path)+'\'+str_my_cheat_tables;
  SHGetMalloc(a_malloc);
  a_malloc.Free(PIDL);
  StrDispose(Path);

  if not DirectoryExists(tables_dir) then
  {$ENDIF}
  tables_dir := '';

end;

function get_win_dir: string;
var
  x: pchar;
begin
  Result := '';
  {$IFDEF windows}
  getmem(x,200);
  if GetWindowsDirectory(x,200)>0 then
  begin
    result:=x;
    WindowsDir:=x;
  end;
  freemem(x);
  x:=nil;
  {$ENDIF}
end;

procedure Shutdown;
begin
  deletefile(debloat_engine_dir + 'Memory.TMP');
  deletefile(debloat_engine_dir + 'Addresses.TMP');
  deletefile(debloat_engine_dir + 'Memory.UNDO');
  deletefile(debloat_engine_dir + 'Addresses.UNDO');
  freemem(memory);
  memory := nil;

end;

function rewritedata(processhandle: thandle; address: ptrUint; buffer: pointer;
  var size: dword): boolean;
var
  original, a: dword;
  s: PtrUInt;
  v: boolean;
begin
  Result := False;

  if system_supports_writable_executable_memory or skip_virtual_protect_ex then
  begin
    v := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
      pointer(address), size, PAGE_EXECUTE_READWRITE, original);
    Result := writeprocessmemory(processhandle, pointer(address), buffer, size, s);
    size := s;
    if v then
      VirtualProtectEx(processhandle, pointer(address), size, original, a);
  end
  else
  begin
    if (current_debugger_interface is tgdb_server_debugger_interface) then
      tgdb_server_debugger_interface(current_debugger_interface).suspend_process
    else
      ntsuspendProcess(processhandle);

    v := VirtualProtectEx(processhandle, pointer(address), size, PAGE_READWRITE, original);
    if v then
    begin
      if (current_debugger_interface is tgdb_server_debugger_interface) and
        gdb_write_process_memory_code_only then
        tgdb_server_debugger_interface(current_debugger_interface).writeBytes(address, buffer, size)
      else
        Result := writeprocessmemory(processhandle, pointer(address), buffer, size, s);

      Result := Result or VirtualProtectEx(processhandle, pointer(address), size, original, a);
    end;

    if (current_debugger_interface is tgdb_server_debugger_interface) then
      tgdb_server_debugger_interface(current_debugger_interface).resume_process
    else
      ntresumeProcess(processhandle);
  end;
end;

function rewritecode(processhandle: thandle; address: ptrUint; buffer: pointer;
  var size: dword; force: boolean = False): boolean;
var
  init: dword;
  bytesleft: dword;
  chunk: dword;
begin
  if force then
  begin
    Result := True;

    bytesleft := size;
    size := 0;
    init := 4096 - (address and $fff);
    init := min(init, bytesleft);
    chunk := init;
    if not rewritedata(processhandle, address, buffer, init) then
      Result := False;

    size := size + init;

    address := address + chunk;
    ptruint(buffer) := ptruint(buffer) + chunk;

    Dec(bytesleft, chunk);

    while (bytesleft > 0) do
    begin
      chunk := 4096;
      if not rewritedata(processhandle, address, buffer, chunk) then
        Result := False;

      size := size + chunk;
      address := address + 4096;
      ptruint(buffer) := ptruint(buffer) + 4096;
    end;

  end
  else
  begin
    Result := rewritedata(processhandle, address, buffer, size);

    {$IFDEF windows}
    FlushInstructionCache(processhandle,pointer(address),size);
  {$ENDIF}
  end;

end;

function has_hyperthreading: boolean;
  {$IFDEF windows}
type p_system_logical_processor_information_array=array [0..0] of TSystemLogicalProcessorInformation;
  {$endif}
var
  a, b, c, d: dword;

  {$IFDEF windows}
  l: PSystemLogicalProcessorInformation;
  la: p_system_logical_processor_information_array absolute l;
  {$ENDIF}
  needed: dword;

  succeed: boolean;
begin
  Result := False;
  succeed := False;
  {$ifdef darwinarm64}
  exit(false);
  {$else}

  {$IFDEF windows}
 needed:=0;
  l:=nil;
  GetLogicalProcessorInformation(@l, @needed);

  if needed>0 then
  begin
    getmem(l, needed);
    try
      ZeroMemory(l, needed);
      if GetLogicalProcessorInformation(l, @needed)then
      begin
        if l.Relationship=RelationProcessorCore then
          result:=get_bit_count(l.ProcessorMask)>1;

        exit;
      end;
    finally
      freemem(l);
      l:=nil;
    end;
  end;
  {$ENDIF}

  if not succeed then
  begin

    {$ifdef cpu64}
    asm
      push rax
      push rbx
      push rcx
      push rdx
      mov rax,0
      cpuid
      mov a,eax
      mov b,ebx
      mov c,ecx
      mov d,edx
      pop rdx
      pop rcx
      pop rbx
      pop rax
    end;
    {$else}
    asm
      PUSHAD
      MOV EAX,0
      CPUID
      MOV a,EAX
      MOV b,EBX
      MOV c,ECX
      MOV d,EDX
      POPAD
    end;
    {$endif}

    if (b = $756e6547) and (d = $49656e69) and (c = $6c65746e) then
    begin

      {$ifdef cpu64}
      asm
        push rax
        push rbx
        push rcx
        push rdx
        mov rax,1
        cpuid
        mov a,eax
        mov b,ebx
        mov c,ecx
        mov d,edx
        pop rdx
        pop rcx
        pop rbx
        pop rax
      end;
      {$else}
      asm
        PUSHAD
        MOV EAX,1
        CPUID
        MOV a,EAX
        MOV b,EBX
        MOV c,ECX
        MOV d,EDX
        POPAD
      end;
      {$endif}

      if ((d shr 28) and 1) = 1 then
      begin
        Result := True;
      end;
    end;

  end;
  {$endif}

end;

var
  _CPUCOUNT: integer{$ifdef NOTMULTITHREADED}=1{$endif};

function GetCPUCount: integer;
var
  PA, SA: DWORD_PTR;
begin
  if _CPUCOUNT = 0 then
  begin

    {$IFDEF windows}

    GetProcessAffinityMask(getcurrentprocess,PA,SA);

    _CPUCOUNT:=get_bit_count(pa);

    if _CPUCOUNT=0 then _CPUCOUNT:=1;
    {$else}
    _CPUCOUNT := cpucount;

    if Result = 1 then
    begin

      {$ifdef darwin}
      _CPUCOUNT:=macport.getCPUCount;
      {$endif}

    end;
    {$ENDIF}
  end;

  exit(_CPUCOUNT);
end;

function load_form_position(form: Tcustomform; var x: t_window_pos_array): boolean;
var
  reg: tregistry;
  s: string;
  buf: PIntegerArray;
  i: integer;
  r: trect;
  m: TMonitor;
begin
  Result := False;

  buf := nil;
  try
    reg := tregistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
      begin
        if reg.valueexists('Save window positions') then
          if not reg.readbool('Save window positions') then exit;
      end;

      if Reg.OpenKey('\Software\' + strDebloatEngine + '\Window Positions ' + IntToStr(
        screen.PixelsPerInch), False) or Reg.OpenKey('\Software\' + strDebloatEngine +
        '\Window Positions', False) then
      begin
        s := form.Name;
        s := s + rs_position;

        if reg.ValueExists(s) then
        begin
          i := reg.GetDataSize(s);
          setlength(x, (i div 4) - 4);

          getmem(buf, i);

          {$ifdef windows}
          reg.ReadBinaryData(s,buf[0],i);
          {$else}
          HexToBin(PChar(reg.ReadString(s)), PChar(@buf[0]), i);
          {$endif}

          form.position := poDesigned;
          form.top := buf[0];
          form.Left := buf[1];
          form.Width := buf[2];
          form.Height := buf[3];

          r.top := buf[0];
          r.Left := buf[1];
          r.Right := buf[2] + buf[1];
          r.Bottom := buf[3] + buf[0];

          m := screen.MonitorFromRect(r, mdNull);
          if m = nil then
          begin
            m := screen.MonitorFromRect(r);

            if form.top < m.WorkareaRect.Top then form.top := m.WorkareaRect.Top;
            if form.left < m.WorkareaRect.Left then form.left := m.WorkareaRect.Left;

            if form.Top > m.WorkareaRect.Bottom - form.Height then
              form.top := m.WorkareaRect.Bottom - form.Height;
            if form.Left > m.WorkareaRect.Right - form.Width then
              form.left := m.WorkareaRect.Right - form.Width;
          end;

          for i := 0 to length(x) - 1 do
            x[i] := buf[4 + i];

          Result := True;
        end;
      end;
    finally
      if buf <> nil then
        freememandnil(buf);

      reg.Free;
    end;

  except
  end;
end;

procedure SaveFormPosition(form: Tcustomform; const extra: array of integer);
var
  reg: tregistry = nil;
  buf: tmemorystream = nil;
  temp: integer;
  i: integer;
  s: string;
  hs: pchar;
begin

  if form.WindowState = wsNormal then
  begin

    reg := tregistry.Create;

    try
      Reg.RootKey := HKEY_CURRENT_USER;

      if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
      begin
        if reg.valueexists('Save window positions') then
          if not reg.readbool('Save window positions') then
          begin
            FreeAndNil(reg);

            for i := 0 to length(extra) - 1 do
            begin
              if extra[i] = $cecece then
              begin
                asm
                  NOP
                end;
              end;
            end;

            exit;
          end;
      end;

      if Reg.OpenKey('\Software\' + strDebloatEngine + '\Window Positions ' + IntToStr(
        screen.PixelsPerInch), True) then
      begin

        buf := tmemorystream.Create;
        try
          temp := form.top;
          buf.Write(temp, sizeof(temp));

          temp := form.left;
          buf.Write(temp, sizeof(temp));

          temp := form.Width;
          buf.Write(temp, sizeof(temp));

          temp := form.Height;
          buf.Write(temp, sizeof(temp));

          for i := 0 to length(extra) - 1 do
            buf.Write(extra[i], sizeof(extra[i]));

          s := form.Name;
          s := s + rs_position;

          {$ifdef windows}
          reg.WriteBinaryData(s,buf.Memory^,buf.Size);
          {$else}
          reg.WriteString(s, bintohexs(buf.Memory^, buf.Size));
          {$endif}
        finally
          if buf <> nil then
            FreeAndNil(buf);
        end;
      end;
    finally
      if reg <> nil then
        FreeAndNil(reg);
    end;

  end;
end;

procedure SaveFormPosition(form: TCustomform); overload;
var
  extra: array of integer;
begin
  setlength(extra, 0);
  SaveFormPosition(form, extra);
end;

function load_form_position(form: TCustomform): boolean; overload;
var
  extra: array of integer;
begin
  Result := load_form_position(form, extra);
end;

function get_relative_file_path(filename: string): string;
begin
  Result := filename;
  if pos(uppercase(debloat_engine_dir), uppercase(filename)) = 1 then
    Result := '.\' + copy(filename, length(debloat_engine_dir) + 1, length(filename));
end;

function is_jump_or_call(address: ptrUint; var addresstojumpto: ptrUint): boolean;
var
  buf: array [0..31] of byte;
  actualread: PtrUInt;
  i, j: integer;
  st: string;

  dis: t_disassembler;
begin
  {$ifndef standalonetrainer}
  Result := False;

  dis := t_disassembler.Create;
  dis.showmodules := False;
  dis.showsymbols := False;
  dis.showsections := False;

  dis.dataOnly := True;
  try
    dis.disassemble(address, st);
    if dis.LastDisassembleData.isjump then
    begin
      if dis.LastDisassembleData.modrm_value_type = dvt_address then
      begin
        addresstojumpto := 0;

        Result := ReadProcessMemory(processhandle,
          pointer(dis.LastDisassembleData.modrm_value), @addresstojumpto,
          processhandler.pointersize, actualread);
      end
      else
      if dis.LastDisassembleData.parameter_value_type = dvt_address then
      begin
        addresstojumpto := dis.LastDisassembleData.parameterValue;
        Result := True;
      end;
    end;

  finally
    dis.Free;
  end;
  {$endif}

end;

function old_var_type_to_new_var_type(i: integer): t_variable_type;
begin
  Result := vt_dword;
  case i of
    0: Result := vt_byte;
    1: Result := vt_word;
    2: Result := vt_dword;
    3: Result := vt_single;
    4: Result := vt_double;
    5: Result := vt_binary;
    6: Result := vtQword;
    7: Result := vtString;
    8: Result := vt_byte_array;
    10: Result := vt_custom;
    255: Result := vt_auto_assembler;
  end;
end;

function variable_type_to_translated_string(variableType: t_variable_type): string;
begin
  case variabletype of
    vt_all: Result := rs_vt_all;
    vt_binary: Result := rs_vt_binary;
    vt_byte_array: Result := rs_vt_byte_array;
    vt_byte: Result := rs_vt_byte;
    vt_word: Result := rs_vt_word;
    vt_dword: Result := rs_vt_dword;
    vtQword: Result := rs_vt_qword;
    vt_single: Result := rs_vt_single;
    vt_double: Result := rs_vt_double;
    vtString: Result := rs_vt_string;
    vtUnicodeString: Result := rs_vt_unicode_string;
    vt_code_page_string: Result := rs_vt_code_page_string;
    vtPointer: Result := rs_vt_pointer;
    vt_auto_assembler: Result := rs_vt_auto_assembler;
    vt_custom: Result := rs_vt_custom;
    else
      Result := 'Error';
  end;
end;

function variable_type_to_string(variableType: t_variable_type): string;
begin

  case variabletype of
    vt_all: Result := 'All';
    vt_binary: Result := 'Binary';
    vt_byte_array: Result := 'Array of byte';
    vt_byte: Result := 'Byte';
    vt_word: Result := '2 Bytes';
    vt_dword: Result := '4 Bytes';
    vtQword: Result := '8 Bytes';
    vt_single: Result := 'Float';
    vt_double: Result := 'Double';
    vtString: Result := 'String';
    vtUnicodeString: Result := 'Unicode String';
    vtPointer: Result := 'Pointer';
    vt_auto_assembler: Result := 'Auto Assembler Script';
    vt_custom: Result := 'Custom';
    else
      Result := 'Error';
  end;
end;

function string_to_variable_type(s: string): t_variable_type;
begin
  Result := vt_byte;

  s := trim(lowercase(s));
  if s = 'all' then Result := vt_all
  else
  if s = 'binary' then Result := vt_binary
  else
  if s = 'array of byte' then Result := vt_byte_array
  else
  if s = 'byte' then  Result := vt_byte
  else
  if s = '2 bytes' then  Result := vt_word
  else
  if s = '4 bytes' then Result := vt_dword
  else
  if s = '8 bytes' then Result := vtQword
  else
  if s = 'float' then  Result := vt_single
  else
  if s = 'double' then Result := vt_double
  else
  if s = 'string' then  Result := vtString
  else
  if s = 'unicode string' then Result := vtUnicodeString
  else
  if s = 'pointer' then Result := vtPointer
  else
  if s = 'custom' then  Result := vt_custom
  else
  if s = 'grouped' then Result := vt_grouped
  else
  if s = 'auto assembler script' then Result := vt_auto_assembler;
end;

const
  HEAP_NO_SERIALIZE = $00000001;

const
  HEAP_GROWABLE = $00000002;

const
  HEAP_GENERATE_EXCEPTIONS = $00000004;

const
  HEAP_ZERO_MEMORY = $00000008;

const
  HEAP_REALLOC_IN_PLACE_ONLY = $00000010;

const
  HEAP_TAIL_CHECKING_ENABLED = $00000020;

const
  HEAP_FREE_CHECKING_ENABLED = $00000040;

const
  HEAP_DISABLE_COALESCE_ON_FREE = $00000080;

const
  HEAP_CREATE_ALIGN_16 = $00010000;

const
  HEAP_CREATE_ENABLE_TRACING = $00020000;

const
  HEAP_CREATE_ENABLE_EXECUTE = $00040000;

const
  HEAP_MAXIMUM_TAG = $0FFF;

const
  HEAP_PSEUDO_TAG_FLAG = $8000;

const
  HEAP_TAG_SHIFT = 18;

function heapflagstostring(heapflags: dword): string;
begin
  Result := '';
  if (heapflags and HEAP_NO_SERIALIZE) > 0 then Result := Result + 'HEAP_NO_SERIALIZE+';
  if (heapflags and HEAP_GROWABLE) > 0 then Result := Result + 'HEAP_GROWABLE+';
  if (heapflags and HEAP_GENERATE_EXCEPTIONS) > 0 then Result := 'HEAP_GENERATE_EXCEPTIONS+';
  if (heapflags and HEAP_ZERO_MEMORY) > 0 then Result := Result + 'HEAP_ZERO_MEMORY+';
  if (heapflags and HEAP_REALLOC_IN_PLACE_ONLY) > 0 then
    Result := Result + 'HEAP_REALLOC_IN_PLACE_ONLY+';
  if (heapflags and HEAP_TAIL_CHECKING_ENABLED) > 0 then
    Result := Result + 'HEAP_TAIL_CHECKING_ENABLED+';
  if (heapflags and HEAP_FREE_CHECKING_ENABLED) > 0 then
    Result := Result + 'HEAP_FREE_CHECKING_ENABLED+';
  if (heapflags and HEAP_DISABLE_COALESCE_ON_FREE) > 0 then
    Result := Result + 'HEAP_DISABLE_COALESCE_ON_FREE+';
  if (heapflags and HEAP_CREATE_ALIGN_16) > 0 then Result := Result + 'HEAP_CREATE_ALIGN_16+';
  if (heapflags and HEAP_CREATE_ENABLE_TRACING) > 0 then
    Result := Result + 'HEAP_CREATE_ENABLE_TRACING+';
  if (heapflags and HEAP_CREATE_ENABLE_EXECUTE) > 0 then
    Result := Result + 'HEAP_CREATE_ENABLE_EXECUTE+';
  if (heapflags and HEAP_PSEUDO_TAG_FLAG) > 0 then Result := Result + 'HEAP_PSEUDO_TAG_FLAG+';

  if length(Result) > 0 then
    Result := Copy(Result, 1, length(Result) - 1) + '(' + inttohex(heapflags, 1) + ')';
end;

function allocationtypetostring(alloctype: dword): string;
begin
  Result := '';
  if (alloctype and MEM_COMMIT) > 0 then Result := 'MEM_COMMIT+';
  if (alloctype and MEM_RESERVE) > 0 then Result := Result + 'MEM_RESERVE+';
  if (alloctype and MEM_RESET) > 0 then Result := Result + 'MEM_RESET+';
  if (alloctype and MEM_TOP_DOWN) > 0 then Result := Result + 'MEM_TOP_DOWN+';
  if (alloctype and $400000) > 0 then Result := Result + 'MEM_PHYSICAL+';
  if (alloctype and $20000000) > 0 then Result := Result + 'MEM_LARGE_PAGES+';

  if length(Result) > 0 then
    Result := Copy(Result, 1, length(Result) - 1) + '(' + inttohex(alloctype, 1) + ')';
end;

function allocation_protect_to_string(protect: dword): string;
begin
  Result := '';
  if (protect and PAGE_EXECUTE) = PAGE_EXECUTE then Result := 'PAGE_EXECUTE+';
  if (protect and PAGE_EXECUTE_READ) = PAGE_EXECUTE_READ then Result := Result + 'PAGE_EXECUTE_READ+';
  if (protect and PAGE_EXECUTE_READWRITE) = PAGE_EXECUTE_READWRITE then
    Result := Result + 'PAGE_EXECUTE_READWRITE+';
  if (protect and PAGE_EXECUTE_WRITECOPY) = PAGE_EXECUTE_WRITECOPY then
    Result := Result + 'PAGE_EXECUTE_WRITECOPY+';
  if (protect and PAGE_NOACCESS) = PAGE_NOACCESS then Result := Result + 'PAGE_NOACCESS+';
  if (protect and PAGE_READONLY) = PAGE_READONLY then Result := Result + 'PAGE_READONLY+';
  if (protect and PAGE_READWRITE) = PAGE_READWRITE then Result := Result + 'PAGE_READWRITE+';
  if (protect and PAGE_WRITECOPY) = PAGE_WRITECOPY then Result := Result + 'PAGE_WRITECOPY+';
  if (protect and PAGE_GUARD) = PAGE_GUARD then Result := Result + 'PAGE_GUARD+';
  if (protect and PAGE_NOCACHE) = PAGE_NOCACHE then Result := Result + 'PAGE_NOCACHE+';
  if (protect and PAGE_WRITECOMBINE) > 0 then Result := Result + 'PAGE_WRITECOMBINE+';

  if length(Result) > 0 then
    Result := Copy(Result, 1, length(Result) - 1) + '(' + inttohex(protect, 1) + ')';
end;

function allocation_protect_to_access_rights(protect: dword): t_access_rights;
begin
  Result := [];
  if (protect and PAGE_EXECUTE) = PAGE_EXECUTE then Result := Result + [ar_execute, arRead];
  if (protect and PAGE_EXECUTE_READ) = PAGE_EXECUTE_READ then Result := Result + [ar_execute, arRead];
  if (protect and PAGE_EXECUTE_READWRITE) = PAGE_EXECUTE_READWRITE then
    Result := Result + [ar_execute, arRead, arWrite];
  if (protect and PAGE_EXECUTE_WRITECOPY) = PAGE_EXECUTE_WRITECOPY then
    Result := Result + [ar_execute, arRead, arWrite];
  if (protect and PAGE_NOACCESS) = PAGE_NOACCESS then Result := [];
  if (protect and PAGE_READONLY) = PAGE_READONLY then Result := Result + [arRead];
  if (protect and PAGE_READWRITE) = PAGE_READWRITE then Result := Result + [arRead, arWrite];
  if (protect and PAGE_WRITECOPY) = PAGE_WRITECOPY then Result := Result + [arRead, arWrite];
end;

function access_rights_to_allocation_protect(ar: t_access_rights): Dword;
begin
  Result := PAGE_NOACCESS;

  if ar = [ar_execute] then Result := PAGE_EXECUTE
  else
  if ar = [ar_execute, arRead] then Result := PAGE_EXECUTE_READ
  else
  if ar = [ar_execute, arWrite] then Result := PAGE_EXECUTE_READWRITE
  else
  if ar = [ar_execute, arRead, arWrite] then Result := PAGE_EXECUTE_READWRITE
  else
  if ar = [arRead] then Result := PAGE_READONLY
  else
  if ar = [arWrite] then Result := PAGE_READWRITE
  else
  if ar = [arRead, arWrite] then Result := PAGE_READWRITE;
end;

function freetypetostring(freetype: dword): string;
begin
  Result := '';

  if (freetype and MEM_DECOMMIT) > 0 then Result := 'MEM_DECOMMIT+';
  if (freetype and MEM_RELEASE) > 0 then Result := 'MEM_RELEASE+';
  Result := Copy(Result, 1, length(Result) - 1) + '(' + inttohex(freetype, 1) + ')';
end;

function MinX(a, b: ptrUint): ptrUint; inline;
begin
  if a < b then
    Result := a
  else
    Result := b;
end;

function MaxX(a, b: ptrUint): ptrUint; inline;
begin
  if a > b then
    Result := a
  else
    Result := b;
end;

function InRangeX(const AValue, AMin, AMax: ptrUint): boolean; inline;
begin
  Result := (AValue >= AMin) and (AValue <= AMax);
end;

function in_range_q(const AValue, AMin, AMax: QWord): boolean; inline;
begin
  Result := (AValue >= AMin) and (AValue <= AMax);
end;

function get_process_path_from_process_id(pid: dword): string;
var
  ths: thandle;
  me32: MODULEENTRY32;
begin
  outputdebugstring('getProcessPathFromProcessID(' + IntToStr(pid) + ')');
  Result := '';
  me32.dwSize := sizeof(MODULEENTRY32);
  ths := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE or TH32CS_SNAPMODULE32, pid);
  if ths <> 0 then
  begin
    if Module32First(ths, me32) then
    begin
      outputdebugstring('me32.szExePath=' + me32.szExePath);
      Result := me32.szExePath;
    end
    else
      OutputDebugString('Module32First failed');

    closehandle(ths);
  end
  else
    OutputDebugString('CreateToolhelp32Snapshot failed');
end;

function get_processname_from_process_id(pid: dword): string;
var
  ths: thandle;
  me32: MODULEENTRY32;
begin
  Result := '???';
  me32.dwSize := sizeof(MODULEENTRY32);
  ths := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE or TH32CS_SNAPMODULE32, pid);
  if ths <> 0 then
  begin
    if Module32First(ths, me32) then
      Result := me32.szModule;

    closehandle(ths);
  end;
end;

procedure getDriverList(list: TStrings);
var
  need: dword;
  x: PPointerArray;
  i: integer;
  Count: integer;
  drivername: pchar;
begin
  list.Clear;
  {$IFDEF windows}
  EnumDevicedrivers(nil,0,need);
  getmem(x,need);
  try
    if enumDevicedrivers(@x[0],need,need) then
    begin
      count:=need div sizeof(pointer);
      getmem(drivername,200);
      try
        for i:=0 to count-1 do
        begin
          GetDevicedriverBaseNameA(x[i],drivername,200);
          list.addObject(inttohex(ptrUint(x[i]),8)+' - '+drivername, pointer(x[i]));
        end;

      finally
        freemem(drivername);
        drivername:=nil;
      end;
    end;
  finally
    freememandnil(x);
  end;
  {$ENDIF}
end;

function escape_string_for_reg_ex(const S: string): string;
var
  i, len: integer;
  s1: string;
begin
  Result := '';
  s1 := '';
  if (S = '') then
    exit;

  len := Length(S);

  for i := 1 to len do
  begin
    if (S[i] in ['(', '|', '.', '*', '?', '^', '$', '-', '+', '[', '{', '}', ']', ')', '\']) then
    begin
      s1 := s1 + '\';
    end;

    s1 := s1 + S[i];
  end;
  Result := s1;
end;

function getthreadCount(pid: qword): integer;
var
  ths: THandle;
  c: integer;
  te: TThreadEntry32;
begin
  Result := 0;
  ths := CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, pid);

  te.dwsize := sizeof(te);
  ;
  if Thread32First(ths, te) then repeat
      if te.th32OwnerProcessID = pid then Inc(Result);
    until not Thread32Next(ths, te);

  closehandle(ths);
end;

var
  stack_start_cache_pid: dword;
  stack_start_cache: tmap;
  stack_start_cache_cs: TCriticalSection;
  stack_start_cache_kernel32_address: ptruint;

function get_stack_start(threadnr: integer = 0): ptruint;
  {$IFDEF windows}
var
  c: tcontext;
  tbi: THREAD_BASIC_INFORMATION;
  stacktop: ptruint;
  x: PtrUInt;

  h: thandle;

  ths: thandle;
  te32: TThreadEntry32;
  i: integer;

  ldtentry: TLDTENTRY;
  mi: TModuleInfo;

  buf: pointer;
  buf32: PDwordArray absolute buf;
  buf64: PQWordArray absolute buf;
  {$ENDIF}
begin

  stack_start_cache_cs.enter;
  try
    if stack_start_cache_pid <> processid then
      stack_start_cache.Clear
    else
    if stack_start_cache.GetData(threadnr, Result) then exit;
  finally
    stack_start_cache_cs.leave;
  end;

  Result := 0;

  {$IFDEF windows}

  if not symhandler.getmodulebyname('kernel32.dll', mi) then
  begin
    symhandler.load_module_list;
    if not symhandler.getmodulebyname('kernel32.dll', mi) then
      exit;
  end;

  ths:=CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD,processid);
  if ths<>INVALID_HANDLE_VALUE then
  begin
    zeromemory(@te32,sizeof(te32));
    te32.dwSize:=sizeof(te32);
    if Thread32First(ths, te32) then
    repeat
      if te32.th32OwnerProcessID=processid then
      begin

        if threadnr=0 then
        begin
          h:=OpenThread(THREAD_QUERY_INFORMATION or THREAD_GET_CONTEXT, false, te32.th32ThreadID);

          if (h<>0) then
          begin
            stacktop:=0;

            if processhandler.is64Bit then
            begin
              x:=0;
              i:=NtQueryInformationThread(h, ThreadBasicInformation, @tbi, sizeof(tbi), @x);
              if i=0 then
                ReadProcessMemory(processhandle, pointer(ptruint(tbi.TebBaseAddress)+8), @stacktop, 8, x);
            end
            else
            begin
              zeromemory(@c,sizeof(c));
              c.ContextFlags:=CONTEXT_SEGMENTS;
              if GetThreadContext(h, c) then
              begin
                if GetThreadSelectorEntry(h, c.segFs, ldtentry) then
                  ReadProcessMemory(processhandle, pointer(ptruint(ldtentry.BaseLow+ldtentry.HighWord.Bytes.BaseMid shl 16+ldtentry.HighWord.Bytes.BaseHi shl 24)+4), @stacktop, 4, x);

              end;

            end;

            closehandle(h);

            if stacktop<>0 then
            begin

              getmem(buf,4096);

              if ReadProcessMemory(processhandle, pointer(stacktop-4096), buf, 4096, x) then
              begin
                if processhandler.is64Bit then
                begin
                  for i:=(4096 div 8)-1 downto 0 do
                    if in_range_q(buf64[i], mi.baseaddress, mi.baseaddress+mi.basesize) then
                    begin
                      result:=stacktop-4096+i*8;
                      break;
                    end;
                end
                else
                begin
                  for i:=(4096 div 4)-1 downto 0 do
                    if in_range_q(buf32[i], mi.baseaddress, mi.baseaddress+mi.basesize) then
                    begin
                      result:=stacktop-4096+i*4;
                      break;
                    end;

                end;
              end;

              freemem(buf);
              buf:=nil;

            end;
          end;

          break;

        end;

        dec(threadnr);
      end;

    until not Thread32Next(ths, te32);
    closehandle(ths);
  end;
  {$ENDIF}

  if Result <> 0 then
  begin
    stack_start_cache_cs.enter;
    try
      if not stack_start_cache.HasId(threadnr) then
        stack_start_cache.Add(threadnr, Result);

      stack_start_cache_pid := processid;
    finally
      stack_start_cache_cs.leave;
    end;
  end;

end;

function get_disk_free_from_path(path: string): int64;
var
  d: byte;
  drive: string;
begin
  Result := -1;
  drive := uppercase(ExtractFileDrive(path));
  if drive <> '' then
  begin
    if drive[1] in ['A'..'Z'] then
    begin
      d := 1 + Ord(drive[1]) - Ord('A');
      Result := DiskFree(d);
    end;
  end;
end;

procedure protect_me(pid: dword = 0);
{$IFDEF windows}
var
  h: thandle;
  sa: SECURITY_ATTRIBUTES;
{$ENDIF}
begin
  {$IFDEF windows}
  if pid=0 then
    pid:=GetCurrentProcessId;
  h:=OpenProcess(ifthen(GetSystemType<=6,$1f0fff, process_all_access), false, pid);

  sa.nLength:=sizeof(sa);
  sa.bInheritHandle:=false;
  if ConvertStringSecurityDescriptorToSecurityDescriptorA('D:P(D;;;;;BG)', SDDL_REVISION_1, sa.lpSecurityDescriptor, nil) then
    SetKernelObjectSecurity(h, DACL_SECURITY_INFORMATION, sa.lpSecurityDescriptor);
  {$ENDIF}
end;

procedure enable_windows_symbols(warn: boolean = True);
{$IFDEF windows}
var
  path: string;
  shortpath: pchar;
{$ENDIF}
begin
  {$IFDEF windows}
  if (length(trim(tempdiralternative))>2) and dontusetempdir then
    path:=trim(tempdiralternative)
  else
  begin
    path:=trim(GetEnvironmentVariable('_NT_SYMBOL_PATH'));
    if path='' then
      path:=trim(GetEnvironmentVariable('_NT_ALTERNATE_SYMBOL_PATH'));

    if path='' then
      path:=GetTempDir;
  end;

  path:=path+strDebloatEngine+' Symbols';

  ForceDirectory(path);
  if warn and (messagedlg(rs_this_can_take_some_time, mtWarning, [mbyes, mbno], 0, mbno)<>mryes) then exit;

  getmem(shortpath,256);
  GetShortPathName(pchar(path),shortpath,255);
  symhandler.setsearchpath('srv*'+path+'*https://msdl.microsoft.com/download/symbols');
  freemem(shortpath);

  symhandler.reinitialize(true);
  {$ENDIF}
end;

procedure Log(s: string);
begin
  OutputDebugString(PChar(s));

end;

function relaunch_as_admin(params: widestring): boolean;
var
  wd: widestring;
  path: widestring;
begin

  {$ifdef windows}
  wd:=GetCurrentDir;
  path:= Application.ExeName;
  result:=ShellExecute(0,'runas',pwidechar(path),pwidechar(params),pwidechar(wd),SW_SHOW)<>5;
  {$endif}
end;

type
  t_require_admin_dialog = class
  private
  public
    feature: string;
    Result: boolean;
    procedure showDialog;
  end;

procedure t_require_admin_dialog.showDialog;
var
  i: integer;
begin
  Result := False;
  {$ifdef windows}
  for i:=1 to ParamCount do
    if ParamStr(i)='relaunchAsAdmin' then exit;

  if ask_about_running_as_admin then
  begin
    if feature<>'' then
    begin
      if MessageDlg(format(rs_ask_to_restart_for_admin, [feature]), mtConfirmation, [mbYes, mbNo], 0)<>mryes then exit;
    end
    else
    begin
      if MessageDlg(format(rs_ask_to_restart_for_admin, ['This function']), mtConfirmation, [mbYes, mbNo], 0)<>mryes then exit;
    end;
  end;

  result:=relaunch_as_admin('relaunchAsAdmin');
  if result then
  begin
    if not ask_about_running_as_admin then
    begin
      application.Terminate;
      ExitProcess(0);
    end;

  end;
  {$endif}
end;

function requiresAdmin(featurename: string = ''): boolean;
var
  d: t_require_admin_dialog;
begin
  Result := running_as_admin;

  if not Result then
  begin
    d := t_require_admin_dialog.Create;
    d.feature := featurename;
    if MainThreadID = GetCurrentThreadId then
      d.showDialog
    else
      tthread.Synchronize(nil, d.showDialog);

    d.Free;
  end;
end;

var
  r: tcpuid_result;
  h: thandle;

initialization
  stack_start_cache := tmap.Create(itu4, sizeof(ptruint));
  stack_start_cache_pid := 0;
  stack_start_cache_cs := TCriticalSection.Create;

  ask_about_running_as_admin := False;
  {$ifdef windows}
  running_as_admin:=IsWindowsAdmin;
  if running_as_admin then
  begin
    h:=OpenSCManager(nil,nil,GENERIC_READ or GENERIC_WRITE);
    if h=0 then
      running_as_admin:=false
    else
      CloseServiceHandle(h);
  end;
  {$endif}

  if not assigned(OpenProcess) then
  begin
    {$ifdef darwin}
    OpenProcess:=@macport.OpenProcess;
    {$endif}
    {$ifdef windows}
    OpenProcess:=@windows.OpenProcess;
    {$endif}
  end;

  ownprocesshandle := OpenProcess(ifthen(GetSystemType <= 6, $1f0fff, process_all_access),
    True, GetCurrentProcessId);

  getmem(tempdir, 256);

  {$ifdef windows}
  GetTempPath(256,tempdir);
  {$else}

  strcopy(tempdir, PChar(GetTempDir));
  {$endif}

  get_win_dir;
  keysfilemapping := 0;

  setlength(windowlist, 0);
  setlength(donthidelist, 0);
  allwindowsareback := True;
  stealthhook := 0;
  iswin2kplus := GetSystemType >= 5;

  {$IFDEF windows}
  GetSystemInfo(@systeminfo);

  r:=CPUID(0);
  system_supports_intel_pt:=((r.ebx=1970169159) and (r.ecx=1818588270) and (r.edx=1231384169)) and
   ((CPUID(7,0).ebx shr 25) and 1=1) and
   ((CPUID($14,0).ebx and 1)=1);

  {$ENDIF}

  username := get_user_name_from_pid(GetCurrentProcessId);

  Screen.HintFont;

  {$ifdef darwin}
  systeminfo.lpMaximumApplicationAddress:=pointer($7fffffffffffffff);
  systeminfo.lpMinimumApplicationAddress:=pointer($10000);
  systeminfo.dwAllocationGranularity:=$10000;
  systeminfo.dwPageSize:=$1000;
  {$endif}

finalization
  if tempdir <> nil then
    freememandnil(tempdir);
end.
