unit symbolhandler;

{$MODE Delphi}

interface

{$ifdef jni}
uses unixporthelper, Classes, sysutils, NewKernelHandler, syncobjs, SymbolListHandler,
  fgl, typinfo, cvconst, DotNetPipe, DotNetTypes, commonTypeDefs, math;
{$else}

uses
  {$ifdef darwin}
  macport, coresymbolication,
{$endif}

  {$ifdef windows}
  jwawindows, windows,
{$endif}
  Classes, LCLIntf{$ifdef windows},imagehlp{$endif}, SysUtils, CEFuncProc,
  NewKernelHandler, syncobjs, SymbolListHandler, fgl, typinfo, cvconst, PEInfoFunctions,
  DotNetPipe, DotNetTypes, commonTypeDefs, Math, LazUTF8, contnrs, LazFileUtils,
  DB, sqldb, sqlite3dyn, sqlite3conn, registry, symbolhandlerstructs, Forms, Controls,
  AvgLvlTree, contexthandler
  {$ifdef darwin}
  ,macportdefines
{$endif};
  {$endif}

  {$ifdef windows}
Procedure Free (P : pointer); cdecl; external 'msvcrt' name 'free';
{$endif}

  {$ifdef autoassemblerdll}
var
  processid: dword;
  processhandle: thandle;

Type TMemoryRegion = record
  BaseAddress: ptrUint;
  MemorySize: Dword;
  IsChild: boolean;
  startaddress: pointer;
  end;
type t_memory_regions = array of tmemoryregion;

{$endif}

type
  t_userdefined_symbol_callback_part = (su_userdefined_symbol, su_symbol_list);
  t_userdefined_symbol_callback = procedure(item: t_userdefined_symbol_callback_part =
    su_userdefined_symbol);

type
  t_sym_handler_token_type = (ttByte, ttWord, tt_dword, tt_qword, ttShortInt,
    ttSmallint, ttLongint, ttInt64);
  t_sym_handler = class;

  t_symbol_loader_thread_event = class(TObject)
  private
    done: TEvent;
    ownersymhandler: t_sym_handler;
    instances: integer; static;
  public
    symbolname: string;
    address: ptruint;
    abandoned: boolean;

    procedure wait_till_done;
    constructor Create(sh: t_sym_handler);
    destructor Destroy; override;
  end;

  t_get_address_from_symbol_thread_event = class(t_symbol_loader_thread_event);
  t_get_symbol_from_address_thread_event = class(t_symbol_loader_thread_event);

  t_get_structure_from_name_thread_event = class(t_symbol_loader_thread_event)
  public
    structure: TStringList;
  end;

  t_get_structure_list_thread_event = class(t_symbol_loader_thread_event)
  public
    list: TStringList;
  end;

  t_module_info_array = array of TModuleInfo;

  t_symbolloaderthread = class(tthread)
  private
    targetself: boolean;
    owner: t_sym_handler;
    thisprocesshandle: thandle;
    thisprocessid: dword;
    symbol_data_base_path: string;
    current_symbol_data_base: TSQLite3Connection;
    current_symbol_data_base_transaction: TSQLTransaction;
    current_symbol_data_base_query_object: TSQLQuery;
    currentmoduleid: integer;
    current_module_name: string;
    current_modulename_mrew: TMultiReadExclusiveWriteSynchronizer;
    current_module_is_not_standard: boolean;

    extra_symbol_data: t_extra_symbol_data;

    fprogress: integer;
    modulecount: integer;
    enumerated_modules: integer;

    symbolloaderthreadeventevent: TEvent;
    symbolloaderthreadeventqueue: TList;
    symbolloaderthreadeventqueue_cs: TCriticalSection;

    skipList: TStringMap;
    notfoundlist: TStringMap;

    {$ifdef windows}
    modulelist: record
      withdebuginfo: array of {$ifdef cpu32}IMAGEHLP_MODULE{$else}IMAGEHLP_MODULE64{$endif};
      withoutdebuginfo: array of {$ifdef cpu32}IMAGEHLP_MODULE{$else}IMAGEHLP_MODULE64{$endif};
    end;
{$endif}

    symbolscleaned: boolean;
    pdbonly: boolean;
    searchpdb: boolean;

    loading_extended_debug_symbols: boolean;
    parsing_structures: boolean;

    structure_list: TStringList;

    amodulebase: pointer;
    last_alive_check: qword;

    {$ifdef darwin}

    function load_symbols_with_symbolicator: boolean;
{$endif}

    procedure te_get_structure_list(list: TStringList);
    procedure te_get_structure_from_name(Name: string; structure: TStringList);
    procedure process_thread_events;

    {$IFDEF windows}
    procedure enumerate_structures;
{$ENDIF}
    procedure enumerate_extended_debug_symbols;

    procedure load_driver_symbols(load_pdb: boolean);
    procedure load_dll_symbols(load_pdb: boolean; loadmodule: boolean);
    procedure finished_loading_symbols;
    function network_es(modulename: string; symbolname: string; address: ptruint;
      size: integer; secondary: boolean): boolean;
  public
    isloading: boolean;
    sectionsloaded: boolean;
    apisymbolsloaded: boolean;
    pdbsymbolsloaded: boolean;
    dotnetsymbolsloaded: boolean;
    has_enumerated_all_structures: boolean;
    error: boolean;
    symbols_loaded: boolean;
    dll_symbols_loaded: boolean;

    kernelsymbols: boolean;
    dllsymbols: boolean;
    searchpath: string;

    {$ifdef darwin}
    cs: CSSymbolicatorRef;
{$endif}
    symbollist: t_symbol_list_handler;

    debugpart: integer;
    extended_debug_symbol_progress: integer;

    skip_all_symbols: boolean;
    skip_address_to_symbol: boolean;

    driverlist_mrew: TMultiReadExclusiveWriteSynchronizer;
    driverlistpos: integer;
    driverlist: t_module_info_array;

    function get_address_from_symbol(symbol: string): ptruint;
    function get_symbol_from_address(address: ptruint): string;
    procedure get_structure_from_name(struct_name: string; elements: TStringList);
    procedure get_structure_list(l: TStringList);

    procedure Execute; override;
    constructor Create(owner: t_sym_handler; targetself, CreateSuspended: boolean);
    destructor Destroy; override;

    property progress: integer read fProgress;

  end;

  TTokens = array of string;

  PBoolean = ^boolean;

  t_dot_net_module_symbols = record
    modulename: string;
    modulebase: qword;
    symbollist: t_symbol_list_handler;
  end;

  t_sym_handler = class
  private
    symbolloaderthread: t_symbolloaderthread;

    modulelistpos: integer;
    modulelist: t_module_info_array;
    modulelist_last_update: QWord;

    symbolloadervalid: TMultiReadExclusiveWriteSynchronizer;
    modulelist_mrew: TMultiReadExclusiveWriteSynchronizer;

    userdefinedsymbolspos: integer;
    userdefined_symbols: array of t_userdefinedsymbol;
    userdefinedsymbols_cs: TCriticalSection;

    fshowmodules: boolean;
    fshowsymbols: boolean;
    fshowsections: boolean;

    userdefined_symbol_callback: t_userdefined_symbol_callback;
    searchpath: string;

    globalalloc: pointer;
    globalallocsizeleft: integer;
    globalallocpid: integer;

    common_module_list: TStringList;
    symbollist: t_symbol_list_handler;
    symbollists: array of t_symbol_list_handler;
    symbollists_mrew: TMultiReadExclusiveWriteSynchronizer;

    symbols_loaded_notification: array of TNotifyEvent;

    {$ifdef windows}
    dot_net_data_collector: t_dot_net_pipe;
    dotnet_module_symbol_list: array of t_dot_net_module_symbols;
    dotnet_module_symbol_list_mrew: TMultiReadExclusiveWriteSynchronizer;

    symbol_data_base: TSQLite3Connection;
{$endif}

    fetching_module_list: boolean;
    module_list_changed_notification_list_cs: TCriticalSection;
    module_list_changed_notification_list: array of TNotifyEvent;

    function open_database_if_needed: boolean;

    function getusedprocesshandle: thandle;
    function getusedprocessid: dword;
    function getisloaded: boolean;
    function geterror: boolean;
    function getProgress: integer;
    function get_extended_data_progress: integer;
    function get_dot_net_access: boolean;
    function get_userdefined_symbol_by_name_index(symbolname: string): integer;
    function get_userdefined_symbol_by_address_index(address: ptruint): integer;

    function are_symbols_loaded_for_module(symbolname: string): boolean;
    procedure mark_module_as_loaded(address: ptruint);

    procedure setshowmodules(x: boolean);
    procedure setshowsections(x: boolean);
    procedure setshowsymbols(x: boolean);
    procedure tokenize(s: string; var tokens: TTokens);

    function is_type_token(token: string; var next_token_type: t_sym_handler_token_type): boolean;

    function is_parsing_debug_info: boolean;
    function is_parsing_structures: boolean;
    function isloading_extended_data: boolean;
    function get_current_module: string;

    function loadmodulelist_internal: boolean;
    procedure load_module_list_thread;
  public

    kernelsymbols: boolean;
    dllsymbols: boolean;

    locked: boolean;
    targetself: boolean;

    exception_on_lua_lookup: boolean;

    property showmodules: boolean read fshowmodules write setshowmodules;
    property showsections: boolean read fshowsections write setshowsections;
    property showsymbols: boolean read fshowsymbols write setshowsymbols;

    property usedprocesshandle: thandle read getusedprocesshandle;
    property usedprocessid: dword read getusedprocessid;
    property isloaded: boolean read getisloaded;
    property hasError: boolean read geterror;
    property has_dot_net_access: boolean read get_dot_net_access;
    property progress: integer read getProgress;
    property extended_data_progess: integer read get_extended_data_progress;
    property parsing_structures: boolean read is_parsing_structures;
    property loading_extended_data: boolean read isloading_extended_data;
    property parsingdebuginfo: boolean read is_parsing_debug_info;
    property current_module: string read get_current_module;

    procedure waitforsymbolsloaded(apisymbolsonly: boolean = False; specificmodule: string = '');
    procedure wait_for_sections;
    procedure wait_for_exports;
    procedure wait_for_dot_net;
    procedure wait_for_pdb;
    procedure search_pdb_while_loading(state: boolean);

    procedure enum_dot_net_module(m: t_dot_net_module; symbolhandler: t_symbol_list_handler);
    procedure reinitialize_dot_net_symbols(modulename: string = '');
    procedure reinitialize(force: boolean = False);
    function load_module_list(async: boolean = False): boolean;
    procedure reinitialize_userdefined_symbol_list;
    procedure fill_memory_regions_with_module_data(var mr: t_memory_regions;
      startaddress: ptruint; size: dword);
    procedure get_module_list(list: TStrings);
    procedure get_symbol_list(address: ptruint; list: TStrings);

    function get_module_by_address(address: ptrUint; var mi: TModuleInfo): boolean;
    function getmodulebyname(modulename: string; var mi: TModuleInfo): boolean;
    function in_module(address: ptrUint): boolean;
    function in_system_module(address: ptrUint): boolean;
    function get_name_from_address(address: ptrUint): string; overload;
    function get_name_from_address(address: ptrUint; var found: boolean;
      hexcharsize: integer = 8): string; overload;
    function get_name_from_address(address: ptrUint; symbols, modules, sections: boolean;
      baseaddress: PUINT64 = nil; found: PBoolean = nil; hexcharsize: integer = 8;
      important: boolean = True): string; overload;
    function get_extra_data_from_symbol_at_address(address: ptruint): t_extra_symbol_data;

    function get_address_from_name_l(Name: string; waitforsymbols: boolean = True): ptrUint;
    function get_address_from_name(Name: string): ptrUint; overload;
    function get_address_from_name(Name: string; waitforsymbols: boolean): ptrUint; overload;
    function get_address_from_name(Name: string; waitforsymbols: boolean;
      out haserror: boolean): ptrUint; overload;
    function get_address_from_name(Name: string; waitforsymbols: boolean;
      out haserror: boolean; context: PContext; shallow: boolean = False): ptrUint; overload;

    function get_address_from_name_shallow(Name: string; waitforsymbols: boolean;
      out haserror: boolean): ptrUint;

    function get_dot_net_data_collector: t_dot_net_pipe;
    function get_dot_net_object_list: tdotnet_object_list;
    procedure free_dot_net_object_list(list: tdotnet_object_list);

    function get_symbol_info(Name: string; var syminfo: tce_symbol_info): boolean;
    function get_structure_list(list: TStringList; max: integer = -1): integer;
    procedure get_structure_elements(callbackid: integer; moduleid: integer;
      typeid: integer; list: TStringList);
    procedure get_structure_elements_from_name(Name: string; list: TStringList);
    function has_defined_structures: boolean;

    function get_layout_from_address(address: ptruint; var addressdata: t_address_data): boolean;
    function getsearchpath: string;
    procedure setsearchpath(path: string);

    function sync_symbols(var symbols: t_userdefined_symbols_list;
      var newsymbollists: t_symbol_list_handler_array; dontdelete: boolean;
      applychanges: boolean): boolean;

    function delete_userdefined_symbol(symbolname: string): boolean;
    procedure delete_all_userdefined_symbols;
    function get_userdefined_symbol_by_name(symbolname: string): ptrUint;
    function set_userdefined_symbol_alloc_size(symbolname: string; size: dword;
      preferedaddress: ptruint = 0): boolean;
    function get_userdefined_symbol_by_address(address: ptrUint): string;
    procedure add_userdefined_symbol(addressstring: string; symbolname: string;
      do_not_save: boolean = False);
    procedure enumerate_userdefined_symbols(var list: t_userdefined_symbols_list); overload;
    procedure enumerate_userdefined_symbols(list: TStrings); overload;

    function parse_as_pointer(s: string; list: TStrings): boolean;
    function parse_range(s: string; var start: QWORD; var stop: QWORD): boolean;
    function get_address_from_pointer(s: string; var error: boolean): ptrUint;

    function lookup_structure_offset(s: string; out offset: integer): boolean;

    procedure load_common_module_list;
    function get_common_module_list: TStringList;
    procedure register_userdefined_symbol_callback(callback: t_userdefined_symbol_callback);

    procedure remove_finished_loading_symbols_notification(n: TNotifyEvent);
    procedure add_finished_loading_symbols_notification(n: TNotifyEvent);

    procedure remove_module_list_changed_notification(id: integer);
    function add_module_list_changed_notification(n: TNotifyEvent): integer;

    procedure add_symbol_list(sl: t_symbol_list_handler);
    procedure remove_symbol_list(sl: t_symbol_list_handler);
    procedure get_symbol_lists(list: TList);

    procedure notify_finished_loading_symbols;
    function get_main_symbol_list: t_symbol_list_handler;

    function get_last_module_list_update_time: qword;

    procedure refresh_gui;

    procedure stop_symbol_loader_thread;

    constructor Create;
    destructor Destroy; override;
  end;

var
  symhandler: t_sym_handler = nil;
  selfsymhandler: t_sym_handler = nil;

type
  t_symbol_lookup_callback_point = (
    slStart = 0,
    sl_not_int = 1,
    sl_not_module = 2,
    sl_not_userdefined_symbol = 3,
    sl_not_symbol = 4,
    sl_failure = 5);

type
  t_symbol_lookup_callback = function(s: string): PtrUInt of object;

type
  t_address_lookup_callback = function(address: ptruint): string of object;

type
  t_structure_list_callback = function(callback: integer; list: TStringList;
    max: integer = -1): boolean of object;

type
  t_element_list_callback = function(moduleid: integer; typeid: integer;
    list: TStringList): boolean of object;

function register_symbol_lookup_callback(callback: t_symbol_lookup_callback;
  cbp: t_symbol_lookup_callback_point): integer;
procedure unregister_symbol_lookup_callback(id: integer);

function register_address_lookup_callback(callback: t_address_lookup_callback): integer;
procedure unregister_address_lookup_callback(id: integer);

function register_structure_and_element_list_callback(scallback: t_structure_list_callback;
  ecallback: t_element_list_callback): integer;
procedure unregister_structure_and_element_list_callback(id: integer);

{$ifdef windows}
type TSTACKFRAME_EX = record
        AddrPC : TADDRESS64;
        AddrReturn : TADDRESS64;
        AddrFrame : TADDRESS64;
        AddrStack : TADDRESS64;
        AddrBStore : TADDRESS64;
        FuncTableEntry : POINTER;
        Params : array[0..3] of DWORD64;
        Far : BOOL;
        Virtual : BOOL;
        Reserved : array[0..2] of DWORD64;
        KdHelp : TKDHELP64;
        stack_frame_size: DWORD;
        inline_frame_context: DWORD;
     end;

  p_stackframe_ex=^TSTACKFRAME_EX;
{$endif}

type
  t_sym_from_name = function(hProcess: HANDLE; Name: LPSTR; Symbol: PSYMBOL_INFO): BOOL; stdcall;
  t_sym_from_addr = function(hProcess: THANDLE; Address: dword64; Displacement: PDWORD64;
    Symbol: PSYMBOL_INFO): BOOL; stdcall;

  t_sym_enumeratesymbols_callback = function(pSymInfo: PSYMBOL_INFO; SymbolSize: ULONG;
    UserContext: Pointer): BOOL; stdcall;

  t_sym_search = function(hProcess: THANDLE; BaseOfDLL: ULONG64; Index: DWORD;
    sym_tag: DWORD; Mask: pchar; Address: DWORD64; callback: t_sym_enumeratesymbols_callback;
    userContext: pointer; Options: DWORD): BOOL; stdcall;

{$ifdef windows}

var SymFromName: t_sym_from_name;
    SymFromAddr: t_sym_from_addr;
    sym_search:  t_sym_search;

    stack_walk_ex:function(MachineType:dword; hProcess:THANDLE; hThread:THANDLE; StackFrame:p_stackframe_ex; ContextRecord:pointer; ReadMemoryRoutine:TREAD_PROCESS_MEMORY_ROUTINE64; FunctionTableAccessRoutine:TFUNCTION_TABLE_ACCESS_ROUTINE64; GetModuleBaseRoutine:TGET_MODULE_BASE_ROUTINE64; TranslateAddress:TTRANSLATE_ADDRESS_ROUTINE64; flags: dword):bool;stdcall;
    SymLoadModuleEx:function(hProcess:THANDLE; hFile:THANDLE; ImageName:PSTR; ModuleName:PSTR; BaseOfDll:dword64; DllSize:dword; Data:pointer; Flags:dword):dword64;stdcall;
    UnDecorateSymbolName:function(name: PCSTR; outputString: PSTR;  maxStringLength: DWORD;  flags: DWORD): DWORD; stdcall;

    SymEnumerateModules64:function(hProcess:THANDLE; EnumModulesCallback:TSYM_ENUMMODULES_CALLBACK64; UserContext:pointer):BOOL;stdcall;
    SymLoadModule64:function(hProcess:THANDLE; hFile:THANDLE; ImageName:PSTR; ModuleName:PSTR; BaseOfDll:dword64; SizeOfDll:dword):dword64;stdcall;
    SymSetContext:function(hProcess:THANDLE; StackFrame:PIMAGEHLP_STACK_FRAME; Context:PIMAGEHLP_CONTEXT):BOOL;stdcall;
    SymEnumSymbols:function(hProcess:THANDLE; BaseOfDll:ULONG64; Mask:LPCSTR; EnumSymbolsCallback:TSYM_ENUMERATESYMBOLS_CALLBACK; UserContext:pointer):BOOL;stdcall;
    SymGetTypeInfo:function(hProcess:THANDLE; ModBase:dword64; TypeId:ULONG; GetType:TIMAGEHLP_SYMBOL_TYPE_INFO; pInfo:pointer):BOOL;
    SymEnumTypes:function(hProcess:THANDLE; BaseOfDll:ULONG64; EnumSymbolsCallback:TSYM_ENUMERATESYMBOLS_CALLBACK; UserContext:pointer):BOOL;stdcall;
    SymGetTypeFromName:function(hProcess:THANDLE; BaseOfDll:ULONG64; Name:lpstr; Symbol:PSYMBOL_INFO):BOOL;stdcall;
    StackWalk64:function(MachineType:dword; hProcess:THANDLE; hThread:THANDLE; StackFrame:LPSTACKFRAME64; ContextRecord:pointer; ReadMemoryRoutine:TREAD_PROCESS_MEMORY_ROUTINE64; FunctionTableAccessRoutine:TFUNCTION_TABLE_ACCESS_ROUTINE64; GetModuleBaseRoutine:TGET_MODULE_BASE_ROUTINE64; TranslateAddress:TTRANSLATE_ADDRESS_ROUTINE64):bool;stdcall;

    SymSetOptions:function(SymOptions:dword):dword;stdcall;
    SymGetOptions:function:dword;stdcall;
    SymCleanup:function(hProcess:THANDLE):BOOL;stdcall;
    SymEnumerateModules:function(hProcess:THANDLE; EnumModulesCallback:TSYM_ENUMMODULES_CALLBACK; UserContext:pointer):BOOL;stdcall;
    SymEnumerateSymbols:function(hProcess:THANDLE; BaseOfDll:qword; EnumSymbolsCallback:TSYM_ENUMSYMBOLS_CALLBACK; UserContext:pointer):BOOL;stdcall;
    SymGetModuleInfo:function(hProcess:THANDLE; dwAddr:dword64; ModuleInfo:PIMAGEHLP_MODULE):BOOL;stdcall;
    SymInitialize:function(hProcess:THANDLE; UserSearchPath:PSTR; fInvadeProcess:BOOL):BOOL;stdcall;

{$endif}

procedure symhandler_initialize;

implementation

{$ifdef jni}
uses networkInterface, networkInterfaceApi, ProcessHandlerUnit, Globals, Parsers;
{$else}

uses Assemblerunit, DriverList, LuaHandler, lualib, lua, lauxlib,
  disassemblerComments, StructuresFrm2, networkInterface, networkInterfaceApi,
  ProcessHandlerUnit, Globals, Parsers, MemoryQuery, LuaCaller,
  UnexpectedExceptionsHelper, frmSymbolEventTakingLongUnit, MainUnit, addresslist,
  MemoryRecordUnit, mainunit2, BetterDLLSearchPath, DebuggerInterfaceAPIWrapper,
  GDBServerDebuggerInterface;
{$endif}

resourcestring
  rs_symbolloaderthread_has_crashed = 'Symbolloaderthread has crashed';
  rs_you_can_t_change_this_setting_at_the_moment = 'You can''t change this setting at the moment';
  rs_please_provide_a_bigger_size = 'Please provide a bigger size';
  rs_error_allocating_memory = 'Error allocating memory';
  rs_the_symbol_named_was_previously_declared =
    'The symbol named %s was previously declared with a size of %s instead of %s. all scripts that use this memory must give the same size. '
    + 'Adjust the size, or delete the old alloc from the userdefined symbol list';
  rs_already_exists = 'already exists';
  rs_you_can_t_add_a_symbol_with_address0 = 'You can''t add a symbol with address 0';
  rs_failure_determining_what_means = 'Failure determining what %s means';

const
  LIST_MODULES_DEFAULT = 0;
  LIST_MODULES_32BIT = 1;
  LIST_MODULES_64BIT = 2;
  LIST_MODULES_ALL = 3;

  SLMFLAG_NO_SYMBOLS = 4;

  {$IFNDEF JNI}
type
  t_enum_process_modules_ex = function(hProcess: HANDLE; lphModule: PHMODULE;
    cb: DWORD; var lpcbNeeded: DWORD; dw_filter_flag: DWORD): BOOL; stdcall;

type
  t_enum_process_modules = function(hProcess: HANDLE; lphModule: PHMODULE; cb: DWORD;
    var lpcbNeeded: DWORD): BOOL; stdcall;

type
  t_get_module_file_name_ex = function(hProcess: HANDLE; hModule: HMODULE;
    lpFilename: pchar; nSize: DWORD): DWORD; stdcall;
  {$ENDIF}

var
  {$IFNDEF JNI}
  enum_process_modules_ex: t_enum_process_modules_ex;
  EnumProcessModules: t_enum_process_modules;
  GetModuleFileNameEx: t_get_module_file_name_ex;
  {$ENDIF}

  symbol_lookup_callbacks: array [slStart..sl_failure] of array of t_symbol_lookup_callback;
  address_lookup_callbacks: array of t_address_lookup_callback;

  structure_element_list_callbacks: array of record
    structure_list_callback: t_structure_list_callback;
    element_list_callback: t_element_list_callback;
    end;

  databasepath: string;

  symbolloaderthreadcs: TCriticalSection;

function register_symbol_lookup_callback(callback: t_symbol_lookup_callback;
  cbp: t_symbol_lookup_callback_point): integer;
var
  i: integer;
begin
  for i := 0 to length(symbol_lookup_callbacks[cbp]) - 1 do
    if not assigned(symbol_lookup_callbacks[cbp][i]) then
    begin
      Result := i;
      symbol_lookup_callbacks[cbp][i] := callback;

      Result := Result or (integer(cbp) shl 29);
      exit;
    end;

  Result := length(symbol_lookup_callbacks[cbp]);
  setlength(symbol_lookup_callbacks[cbp], Result + 1);
  symbol_lookup_callbacks[cbp][Result] := callback;
  Result := Result or (integer(cbp) shl 29);
end;

procedure unregister_symbol_lookup_callback(id: integer);
var
  cbp: t_symbol_lookup_callback_point;
begin
  cbp := t_symbol_lookup_callback_point(id shr 29);
  id := id and $1FFFFFFF;

  if id < length(symbol_lookup_callbacks[cbp]) then
  begin
    {$ifdef windows}
    cleanup_lua_call(TMethod(symbol_lookup_callbacks[cbp][id]));
{$endif}
    symbol_lookup_callbacks[cbp][id] := nil;
  end;
end;

function register_address_lookup_callback(callback: t_address_lookup_callback): integer;
var
  i: integer;
begin
  for i := 0 to length(address_lookup_callbacks) - 1 do
    if not assigned(address_lookup_callbacks[i]) then
    begin
      Result := i;
      address_lookup_callbacks[i] := callback;
      exit;
    end;

  Result := length(address_lookup_callbacks);
  setlength(address_lookup_callbacks, Result + 1);
  address_lookup_callbacks[Result] := callback;
end;

procedure unregister_address_lookup_callback(id: integer);
begin
  if id < length(address_lookup_callbacks) then
  begin
    {$ifdef windows}
    cleanup_lua_call(TMethod(address_lookup_callbacks[id]));
{$endif}
    address_lookup_callbacks[id] := nil;
  end;
end;

function register_structure_and_element_list_callback(scallback: t_structure_list_callback;
  ecallback: t_element_list_callback): integer;
var
  i: integer;
begin
  for i := 0 to length(structure_element_list_callbacks) - 1 do
    if (not assigned(structure_element_list_callbacks[i].element_list_callback)) and
      (not assigned(structure_element_list_callbacks[i].element_list_callback)) then
    begin
      Result := i;
      structure_element_list_callbacks[i].structure_list_callback := scallback;
      structure_element_list_callbacks[i].element_list_callback := ecallback;
      exit;
    end;

  Result := length(structure_element_list_callbacks);
  setlength(structure_element_list_callbacks, Result + 1);
  structure_element_list_callbacks[Result].structure_list_callback := scallback;
  structure_element_list_callbacks[Result].element_list_callback := ecallback;
end;

procedure unregister_structure_and_element_list_callback(id: integer);
begin
  if id < length(structure_element_list_callbacks) then
  begin
    {$ifdef windows}
    cleanup_lua_call(TMethod(structure_element_list_callbacks[id].structure_list_callback));
    cleanup_lua_call(TMethod(structure_element_list_callbacks[id].element_list_callback));
{$endif}
    structure_element_list_callbacks[id].structure_list_callback := nil;
    structure_element_list_callbacks[id].element_list_callback := nil;
  end;
end;

procedure t_symbol_loader_thread_event.wait_till_done;
var
  waitingtime: dword;
begin
  waitingtime := 0;
  if waitingfrm <> nil then exit;

  while (ownersymhandler.symbolloaderthread <> nil) and (done.WaitFor(100) = wrTimeout) do
  begin
    if ((self is t_get_address_from_symbol_thread_event) or
      (self is t_get_symbol_from_address_thread_event)) and
      (ownersymhandler.symbolloaderthread.isloading) then break;

    if GetCurrentThreadId = MainThreadID then
    begin
      CheckSynchronize;

      Inc(waitingtime, 100);

      if waitingtime > 2000 then
      begin

        waitingfrm := tfrm_symbol_event_taking_long.Create(application);
        waitingfrm.slevent := self;

        if self is t_get_address_from_symbol_thread_event then
        begin
          waitingfrm.lbl_type.Caption := 'Symbol:';
          waitingfrm.lbl_symbol.Caption := symbolname;
        end
        else
        if self is t_get_symbol_from_address_thread_event then
        begin
          waitingfrm.lbl_type.Caption := 'Address:';
          waitingfrm.lbl_symbol.Caption := inttohex(address, 8);
          waitingfrm.cb_skip_all_symbols.Visible := False;
          waitingfrm.cb_skip_this_symbol.Visible := False;
        end
        else
        if self is t_get_structure_from_name_thread_event then
        begin
          waitingfrm.Caption := 'Retrieving structure data';
          waitingfrm.Label1.Caption := 'Currently fetching the structure data of:';
          waitingfrm.lbl_type.Caption := symbolname;
          waitingfrm.lbl_symbol.Visible := False;
          waitingfrm.Button1.Visible := False;
          waitingfrm.cb_skip_this_symbol.Visible := False;
          waitingfrm.cb_skip_all_symbols.Visible := False;
        end
        else
        if self is t_get_structure_list_thread_event then
        begin
          waitingfrm.Caption := 'Retrieving structure list';
          waitingfrm.Label1.Caption := 'Currently fetching the structure list. Please stand by...';
          waitingfrm.lbl_type.Caption := 'Count: ';
          waitingfrm.lbl_symbol.Caption :=
            IntToStr(t_get_structure_list_thread_event(Self).list.Count);
          waitingfrm.Button1.Visible := False;
          waitingfrm.cb_skip_this_symbol.Visible := False;
          waitingfrm.cb_skip_all_symbols.Visible := False;

          waitingfrm.list := t_get_structure_list_thread_event(Self).list;
        end;

        waitingfrm.done := done;
        if waitingfrm.ShowModal <> mrOk then
        begin
          if self is t_get_symbol_from_address_thread_event then
            ownersymhandler.symbolloaderthread.skip_address_to_symbol := True
          else
          if self is t_get_address_from_symbol_thread_event then
          begin
            if waitingfrm.cb_skip_this_symbol.Checked then
            begin
              if ownersymhandler.symbolloaderthread.skipList = nil then
                ownersymhandler.symbolloaderthread.skipList := TStringMap.Create(False);

              ownersymhandler.symbolloaderthread.skipList.Add(symbolname);
            end;

            if waitingfrm.cb_skip_all_symbols.Checked then
              ownersymhandler.symbolloaderthread.skip_all_symbols := True;

            abandoned := True;
          end;
          break;
        end;
      end;
    end;
  end;

  if waitingfrm <> nil then
    FreeAndNil(waitingfrm);
end;

constructor t_symbol_loader_thread_event.Create(sh: t_sym_handler);
begin
  InterlockedIncrement(instances);
  ownersymhandler := sh;
  done := tevent.Create(nil, True, False, '');

  outputdebugstring('new TSymbolLoaderThreadEvent of type ' + ClassName +
    '.  instances=' + IntToStr(instances));
end;

destructor t_symbol_loader_thread_event.Destroy;
begin
  InterlockedDecrement(instances);
  if done <> nil then
    done.Free;

  inherited Destroy;
end;

function enum_process_modules_ex_not_implemented(hProcess: HANDLE; lphModule: PHMODULE;
  cb: DWORD; var lpcbNeeded: DWORD; dw_filter_flag: DWORD): BOOL; stdcall;
begin
  {$ifndef jni}
  Result := EnumProcessModules(hProcess, lphModule, cb, lpcbNeeded);
  {$else}
  result:=false;
{$endif}
end;

procedure t_symbolloaderthread.load_dll_symbols(load_pdb: boolean; loadmodule: boolean);
{$IFDEF windows}
var need:dword;
    x: PPointerArray;
    i: integer;
    count: integer;
    modulename: pchar;
    modulelisttype: integer;

    mi: {$ifdef cpu32}IMAGEHLP_MODULE{$else}IMAGEHLP_MODULE64{$endif};
    offset: integer;

    path: pchar;
{$ENDIF}
begin
  {$ifdef windows}
  need:=0;

  modulelisttype:=LIST_MODULES_ALL;

  enum_process_modules_ex(thisprocesshandle,nil,0,need, modulelisttype);
  getmem(x,need);
  try
    if enum_process_modules_ex(thisprocesshandle,@x[0],need,need, modulelisttype) then
    begin

      count:=need div sizeof(pointer);

      getmem(modulename,1024);
      try
        if count>0 then
          amodulebase:=x[0];

        for i:=0 to count-1 do
        begin
          GetModuleFileNameEx(thisprocesshandle,ptrUint(x[i]),modulename,200);
          if loadmodule then
          begin
            if assigned(SymLoadModuleEx) then
              symLoadModuleEx(thisprocesshandle,0,pchar(modulename),nil,ptrUint(x[i]),0,nil,ifthen(load_pdb,0,SLMFLAG_NO_SYMBOLS))
            else
            begin
              if assigned(SymLoadModule64) then
                SymLoadModule64(thisprocesshandle,0,pchar(modulename),nil,ptrUint(x[i]),0)
              else
                exit;
            end;
          end;

          mi.SizeOfStruct:=sizeof(mi);
          if SymGetModuleInfo(thisprocesshandle, ptruint(x[i]), @mi) then
          begin
            if mi.SymType in [SymExport, SymNone] then
            begin
              setlength(modulelist.withoutdebuginfo,length(modulelist.withoutdebuginfo)+1);
              modulelist.withoutdebuginfo[length(modulelist.withoutdebuginfo)-1]:=mi;
            end
            else
            begin
              setlength(modulelist.withdebuginfo,length(modulelist.withdebuginfo)+1);
              modulelist.withdebuginfo[length(modulelist.withdebuginfo)-1]:=mi;
            end;
          end;
        end;
      finally
        freememandnil(modulename);

      end;
    end;
  finally
    freememandnil(x);

  end;

{$endif}
end;

procedure t_symbolloaderthread.load_driver_symbols(load_pdb: boolean);
{$IFDEF windows}
var need:dword;
    x: PPointerArray;
    i,c: integer;
    count: integer;
    drivername: pchar;
    driverpath: string;
    base: dword64;

    modulename: pchar;
    modulelisttype: integer;

    mi: {$ifdef cpu32}IMAGEHLP_MODULE{$else}IMAGEHLP_MODULE64{$endif};
    offset: integer;
    path: pchar;
    size: dword;
    is64bit: boolean;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  EnumDevicedrivers(nil,0,need);
  getmem(x,need*2);
  try
    if enumDevicedrivers(@x[0],need*2,need) then
    begin
      count:=need div sizeof(pointer);
      getmem(drivername,255);
      try
        for i:=0 to count-1 do
        begin
          c:=GetDeviceDriverFileNameA(x[i],drivername,200);
          if c<>0 then
          begin
            drivername[c]:=#0;
            driverpath:=drivername;
            driverpath:=StringReplace(driverpath,'\??\','',[]);
            driverpath:=StringReplace(driverpath,'\SystemRoot\',systemroot,[rfIgnoreCase]);

            if assigned(SymLoadModuleEx) then
              base:=SymLoadModuleEx(thisprocesshandle,0,pchar(driverpath),pchar(extractfilename(driverpath)),ptrUint(x[i]),0,nil,ifthen(load_pdb,0, SLMFLAG_NO_SYMBOLS))
            else
            begin
              if assigned(SymLoadModule64) then
                base:=SymLoadModule64(thisprocesshandle,0,pchar(driverpath),pchar(extractfilename(driverpath)),ptrUint(x[i]),0)
              else
                exit;
            end;

            mi.SizeOfStruct:=sizeof(mi);
            if SymGetModuleInfo(thisprocesshandle, ptruint(x[i]), @mi) then
            begin

              driverlist_mrew.Beginwrite;

              if driverlistpos>=length(driverlist) then
                setlength(driverlist,length(driverlist)+64);

              driverlist[driverlistpos].modulename:=extractfilename(driverpath);
              driverlist[driverlistpos].modulepath:=driverpath;
              driverlist[driverlistpos].is_system_module:=true;
              driverlist[driverlistpos].baseaddress:=qword(x[i]);

              if peinfo_getimagesizefromfile(driverpath,size) then
                driverlist[driverlistpos].basesize:=size
              else
                driverlist[driverlistpos].basesize:=4096;

              driverlist[driverlistpos].is64bitmodule:=Is64bitOS;

              inc(driverlistpos);
              if driverlistpos>=length(driverlist) then
                setlength(driverlist,length(driverlist)+64);

              driverlist_mrew.Endwrite;

              if (mi.SymType in [SymExport, SymNone]) then
              begin
                setlength(modulelist.withoutdebuginfo,length(modulelist.withoutdebuginfo)+1);
                modulelist.withoutdebuginfo[length(modulelist.withoutdebuginfo)-1]:=mi;
              end
              else
              begin
                setlength(modulelist.withdebuginfo,length(modulelist.withdebuginfo)+1);
                modulelist.withdebuginfo[length(modulelist.withdebuginfo)-1]:=mi;
              end;

            end;
          end;
        end;
      finally
        freememandnil(drivername);

      end;
    end;
  finally
    freememandnil(x);

  end;
{$ENDIF}
end;

procedure t_symbolloaderthread.finished_loading_symbols;
begin
  if (not targetself) and (symhandler <> nil) then symhandler.notify_finished_loading_symbols;
end;

type
  PIMAGEHLP_STACK_FRAME = ^TIMAGEHLP_STACK_FRAME;

  TIMAGEHLP_STACK_FRAME = record
    InstructionOffset: ULONG64;
    ReturnOffset: ULONG64;
    FrameOffset: ULONG64;
    StackOffset: ULONG64;
    BackingStoreOffset: ULONG64;
    FuncTableEntry: ULONG64;
    Params: array[0..3] of ULONG64;
    Reserved: array[0..4] of ULONG64;
    Virtual: BOOL;
    Reserved2: ULONG;
  end;
  IMAGEHLP_STACK_FRAME = TIMAGEHLP_STACK_FRAME;
  LPIMAGEHLP_STACK_FRAME = PIMAGEHLP_STACK_FRAME;

function symflags_to_string(symflags: dword): string;
var
  s: string;
begin
  {$IFDEF WINDOWS}
  s:='';
  if (symFlags and SYMFLAG_VALUEPRESENT)>0 then
    s:=s+'VALUEPRESENT ';
  if (symFlags and SYMFLAG_REGISTER)>0 then
    s:=s+'REGISTER ';
  if (symflags and SYMFLAG_REGREL)>0 then
    s:=s+'REGREL ';
  if (symflags and SYMFLAG_FRAMEREL)>0 then
    s:=s+'FRAMEREL ';
  if (symflags and SYMFLAG_PARAMETER)>0 then
    s:=s+'PARAMETER ';
  if (symflags and SYMFLAG_LOCAL)>0 then
    s:=s+'LOCAL ';
  if (symflags and SYMFLAG_CONSTANT)>0 then
    s:=s+'CONSTANT ';
  if (symflags and SYMFLAG_EXPORT)>0 then
    s:=s+'EXPORTED ';
  if (symflags and SYMFLAG_FORWARDER)>0 then
    s:=s+'FORWARDER ';
  if (symflags and SYMFLAG_FUNCTION)>0 then
    s:=s+'FUNCTION ';
  if (symflags and SYMFLAG_VIRTUAL)>0 then
    s:=s+'VIRTUAL ';
  if (symflags and SYMFLAG_THUNK)>0 then
    s:=s+'THUNK ';
  if (symflags and SYMFLAG_TLSREL)>0 then
    s:=s+'TLSREL ';

  result:=s;
{$ENDIF}
end;

function GetTypeName(h: HANDLE; modbase: uint64; index: integer; infinitycheck: integer = 3): string;
var
  x: dword;
  type_symtag: t_sym_tag_enum;
  Name: PWCHAR;
begin
  {$IFDEF WINDOWS}
  result:='';
  if infinitycheck<=0 then exit;

  if SymGetTypeInfo(h, modbase, index, TI_GET_SYMTAG, @type_symtag) then
  begin

    case type_symtag of
      sym_tag_base_type:
      begin
        x:=0;
        if SymGetTypeInfo(h, ModBase, index, TI_GET_BASETYPE, @x) then
        begin
          case t_basic_type(x) of
            bt_no_type: result:='NoType';
            bt_void: result:='VOID';
            btChar: result:='CHAR';
            bt_w_char: result:='WCHAR';
            bt_int: result:='INT';
            bt_u_int: result:='UINT';
            bt_float: result:='FLOAT';
            bt_bcd: result:='BCD';
            bt_bool: result:='BOOL';
            bt_long: result:='LONG';
            bt_u_long: result:='ULONG';
            btCurrency: result:='CURRENCY';
            bt_date: result:='DATE';
            btVariant: result:='VARIANT';
            bt_complex: result:='COMPLEX';
            bt_bit: result:='BIT';
            bt_bstr:result:='BTSTR';
            bt_hresult: result:= 'HRESULT';
            else
              result:='BasicType'+inttostr(x);
          end;

        end;
      end;

      sym_tag_pointer_type:
      begin
      end;

      sym_tag_udt:
      begin
        name:=nil;
        if SymGetTypeInfo(h, ModBase, index, TI_GET_SYMNAME, @name) then
        begin
          result:=name;
          LocalFree(PTRUINT(name));
        end;
      end;

      sym_tag_array_type:
      begin
        if SymGetTypeInfo(h, ModBase, index, TI_GET_ARRAYINDEXTYPEID, @x) then
          result:=GetTypeName(h, modbase, x, infinitycheck-1)+'[]'
        else
          result:='[]';
      end;

      sym_tag_enum:
      begin
        name:=nil;
        if SymGetTypeInfo(h, ModBase, index, TI_GET_SYMNAME, @name) then
        begin
          result:='enum '+name;
          LocalFree(PTRUINT(name));
        end;
      end;

      sym_tag_function_type:
      begin
        result:='(function)';
      end;

      sym_tag_v_table_shape:
      begin
        result:='<vtable>';
      end;

      else
      begin

      end;

    end;

  end;

  if index=9390 then
  begin
    OutputDebugString('returning');
  end;
{$ENDIF}

end;

function reg_to_string(reg: integer): string;
begin
  Result := '';

  case reg of
    CV_REG_NONE: Result := '';
    CV_ALLREG_ERR: Result := 'ERR';
    CV_ALLREG_TEB: Result := 'TEB';
    CV_ALLREG_TIMER: Result := 'TIMER';
    CV_ALLREG_EFAD1: Result := 'EFAD1';
    CV_ALLREG_EFAD2: Result := 'EFAD2';
    CV_ALLREG_EFAD3: Result := 'EFAD3';
    CV_ALLREG_VFRAME: Result := 'VFRAME';
    CV_ALLREG_HANDLE: Result := 'HANDLE';
    CV_ALLREG_PARAMS: Result := 'PARAMS';
    CV_ALLREG_LOCALS: Result := 'LOCALS';
    CV_ALLREG_TID: Result := 'TID';
    CV_ALLREG_ENV: Result := 'ENV';
    CV_ALLREG_CMDLN: Result := 'CMDLN';
    CV_AMD64_RAX: Result := 'RAX';
    CV_AMD64_RCX: Result := 'RCX';
    CV_AMD64_RDX: Result := 'RDX';
    CV_AMD64_RBX: Result := 'RBX';
    CV_AMD64_RSP: Result := 'RSP';
    CV_AMD64_RBP: Result := 'RBP';
    CV_AMD64_RSI: Result := 'RSI';
    CV_AMD64_RDI: Result := 'RDI';
    CV_AMD64_R8: Result := 'R8';
    CV_AMD64_R9: Result := 'R9';
    CV_AMD64_R10: Result := 'R10';
    CV_AMD64_R11: Result := 'R11';
    CV_AMD64_R12: Result := 'R12';
    CV_AMD64_R13: Result := 'R13';
    CV_AMD64_R14: Result := 'R14';
    CV_AMD64_R15: Result := 'R15';

    CV_AMD64_R8B: Result := 'R8B';
    CV_AMD64_R9B: Result := 'R9B';
    CV_AMD64_R10B: Result := 'R10B';
    CV_AMD64_R11B: Result := 'R11B';
    CV_AMD64_R12B: Result := 'R12B';
    CV_AMD64_R13B: Result := 'R13B';
    CV_AMD64_R14B: Result := 'R14B';
    CV_AMD64_R15B: Result := 'R15B';

    CV_AMD64_R8W: Result := 'R8W';
    CV_AMD64_R9W: Result := 'R9W';
    CV_AMD64_R10W: Result := 'R10W';
    CV_AMD64_R11W: Result := 'R11W';
    CV_AMD64_R12W: Result := 'R12W';
    CV_AMD64_R13W: Result := 'R13W';
    CV_AMD64_R14W: Result := 'R14W';
    CV_AMD64_R15W: Result := 'R15W';

    CV_AMD64_R8D: Result := 'R8D';
    CV_AMD64_R9D: Result := 'R9D';
    CV_AMD64_R10D: Result := 'R10D';
    CV_AMD64_R11D: Result := 'R11D';
    CV_AMD64_R12D: Result := 'R12D';
    CV_AMD64_R13D: Result := 'R13D';
    CV_AMD64_R14D: Result := 'R14D';
    CV_AMD64_R15D: Result := 'R15D';

    CV_REG_EAX: Result := 'EAX';
    CV_REG_ECX: Result := 'ECX';
    CV_REG_EDX: Result := 'EDX';
    CV_REG_EBX: Result := 'EBX';
    CV_REG_ESP: Result := 'ESP';
    CV_REG_EBP: Result := 'EBP';
    CV_REG_ESI: Result := 'ESI';
    CV_REG_EDI: Result := 'EDI';
    else
      Result := '? (' + IntToStr(reg) + ')';
  end;

end;

function get_position_from_sym_info(pSymInfo: PSYMBOL_INFO): string;
var
  addressString: string;
begin
  Result := '';

  {$IFDEF windows}
  result:=reg_to_string(pSymInfo.reg);
  if (pSymInfo.Address<>0) then
  begin
    addressString:=int_to_hex_signed(LONG64(pSymInfo.Address),1);

    if (result<>'') then
    begin
      if LONG64(pSymInfo.Address)>0 then
        result:=result+'+'+addressString
      else
        result:=result+addressString;

    end
    else
      result:=addressString;

  end;
{$ENDIF}
end;

function ES2(pSymInfo: PSYMBOL_INFO; SymbolSize: ULONG; UserContext: pointer): BOOL; stdcall;
var
  s: string;
  slt: t_symbolloaderthread;

  isparam: boolean;

  esde: t_extra_symbol_data_entry;
begin
  {$IFDEF WINDOWS}

  result:=false;
  if pSymInfo.NameLen=0 then
    exit;

  slt:=t_symbolloaderthread(UserContext);
  if slt.targetself then exit(false);
  if slt.terminated then exit;

  isparam:=(pSymInfo.Flags and SYMFLAG_PARAMETER)>0;

  try
    s:=GetTypeName(slt.thisprocesshandle, pSymInfo.ModBase, pSymInfo.TypeIndex);
  except
    OutputDebugString('GetTypeName failure');
  end;

  result:=(not slt.terminated);

{$ENDIF}
end;

var
  es2address: pointer = @es2;

{$IFDEF windows}
var SES:function(hProcess:THANDLE; BaseOfDll:ULONG64; Mask:LPCSTR; EnumSymbolsCallback:pointer; UserContext:pointer):BOOL;stdcall;

{$ENDIF}

procedure t_symbolloaderthread.enumerate_extended_debug_symbols;
var
  i: integer;
  max: integer;
  c: PIMAGEHLP_STACK_FRAME;

  esd: t_extra_symbol_data;

  d: hmodule;
begin
  {$IFDEF WINDOWS}

  try
    if not assigned(ses) then
    begin
      d:=loadlibrary('dbghelp.dll');
      ses:=getprocaddress(d,'SymEnumSymbols');
    end;

    if self.symbollist.extra_symbol_data_list=nil then exit;

    outputdebugstring('self.symbollist.ExtraSymbolDataList.Count='+inttostr(self.symbollist.extra_symbol_data_list.Count)+#13#10);
    max:=self.symbollist.extra_symbol_data_list.Count;
    for i:=0 to max-1 do
    begin
      extended_debug_symbol_progress:=(i*100) div max;

      esd:=t_extra_symbol_data(self.symbollist.extra_symbol_data_list[i]);

      if (not esd.forwarder) and (not esd.filledin) and (esd.symboladdress<>0) then
      begin
        if terminated then exit;

        self.extra_symbol_data:=esd;

        getmem(c,sizeof(c)*2+1024);
        ZeroMemory(c, sizeof(c)*2+1024);

        c.InstructionOffset:=self.extra_symbol_data.symboladdress;
        if assigned(SymSetContext) then
        begin
          SymSetContext(self.thisprocesshandle, IMAGEHLP.PIMAGEHLP_STACK_FRAME(c), nil);

          SES(self.thisprocesshandle, 0, '*', @es2, self);
        end;
        self.extra_symbol_data.filledin:=true;

        freemem(c);
      end;
    end;

  except
    on e:exception do
    begin
      outputdebugstring('EnumerateExtendedDebugSymbols: Unexpected exception: '+e.message+#13#10);
    end;
  end;
{$ENDIF}
end;

{$ifdef windows}
function ES(pSymInfo:PSYMBOL_INFO; SymbolSize:ULONG; UserContext:pointer):BOOL;stdcall;
var
  self: t_symbolloaderthread;
  s: string;
  sym: pce_symbol_info;

  extra_symbol_data: t_extra_symbol_data;

begin
  try
    self:=t_symbolloaderthread(UserContext);

    if symbolsize>64*1024 then
      symbolsize:=64*1024;

    result:=true;
    if pSymInfo.NameLen=0 then
      exit;

    s:=pchar(@pSymInfo.Name);

    self.process_thread_events;

    if self.current_module_is_not_standard then
      s:='_'+s;

    if (t_sym_tag_enum(pSymInfo.Tag)=sym_tag_function) then
    begin
      if not self.pdbonly then exit(true);

      extra_symbol_data:=t_extra_symbol_data.create;
      self.symbollist.add_extra_symbol_data(extra_symbol_data);

      extra_symbol_data.symboladdress:=pSymInfo.Address;
    end
    else
      extra_symbol_data:=nil;

    if (SYMFLAG_FORWARDER and pSymInfo.Flags)<>0 then
    begin
      extra_symbol_data:=t_extra_symbol_data.create;
      self.symbollist.add_extra_symbol_data(extra_symbol_data);
      extra_symbol_data.symboladdress:=pSymInfo.Address;
      extra_symbol_data.forwarder:=true;
    end;

    if self.pdbonly then
      if self.symbollist.FindSymbol(self.current_module_name+'.'+s)<>nil then
        exit(not self.terminated);

    sym:=self.symbollist.AddSymbol(self.current_module_name, self.current_module_name+'.'+s, pSymInfo.Address, symbolsize,false, extra_symbol_data);
    sym:=self.symbollist.AddSymbol(self.current_module_name, s, pSymInfo.Address, symbolsize,true, extra_symbol_data);

    result:=not self.terminated;

  except
    on e:exception do
    begin
      OutputDebugString('EnumSymbols callback error:'+e.message);
    end;

  end;
end;

function ET(pSymInfo:PSYMBOL_INFO; SymbolSize:ULONG; UserContext:pointer):BOOL;stdcall;
var s: string;
  self: t_symbolloaderthread;
  size: qword;
  childrencount: integer;
  fcp: PTiFindChildrenParams;
  i: integer;
  name: pwchar;

  l: tstringlist;

  q: TSQLQuery;

  typetype: dword;
  typename: string;
  typeid: integer;
  basetype: integer;

  typesymtag: t_sym_tag_enum;

  element: record
    name: string;
    basetype: DWORD;
    typeid: dword;
    offset: dword;
    bitpos: dword;
    tag: t_sym_tag_enum;
  end;

begin
  self:=t_symbolloaderthread(UserContext);
  if self.terminated then exit(false);

  q:=self.current_symbol_data_base_query_object;

  typename:=pchar(@pSymInfo.Name);
  typeid:=pSymInfo.TypeIndex;

  if SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, typeid, TI_GET_SYMTAG, @typesymtag) then
  begin

    case typesymtag of
      sym_tag_enum: exit(true);
      sym_tag_udt,sym_tag_base_class,sym_tag_friend:;
      else
        exit(true);
    end;

    childrencount:=0;
    SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, pSymInfo.TypeIndex, TI_GET_CHILDRENCOUNT, @childrencount);
    if childrencount>0 then
    begin
      size:=0;
      SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, pSymInfo.TypeIndex, TI_GET_LENGTH, @size);
      if size>0 then
      begin

        q.sql.text:='select * from structures where moduleid=:moduleid and typeid=:typeid';
        q.ParamByName('moduleid').AsInteger:=self.currentmoduleid;
        q.ParamByName('typeid').AsInteger:=typeid;
        q.Active:=true;
        i:=q.RecordCount;
        q.Active:=false;

        if i>0 then exit(true);

        q.SQL.Text:='insert into structures(moduleid, typeid, tablename, length) values(:moduleid, :typeid, :tablename, :length)';
        q.ParamByName('moduleid').AsInteger:=self.currentmoduleid;
        q.ParamByName('typeid').AsInteger:=typeid;
        q.ParamByName('tablename').AsString:=typename;
        q.ParamByName('length').AsInteger:=size;
        q.Prepare;
        q.ExecSQL;

        fcp:=nil;
        getmem(fcp, sizeof(TI_FINDCHILDREN_PARAMS)+childrencount*4);
        try
          zeromemory(fcp, sizeof(TI_FINDCHILDREN_PARAMS)+childrencount*4);
          fcp.Count:=childrencount;
          SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, pSymInfo.TypeIndex, TI_FINDCHILDREN, fcp);

          for i:=0 to fcp.count-1 do
          begin
            name:=nil;
            SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, fcp.ChildId[i], TI_GET_SYMNAME, @name);

            if (name<>nil) then
            begin
              element.name:=name;
              LocalFree(PTRUINT(name));

              SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, fcp.ChildId[i], TI_GET_BASETYPE, @element.basetype);
              SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, fcp.ChildId[i], TI_GET_OFFSET, @element.offset);
              SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, fcp.ChildId[i], TI_GET_BITPOSITION, @element.bitpos);

              element.typeid:=0;
              SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, fcp.ChildId[i], TI_GET_TYPEID, @element.typeid);

              element.tag:=sym_tag_null;
              SymGetTypeInfo(self.thisprocesshandle, pSymInfo.ModBase, element.typeid, TI_GET_SYMTAG, @element.tag);

              q.SQL.Text:='insert into elements(moduleid, typeid, elementnr, elementname, offset, basetype, type, tag) values(:moduleid, :typeid, :elementnr, :elementname, :offset, :basetype, :type, :tag)';
              q.ParamByName('moduleid').AsInteger:=self.currentmoduleid;
              q.ParamByName('typeid').AsInteger:=typeid;
              q.ParamByName('elementnr').AsInteger:=i;
              q.ParamByName('elementname').AsString:=element.name;
              q.ParamByName('offset').AsInteger:=element.offset;
              q.ParamByName('basetype').AsInteger:=element.basetype;
              q.ParamByName('type').AsInteger:=element.typeid;
              q.ParamByName('tag').AsInteger:=dword(element.tag);
              q.Prepare;
              q.ExecSQL;
            end;
          end;

        finally
          if fcp<>nil then
            freememandnil(fcp);
        end;

      end;
    end;

    self.process_thread_events;
  end;

  result:=true;
end;

procedure t_symbolloaderthread.enumerate_structures;
var
  list: array of record
    modulebase: uintptr;
    modulepath: string;
    modulename: string;
  end;
  i,j: integer;

  usedtempdir: string;
  symbolpath: string;
  r: boolean;
  l: tstringlist;

  q: TSQLQuery=nil;

  t: TSQLTransaction=nil;

  ts: dword;

  err: integer;

  has_struct_info: boolean;
begin
  if is_trainer then exit;
  if terminated then exit;

  try
    symhandler.modulelist_mrew.BeginRead;
    setlength(list,symhandler.modulelistpos);
    for i:=0 to symhandler.modulelistpos-1 do
    begin
      list[i].modulebase:=symhandler.modulelist[i].baseaddress;
      list[i].modulepath:=symhandler.modulelist[i].modulepath;
      list[i].modulename:=symhandler.modulelist[i].modulename;
    end;
    symhandler.modulelist_mrew.EndRead;

    driverlist_mrew.Beginread;
    j:=length(list);
    setlength(list, length(list)+driverlistpos);
    for i:=0 to driverlistpos-1 do
    begin
      list[j+i].modulebase:=driverlist[i].baseaddress;
      list[j+i].modulepath:=driverlist[i].modulepath;
      list[j+i].modulename:=driverlist[i].modulename;
    end;
    driverlist_mrew.Endread;

    if (length(trim(tempdiralternative))>2) and dontusetempdir then
      usedtempdir:=trim(tempdiralternative)
    else
      usedtempdir:=GetTempDir;

    symbolpath:=usedtempdir+strDebloatEngine+' Symbols'+pathdelim;
    ForceDirectory(symbolpath);

    InitializeSQLite;
    if sqlite3_threadsafe()=0 then exit;
    sqlite3_config(SQLITE_CONFIG_SERIALIZED);

    symbol_data_base_path:=symbolpath+'structures.sqlite';

    current_symbol_data_base:=TSQLite3Connection.Create(nil);
    current_symbol_data_base.DatabaseName:=symbol_data_base_path;

    t:=TSQLTransaction.Create(nil);
    t.DataBase:=current_symbol_data_base;

    q:=TSQLQuery.Create(nil);
    q.DataBase:=current_symbol_data_base;
    q.Transaction:=t;

    try
      current_symbol_data_base.Connected:=true;
      l:=nil;
      try
        t.StartTransaction;

        l:=tstringlist.create;

        current_symbol_data_base.GetTableNames(l);
        if (l.IndexOf('modules')=-1) then
        begin
          q.SQL.Text:='create table modules(moduleid INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, modulename varchar(255) NOT NULL, timestamp int NOT NULL, UNIQUE (modulename, timestamp))';
          q.ExecSQL;
        end;

        if (l.IndexOf('structures')=-1) then
        begin
          q.SQL.Text:='create table structures(moduleid INTEGER NOT NULL, typeid INTEGER NOT NULL, tablename varchar(255) NOT NULL, length INTEGER NOT NULL, PRIMARY KEY (moduleid, typeid))';
          q.ExecSQL;

          q.SQL.Text:='create index namelookup on structures(moduleid, tablename)';
          q.ExecSQL;
        end;

        if (l.IndexOf('elements')=-1) then
        begin
          q.SQL.Text:='create table elements(moduleid INTEGER NOT NULL, typeid INTEGER NOT NULL, elementnr INTEGER NOT NULL, elementname varchar(255) NOT NULL, offset INTEGER, basetype INTEGER, type INTEGER, tag INTEGER, PRIMARY KEY (moduleid, typeid, elementnr))';
          q.ExecSQL;
        end;

        t.Action:=caCommit;
        t.EndTransaction;
      finally
        if l<>nil then
          freeandnil(l);
      end;

      current_symbol_data_base_transaction:=t;
      current_symbol_data_base_query_object:=q;

      for i:=0 to length(list)-1 do
      begin
        process_thread_events;

        has_struct_info:=false;

        t.action:=caRollback;
        t.StartTransaction;

        ts:=FileAgeUTF8(list[i].modulepath);

        q.SQL.Text:='select moduleid from modules where modulename=:modulename and timestamp=:ts';

        q.ParamByName('modulename').AsString:=list[i].modulename;
        q.ParamByName('ts').AsInteger:=ts;
        q.Prepare;

        q.Active:=true;
        if q.RecordCount=0 then
        begin
          q.Active:=false;
          q.SQL.Clear;
          q.SQL.text:='INSERT INTO modules (modulename, timestamp) VALUES (:modulename, :ts)';
          q.Prepare;
          q.ParamByName('modulename').AsString:=list[i].modulename;
          q.ParamByName('ts').AsInteger:=ts;
          q.ExecSQL;

          currentmoduleid:=current_symbol_data_base.GetInsertID;

          r:=SymEnumTypes(self.thisprocesshandle, list[i].modulebase, @ET, self);

          if r then
            has_struct_info:=true;
        end
        else
        begin
          r:=false;
          has_struct_info:=true;
          currentmoduleid:=q.FieldByName('moduleid').AsInteger;
        end;

        q.Active:=false;

        if r then
          t.Action:=caCommit
        else
          t.Action:=caRollback;

        t.EndTransaction;

        if terminated then exit;

        if has_struct_info then
        begin
          symhandler.modulelist_mrew.BeginRead;
          for j:=0 to symhandler.modulelistpos-1 do
          begin
            if symhandler.modulelist[j].baseaddress=list[i].modulebase then
            begin
              symhandler.modulelist[j].has_struct_info:=true;
              symhandler.modulelist[j].database_module_id:=currentmoduleid;
              break;
            end;
          end;
          symhandler.modulelist_mrew.EndRead;

          driverlist_mrew.BeginRead;
          for j:=0 to driverlistpos-1 do
          begin
            if driverlist[j].baseaddress=list[i].modulebase then
            begin
              driverlist[j].has_struct_info:=true;
              driverlist[j].database_module_id:=currentmoduleid;
              break;
            end;
          end;
          driverlist_mrew.EndRead;
        end;
      end;

    finally
      if q<>nil then
        freeandnil(q);

      if t<>nil then
        freeandnil(t);

      if current_symbol_data_base<>nil then
        freeandnil(current_symbol_data_base);
    end;

  except
    on e: exception do
    begin
      outputdebugstring(pchar('TSymbolloaderthread.EnumerateStructures:'+e.message));
    end;
  end;

  has_enumerated_all_structures:=true;
end;

function EM(ModuleName:PSTR; BaseOfDll:dword64; UserContext:pointer):bool;stdcall;
var
  self: t_symbolloaderthread;
  mi: tmoduleinfo;
  i: integer;

begin
  result:=false;

  {$IFNDEF UNIX}
  self:=t_symbolloaderthread(UserContext);
  self.current_modulename_mrew.beginwrite;
  self.current_module_name:=ModuleName;
  self.current_modulename_mrew.endwrite;

  if symhandler.get_module_by_address(baseofdll, mi) then
    self.current_module_is_not_standard:=ProcessHandler.is64Bit<>mi.is64bitmodule
  else
    self.current_module_is_not_standard:=false;

  self.process_thread_events;

  if self.pdbonly then
  begin
    for i:=0 to length(self.modulelist.withdebuginfo)-1 do
      if self.ModuleList.withdebuginfo[i].BaseOfImage=baseofdll then
      begin
        result:=(not self.terminated) and (SymEnumSymbols(self.thisprocesshandle, baseofdll,nil, @ES, self));

        result:=true;
        break;
      end;
  end
  else
    result:=(not self.terminated) and (SymEnumSymbols(self.thisprocesshandle, baseofdll, nil, @ES, self));

  self.process_thread_events;

  if self.terminated then exit;
  if symhandler=nil then exit;

  if result then
    symhandler.mark_module_as_loaded(baseofdll)
  else
    result:=true;

  inc(self.enumerated_modules);

  self.fprogress:=ceil((self.enumerated_modules / self.modulecount) * 100);
  {$ENDIF}
end;
{$endif}

function t_symbolloaderthread.network_es(modulename: string; symbolname: string;
  address: ptruint; size: integer; secondary: boolean): boolean;
begin

  if (GetCurrentThreadID = MainThreadID) and (waitingfrm <> nil) then exit(False);

  symbollist.AddSymbol(modulename, modulename + '.' + symbolname, Address, size, secondary);
  symbollist.AddSymbol(modulename, symbolname, Address, size, True);
  Result := not terminated;
end;

function t_symbolloaderthread.get_address_from_symbol(symbol: string): ptruint;
var
  afste: t_get_address_from_symbol_thread_event;
begin
  if GetCurrentThreadId = self.ThreadID then
    raise Exception.Create('Do not call getAddressFromSymbol from inside the symbolloaderthread');

  if skip_all_symbols then exit(0);
  if (skipList <> nil) and (skipList.Values[symbol]) then exit(0);
  if (GetCurrentThreadID = MainThreadID) and (waitingfrm <> nil) then exit(0);
  if trim(symbol) = '' then exit(0);
  if (symbol[1] in ['#', '(']) then exit(0);
  if (pos(' ', symbol) > 0) then exit(0);

  if (symbol = 'DWORD') or (symbol = 'PTR') then exit(0);

  afste := t_get_address_from_symbol_thread_event.Create(owner);
  afste.symbolname := symbol;

  symbolloaderthreadeventqueue_cs.enter;
  symbolloaderthreadeventqueue.add(afste);
  symbolloaderthreadeventqueue_cs.leave;
  symbolloaderthreadeventevent.SetEvent;

  afste.wait_till_done;
  Result := afste.address;

  if not afste.abandoned then
  begin
    symbolloaderthreadeventqueue_cs.enter;
    symbolloaderthreadeventqueue.Remove(afste);
    FreeAndNil(afste);
    symbolloaderthreadeventqueue_cs.leave;
  end;
end;

function t_symbolloaderthread.get_symbol_from_address(address: ptruint): string;
var
  sfate: t_get_symbol_from_address_thread_event;
begin
  if GetCurrentThreadId = self.ThreadID then
    raise Exception.Create('Do not call getAddressFromSymbol from inside the symbolloaderthread');

  if skip_address_to_symbol then exit('');
  if address < $10000 then exit('');

  sfate := t_get_symbol_from_address_thread_event.Create(owner);
  sfate.address := address;

  symbolloaderthreadeventqueue_cs.enter;
  symbolloaderthreadeventqueue.add(sfate);
  symbolloaderthreadeventqueue_cs.leave;
  symbolloaderthreadeventevent.SetEvent;

  sfate.wait_till_done;
  Result := sfate.symbolname;

  if not sfate.abandoned then
  begin
    symbolloaderthreadeventqueue_cs.enter;
    symbolloaderthreadeventqueue.Remove(sfate);
    FreeAndNil(sfate);
    symbolloaderthreadeventqueue_cs.leave;
  end;
end;

procedure t_symbolloaderthread.get_structure_from_name(struct_name: string; elements: TStringList);
var
  gsfnte: t_get_structure_from_name_thread_event;
begin
  if GetCurrentThreadId = self.ThreadID then
    raise Exception.Create('Do not call getAddressFromSymbol from inside the symbolloaderthread');
  if struct_name = '' then exit;
  if elements = nil then exit;

  gsfnte := t_get_structure_from_name_thread_event.Create(owner);
  gsfnte.symbolname := struct_name;
  gsfnte.structure := elements;

  symbolloaderthreadeventqueue_cs.enter;
  symbolloaderthreadeventqueue.add(gsfnte);
  symbolloaderthreadeventqueue_cs.leave;
  symbolloaderthreadeventevent.SetEvent;

  gsfnte.wait_till_done;

  if not gsfnte.abandoned then
  begin
    symbolloaderthreadeventqueue_cs.enter;
    symbolloaderthreadeventqueue.Remove(gsfnte);
    FreeAndNil(gsfnte);
    symbolloaderthreadeventqueue_cs.leave;
  end;
end;

procedure t_symbolloaderthread.get_structure_list(l: TStringList);
var
  gslte: t_get_structure_list_thread_event;
begin
  if GetCurrentThreadId = self.ThreadID then
    raise Exception.Create('Do not call getAddressFromSymbol from inside the symbolloaderthread');
  if l = nil then exit;

  gslte := t_get_structure_list_thread_event.Create(owner);
  gslte.list := l;

  symbolloaderthreadeventqueue_cs.enter;
  symbolloaderthreadeventqueue.add(gslte);
  symbolloaderthreadeventqueue_cs.leave;
  symbolloaderthreadeventevent.SetEvent;

  gslte.wait_till_done;

  if not gslte.abandoned then
  begin
    symbolloaderthreadeventqueue_cs.enter;
    symbolloaderthreadeventqueue.Remove(gslte);
    FreeAndNil(gslte);
    symbolloaderthreadeventqueue_cs.leave;
  end;

end;

{$ifdef windows}
function symbolsearch(pSymInfo: PSYMBOL_INFO; SymbolSize: ULONG; UserContext: Pointer): BOOL; stdcall;
begin
  if (pSymInfo^.NameLen<>0) and (pSymInfo^.Address<>0) then
  begin
    pptruint(UserContext)^:=pSymInfo^.address;
    result:=false;
  end
  else
    result:=true;

end;
{$endif}

function GSLET(pSymInfo: PSYMBOL_INFO; SymbolSize: ULONG; UserContext: pointer): BOOL; stdcall;
var
  list: TStringList;
begin
  list := TStringList(UserContext);
  list.AddObject(PChar(@pSymInfo.Name[0]), TObject(psyminfo.TypeIndex));

  Result := True;
end;

procedure t_symbolloaderthread.te_get_structure_list(list: TStringList);
var
  i: integer;
begin

  {$ifdef windows}
  if structure_list=nil then
  begin
    structure_list:=tstringlist.create;

    for i:=0 to length(modulelist.withdebuginfo)-1 do
    begin
      if SymEnumTypes(self.thisprocesshandle, modulelist.withdebuginfo[i].BaseOfImage, @GSLET, list) then
      asm
      nop
      end;
    end;

    structure_list.Assign(list);
  end
  else
    list.assign(structure_list);

{$endif}
end;

procedure t_symbolloaderthread.te_get_structure_from_name(Name: string; structure: TStringList);
{$ifdef windows}
var
  has_module_specifier: boolean;
  pSymInfo: PSYMBOL_INFO;
  i,j: integer;

  modulename: string;

  err: integer;
  base: qword;
  pname: pchar;

  typeid: ulong;

  childrencount: dword;

  size: ULONG64;
  fcp: PTiFindChildrenParams;

  ename: string;
  wname: pwidechar;

  element: tdb_element_info;
{$endif}
begin
  {$ifdef windows}
  has_module_specifier:=false;
  getmem(pSymInfo,sizeof(TSYMBOL_INFO)+100);
  modulename:='';

  for i:=1 to length(name)-1 do
  begin
    if name[i]='.' then
    begin
      name[i]:='!';
      has_module_specifier:=true;
    end;
  end;

  if has_module_specifier then
  begin
    i:=pos('!',name);
    modulename:=copy(name, 1,i-1);
    name:=copy(name, i+1);
  end;

  for i:=0 to length(modulelist.withdebuginfo)-1 do
  begin
    if (not has_module_specifier) or (modulelist.withdebuginfo[i].ModuleName=modulename) then
    begin
      base:=modulelist.withdebuginfo[i].BaseOfImage;
      pname:=StrNew(pchar(name));

      zeromemory(pSymInfo, sizeof(TSYMBOL_INFO)+100);
      pSymInfo^.SizeOfStruct:=sizeof(TSYMBOL_INFO);
      pSymInfo^.MaxNameLen:=99;

      if SymGetTypeFromName(thisprocesshandle, base, pname, pointer(pSymInfo)) then
      begin
        typeid:=pSymInfo^.TypeIndex;
        childrencount:=0;
        SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, pSymInfo^.TypeIndex, TI_GET_CHILDRENCOUNT, @childrencount);
        if childrencount>0 then
        begin
          size:=0;
          SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, pSymInfo^.TypeIndex, TI_GET_LENGTH, @size);
          if size>0 then
          begin
            getmem(fcp, sizeof(TI_FINDCHILDREN_PARAMS)+childrencount*4);
            zeromemory(fcp, sizeof(TI_FINDCHILDREN_PARAMS)+childrencount*4);
            fcp.Count:=childrencount;
            SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, pSymInfo^.TypeIndex, TI_FINDCHILDREN, fcp);

            for j:=0 to fcp.count-1 do
            begin
              wname:=nil;
              SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, fcp.ChildId[j], TI_GET_SYMNAME, @wname);
              if wname<>nil then
              begin
                ename:=wname;
                LocalFree(PTRUINT(wname));

                element:=tdb_element_info.Create;
                SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, fcp.ChildId[j], TI_GET_BASETYPE, @element.basetype);
                SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, fcp.ChildId[j], TI_GET_OFFSET, @element.offset);

                element.typeid:=0;
                SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, fcp.ChildId[j], TI_GET_TYPEID, @element.typeid);

                element.tag:=sym_tag_null;
                SymGetTypeInfo(self.thisprocesshandle, pSymInfo^.ModBase, element.typeid, TI_GET_SYMTAG, @element.tag);

                if element.tag=sym_tag_pointer_type then
                  element.vartype:=vtPointer
                else
                begin
                  case t_basic_type(element.basetype) of
                    btChar: element.vartype:=vtString;
                    bt_w_char: element.vartype:=vtUnicodeString;
                    bt_int: element.vartype:=vt_dword;
                    bt_u_int: element.vartype:=vt_dword;
                    bt_float: element.vartype:=vt_single;
                    bt_bcd: element.vartype:=vt_byte;
                    bt_bool: element.vartype:=vt_byte;
                    bt_long: element.vartype:=vtQword;
                    bt_u_long: element.vartype:=vtQword;
                    btCurrency: element.vartype:=vt_dword;
                    bt_date: element.vartype:=vt_dword;
                    btVariant: element.vartype:=vt_dword;
                    bt_complex: element.vartype:=vt_dword;
                    bt_bit: element.vartype:=vt_dword;
                    bt_bstr:element.vartype:=vtString;
                    bt_hresult: element.vartype:=vt_dword;
                    else
                    begin
                      element.vartype:=vt_dword;
                    end;

                  end;
                end;

                structure.AddObject(ename, element);
              end;
            end;

            freememandnil(fcp);
          end;
        end;

        break;
      end
      else
      begin
        err:=getlasterror;
        if err=0 then beep;
      end;

    end;
  end;

  freemem(pSymInfo);

{$endif}
end;

procedure t_symbolloaderthread.process_thread_events;
var
  te: t_symbol_loader_thread_event;
  symbol: PSYMBOL_INFO;
  i: integer;
  disp: dword64;
  a: ptruint;
  mi: TModuleInfo;

  queueindex: integer;

  has_module_specifier: boolean;
  modulename: string;
  skip: boolean;

  SearchResult: ptruint;

  b: byte;
  ar: size_t;

  {$ifdef darwin}
  sym: CSSymbolRef;
  symname: pchar;
  range: csRange;
{$endif}
begin

  if GetCurrentThreadId <> self.ThreadID then
  begin
    raise Exception.Create('processThreadEvents from more than 1 thread');
  end;

  if terminated then exit;

  te := nil;

  if (not targetself) and (amodulebase <> nil) and (gettickcount64 > last_alive_check + 1000) then
  begin
    if not ReadProcessMemory(processhandle, amodulebase, @b, 1, ar) then
      terminate;

    last_alive_check := GetTickCount64;
  end;

  if symbolloaderthreadeventqueue.Count > 0 then
  begin
    symbolloaderthreadeventqueue_cs.enter;
    try
      if symbolloaderthreadeventqueue.Count > 0 then
      begin
        te := nil;
        for i := 0 to symbolloaderthreadeventqueue.Count - 1 do
        begin
          if t_symbol_loader_thread_event(symbolloaderthreadeventqueue[i]) is
            t_get_symbol_from_address_thread_event then
          begin
            te := t_symbol_loader_thread_event(symbolloaderthreadeventqueue[i]);
            queueindex := i;
            break;
          end;
        end;

        if te = nil then
        begin
          te := t_symbol_loader_thread_event(symbolloaderthreadeventqueue[0]);
          queueindex := 0;
        end;
      end;
    finally
      symbolloaderthreadeventqueue_cs.leave;
    end;

    if te <> nil then
    begin
      getmem(symbol, sizeof(TSYMBOL_INFO) + 256);
      ZeroMemory(symbol, sizeof(TSYMBOL_INFO) + 256);
      symbol^.MaxNameLen := 255;
      symbol^.SizeOfStruct := sizeof(TSYMBOL_INFO);

      if te is t_get_address_from_symbol_thread_event then
      begin
        skip := length(te.symbolname) <= 1;
        has_module_specifier := False;

        for i := 1 to length(te.symbolname) - 1 do
        begin
          if te.symbolname[i] = '.' then
          begin
            te.symbolname[i] := '!';
            has_module_specifier := True;
          end;

          if te.symbolname[i] = ' ' then
            skip := True;
        end;

        if (not skip) and (notfoundlist <> nil) then
          skip := notfoundlist.Values[te.symbolname];

        if (not skip) then
        begin
          {$ifdef darwin}
          if not CSIsNull(cs) then
          begin
            sym:=CSSymbolicatorGetSymbolWithNameAtTime(cs, pchar(te.symbolname),kCSNow);
            if not CSIsNull(sym) then
            begin
              range:=CSSymbolGetRange(sym);
              te.address:=range.location;
            end;
          end;

{$endif}

          {$ifdef windows}

          if assigned(sym_search) and (length(modulelist.withdebuginfo)+length(modulelist.withoutdebuginfo)>5) then
          begin
            searchresult:=0;
            if has_module_specifier then
              sym_search(thisprocesshandle,0,0,0,pchar(te.symbolname),0,SymbolSearch,@searchresult,0)
            else
            begin

              for i:=0 to length(modulelist.withoutdebuginfo)-1 do
              begin
                sym_search(thisprocesshandle, modulelist.withoutdebuginfo[i].BaseOfImage,0,0,pchar(te.symbolname),0,SymbolSearch,@searchresult,0);
                if searchresult<>0 then break;

                if te.abandoned then break;
              end;

              if (searchresult=0) and (searchpdb) then
              begin
                for i:=0 to length(modulelist.withdebuginfo)-1 do
                begin
                  sym_search(thisprocesshandle, modulelist.withdebuginfo[i].BaseOfImage,0,dword(sym_tag_function),pchar(te.symbolname),0,SymbolSearch,@searchresult,8);
                  if searchresult<>0 then break;

                  if te.abandoned then break;
                end;
              end;

            end;

            if searchresult<>0 then
              te.address:=SearchResult
            else
            begin
              if notfoundlist=nil then
                notfoundlist:=TStringMap.create(false);

              notfoundlist.add(te.symbolname);
            end;
          end
          else
          begin
            if SymFromName(thisprocesshandle, pchar(te.symbolname), symbol) then
              te.address:=symbol.Address;
          end;
{$endif}

        end;

      end
      else
      if te is t_get_symbol_from_address_thread_event then
      begin
        {$ifdef darwin}

        if not CSIsNull(cs) then
        begin
          sym:=CSSymbolicatorGetSymbolWithAddressAtTime(cs, te.address,kCSNow);
          if not CSIsNull(sym) then
          begin
            symname:=CSSymbolGetName(sym);

            if (symname<>nil) and (symname[0]<>#0) then
            begin
              if symhandler.get_module_by_address(te.address,mi) then
                te.symbolname:=ExtractFileNameOnly(mi.modulename)+'.';

              te.symbolname:=te.symbolname+symname;

              range:=CSSymbolGetRange(sym);
              if range.location<te.address then
                te.symbolname:=te.symbolname+'+'+inttohex(te.address-range.location,1);
            end;
          end;
        end;
{$endif}

        {$ifdef windows}
        symbol.address:=te.address;
        disp:=0;

        if SymFromAddr(thisprocesshandle, te.address, @disp, symbol) then
          if symbol^.NameLen>0 then
          begin
            if symhandler.get_module_by_address(te.address,mi) then
              te.symbolname:=ExtractFileNameOnly(mi.modulename)+'.';

            te.symbolname:=te.symbolname+pchar(@symbol^.Name);
            if disp<>0 then
              te.symbolname:=te.symbolname+'+'+inttohex(disp,1);
          end;

{$endif}
      end
      else
      if te is t_get_structure_from_name_thread_event then
      begin
        te_get_structure_from_name(te.symbolname,
          t_get_structure_from_name_thread_event(te).structure);
      end
      else
      if te is t_get_structure_list_thread_event then
        te_get_structure_list(t_get_structure_list_thread_event(te).list);

      freemem(symbol);

      symbolloaderthreadeventqueue_cs.enter;
      queueindex := symbolloaderthreadeventqueue.IndexOf(te);
      if queueindex <> -1 then
      begin
        symbolloaderthreadeventqueue.Delete(queueindex);

        if te.abandoned then
          te.Free
        else
          te.done.SetEvent;
      end;
      symbolloaderthreadeventqueue_cs.leave;
    end;
  end;
end;

{$ifdef darwin}
var count: integer;

function ES(si: CSSymbolIterator; sym: CSSymbolRef): integer;  cdecl;
var
  self: t_symbolloaderthread;
  symname: pchar;
  range: CSRange;
begin
  result:=1;
  self:=si.param;

  if self.terminated then exit;

  symname:=CSSymbolGetName(sym);

  if symname=nil then exit;
  if symname[0]=#0 then exit;

  range:=CSSymbolGetRange(sym);

  if self.terminated then exit;

  self.symbollist.AddSymbol(self.current_module_name, self.current_module_name+'.'+symname, range.location, range.length);
  self.symbollist.AddSymbol(self.current_module_name, symname, range.location, range.length,true);
  result:=0;

  self.process_thread_events;

end;

function EM(mi: CSSymbolOwnerIterator; so: CSSymbolOwnerRef): integer;  cdecl;
var
  self: t_symbolloaderthread;
  si: CSSymbolIterator;
begin
  self:=mi.param;
  self.current_module_name:=CSSymbolOwnerGetName(so);

  if self.terminated then exit(1);

  si:=createIterator(@es, self);
  CSSymbolOwnerforEachSymbol(so, si);
  freeIterator(si);

  if self.terminated then exit(1);

  self.process_thread_events;

  result:=0;
end;

function t_symbolloaderthread.load_symbols_with_symbolicator: boolean;
var mi: CSSymbolOwnerIterator;
begin
  result:=false;
  cs:=CSSymbolicatorCreateWithPid(thisprocessid);

  if self.terminated then exit;

  process_thread_events;

  if not CSIsNull(cs) then
  begin
    mi:=createIterator(@em, self);
    CSSymbolicatorForeachSymbolOwnerAtTime(cs, kCSNow, mi);
    freeIterator(mi);
    result:=true;
  end;
end;

{$endif}

procedure t_symbolloaderthread.Execute;
type
  t_mod_info = record
    baseaddress: qword;
    fileoffset: dword;
    size: qword;
    path: pchar;
    part: integer;
  end;
  p_mod_info = ^t_mod_info;
var
  sp: pchar;
  s: string;

  temp: string;

  c: tce_connection;

  mpl: TStringList;
  i, j: integer;

  dot_netdomains: t_dot_net_domain_array;
  dot_netmodules: t_dot_net_module_array;

  d: dword;

  modinfo: p_mod_info;
  needstoenumodules: boolean;

  b: byte;
  ar: ptruint;
begin
  NameThreadForDebugging('SymbolLoaderThread', GetCurrentThreadId);
  debugpart := 0;
  if targetself then skippdb := True;

  try
    try
      c := getConnection;

      symbols_loaded := False;
      symbollist.Clear;

      owner.modulelist_mrew.Beginread;
      for i := 0 to owner.modulelistpos - 1 do
      begin
        for j := 0 to length(owner.modulelist[i].sections) - 1 do
        begin
          s := owner.modulelist[i].sections[j].Name;
          if s[1] <> '.' then
            s := '.' + s;

          symbollist.AddSymbol('', owner.modulelist[i].modulename + s,
            owner.modulelist[i].sections[j].address, owner.modulelist[i].sections[j].size, True);
        end;
      end;
      owner.modulelist_mrew.Endread;

      sectionsLoaded := True;

      {$IFDEF windows}
      owner.dotnet_module_symbol_list_mrew.Beginwrite;
      try
        for i:=0 to length(owner.dotnet_module_symbol_list)-1 do
          owner.dotnet_module_symbol_list[i].symbollist.Free;

        setlength(owner.dotnet_module_symbol_list,0);
      finally
        owner.dotnet_module_symbol_list_mrew.Endwrite;
      end;

      if trim(searchpath)='' then
      begin
        s:='';
        temp:=GetEnvironmentVariable('_NT_SYMBOL_PATH');
        if temp<>'' then
          s:=temp+';';

        temp:=GetEnvironmentVariable('_NT_ALTERNATE_SYMBOL_PATH');
        if temp<>'' then
          s:=s+temp+';';

        temp:=get_process_path_from_process_id(thisprocessid);
        if temp<>'' then
          s:=s+ExtractFilePath(temp);

      end
      else
{$ENDIF}
      s := searchpath;

      sp := PChar(s);

      if c = nil then
      begin

        {$IFDEF windows}
        if thisprocessid<>GetCurrentProcessId then
        begin

          if owner.dot_net_data_collector.Attached then
          begin

            setlength(dot_netdomains,0);

            owner.dot_net_data_collector.enum_domains(dot_netdomains);
            for i:=0 to length(dot_netdomains)-1 do
            begin

              if (i=0) and (not terminated) then
              begin
                setlength(dot_netmodules,0);

                if not terminated then
                begin
                  owner.dot_net_data_collector.enum_module_list(dot_netdomains[i].h_domain, dot_netmodules);

                  owner.dotnet_module_symbol_list_mrew.Beginwrite;

                  setlength(owner.dotnet_module_symbol_list, length(dot_netmodules));
                  for j:=0 to length(dot_netmodules)-1 do
                  begin
                    owner.dotnet_module_symbol_list[j].modulename:=dot_netmodules[j].name;
                    owner.dotnet_module_symbol_list[j].modulebase:=dot_netmodules[j].baseaddress;
                    owner.dotnet_module_symbol_list[j].symbollist:=t_symbol_list_handler.create;
                  end;
                end;

                owner.dotnet_module_symbol_list_mrew.Endwrite;
              end;

              owner.dot_net_data_collector.release_object(dot_netdomains[i].h_domain);
            end;

            if (not terminated) and (length(dot_netmodules)>0) then
            begin
              owner.enum_dot_net_module(dot_netmodules[0], owner.dotnet_module_symbol_list[0].symbollist);
              owner.dot_net_data_collector.release_object(dot_netmodules[0].hModule);
            end;

          end;

        end
        else
        begin
          thisprocesshandle:=OpenProcess(ifthen(GetSystemType<=6,$1f0fff, process_all_access),false,thisprocessid);
        end;

        debugpart:=1;

        if thisprocesshandle<>0 then
        begin
          symbolloaderthreadcs.Enter;
          try

            d:=symgetoptions;
            d:=d or SYMOPT_CASE_INSENSITIVE or SYMOPT_INCLUDE_32BIT_MODULES;
            d:=d and not SYMOPT_DEFERRED_LOADS;

            symsetoptions(d);

            symbols_loaded:=false;

            if not symbols_loaded then
            begin
              symbols_loaded:=SymInitialize(thisprocesshandle, pchar(''), false);
              needstoenumodules:=true;
            end
            else
            begin
              needstoenumodules:=false;
            end;

            if symbols_loaded then
            begin
              symbolscleaned:=false;

              if kernelsymbols then load_driver_symbols(false);
              load_dll_symbols(false, needstoenumodules);

              modulecount:=length(modulelist.withdebuginfo)+length(modulelist.withoutdebuginfo)*2;
              if modulecount=0 then modulecount:=1;

              enumerated_modules:=0;

              if terminated then exit;

              process_thread_events;
              if assigned(SymEnumerateModules64) then
                SymEnumerateModules64(thisprocesshandle, @EM, self);

              dll_symbols_loaded:=true;

              process_thread_events;

              apisymbolsloaded:=true;
              SymCleanup(thisprocesshandle);
              symbolscleaned:=true;

            end;

            if terminated then exit;

            if owner.dot_net_data_collector.Attached then
            begin
              fprogress:=50;

              for i:=1 to length(dot_netmodules)-1 do
              begin
                if not terminated then
                begin
                  owner.enum_dot_net_module(dot_netmodules[i], owner.dotnet_module_symbol_list[i].symbollist);
                  owner.dot_net_data_collector.release_object(dot_netmodules[i].hModule);
                end;
              end;
            end;
            dotnetsymbolsloaded:=true;

            setlength(modulelist.withdebuginfo,0);
            setlength(modulelist.withoutdebuginfo,0);

            if terminated then exit;

            if not skippdb then
            begin
              d:=symgetoptions;
              d:=d or SYMOPT_CASE_INSENSITIVE or SYMOPT_INCLUDE_32BIT_MODULES;
              d:=d or SYMOPT_DEFERRED_LOADS;
              symsetoptions(d);

              symbols_loaded:=false;
              if not symbols_loaded then
              begin
                symbols_loaded:=SymInitialize(thisprocesshandle, sp, false);
                needstoenumodules:=true;
              end
              else
                needstoenumodules:=false;

              if terminated then exit;

              if symbols_loaded then
              begin
                symbolscleaned:=false;

                debugpart:=2;

                if kernelsymbols then load_driver_symbols(true);
                load_dll_symbols(true, needstoenumodules);

                process_thread_events;

                if (not skippdb) and (not targetself) then
                begin
                  pdbonly:=true;

                  if assigned(SymEnumerateModules64) then
                    SymEnumerateModules64(thisprocesshandle, @EM, self);

                  pdbsymbolsloaded:=true;

                  if terminated then exit;

                  process_thread_events;

                  debugpart:=3;

                  isloading:=false;

                  while symbolloaderthreadeventqueue.Count>0 do
                    process_thread_events;

                  OutputDebugString('loadingExtendedDebugSymbols'+#13#10);
                  loading_extended_debug_symbols:=true;
                  if not terminated then
                    enumerate_extended_debug_symbols;
                  loading_extended_debug_symbols:=false;

                  OutputDebugString('after loadingExtendedDebugSymbols'+#13#10);

                  if not terminated then
                  begin
                    parsing_structures:=true;
                    OutputDebugString('parsingstructures'+#13#10);
                    enumerate_structures;
                    parsing_structures:=false;
                  end;

                  if (not targetself) and (length(modulelist.withdebuginfo)>0) then
                  begin
                    while not terminated do
                    begin
                      symbolloaderthreadeventevent.waitfor(100);

                      while symbolloaderthreadeventqueue.Count>0 do
                        process_thread_events;

                      if not ReadProcessMemory(processhandle, amodulebase, @b,1,ar) then
                      begin
                        break;
                      end;
                    end;
                  end;
                end;
                debugpart:=7;
                Symcleanup(thisprocesshandle);
                symbolscleaned:=true;
                debugpart:=8;
              end
              else
                error:=true;
            end;
          finally
            symbolloaderthreadcs.Leave;
          end;
        end
        else
        begin
          symbolscleaned:=true;
          isloading:=false;
          dll_symbols_loaded:=true;
          apisymbolsloaded:=true;
          dotnetsymbolsloaded:=true;
          pdbsymbolsloaded:=true;
        end;
{$endif}
        {$ifdef darwin}

        if not load_symbols_with_symbolicator then
        begin
        end;

        symbolscleaned:=true;
        isloading:=false;

        while symbolloaderthreadeventqueue.Count>0 do
          process_thread_events;

        dll_symbols_loaded:=true;
        apisymbolsloaded:=true;
        dotnetsymbolsloaded:=true;

{$endif}
      end
      else
      begin

        mpl := TStringList.Create;
        self.owner.modulelist_mrew.Beginread;
        try
          for i := 0 to self.owner.modulelistpos - 1 do
          begin
            getmem(modinfo, sizeof(t_mod_info));
            modinfo^.baseaddress := self.owner.modulelist[i].baseaddress;
            modinfo^.fileoffset := self.owner.modulelist[i].elffileoffset;
            modinfo^.size := self.owner.modulelist[i].basesize;
            modinfo^.path := strnew(PChar(self.owner.modulelist[i].modulepath));
            modinfo^.part := self.owner.modulelist[i].elfpart;
            mpl.AddObject(self.owner.modulelist[i].modulepath, TObject(modinfo));
          end;
        finally
          self.owner.modulelist_mrew.Endread;
        end;

        modulecount := mpl.Count;

        enumerated_modules := 0;
        for i := 0 to modulecount - 1 do
        begin
          modinfo := p_mod_info(mpl.Objects[i]);

          if string(modinfo^.path).EndsWith('.apk') then
            asm
              NOP
            end;

          if modinfo^.part = 0 then
            s := ''
          else
            s := '.' + IntToStr(modinfo.part);

          c.enum_symbols_from_file(modinfo^.path, modinfo^.fileoffset,
            modinfo^.baseaddress, network_es, s);

          Inc(enumerated_modules);
          fprogress := ceil((i / modulecount) * 100);

          strdispose(modinfo^.path);
          freememandnil(modinfo);

        end;

        mpl.Free;
      end;
    finally
      isloading := False;

      if not symbolscleaned then
      begin
        {$ifdef windows}
        symbolloaderthreadcs.Enter;
        try
          Symcleanup(thisprocesshandle);
        finally
          symbolloaderthreadcs.Leave;
        end;
{$endif}

        symbolscleaned := True;
      end;

      owner.reinitialize_userdefined_symbol_list;

      if not terminated then
      begin
        Queue(finished_loading_symbols);
      end
      else
        OutputDebugString('Symbolhandler was terminated. Not going to sync');

    end;

  except
    outputdebugstring(rs_symbolloaderthread_has_crashed);
    OutputDebugString('at part ' + IntToStr(debugpart));
  end;

  isloading := False;

end;

destructor t_symbolloaderthread.Destroy;
begin
  terminate;
  waitfor;

  if symbolloaderthreadeventevent <> nil then
    FreeAndNil(symbolloaderthreadeventevent);

  FreeAndNil(symbolloaderthreadeventqueue);
  FreeAndNil(symbolloaderthreadeventqueue_cs);

  if skiplist <> nil then
    FreeAndNil(skiplist);

  if notfoundlist <> nil then
    FreeAndNil(notfoundlist);

  if current_modulename_mrew <> nil then
    FreeAndNil(current_modulename_mrew);

  inherited Destroy;
end;

constructor t_symbolloaderthread.Create(owner: t_sym_handler;
  targetself, CreateSuspended: boolean);
var
  _processid: dword;
  _processhandle: thandle;
begin
  self.owner := owner;
  self.targetself := targetself;

  {$ifdef windows}
  if targetself then
  begin
    _processid:=getcurrentprocessid;
    _processhandle:=getcurrentprocess;
  end
  else
{$endif}
  begin
    _processid := processhandlerunit.ProcessID;
    _processhandle := processhandlerunit.ProcessHandle;
  end;

  symbolloaderthreadeventevent := tevent.Create(nil, False, False, '');

  thisprocesshandle := _processhandle;
  thisprocessid := _processid;
  isloading := True;
  symbols_loaded := False;

  symbolloaderthreadeventqueue := TList.Create;
  symbolloaderthreadeventqueue_cs := TCriticalSection.Create;

  driverlist_mrew := TMultiReadExclusiveWriteSynchronizer.Create;

  current_modulename_mrew := TMultiReadExclusiveWriteSynchronizer.Create;

  inherited Create(CreateSuspended);
end;

procedure t_sym_handler.tokenize(s: string; var tokens: TTokens);
var
  i, j: integer;
  last: integer;
  t: string;
  inQuote: boolean;
  inroundbrace: integer;
begin
  last := 1;
  inQuote := False;
  inroundbrace := 0;

  for i := 1 to length(s) do
  begin
    if (s[i] in ['"', '[', ']', '+', '-', '*', '(', ')']) then
    begin
      if s[i] = '"' then
      begin
        if not inQuote then
          last := i + 1;

        inQuote := not inquote;
      end;

      if not inQuote then
      begin
        if s[i] = ')' then
          Dec(inroundbrace);

        if inroundbrace = 0 then
        begin
          t := trim(copy(s, last, i - last));
          if t <> '' then
          begin
            setlength(tokens, length(tokens) + 1);
            tokens[length(tokens) - 1] := t;
          end;

          if not (s[i] = '"') then
          begin
            setlength(tokens, length(tokens) + 1);
            tokens[length(tokens) - 1] := s[i];
          end;

          if s[i] = '(' then
            Inc(inroundbrace);

          last := i + 1;

        end;
      end;
    end;

  end;

  t := trim(copy(s, last, length(s)));
  if t <> '' then
  begin
    setlength(tokens, length(tokens) + 1);
    tokens[length(tokens) - 1] := t;
  end;
end;

function t_sym_handler.is_type_token(token: string;
  var next_token_type: t_sym_handler_token_type): boolean;
begin
  Result := False;
  token := uppercase(token);
  if length(token) > 0 then
  begin
    case token[1] of
      'B': if token = 'BYTE' then begin
          next_token_type := ttByte;
          exit(True);
        end;
      'C': if token = 'CHAR' then begin
          next_token_type := ttShortInt;
          exit(True);
        end;
      'D': if token = 'DWORD' then begin
          next_token_type := tt_dword;
          exit(True);
        end;
      'I': if token = 'INT64' then
        begin
          next_token_type := ttInt64;
          exit(True);
        end;
      'L': if token = 'LONG' then
        begin
          next_token_type := ttLongint;
          exit(True);
        end
        else
        if token = 'LONGLONG' then
        begin
          next_token_type := ttInt64;
          exit(True);
        end;
      'Q': if token = 'QWORD' then begin
          next_token_type := tt_qword;
          exit(True);
        end;
      'U': if token = 'UINT64' then begin
          next_token_type := tt_qword;
          exit(True);
        end;
      'S': if token = 'SHORT' then begin
          next_token_type := ttSmallint;
          exit(True);
        end;
      'W': if token = 'WORD' then begin
          next_token_type := ttWord;
          exit(True);
        end;
    end;
  end;
end;

function t_sym_handler.get_extended_data_progress: integer;
begin
  Result := 0;
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
  begin
    if symbolloaderthread.debugpart > 40000 then
      Result := symbolloaderthread.extended_debug_symbol_progress;
  end;

  symbolloadervalid.Endread;
end;

function t_sym_handler.isloading_extended_data: boolean;
begin
  Result := False;
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    Result := symbolloaderthread.loading_extended_debug_symbols;

  symbolloadervalid.Endread;
end;

function t_sym_handler.get_current_module: string;
begin
  Result := '';
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
  begin
    symbolloaderthread.current_modulename_mrew.Beginread;
    Result := symbolloaderthread.current_module_name;
    symbolloaderthread.current_modulename_mrew.Endread;
  end;

  symbolloadervalid.Endread;
end;

function t_sym_handler.is_parsing_debug_info: boolean;
begin
  Result := False;
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    Result := (not symbolloaderthread.Finished) and symbolloaderthread.pdbonly and
      (not symbolloaderthread.pdbsymbolsloaded);

  symbolloadervalid.Endread;
end;

function t_sym_handler.is_parsing_structures: boolean;
begin
  Result := False;
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    Result := symbolloaderthread.parsing_structures;

  symbolloadervalid.Endread;
end;

function t_sym_handler.getProgress: integer;
begin
  Result := 0;
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
  begin
    if symbolloaderthread.Finished then
      Result := 100
    else
      Result := symbolloaderthread.fprogress;
  end;

  symbolloadervalid.Endread;
end;

function t_sym_handler.geterror: boolean;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    Result := symbolloaderthread.error
  else
    Result := False;

  symbolloadervalid.endread;
end;

function t_sym_handler.get_dot_net_data_collector: t_dot_net_pipe;
begin
  {$IFDEF windows}
  result:=dot_net_data_collector;
{$else}
  Result := nil;
  {$endif}
end;

function t_sym_handler.get_dot_net_access: boolean;
begin
  {$IFDEF windows}
  result:=dot_net_data_collector.Attached;
{$else}
  Result := False;
  {$ENDIF}
end;

function t_sym_handler.get_dot_net_object_list: tdotnet_object_list;
begin
  {$IFDEF windows}
  result:=dot_net_data_collector.enum_all_objects;
{$else}
  Result := nil;
  {$ENDIF}
end;

procedure t_sym_handler.free_dot_net_object_list(list: tdotnet_object_list);
begin
  {$IFDEF windows}
  dot_net_data_collector.free_net_object_list(list);
{$ENDIF}
end;

function t_sym_handler.getisloaded: boolean;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    Result := not symbolloaderthread.isloading
  else
    Result := False;

  symbolloadervalid.endread;
end;

procedure t_sym_handler.register_userdefined_symbol_callback(callback:
  t_userdefined_symbol_callback);
begin
  userdefined_symbol_callback := callback;
end;

procedure t_sym_handler.setshowmodules(x: boolean);
begin
  if locked then raise symexception.Create(rs_you_can_t_change_this_setting_at_the_moment);
  fshowmodules := x;
end;

procedure t_sym_handler.setshowsections(x: boolean);
begin
  if locked then raise symexception.Create(rs_you_can_t_change_this_setting_at_the_moment);
  fshowsections := x;
end;

procedure t_sym_handler.setshowsymbols(x: boolean);
begin
  if locked then raise symexception.Create(rs_you_can_t_change_this_setting_at_the_moment);
  fshowsymbols := x;
end;

function t_sym_handler.getusedprocessid: dword;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    Result := symbolloaderthread.thisprocessid
  else
    Result := 0;

  symbolloadervalid.endread;
end;

function t_sym_handler.getusedprocesshandle: thandle;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    Result := symbolloaderthread.thisprocesshandle
  else
    Result := 0;

  symbolloadervalid.endread;
end;

procedure t_sym_handler.enum_dot_net_module(m: t_dot_net_module;
  symbolhandler: t_symbol_list_handler);
var
  dot_net_typedefs: t_dot_net_type_def_array;
  dotnetmethods: t_dot_net_method_array;
  dotnettypedefs_iterator: integer;
  dotnetmethods_iterator: integer;
  i: integer;
  Name: string;
  address: qword;
  size: dword;
begin

  {$IFDEF windows}
  if dot_net_data_collector.Attached then
  begin
    setlength(dot_net_typedefs, 0);
    dot_net_data_collector.enum_type_defs(m.hModule, dot_net_typedefs);

    for dotnettypedefs_iterator:=0 to length(dot_net_typedefs)-1 do
    begin
      setlength(dotnetmethods,0);

      dot_net_data_collector.get_type_def_methods(m.hModule, dot_net_typedefs[dotnettypedefs_iterator].token, dotnetmethods);
      for dotnetmethods_iterator:=0 to length(dotnetmethods)-1 do
      begin
        if dotnetmethods[dotnetmethods_iterator].native_code<>0 then
        begin
          if length(dotnetmethods[dotnetmethods_iterator].secondary_native_code)>0 then
          begin
            for i:=0 to length(dotnetmethods[dotnetmethods_iterator].secondary_native_code)-1 do
            begin
              address:=dotnetmethods[dotnetmethods_iterator].secondary_native_code[i].address;
              size:=dotnetmethods[dotnetmethods_iterator].secondary_native_code[i].size;
              if i=0 then
                name:=dot_net_typedefs[dotnettypedefs_iterator].name+'::'+dotnetmethods[dotnetmethods_iterator].name
              else
                name:=dot_net_typedefs[dotnettypedefs_iterator].name+'::'+dotnetmethods[dotnetmethods_iterator].name+'_'+inttostr(i+1);

              symbolhandler.AddSymbol(m.name, name, address, size);

            end;

          end
          else
            symbolhandler.AddSymbol(m.name, dot_net_typedefs[dotnettypedefs_iterator].name+'::'+dotnetmethods[dotnetmethods_iterator].name, dotnetmethods[dotnetmethods_iterator].native_code, 1)

        end;

        if dotnetmethods[dotnetmethods_iterator].ilc_ode<>0 then
          symbolhandler.AddSymbol(m.name, dot_net_typedefs[dotnettypedefs_iterator].name+'::'+dotnetmethods[dotnetmethods_iterator].name+'_IL', dotnetmethods[dotnetmethods_iterator].ilc_ode,1);

      end;
    end;
  end;
{$ENDIF}

end;

procedure t_sym_handler.reinitialize_dot_net_symbols(modulename: string = '');
var
  domain_iterator, module_iterator: integer;

  domains: t_dot_net_domain_array;
  modules: t_dot_net_module_array;
  i: integer;

  sh: t_symbol_list_handler;
begin
  {$IFDEF windows}
  dot_net_data_collector.disconnect;
  dot_net_data_collector.connect(processid, processhandler.is64Bit);

  try

    dot_net_data_collector.enum_domains(domains);
    for domain_iterator:=0 to length(domains)-1 do
    begin
      dot_net_data_collector.enum_module_list(domains[domain_iterator].h_domain, modules);

      for module_iterator:=0 to length(modules)-1 do
      begin
        if (modulename='') or (lowercase(ExtractFileName(modules[module_iterator].name))=lowercase(modulename)) then
        begin
          sh:=nil;
          dotnet_module_symbol_list_mrew.Beginwrite;
          try
            for i:=0 to length(dotnet_module_symbol_list)-1 do
              if modules[module_iterator].baseaddress=dotnet_module_symbol_list[i].modulebase then
                sh:=dotnet_module_symbol_list[i].symbollist;

            if sh=nil then
            begin
              sh:=t_symbol_list_handler.create;
              setlength(dotnet_module_symbol_list, length(dotnet_module_symbol_list)+1);
              dotnet_module_symbol_list[length(dotnet_module_symbol_list)-1].modulebase:=modules[module_iterator].baseaddress;
              dotnet_module_symbol_list[length(dotnet_module_symbol_list)-1].modulename:=modules[module_iterator].name;
              dotnet_module_symbol_list[length(dotnet_module_symbol_list)-1].symbollist:=sh;
            end;
          finally
            dotnet_module_symbol_list_mrew.Endwrite;
          end;

          enum_dot_net_module(modules[module_iterator], sh);
        end;
        dot_net_data_collector.release_object(modules[module_iterator].hModule);
      end;

      dot_net_data_collector.release_object(domains[domain_iterator].h_domain);
    end;

  except
  end;
{$ENDIF}

end;

procedure t_sym_handler.reinitialize(force: boolean = False);
var
  i, j: integer;
  s: string;
begin
  Log('TSymhandler.reinitialize');

  if load_module_list or force then
  begin
    if force then
    begin
      i := 0;
      symbollists_mrew.Beginwrite;
      while i < length(symbollists) do
      begin
        if (symbollists[i].pid <> 0) and (symbollists[i].pid <> processid) then
        begin
          remove_symbol_list(symbollists[i]);
          continue;
        end;
        Inc(i);
      end;

      symbollists_mrew.EndWrite;
    end;

    if fetch_symbols then
    begin
      symbolloadervalid.Beginread;
      try
        if symbolloaderthread <> nil then
          symbolloaderthread.Terminate;
      finally
        symbolloadervalid.Endread;
      end;

      {$IFDEF windows}
      dot_net_data_collector.disconnect;

      if not targetself then
        dot_net_data_collector.connect(processid, processhandler.is64Bit);
{$ENDIF}

      if symbolloaderthread <> nil then
      begin
        symbolloaderthread.Terminate;

        if not symbolloaderthread.Finished then
          symbolloaderthread.WaitFor;

        symbolloadervalid.BeginWrite;
        try
          FreeAndNil(symbolloaderthread);
        finally
          symbolloadervalid.Endwrite;
        end;
      end;

      symbolloadervalid.BeginWrite;
      symbolloaderthread := t_symbolloaderthread.Create(self, targetself, True);
      symbolloaderthread.kernelsymbols := kernelsymbols;
      symbolloaderthread.searchpath := searchpath;
      symbolloaderthread.symbollist := symbollist;
      symbolloadervalid.EndWrite;
      symbolloaderthread.start;

    end;
  end;

  reinitialize_userdefined_symbol_list;
end;

procedure t_sym_handler.search_pdb_while_loading(state: boolean);
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
    symbolloaderthread.searchpdb := state;

  symbolloadervalid.Endread;
end;

procedure t_sym_handler.wait_for_sections;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
  begin
    while (not symbolloaderthread.Finished) and (not symbolloaderthread.sectionsloaded) do
    begin
      sleep(25);
      if GetCurrentThreadID = MainThreadID then
        CheckSynchronize;
    end;
  end;
  symbolloadervalid.Endread;
end;

procedure t_sym_handler.wait_for_exports;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
  begin
    while (not symbolloaderthread.Finished) and (not symbolloaderthread.apisymbolsloaded) do
    begin
      sleep(25);
      if GetCurrentThreadID = MainThreadID then
        CheckSynchronize;
    end;
  end;
  symbolloadervalid.Endread;
end;

procedure t_sym_handler.wait_for_dot_net;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
  begin
    while (not symbolloaderthread.Finished) and (not symbolloaderthread.dotnetsymbolsloaded) do
    begin
      sleep(25);
      if GetCurrentThreadID = MainThreadID then
        CheckSynchronize;
    end;
  end;
  symbolloadervalid.Endread;
end;

procedure t_sym_handler.wait_for_pdb;
begin
  symbolloadervalid.beginread;
  if symbolloaderthread <> nil then
  begin
    while (not symbolloaderthread.Finished) and (not symbolloaderthread.pdbsymbolsloaded) do
    begin
      sleep(25);
      if GetCurrentThreadID = MainThreadID then
        CheckSynchronize;
    end;
  end;
  symbolloadervalid.Endread;
end;

procedure t_sym_handler.Waitforsymbolsloaded(apisymbolsonly: boolean = False;
  specificmodule: string = '');
begin

  if (MainThreadID = GetCurrentThreadId) and (self <> selfsymhandler) then
  begin
    outputdebugstring('mainthread: Waitforsymbolsloaded');
  end;
  symbolloadervalid.beginread;

  if symbolloaderthread <> nil then
  begin
    while (not symbolloaderthread.Finished) and (not symbolloaderthread.apisymbolsloaded) do
    begin
      sleep(25);
      if GetCurrentThreadID = MainThreadID then
        CheckSynchronize;
    end;

  end;

  symbolloadervalid.endread;
  if MainThreadID = GetCurrentThreadId then
    outputdebugstring('mainthread: Waitforsymbolsloaded done');
end;

procedure t_sym_handler.reinitialize_userdefined_symbol_list;
var
  i: integer;
  x: qword;
  err: integer;
  haserror: boolean;
begin
  for i := 0 to userdefinedsymbolspos - 1 do
  begin
    val('$' + userdefined_symbols[i].addressstring, x, err);
    if err > 0 then
    begin
      x := get_address_from_name(userdefined_symbols[i].addressstring, False, haserror);
      if not haserror then
        userdefined_symbols[i].address := x;
    end;
  end;
end;

procedure t_sym_handler.delete_all_userdefined_symbols;
var
  i: integer;
  l: array of t_symbol_list_handler;
begin
  userdefinedsymbols_cs.enter;
  userdefinedsymbolspos := 0;
  userdefinedsymbols_cs.leave;

  symbollists_mrew.Beginwrite;
  setlength(l, length(symbollists));
  for i := 0 to length(symbollists) - 1 do
    l[i] := symbollists[i];

  for i := 0 to length(l) - 1 do
  begin
    l[i].unregister_list;
    if l[i].refcount = 0 then
      l[i].Free;
  end;

  setlength(symbollists, 0);
  symbollists_mrew.Endwrite;
end;

function t_sym_handler.sync_symbols(var symbols: t_userdefined_symbols_list;
  var newsymbollists: t_symbol_list_handler_array; dontdelete: boolean;
  applychanges: boolean): boolean;
var
  i, j: integer;
  updated: boolean = False;
  found: boolean;

  newe: t_userdefinedsymbol;
  newsl: t_symbol_list_handler;

  delete_symbollists, add_symbollists: TList;
begin
  Result := False;

  userdefinedsymbols_cs.enter;
  try

    i := 0;
    for i := 0 to userdefinedsymbolspos - 1 do
    begin
      found := False;
      for j := 0 to length(symbols) - 1 do
      begin
        if symbols[j].symbolname = userdefined_symbols[i].symbolname then
        begin
          found := True;
          if symbols[j].address <> userdefined_symbols[j].address then Result := True;
          break;
        end;
      end;

      if (not found) and dontdelete then
      begin
        setlength(symbols, length(symbols) + 1);
        symbols[length(symbols) - 1] := userdefined_symbols[i];
        Result := True;
      end;
    end;

    for i := 0 to length(symbols) - 1 do
    begin
      found := False;
      for j := 0 to userdefinedsymbolspos - 1 do
        if symbols[i].symbolname = userdefined_symbols[i].symbolname then
        begin
          found := True;
          break;
        end;

      if not found then
      begin
        Result := True;
        break;
      end;
    end;

    if applychanges then
    begin
      if length(userdefined_symbols) < length(symbols) then
        setlength(userdefined_symbols, length(symbols));

      for i := 0 to length(symbols) - 1 do
        userdefined_symbols[i] := symbols[i];

      userdefinedsymbolspos := length(symbols);

    end;
  finally
    userdefinedsymbols_cs.Leave;
  end;

  if applychanges then
  begin
    delete_symbollists := TList.Create;
    add_symbollists := TList.Create;
    symbollists_mrew.Beginwrite;

  end
  else
    symbollists_mrew.Beginread;

  try
    i := 0;

    for i := 0 to length(symbollists) - 1 do
    begin
      found := False;
      for j := 0 to length(newsymbollists) - 1 do
      begin
        if symbollists[i].internalname = newsymbollists[j].internalname then
        begin
          found := True;
          break;
        end;
      end;

      if not found then
      begin
        Result := True;

        if dontdelete then
        begin
          newsl := t_symbol_list_handler.Create(symbollists[i].Name, symbollists[i].internalname);
          newsl.PID := symbollists[i].pid;
          newsl.sync_symbols(symbollists[i], False, True);

          setlength(newsymbollists, length(newsymbollists) + 1);
          newsymbollists[length(newsymbollists) - 1] := newsl;
        end
        else
        begin
          if applychanges then
            delete_symbollists.Add(symbollists[i]);

        end;
      end;
    end;

    for i := 0 to length(newsymbollists) - 1 do
    begin
      found := False;
      for j := 0 to length(symbollists) - 1 do
      begin
        if symbollists[j].internalname = newsymbollists[i].internalname then
        begin
          found := True;
          if symbollists[j].sync_symbols(newsymbollists[i], dontdelete, applychanges) then
            Result := True;
          break;
        end;
      end;

      if not found then
      begin
        Result := True;

        if applychanges then
        begin
          newsl := t_symbol_list_handler.Create(newsymbollists[i].Name,
            newsymbollists[i].internalname);
          newsl.PID := newsymbollists[i].pid;
          newsl.sync_symbols(newsymbollists[i], False, True);
          newsl.refcount := 0;
          add_symbollists.Add(newsl);
        end;
      end;
    end;

  finally
    if applychanges then
    begin
      for i := 0 to delete_symbollists.Count - 1 do
      begin
        t_symbol_list_handler(delete_symbollists[i]).unregister_list;
        if t_symbol_list_handler(delete_symbollists[i]).refcount <= 0 then
          t_symbol_list_handler(delete_symbollists[i]).Free;
      end;

      delete_symbollists.Free;

      for i := 0 to add_symbollists.Count - 1 do
        add_symbol_list(t_symbol_list_handler(add_symbollists[i]));

      add_symbollists.Free;

      symbollists_mrew.Endwrite;
    end
    else
      symbollists_mrew.Endread;
  end;
end;

function t_sym_handler.delete_userdefined_symbol(symbolname: string): boolean;
var
  i, j: integer;
begin
  Result := False;
  userdefinedsymbols_cs.enter;
  try
    for i := 0 to userdefinedsymbolspos - 1 do
      if uppercase(userdefined_symbols[i].symbolname) = uppercase(symbolname) then
      begin
        for j := i to userdefinedsymbolspos - 2 do
          userdefined_symbols[j] := userdefined_symbols[j + 1];

        Dec(userdefinedsymbolspos);
        Result := True;
        break;
      end;
  finally
    userdefinedsymbols_cs.leave;
  end;

  if assigned(userdefined_symbol_callback) then
    userdefined_symbol_callback();
end;

function t_sym_handler.set_userdefined_symbol_alloc_size(symbolname: string;
  size: dword; preferedaddress: ptruint = 0): boolean;
var
  i: integer;
  base: pointer;
begin
  Result := False;
  if size = 0 then raise Exception.Create(rs_please_provide_a_bigger_size);

  userdefinedsymbols_cs.enter;
  try
    i := get_userdefined_symbol_by_name_index(symbolname);
    if i = -1 then
    begin

      if (globalallocpid <> processid) or (globalalloc = nil) or (globalallocsizeleft < size) then
      begin
        {$ifdef windows}
        base:=find_free_block_for_region(preferedaddress,max(65536,size));
{$else}
        base := 0;
        {$endif}

        globalalloc := virtualallocex(processhandle, base, max(65536, size), MEM_COMMIT or
          MEM_RESERVE, PAGE_EXECUTE_READWRITE);
        globalallocpid := processid;
        globalallocsizeleft := max(65536, size);

        if globalalloc <> nil then
          add_unexpected_exception_region(ptruint(globalalloc), max(65536, size));
      end;

      if globalalloc = nil then
        raise Exception.Create(rs_error_allocating_memory);
      add_userdefined_symbol(inttohex(ptrUint(globalalloc), 8), symbolname);
      i := get_userdefined_symbol_by_name_index(symbolname);
      userdefined_symbols[i].allocsize := size;
      userdefined_symbols[i].processid := processid;

      size := (size + 15) and not $f;
      Dec(globalallocsizeleft, size);
      Inc(pbyte(globalalloc), size);

    end
    else
    begin
      if (userdefined_symbols[i].allocsize > 0) and (userdefined_symbols[i].processid = processid) then
      begin
        if size <> userdefined_symbols[i].allocsize then
          raise Exception.Create(Format(rs_the_symbol_named_was_previously_declared,
            [userdefined_symbols[i].symbolname, IntToStr(userdefined_symbols[i].allocsize), IntToStr(size)]));
      end;

      if userdefined_symbols[i].processid <> processid then
      begin
        if (globalallocpid <> processid) or (globalalloc = nil) or (globalallocsizeleft < size) then
        begin
          globalallocpid := processid;
          globalalloc := virtualallocex(processhandle,
            {$ifdef windows}
find_free_block_for_region(preferedaddress,max(65536,size))
            {$else}
            0
            {$endif}
            , max(65536, size), MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE);
          globalallocsizeleft := max(65536, size);

          if globalalloc <> nil then
            add_unexpected_exception_region(ptruint(globalalloc), max(65536, size));

        end;

        if globalalloc = nil then
          raise Exception.Create(rs_error_allocating_memory);

        userdefined_symbols[i].address := ptrUint(globalalloc);
        userdefined_symbols[i].addressstring := inttohex(ptrUint(globalalloc), 8);
        userdefined_symbols[i].allocsize := size;
        userdefined_symbols[i].processid := processid;

        size := (size + 15) and not $f;
        Dec(globalallocsizeleft, size);
        Inc(ptrUint(globalalloc), size);
      end;
    end;
  finally
    userdefinedsymbols_cs.leave;
  end;

  Result := True;
  if assigned(userdefined_symbol_callback) then
    userdefined_symbol_callback();

end;

function t_sym_handler.get_userdefined_symbol_by_name_index(symbolname: string): integer;
var
  i: integer;
begin
  Result := -1;
  userdefinedsymbols_cs.enter;
  try
    for i := 0 to userdefinedsymbolspos - 1 do
    begin
      if uppercase(userdefined_symbols[i].symbolname) = uppercase(symbolname) then
      begin
        Result := i;
        break;
      end;
    end;
  finally
    userdefinedsymbols_cs.leave;
  end;
end;

function t_sym_handler.get_userdefined_symbol_by_address_index(address: ptruint): integer;
var
  i: integer;
begin
  Result := -1;
  userdefinedsymbols_cs.enter;
  try
    for i := 0 to userdefinedsymbolspos - 1 do
      if userdefined_symbols[i].address = address then
      begin
        Result := i;
        break;
      end;
  finally
    userdefinedsymbols_cs.leave;
  end;
end;

function t_sym_handler.get_userdefined_symbol_by_name(symbolname: string): ptrUint;
var
  i: integer;
begin
  Result := 0;

  userdefinedsymbols_cs.enter;
  try
    i := get_userdefined_symbol_by_name_index(symbolname);
    if i = -1 then exit;
    Result := userdefined_symbols[i].address;
  finally
    userdefinedsymbols_cs.leave;
  end;
end;

function t_sym_handler.get_userdefined_symbol_by_address(address: ptrUint): string;
var
  i: integer;
begin
  Result := '';
  userdefinedsymbols_cs.enter;
  try
    i := get_userdefined_symbol_by_address_index(address);
    if i = -1 then exit;
    Result := userdefined_symbols[i].symbolname;
  finally
    userdefinedsymbols_cs.leave;
  end;
end;

procedure t_sym_handler.add_userdefined_symbol(addressstring: string;
  symbolname: string; do_not_save: boolean = False);
var
  address: ptruint;
begin
  if get_userdefined_symbol_by_name(symbolname) > 0 then
    raise symexception.Create(symbolname + ' ' + rs_already_exists);

  address := get_address_from_name(addressstring);
  if address = 0 then raise symexception.Create(rs_you_can_t_add_a_symbol_with_address0);

  userdefinedsymbols_cs.enter;
  try
    if userdefinedsymbolspos + 1 >= length(userdefined_symbols) then
      setlength(userdefined_symbols, length(userdefined_symbols) * 2);

    userdefined_symbols[userdefinedsymbolspos].address := address;
    userdefined_symbols[userdefinedsymbolspos].addressstring := addressstring;
    userdefined_symbols[userdefinedsymbolspos].symbolname := symbolname;
    userdefined_symbols[userdefinedsymbolspos].allocsize := 0;
    userdefined_symbols[userdefinedsymbolspos].processid := 0;
    userdefined_symbols[userdefinedsymbolspos].do_not_save := do_not_save;
    Inc(userdefinedsymbolspos);
  finally
    userdefinedsymbols_cs.leave;
  end;

  if assigned(userdefined_symbol_callback) then
    userdefined_symbol_callback();
end;

procedure t_sym_handler.enumerate_userdefined_symbols(var list: t_userdefined_symbols_list);
var
  i: integer;
begin
  userdefinedsymbols_cs.enter;
  try
    setlength(list, userdefinedsymbolspos);
    for i := 0 to userdefinedsymbolspos - 1 do
      list[i] := userdefined_symbols[i];

  finally
    userdefinedsymbols_cs.Leave;
  end;
end;

procedure t_sym_handler.enumerate_userdefined_symbols(list: TStrings);
var
  i: integer;
  extradata: ^tuds_enum;
begin
  list.Clear;
  userdefinedsymbols_cs.enter;
  for i := 0 to userdefinedsymbolspos - 1 do
  begin
    getmem(extradata, sizeof(tuds_enum));
    extradata.address := userdefined_symbols[i].address;
    extradata.allocsize := userdefined_symbols[i].allocsize;
    extradata.addressstring := @userdefined_symbols[i].addressstring[1];
    extradata.do_not_save := userdefined_symbols[i].do_not_save;

    list.Addobject(userdefined_symbols[i].symbolname, pointer(extradata));
  end;
  userdefinedsymbols_cs.leave;
end;

procedure t_sym_handler.fill_memory_regions_with_module_data(var mr: t_memory_regions;
  startaddress: ptruint; size: dword);
var
  currentaddress: ptruint;
  mi: tmoduleinfo;
  sizeleft: dword;
  i: integer;
  closest: integer;
begin
  modulelist_mrew.beginread;
  try
    if modulelistpos = 0 then exit;

    currentaddress := startaddress;
    sizeleft := size;

    while sizeleft > 0 do
    begin
      if get_module_by_address(currentaddress, mi) then
      begin
        setlength(mr, length(mr) + 1);

        mr[length(mr) - 1].BaseAddress := currentaddress;
        mr[length(mr) - 1].MemorySize := mi.basesize - (currentaddress - mi.baseaddress);

        if mr[length(mr) - 1].MemorySize > sizeleft then
          mr[length(mr) - 1].MemorySize := sizeleft;

        sizeleft := sizeleft - mr[length(mr) - 1].MemorySize;
        Inc(currentaddress, mr[length(mr) - 1].MemorySize);
      end
      else
      begin
        closest := -1;
        for i := 0 to modulelistpos - 1 do
        begin
          if modulelist[i].baseaddress > currentaddress then
          begin
            closest := i;
            break;
          end;
        end;

        for i := 0 to modulelistpos - 1 do
          if (modulelist[i].baseaddress > currentaddress) and
            (modulelist[i].baseaddress < modulelist[closest].baseaddress) then
            closest := i;

        if modulelist[closest].baseaddress < currentaddress then exit;

        mi := modulelist[closest];
        Inc(sizeleft, mi.baseaddress - currentaddress);
        currentaddress := mi.baseaddress;
      end;
    end;

  finally
    modulelist_mrew.endread;
  end;
end;

function t_sym_handler.open_database_if_needed: boolean;
begin
  {$IFDEF windows}
  result:=true;
  try
    if symbol_data_base=nil then
    begin
      symbol_data_base:=TSQLite3Connection.Create(nil);
      symbol_data_base.DatabaseName:=databasepath;
      symbol_data_base.Transaction:=TSQLTransaction.Create(symbol_data_base);
      symbol_data_base.Connected:=true;
    end;
  except
    on e: exception do
    begin
      outputdebugstring('OpenDatabaseIfNeeded:'+e.message);
      result:=false;

      if symbol_data_base<>nil then
        freeandnil(symbol_data_base);
    end;

  end;
{$else}
  Result := False;
  {$ENDIF}
end;

procedure t_sym_handler.get_structure_elements(callbackid: integer; moduleid: integer;
  typeid: integer; list: TStringList);
var
  q: TSQLQuery = nil;
  elementinfo: tdb_element_info = nil;
  i: longint;
begin
  symbolloaderthread.debugpart := 110;

  {$IFDEF windows}
  if callbackid=-1 then
  begin
    q:=TSQLQuery.Create(nil);
    q.DataBase:=symbol_data_base;
    try

      q.sql.text:='select elementname, offset, basetype, type, tag from elements where moduleid=:moduleid and typeid=:typeid';
      q.ParamByName('moduleid').AsInteger:=moduleid;
      q.ParamByName('typeid').AsInteger:=typeid;
      q.Prepare;
      q.Active:=true;
      q.first;
      while not q.EOF do
      begin
        elementinfo:=tdb_element_info.create;
        if elementinfo=nil then
        begin
          outputdebugstring('TDBElementInfo.create returned nil');
          exit;
        end;
        i:=q.FieldByName('offset').AsInteger;
        elementinfo.offset:=i;
        i:=q.FieldByName('basetype').AsInteger;
        elementinfo.basetype:=i;
        i:=q.FieldByName('type').AsInteger;
        elementinfo.typeid:=i;
        i:=q.FieldByName('tag').AsInteger;
        elementinfo.tag:=t_sym_tag_enum(i);

        if elementinfo.tag=sym_tag_pointer_type then
          elementinfo.vartype:=vtPointer
        else
        begin
          case t_basic_type(elementinfo.basetype) of
            btChar: elementinfo.vartype:=vtString;
            bt_w_char: elementinfo.vartype:=vtUnicodeString;
            bt_int: elementinfo.vartype:=vt_dword;
            bt_u_int: elementinfo.vartype:=vt_dword;
            bt_float: elementinfo.vartype:=vt_single;
            bt_bcd: elementinfo.vartype:=vt_byte;
            bt_bool: elementinfo.vartype:=vt_byte;
            bt_long: elementinfo.vartype:=vtQword;
            bt_u_long: elementinfo.vartype:=vtQword;
            btCurrency: elementinfo.vartype:=vt_dword;
            bt_date: elementinfo.vartype:=vt_dword;
            btVariant: elementinfo.vartype:=vt_dword;
            bt_complex: elementinfo.vartype:=vt_dword;
            bt_bit: elementinfo.vartype:=vt_dword;
            bt_bstr:elementinfo.vartype:=vtString;
            bt_hresult: elementinfo.vartype:=vt_dword;
            else
            begin
              elementinfo.vartype:=vt_dword;
            end;

          end;
        end;
        list.addobject(q.FieldByName('elementname').AsString, elementinfo);

        q.next;
      end;

      q.active:=false;

    finally
      if q<>nil then
        freeandnil(q);
    end;

  end
  else
{$ENDIF}
  begin
    structure_element_list_callbacks[callbackid].element_list_callback(moduleid, typeid, list);
  end;
end;

procedure t_sym_handler.get_structure_elements_from_name(Name: string; list: TStringList);
begin
  symbolloaderthread.get_structure_from_name(Name, list);
end;

function t_sym_handler.get_structure_list(list: TStringList; max: integer = -1): integer;
var
  q: TSQLQuery;
  moduleidstring: string;

  structinfo: tdb_struct_info;
  i: integer;
begin
  Result := 0;
  if is_trainer then exit;
  for i := 0 to length(structure_element_list_callbacks) - 1 do
    structure_element_list_callbacks[i].structure_list_callback(i, list, max);

  if (max <> -1) and (list.Count >= max) then exit;

  if has_defined_structures then
  begin
    moduleidstring := '';
    modulelist_mrew.beginread;
    try
      for i := 0 to modulelistpos - 1 do
        if modulelist[i].has_struct_info then
        begin
          if moduleidstring = '' then
            moduleidstring := IntToStr(modulelist[i].database_module_id)
          else
            moduleidstring := moduleidstring + ',' + IntToStr(modulelist[i].database_module_id);
        end;
    finally
      modulelist_mrew.endread;
    end;

    begin
      symbolloadervalid.Beginread;
      try
        if symbolloaderthread <> nil then
        begin
          symbolloaderthread.driverlist_mrew.Beginread;
          try
            for i := 0 to symbolloaderthread.driverlistpos - 1 do
              if symbolloaderthread.driverlist[i].has_struct_info then
                if moduleidstring = '' then
                  moduleidstring := IntToStr(symbolloaderthread.driverlist[i].database_module_id)
                else
                  moduleidstring :=
                    moduleidstring + ',' + IntToStr(symbolloaderthread.driverlist[i].database_module_id);
          finally
            symbolloaderthread.driverlist_mrew.endread;
          end;
        end;
      finally
        symbolloadervalid.endread;
      end;
    end;

    if moduleidstring = '' then
    begin
      symbolloaderthread.get_structure_list(list);
      exit(1);
    end;
    if not open_database_if_needed then exit;

    {$IFDEF windows}
    q:=TSQLQuery.Create(nil);
    try

      q.sql.text:='select * from structures where moduleid in ('+moduleidstring+')';
      q.DataBase:=symbol_data_base;
      q.Active:=true;

      q.First;
      while (not q.EOF)do
      begin
        structinfo:=tdb_struct_info.Create;
        structinfo.moduleid:=q.FieldByName('moduleid').AsInteger;
        structinfo.typeid:=q.FieldByName('typeid').AsInteger;
        structinfo.length:=q.FieldByName('length').AsInteger;
        structinfo.callbackid:=-1;
        list.AddObject(q.FieldByName('tablename').AsString, structinfo);

        q.next;
      end;

      q.Active:=false;
    finally
      q.free;
    end;
{$ENDIF}

    if list.Count = 0 then
    begin
      symbolloaderthread.get_structure_list(list);
      Result := 1;
    end;
  end
  else
  begin
    symbolloaderthread.get_structure_list(list);
    Result := 1;
  end;
end;

function t_sym_handler.has_defined_structures: boolean;
var
  i: integer;
begin
  if is_trainer then exit(False);
  if length(structure_element_list_callbacks) > 0 then exit(True);

  Result := True;

  modulelist_mrew.beginread;
  try
    for i := 0 to modulelistpos - 1 do
      if modulelist[i].has_struct_info then
        exit(True);
  finally
    modulelist_mrew.endread;
  end;

  symbolloadervalid.Beginread;
  try
    if symbolloaderthread <> nil then
    begin
      symbolloaderthread.driverlist_mrew.Beginread;
      try
        for i := 0 to symbolloaderthread.driverlistpos - 1 do
          if symbolloaderthread.driverlist[i].has_struct_info then
            exit(True);

      finally
        symbolloaderthread.driverlist_mrew.endread;
      end;

      if symbolloaderthread.has_enumerated_all_structures then exit(False);
    end;

  finally
    symbolloadervalid.endread;
  end;

  exit;
end;

function t_sym_handler.get_symbol_info(Name: string; var syminfo: tce_symbol_info): boolean;
var
  s: pce_symbol_info;
  i: integer;
begin
  Result := False;

  {$IFDEF windows}
  if dot_net_data_collector.Attached then
  begin
    dotnet_module_symbol_list_mrew.beginread;
    try
      for i:=0 to length(dotnet_module_symbol_list)-1 do
      begin
        s:=dotnet_module_symbol_list[i].symbollist.FindSymbol(name);

        if s<>nil then
        begin
          syminfo:=s^;
          result:=true;
          exit;
        end;
      end;

    finally
      dotnet_module_symbol_list_mrew.endread;
    end;
  end;
{$ENDIF}

  symbollists_mrew.Beginread;
  try
    for i := length(symbollists) - 1 downto 0 do
    begin
      s := symbollists[i].FindSymbol(Name);

      if s <> nil then
      begin
        syminfo := s^;
        Result := True;
        exit;
      end;
    end;
  finally
    symbollists_mrew.Endread;
  end;

  s := symbollist.FindSymbol(Name);
  if s <> nil then
  begin
    syminfo := s^;
    Result := True;
  end;
end;

procedure t_sym_handler.get_symbol_list(address: ptruint; list: TStrings);
var
  si: pce_symbol_info;
  mi: TModuleInfo;
  symbolname: string;
  i: integer;
  params: string;

  sl: array of t_symbol_list_handler;
begin
  list.Clear;
  if get_module_by_address(address, mi) then
  begin

    {$IFDEF windows}
    if dot_net_data_collector.Attached then
    begin
      dotnet_module_symbol_list_mrew.beginread;
      for i:=0 to length(dotnet_module_symbol_list)-1 do
      begin
        if dotnet_module_symbol_list[i].modulebase=mi.baseaddress then
        begin
          si:=dotnet_module_symbol_list[i].symbollist.find_first_symbol_from_base(0);
          while si<>nil do
          begin
            symbolname:=si.originalstring;

            list.AddObject(symbolname, pointer(si.address));
            si:=si.next;
          end;
          break;
        end;
      end;

      dotnet_module_symbol_list_mrew.endread;
    end;
{$ENDIF}

    symbollists_mrew.Beginread;
    for i := length(symbollists) - 1 downto 0 do
    begin
      si := symbollists[i].find_first_symbol_from_base(mi.baseaddress);
      while (si <> nil) and in_range_q(si.address, mi.baseaddress, mi.baseaddress + mi.basesize) do
      begin
        symbolname := si.originalstring;

        list.AddObject(symbolname, pointer(si.address));
        si := si.Next;
      end;
    end;
    symbollists_mrew.Endread;

    si := symbollist.find_first_symbol_from_base(mi.baseaddress);
    while (si <> nil) and in_range_q(si.address, mi.baseaddress, mi.baseaddress + mi.basesize) do
    begin
      symbolname := si.originalstring;
      if si.extra <> nil then
      begin
        if si.extra.forwarder then
          symbolname := symbolname + ' --> ' + si.extra.forwards_to_string
        else
        begin
          params := '';
          for i := 0 to si.extra.parameters.Count - 1 do
          begin
            if i > 0 then
              params := params + ', ' + si.extra.parameters[i].vtype + ' ' + si.extra.parameters[i].Name
            else
              params := params + si.extra.parameters[i].vtype + ' ' + si.extra.parameters[i].Name;
          end;
          symbolname := symbolname + '(' + params + ')';
        end;
      end;

      list.AddObject(symbolname, pointer(si.address));
      si := si.Next;
    end;

  end;
end;

procedure t_sym_handler.get_module_list(list: TStrings);
var
  i, j: integer;
  list2: t_extra_module_info_list;
begin
  modulelist_mrew.BeginRead;
  for i := 0 to modulelistpos - 1 do
    list.AddObject(modulelist[i].modulename, TObject(modulelist[i].baseaddress));
  modulelist_mrew.EndRead;

  symbolloadervalid.Beginread;
  try
    if symbolloaderthread <> nil then
    begin
      symbolloaderthread.driverlist_mrew.beginread;
      try
        for i := 0 to symbolloaderthread.driverlistpos - 1 do
          list.addObject(symbolloaderthread.driverlist[i].modulename, TObject(
            symbolloaderthread.driverlist[i].baseaddress));
      finally
        symbolloaderthread.driverlist_mrew.endread;
      end;
    end;
  finally
    symbolloadervalid.Endread;
  end;

  symbollists_mrew.BeginRead;
  for i := length(symbollists) - 1 downto 0 do
  begin
    setlength(list2, 0);
    symbollists[i].get_module_list(list2);
    for j := 0 to length(list2) - 1 do
      list.AddObject(list2[j].modulename, TObject(list2[j].baseaddress));
  end;
  symbollists_mrew.endread;

end;

function t_sym_handler.in_system_module(address: ptrUint): boolean;
var
  mi: TModuleInfo;
begin
  Result := False;
  if get_module_by_address(address, mi) then
    Result := mi.is_system_module;
end;

function t_sym_handler.in_module(address: ptrUint): boolean;
var
  mi: TModuleInfo;
begin
  Result := get_module_by_address(address, mi);
end;

function t_sym_handler.are_symbols_loaded_for_module(symbolname: string): boolean;
var
  mi: TModuleInfo;
begin
  if getmodulebyname(symbolname, mi) then
    Result := mi.symbols_loaded
  else
    Result := False;
end;

procedure t_sym_handler.mark_module_as_loaded(address: ptruint);
var
  i: integer;
begin
  modulelist_mrew.beginread;
  for i := 0 to modulelistpos - 1 do
  begin
    if (address >= modulelist[i].baseaddress) and
      (address < modulelist[i].baseaddress + modulelist[i].basesize) then
    begin
      modulelist[i].symbols_loaded := True;
      break;
    end;
  end;
  modulelist_mrew.endread;
end;

function t_sym_handler.get_module_by_address(address: ptrUint; var mi: TModuleInfo): boolean;
var
  i: integer;
begin
  if (self <> nil) and (modulelist_mrew <> nil) then
  begin
    Result := False;
    modulelist_mrew.beginread;
    for i := 0 to modulelistpos - 1 do
      if (address >= modulelist[i].baseaddress) and
        (address < modulelist[i].baseaddress + modulelist[i].basesize) then
      begin
        if not modulelist[i].is64bitmodule then
          asm
            NOP
          end;
        mi := modulelist[i];

        Result := True;
        break;
      end;
    modulelist_mrew.endread;

    if not Result then
    begin
      symbolloadervalid.beginread;
      try
        if symbolloaderthread <> nil then
        begin
          symbolloaderthread.driverlist_mrew.beginread;
          try
            for i := 0 to symbolloaderthread.driverlistpos - 1 do
              if (address >= symbolloaderthread.driverlist[i].baseaddress) and
                (address < symbolloaderthread.driverlist[i].baseaddress +
                symbolloaderthread.driverlist[i].basesize) then
              begin
                mi := symbolloaderthread.driverlist[i];
                Result := True;
                break;
              end;

          finally
            symbolloaderthread.driverlist_mrew.Endread;
          end;
        end;

      finally
        symbolloadervalid.Endread;
      end;

      symbollists_mrew.beginread;
      for i := length(symbollists) - 1 downto 0 do
      begin
        Result := symbollists[i].get_module_by_address(address, mi);
        if Result then break;
      end;
      symbollists_mrew.endread;
    end;

  end;
end;

function t_sym_handler.getmodulebyname(modulename: string; var mi: TModuleInfo): boolean;
var
  i: integer;
  module_name_to_find: string;
  current_module_name: string;
begin
  Result := False;
  module_name_to_find := uppercase(modulename);

  if (length(module_name_to_find) > 0) and (module_name_to_find[1] = '"') then
  begin
    module_name_to_find := trim(module_name_to_find);
    module_name_to_find := copy(module_name_to_find, 2, length(module_name_to_find) - 2);
  end;

  modulelist_mrew.beginread;

  for i := 0 to modulelistpos - 1 do
  begin
    current_module_name := uppercase(modulelist[i].modulename);
    if current_module_name = module_name_to_find then
    begin
      mi := modulelist[i];
      Result := True;
      break;
    end;
  end;

  modulelist_mrew.endread;
  if not Result then
  begin
    symbollists_mrew.beginread;
    for i := length(symbollists) - 1 downto 0 do
    begin
      Result := symbollists[i].getModuleByName(module_name_to_find, mi);
      if Result then break;
    end;
    symbollists_mrew.Endread;
  end;

  symbolloadervalid.Beginread;
  try
    if (symbolloaderthread <> nil) and (symbolloaderthread.driverlistpos > 0) then
    begin
      symbolloaderthread.driverlist_mrew.beginread;
      try
        for i := 0 to symbolloaderthread.driverlistpos do
        begin
          if symbolloaderthread.driverlist[i].modulename = modulename then
          begin
            mi := symbolloaderthread.driverlist[i];
            exit(True);
          end;
        end;
      finally
        symbolloaderthread.driverlist_mrew.Endread;
      end;
    end;
  finally
    symbolloadervalid.Endread;
  end;

end;

function t_sym_handler.getsearchpath: string;
begin
  Result := searchpath;
end;

procedure t_sym_handler.setsearchpath(path: string);
begin
  searchpath := path;
end;

function t_sym_handler.get_extra_data_from_symbol_at_address(address: ptruint):
t_extra_symbol_data;
var
  si: pce_symbol_info;
begin
  Result := nil;

  symbolloadervalid.beginread;
  si := symbollist.FindAddress(address);
  if si <> nil then
    Result := si.extra;
  symbolloadervalid.Endread;

  if (Result <> nil) and ((not Result.filledin) and (not Result.forwarder)) then
    Result := nil;
end;

function t_sym_handler.get_name_from_address(address: ptrUint; symbols, modules, sections: boolean;
  baseaddress: PUINT64 = nil; found: PBoolean = nil; hexcharsize: integer = 8;
  important: boolean = True): string;
var
  offset: qword;
  offsetstring: string;
  mi: tmoduleinfo;
  si: pce_symbol_info;
  i: integer;
begin
  if found <> nil then
    found^ := False;

  if symbols then
  begin
    Result := self.get_userdefined_symbol_by_address(address);
    if Result <> '' then exit;

    for i := 0 to length(address_lookup_callbacks) - 1 do
    begin
      if assigned(address_lookup_callbacks[i]) then
      begin
        Result := address_lookup_callbacks[i](address);
        if Result <> '' then
          exit;
      end;
    end;

    symbolloadervalid.beginread;
    try
      if (symbolloaderthread <> nil) then
      begin
        begin
          si := nil;
          {$IFDEF windows}
          if dot_net_data_collector.Attached then
          begin
            dotnet_module_symbol_list_mrew.beginread;
            for i:=0 to length(dotnet_module_symbol_list)-1 do
            begin
              si:=dotnet_module_symbol_list[i].symbollist.FindAddress(address);
              if si<>nil then break;
            end;

            dotnet_module_symbol_list_mrew.endread;
          end;
{$ENDIF}

          if si = nil then
          begin
            symbollists_mrew.Beginread;
            for i := length(symbollists) - 1 downto 0 do
            begin
              si := symbollists[i].FindAddress(address);
              if si <> nil then break;
            end;

            symbollists_mrew.endread;

            if si = nil then
              si := symbollist.FindAddress(address);
          end;

          if si <> nil then
          begin
            offset := address - si.address;

            Result := si.originalstring;

            if offset > 0 then
              Result := Result + '+' + inttohex(offset, 1);

            if baseaddress <> nil then
              baseaddress^ := si.Address;

            if found <> nil then
              found^ := True;

            exit;
          end
          else
          begin
            if symbolloaderthread.isloading and important then
            begin
              Result := symbolloaderthread.get_symbol_from_address(address);

              if (Result = '') and (not symbolloaderthread.isloading) then
                Result := get_name_from_address(address, symbols, modules,
                  sections, baseaddress, found, hexcharsize);

              if Result <> '' then exit;
            end;
          end;

        end;

      end;
    finally
      symbolloadervalid.endread;
    end;
  end;

  mi.baseaddress := 0;
  if sections then
  begin
    if get_module_by_address(address, mi) then
    begin
      for i := 0 to length(mi.sections) - 1 do
        if InRangeX(address, mi.sections[i].address, mi.sections[i].address +
          mi.sections[i].size - 1) then
        begin
          offset := address - mi.sections[i].address;

          if offset > 0 then
            offsetstring := '+' + inttohex(offset, 1)
          else
            offsetstring := '';

          if mi.sections[i].Name[1] = '.' then
            exit(mi.modulename + mi.sections[i].Name + offsetstring)
          else
            exit(mi.modulename + '.' + mi.sections[i].Name + offsetstring);
        end;
    end;
  end;

  if modules then
  begin

    if (mi.baseaddress <> 0) or get_module_by_address(address, mi) then
    begin
      if address - mi.baseaddress = 0 then
        Result := mi.modulename
      else
        Result := mi.modulename + '+' + inttohex(address - mi.baseaddress, 1);

      if baseaddress <> nil then
        baseaddress^ := mi.baseaddress;

      if found <> nil then
        found^ := True;
      exit;
    end;
  end;

  Result := inttohex(address, hexcharsize);

end;

function t_sym_handler.get_name_from_address(address: ptrUint; var found: boolean;
  hexcharsize: integer = 8): string;
begin
  Result := get_name_from_address(address, self.showsymbols, self.showmodules, self.showsections,
    nil, @found, hexcharsize);
end;

function t_sym_handler.get_name_from_address(address: ptrUint): string;
begin
  Result := get_name_from_address(address, self.showsymbols, self.showmodules, self.showsections);
end;

function t_sym_handler.get_address_from_name_l(Name: string; waitforsymbols: boolean = True): ptrUint;
var
  e: boolean;
begin
  Result := get_address_from_name(Name, waitforsymbols, e);
  if e then
  begin
    if exception_on_lua_lookup then
      raise symexception.Create(Format(rs_failure_determining_what_means, [Name]))
    else
      Result := 0;
  end;
end;

function t_sym_handler.get_address_from_name(Name: string): ptrUint;
begin
  Result := get_address_from_name(Name, True);
end;

function t_sym_handler.get_address_from_name(Name: string; waitforsymbols: boolean): ptrUint;
var
  x: boolean;
begin
  Result := get_address_from_name(Name, True, x, nil);

  if x then
    raise symexception.Create(Format(rs_failure_determining_what_means, [Name]));
end;

function t_sym_handler.get_address_from_name(Name: string; waitforsymbols: boolean;
  out haserror: boolean): ptrUint;
begin
  Result := get_address_from_name(Name, waitforsymbols, haserror, nil);
  if haserror then Result := 0;
end;

function t_sym_handler.get_address_from_name_shallow(Name: string; waitforsymbols: boolean;
  out haserror: boolean): ptrUint;
begin
  Result := get_address_from_name(Name, waitforsymbols, haserror, nil, True);
end;

function t_sym_handler.get_address_from_name(Name: string; waitforsymbols: boolean;
  out haserror: boolean; context: PContext; shallow: boolean = False): ptrUint;

  function callback_check(s: string; cbType: t_symbol_lookup_callback_point): ptruint;
  var
    slcindex: integer;
  begin
    Result := 0;
    for slcindex := 0 to length(symbol_lookup_callbacks[cbType]) - 1 do
    begin
      if assigned(symbol_lookup_callbacks[cbType][slcindex]) then
      begin
        Result := symbol_lookup_callbacks[cbType][slcindex](s);
        if Result <> 0 then exit;
      end;
    end;
  end;

type
  t_calculation = (calc_addition, calc_substraction);
var
  mi: tmoduleinfo;
  si: pce_symbol_info;
  offset: integer;
  i, j, k: integer;

  p: pchar;
  ws: widestring;
  pws: pwidechar;

  tokens: TTokens;
  mathstring: string;
  has_multiplication, has_pointer: boolean;
  found: boolean;

  nextoperation: t_calculation;
  regnr: integer;

  s: string;
  a, br: ptruint;

  pointerstartlist: array of record
    start: integer;
    tokentype: t_sym_handler_token_type;
    end;
  pointerstartpos, pointerstartmax: integer;

  next_token_type: t_sym_handler_token_type;

  v64: qword;

  mr: t_memory_record;
  contexthandler: t_context_info;
  reg: p_context_element_register;
  e: boolean;

  function apply_token_type(Value: qword): qword;
  begin
    case next_token_type of
      ttByte: Result := byte(Value);
      ttWord: Result := word(Value);
      tt_dword: Result := Dword(Value);
      tt_qword: Result := Qword(Value);
      ttShortInt: Result := shortint(Value);
      ttSmallint: Result := smallint(Value);
      ttLongint: Result := longint(Value);
      ttInt64: Result := int64(Value);
      else
        Result := Value;
    end;

    next_token_type := tt_qword;
  end;

begin
  contexthandler := nil;
  next_token_type := tt_qword;
  pointerstartpos := 0;
  pointerstartmax := 16;
  setlength(pointerstartlist, pointerstartmax);

  has_multiplication := False;
  Name := trim(Name);
  has_pointer := False;
  haserror := False;
  offset := 0;

  if not shallow then
  begin
    Result := callback_check(Name, slStart);
    if Result <> 0 then exit;
  end;

  if length(Name) >= 2 then
  begin
    if Name[1] = '$' then
    begin
      val(Name, Result, i);
      if i = 0 then exit;
    end;
  end;

  val('$' + Name, Result, i);
  if i = 0 then exit;

  if lowercase(copy(Name, 1, 2)) = '0x' then
  begin
    val(Name, Result, i);
    if i = 0 then exit;
  end;

  if not shallow then
  begin
    Result := callback_check(Name, sl_not_int);
    if Result <> 0 then exit;
  end;

  tokenize(Name, tokens);

  if length(tokens) = 0 then
  begin
    haserror := True;
    exit;
  end;

  if (tokens[0][1] = '*') or (tokens[length(tokens) - 1][1] in ['*', '+', '-']) then
  begin
    haserror := True;
    exit;
  end;

  symbolloadervalid.beginread;
  try
    for i := 0 to length(tokens) - 1 do
    begin
      if (length(tokens[i]) > 0) and (not (tokens[i][1] in ['[', ']', '+', '-', '*', '(', ')'])) then
      begin
        val('$' + tokens[i], v64, j);
        Result := v64;

        if j > 0 then
        begin

          if getmodulebyname(tokens[i], mi) then
          begin
            tokens[i] := inttohex(apply_token_type(mi.baseaddress), 8);
            continue;
          end
          else
          begin

            if ((i + 1) < length(tokens)) and ((tokens[i + 1] = '-') or (tokens[i + 1] = '+')) then
            begin
              s := tokens[i];
              found := False;
              for j := i + 1 to length(tokens) - 1 do
              begin
                if (tokens[j] = '*') then break;
                s := s + tokens[j];
                if getmodulebyname(s, mi) then
                begin
                  found := True;
                  tokens[i] := inttohex(apply_token_type(mi.baseaddress), 8);
                  for k := i + 1 to j do
                    tokens[k] := '';

                end;
                if found then break;

              end;
              if found then continue;
            end;

            if not shallow then
            begin
              Result := callback_check(tokens[i], sl_not_module);
              if Result > 0 then
              begin
                tokens[i] := inttohex(apply_token_type(Result), 8);
                continue;
              end;
            end;

            if (not shallow) and (context <> nil) then
            begin
              if contexthandler = nil then
                contexthandler := get_best_context_handler;

              {$ifdef darwin}
              outputdebugstring('is '+tokens[i]+' a register?');
{$endif}
              reg := contexthandler.getRegister(tokens[i]);
              if reg <> nil then
              begin
                tokens[i] := inttohex(reg^.getValue(context), 8);
                {$ifdef darwin}
                outputdebugstring('yes: '+tokens[i]);
{$endif}
                continue;
              end;
            end;

            {$IFDEF windows}

{$ENDIF}
            begin
              Result := get_userdefined_symbol_by_name(tokens[i]);
              if Result > 0 then
              begin
                tokens[i] := inttohex(apply_token_type(Result), 8);
                continue;
              end;

              if not shallow then
              begin
                Result := callback_check(tokens[i], sl_not_userdefined_symbol);
                if Result > 0 then
                begin
                  tokens[i] := inttohex(apply_token_type(Result), 8);
                  continue;
                end;
              end;

              {$ifdef windows}
              if (dbk_loaded) and (length(tokens[i])>6) and (pos('KERNEL_',uppercase(tokens[i]))>0) then
              begin
                tokens[i]:=copy(tokens[i],8,length(tokens[i])-7);
                ws:=tokens[i];
                pws:=@ws[1];
                result:=ptrUint(GetKProcAddress(pws));
                if result<>0 then
                begin
                  tokens[i]:=inttohex(apply_token_type(result),8);
                  continue;
                end;
              end;
{$endif}

              if (symbolloaderthread <> nil) then
              begin

                tokens[i] := StringReplace(tokens[i], '!', '.', []);

                si := nil;
                {$IFDEF windows}
                if dot_net_data_collector.Attached then
                begin
                  dotnet_module_symbol_list_mrew.beginread;
                  for j:=0 to length(dotnet_module_symbol_list)-1 do
                  begin
                    si:=dotnet_module_symbol_list[j].symbollist.FindSymbol(tokens[i]);
                    if si<>nil then break;
                  end;

                  dotnet_module_symbol_list_mrew.Endread;
                end;
{$ENDIF}

                if si = nil then
                begin
                  symbollists_mrew.Beginread;
                  for j := length(symbollists) - 1 downto 0 do
                  begin
                    if (symbollists[j].PID = 0) or (processid = symbollists[j].PID) then
                    begin
                      si := symbollists[j].FindSymbol(tokens[i]);
                      if si <> nil then break;
                    end;
                  end;

                  symbollists_mrew.EndRead;
                  if si = nil then
                    si := symbollist.FindSymbol(tokens[i]);
                end;

                if si = nil then
                begin
                  {$ifdef windows}
                  if uppercase(copy(tokens[i],1,11))='THREADSTACK' then
                  begin
                    s:=copy(tokens[i], 12, length(tokens[i])-12+1);
                    if s='' then s:='0';

                    if TryStrToInt(s, j) then
                    begin
                      a:=get_stack_start(j);
                      if a<>0 then
                      begin
                        tokens[i]:=inttohex(apply_token_type(a),8);
                        continue;
                      end;
                    end;
                  end;
{$endif}

                  if lookup_structure_offset(tokens[i], offset) then
                  begin
                    tokens[i] := inttohex(apply_token_type(offset), 8);
                    continue;
                  end;

                  if symbolloaderthread.isloading and (waitforsymbols) then
                  begin
                    a := symbolloaderthread.get_address_from_symbol(tokens[i]);
                    if a <> 0 then
                    begin
                      tokens[i] := inttohex(apply_token_type(a), 8);
                      continue;
                    end;

                    if symbolloaderthread.isloading and (waitingfrm <> nil) then
                    begin
                      haserror := True;
                      exit;
                    end;
                  end;

                  if waitforsymbols and (not shallow) then
                  begin
                    outputdebugstring('going to wait for all symbols loaded because of ' + Name);
                    if not shallow then outputdebugstring('shallow=false');

                    waitforsymbolsloaded;
                    si := symbollist.FindSymbol(tokens[i]);
                  end;
                end;

                found := False;
                while si <> nil do
                begin
                  if (si.extra <> nil) and (si.extra.forwarder) then
                  begin
                    if (si.extra.forwards_to = 0) then
                    begin
                      if si.extra.forwards_to_string = '' then
                      begin
                        getmem(p, 128);

                        br := 0;
                        if not targetself then
                          haserror := not readprocessmemory(processhandle,
                            pointer(si.address), p, 127, br)
                        else
                          haserror := not readprocessmemory(GetCurrentProcess,
                            pointer(si.address), p, 127, br);

                        p[br] := #0;

                        if not haserror then
                          si.extra.forwards_to_string := p;

                        freememandnil(p);
                      end;

                      si.extra.forwards_to :=
                        get_address_from_name(si.extra.forwards_to_string, waitforsymbols, hasError, context, shallow);
                      if haserror then
                      begin
                        if si.alternative <> nil then
                        begin
                          si := si.alternative;
                          hasError := False;
                          continue;
                        end
                        else
                          break;
                      end;

                    end;

                    tokens[i] := inttohex(apply_token_type(si.extra.forwards_to), 8);
                    found := True;
                    break;
                  end
                  else
                  begin
                    tokens[i] := inttohex(apply_token_type(si.address), 8);
                    found := True;
                    break;
                  end;

                end;

                if found then continue;

              end;
            end;

            if tokens[i][1] = '$' then
            begin
              j := lua_gettop(lua_vm);
              try
                s := copy(tokens[i], 2, length(tokens[i]));
                lua_getglobal(lua_vm, PChar(s));
                if lua_isnil(lua_vm, -1) then
                begin
                  lua_settop(lua_vm, j);

                  if lua_dostring(lua_vm, PChar('return ' + s)) <> 0 then
                  begin
                    lua_settop(lua_vm, j);
                    lua_pushnil(lua_vm);
                  end;
                end;

                k := lua_type(lua_vm, j + 1);

                if lua_isuserdata(lua_vm, j + 1) then
                begin
                  tokens[i] := inttohex(ptruint(lua_to_ce_user_data(lua_vm, j + 1)), 8);
                  continue;
                end
                else
                if (k <> LUA_TSTRING) and (lua_isnumber(lua_vm, j + 1)) then
                begin
                  tokens[i] := inttohex(apply_token_type(lua_tointeger(lua_vm, j + 1)), 8);
                  continue;
                end
                else
                if lua_isstring(lua_vm, j + 1) then
                begin
                  s := lua_tostring(lua_vm, j + 1);

                  if pos('$', s) = 0 then
                  begin
                    e := False;
                    tokens[i] := inttohex(apply_token_type(get_address_from_name(s, True, e)), 8);
                    if e then
                      tokens[i] :=
                        inttohex(apply_token_type(get_address_from_name('"' + s + '"', True, e)), 8);

                    if e then
                    begin
                      haserror := True;
                      exit;
                    end;

                    continue;
                  end;

                end;
              finally
                lua_settop(lua_vm, j);
              end;

            end;

            if not shallow then
            begin
              Result := callback_check(tokens[i], sl_not_symbol);
              if Result > 0 then
              begin
                tokens[i] := inttohex(apply_token_type(Result), 8);
                continue;
              end;
            end;

            if i < length(tokens) - 1 then
            begin
              tokens[i + 1] := tokens[i] + tokens[i + 1];
              tokens[i] := '';
            end
            else
            begin
              if not shallow then
              begin
                Result := callback_check(tokens[i], sl_failure);
                if Result > 0 then
                begin
                  tokens[i] := inttohex(apply_token_type(Result), 8);
                  continue;
                end;
              end;

              haserror := True;
              exit;
            end;

          end;
        end
        else
          tokens[i] := inttohex(apply_token_type(Result), 8);
      end
      else
      begin
        if (length(tokens[i]) > 0) then
          case tokens[i][1] of
            '*': has_multiplication := True;

            '(':
            begin
              if (length(tokens) > i + 2) and (tokens[i + 2] = ')') then
              begin
                if is_type_token(tokens[i + 1], next_token_type) then
                begin
                  tokens[i] := '';
                  tokens[i + 1] := '';
                  tokens[i + 2] := '';
                  continue;
                end;
              end;

              s := '';
              for j := i + 1 to length(tokens) - 1 do
              begin

                if tokens[j] = ')' then
                begin
                  mr := MainForm.addresslist.get_record_with_description(s);
                  if mr <> nil then
                  begin

                    for k := i + 1 to j do
                      tokens[k] := '';

                    tokens[i] := inttohex(mr.cached_address, 1);

                  end;

                  break;
                end
                else
                  s := s + tokens[j];
              end;

            end;

            '[':
            begin
              has_pointer := True;

              pointerstartlist[pointerstartpos].start := i;
              pointerstartlist[pointerstartpos].tokentype := next_token_type;
              next_token_type := tt_qword;

              Inc(pointerstartpos);
              if pointerstartpos >= pointerstartmax then
              begin
                pointerstartmax := pointerstartmax * 2;
                setlength(pointerstartlist, pointerstartmax);
              end;

            end;

            ']':
            begin
              if has_pointer then
              begin
                s := '';
                if pointerstartpos = 0 then
                begin
                  haserror := True;
                  exit;
                end;

                Dec(pointerstartpos);
                k := pointerstartlist[pointerstartpos].start;

                for j := k + 1 to i - 1 do
                begin
                  s := s + tokens[j];
                  tokens[j] := '';
                end;

                a := get_address_from_name(s, waitforsymbols, haserror, context);
                if haserror then exit;

                if not targetself then
                  haserror := not readprocessmemory(processhandle,
                    pointer(a), @a, processhandler.pointersize, br)
                else
                  haserror := not readprocessmemory(GetCurrentProcess, pointer(a), @a,
                    {$ifdef cpu32}
4
                    {$else}
                    8
                    {$endif}
                    , br);

                if haserror then exit;

                tokens[i] := '';
                next_token_type := pointerstartlist[pointerstartpos].tokentype;
                tokens[k] := inttohex(apply_token_type(a), 8);

                if pointerstartpos = 0 then
                  has_pointer := False;
              end
              else
              begin
                haserror := True;
                exit;
              end;

            end;
          end;
      end;
    end;

  finally
    symbolloadervalid.endread;
  end;

  if has_multiplication then
  begin
    i := 0;
    while i < length(tokens) - 1 do
    begin
      if tokens[i] = '' then
      begin
        for j := i to length(tokens) - 2 do
          tokens[j] := tokens[j + 1];

        setlength(tokens, length(tokens) - 1);
        continue;
      end;

      Inc(i);
    end;

  end;

  try
    if has_multiplication then
    begin
      for i := 0 to length(tokens) - 1 do
      begin
        if tokens[i] = '*' then
        begin
          tokens[i - 1] := inttohex(str_to_q_word_ex('$' + tokens[i - 1]) * strtoint64('$' + tokens[i + 1]), 8);
          tokens[i] := '';
          tokens[i + 1] := '';
        end;
      end;

    end;

    Result := 0;
    nextoperation := calc_addition;
    for i := 0 to length(tokens) - 1 do
    begin
      if length(tokens[i]) > 0 then
      begin
        case tokens[i][1] of
          '+': nextoperation := calc_addition;
          '-':
          begin
            if nextoperation = calc_substraction then
              nextoperation := calc_addition
            else
              nextoperation := calc_substraction;
          end;

          else
          begin
            case nextoperation of
              calc_addition:
                Result := Result + str_to_q_word_ex('$' + tokens[i]);

              calc_substraction:
                Result := Result - str_to_q_word_ex('$' + tokens[i]);

            end;

            nextoperation := calc_addition;

          end;
        end;

      end;
    end;

  except
    hasError := True;
  end;

end;

function t_sym_handler.get_layout_from_address(address: ptruint;
  var addressdata: t_address_data): boolean;
begin
  Result := False;
  {$IFDEF windows}
  if has_dot_net_access then
  begin
    try
      if dot_net_data_collector.Attached then
        dot_net_data_collector.get_address_data(address, addressdata);

      result:=addressdata.startaddress<>0;
    except
      freeandnil(dot_net_data_collector);
    end;
  end;
{$ENDIF}
end;

function t_sym_handler.loadmodulelist_internal: boolean;
var
  ths: thandle;
  me32: MODULEENTRY32;
  s: string;
  x: string;

  i: integer;

  processid: dword;
  modulename: string;

  already_in_the_list: boolean;

  is64_bit_process: boolean;

  newmodulelist: t_module_info_array;
  newmodulelistpos: integer;
  sectionlist: TStringList;
  si: t_section_info;
begin

  Result := False;
  is64_bit_process := processhandler.is64Bit;

  ZeroMemory(@me32, sizeof(MODULEENTRY32));

  try

    if targetself then
      processid := getcurrentprocessid
    else
      processid := processhandlerunit.ProcessID;

    if processid = 0 then exit;

    ths := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE or TH32CS_SNAPMODULE32
      {$ifdef darwin}
or ifthen(targetself, TH32CS_SNAPMODULENOSYM,0)
      {$endif}
      , processid);

    modulelist_mrew.BeginRead;
    try
      newmodulelistpos := 0;
      setlength(newmodulelist, length(modulelist));

      if ths <> 0 then
      begin
        me32.dwSize := sizeof(MODULEENTRY32);
        if ths <> 0 then
        begin
          try
            if module32first(ths, me32) then
              repeat
                s := WinCPToUTF8(PChar(@me32.szModule[0]));
                x := WinCPToUTF8(PChar(@me32.szExePath[0]));
                if (s[1] <> '[') then
                  modulename := extractfilename(s)
                else
                  modulename := s;

                already_in_the_list := False;
                for i := 0 to newmodulelistpos - 1 do
                begin
                  if (newmodulelist[i].baseaddress = ptrUint(me32.modBaseAddr)) then
                  begin
                    already_in_the_list := True;
                    break;
                  end;

                end;

                if not already_in_the_list then
                begin
                  if newmodulelistpos + 1 >= length(newmodulelist) then
                    setlength(newmodulelist, length(newmodulelist) * 2);

                  newmodulelist[newmodulelistpos].modulename := modulename;
                  newmodulelist[newmodulelistpos].modulepath := x;

                  newmodulelist[newmodulelistpos].is_system_module :=
                    (pos(lowercase(WindowsDir), lowercase(x)) > 0) and (ExtractFileExt(lowercase(x)) <> '.exe');

                  newmodulelist[newmodulelistpos].baseaddress := ptrUint(me32.modBaseAddr);
                  newmodulelist[newmodulelistpos].basesize := me32.modBaseSize;

                  if not processhandler.is_network then
                  begin
                    {$ifdef darwin}

                  newmodulelist[newmodulelistpos].is64bitmodule:=me32.is64bit;
{$endif}

                    {$ifdef windows}
                  if not targetself then
                  begin
                    sectionlist:=tstringlist.create;
                    if peinfo_get_section_list(newmodulelist[newmodulelistpos].baseaddress,sectionlist) then
                    begin
                      setlength(newmodulelist[newmodulelistpos].sections, sectionlist.count);
                      for i:=0 to sectionlist.count-1 do
                      begin
                        si:=t_section_info(sectionlist.Objects[i]);
                        newmodulelist[newmodulelistpos].sections[i].name:=si.name;
                        newmodulelist[newmodulelistpos].sections[i].size:=si.size;
                        newmodulelist[newmodulelistpos].sections[i].file_address:=si.file_address;
                        newmodulelist[newmodulelistpos].sections[i].address:=si.virtualAddress;
                        si.Free;
                      end;
                    end;
                    sectionlist.free;
                  end;

                  if not peinfo_is64bitfile(x, newmodulelist[newmodulelistpos].is64bitmodule) then
                  begin
                    {$ifdef cpu64}
                    if is64_bit_process then
                      newmodulelist[newmodulelistpos].is64bitmodule:=true
                    else
                    begin
                      if newmodulelist[newmodulelistpos].is_system_module then
                      begin
                        if pos('wow64', lowercase(ExtractFilePath(x)))>0 then
                          newmodulelist[newmodulelistpos].is64bitmodule:=false
                        else
                          newmodulelist[newmodulelistpos].is64bitmodule:=true;
                      end;
                    end;
                    {$endif}
                  end;
{$endif}

                    if processhandler.is64Bit <> newmodulelist[newmodulelistpos].is64bitmodule then
                    begin
                      newmodulelist[newmodulelistpos].modulename :=
                        '_' + newmodulelist[newmodulelistpos].modulename;
                    end;

                  end
                  else
                  begin
                    newmodulelist[newmodulelistpos].is64bitmodule := processhandler.is64Bit;

                    if not newmodulelist[newmodulelistpos].is64bitmodule then
                      asm
                        NOP
                      end;

                    if pos('/system/', lowercase(x)) = 1 then
                      newmodulelist[newmodulelistpos].is_system_module := True;

                    newmodulelist[newmodulelistpos].elfpart := me32.GlblcntUsage;
                    newmodulelist[newmodulelistpos].elffileoffset := me32.ProccntUsage;
                  end;

                  if (not newmodulelist[newmodulelistpos].is_system_module) and
                    (common_module_list <> nil) then
                    newmodulelist[newmodulelistpos].is_system_module :=
                      common_module_list.IndexOf(lowercase(newmodulelist[newmodulelistpos].modulename)) <> -1;

                  Inc(newmodulelistpos);

                  if (modulelistpos = 0) or (newmodulelistpos > modulelistpos) or
                    (modulelist[newmodulelistpos - 1].baseaddress <> newmodulelist[newmodulelistpos - 1].baseaddress) then
                    Result := True;
                end;

              until not module32next(ths, me32);
          finally
            closehandle(ths);
          end;
        end;
      end;

    finally
      modulelist_mrew.EndRead;
    end;

    if newmodulelistpos <> modulelistpos then
      Result := True;

    if Result then
    begin
      modulelist_mrew.BeginWrite;
      try
        modulelist := newmodulelist;
        modulelistpos := newmodulelistpos;
      finally
        modulelist_mrew.EndWrite;
      end;
    end;

    modulelist_last_update := GetTickCount64;
  except
    on e: Exception do
      OutputDebugString('TSymhandler.loadmodulelist exception:' + e.message);
  end;

  {$ifndef jni}
  if Result then
  begin
    module_list_changed_notification_list_cs.Enter;
    for i := 0 to length(module_list_changed_notification_list) - 1 do
      if assigned(module_list_changed_notification_list[i]) then
        module_list_changed_notification_list[i](self);

    module_list_changed_notification_list_cs.Leave;

    reinitialize_disassembler_comments;
  end;
  {$endif}

end;

procedure t_sym_handler.load_module_list_thread;
begin
  loadmodulelist_internal;
  fetching_module_list := False;
end;

function t_sym_handler.load_module_list(async: boolean = False): boolean;
begin
  if async then
  begin
    if fetching_module_list then exit(False);

    fetching_module_list := True;
    TThread.ExecuteInThread(load_module_list_thread);
    exit(False);
  end
  else
    exit(loadmodulelist_internal);
end;

function t_sym_handler.get_last_module_list_update_time;
begin
  Result := modulelist_last_update;
end;

function t_sym_handler.lookup_structure_offset(s: string; out offset: integer): boolean;
var
  i, j: integer;
  structurename: string;
  elementname: string;
begin
  Result := False;

  {$IFNDEF jni}
  i := pos('.', s);
  if i > 0 then
  begin
    structurename := copy(s, 1, i - 1);
    elementname := copy(s, i + 1, length(s));

    if (trim(structurename) <> '') and (trim(elementname) <> '') then
    begin
      structurename := uppercase(structurename);
      elementname := uppercase(elementname);

      for i := 0 to dissected_structs.Count - 1 do
      begin
        if uppercase(t_dissected_struct(dissected_structs[i]).Name) = structurename then
        begin
          for j := 0 to t_dissected_struct(dissected_structs[i]).Count - 1 do
          begin
            if uppercase(t_dissected_struct(dissected_structs[i]).element[j].Name) = elementname then
            begin
              offset := t_dissected_struct(dissected_structs[i]).element[j].Offset;
              Result := True;
              break;
            end;
          end;
          break;
        end;
      end;
    end;
  end;
  {$ENDIF}
end;

function t_sym_handler.get_address_from_pointer(s: string; var error: boolean): ptrUint;
var
  i, pointersize: integer;
  list: TStringList;
  offsets: array of integer;
  baseaddress: ptruint;
  off: string;
  real_address, realaddress2: ptrUint;
  check: boolean;
  Count: PtrUInt;
  processhandle: THandle;
begin
  Result := 0;
  error := True;

  if not targetself then
  begin
    processhandle := processhandlerunit.processhandle;
    pointersize := processhandler.pointersize;
  end
  else
  begin
    processhandle := GetCurrentProcess;
    pointersize :=
    {$ifdef cpu32}
4
      {$else}
      8
    {$endif}
    ;
  end;

  list := TStringList.Create;
  try
    if not parse_as_pointer(s, list) then exit;

    try
      baseaddress := get_address_from_name(list[0]);
    except
      exit;
    end;

    setlength(offsets, list.Count - 1);
    for i := 1 to list.Count - 1 do
    begin
      off := copy(list[i], 2, length(list[i]));
      try
        offsets[i - 1] := str_to_q_word_ex('$' + off);
      except
        exit;
      end;
      if list[i][1] = '-' then
        offsets[i - 1] := -offsets[i - 1];
    end;

    realaddress2 := baseaddress;
    for i := 0 to length(offsets) - 1 do
    begin
      real_address := 0;
      check := readprocessmemory(processhandle, pointer(realaddress2), @real_address,
        pointersize, Count);
      if check and (Count = pointersize) then
        realaddress2 := real_address + offsets[i]
      else
        exit;
    end;

    Result := realaddress2;
    error := False;
  finally
    list.Free;
  end;
end;

function t_sym_handler.parse_range(s: string; var start: QWORD; var stop: QWORD): boolean;
var
  tokens: ttokens;
  i: integer;
  t2start: integer = 0;
  s1, s2: string;
  err: boolean = False;
begin
  Result := False;
  tokenize(s, tokens);

  if length(tokens) = 0 then exit;

  s1 := '';
  for i := 0 to length(tokens) - 2 do
  begin
    s1 := s1 + tokens[i];
    err := False;
    start := symhandler.get_address_from_name(s1, True, err);
    if (not err) and (tokens[i + 1] = '-') then
    begin
      t2start := i + 2;
      break;
    end;
  end;

  if err then exit;

  s2 := '';
  for i := t2start to length(tokens) - 1 do
    s2 := s2 + tokens[i];

  stop := symhandler.get_address_from_name(s2, True, err);

  Result := not err;
end;

function t_sym_handler.parse_as_pointer(s: string; list: TStrings): boolean;
var
  i: integer;
  prolog: boolean;
  currentlevel: integer;
  temps: string;
  is_pointer: boolean;
begin
  Result := False;
  currentlevel := 0;
  prolog := True;
  temps := '';
  is_pointer := False;

  for i := 1 to length(s) do
  begin
    if s[i] = '[' then
    begin
      if prolog then
      begin
        Inc(currentlevel);
        is_pointer := True;
      end
      else
        exit;
    end
    else
    begin
      if prolog then
      begin
        if not (s[i] in [#8, ' ']) then
          prolog := False;
      end;

      if not prolog then
      begin
        if s[i] = ']' then
        begin
          Dec(currentlevel);
          if temps = '' then temps := '+0';
          list.Add(temps);

          temps := '';

          if currentlevel < 0 then exit;
          continue;
        end
        else
          temps := temps + s[i];
      end;
    end;
  end;

  if temps = '' then temps := '+0';
  if (is_pointer) and (temps <> '') then list.Add(temps);
  if currentlevel > 0 then exit;

  Result := is_pointer;
end;

function t_sym_handler.get_common_module_list;
begin
  Result := common_module_list;
end;

procedure t_sym_handler.load_common_module_list;
var
  s: string;
  i, j: integer;
begin
  s := debloat_engine_dir + 'commonmodulelist.txt';
  if FileExists(s) then
  begin
    if common_module_list = nil then
      common_module_list := TStringList.Create;

    common_module_list.Clear;
    try
      common_module_list.LoadFromFile(s
        {$if FPC_FULLVERSION>=030200}
        , True
        {$endif}
        );

      for i := common_module_list.Count - 1 downto 0 do
      begin
        j := pos('#', common_module_list[i]);
        if j > 0 then
          common_module_list[i] := copy(common_module_list[i], 1, j - 1);

        common_module_list[i] := lowercase(trim(common_module_list[i]));

        if common_module_list[i] = '' then common_module_list.Delete(i);
      end;
    except
    end;
  end;
end;

procedure t_sym_handler.remove_module_list_changed_notification(id: integer);
begin
  module_list_changed_notification_list_cs.Enter;
  if id < length(module_list_changed_notification_list) then
    module_list_changed_notification_list[id] := nil;
  module_list_changed_notification_list_cs.Leave;
end;

function t_sym_handler.add_module_list_changed_notification(n: TNotifyEvent): integer;
var
  i: integer;
begin
  module_list_changed_notification_list_cs.Enter;
  try
    for i := 0 to length(module_list_changed_notification_list) - 1 do
      if not assigned(module_list_changed_notification_list[i]) then
      begin
        module_list_changed_notification_list[i] := n;
        exit(i);
      end;

    i := length(module_list_changed_notification_list);
    setlength(module_list_changed_notification_list, i + 1);
    module_list_changed_notification_list[i] := n;
    Result := i;
  finally
    module_list_changed_notification_list_cs.Leave;
  end;

end;

procedure t_sym_handler.remove_finished_loading_symbols_notification(n: TNotifyEvent);
var
  i, j: integer;
begin
  for i := 0 to length(symbols_loaded_notification) - 1 do
    if (TMethod(symbols_loaded_notification[i]).Data = TMethod(n).Data) and
      (TMethod(symbols_loaded_notification[i]).Code = TMethod(n).Code) then
    begin
      for j := i to length(symbols_loaded_notification) - 2 do
        symbols_loaded_notification[j] := symbols_loaded_notification[j + 1];

      setlength(symbols_loaded_notification, length(symbols_loaded_notification) - 1);
      break;
    end;
end;

procedure t_sym_handler.add_symbol_list(sl: t_symbol_list_handler);
var
  i: integer;
begin
  symbollists_mrew.beginwrite;
  try
    for i := 0 to length(symbollists) - 1 do
      if symbollists[i] = sl then exit;

    setlength(symbollists, length(symbollists) + 1);
    symbollists[length(symbollists) - 1] := sl;

    if assigned(userdefined_symbol_callback) then
      userdefined_symbol_callback(su_symbol_list)

  finally
    symbollists_mrew.Endwrite;
  end;
end;

procedure t_sym_handler.remove_symbol_list(sl: t_symbol_list_handler);
var
  i, j: integer;
  found: boolean;
begin
  symbollists_mrew.Beginwrite;
  try
    found := False;
    for i := 0 to length(symbollists) - 1 do
      if symbollists[i] = sl then
      begin
        found := True;
        for j := i to length(symbollists) - 2 do
          symbollists[i] := symbollists[i + 1];

        setlength(symbollists, length(symbollists) - 1);
      end;

    if assigned(userdefined_symbol_callback) and found then
      userdefined_symbol_callback(su_symbol_list);
  finally
    symbollists_mrew.Endwrite;
  end;
end;

procedure t_sym_handler.get_symbol_lists(list: TList);
var
  i: integer;
begin
  for i := 0 to length(symbollists) - 1 do
    list.add(symbollists[i]);
end;

procedure t_sym_handler.add_finished_loading_symbols_notification(n: TNotifyEvent);
begin
  setlength(symbols_loaded_notification, length(symbols_loaded_notification) + 1);
  symbols_loaded_notification[length(symbols_loaded_notification) - 1] := n;
end;

procedure t_sym_handler.notify_finished_loading_symbols;
var
  i: integer;
begin
  for i := 0 to length(symbols_loaded_notification) - 1 do
    if assigned(symbols_loaded_notification[i]) then
      symbols_loaded_notification[i](self);
end;

function t_sym_handler.get_main_symbol_list: t_symbol_list_handler;
begin
  exit(symbollist);
end;

procedure t_sym_handler.stop_symbol_loader_thread;
begin
  symbolloadervalid.Beginread;
  try
    if symbolloaderthread <> nil then
    begin
      symbolloaderthread.Terminate;
      symbolloaderthread.WaitFor;
    end;
  finally
    symbolloadervalid.Endread;
  end;
end;

procedure t_sym_handler.refresh_gui;
begin
  if assigned(userdefined_symbol_callback) then
  begin
    userdefined_symbol_callback(su_userdefined_symbol);
    userdefined_symbol_callback(su_symbol_list);
  end;
end;

destructor t_sym_handler.Destroy;
begin
  if symbolloaderthread <> nil then
  begin
    symbolloaderthread.Terminate;
    symbolloaderthread.WaitFor;
    FreeAndNil(symbolloaderthread);
  end;

  if (symbollist <> nil) then
    symbollist.Free;

  if common_module_list <> nil then
    common_module_list.Free;

  modulelistpos := 0;

  symbolloadervalid.Free;
  modulelist_mrew.Free;
  userdefinedsymbols_cs.Free;
  symbollists_mrew.Free;

  setlength(userdefined_symbols, 0);
  setlength(modulelist, 0);

  {$IFDEF windows}
  if symbol_data_base<>nil then
    freeandnil(symbol_data_base);
{$ENDIF}

end;

constructor t_sym_handler.Create;
begin
  symbolloadervalid := TMultiReadExclusiveWriteSynchronizer.Create;
  modulelist_mrew := TMultiReadExclusiveWriteSynchronizer.Create;
  userdefinedsymbols_cs := TCriticalSection.Create;
  symbollists_mrew := TMultiReadExclusiveWriteSynchronizer.Create;

  {$IFDEF windows}
  dotnet_module_symbol_list_mrew:=TMultiReadExclusiveWriteSynchronizer.create;

  dot_net_data_collector:=t_dot_net_pipe.create;
{$ENDIF}

  setlength(userdefined_symbols, 32);
  setlength(modulelist, 32);

  showmodules := True;
  showsymbols := True;
  exception_on_lua_lookup := False;

  symbollist := t_symbol_list_handler.Create;

  module_list_changed_notification_list_cs := TCriticalSection.Create;

end;

procedure symhandler_initialize;
var
  psa, dbghlp: THandle;
  p: widestring;
begin
  symbolloaderthreadcs := TCriticalSection.Create;

  {$ifdef windows}
  {$ifdef cpu32}
  dbghlp:=LoadLibrary(pchar(debloat_engine_dir+'\win32\dbghelp.dll'));
  {$else}
  dbghlp:=LoadLibrary(pchar(debloat_engine_dir+'\win64\dbghelp.dll'));
  {$endif}

  if dbghlp=0 then
  begin
    {$ifdef cpu32}
    dbghlp:=LoadLibrary(pchar(debloat_engine_dir+'\win32\old\dbghelp.dll'));
    {$else}
    dbghlp:=LoadLibrary(pchar(debloat_engine_dir+'\win64\old\dbghelp.dll'));
    {$endif}
  end;

  if dbghlp=0 then
    dbghlp:=loadlibrary('Dbghelp.dll');

  if dbghlp=0 then
  begin
    if dll_directory_cookie<>nil then
    begin
      remove_dll_directory(dll_directory_cookie);
      dll_directory_cookie:=nil;
    end;

    {$ifdef cpu32}
    p:=debloat_engine_dir+'\win32\old';
    {$else}
    p:=debloat_engine_dir+'\win64\old';
    {$endif}
    dll_directory_cookie:=add_dll_directory(@p[1]);

    {$ifdef cpu32}
    dbghlp:=LoadLibrary(pchar(debloat_engine_dir+'\win32\old\dbghelp.dll'));
    {$else}
    dbghlp:=LoadLibrary(pchar(debloat_engine_dir+'\win64\old\dbghelp.dll'));
    {$endif}

    if dbghlp=0 then
      dbghlp:=loadlibrary('Dbghelp.dll');

    if dbghlp=0 then
      remove_dll_directory(dll_directory_cookie);

    dbghlp:=loadlibrary('Dbghelp.dll');
  end;

  SymFromName:=GetProcAddress(dbghlp,'SymFromName');
  SymFromAddr:=GetProcAddress(dbghlp,'SymFromAddr');
  sym_search:=GetProcAddress(dbghlp,'SymSearch');
  stack_walk_ex:=GetProcAddress(dbghlp,'StackWalkEx');
  SymLoadModuleEx:=GetProcAddress(dbghlp,'SymLoadModuleEx');
  SymEnumerateModules64:=GetProcAddress(dbghlp,'SymEnumerateModules64');
  SymLoadModule64:=GetProcAddress(dbghlp,'SymLoadModule64');
  SymSetContext:=GetProcAddress(dbghlp,'SymSetContext');
  SymEnumSymbols:=GetProcAddress(dbghlp,'SymEnumSymbols');
  SymGetTypeInfo:=GetProcAddress(dbghlp,'SymGetTypeInfo');
  SymEnumTypes:=GetProcAddress(dbghlp,'SymEnumTypes');
  SymGetTypeFromName:=GetProcAddress(dbghlp,'SymGetTypeFromName');

  StackWalk64:=GetProcAddress(dbghlp,'StackWalk64');
  SymSetOptions:=GetProcAddress(dbghlp,'SymSetOptions');
  SymGetOptions:=GetProcAddress(dbghlp,'SymGetOptions');
  SymCleanup:=GetProcAddress(dbghlp,'SymCleanup');
  SymEnumerateModules:=GetProcAddress(dbghlp,'SymEnumerateModules');
  SymEnumerateSymbols:=GetProcAddress(dbghlp,'SymEnumerateSymbols64');
  if not assigned(SymEnumerateSymbols) then
    SymEnumerateSymbols:=GetProcAddress(dbghlp,'SymEnumerateSymbols');
  SymGetModuleInfo:=GetProcAddress(dbghlp,'SymGetModuleInfo64');
  if not assigned(SymGetModuleInfo) then
    SymGetModuleInfo:=GetProcAddress(dbghlp,'SymGetModuleInfo');
  SymInitialize:=GetProcAddress(dbghlp,'SymInitialize');

  UnDecorateSymbolName:=GetProcAddress(dbghlp,'UnDecorateSymbolName');

  psa:=loadlibrary('Psapi.dll');
  EnumProcessModules:=GetProcAddress(psa,'EnumProcessModules');
  enum_process_modules_ex:=GetProcAddress(psa,'EnumProcessModulesEx');

  GetModuleFileNameEx:=GetProcAddress(psa,'GetModuleFileNameExA');
  if not assigned(enum_process_modules_ex) then
    enum_process_modules_ex:=enum_process_modules_ex_not_implemented;

{$endif}
  symhandler := t_sym_handler.Create;
  if selfsymhandler = nil then
  begin
    selfsymhandler := t_sym_handler.Create;
    selfsymhandler.targetself := True;
    selfsymhandler.reinitialize;
  end;

end;

procedure init_database_path;
var
  reg: Tregistry;
  dontusetempdir: boolean = False;
  alt: string = '';

  usedtempdir: string;
begin
  databasepath := '';
  reg := Tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
    begin
      if reg.ValueExists('Don''t use tempdir') then
        dontusetempdir := reg.ReadBool('Don''t use tempdir');

      if reg.ValueExists('Scanfolder') then
        alt := trim(reg.ReadString('Scanfolder'));

      if length(alt) <= 2 then dontusetempdir := False;
    end;
  finally
    reg.Free;
  end;

  if dontusetempdir then
    usedtempdir := alt;

  if (length(trim(tempdiralternative)) > 2) and dontusetempdir then
    usedtempdir := alt
  else
    usedtempdir := trim(GetTempDir);

  if trim(usedtempdir) = '' then
    usedtempdir := get_c_edir;

  if not DirectoryExistsUTF8(usedtempdir) then
  begin
    usedtempdir := WinCPToUTF8(usedtempdir);

    if not DirectoryExistsUTF8(usedtempdir) then
    begin
      usedtempdir := get_c_edir;
      if not DirectoryExistsUTF8(usedtempdir) then
      begin
        usedtempdir := WinCPToUTF8(usedtempdir);
        if not DirectoryExistsUTF8(usedtempdir) then
          exit;
      end;
    end;
  end;

  if usedtempdir = '' then exit;

  if usedtempdir[length(usedtempdir)] <> PathDelim then
    usedtempdir := usedtempdir + PathDelim;

  databasepath := usedtempdir + strDebloatEngine + ' Symbols' + pathdelim + 'structures.sqlite';
end;

initialization
  init_database_path;

finalization
  if selfsymhandler <> nil then
    FreeAndNil(selfsymhandler);

  if symhandler <> nil then
    FreeAndNil(symhandler);

  if symbolloaderthreadcs <> nil then
    FreeAndNil(symbolloaderthreadcs);

end.
