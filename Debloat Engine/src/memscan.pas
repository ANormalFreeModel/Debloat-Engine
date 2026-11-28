
unit memscan;

{$MODE Delphi}

interface

{$ifdef jni}
uses sysutils, unixporthelper, customtypehandler, commonTypeDefs, classes,
     syncobjs, math, groupscancommandparser, NewKernelHandler, strutils,
     savedscanhandler;
{$else}

uses
  {$ifdef darwin}
     macport, macportdefines, LCLType,
{$endif}
  {$ifdef windows}
     windows,
{$endif}
  FileUtil, LCLIntf, SysUtils, Classes, ComCtrls, Dialogs, NewKernelHandler, Math,
  SyncObjs, SyncObjs2 {$ifdef windows},windows7taskbar{$endif}, SaveFirstScan, savedscanhandler, autoassembler,
  symbolhandler, CEFuncProc{$ifdef windows},shellapi{$endif}, CustomTypeHandler, lua, lualib, lauxlib,
  LuaHandler, {$ifdef windows}fileaccess,{$endif} groupscancommandparser, commonTypeDefs, LazUTF8,
  Forms, LazFileUtils, LCLProc, LCLVersion, AvgLvlTree, AVL_Tree;
  {$define customtypeimplemented}
  {$endif}

type
  t_mem_scan_gui_update_routine = procedure(Sender: TObject; total_addresses_to_scan: qword;
    currently_scanned: qword; foundcount: qword) of object;
  t_check_routine = function(newvalue, oldvalue: pointer): boolean of object;
  t_multi_aob_check_routine = function(newvalue: pointer; mabsindex: integer): boolean of object;
  t_store_result_routine = procedure(address: ptruint; oldvalue: pointer) of object;
  t_flush_routine = procedure of object;

  Tscanregionpreference = (scan_dont_care, scan_exclude, scan_include);
  t_addresses = array of PtrUInt;

  t_post_scan_state = (ps_just_finished, ps_optimizing_scan_results, ps_terminating_threads,
    ps_saving_first_scan_results, ps_should_be_finished, ps_saving_first_scan_results2);

type
  p_avg_lvl_tree = ^TAvgLvlTree;

type
  t_mem_scan = class;
  t_scan_controller = class;
  t_scanner = class;

  t_group_data = class
  private
    is64bit: boolean;

    fblocksize: integer;
    f_alignsize: integer;
    out_of_order: boolean;
    outoforder_aligned: boolean;
    groupdata: array of record
      wildcard: boolean;
      offset: integer;
      vartype: t_variable_type;
      customtype: t_custom_type;
      Value: string;
      widevalue: widestring;
      valuei, valuei2: qword;
      minfvalue: double;
      maxfvalue: double;
      floataccuracy: integer;
      range: boolean;
      signed: boolean;

      bytesize: integer;
      pointertypes: t_pointer_types;
      end;

    groupdatalength: integer;

    fscanner: t_scanner;

    function byte_scan(Value: byte; buf: Pbytearray; var startoffset: integer): boolean;
    function byte_scan_range(Value, value2: byte; signed: boolean; buf: Pbytearray;
      var startoffset: integer): boolean;
    function word_scan(Value: word; buf: pointer; var startoffset: integer): boolean;
    function word_scan_range(Value, value2: word; signed: boolean; buf: pointer;
      var startoffset: integer): boolean;
    function d_word_scan(Value: dword; buf: pointer; var startoffset: integer): boolean;
    function d_word_scan_range(Value, value2: dword; signed: boolean; buf: pointer;
      var startoffset: integer): boolean;
    function q_word_scan(Value: qword; buf: pointer; var startoffset: integer): boolean;
    function q_word_scan_range(Value, value2: qword; signed: boolean; buf: pointer;
      var startoffset: integer): boolean;
    function valid32_bit_pointer_scan(Value: qword; buf: pointer; var startoffset: integer;
      pointertypes: t_pointer_types): boolean;
    function valid64_bit_pointer_scan(Value: qword; buf: pointer; var startoffset: integer;
      pointertypes: t_pointer_types): boolean;
    function single_scan(minf, maxf: double; buf: pointer; var startoffset: integer): boolean;
    function DoubleScan(minf, maxf: double; buf: pointer; var startoffset: integer): boolean;
    function custom_scan(ct: t_custom_type; Value: integer; buf: pointer;
      var startoffset: integer): boolean;
    function custom_scan_float(ct: t_custom_type; minf, maxf: single; buf: pointer;
      var startoffset: integer): boolean;

    function StringScan(st: pchar; buf: Pbytearray; var startoffset: integer): boolean;
    function wide_string_scan(st: pwidechar; buf: Pbytearray; var startoffset: integer): boolean;

    function testString(buf: pchar; ts: pchar): boolean;
    function test_wide_string(buf: pwidechar; ts: pwidechar): boolean;
  public
    floatscan_without_exponents: boolean;
    constructor Create(parameters: string; scanner: t_scanner);
    function compareblock(newvalue, oldvalue: pointer): boolean;
    function compareblock_outoforder(newvalue, oldvalue: pointer): boolean;

    property blocksize: integer read fblocksize;
    property alignsize: integer read f_alignsize;
  end;

  Tscanfilewriter = class(tthread)

  private
    scan_controller: t_scan_controller;
    scanner: t_scanner;
    address_file: TFilestream;
    memory_file: TFilestream;

    addressbuffer: pointer;
    memorybuffer: pointer;
    addressSize: dword;
    memorySize: dword;

    datawritten: tevent;
    dataavailable: tevent;
  public
    writeError: boolean;
    errorString: string;
    procedure Execute; override;
    procedure writeresults(addressbuffer, memorybuffer: pointer; addressSize, memorySize: dword);
    procedure flush;
    constructor Create(scanner: t_scanner; scan_controller: t_scan_controller;
      address_file, memory_file: TFileStream);
    destructor Destroy; override;
  end;

  t_scanner = class(tthread)
  private
    check_routine: t_check_routine;
    store_result_routine: t_store_result_routine;
    flush_routine: t_flush_routine;
    scan_writer: Tscanfilewriter;
    savedscanhandler: t_saved_scan_handler;
    scandir: string;

    L: Plua_State;

    previousmemoryfile: TFilestream;

    found: dword;
    maxfound: dword;

    Value, value2: int64;
    svalue, svalue2: single;
    dvalue, dvalue2: double;
    minsvalue, maxsvalue: single;
    mindvalue, maxdvalue: double;
    floataccuracy: integer;

    current_address_buffer: pointer;
    current_found_buffer: pointer;
    secondary_found_buffer: pointer;
    secondary_address_buffer: pointer;

    bitmask: int64;
    andmask: int64;
    binaryresults: array [0..7] of boolean;

    abs_arraylength: integer;
    abs_arraytofind: TBytes;
    nibble_support: boolean;

    mabs: array of record
      arraytofind: TBytes;
      arraylength: integer;
      found_address: ptruint;
      end;
    mabs_arraylength: integer;

    typesmatch: array [vt_byte..vt_double] of boolean;
    customtypesmatch: array of boolean;
    customtypecount: integer;

    all_byte: boolean;
    all_word: boolean;
    all_dword: boolean;
    all_qword: boolean;
    all_float: boolean;
    all_double: boolean;
    all_custom: boolean;

    floatscan_without_exponents: boolean;
    inverse_scan: boolean;

    groupdata: t_group_data;

    currentAddress: PtrUInt;

    is_static_pointer_lookup_tree: TAvgLvlTree;
    is_dynamic_pointer_lookup_tree: TAvgLvlTree;
    is_executable_pointer_lookup_tree: TAvgLvlTree;

    function Unknown(newvalue, oldvalue: pointer): boolean;

    function byte_exact(newvalue, oldvalue: pointer): boolean;
    function byte_between(newvalue, oldvalue: pointer): boolean;
    function signed_byte_between(newvalue, oldvalue: pointer): boolean;
    function byte_between_percentage(newvalue, oldvalue: pointer): boolean;
    function byte_bigger_than(newvalue, oldvalue: pointer): boolean;
    function byte_smaller_than(newvalue, oldvalue: pointer): boolean;
    function byte_increased_value(newvalue, oldvalue: pointer): boolean;
    function byte_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function byte_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function byte_decreased_value(newvalue, oldvalue: pointer): boolean;
    function byte_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function byte_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function byte_changed(newvalue, oldvalue: pointer): boolean;
    function byte_un_changed(newvalue, oldvalue: pointer): boolean;
    function byte_lua_formula(newvalue, oldvalue: pointer): boolean;

    function word_exact(newvalue, oldvalue: pointer): boolean;
    function word_between(newvalue, oldvalue: pointer): boolean;
    function signed_word_between(newvalue, oldvalue: pointer): boolean;
    function word_between_percentage(newvalue, oldvalue: pointer): boolean;
    function word_bigger_than(newvalue, oldvalue: pointer): boolean;
    function word_smaller_than(newvalue, oldvalue: pointer): boolean;
    function word_increased_value(newvalue, oldvalue: pointer): boolean;
    function word_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function word_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function word_decreased_value(newvalue, oldvalue: pointer): boolean;
    function word_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function word_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function word_changed(newvalue, oldvalue: pointer): boolean;
    function word_un_changed(newvalue, oldvalue: pointer): boolean;
    function word_lua_formula(newvalue, oldvalue: pointer): boolean;

    function d_word_exact(newvalue, oldvalue: pointer): boolean;
    function d_word_between(newvalue, oldvalue: pointer): boolean;
    function signed_d_word_between(newvalue, oldvalue: pointer): boolean;
    function d_word_between_percentage(newvalue, oldvalue: pointer): boolean;
    function d_word_bigger_than(newvalue, oldvalue: pointer): boolean;
    function d_word_smaller_than(newvalue, oldvalue: pointer): boolean;
    function d_word_increased_value(newvalue, oldvalue: pointer): boolean;
    function d_word_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function d_word_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function d_word_decreased_value(newvalue, oldvalue: pointer): boolean;
    function d_word_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function d_word_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function d_word_changed(newvalue, oldvalue: pointer): boolean;
    function dword_un_changed(newvalue, oldvalue: pointer): boolean;
    function d_word_lua_formula(newvalue, oldvalue: pointer): boolean;

    function q_word_exact(newvalue, oldvalue: pointer): boolean;
    function q_word_between(newvalue, oldvalue: pointer): boolean;
    function signed_q_word_between(newvalue, oldvalue: pointer): boolean;
    function q_word_between_percentage(newvalue, oldvalue: pointer): boolean;
    function q_word_bigger_than(newvalue, oldvalue: pointer): boolean;
    function q_word_smaller_than(newvalue, oldvalue: pointer): boolean;
    function q_word_increased_value(newvalue, oldvalue: pointer): boolean;
    function q_word_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function q_word_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function q_word_decreased_value(newvalue, oldvalue: pointer): boolean;
    function q_word_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function q_word_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function q_word_changed(newvalue, oldvalue: pointer): boolean;
    function qword_un_changed(newvalue, oldvalue: pointer): boolean;
    function q_word_lua_formula(newvalue, oldvalue: pointer): boolean;

    function single_exact(newvalue, oldvalue: pointer): boolean;
    function single_between(newvalue, oldvalue: pointer): boolean;
    function single_between_percentage(newvalue, oldvalue: pointer): boolean;
    function single_bigger_than(newvalue, oldvalue: pointer): boolean;
    function single_smaller_than(newvalue, oldvalue: pointer): boolean;
    function single_increased_value(newvalue, oldvalue: pointer): boolean;
    function single_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function single_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function single_decreased_value(newvalue, oldvalue: pointer): boolean;
    function single_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function single_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function single_changed(newvalue, oldvalue: pointer): boolean;
    function single_un_changed(newvalue, oldvalue: pointer): boolean;
    function single_lua_formula(newvalue, oldvalue: pointer): boolean;

    function double_exact(newvalue, oldvalue: pointer): boolean;
    function double_between(newvalue, oldvalue: pointer): boolean;
    function double_between_percentage(newvalue, oldvalue: pointer): boolean;
    function double_bigger_than(newvalue, oldvalue: pointer): boolean;
    function double_smaller_than(newvalue, oldvalue: pointer): boolean;
    function double_increased_value(newvalue, oldvalue: pointer): boolean;
    function double_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function double_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function double_decreased_value(newvalue, oldvalue: pointer): boolean;
    function double_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function double_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function double_changed(newvalue, oldvalue: pointer): boolean;
    function double_un_changed(newvalue, oldvalue: pointer): boolean;
    function double_lua_formula(newvalue, oldvalue: pointer): boolean;

    function all_unknown(newvalue, oldvalue: pointer): boolean;
    function all_exact(newvalue, oldvalue: pointer): boolean;
    function all_between(newvalue, oldvalue: pointer): boolean;
    function signed_all_between(newvalue, oldvalue: pointer): boolean;
    function all_between_percentage(newvalue, oldvalue: pointer): boolean;
    function all_bigger_than(newvalue, oldvalue: pointer): boolean;
    function all_smaller_than(newvalue, oldvalue: pointer): boolean;
    function all_increased_value(newvalue, oldvalue: pointer): boolean;
    function all_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function all_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function all_decreased_value(newvalue, oldvalue: pointer): boolean;
    function all_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function all_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function AllChanged(newvalue, oldvalue: pointer): boolean;
    function all_unchanged(newvalue, oldvalue: pointer): boolean;
    function all_lua_formula(newvalue, oldvalue: pointer): boolean;

    function custom_exact(newvalue, oldvalue: pointer): boolean;
    function custom_between(newvalue, oldvalue: pointer): boolean;
    function signed_custom_between(newvalue, oldvalue: pointer): boolean;
    function custom_between_percentage(newvalue, oldvalue: pointer): boolean;
    function custom_bigger_than(newvalue, oldvalue: pointer): boolean;
    function custom_smaller_than(newvalue, oldvalue: pointer): boolean;
    function custom_increased_value(newvalue, oldvalue: pointer): boolean;
    function custom_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function custom_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function custom_decreased_value(newvalue, oldvalue: pointer): boolean;
    function custom_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function custom_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function custom_changed(newvalue, oldvalue: pointer): boolean;
    function custom_un_changed(newvalue, oldvalue: pointer): boolean;
    function custom_lua_formula(newvalue, oldvalue: pointer): boolean;

    function custom_float_exact(newvalue, oldvalue: pointer): boolean;
    function custom_float_between(newvalue, oldvalue: pointer): boolean;
    function custom_float_between_percentage(newvalue, oldvalue: pointer): boolean;
    function custom_float_bigger_than(newvalue, oldvalue: pointer): boolean;
    function custom_float_smaller_than(newvalue, oldvalue: pointer): boolean;
    function custom_float_increased_value(newvalue, oldvalue: pointer): boolean;
    function custom_float_increased_value_by(newvalue, oldvalue: pointer): boolean;
    function custom_float_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function custom_float_decreased_value(newvalue, oldvalue: pointer): boolean;
    function custom_float_decreased_value_by(newvalue, oldvalue: pointer): boolean;
    function custom_float_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
    function custom_float_changed(newvalue, oldvalue: pointer): boolean;
    function custom_float_un_changed(newvalue, oldvalue: pointer): boolean;
    function custom_float_lua_formula(newvalue, oldvalue: pointer): boolean;

    function array_of_bytes_exact_nibble_wildcard_support(newvalue: pointer;
      mabsindex: integer): boolean;
    function array_of_bytes_exact(newvalue: pointer; mabsindex: integer): boolean;

    function array_of_byte_exact_nibble_wildcard_support(newvalue, oldvalue: pointer): boolean;
    function array_of_byte_exact(newvalue, oldvalue: pointer): boolean;
    function binary_exact(newvalue, oldvalue: pointer): boolean;
    function case_sensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;
    function case_insensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;
    function case_sensitive_unicode_string_exact(newvalue, oldvalue: pointer): boolean;
    function case_insensitive_unicode_string_exact(newvalue, oldvalue: pointer): boolean;

    function custom_case_sensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;
    function custom_case_insensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;

    procedure generic_save_result(address: ptruint; oldvalue: pointer);
    procedure all_save_result(address: ptruint; oldvalue: pointer);
    procedure binary_save_result(address: ptruint; oldvalue: pointer);
    procedure group_save_result(address: ptruint; oldvalue: pointer);
    procedure array_of_byte_save_result(address: ptruint; oldvalue: pointer);
    procedure byte_save_result(address: ptruint; oldvalue: pointer);
    procedure word_save_result(address: ptruint; oldvalue: pointer);
    procedure d_word_save_result(address: ptruint; oldvalue: pointer);
    procedure q_word_save_result(address: ptruint; oldvalue: pointer);
    procedure single_save_result(address: ptruint; oldvalue: pointer);
    procedure double_save_result(address: ptruint; oldvalue: pointer);

    procedure generic_flush;
    procedure string_flush;
    procedure binary_flush;
    procedure group_flush;
    procedure all_flush;

    procedure configurescanroutine;
    procedure first_scanmem(base: ptruint; buffer: pointer; size: integer);
    procedure first_next_scanmem(base: ptruint; buffer, oldbuffer: pointer; size: integer);

    procedure nextnextscanmem_all(addresslist: pointer; oldmemory: pointer; chunksize: integer);
    procedure nextnextscanmembinary(addresslist: pointer; chunksize: integer);
    procedure nextnextscanmem(addresslist: pointer; oldmemory: pointer; chunksize: integer);

    procedure first_scan;
    procedure first_next_scan;
    procedure next_next_scan;
  public
    OwningScanController: t_scan_controller;
    address_file: TFilestream;
    memory_file: TFileStream;

    Addressfilename: string;
    MemoryFilename: string;

    roundingtype: t_rounding_type;
    hexadecimal: boolean;
    binary_string_as_decimal: boolean;

    PreviousOffsetCount: integer;

    lua_formula: boolean;
    new_lua_state: boolean;
    unicode: boolean;
    caseSensitive: boolean;
    percentage: boolean;
    fastscanalignsize: integer;
    fastscanmethod: t_fast_scan_method;
    fastscandigitcount: integer;
    variablesize: integer;
    scanvalue1, scanvalue2: string;
    widescanvalue1: widestring;

    compare_to_saved_scan: boolean;
    saved_scan_name: string;

    scan_option: t_scan_option;
    variableType: t_variable_type;
    customType: t_custom_type;
    scanType: t_scan_type;
    useNextNextscan: boolean;

    isdone: boolean;
    haserror: boolean;
    errorstring: string;

    _startregion: integer;
    _stopregion: integer;
    maxregionsize: qword;

    memRegions: t_memory_regions;
    mem_region_pos: integer;

    startaddress: PtrUint;
    stop_address: PtrUint;

    startentry: qword;
    stopentry: qword;

    scanned: qword;
    totalfound: dword;

    OnlyOne: boolean;
    address_found: PtrUInt;
    scannernr: integer;

    lastpart: integer;

    procedure Execute; override;
    constructor Create(suspended: boolean; scandir: string);
    destructor Destroy; override;
  end;

  tvqe_valid_cache_entry = class
  private
    address: ptruint;
    size: size_t;
    valid: boolean;
    function containsaddress(a: ptruint): boolean;
  end;

  t_scan_controller = class(tthread)
  private
    threadcount: integer;
    address_file: TFileStream;
    memory_file: TFileStream;
    savescannerresults: boolean;
    isdone_event: TEvent;
    is_really_done_event: TEvent;

    is_static_pointer_lookup_tree: TAvgLvlTree;
    is_dynamic_pointer_lookup_tree: TAvgLvlTree;
    is_executable_pointer_lookup_tree: TAvgLvlTree;

    vqevalidcache: TAvgLvlTree;
    vqecache_lastregion: tvqe_valid_cache_entry;

    function is_validregion(address: ptruint): boolean;
    procedure fill_pointer_lookup_trees(pointertypes: t_pointer_types);
    function is_pointer(address: ptruint; pointertypes: t_pointer_types): boolean;
    procedure cleanup_is_pointer_lookup_tree(var lookup_tree: TAvgLvlTree);
    procedure cleanup_is_pointer_lookup_trees;

    procedure updategui;
    procedure errorpopup;
    procedure first_scan;
    procedure next_scan;
    procedure first_next_scan;
    procedure next_next_scan;
    procedure fill_variable_and_fast_scan_align_size;
  public
    owning_mem_scan: t_mem_scan;

    resultsave_cs: tcriticalsection;
    scanners_cs: TCriticalSection;
    scanners: array of t_scanner;

    total_addresses: qword;

    scan_writable: Tscanregionpreference;
    scan_executable: Tscanregionpreference;
    scan_copy_on_write: Tscanregionpreference;
    {$ifdef darwin}
    scan_dirty: Tscanregionpreference;
{$endif}

    roundingtype: t_rounding_type;
    hexadecimal: boolean;
    binary_string_as_decimal: boolean;

    fast_scan: boolean;
    fastscanalignment: integer;
    fastscanmethod: t_fast_scan_method;
    fastscandigitcount: integer;
    unicode: boolean;
    casesensitive: boolean;
    percentage: boolean;
    fastscanalignsize: integer;
    variablesize: integer;
    scanvalue1, scanvalue2: string;

    startaddress: ptruint;
    stop_address: ptruint;

    compare_to_saved_scan: boolean;
    saved_scan_name: string;

    scan_option: t_scan_option;
    variableType: t_variable_type;
    customType: t_custom_type;
    scanType: t_scan_type;

    mem_region: t_memory_regions;
    mem_region_pos: integer;

    isdone: boolean;
    haserror: boolean;
    errorstring: string;

    OnlyOne: boolean;
    found_something: boolean;
    address_found: ptruint;
    addresses_found: t_addresses;

    floatscan_without_exponents: boolean;
    inverse_scan: boolean;
    lua_formula: boolean;
    new_lua_state: boolean;
    isUnique: boolean;

    working_set_only: boolean;

    procedure Execute; override;
    constructor Create(suspended: boolean);
    destructor Destroy; override;
  end;

  t_mem_scan = class
  private
    {$ifndef lowmemoryusage}
    previous_memory_buffer: pointer;
    {$endif}

    scan_controller: t_scan_controller;
    {$IFNDEF lowmemoryusage}
    save_first_scan_thread: t_save_first_scan_thread;
    {$ENDIF}
    mem_region: t_memory_regions;
    mem_region_pos: integer;

    progressbar: TCustomProgressBar;

    found: uint64;

    fastscanalignment: integer;
    fastscandigitcount: integer;

    string_unicode: boolean;
    stringLength: integer;

    binary_length: integer;

    arrayLength: integer;

    f_last_scan_type: t_scan_type;
    f_last_scan_value: string;
    fscanresultfolder: string;

    fCodePage: boolean;
    f_lua_formula: boolean;
    f_new_lua_state: boolean;

    fnextscan_count: integer;

    savedresults: TStringList;
    fonly_one: boolean;
    f_is_unique: boolean;

    fworkingsetonly: boolean;

    ffloatscan_without_exponents: boolean;
    f_inverse_scan: boolean;
    f_gui_scanner: boolean;
    fbusyform_is_modal: boolean;

    f_scan_option: t_scan_option;
    fVariableType: t_variable_type;
    froundingtype: t_rounding_type;
    fscanvalue1: string;
    fscanvalue2: string;
    fstartaddress: ptruint;
    fstopaddress: ptruint;
    fhexadecimal: boolean;
    fbinary_string_as_decimal: boolean;
    funicode: boolean;
    fcasesensitive: boolean;
    ffastscanmethod: t_fast_scan_method;
    ffastscanparameter: string;
    f_custom_type: t_custom_type;

    fpercentage: boolean;
    fcompare_to_saved_scan: boolean;
    fsavedscanname: string;

    fscan_writable: Tscanregionpreference;
    fscan_executable: Tscanregionpreference;
    fscan_copy_on_write: Tscanregionpreference;

    inuse_file: TFilestream;

    procedure delete_scanfolder;
    procedure create_scanfolder;
    function delete_folder(dir: string): boolean;
    procedure setVariableType(t: t_variable_type);
    function get_saved_scan_count: integer;
  protected
    f_on_scan_start: TNotifyEvent;
    f_on_scan_done: TNotifyEvent;
    f_on_initial_scan_done: TNotifyEvent;
    f_on_gui_update: t_mem_scan_gui_update_routine;
    procedure scan_done; virtual;
    procedure initial_scan_done; virtual;
  public
    post_scan_state: t_post_scan_state;

    {$ifdef darwin}
    scan_dirty: Tscanregionpreference;
{$endif}

    attached_foundlist: TObject;

    function get_last_scan_was_region_scan: boolean;

    procedure parse_protectionflags(protectionflags: string);
    function GetProgress(var total_addresses_to_scan: qword; var currently_scanned: qword;
      var results_found: qword): integer;
    function hasError: boolean;
    function get_error_string: string;
    function get_found_count: uint64;
    function Getbinarysize: int64;
    function get_only_one_result(var address: ptruint): boolean;
    function get_only_one_results(var addresses: t_addresses): boolean;
    function get_scan_folder: string;
    procedure terminate_scan(force_termination: boolean);
    procedure newscan;
    procedure first_scan(_scan_option: t_scan_option; _variable_type: t_variable_type;
      _roundingtype: t_rounding_type; _scanvalue1, _scanvalue2: string;
      _startaddress, _stopaddress: ptruint;
      _hexadecimal, _binary_string_as_decimal, _unicode, _casesensitive: boolean;
      _fastscanmethod: t_fast_scan_method = fsm_not_aligned; _fastscanparameter: string = '';
      _customtype: t_custom_type = nil); overload;
    procedure next_scan(_scan_option: t_scan_option; _roundingtype: t_rounding_type;
      _scanvalue1, _scanvalue2: string;
      _hexadecimal, _binary_string_as_decimal, _unicode, _casesensitive, _percentage,
      _compare_to_saved_scan: boolean; _savedscanname: string); overload;
    procedure first_scan; overload;
    procedure next_scan; overload;
    function wait_till_done(timeout: dword = INFINITE): boolean;
    function waittillreallydone(timeout: dword = INFINITE): boolean;

    function canUndo: boolean;
    procedure undo_last_scan;

    constructor Create(progressbar: TCustomProgressbar);
    destructor Destroy; override;

    procedure saveresults(resultname: string);
    function getsavedresults(r: TStrings): integer;
    function delete_saved_result(resultname: string): boolean;

    function can_write_results: boolean;

    property nextscan_count: integer read fnextscan_count;
  published
    property gui_scanner: boolean read f_gui_scanner write f_gui_scanner;
    property inverse_scan: boolean read f_inverse_scan write f_inverse_scan;
    property floatscan_without_exponents: boolean
      read ffloatscan_without_exponents write ffloatscan_without_exponents;
    property OnlyOne: boolean read fonly_one write fonly_one;
    property VarType: t_variable_type read fVariableType write setVariableType;
    property codePage: boolean read fCodePage write fCodePage;
    property lua_formula: boolean read f_lua_formula write f_lua_formula;
    property new_lua_state: boolean read f_new_lua_state write f_new_lua_state;
    property isUnique: boolean read f_is_unique write f_is_unique;
    property last_scan_was_region_scan: boolean read get_last_scan_was_region_scan;
    property isUnicode: boolean read string_unicode;
    property is_hexadecimal: boolean read fHexadecimal;
    property last_scan_value: string read f_last_scan_value;
    property last_scan_type: t_scan_type read f_last_scan_type;
    property scanresult_folder: string read fScanResultFolder;
    property busyform_is_modal: boolean read fbusyform_is_modal write fbusyform_is_modal;
    property on_scan_done: TNotifyEvent read f_on_scan_done write f_on_scan_done;
    property on_scan_start: TNotifyEvent read f_on_scan_start write f_on_scan_start;
    property on_initial_scan_done: TNotifyEvent read f_on_initial_scan_done
      write f_on_initial_scan_done;
    property on_gui_update: t_mem_scan_gui_update_routine
      read f_on_gui_update write f_on_gui_update;

    property scan_option: t_scan_option read f_scan_option write f_scan_option;
    property VariableType: t_variable_type read fVariableType write setVariableType;
    property Roundingtype: t_rounding_type read froundingtype write froundingtype;
    property Scanvalue: string read fscanvalue1 write fscanvalue1;
    property Scanvalue1: string read fscanvalue1 write fscanvalue1;
    property Scanvalue2: string read fscanvalue2 write fscanvalue2;
    property Startaddress: ptruint read fstartaddress write fstartaddress;
    property stop_address: ptruint read fstopaddress write fstopaddress;
    property Hexadecimal: boolean read fhexadecimal write fhexadecimal;
    property binary_string_as_decimal: boolean read fbinary_string_as_decimal
      write fbinary_string_as_decimal;
    property Unicode: boolean read funicode write funicode;
    property UTF16: boolean read funicode write funicode;
    property Casesensitive: boolean read fcasesensitive write fcasesensitive;
    property Fastscanmethod: t_fast_scan_method read ffastscanmethod write ffastscanmethod;
    property Fastscanparameter: string read ffastscanparameter write ffastscanparameter;
    property Customtype: t_custom_type read f_custom_type write f_custom_type;
    property working_set_only: boolean read fworkingsetonly write fworkingsetonly;
    property present_only: boolean read fworkingsetonly write fworkingsetonly;

    property Percentage: boolean read fPercentage write fPercentage;
    property compare_to_saved_scan: boolean read fcompare_to_saved_scan
      write fcompare_to_saved_scan;
    property saved_scan_name: string read fsavedscanname write fsavedscanname;
    property saved_scan_count: integer read get_saved_scan_count;

    property scan_writable: Tscanregionpreference read fscan_writable write fscan_writable;
    property scan_executable: Tscanregionpreference read fscan_executable write fscan_executable;
    property scan_copy_on_write: Tscanregionpreference
      read fscan_copy_on_write write fscan_copy_on_write;

  end;

implementation

{$ifdef android}
uses ProcessHandlerUnit, parsers, Globals;
{$else}

uses formsettingsunit, StrUtils, foundlisthelper, ProcessHandlerUnit, parsers,
  Globals, frmBusyUnit, Controls, mainunit2, processlist;
{$endif}

resourcestring
  rs_is_not_a_valid_character_inside_a_binary_string =
    '%s is not a valid character inside a binary string';
  rs_invalid_binary_notation = 'Invalid binary notation';
  rs_thread_synchronizer = 'Thread synchronizer';
  rsUnknown = 'Unknown';
  rs_please_fill_something_in = 'Please fill something in';
  rs_is_not_a_valid_value = '%s is not a valid value';
  rs_is_an_invalid_value = '%s is an invalid value';
  rs_is_not_a_valid_notation = '%s is an invalid notation';
  rs_error_allocating_bytes_for_the_old_results =
    'Error allocating %s bytes for the old results. buffersize=%s variablesize=%s';
  rs_disk_write_error = 'Disk write error:%s';
  rs_no_readable_memory_found = 'No readable memory found';
  rs_failure_allocating_memory_for_copy_tried_allocating_kb =
    'Failure allocating memory for copy. Tried allocating %s KB';
  rs_error_when_while_loading_result = 'Error while loading result';
  rs_not_enough_diskspace_for_the_address_file = 'Not enough diskspace for the address file';
  rs_not_enough_diskspace_for_the_memory_file = 'Not enough diskspace for the memory file';
  rs_disk_write_error2 = 'Disk Write Error:%s';
  rs_failed_spawning_the_save_first_scan_thread = 'Failed spawning the Save First Scan thread';
  rs_for_some_reason_the_scan_controller_does_not_exist =
    'For some reason the scanController does not exist';
  rs_a_result_set_with_this_name_already_exists = 'A result set with this name(%s) already exists';
  rs_tmp_and_undo_are_names_that_may_not_be_used_try_another_name =
    'TMP and UNDO are names that may not be used. Try another name';
  rs_the_temporary_scan_directory_does_not_exist_check_your_scan =
    'The temporary scan directory %s does not exist. Check your scan settings';
  rs_failure_creating_the_scan_directory = 'Failure creating the scan directory';
  rs_ms_nothing_to_scan_for = 'Nothing to scan for';
  rs_m_stupid_alignsize = 'Stupid alignsize';
  rs_ms_custom_type_is_nil = 'Custom type is nil';
  rs_ms_the_scan_was_forced_to_terminate_subsequent_scans_may_not_function_properly_etc =
    'The scan was forced to terminate. Subsequent scans may not function properly. It''s recommended to restart '
    +
    strDebloatEngine;
  rs_thread = 'thread ';
  rs_ms_pointer_type_not_recognised = 'Pointer type not recognised: ';

function get_bytecount_array_of_byte_string(st: string): integer;
var
  bytes: tbytes;
begin
  convert_string_to_bytes(st, True, bytes);
  Result := length(bytes);
end;

function get_bytecount_binary_string(st: string; scanvalueisdecimal: boolean): integer;
var
  i: integer;
begin
  if scanvalueisdecimal then
    st := parsers.inttobin(StrToInt(st));

  Result := 0;
  for i := 1 to length(st) do
  begin
    case st[i] of
      '0', '1', '?', '*': Inc(Result);
      ' ', #8: ;
      else
        raise Exception.Create(Format(rs_is_not_a_valid_character_inside_a_binary_string, [st[i]]));
    end;
  end;

  if Result = 0 then raise Exception.Create(rs_invalid_binary_notation);
  if (Result > 1) then
  begin
    if (Result mod 8 = 0) then
      Result := 1 + Result div 8
    else
      Result := 2 + (Result div 8);
  end;

end;

constructor t_group_data.Create(parameters: string; scanner: t_scanner);
  {$ifndef jni}
var
  start, i: integer;
  p, s: string;

  gcp: t_groupscan_command_parser;

  float_settings: TFormatSettings;

  fvalue: double;
  tempq: qword;
  {$endif}
begin
  {$ifndef jni}
  is64bit := processhandler.is64Bit;
  float_settings := DefaultFormatSettings;
  fscanner := scanner;

  gcp := t_groupscan_command_parser.Create;
  try
    gcp.parse(parameters);
    fblocksize := gcp.blocksize;
    f_alignsize := gcp.blockalignment;

    if fblocksize <= 0 then
      raise Exception.Create(rs_ms_nothing_to_scan_for);

    if f_alignsize <= 0 then
      raise Exception.Create(rs_m_stupid_alignsize);

    out_of_order := gcp.out_of_order;
    outoforder_aligned := gcp.type_aligned;

    groupdatalength := length(gcp.elements);
    setlength(groupdata, groupdatalength);
    for i := 0 to Length(gcp.elements) - 1 do
    begin
      groupdata[i].wildcard := gcp.elements[i].wildcard;
      groupdata[i].offset := gcp.elements[i].offset;
      groupdata[i].vartype := gcp.elements[i].vartype;
      groupdata[i].customtype := gcp.elements[i].customtype;
      groupdata[i].valuei := gcp.elements[i].valueint;

      groupdata[i].range := gcp.elements[i].range;
      if groupdata[i].range then
      begin
        groupdata[i].valuei2 := gcp.elements[i].valueint2;
        groupdata[i].minfvalue := gcp.elements[i].valuefloat;
        groupdata[i].maxfvalue := gcp.elements[i].valuefloat2;
        groupdata[i].signed := gcp.elements[i].signed;

      end
      else
      begin
        fvalue := gcp.elements[i].valuefloat;
        groupdata[i].floataccuracy :=
          pos(gcp.float_settings.DecimalSeparator, gcp.elements[i].uservalue);
        if groupdata[i].floataccuracy > 0 then
          groupdata[i].floataccuracy := length(gcp.elements[i].uservalue) - groupdata[i].floataccuracy;

        groupdata[i].minfvalue := fvalue - (1 / (power(10, groupdata[i].floataccuracy)));
        groupdata[i].maxfvalue := fvalue + (1 / (power(10, groupdata[i].floataccuracy)));
      end;

      groupdata[i].Value := uppercase(gcp.elements[i].uservalue);
      groupdata[i].widevalue := UnicodeUpperCase(gcp.elements[i].uservalue);

      groupdata[i].bytesize := gcp.elements[i].bytesize;

      groupdata[i].pointertypes := gcp.elements[i].pointertypes;
    end;

  finally
    gcp.Free;
  end;

  {$endif}

end;

function t_group_data.testString(buf: pchar; ts: pchar): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to length(ts) - 1 do
  begin
    if PChar(buf)[i] in ['a'..'z'] then
      Dec(pbytearray(buf)[i], $20);

    if ts[i] <> (PChar(buf)[i]) then exit;
  end;

  Result := True;
end;

function t_group_data.test_wide_string(buf: pwidechar; ts: pwidechar): boolean;
var
  i: integer;
begin
  Result := False;
  i := 0;

  for i := 0 to length(ts) - 1 do
  begin
    if PChar(buf)[i * sizeof(wchar)] in ['a'..'z'] then
      Dec(pbytearray(buf)[i * sizeof(wchar)], $20);

    if ts[i] <> (pwidechar(buf)[i]) then exit;
  end;

  Result := True;
end;

function t_group_data.compareblock(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
  f: single;
  s: string;
begin
  Result := True;
  for i := 0 to groupdatalength - 1 do
  begin
    if not Result then exit;

    case groupdata[i].vartype of
      vt_byte:
      begin
        Result := groupdata[i].wildcard or (not groupdata[i].range and
          (pbyte(newvalue)^ = byte(groupdata[i].valuei))) or
          (groupdata[i].range and (groupdata[i].signed and
          (PSmallInt(newvalue)^ >= smallint(groupdata[i].valuei)) and
          (PSmallInt(newvalue)^ <= smallint(groupdata[i].valuei2))) or
          (not groupdata[i].signed and (pbyte(newvalue)^ >= byte(groupdata[i].valuei)) and
          (pbyte(newvalue)^ <= byte(groupdata[i].valuei2))));

        Inc(newvalue, 1);
      end;

      vt_word:
      begin
        Result := groupdata[i].wildcard or (not groupdata[i].range and
          (pword(newvalue)^ = word(groupdata[i].valuei))) or
          (groupdata[i].range and (groupdata[i].signed and
          (PShortint(newvalue)^ >= shortint(groupdata[i].valuei)) and
          (PShortint(newvalue)^ <= shortint(groupdata[i].valuei2))) or
          (not groupdata[i].signed and (PWord(newvalue)^ >= word(groupdata[i].valuei)) and
          (PWord(newvalue)^ <= word(groupdata[i].valuei2))));
        Inc(newvalue, 2);
      end;

      vt_dword:
      begin
        Result := groupdata[i].wildcard or (not groupdata[i].range and
          (pdword(newvalue)^ = dword(groupdata[i].valuei))) or
          (groupdata[i].range and (groupdata[i].signed and
          (Pinteger(newvalue)^ >= integer(groupdata[i].valuei)) and
          (Pinteger(newvalue)^ <= integer(groupdata[i].valuei2))) or
          (not groupdata[i].signed and (PDWord(newvalue)^ >= DWord(groupdata[i].valuei)) and
          (PDWord(newvalue)^ <= DWord(groupdata[i].valuei2))));
        Inc(newvalue, 4);
      end;

      vtQWord:
      begin
        Result := groupdata[i].wildcard or (not groupdata[i].range and
          (pqword(newvalue)^ = qword(groupdata[i].valuei))) or
          (groupdata[i].range and (groupdata[i].signed and
          (Pint64(newvalue)^ >= int64(groupdata[i].valuei)) and
          (Pint64(newvalue)^ <= int64(groupdata[i].valuei2))) or (not
          groupdata[i].signed and (PQWord(newvalue)^ >= QWord(groupdata[i].valuei)) and
          (PQWord(newvalue)^ <= QWord(groupdata[i].valuei2))));
        Inc(newvalue, 8);
      end;

      vt_single:
      begin
        Result := groupdata[i].wildcard or ((psingle(newvalue)^ >= groupdata[i].minfvalue) and
          (psingle(newvalue)^ <= groupdata[i].maxfvalue));

        if Result and (floatscan_without_exponents and (pdword(newvalue)^ > 0) and
          (abs(127 - (pdword(newvalue)^ shr 23) and $ff) > 10)) then
          Result := False;

        Inc(newvalue, 4);
      end;

      vt_double:
      begin
        Result := groupdata[i].wildcard or ((pdouble(newvalue)^ >= groupdata[i].minfvalue) and
          (pdouble(newvalue)^ <= groupdata[i].maxfvalue));

        if Result and (floatscan_without_exponents and (pqword(newvalue)^ > 0) and
          (abs(integer(1023 - (pqword(newvalue)^ shr 52) and $7ff)) > 10)) then
          Result := False;

        Inc(newvalue, 8);
      end;

      vtString:
      begin
        Result := groupdata[i].wildcard or testString(newvalue, @groupdata[i].Value[1]);
        Inc(newvalue, groupdata[i].bytesize);
      end;

      vtUnicodeString:
      begin
        Result := groupdata[i].wildcard or test_wide_string(newvalue, @groupdata[i].widevalue[1]);
        Inc(newvalue, groupdata[i].bytesize);
      end;

      vtPointer:
      begin
        if is64bit then
          Result := fscanner.OwningScanController.is_pointer(pqword(newvalue)^,
            groupdata[i].pointertypes)
        else
          Result := fscanner.OwningScanController.is_pointer(pdword(newvalue)^,
            groupdata[i].pointertypes);

        Inc(newvalue, groupdata[i].bytesize);
      end;
      {$ifdef customtypeimplemented}

      vt_custom:
      begin
        if groupdata[i].customType.script_uses_string then
        begin
          s := groupdata[i].customtype.convert_data_to_string(newvalue, fscanner.currentAddress);
          Result := groupdata[i].wildcard or testString(PChar(s), @groupdata[i].Value[1]);
        end
        else
        if groupdata[i].customType.script_uses_float then
        begin
          f := groupdata[i].customType.convert_data_to_float(newvalue, fscanner.currentAddress);
          Result := groupdata[i].wildcard or ((f > groupdata[i].minfvalue) and
            (f < groupdata[i].maxfvalue));
        end
        else
          Result := groupdata[i].wildcard or
            (groupdata[i].customType.convert_data_to_integer(newvalue, fscanner.currentAddress) =
            groupdata[i].valuei);

        Inc(newvalue, groupdata[i].customType.bytesize);
      end;
      {$endif}
    end;
  end;

end;

function t_group_data.byte_scan(Value: byte; buf: Pbytearray; var startoffset: integer): boolean;
var
  i: integer;
begin
  Result := False;
  for i := startoffset to blocksize - 1 do
    if buf[i] = Value then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;
end;

function t_group_data.byte_scan_range(Value, value2: byte; signed: boolean;
  buf: Pbytearray; var startoffset: integer): boolean;
var
  i: integer;
begin
  Result := False;

  for i := startoffset to blocksize - 1 do
    if ((not signed) and (buf[i] >= Value) and (buf[i] <= value2)) or
      ((signed) and (smallint(buf[i]) >= smallint(Value)) and
      (smallint(buf[i]) <= smallint(value2))) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;
end;

function t_group_data.word_scan(Value: word; buf: pointer; var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;

  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 2
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 1 do
  begin
    if pword(current)^ = Value then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.word_scan_range(Value, value2: word; signed: boolean;
  buf: pointer; var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;

  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 2
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 1 do
  begin
    if ((not signed) and (pword(current)^ >= Value) and (pword(current)^ <= value2)) or
      ((signed) and (PShortint(current)^ >= shortint(Value)) and
      (PShortint(current)^ <= shortint(value2))) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.d_word_scan(Value: dword; buf: pointer; var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 3 do
  begin
    if pdword(current)^ = Value then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.d_word_scan_range(Value, value2: dword; signed: boolean;
  buf: pointer; var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 3 do
  begin
    if ((not signed) and (pdword(current)^ >= Value) and (pdword(current)^ <= value2)) or
      ((signed) and (Pinteger(current)^ >= integer(Value)) and
      (PInteger(current)^ <= integer(value2))) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.q_word_scan(Value: qword; buf: pointer; var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 7 do
  begin
    if pqword(current)^ = Value then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.q_word_scan_range(Value, value2: qword; signed: boolean;
  buf: pointer; var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 7 do
  begin
    if ((not signed) and (pqword(current)^ >= Value) and (pqword(current)^ <= value2)) or
      ((signed) and (Pint64(current)^ >= int64(Value)) and (Pint64(current)^ <= int64(value2))) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.valid32_bit_pointer_scan(Value: qword; buf: pointer;
  var startoffset: integer; pointertypes: t_pointer_types): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 3 do
  begin
    if fScanner.OwningScanController.is_pointer(pdword(current)^, pointertypes) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.valid64_bit_pointer_scan(Value: qword; buf: pointer;
  var startoffset: integer; pointertypes: t_pointer_types): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 7 do
  begin
    if fScanner.OwningScanController.is_pointer(pqword(current)^, pointertypes) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.single_scan(minf, maxf: double; buf: pointer;
  var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 3 do
  begin
    if ((psingle(current)^ > minf) and (psingle(current)^ < maxf)) then
    begin
      if not (floatscan_without_exponents and (pdword(current)^ > 0) and
        (abs(127 - (pdword(current)^ shr 23) and $ff) > 10)) then
      begin
        startoffset := i + 1;
        Result := True;
        exit;
      end;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.DoubleScan(minf, maxf: double; buf: pointer;
  var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < blocksize - 7 do
  begin
    if (pdouble(current)^ > minf) and (pdouble(current)^ < maxf) then
    begin
      if not (floatscan_without_exponents and (pqword(current)^ > 0) and
        (abs(integer(1023 - (pqword(current)^ shr 52) and $7ff)) > 10)) then
      begin
        startoffset := i + 1;
        Result := True;
        exit;
      end;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
end;

function t_group_data.custom_scan(ct: t_custom_type; Value: integer; buf: pointer;
  var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
begin

  {$IFNDEF jni}
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < (blocksize - (ct.bytesize - 1)) do
  begin
    if ct.convert_data_to_integer(current, fscanner.currentAddress) = Value then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
  {$ENDIF}

end;

function t_group_data.custom_scan_float(ct: t_custom_type; minf, maxf: single;
  buf: pointer; var startoffset: integer): boolean;
var
  current: pointer;
  i: integer;
  align: integer;
  f: single;
begin
  {$ifdef customtypeimplemented}
  Result := False;
  if outoforder_aligned then
    align := 4
  else
    align := 1;

  current := buf;
  Inc(current, startoffset);
  i := startoffset;

  while i < (blocksize - (ct.bytesize - 1)) do
  begin
    f := ct.convert_data_to_float(current, fscanner.currentAddress);
    if (f > minf) and (f < maxf) then
    begin
      if not (floatscan_without_exponents and (pdword(@f)^ > 0) and
        (abs(127 - (pdword(@f)^ shr 23) and $ff) > 10)) then
      begin
        startoffset := i + 1;
        Result := True;
        exit;
      end;
    end;

    Inc(current, align);
    Inc(i, align);
  end;
  {$ENDIF}

end;

function t_group_data.StringScan(st: pchar; buf: Pbytearray; var startoffset: integer): boolean;
var
  i: integer;
begin
  Result := False;
  for i := startoffset to blocksize - 1 do
    if testString(PChar(@buf[i]), st) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;
end;

function t_group_data.wide_string_scan(st: pwidechar; buf: Pbytearray;
  var startoffset: integer): boolean;
var
  i: integer;
begin
  Result := False;
  for i := startoffset to blocksize - 1 do
    if test_wide_string(pwidechar(@buf[i]), st) then
    begin
      startoffset := i + 1;
      Result := True;
      exit;
    end;
end;

function t_group_data.compareblock_outoforder(newvalue, oldvalue: pointer): boolean;
var
  i, j: integer;
  currentoffset: integer;
  isin: boolean;
  currentoffset_equal_to_zero_exist: boolean;

  function is_in_list: boolean;
  var
    c: integer;
  begin
    Result := False;
    for c := 0 to i - 1 do
      if groupdata[c].offset = (currentoffset - 1) then
      begin
        Result := True;

        exit;
      end;
  end;

begin
  Result := True;
  currentoffset_equal_to_zero_exist := False;

  for i := 0 to groupdatalength - 1 do
  begin
    if not Result then exit;

    if groupdata[i].wildcard then continue;

    isin := True;

    currentoffset := 0;

    case groupdata[i].vartype of
      vt_byte:
      begin
        while Result and isin do
        begin
          if not groupdata[i].range then
            Result := byte_scan(groupdata[i].valuei, newvalue, currentoffset)
          else
            Result := byte_scan_range(groupdata[i].valuei, groupdata[i].valuei2,
              groupdata[i].signed, newvalue, currentoffset);

          isin := Result and is_in_list;
        end;
      end;

      vt_word:
      begin
        while Result and isin do
        begin
          if outoforder_aligned then
            currentoffset := (currentoffset + 1) and $fffffffe;

          if not groupdata[i].range then
            Result := word_scan(groupdata[i].valuei, newvalue, currentoffset)
          else
            Result := word_scan_range(groupdata[i].valuei, groupdata[i].valuei2,
              groupdata[i].signed, newvalue, currentoffset);

          isin := Result and is_in_list;
        end;
      end;

      vt_dword:
      begin
        while Result and isin do
        begin
          if outoforder_aligned then
            currentoffset := (currentoffset + 3) and $fffffffc;

          if not groupdata[i].range then
            Result := d_word_scan(groupdata[i].valuei, newvalue, currentoffset)
          else
            Result := d_word_scan_range(groupdata[i].valuei, groupdata[i].valuei2,
              groupdata[i].signed, newvalue, currentoffset);
          isin := Result and is_in_list;
        end;
      end;

      vtQWord:
      begin
        while Result and isin do
        begin
          if outoforder_aligned then
            currentoffset := (currentoffset + 3) and $fffffffc;

          if not groupdata[i].range then
            Result := q_word_scan(groupdata[i].valuei, newvalue, currentoffset)
          else
            Result := q_word_scan_range(groupdata[i].valuei, groupdata[i].valuei2,
              groupdata[i].signed, newvalue, currentoffset);

          isin := Result and is_in_list;
        end;
      end;

      vt_single:
      begin
        while Result and isin do
        begin
          if outoforder_aligned then
            currentoffset := (currentoffset + 3) and $fffffffc;

          Result := single_scan(groupdata[i].minfvalue, groupdata[i].maxfvalue,
            newvalue, currentoffset);

          isin := Result and is_in_list;
        end;
      end;

      vt_double:
      begin
        while Result and isin do
        begin
          if outoforder_aligned then
            currentoffset := (currentoffset + 3) and $fffffffc;

          Result := DoubleScan(groupdata[i].minfvalue, groupdata[i].maxfvalue,
            newvalue, currentoffset);
          isin := Result and is_in_list;
        end;
      end;

      vtString:
      begin
        while Result and isin do
        begin
          Result := StringScan(@groupdata[i].Value[1], newvalue, currentoffset);
          isin := Result and is_in_list;
        end;
      end;

      vtUnicodeString:
      begin
        while Result and isin do
        begin
          Result := wide_string_scan(@groupdata[i].widevalue[1], newvalue, currentoffset);
          isin := Result and is_in_list;
        end;
      end;

      vtPointer:
      begin
        while Result and isin do
        begin
          if is64bit then
            Result := valid64_bit_pointer_scan(0, newvalue, currentoffset, groupdata[i].pointertypes)
          else
            Result := valid32_bit_pointer_scan(0, newvalue, currentoffset, groupdata[i].pointertypes);

          isin := Result and is_in_list;
        end;
      end;
      {$ifdef customtypeimplemented}
      vt_custom:
      begin
        while Result and isin do
        begin
          if outoforder_aligned then
            currentoffset := (currentoffset + 3) and $fffffffc;

          if groupdata[i].customtype.script_uses_string then
            Result := stringscan(PChar(groupdata[i].customtype.convert_data_to_string(newvalue,
              currentoffset)), newvalue, currentoffset)
          else
          if groupdata[i].customtype.script_uses_float then
            Result := custom_scan_float(groupdata[i].customtype, groupdata[i].minfvalue,
              groupdata[i].maxfvalue, newvalue, currentoffset)
          else
            Result := custom_scan(groupdata[i].customtype, groupdata[i].valuei,
              newvalue, currentoffset);

          isin := Result and is_in_list;
        end;
      end;
      {$ENDIF}

    end;
    groupdata[i].offset := currentoffset - 1;
    if groupdata[i].offset = 0 then currentoffset_equal_to_zero_exist := True;
  end;

  if Result and out_of_order then
    Result := currentoffset_equal_to_zero_exist;
end;

function t_scanner.all_unknown(newvalue, oldvalue: pointer): boolean;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte];
  typesmatch[vt_word] := typesmatch[vt_word];
  typesmatch[vt_dword] := typesmatch[vt_dword];
  typesmatch[vtQword] := typesmatch[vtQword];
  typesmatch[vt_single] := typesmatch[vt_single];
  typesmatch[vt_double] := typesmatch[vt_double];
  Result := True;
end;

function t_scanner.all_exact(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_exact(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_exact(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and (d_word_exact(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_exact(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_exact(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_exact(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_exact(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_exact(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;

end;

function t_scanner.all_lua_formula(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_lua_formula(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_lua_formula(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and (d_word_lua_formula(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_lua_formula(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_lua_formula(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_lua_formula(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_lua_formula(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_lua_formula(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;

end;

function t_scanner.all_between(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_between(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_between(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and (d_word_between(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_between(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_between(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_between(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_between(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_between(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.signed_all_between(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (signed_byte_between(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (signed_word_between(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (signed_d_word_between(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (signed_q_word_between(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_between(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_between(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_between(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (signed_custom_between(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_between_percentage(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and
    (byte_between_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and
    (word_between_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_between_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and
    (q_word_between_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_between_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_between_percentage(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_between_percentage(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_between_percentage(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_bigger_than(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_bigger_than(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_bigger_than(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and (d_word_bigger_than(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_bigger_than(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_bigger_than(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_bigger_than(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_bigger_than(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_bigger_than(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_smaller_than(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_smaller_than(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_smaller_than(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_smaller_than(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_smaller_than(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_smaller_than(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_smaller_than(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_smaller_than(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_smaller_than(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_increased_value(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_increased_value(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_increased_value(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_increased_value(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_increased_value(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_increased_value(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_increased_value(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_increased_value(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_increased_value(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_increased_value_by(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and
    (byte_increased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and
    (word_increased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_increased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and
    (q_word_increased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_increased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_increased_value_by(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_increased_value_by(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_increased_value_by(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and
    (byte_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and
    (word_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and
    (q_word_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_increased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_decreased_value(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_decreased_value(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_decreased_value(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_decreased_value(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_decreased_value(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_decreased_value(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_decreased_value(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_decreased_value(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_decreased_value(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_decreased_value_by(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and
    (byte_decreased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and
    (word_decreased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_decreased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and
    (q_word_decreased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_decreased_value_by(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_decreased_value_by(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_decreased_value_by(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_decreased_value_by(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and
    (byte_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and
    (word_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (d_word_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and
    (q_word_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_decreased_value_by_percentage(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.Allchanged(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_changed(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_changed(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and (d_word_changed(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (q_word_changed(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_changed(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_changed(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_changed(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_changed(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.all_unchanged(newvalue, oldvalue: pointer): boolean;
var
  i: t_variable_type;
  j: integer;
begin
  typesmatch[vt_byte] := typesmatch[vt_byte] and (byte_un_changed(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_word] := typesmatch[vt_word] and (word_un_changed(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_dword] := typesmatch[vt_dword] and
    (dword_un_changed(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vtQword] := typesmatch[vtQword] and (qword_un_changed(newvalue, oldvalue) xor
    inverse_scan);
  typesmatch[vt_single] := typesmatch[vt_single] and
    (single_un_changed(newvalue, oldvalue) xor inverse_scan);
  typesmatch[vt_double] := typesmatch[vt_double] and
    (double_un_changed(newvalue, oldvalue) xor inverse_scan);

  {$ifdef customtypeimplemented}
  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      customtype := t_custom_type(custom_types[j]);
      if customtype.script_uses_string then
        customtypesmatch[j] := False
      else
      if customtype.script_uses_float then
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_float_un_changed(newvalue, oldvalue) xor inverse_scan)
      else
        customtypesmatch[j] := customtypesmatch[j] and
          (custom_un_changed(newvalue, oldvalue) xor inverse_scan);
    end;
  end;
  {$ENDIF}

  Result := False;
  for i := vt_byte to vt_double do
    if typesmatch[i] then
    begin
      Result := True;
      exit;
    end;

  if all_custom then
    for j := 0 to customtypecount - 1 do
      if customtypesmatch[j] then
      begin
        Result := True;
        exit;
      end;
end;

function t_scanner.custom_case_sensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := customType.convert_data_to_string(newvalue, currentAddress) = scanvalue1;
end;

function t_scanner.custom_case_insensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := uppercase(customType.convert_data_to_string(newvalue, currentAddress)) = scanvalue1;
end;

function t_scanner.case_sensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 1 to length(scanvalue1) do
    if scanvalue1[i] <> (PChar(newvalue)[i - 1]) then exit;

  Result := True;
end;

function t_scanner.case_insensitive_ansi_string_exact(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 1 to length(scanvalue1) do
  begin
    if PChar(newvalue)[(i - 1)] in ['a'..'z'] then
      Dec(pbytearray(newvalue)[(i - 1)], $20);

    if scanvalue1[i] <> (PChar(newvalue)[i - 1]) then exit;
  end;

  Result := True;
end;

function t_scanner.case_sensitive_unicode_string_exact(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
begin
  i := length(widescanvalue1);

  Result := strlcomp(@widescanvalue1[1], pwidechar(newvalue), i) = 0;

end;

function t_scanner.case_insensitive_unicode_string_exact(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
begin
  i := length(widescanvalue1);

  Result := True;

  for i := 1 to length(widescanvalue1) do
    if system.UpCase(widescanvalue1[i]) <> system.UpCase(pwidechar(newvalue)[i - 1]) then exit(False);

end;

function t_scanner.array_of_byte_exact_nibble_wildcard_support(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
begin
  for i := 0 to abs_arraylength - 1 do
  begin
    if abs_arraytofind[i] = -1 then continue;
    if abs_arraytofind[i] < 0 then
    begin
      if ((pbytearray(newvalue)[i] and ((abs_arraytofind[i] shr 8) and $ff)) <>
        (abs_arraytofind[i] and $ff)) then
      begin
        Result := False;
        exit;
      end;
    end
    else
    if (pbytearray(newvalue)[i] <> abs_arraytofind[i]) then
    begin
      Result := False;
      exit;
    end;
  end;

  Result := True;
end;

function t_scanner.array_of_byte_exact(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
begin
  for i := 0 to abs_arraylength - 1 do
    if (abs_arraytofind[i] <> -1) and (pbytearray(newvalue)[i] <> abs_arraytofind[i]) then
    begin
      Result := False;
      exit;
    end;

  Result := True;
end;

function t_scanner.array_of_bytes_exact_nibble_wildcard_support(newvalue: pointer;
  mabsindex: integer): boolean;
var
  i: integer;
  arraylength: integer;
  a: PIntegerArray;
begin
  arraylength := mabs[mabsindex].arraylength;
  a := @mabs[mabsindex].arraytofind[0];

  for i := 0 to arraylength - 1 do
  begin
    if a[i] = -1 then continue;
    if a[i] < 0 then
    begin
      if ((pbytearray(newvalue)[i] and ((a[i] shr 8) and $ff)) <> (a[i] and $ff)) then
      begin
        Result := False;
        exit;
      end;
    end
    else
    if (pbytearray(newvalue)[i] <> a[i]) then
    begin
      Result := False;
      exit;
    end;
  end;

  Result := True;
end;

function t_scanner.array_of_bytes_exact(newvalue: pointer; mabsindex: integer): boolean;
var
  i: integer;
  arraylength: integer;
  a: PIntegerArray;
begin
  arraylength := mabs[mabsindex].arraylength;
  a := @mabs[mabsindex].arraytofind[0];

  for i := 0 to arraylength - 1 do
    if (a[i] <> -1) and (pbytearray(newvalue)[i] <> a[i]) then
    begin
      Result := False;
      exit;
    end;

  Result := True;
end;

function t_scanner.binary_exact(newvalue, oldvalue: pointer): boolean;
var
  i: integer;
begin
  for i := 0 to 7 do
    binaryresults[i] := ((PQWORD(newvalue)^ shr i) and andmask) = bitmask;

  Result := True;
end;

function t_scanner.Unknown(newvalue, oldvalue: pointer): boolean;
begin
  Result := True;
end;

function t_scanner.byte_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ = byte(Value);
end;

function t_scanner.byte_lua_formula(newvalue, oldvalue: pointer): boolean;
begin
  lua_pushvalue(L, -1);
  lua_pushinteger(L, pbyte(newvalue)^);
  if oldvalue <> nil then
    lua_pushinteger(L, pbyte(oldvalue)^)
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.byte_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pbyte(newvalue)^ >= byte(Value)) and (pbyte(newvalue)^ <= byte(value2));
end;

function t_scanner.signed_byte_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PSmallInt(newvalue)^ >= smallint(Value)) and (PSmallInt(newvalue)^ <= smallint(value2));
end;

function t_scanner.byte_between_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pbyte(newvalue)^ > trunc(pbyte(oldvalue)^ * svalue)) and
    (pbyte(newvalue)^ <= trunc(pbyte(oldvalue)^ * svalue2));
end;

function t_scanner.byte_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ > byte(Value);
end;

function t_scanner.byte_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ < byte(Value);
end;

function t_scanner.byte_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ > pbyte(oldvalue)^;
end;

function t_scanner.byte_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ = pbyte(oldvalue)^ + byte(Value);
end;

function t_scanner.byte_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pbyte(newvalue)^ > trunc(pbyte(oldvalue)^ + pbyte(oldvalue)^ * svalue)) and
    (pbyte(newvalue)^ < trunc(pbyte(oldvalue)^ + pbyte(oldvalue)^ * svalue2));
end;

function t_scanner.byte_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pbyte(newvalue)^ > trunc(pbyte(oldvalue)^ - pbyte(oldvalue)^ * svalue2)) and
    (pbyte(newvalue)^ < trunc(pbyte(oldvalue)^ - pbyte(oldvalue)^ * svalue));
end;

function t_scanner.byte_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ < pbyte(oldvalue)^;
end;

function t_scanner.byte_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ = pbyte(oldvalue)^ - byte(Value);
end;

function t_scanner.byte_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ <> pbyte(oldvalue)^;
end;

function t_scanner.byte_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pbyte(newvalue)^ = pbyte(oldvalue)^;
end;

function t_scanner.word_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ = word(Value);
end;

function t_scanner.word_lua_formula(newvalue, oldvalue: pointer): boolean;
begin
  lua_pushvalue(L, -1);
  lua_pushinteger(L, pword(newvalue)^);
  if oldvalue <> nil then
    lua_pushinteger(L, pword(oldvalue)^)
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.word_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pword(newvalue)^ >= word(Value)) and (pword(newvalue)^ <= word(value2));
end;

function t_scanner.signed_word_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PShortInt(newvalue)^ >= shortint(Value)) and (PShortInt(newvalue)^ <= shortint(value2));
end;

function t_scanner.word_between_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pword(newvalue)^ > trunc(pword(oldvalue)^ * svalue)) and
    (pword(newvalue)^ <= trunc(pword(oldvalue)^ * svalue2));
end;

function t_scanner.word_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ > word(Value);
end;

function t_scanner.word_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ < word(Value);
end;

function t_scanner.word_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ > pword(oldvalue)^;
end;

function t_scanner.word_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ = pword(oldvalue)^ + word(Value);
end;

function t_scanner.word_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ < pword(oldvalue)^;
end;

function t_scanner.word_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ = pword(oldvalue)^ - word(Value);
end;

function t_scanner.word_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pword(newvalue)^ > trunc(pword(oldvalue)^ + pword(oldvalue)^ * svalue)) and
    (pword(newvalue)^ < trunc(pword(oldvalue)^ + pword(oldvalue)^ * svalue2));
end;

function t_scanner.word_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pword(newvalue)^ > trunc(pword(oldvalue)^ - pword(oldvalue)^ * svalue2)) and
    (pword(newvalue)^ < trunc(pword(oldvalue)^ - pword(oldvalue)^ * svalue));
end;

function t_scanner.word_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ <> pword(oldvalue)^;
end;

function t_scanner.word_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pword(newvalue)^ = pword(oldvalue)^;
end;

function t_scanner.custom_exact(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) = integer(Value);
  {$ENDIF}
end;

function t_scanner.custom_lua_formula(newvalue, oldvalue: pointer): boolean;
begin
  lua_pushvalue(L, -1);
  lua_pushinteger(L, customType.convert_data_to_integer(newvalue, currentAddress));
  if oldvalue <> nil then
    lua_pushinteger(L, customType.convert_data_to_integer(oldvalue, currentAddress))
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.custom_between(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := (DWORD(customType.convert_data_to_integer(newvalue, currentAddress)) >= DWORD(Value)) and
    (dword(customType.convert_data_to_integer(newvalue, currentAddress)) <= dword(value2));
  {$ENDIF}
end;

function t_scanner.signed_custom_between(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := (customType.convert_data_to_integer(newvalue, currentAddress) >= integer(Value)) and
    (customType.convert_data_to_integer(newvalue, currentAddress) <= integer(value2));
  {$ENDIF}
end;

function t_scanner.custom_between_percentage(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := (customType.convert_data_to_integer(newvalue, currentAddress) > trunc(
    customType.convert_data_to_integer(oldvalue, currentAddress) * svalue)) and
    (customType.convert_data_to_integer(newvalue, currentAddress) <= trunc(
    customType.convert_data_to_integer(oldvalue, currentAddress) * svalue2));
  {$ENDIF}
end;

function t_scanner.custom_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) > integer(Value);
  {$ENDIF}
end;

function t_scanner.custom_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) < integer(Value);
  {$ENDIF}
end;

function t_scanner.custom_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) >
    customType.convert_data_to_integer(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.custom_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) =
    customType.convert_data_to_integer(oldvalue, currentAddress) + dword(Value);
  {$ENDIF}
end;

function t_scanner.custom_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := (customType.convert_data_to_integer(newvalue, currentAddress) > trunc(
    customType.convert_data_to_integer(oldvalue, currentAddress) + customType.convert_data_to_integer(
    oldvalue, currentAddress) * svalue)) and (customType.convert_data_to_integer(
    newvalue, currentAddress) < trunc(customType.convert_data_to_integer(oldvalue,
    currentAddress) + customType.convert_data_to_integer(oldvalue, currentAddress) * svalue2));
  {$ENDIF}
end;

function t_scanner.custom_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) <
    customType.convert_data_to_integer(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.custom_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) =
    customType.convert_data_to_integer(oldvalue, currentAddress) - dword(Value);
  {$ENDIF}
end;

function t_scanner.custom_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := (customType.convert_data_to_integer(newvalue, currentAddress) > trunc(
    customType.convert_data_to_integer(oldvalue, currentAddress) - customType.convert_data_to_integer(
    oldvalue, currentAddress) * svalue2)) and
    (customType.convert_data_to_integer(newvalue, currentAddress) < trunc(
    customType.convert_data_to_integer(oldvalue, currentAddress) - customType.convert_data_to_integer(
    oldvalue, currentAddress) * svalue));
  {$ENDIF}
end;

function t_scanner.custom_changed(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) <>
    customType.convert_data_to_integer(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.custom_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_integer(newvalue, currentAddress) =
    customType.convert_data_to_integer(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.custom_float_exact(newvalue, oldvalue: pointer): boolean;
var
  f: single;
begin
  Result := False;
  {$ifdef customtypeimplemented}
  f := customType.convert_data_to_float(newvalue, currentAddress);
  case roundingtype of
    rt_rounded:
      Result := (RoundTo(f, -floataccuracy) = svalue);

    rt_extremerounded:
      Result := (f > minsvalue) and (f < maxsvalue);

    rt_truncated:
      Result := (f >= svalue) and (f < maxsvalue);
  end;
  {$ENDIF}

end;

function t_scanner.custom_float_lua_formula(newvalue, oldvalue: pointer): boolean;
begin
  lua_pushvalue(L, -1);
  lua_pushnumber(L, customType.convert_data_to_float(newvalue, currentAddress));
  if oldvalue <> nil then
    lua_pushnumber(L, customType.convert_data_to_float(oldvalue, currentAddress))
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.custom_float_between(newvalue, oldvalue: pointer): boolean;
var
  f: single;
begin
  {$ifdef customtypeimplemented}
  f := customType.convert_data_to_float(newvalue, currentAddress);
  Result := (f >= svalue) and (f <= svalue2);
  {$ENDIF}
end;

function t_scanner.custom_float_between_percentage(newvalue, oldvalue: pointer): boolean;
var
  new: single;
  old: single;
begin
  {$ifdef customtypeimplemented}
  new := customType.convert_data_to_float(newvalue, currentAddress);
  old := customType.convert_data_to_float(oldvalue, currentAddress);
  Result := (new > old * svalue) and (new <= old * svalue2);
  {$ENDIF}
end;

function t_scanner.custom_float_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_float(newvalue, currentAddress) > svalue;
  {$ENDIF}
end;

function t_scanner.custom_float_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_float(newvalue, currentAddress) < svalue;
  {$ENDIF}
end;

function t_scanner.custom_float_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_float(newvalue, currentAddress) >
    customType.convert_data_to_float(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.custom_float_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}

  Result := (not CompareMem(newvalue, oldvalue, customtype.bytesize)) and
    (RoundTo(customType.convert_data_to_float(newvalue, currentAddress), -floataccuracy) =
    RoundTo(customType.convert_data_to_float(oldvalue, currentAddress) + svalue, -floataccuracy));
  {$ENDIF}
end;

function t_scanner.custom_float_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_float(newvalue, currentAddress) <
    customType.convert_data_to_float(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.custom_float_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := (not CompareMem(newvalue, oldvalue, customtype.bytesize)) and
    (RoundTo(customType.convert_data_to_float(newvalue, currentAddress), -floataccuracy) =
    RoundTo(customType.convert_data_to_float(oldvalue, currentAddress) - svalue, -floataccuracy));
  {$ENDIF}
end;

function t_scanner.custom_float_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
var
  new, old: single;
begin
  {$ifdef customtypeimplemented}
  new := customType.convert_data_to_float(newvalue, currentAddress);
  old := customType.convert_data_to_float(oldvalue, currentAddress);
  Result := (new > old + old * svalue) and (new < old + old * svalue2);
  {$ENDIF}
end;

function t_scanner.custom_float_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
var
  new, old: single;
begin
  {$ifdef customtypeimplemented}
  new := customType.convert_data_to_float(newvalue, currentAddress);
  old := customType.convert_data_to_float(oldvalue, currentAddress);
  Result := (new > old - old * svalue2) and (new < old - old * svalue);
  {$ENDIF}
end;

function t_scanner.custom_float_changed(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_float(newvalue, currentAddress) <>
    customType.convert_data_to_float(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.custom_float_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  {$ifdef customtypeimplemented}
  Result := customType.convert_data_to_float(newvalue, currentAddress) =
    customType.convert_data_to_float(oldvalue, currentAddress);
  {$ENDIF}
end;

function t_scanner.d_word_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ = dword(Value);
end;

function t_scanner.d_word_lua_formula(newvalue, oldvalue: pointer): boolean;
var
  t: integer;
begin
  lua_pushvalue(L, -1);

  lua_pushinteger(L, pdword(newvalue)^);
  if oldvalue <> nil then
    lua_pushinteger(L, pdword(oldvalue)^)
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.d_word_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdword(newvalue)^ >= dword(Value)) and (pdword(newvalue)^ <= dword(value2));
end;

function t_scanner.signed_d_word_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PInteger(newvalue)^ >= integer(Value)) and (PInteger(newvalue)^ <= integer(value2));
end;

function t_scanner.d_word_between_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdword(newvalue)^ > trunc(pdword(oldvalue)^ * svalue)) and
    (pdword(newvalue)^ <= trunc(pdword(oldvalue)^ * svalue2));
end;

function t_scanner.d_word_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ > dword(Value);
end;

function t_scanner.d_word_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ < dword(Value);
end;

function t_scanner.d_word_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ > pdword(oldvalue)^;
end;

function t_scanner.d_word_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ = pdword(oldvalue)^ + dword(Value);
end;

function t_scanner.d_word_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ < pdword(oldvalue)^;
end;

function t_scanner.d_word_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ = pdword(oldvalue)^ - dword(Value);
end;

function t_scanner.d_word_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdword(newvalue)^ > trunc(pdword(oldvalue)^ + pdword(oldvalue)^ * svalue)) and
    (pdword(newvalue)^ < trunc(pdword(oldvalue)^ + pdword(oldvalue)^ * svalue2));
end;

function t_scanner.d_word_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdword(newvalue)^ > trunc(pdword(oldvalue)^ - pdword(oldvalue)^ * svalue2)) and
    (pdword(newvalue)^ < trunc(pdword(oldvalue)^ - pdword(oldvalue)^ * svalue));
end;

function t_scanner.d_word_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ <> pdword(oldvalue)^;
end;

function t_scanner.dword_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdword(newvalue)^ = pdword(oldvalue)^;
end;

function t_scanner.q_word_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ = QWORD(Value);
end;

function t_scanner.q_word_lua_formula(newvalue, oldvalue: pointer): boolean;
begin
  lua_pushvalue(L, -1);
  lua_pushinteger(L, pqword(newvalue)^);
  if oldvalue <> nil then
    lua_pushinteger(L, pqword(oldvalue)^)
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.q_word_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PQWORD(newvalue)^ >= QWORD(Value)) and (PQWORD(newvalue)^ <= QWORD(value2));
end;

function t_scanner.signed_q_word_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PINT64(newvalue)^ >= int64(Value)) and (PINT64(newvalue)^ <= int64(value2));
end;

function t_scanner.q_word_between_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PQWORD(newvalue)^ > trunc(PQWORD(oldvalue)^ * svalue)) and
    (PQWORD(newvalue)^ <= trunc(PQWORD(oldvalue)^ * svalue2));
end;

function t_scanner.q_word_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ > QWORD(Value);
end;

function t_scanner.q_word_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ < QWORD(Value);
end;

function t_scanner.q_word_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ > PQWORD(oldvalue)^;
end;

function t_scanner.q_word_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ = PQWORD(oldvalue)^ + Value;
end;

function t_scanner.q_word_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ < PQWORD(oldvalue)^;
end;

function t_scanner.q_word_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ = PQWORD(oldvalue)^ - Value;
end;

function t_scanner.q_word_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PQWORD(newvalue)^ > trunc(PQWORD(oldvalue)^ + PQWORD(oldvalue)^ * svalue)) and
    (PQWORD(newvalue)^ < trunc(PQWORD(oldvalue)^ + PQWORD(oldvalue)^ * svalue2));
end;

function t_scanner.q_word_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (PQWORD(newvalue)^ > trunc(PQWORD(oldvalue)^ - PQWORD(oldvalue)^ * svalue2)) and
    (PQWORD(newvalue)^ < trunc(PQWORD(oldvalue)^ - PQWORD(oldvalue)^ * svalue));
end;

function t_scanner.q_word_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ <> PQWORD(oldvalue)^;
end;

function t_scanner.qword_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := PQWORD(newvalue)^ = PQWORD(oldvalue)^;
end;

function t_scanner.single_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := False;
  case roundingtype of
    rt_rounded:
      Result := (RoundTo(psingle(newvalue)^, -floataccuracy) = svalue);

    rt_extremerounded:
      Result := (psingle(newvalue)^ >= minsvalue) and (psingle(newvalue)^ <= maxsvalue);

    rt_truncated:
      Result := (psingle(newvalue)^ >= svalue) and (psingle(newvalue)^ < maxsvalue);
  end;

end;

function t_scanner.single_lua_formula(newvalue, oldvalue: pointer): boolean;
begin
  lua_pushvalue(L, -1);
  lua_pushnumber(L, psingle(newvalue)^);
  if oldvalue <> nil then
    lua_pushnumber(L, psingle(oldvalue)^)
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.single_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (psingle(newvalue)^ >= svalue) and (psingle(newvalue)^ <= svalue2);
end;

function t_scanner.single_between_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (psingle(newvalue)^ > psingle(oldvalue)^ * svalue) and
    (psingle(newvalue)^ <= psingle(oldvalue)^ * svalue2);
end;

function t_scanner.single_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := psingle(newvalue)^ > svalue;
end;

function t_scanner.single_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := psingle(newvalue)^ < svalue;
end;

function t_scanner.single_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := psingle(newvalue)^ > psingle(oldvalue)^;
end;

function t_scanner.single_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdword(newvalue)^ <> pdword(oldvalue)^) and
    (RoundTo(psingle(newvalue)^, -floataccuracy) = RoundTo(psingle(oldvalue)^ + svalue, -floataccuracy));
end;

function t_scanner.single_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := psingle(newvalue)^ < psingle(oldvalue)^;
end;

function t_scanner.single_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdword(newvalue)^ <> pdword(oldvalue)^) and
    (RoundTo(psingle(newvalue)^, -floataccuracy) = RoundTo(psingle(oldvalue)^ - svalue, -floataccuracy));
end;

function t_scanner.single_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (psingle(newvalue)^ > psingle(oldvalue)^ + psingle(oldvalue)^ * svalue) and
    (psingle(newvalue)^ < psingle(oldvalue)^ + psingle(oldvalue)^ * svalue2);
end;

function t_scanner.single_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (psingle(newvalue)^ > psingle(oldvalue)^ - psingle(oldvalue)^ * svalue2) and
    (psingle(newvalue)^ < psingle(oldvalue)^ - psingle(oldvalue)^ * svalue);
end;

function t_scanner.single_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pSingle(newvalue)^ <> pSingle(oldvalue)^;
end;

function t_scanner.single_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pSingle(newvalue)^ = pSingle(oldvalue)^;
end;

function t_scanner.double_exact(newvalue, oldvalue: pointer): boolean;
begin
  Result := False;
  case roundingtype of
    rt_rounded:
      Result := (RoundTo(pdouble(newvalue)^, -floataccuracy) = dvalue);

    rt_extremerounded:
      Result := (pdouble(newvalue)^ > mindvalue) and (pdouble(newvalue)^ < maxdvalue);

    rt_truncated:
      Result := (pdouble(newvalue)^ >= dvalue) and (pdouble(newvalue)^ < maxdvalue);
  end;
end;

function t_scanner.double_lua_formula(newvalue, oldvalue: pointer): boolean;
begin
  lua_pushvalue(L, -1);
  lua_pushnumber(L, pdouble(newvalue)^);
  if oldvalue <> nil then
    lua_pushnumber(L, pdouble(oldvalue)^)
  else
    lua_pushnil(L);

  lua_call(L, 2, 1);

  Result := lua_toboolean(L, -1);
  lua_pop(L, 1);
end;

function t_scanner.double_between(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdouble(newvalue)^ >= dvalue) and (pdouble(newvalue)^ <= dvalue2);
end;

function t_scanner.double_between_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdouble(newvalue)^ > pdouble(oldvalue)^ * dvalue) and
    (pdouble(newvalue)^ <= pdouble(oldvalue)^ * dvalue2);
end;

function t_scanner.double_bigger_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdouble(newvalue)^ > dvalue;
end;

function t_scanner.double_smaller_than(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdouble(newvalue)^ < dvalue;
end;

function t_scanner.double_increased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdouble(newvalue)^ > pdouble(oldvalue)^;
end;

function t_scanner.double_increased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pqword(newvalue)^ <> pqword(oldvalue)^) and
    (RoundTo(pdouble(newvalue)^, -floataccuracy) = RoundTo(pdouble(oldvalue)^ + svalue, -floataccuracy));
end;

function t_scanner.double_decreased_value(newvalue, oldvalue: pointer): boolean;
begin
  Result := pdouble(newvalue)^ < pdouble(oldvalue)^;
end;

function t_scanner.double_decreased_value_by(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pqword(newvalue)^ <> pqword(oldvalue)^) and
    (RoundTo(pdouble(newvalue)^, -floataccuracy) = RoundTo(pdouble(oldvalue)^ - svalue, -floataccuracy));
end;

function t_scanner.double_increased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdouble(newvalue)^ > pdouble(oldvalue)^ + pdouble(oldvalue)^ * dvalue) and
    (pdouble(newvalue)^ < pdouble(oldvalue)^ + pdouble(oldvalue)^ * dvalue2);
end;

function t_scanner.double_decreased_value_by_percentage(newvalue, oldvalue: pointer): boolean;
begin
  Result := (pdouble(newvalue)^ > pdouble(oldvalue)^ - pdouble(oldvalue)^ * dvalue2) and
    (pdouble(newvalue)^ < pdouble(oldvalue)^ - pdouble(oldvalue)^ * dvalue);
end;

function t_scanner.double_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pDouble(newvalue)^ <> pDouble(oldvalue)^;
end;

function t_scanner.double_un_changed(newvalue, oldvalue: pointer): boolean;
begin
  Result := pDouble(newvalue)^ = pDouble(oldvalue)^;
end;

procedure t_scanner.generic_save_result(address: ptruint; oldvalue: pointer);
var
  f: single;
begin
  {$ifdef customtypeimplemented}
  if (variableType = vt_custom) and (customtype <> nil) and (customtype.script_uses_float) then
  begin
    f := customType.convert_data_to_float(oldvalue, currentAddress);
    if isnan(f) or IsInfinite(f) then exit;

  end;
  {$ENDIF}

  PPtrUintArray(current_address_buffer)[found] := address;
  copyMemory(pointer(ptruint(current_found_buffer) + ptruint(variablesize * found)),
    oldvalue, variablesize);

  Inc(found);
  if found >= maxfound then
    flush_routine;
end;

procedure t_scanner.byte_save_result(address: ptruint; oldvalue: pointer);
begin
  PPtrUintArray(current_address_buffer)[found] := address;
  pbytearray(current_found_buffer)[found] := pbyte(oldvalue)^;

  Inc(found);
  if found >= maxfound then
    flush_routine;
end;

procedure t_scanner.word_save_result(address: ptruint; oldvalue: pointer);
begin
  PPtrUintArray(current_address_buffer)[found] := address;
  pwordarray(current_found_buffer)[found] := pword(oldvalue)^;

  Inc(found);
  if found >= maxfound then
    flush_routine;
end;

procedure t_scanner.d_word_save_result(address: ptruint; oldvalue: pointer);
begin
  PPtrUintArray(current_address_buffer)[found] := address;
  pdwordarray(current_found_buffer)[found] := pdword(oldvalue)^;

  Inc(found);
  if found >= maxfound then
    flush_routine;
end;

procedure t_scanner.q_word_save_result(address: ptruint; oldvalue: pointer);
begin
  PPtrUintArray(current_address_buffer)[found] := address;
  puint64_array(current_found_buffer)[found] := PQWORD(oldvalue)^;

  Inc(found);
  if found >= maxfound then
    flush_routine;
end;

procedure t_scanner.single_save_result(address: ptruint; oldvalue: pointer);
var
  exp: integer;
begin
  if not (isnan(psingle(oldvalue)^) or IsInfinite(psingle(oldvalue)^)) then
  begin
    if floatscan_without_exponents and (pdword(oldvalue)^ > 0) and
      (abs(127 - (pdword(oldvalue)^ shr 23) and $ff) > 10) then exit;

    PPtrUintArray(current_address_buffer)[found] := address;
    p_single_array(current_found_buffer)[found] := psingle(oldvalue)^;

    Inc(found);
    if found >= maxfound then
      flush_routine;
  end;
end;

procedure t_scanner.double_save_result(address: ptruint; oldvalue: pointer);
begin
  if not (isnan(pdouble(oldvalue)^) or IsInfinite(pdouble(oldvalue)^)) then
  begin
    if floatscan_without_exponents and (pqword(oldvalue)^ > 0) and
      (abs(integer(1023 - (pqword(oldvalue)^ shr 52) and $7ff)) > 10) then exit;

    PPtrUintArray(current_address_buffer)[found] := address;
    pdoublearray(current_found_buffer)[found] := pdouble(oldvalue)^;

    Inc(found);
    if found >= maxfound then
      flush_routine;
  end;
end;

procedure t_scanner.array_of_byte_save_result(address: ptruint; oldvalue: pointer);
begin
  PPtrUintArray(current_address_buffer)[found] := address;
  Inc(found);
  if found >= maxfound then
    flush_routine;
end;

procedure t_scanner.binary_save_result(address: ptruint; oldvalue: pointer);
var
  i: integer;
begin
  for i := 0 to 7 do
  begin
    if binaryresults[i] then
    begin
      p_bit_address_array(current_address_buffer)[found].address := address;
      p_bit_address_array(current_address_buffer)[found].bit := i;
      Inc(found);
      if found >= maxfound then
        flush_routine;
    end;
  end;

end;

procedure t_scanner.group_save_result(address: ptruint; oldvalue: pointer);
var
  i: integer;
  entry: p_group_address;
begin
  entry := p_group_address(ptruint(current_address_buffer) + found *
    (sizeof(ptruint) + sizeof(dword) * groupdata.groupdatalength));
  entry.address := address;

  for i := 0 to groupdata.groupdatalength - 1 do
    entry.offsets[i] := groupdata.groupdata[i].offset;

  Inc(found);
  if found >= maxfound then
    flush_routine;
end;

procedure t_scanner.all_save_result(address: ptruint; oldvalue: pointer);
var
  i: t_variable_type;
  j: integer;
begin
  for i := vt_byte to vt_double do
  begin
    if typesmatch[i] then
    begin
      if (i = vt_single) then
      begin
        if isnan(psingle(oldvalue)^) or IsInfinite(psingle(oldvalue)^) then
          continue;

        if floatscan_without_exponents and (pdword(oldvalue)^ > 0) and
          (abs(127 - (pdword(oldvalue)^ shr 23) and $ff) > 10) then
          continue;
      end;

      if (i = vt_double) then
      begin
        if isnan(pdouble(oldvalue)^) or IsInfinite(pdouble(oldvalue)^) then
          continue;

        if floatscan_without_exponents and (pqword(oldvalue)^ > 0) and
          (abs(integer(1023 - (pqword(oldvalue)^ shr 52) and $7ff)) > 10) then
          continue;
      end;

      p_bit_address_array(current_address_buffer)[found].address := address;
      p_bit_address_array(current_address_buffer)[found].bit := integer(i);

      copyMemory(pointer(ptruint(current_found_buffer) + ptruint(variablesize * found)),
        oldvalue, variablesize);

      Inc(found);
      if found >= maxfound then
        flush_routine;
    end;
  end;

  if all_custom then
  begin
    for j := 0 to customtypecount - 1 do
    begin
      if customtypesmatch[j] then
      begin
        p_bit_address_array(current_address_buffer)[found].address := address;
        p_bit_address_array(current_address_buffer)[found].bit := j + $1000;

        copyMemory(pointer(ptruint(current_found_buffer) + ptruint(variablesize * found)),
          oldvalue, variablesize);

        Inc(found);
        if found >= maxfound then
          flush_routine;
      end;
    end;
  end;
end;

procedure t_scanner.generic_flush;
var
  tempaddress, tempfound: pointer;
begin
  scan_writer.writeresults(current_address_buffer, current_found_buffer, sizeof(
    ptruint) * found, found * variablesize);
  tempaddress := current_address_buffer;
  tempfound := current_found_buffer;
  current_address_buffer := secondary_address_buffer;
  current_found_buffer := secondary_found_buffer;
  secondary_address_buffer := tempaddress;
  secondary_found_buffer := tempfound;

  Inc(totalfound, found);
  found := 0;
end;

procedure t_scanner.string_flush;
begin
  address_file.WriteBuffer(current_address_buffer^, sizeof(ptruint) * found);
  Inc(totalfound, found);
  found := 0;
end;

procedure t_scanner.binary_flush;
begin
  address_file.WriteBuffer(current_address_buffer^, sizeof(t_bit_address) * found);
  Inc(totalfound, found);
  found := 0;
end;

procedure t_scanner.group_flush;
begin
  address_file.WriteBuffer(current_address_buffer^, found *
    (sizeof(ptruint) + sizeof(dword) * groupdata.groupdatalength));
  Inc(totalfound, found);
  found := 0;
end;

procedure t_scanner.all_flush;
var
  tempaddress, tempfound: pointer;
begin
  scan_writer.writeresults(current_address_buffer, current_found_buffer, sizeof(
    t_bit_address) * found, found * variablesize);
  tempaddress := current_address_buffer;
  tempfound := current_found_buffer;
  current_address_buffer := secondary_address_buffer;
  current_found_buffer := secondary_found_buffer;
  secondary_address_buffer := tempaddress;
  secondary_found_buffer := tempfound;

  Inc(totalfound, found);
  found := 0;
end;

procedure Tscanfilewriter.Execute;
var
  part: integer;
  wr: twaitresult;
begin
  part := 0;
  if writeError then exit;

  try

    repeat
      repeat
        wr := dataavailable.WaitFor(1000);
        if terminated or writeError or (wr in [wrAbandoned, wrError]) then exit;
      until wr = wrSignaled;

    try
      scan_controller.resultsave_cs.Enter;
      try
        part := 1;
        address_file.WriteBuffer(addressbuffer^, addressSize);

        part := 2;
        memory_file.WriteBuffer(memorybuffer^, memorySize);
      finally
        scan_controller.resultsave_cs.Leave;
      end;

    finally
      datawritten.SetEvent;
    end;

    until terminated;
  except
    on e: Exception do
    begin
      case part of
        0: errorstring := rs_thread_synchronizer;
        1: errorstring := scanner.Addressfilename;
        2: errorstring := scanner.MemoryFilename;
        else
          errorstring := rsUnknown;
      end;

      errorstring := errorstring + ':' + e.message;
      writeError := True;
      dataavailable.SetEvent;
      datawritten.SetEvent;
    end;
  end;

end;

procedure Tscanfilewriter.writeresults(addressbuffer, memorybuffer: pointer;
  addressSize, memorySize: dword);
var
  wr: TWaitResult;
begin

  repeat
    wr := datawritten.WaitFor(1000);
    if terminated or writeError or (wr in [wrAbandoned, wrError]) then exit;
  until wr = wrSignaled;

  self.addressbuffer := addressbuffer;
  self.memorybuffer := memorybuffer;
  self.addressSize := addressSize;
  self.memorySize := memorySize;

  dataavailable.SetEvent;

end;

procedure Tscanfilewriter.flush;
var
  wr: TWaitResult;
begin
  if writeerror then exit;

  repeat
    wr := datawritten.WaitFor(1000);
    if terminated or writeError or (wr in [wrAbandoned, wrError]) then exit;

    if writeError then exit;
  until wr = wrSignaled;

  datawritten.SetEvent;
end;

destructor Tscanfilewriter.Destroy;
begin
  if not terminated then
  begin
    terminate;
    dataavailable.SetEvent;
    waitfor;
  end;
  if datawritten <> nil then datawritten.Free;
  if dataavailable <> nil then dataavailable.Free;
  inherited Destroy;
end;

constructor Tscanfilewriter.Create(scanner: t_scanner; scan_controller: t_scan_controller;
  address_file, memory_file: TFileStream);
begin
  self.scan_controller := scan_controller;
  self.scanner := scanner;
  self.address_file := address_file;
  self.memory_file := memory_file;

  datawritten := tevent.Create(nil, False, True, '');
  dataavailable := tevent.Create(nil, False, False, '');

  inherited Create(False);
end;

procedure t_scanner.first_scanmem(base: ptruint; buffer: pointer; size: integer);
var
  stepsize: integer;
  lastmem: ptruint;
  p: pbyte;
  i: t_variable_type;
  j, k: integer;
  _fastscan: boolean;
  dividableby2: boolean;
  dividableby4: boolean;
  allfound: boolean;

  aob_checkroutine: t_multi_aob_check_routine;

  inv: boolean;
begin
  inv := inverse_scan;
  _fastscan := fastscanmethod <> fsm_not_aligned;
  p := buffer;
  lastmem := ptruint(p) + (size - variablesize);

  if _fastscan then
  begin
    if fastscanmethod = fsm_aligned then
      stepsize := fastscanalignsize
    else
    begin
      stepsize := trunc(power(16, fastscandigitcount));
      Inc(p, fastscanalignsize);
    end;
  end
  else
    stepsize := 1;

  case variableType of
    vt_byte_arrays:
    begin
      if nibble_support then
        aob_checkroutine := array_of_bytes_exact_nibble_wildcard_support
      else
        aob_checkroutine := array_of_bytes_exact;

      while (ptruint(p) <= lastmem) do
      begin
        for j := 0 to mabs_arraylength - 1 do
        begin
          if (mabs[j].found_address = 0) and aob_checkroutine(p, j) then
          begin
            mabs[j].found_address := base + ptruint(p) - ptruint(buffer);

            allfound := True;
            for k := 0 to mabs_arraylength - 1 do
              if mabs[k].found_address = 0 then
              begin
                allfound := False;
                break;
              end;

            if allfound then
            begin
              found := 1;
              exit;
            end;
          end;

        end;

        Inc(p, stepsize);
      end;
    end;

    vt_all:
    begin
      while (ptruint(p) <= lastmem) do
      begin
        typesmatch[vt_byte] := all_byte;

        if _fastscan then
        begin
          dividableby2 := ptruint(p) mod 2 = 0;
          dividableby4 := ptruint(p) mod 4 = 0;

          typesmatch[vt_word] := all_word and dividableby2;
          typesmatch[vt_dword] := all_dword and dividableby4;
          typesmatch[vtQWord] := all_qword and dividableby4;
          typesmatch[vt_single] := all_float and dividableby4;
          typesmatch[vt_double] := all_double and dividableby4;
        end
        else
        begin
          typesmatch[vt_word] := all_word;
          typesmatch[vt_dword] := all_dword;
          typesmatch[vtQWord] := all_qword;
          typesmatch[vt_single] := all_float;
          typesmatch[vt_double] := all_double;
        end;

        if all_custom then
        begin
          currentaddress := base + ptruint(p) - ptruint(buffer);
          for j := 0 to customtypecount - 1 do customtypesmatch[j] := True;
        end;

        if check_routine(p, nil) then
          store_result_routine(base + ptruint(p) - ptruint(buffer), p);

        Inc(p, stepsize);
      end;
    end;

    vt_custom:
    begin
      while (ptruint(p) <= lastmem) do
      begin
        currentAddress := base + ptruint(p) - ptruint(buffer);
        if check_routine(p, nil) xor inv then
        begin
          store_result_routine(currentAddress, p);
          if OnlyOne then
          begin
            address_found := currentAddress;
            exit;
          end;
        end;

        Inc(p, stepsize);
      end;
    end
    else
    begin

      lastpart := 10210;
      while (ptruint(p) <= lastmem) do
      begin
        if check_routine(p, nil) xor inv then
        begin
          store_result_routine(base + ptruint(p) - ptruint(buffer), p);
          if OnlyOne then
          begin
            address_found := base + ptruint(p) - ptruint(buffer);
            exit;
          end;
        end;

        Inc(p, stepsize);
      end;
      lastpart := 10211;
    end;

  end;

end;

procedure t_scanner.first_next_scanmem(base: ptruint; buffer, oldbuffer: pointer; size: integer);
var
  stepsize: integer;
  lastmem: ptruint;
  p, oldp: pbyte;
  valuetype: t_variable_type;
  _fastscan: boolean;
  dividableby2: boolean;
  dividableby4: boolean;
  i: t_variable_type;
  j: integer;
  inv: boolean;
begin
  inv := inverse_scan;
  p := buffer;
  oldp := oldbuffer;
  lastmem := ptruint(p) + (size - variablesize);

  _fastscan := fastscanmethod <> fsm_not_aligned;
  if _fastscan then
  begin
    if fastscanmethod = fsm_aligned then
      stepsize := fastscanalignsize
    else
    begin
      stepsize := trunc(power(16, fastscandigitcount));
      Inc(p, fastscanalignsize);
      Inc(oldp, fastscanalignsize);
    end;
  end
  else
    stepsize := 1;

  lastpart := 303;

  if compare_to_saved_scan then
  begin
    case self.variableType of
      vt_byte: valuetype := vt_byte;
      vt_word: valuetype := vt_word;
      vt_dword: valuetype := vt_dword;
      vt_single: valuetype := vt_single;
      vt_double: valuetype := vt_double;
      vtQword: valuetype := vtQword;
      vt_all: valuetype := vt_all;
      else
        valuetype := vt_dword;
    end;

    if valuetype = vt_all then
    begin
      lastpart := 304;
      while ptruint(p) <= lastmem do
      begin

        if _fastscan then
        begin
          dividableby2 := ptrUint(p) mod 2 = 0;
          dividableby4 := ptrUint(p) mod 4 = 0;
          typesmatch[vt_byte] := all_byte;
          typesmatch[vt_word] := all_word and dividableby2;
          typesmatch[vt_dword] := all_dword and dividableby4;
          typesmatch[vtQWord] := all_qword and dividableby4;
          typesmatch[vt_single] := all_float and dividableby4;
          typesmatch[vt_double] := all_double and dividableby4;
        end
        else
        begin
          typesmatch[vt_byte] := all_byte;
          typesmatch[vt_word] := all_word;
          typesmatch[vt_dword] := all_dword;
          typesmatch[vtQWord] := all_qword;
          typesmatch[vt_single] := all_float;
          typesmatch[vt_double] := all_double;
        end;

        if all_custom then
        begin
          currentaddress := base + ptruint(p) - ptruint(buffer);
          for j := 0 to customtypecount - 1 do customtypesmatch[j] := True;
        end;

        if check_routine(p, savedscanhandler.getpointertoaddress(
          base + ptruint(p) - ptruint(buffer), valuetype, nil)) then
          store_result_routine(base + ptruint(p) - ptruint(buffer), p);

        Inc(p, stepsize);
      end;

      lastpart := 305;
    end
    else
    begin
      lastpart := 306;
      while ptruint(p) <= lastmem do
      begin
        currentaddress := base + ptrUint(p) - ptrUint(buffer);
        if check_routine(p, savedscanhandler.getpointertoaddress(
          currentaddress, valuetype, customtype)) xor inv then
          store_result_routine(currentaddress, p);

        Inc(p, stepsize);
      end;
      lastpart := 307;
    end;
  end
  else
  begin
    lastpart := 308;
    if variableType = vt_all then
    begin
      lastpart := 309;
      while ptruint(p) <= lastmem do
      begin
        if _fastscan then
        begin
          dividableby2 := ptruint(p) mod 2 = 0;
          dividableby4 := ptruint(p) mod 4 = 0;
          typesmatch[vt_byte] := all_byte;
          typesmatch[vt_word] := all_word and dividableby2;
          typesmatch[vt_dword] := all_dword and dividableby4;
          typesmatch[vtQWord] := all_qword and dividableby4;
          typesmatch[vt_single] := all_float and dividableby4;
          typesmatch[vt_double] := all_double and dividableby4;
        end
        else
        begin
          typesmatch[vt_byte] := all_byte;
          typesmatch[vt_word] := all_word;
          typesmatch[vt_dword] := all_dword;
          typesmatch[vtQWord] := all_qword;
          typesmatch[vt_single] := all_float;
          typesmatch[vt_double] := all_double;
        end;

        if all_custom then
          for j := 0 to customtypecount - 1 do customtypesmatch[j] := True;

        if check_routine(p, oldp) then
          store_result_routine(base + ptruint(p) - ptruint(buffer), p);

        Inc(p, stepsize);
        Inc(oldp, stepsize);
      end;
    end
    else
    if variableType = vt_custom then
    begin
      lastpart := 310;

      while ptruint(p) <= lastmem do
      begin
        currentaddress := base + ptruint(p) - ptruint(buffer);
        if check_routine(p, oldp) xor inv then
          store_result_routine(currentaddress, p);

        Inc(p, stepsize);
        Inc(oldp, stepsize);
      end;
    end
    else
    begin
      lastpart := 311;
      while ptruint(p) <= lastmem do
      begin
        {$ifdef overflowdebug}
        if (ptruint(p)=lastmem) then
          OutputDebugString(format('scanner %d: p=%x lastmem=%x',[scannernr, ptruint(p),lastmem]));
{$endif}
        if check_routine(p, oldp) xor inv then
          store_result_routine(base + ptruint(p) - ptruint(buffer), p);

        Inc(p, stepsize);
        Inc(oldp, stepsize);
      end;
    end;
  end;

  lastpart := 312;
end;

procedure t_scanner.nextnextscanmem_all(addresslist: pointer; oldmemory: pointer;
  chunksize: integer);
var
  i, j, k: dword;
  l: t_variable_type;
  m: integer;
  maxindex: dword;
  vsize: dword;
  current_base: ptruint;
  newmemory: array [0..4095] of byte;
  oldmem: pbytearray;
  alist: p_bit_address_array;
  actualread: ptrUint;

  so: t_scan_option;
  valuetype: t_variable_type;
  phandle: thandle;
  inv: boolean;
begin
  inv := inverse_scan;
  i := 0;
  phandle := processhandle;
  so := scan_option;
  maxindex := chunksize - 1;
  vsize := variablesize;
  oldmem := oldmemory;
  alist := addresslist;
  valuetype := vt_all;

  while i <= maxindex do
  begin
    current_base := alist[i].address and qword($FFFFFFFFFFFFF000);
    if (i < maxindex) then
    begin
      j := i + 1;
      while j <= maxindex do
      begin
        if current_base = (qword(alist[j].address + vsize - 1) and qword($fffffffffffff000)) then
          Inc(j)
        else
        begin
          Dec(j);
          break;
        end;
      end;
    end
    else
      j := i;

    if j > maxindex then
      j := maxindex;

    current_base := alist[i].address;
    if readprocessmemory(phandle, pointer(current_base), @newmemory[0],
      (alist[j].address - current_base) + vsize, actualread) then
    begin

      if compare_to_saved_scan then
      begin
        for l := vt_byte to vt_double do
          typesmatch[l] := False;

        if all_custom then
          for m := 0 to customtypecount - 1 do customtypesmatch[m] := False;

        currentaddress := current_base;

        for k := i to j do
        begin
          if alist[k].address = currentaddress then
          begin
            if alist[k].bit >= $1000 then
              customtypesmatch[alist[k].bit - $1000] := False
            else
              typesmatch[t_variable_type(alist[k].bit)] := True;
          end
          else
          begin
            if check_routine(@newmemory[currentaddress - current_base],
              savedscanhandler.getpointertoaddress(currentaddress, valuetype, nil)) then
              store_result_routine(currentaddress, @newmemory[currentaddress - current_base]);

            for l := vt_byte to vt_double do
              typesmatch[l] := False;

            for m := 0 to customtypecount - 1 do
              customtypesmatch[m] := False;

            currentaddress := alist[k].address;
            if alist[k].bit >= $1000 then
              customtypesmatch[alist[k].bit - $1000] := True
            else
              typesmatch[t_variable_type(alist[k].bit)] := True;
          end;

        end;

        if check_routine(@newmemory[currentaddress - current_base],
          savedscanhandler.getpointertoaddress(currentaddress, valuetype, nil)) then
          store_result_routine(currentaddress, @newmemory[currentaddress - current_base]);

      end
      else
      begin
        for l := vt_byte to vt_double do
          typesmatch[l] := False;

        if all_custom then
          for m := 0 to customtypecount - 1 do customtypesmatch[m] := False;

        currentaddress := current_base;

        for k := i to j do
        begin
          if alist[k].address = currentaddress then
          begin
            if alist[k].bit >= $1000 then
              customtypesmatch[alist[k].bit - $1000] := True
            else
              typesmatch[t_variable_type(alist[k].bit)] := True;

            continue;
          end
          else
          begin
            if check_routine(@newmemory[currentaddress - current_base], @oldmem[(k - 1) * vsize]) then
              store_result_routine(currentaddress, @newmemory[currentaddress - current_base]);

            for l := vt_byte to vt_double do
              typesmatch[l] := False;

            for m := 0 to customtypecount - 1 do
              customtypesmatch[m] := False;

            currentaddress := alist[k].address;

            if alist[k].bit >= $1000 then
              customtypesmatch[alist[k].bit - $1000] := True
            else
              typesmatch[t_variable_type(alist[k].bit)] := True;
          end;

        end;

        if check_routine(@newmemory[currentaddress - current_base], @oldmem[j * vsize]) then
          store_result_routine(currentaddress, @newmemory[currentaddress - current_base]);
      end;
    end;

    i := j + 1;
  end;
end;

procedure t_scanner.nextnextscanmembinary(addresslist: pointer; chunksize: integer);
var
  i, j, k, l: dword;
  maxindex: dword;
  vsize: dword;
  current_base: ptruint;
  newmemory: array [0..4095] of byte;

  alist: p_bit_address_array;
  actualread: ptrUint;
  last_address: ptruint;
  scannedbitlist: array [0..7] of boolean;
  phandle: thandle;
begin
  i := 0;
  maxindex := chunksize - 1;
  vsize := variablesize;
  alist := addresslist;
  current_base := 0;
  phandle := processhandle;

  while i <= maxindex do
  begin
    current_base := alist[i].address and qword($FFFFFFFFFFFFF000);

    if i < maxindex then
    begin
      j := i + 1;
      while j <= maxindex do
      begin
        if (current_base) = (qword(alist[j].address + vsize - 1) and qword($fffffffffffff000)) then
          Inc(j)
        else
        begin
          Dec(j);
          break;
        end;
      end;
    end
    else
      j := i;

    if j > maxindex then
      j := maxindex;

    current_base := alist[i].address;
    if readprocessmemory(phandle, pointer(current_base), @newmemory[0],
      (alist[j].address - current_base) + vsize, actualread) then
    begin
      k := i;
      while k <= j do
      begin
        if check_routine(@newmemory[alist[k].address - current_base], nil) then
        begin
          for l := 0 to 7 do
            scannedbitlist[l] := False;

          last_address := alist[k].address;

          while (alist[k].address = last_address) and (k <= j) do
          begin
            scannedbitlist[alist[k].bit] := True;
            Inc(k);
          end;
          Dec(k);

          for l := 0 to 7 do
            if not scannedbitlist[l] then binaryresults[l] := False;

          store_result_routine(last_address, @newmemory[last_address - current_base]);
        end;
        Inc(k);
      end;
    end;

    i := j + 1;
  end;
end;

procedure t_scanner.nextnextscanmem(addresslist: pointer; oldmemory: pointer; chunksize: integer);
var
  i, j, k: dword;
  maxindex: dword;
  vsize: dword;
  current_base: ptruint;
  newmemory: array [0..4095] of byte;
  oldmem: pbytearray;
  alist: PPtrUintArray;
  actualread: ptrUint;

  so: t_scan_option;
  valuetype: t_variable_type;
  phandle: thandle;
  inv: boolean;
begin
  inv := inverse_scan;
  i := 0;
  so := scan_option;
  maxindex := chunksize - 1;
  vsize := variablesize;
  oldmem := oldmemory;
  alist := addresslist;
  phandle := processhandle;

  valuetype := vt_dword;

  case variableType of
    vt_byte: valuetype := vt_byte;
    vt_word: valuetype := vt_word;
    vt_dword: valuetype := vt_dword;
    vt_single: valuetype := vt_single;
    vt_double: valuetype := vt_double;
    vtQword: valuetype := vtQword;
    vt_all: valuetype := vt_all;
    vt_custom:
    begin
      case vsize of
        1: valuetype := vt_byte;
        2: valuetype := vt_word;
        4: valuetype := vt_dword;
        8: valuetype := vtQword;
        else
          valuetype := vt_dword;
      end;

    end;
  end;

  while i <= maxindex do
  begin
    current_base := alist[i] and qword($FFFFFFFFFFFFF000);

    if i < maxindex then
    begin
      j := i + 1;
      while j <= maxindex do
      begin
        if (current_base) = (qword(alist[j] + vsize - 1) and qword($fffffffffffff000)) then
          Inc(j)
        else
        begin
          Dec(j);
          break;
        end;
      end;
    end
    else
      j := i;

    if j > maxindex then
      j := maxindex;

    current_base := alist[i];
    if readprocessmemory(phandle, pointer(current_base), @newmemory[0],
      (alist[j] - current_base) + vsize, actualread) then
    begin
      if compare_to_saved_scan then
      begin
        for k := i to j do
        begin
          currentaddress := alist[k];

          if check_routine(@newmemory[alist[k] - current_base],
            savedscanhandler.getpointertoaddress(alist[k], valuetype, customType)) xor inv then
            store_result_routine(alist[k], @newmemory[alist[k] - current_base]);

          Inc(scanned);
        end;
      end
      else
      begin
        for k := i to j do
        begin
          currentaddress := alist[k];

          if check_routine(@newmemory[alist[k] - current_base], @oldmem[k * vsize]) xor inv then
            store_result_routine(alist[k], @newmemory[alist[k] - current_base]);

          Inc(scanned);
        end;
      end;
    end;

    i := j + 1;
  end;
end;

procedure t_scanner.configurescanroutine;
var
  float_settings: TFormatSettings;
  binary_string, andmask, bitmask: string;
  i, j: integer;
  foundbuffersize: integer;
  td: double;
  s: string;

  signed: boolean;

  tempvalue: int64;
  tempsvalue: single;
  tempdvalue: double;
begin
  signed := False;
  s := copy(trim(scanvalue1), 1, 1);
  if s = '-' then signed := True;

  s := copy(trim(scanvalue2), 1, 1);
  if s = '-' then signed := True;

  Value := 0;
  dvalue := 0;
  maxfound := buffersize;
  {$ifdef customtypeimplemented}
  if variableType = vt_custom then
  begin
    if customtype.bytesize > 16 then
    begin
      maxfound := (buffersize * 16) div customtype.bytesize;
      if maxfound <= 0 then maxfound := 1;
    end;
  end
  else
  if (variableType = vt_all) and (vt_custom in scan_all_types) then
  begin
    i := max(8, max_custom_type_size);
    if i > 16 then
    begin
      maxfound := (buffersize * 16) div i;
      if maxfound <= 0 then maxfound := 1;
    end;

  end;
  {$ENDIF}

  foundbuffersize := 0;

  float_settings := DefaultFormatSettings;

  if variableType = vt_grouped then
  begin
    groupdata := t_group_data.Create(scanvalue1, self);
    groupdata.floatscan_without_exponents := floatscan_without_exponents;
  end
  else
  if scan_option in [so_custom, so_exact_value, so_value_between, so_bigger_than, so_smaller_than,
    so_decreased_value_by, so_increased_value_by] then
  begin
    if scanvalue1 = '' then raise Exception.Create(rs_please_fill_something_in);

    if (not lua_formula) and (variableType in
      [vt_byte, vt_word, vt_dword, vtQword, vt_all, vt_custom]) and
      ((variableType <> vt_custom) or (not customType.script_uses_string)) then
    begin

      scanvalue1 := trim(scanvalue1);
      scanvalue2 := trim(scanvalue2);
      try
        if hexadecimal then
          Value := StrToQWord('$' + scanvalue1)
        else
          Value := str_to_q_word_ex(scanvalue1);

      except
        if (variableType = vt_all) or (percentage) then
        begin
          try
            dvalue := strtofloat(scanvalue1, float_settings);
          except
            if float_settings.DecimalSeparator = ',' then
              float_settings.DecimalSeparator := '.'
            else
              float_settings.DecimalSeparator := ',';

            try
              dvalue := strtofloat(scanvalue1, float_settings);
            except
              {$IFNDEF jni}
              try
                dvalue := lua_strtofloat(scanvalue1);
              except
        {$ENDIF}
                raise Exception.Create(Format(rs_is_not_a_valid_value, [scanvalue1]));
              {$IFNDEF jni}
              end;
        {$ENDIF}

            end;
          end;
          Value := trunc(dvalue);

        end else
        begin
          {$IFNDEF jni}
          try
            Value := lua_strtoint(scanvalue1);
          except
        {$ENDIF}
            raise Exception.Create(Format(rs_is_an_invalid_value, [scanvalue1]));
          {$IFNDEF jni}
          end;
        {$ENDIF}
        end;
      end;

      if scan_option = so_value_between then
      begin
        try
          if hexadecimal then
            value2 := StrToQWord('$' + scanvalue2)
          else
            value2 := str_to_q_word_ex(scanvalue2);

        except
          if (variableType = vt_all) or (percentage) then
          begin
            try
              dvalue := strtofloat(scanvalue2, float_settings);
            except
              if float_settings.DecimalSeparator = ',' then
                float_settings.DecimalSeparator := '.'
              else
                float_settings.DecimalSeparator := ',';

              try
                dvalue := strtofloat(scanvalue2, float_settings);
              except
                {$IFNDEF jni}
                try
                  dvalue := lua_strtofloat(scanvalue2);
                except
        {$ENDIF}
                  raise Exception.Create(Format(rs_is_not_a_valid_value, [scanvalue2]));
                {$IFNDEF jni}
                end;
        {$ENDIF}
              end;
            end;
            value2 := trunc(dvalue);
          end
          else
          begin
            {$IFNDEF jni}
            try
              value2 := lua_strtoint(scanvalue2);
            except
        {$ENDIF}
              raise Exception.Create(Format(rs_is_an_invalid_value, [scanvalue2]));
            {$IFNDEF jni}
            end;
        {$ENDIF}

          end;
        end;
      end;
    end;

    if (not lua_formula) and (percentage or (variableType in
      [vt_single, vt_double, vt_all, vt_custom])) and ((variableType <> vt_custom) or
      (not customType.script_uses_string)) then
    begin
      try
        if hexadecimal then
          dvalue := nan
        else
          dvalue := strtofloat(scanvalue1, float_settings);
      except
        if float_settings.DecimalSeparator = ',' then
          float_settings.DecimalSeparator := '.'
        else
          float_settings.DecimalSeparator := ',';

        try
          dvalue := strtofloat(scanvalue1, float_settings);
        except
          {$IFNDEF jni}
          try
            dvalue := lua_strtofloat(scanvalue1);
          except
        {$ENDIF}
            raise Exception.Create(Format(rs_is_not_a_valid_value, [scanvalue1]));
          {$IFNDEF jni}
          end;
        {$ENDIF}
        end;
      end;

      if percentage or (scan_option = so_value_between) then
      begin
        try
          if hexadecimal then
            dvalue2 := nan
          else
            dvalue2 := strtofloat(scanvalue2, float_settings);
        except
          if float_settings.DecimalSeparator = ',' then
            float_settings.DecimalSeparator := '.'
          else
            float_settings.DecimalSeparator := ',';

          try
            dvalue2 := strtofloat(scanvalue2, float_settings);
          except
            {$IFNDEF jni}
            try
              dvalue2 := lua_strtofloat(scanvalue2);
            except
        {$ENDIF}
              raise Exception.Create(Format(rs_is_not_a_valid_value, [scanvalue2]));
            {$IFNDEF jni}
            end;
        {$ENDIF}
          end;
        end;

      end;

      if percentage then
      begin
        if dvalue > dvalue2 then
        begin

          td := dvalue;
          dvalue := dvalue2;
          dvalue2 := td;

        end;
        dvalue := dvalue / 100;
        dvalue2 := dvalue2 / 100;

      end;

      svalue := dvalue;
      svalue2 := dvalue2;

      if (pos('E', uppercase(scanvalue1)) = 0) then
      begin
        floataccuracy := pos(float_settings.DecimalSeparator, scanvalue1);
        if floataccuracy > 0 then
          floataccuracy := length(scanvalue1) - floataccuracy;
      end
      else
        floataccuracy := 0;

      if (floataccuracy <> 0) and not percentage then
      begin
        svalue := RoundTo(svalue, -floataccuracy);
        svalue2 := RoundTo(svalue2, -floataccuracy);
        dvalue := RoundTo(dvalue, -floataccuracy);
        dvalue2 := RoundTo(dvalue2, -floataccuracy);
      end;

      if floataccuracy <> 0 then
      begin
        mindvalue := dvalue - (1 / (power(10, floataccuracy)));
        maxdvalue := dvalue + (1 / (power(10, floataccuracy)));
        minsvalue := svalue - (1 / (power(10, floataccuracy)));
        maxsvalue := svalue + (1 / (power(10, floataccuracy)));
      end
      else
      begin
        mindvalue := dvalue - 1;
        maxdvalue := dvalue + 1;

        minsvalue := svalue - 1;
        maxsvalue := svalue + 1;
      end;

    end;

    if (variableType = vtString) or ((variabletype = vt_custom) and
      (customtype.script_uses_string)) then
      widescanvalue1 := UTF8ToUTF16(scanvalue1);

    nibble_support := False;
    if variabletype = vt_byte_array then
    begin
      convert_string_to_bytes(trim(scanvalue1), hexadecimal, abs_arraytofind, True);
      abs_arraylength := length(abs_arraytofind);
      for i := 0 to abs_arraylength - 1 do
        if (abs_arraytofind[i] < 0) and (abs_arraytofind[i] <> -1) then
        begin
          nibble_support := True;
          break;
        end;

    end;

    if variableType = vt_byte_arrays then
    begin
      i := WordCount(scanvalue1, ['(', ')']);
      setlength(mabs, i);

      for i := 0 to length(mabs) - 1 do
      begin
        s := ExtractWord(i + 1, scanvalue1, ['(', ')']);
        convert_string_to_bytes(trim(s), hexadecimal, mabs[i].arraytofind, True);
        mabs[i].arraylength := length(mabs[i].arraytofind);
        mabs[i].found_address := 0;

        for j := 0 to mabs[i].arraylength - 1 do
          if (mabs[i].arraytofind[j] < 0) and (mabs[i].arraytofind[j] <> -1) then
          begin
            nibble_support := True;
            break;
          end;
      end;

      mabs_arraylength := length(mabs);

    end;

    if variableType = vt_binary then
    begin
      if binary_string_as_decimal then
      begin
        if hexadecimal then
        begin
          scanvalue1 := scanvalue1 + '$';
          scanvalue2 := scanvalue2 + '$';
        end;

        binary_string := parsers.inttobin(StrToInt(trim(scanvalue1)));
      end
      else
        binary_string := scanvalue1;

      andmask := '';
      bitmask := '';

      for i := 1 to length(binary_string) do
      begin
        if binary_string[i] in ['?', '*'] then
        begin
          andmask := andmask + '0';
          bitmask := bitmask + '0';
        end
        else
        if binary_string[i] in ['0', '1'] then
        begin
          andmask := andmask + '1';
          bitmask := bitmask + binary_string[i];
        end
        else
        if not (binary_string[i] in [' ', #8]) then
          raise Exception.Create(Format(rs_is_not_a_valid_notation, [binary_string]));
      end;

      self.andmask := bin_to_int(andmask);
      self.bitmask := bin_to_int(bitmask);

    end;

  end;

  flush_routine := generic_flush;

  if variableType in [vt_binary, vt_all] then
  begin
    getmem(current_address_buffer, maxfound * sizeof(t_bit_address));
    getmem(secondary_address_buffer, maxfound * sizeof(t_bit_address));
  end
  else
  if variabletype = vt_grouped then
  begin
    getmem(current_address_buffer, maxfound *
      (sizeof(ptruint) + sizeof(dword) * groupdata.groupdatalength));
    getmem(secondary_address_buffer, maxfound *
      (sizeof(ptruint) + sizeof(dword) * 1 + groupdata.groupdatalength));
  end
  else
  begin
    getmem(current_address_buffer, maxfound * sizeof(ptruint));
    getmem(secondary_address_buffer, maxfound * sizeof(ptruint));
  end;

  if compare_to_saved_scan then
  begin
    savedscanhandler := t_saved_scan_handler.Create(scandir, saved_scan_name);
  end;

  if (scan_option in [so_increased_value_by, so_decreased_value_by]) and
    (Value = 0) and (dvalue = 0) then
    scan_option := so_unchanged;

  if scan_option = so_value_between then
  begin
    if signed and (Value > value2) then
    begin
      tempvalue := Value;
      Value := value2;
      value2 := tempvalue;
    end
    else
    if (not signed) and (uint64(Value) > uint64(value2)) then
    begin
      tempvalue := Value;
      Value := value2;
      value2 := tempvalue;
    end;

    if svalue > svalue2 then
    begin
      tempsvalue := svalue;
      svalue := svalue2;
      svalue2 := tempsvalue;
    end;

    if dvalue > dvalue2 then
    begin
      tempdvalue := dvalue;
      dvalue := dvalue2;
      dvalue2 := tempdvalue;
    end;
  end;

  case variableType of
    vt_byte:
    begin
      FoundBufferSize := buffersize * 1;
      store_result_routine := byte_save_result;

      case scan_option of
        so_forgot: check_routine := Unknown;
        so_exact_value: if lua_formula then
            check_routine := byte_lua_formula
          else
            check_routine := byte_exact;
        so_value_between: if percentage then
            check_routine := byte_between_percentage
          else
          begin
            if signed then
              check_routine := signed_byte_between
            else
              check_routine := byte_between;
          end;
        so_bigger_than: check_routine := byte_bigger_than;
        so_smaller_than: check_routine := byte_smaller_than;
        so_increased_value: check_routine := byte_increased_value;
        so_increased_value_by: if percentage then
            check_routine := byte_increased_value_by_percentage
          else
            check_routine := byte_increased_value_by;
        so_decreased_value: check_routine := byte_decreased_value;
        so_decreased_value_by: if percentage then
            check_routine := byte_decreased_value_by_percentage
          else
            check_routine := byte_decreased_value_by;
        so_changed: check_routine := byte_changed;
        so_unchanged: check_routine := byte_un_changed;
      end;
    end;

    vt_word:
    begin
      FoundBufferSize := buffersize * 2;
      store_result_routine := word_save_result;

      case scan_option of
        so_forgot: check_routine := Unknown;
        so_exact_value: if lua_formula then
            check_routine := word_lua_formula
          else
            check_routine := word_exact;
        so_value_between: if percentage then
            check_routine := word_between_percentage
          else
          begin
            if signed then
              check_routine := signed_word_between
            else
              check_routine := word_between;
          end;
        so_bigger_than: check_routine := word_bigger_than;
        so_smaller_than: check_routine := word_smaller_than;
        so_increased_value: check_routine := word_increased_value;
        so_increased_value_by: if percentage then
            check_routine := word_increased_value_by_percentage
          else
            check_routine := word_increased_value_by;
        so_decreased_value: check_routine := word_decreased_value;
        so_decreased_value_by: if percentage then
            check_routine := word_decreased_value_by_percentage
          else
            check_routine := word_decreased_value_by;
        so_changed: check_routine := word_changed;
        so_unchanged: check_routine := word_un_changed;
      end;
    end;

    vt_dword:
    begin

      FoundBufferSize := buffersize * 4;
      store_result_routine := d_word_save_result;

      case scan_option of
        so_forgot: check_routine := Unknown;
        so_exact_value: if lua_formula then
            check_routine := d_word_lua_formula
          else
            check_routine := d_word_exact;
        so_value_between: if percentage then
            check_routine := d_word_between_percentage
          else
          begin
            if signed then
              check_routine := signed_d_word_between
            else
              check_routine := d_word_between;
          end;
        so_bigger_than: check_routine := d_word_bigger_than;
        so_smaller_than: check_routine := d_word_smaller_than;
        so_increased_value: check_routine := d_word_increased_value;
        so_increased_value_by: if percentage then
            check_routine := d_word_increased_value_by_percentage
          else
            check_routine := d_word_increased_value_by;
        so_decreased_value: check_routine := d_word_decreased_value;
        so_decreased_value_by: if percentage then
            check_routine := d_word_decreased_value_by_percentage
          else
            check_routine := d_word_decreased_value_by;
        so_changed: check_routine := d_word_changed;
        so_unchanged: check_routine := dword_un_changed;
      end;

    end;

    vtQWord:
    begin
      FoundBufferSize := buffersize * 8;
      store_result_routine := q_word_save_result;

      case scan_option of
        so_forgot: check_routine := Unknown;
        so_exact_value: if lua_formula then
            check_routine := q_word_lua_formula
          else
            check_routine := q_word_exact;
        so_value_between: if percentage then
            check_routine := q_word_between_percentage
          else
          begin
            if signed then
              check_routine := signed_q_word_between
            else
              check_routine := q_word_between;
          end;
        so_bigger_than: check_routine := q_word_bigger_than;
        so_smaller_than: check_routine := q_word_smaller_than;
        so_increased_value: check_routine := q_word_increased_value;
        so_increased_value_by: if percentage then
            check_routine := q_word_increased_value_by_percentage
          else
            check_routine := q_word_increased_value_by;
        so_decreased_value: check_routine := q_word_decreased_value;
        so_decreased_value_by: if percentage then
            check_routine := q_word_decreased_value_by_percentage
          else
            check_routine := q_word_decreased_value_by;
        so_changed: check_routine := q_word_changed;
        so_unchanged: check_routine := qword_un_changed;
      end;
    end;

    vt_single:
    begin
      FoundBufferSize := buffersize * 4;
      store_result_routine := single_save_result;

      case scan_option of
        so_forgot: check_routine := Unknown;
        so_exact_value: if lua_formula then
            check_routine := single_lua_formula
          else
            check_routine := single_exact;
        so_value_between: if percentage then
            check_routine := single_between_percentage
          else
            check_routine := single_between;
        so_bigger_than: check_routine := single_bigger_than;
        so_smaller_than: check_routine := single_smaller_than;
        so_increased_value: check_routine := single_increased_value;
        so_increased_value_by: if percentage then
            check_routine := single_increased_value_by_percentage
          else
            check_routine := single_increased_value_by;

        so_decreased_value: check_routine := single_decreased_value;
        so_decreased_value_by: if percentage then
            check_routine := single_decreased_value_by_percentage
          else
            check_routine := single_decreased_value_by;
        so_changed: check_routine := single_changed;
        so_unchanged: check_routine := single_un_changed;
      end;
    end;

    vt_double:
    begin
      FoundBufferSize := buffersize * 8;
      store_result_routine := double_save_result;

      case scan_option of
        so_forgot: check_routine := Unknown;
        so_exact_value: if lua_formula then
            check_routine := double_lua_formula
          else
            check_routine := double_exact;
        so_value_between: if percentage then
            check_routine := double_between_percentage
          else
            check_routine := double_between;
        so_bigger_than: check_routine := double_bigger_than;
        so_smaller_than: check_routine := double_smaller_than;
        so_increased_value: check_routine := double_increased_value;
        so_increased_value_by: if percentage then
            check_routine := double_increased_value_by_percentage
          else
            check_routine := double_increased_value_by;
        so_decreased_value: check_routine := double_decreased_value;
        so_decreased_value_by: if percentage then
            check_routine := double_decreased_value_by_percentage
          else
            check_routine := double_decreased_value_by;
        so_changed: check_routine := double_changed;
        so_unchanged: check_routine := double_un_changed;
      end;
    end;

    vt_byte_array, vt_byte_arrays:
    begin
      if nibble_support then
        check_routine := array_of_byte_exact_nibble_wildcard_support
      else
        check_routine := array_of_byte_exact;

      flush_routine := string_flush;

      store_result_routine := array_of_byte_save_result;
      FoundBufferSize := 0;
    end;

    vt_binary:
    begin
      check_routine := binary_exact;
      store_result_routine := binary_save_result;
      flush_routine := binary_flush;
    end;

    vtString:
    begin
      FoundBufferSize := 0;

      if not casesensitive then
      begin
        scanvalue1 := uppercase(scanvalue1);
        widescanvalue1 := uppercase(widescanvalue1);
      end;

      flush_routine := string_flush;

      case scan_option of
        so_exact_value:
        begin
          if casesensitive and unicode then check_routine := case_sensitive_unicode_string_exact;
          if casesensitive and not unicode then check_routine := case_sensitive_ansi_string_exact;
          if not casesensitive and unicode then
            check_routine := case_insensitive_unicode_string_exact;
          if not casesensitive and not unicode then
            check_routine := case_insensitive_ansi_string_exact;
        end;

      end;

      store_result_routine := array_of_byte_save_result;
    end;

    vt_all:
    begin

      variablesize := 8;
      {$ifdef customtypeimplemented}
      if all_custom then
      begin
        customtypecount := custom_types.Count;
        setlength(customtypesmatch, customtypecount);
        for i := 0 to custom_types.Count - 1 do
          variablesize := max(variablesize, t_custom_type(custom_types[i]).bytesize);
      end;
      {$ENDIF}

      fastscanalignsize := 1;

      FoundBufferSize := maxfound * variablesize;
      store_result_routine := all_save_result;
      flush_routine := all_flush;
      case scan_option of
        so_forgot: check_routine := all_unknown;
        so_exact_value: if lua_formula then
            check_routine := all_lua_formula
          else
            check_routine := all_exact;
        so_value_between: if percentage then
            check_routine := all_between_percentage
          else
          begin
            if signed then
              check_routine := signed_all_between
            else
              check_routine := all_between;
          end;
        so_bigger_than: check_routine := all_bigger_than;
        so_smaller_than: check_routine := all_smaller_than;
        so_increased_value: check_routine := all_increased_value;
        so_increased_value_by: if percentage then
            check_routine := all_increased_value_by_percentage
          else
            check_routine := all_increased_value_by;
        so_decreased_value: check_routine := all_decreased_value;
        so_decreased_value_by: if percentage then
            check_routine := all_decreased_value_by_percentage
          else
            check_routine := all_decreased_value_by;
        so_changed: check_routine := allChanged;
        so_unchanged: check_routine := all_unchanged;
      end;
    end;

    {$ifdef customtypeimplemented}
    vt_custom:
    begin
      FoundBufferSize := maxfound * customtype.bytesize;

      if FoundBufferSize > 16 * 1024 * 1024 then
        foundbuffersize := 16 * 1024 * 1024;

      store_result_routine := generic_save_result;

      if customType.script_uses_string then
      begin
        case scan_option of
          so_exact_value:
          begin
            if casesensitive then check_routine := custom_case_sensitive_ansi_string_exact;
            if not casesensitive then check_routine := custom_case_insensitive_ansi_string_exact;
          end;
        end;
      end
      else
      if customType.script_uses_float then
      begin
        case scan_option of
          so_forgot: check_routine := Unknown;
          so_exact_value: if lua_formula then
              check_routine := custom_float_exact
            else
              check_routine := custom_float_exact;
          so_value_between: if percentage then
              check_routine := custom_float_between_percentage
            else
              check_routine := custom_float_between;
          so_bigger_than: check_routine := custom_float_bigger_than;
          so_smaller_than: check_routine := custom_float_smaller_than;
          so_increased_value: check_routine := custom_float_increased_value;
          so_increased_value_by: if percentage then
              check_routine := custom_float_increased_value_by_percentage
            else
              check_routine := custom_float_increased_value_by;
          so_decreased_value: check_routine := custom_float_decreased_value;
          so_decreased_value_by: if percentage then
              check_routine := custom_float_decreased_value_by_percentage
            else
              check_routine := custom_float_decreased_value_by;
          so_changed: check_routine := custom_float_changed;
          so_unchanged: check_routine := custom_float_un_changed;
        end;
      end
      else
      begin
        case scan_option of
          so_forgot: check_routine := Unknown;
          so_exact_value: if lua_formula then
              check_routine := custom_lua_formula
            else
              check_routine := custom_exact;
          so_value_between: if percentage then
              check_routine := custom_between_percentage
            else
            begin
              if signed then
                check_routine := signed_custom_between
              else
                check_routine := custom_between;
            end;
          so_bigger_than: check_routine := custom_bigger_than;
          so_smaller_than: check_routine := custom_smaller_than;
          so_increased_value: check_routine := custom_increased_value;
          so_increased_value_by: if percentage then
              check_routine := custom_increased_value_by_percentage
            else
              check_routine := custom_increased_value_by;
          so_decreased_value: check_routine := custom_decreased_value;
          so_decreased_value_by: if percentage then
              check_routine := custom_decreased_value_by_percentage
            else
              check_routine := custom_decreased_value_by;
          so_changed: check_routine := custom_changed;
          so_unchanged: check_routine := custom_un_changed;
        end;
      end;
    end;
    {$ENDIF}

    vt_grouped:
    begin
      if groupdata.out_of_order then
        check_routine := groupdata.compareblock_outoforder
      else
        check_routine := groupdata.compareblock;

      fastscanmethod := fsm_aligned;
      fastscanalignsize := groupdata.alignsize;

      store_result_routine := group_save_result;
      flush_routine := group_flush;

      FoundBufferSize := 0;

      variablesize := groupdata.blocksize;

      if scannernr = 0 then
        address_file.WriteBuffer(groupdata.groupdatalength, sizeof(groupdata.groupdatalength));

    end;

  end;

  getmem(current_found_buffer, FoundBufferSize);
  getmem(secondary_found_buffer, FoundBufferSize);

  if lua_formula then
  begin
    if new_lua_state then
      l := luaL_newstate
    else
      l := lua_vm;

    i := luaL_loadstring(L, PChar('return function(value,previousvalue) return (' +
      scanvalue1 + ') end'));
    if i = 0 then
    begin
      if not lua_isfunction(L, -1) then
        raise Exception.Create('Invalid formula ( ' + Lua_ToString(L, -1) + ')');

      if lua_pcall(L, 0, 1, 0) <> 0 then
        raise Exception.Create('Invalid formula ( ' + Lua_ToString(L, -1) + ')');

      if not lua_isfunction(L, -1) then
        raise Exception.Create('Invalid formula ( ' + Lua_ToString(L, -1) + ')');
    end
    else
    begin
      if i = LUA_ERRSYNTAX then
        raise Exception.Create('Invalid formula Syntax Error: ' + Lua_ToString(L, -1))
      else
        raise Exception.Create('Invalid formula Unknown ' + Lua_ToString(L, -1));

    end;
  end;
end;

procedure t_scanner.next_next_scan;
var
  old_address_file: TFileStream;
  old_memory_file: TFileStream;
  i: qword;
  j: integer;
  stopindex: qword;
  chunksize: integer;

  oldaddresses: array of PtrUint;
  oldaddressesb: array of t_bit_address;
  oldaddresses_group: PByteArray;
  oldmemory: pointer;
  group_element_size: integer;
begin
  lastpart := 200;
  if startentry > stopentry then
    exit;

  oldaddresses_group := nil;

  configurescanroutine;
  old_address_file := nil;
  old_memory_file := nil;
  oldmemory := nil;
  try

    old_address_file := TFileStream.Create(scandir + 'ADDRESSES.TMP', fmOpenRead or fmShareDenyNone);
    old_memory_file := TFileStream.Create(scandir + 'MEMORY.TMP', fmOpenRead or fmShareDenyNone);

    stopindex := stopentry - startentry;

    if self.variableType in [vt_binary, vt_all] then
    begin
      setlength(oldaddressesb, buffersize);
      old_address_file.seek(7 + sizeof(t_bit_address) * startentry, soFromBeginning);
      if self.variableType = vt_all then
      begin
        oldmemory := virtualAlloc(nil, buffersize * variablesize, MEM_COMMIT or
          MEM_RESERVE or MEM_TOP_DOWN, PAGE_READWRITE);
        if oldmemory = nil then raise Exception.Create(
            Format(rs_error_allocating_bytes_for_the_old_results,
            [IntToStr(buffersize * variablesize), IntToStr(buffersize), IntToStr(variablesize)]));
      end;

      old_memory_file.seek(variablesize * startentry, soFromBeginning);
    end
    else
    if self.variableType = vt_grouped then
    begin
      setlength(oldaddresses, buffersize);

      group_element_size := (sizeof(ptruint) + sizeof(dword) * PreviousOffsetCount);
      getmem(oldaddresses_group, buffersize * group_element_size);

      old_address_file.seek(7 + sizeof(dword) + startentry * group_element_size, soFromBeginning);
    end
    else
    begin
      setlength(oldaddresses, buffersize);
      oldmemory := virtualAlloc(nil, buffersize * variablesize, MEM_COMMIT or
        MEM_RESERVE or MEM_TOP_DOWN, PAGE_READWRITE);
      if oldmemory = nil then raise Exception.Create(
          Format(rs_error_allocating_bytes_for_the_old_results,
          [IntToStr(buffersize * variablesize), IntToStr(buffersize), IntToStr(variablesize)]));

      old_address_file.seek(7 + sizeof(ptruint) * startentry, soFromBeginning);
      if not (self.variableType in [vtString, vt_byte_array, vt_byte_arrays]) then
        old_memory_file.seek(variablesize * startentry, soFromBeginning);
    end;

    i := 0;
    while i <= stopindex do
    begin
      chunksize := stopindex - i + 1;
      if chunksize > buffersize then
        chunksize := buffersize;

      case variabletype of
        vt_binary:
        begin
          old_address_file.ReadBuffer(oldaddressesb[0], chunksize * sizeof(t_bit_address));
          nextnextscanmembinary(@oldaddressesb[0], chunksize);
        end;

        vt_all:
        begin
          old_address_file.ReadBuffer(oldaddressesb[0], chunksize * sizeof(t_bit_address));

          if not compare_to_saved_scan then
            old_memory_file.ReadBuffer(oldmemory^, chunksize * variablesize);

          nextnextscanmem_all(@oldaddressesb[0], oldmemory, chunksize);
        end;

        else
        begin

          if variableType = vt_grouped then
          begin
            old_address_file.ReadBuffer(oldaddresses_group[0], chunksize * group_element_size);
            for j := 0 to chunksize - 1 do
              oldAddresses[j] := p_group_address(@oldaddresses_group[j * group_element_size]).address;
          end
          else
          begin
            old_address_file.ReadBuffer(oldaddresses[0], chunksize * sizeof(ptruint));

            if not compare_to_saved_scan then
            begin
              if not (self.variableType in [vtString, vt_byte_array, vt_byte_arrays]) then
                old_memory_file.ReadBuffer(oldmemory^, chunksize * variablesize);
            end;
          end;

          nextnextscanmem(@oldaddresses[0], oldmemory, chunksize);
        end;
      end;

      Inc(i, chunksize);
    end;

    lastpart := 297;
    flush_routine;
  finally
    if old_address_file <> nil then old_address_file.Free;
    if old_memory_file <> nil then old_memory_file.Free;
    if oldmemory <> nil then virtualfree(oldmemory, 0, MEM_RELEASE);

    if oldaddresses_group <> nil then
    begin
      freememandnil(oldaddresses_group);
      oldaddresses_group := nil;
    end;
  end;
end;

procedure t_scanner.first_next_scan;
var
  i: integer;
  size: dword;
  current_base: PtrUint;
  startregion: integer;
  stopregion: integer;
  memorybuffer: ^byte;
  oldbuffer: ^byte;
  toread: qword;
  actualread: ptrUint;
  phandle: thandle;
begin
  lastpart := 300;
  phandle := processhandle;
  startregion := _startregion;
  stopregion := _stopregion;

  memorybuffer := virtualAlloc(nil, maxregionsize + variablesize, MEM_COMMIT or
    MEM_RESERVE or MEM_TOP_DOWN, PAGE_READWRITE);
  if memorybuffer = nil then raise Exception.Create('Failure allocating memory (' +
      IntToStr(maxregionsize + variablesize) + ' bytes)');

  lastpart := 301;
  try
    configurescanroutine;

    for i := startregion to stopregion do
    begin
      if terminated or OwningScanController.Terminated then exit;
      if i = startregion then
      begin
        current_base := startaddress;
        toread := OwningScanController.mem_region[i].MemorySize -
          (startaddress - OwningScanController.mem_region[i].BaseAddress);

        oldbuffer := OwningScanController.mem_region[i].startaddress;
        Inc(oldbuffer, startaddress - OwningScanController.mem_region[i].BaseAddress);
      end
      else
      begin
        current_base := OwningScanController.mem_region[i].BaseAddress;
        toread := OwningScanController.mem_region[i].MemorySize;

        oldbuffer := OwningScanController.mem_region[i].startaddress;
      end;

      if (i = stopregion) and ((current_base + toread) > stop_address) then
        toread := stop_address - current_base;

      if (current_base + toread) < (OwningScanController.mem_region[i].BaseAddress +
        OwningScanController.mem_region[i].MemorySize - variablesize) then
        Inc(toread, variablesize - 1);

      repeat
        size := toread;
        if (size > buffersize) then size := buffersize;

        actualread := 0;

        if size < toread then
          ReadProcessMemory(phandle, pointer(current_base), memorybuffer, size +
            variablesize - 1, actualread)
        else
          ReadProcessMemory(phandle, pointer(current_base), memorybuffer, size, actualread);

        lastpart := 302;

        first_next_scanmem(current_base, memorybuffer, oldbuffer, actualread);

        lastpart := 398;

        Inc(scanned, size);
        Dec(toread, size);
        Inc(oldbuffer, size);
        Inc(current_base, size);

      until toread = 0;

    end;
    flush_routine;

    lastpart := 399;
  finally
    if memorybuffer <> nil then
      virtualfree(memorybuffer, 0, MEM_RELEASE);

  end;
end;

procedure t_scanner.first_scan;
var
  i: integer;
  x: ptruint;

  current_base: ptruint;
  size, _size: qword;
  actualread: ptrUint;
  previous_actual_read: ptruint;
  memorybuffer: ^byte;
  toread: qword;
  startregion: integer;
  stopregion: integer;
  phandle: thandle;

  can_overlap: boolean;
begin
  lastpart := 100;
  phandle := processhandle;

  try

    startregion := _startregion;
    stopregion := _stopregion;

    if scan_option <> so_unknown_value then
    begin
      memorybuffer := virtualAlloc(nil, maxregionsize + variablesize + 16, MEM_COMMIT or
        MEM_RESERVE or MEM_TOP_DOWN, PAGE_READWRITE);

      configurescanroutine;
    end
    else
    begin
      {$ifdef lowmemoryusage}
      previousmemoryfile:=Tfilestream.create(scandir+'MEMORY.TMP', fmOpenWrite or fmShareDenyNone);

      memorybuffer:=virtualAlloc(nil,maxregionsize,MEM_COMMIT or MEM_RESERVE or MEM_TOP_DOWN	, PAGE_READWRITE);
{$else}
      memorybuffer := pointer(PtrUint(OwningScanController.owning_mem_scan.previous_memory_buffer) +
        PtrUint(OwningScanController.mem_region[startregion].startaddress) +
        (startaddress - OwningScanController.mem_region[startregion].BaseAddress));
      {$endif}
      variablesize := 1;
    end;

    lastpart := 101;

    setlength(memregions, 16);

    for i := startregion to stopregion do
    begin
      can_overlap := False;

      if terminated or OwningScanController.Terminated then exit;

      if i = startregion then
      begin
        current_base := startaddress;
        toread := OwningScanController.mem_region[i].MemorySize -
          (startaddress - OwningScanController.mem_region[i].BaseAddress);
      end
      else
      begin
        current_base := OwningScanController.mem_region[i].BaseAddress;
        toread := OwningScanController.mem_region[i].MemorySize;

        if ((i + 1) < OwningScanController.mem_region_pos - 1) and
          (current_base + toread = OwningScanController.mem_region[i + 1].BaseAddress) then
          can_overlap := (scan_option <> so_unknown_value);
      end;

      if (i = stopregion) and ((current_base + toread) > stop_address) then
        toread := stop_address - current_base;

      lastpart := 102;

      repeat
        size := toread;

        if (size > buffersize) then
        begin
          size := buffersize;
          can_overlap := (scan_option <> so_unknown_value);
        end;

        actualread := 0;

        if can_overlap then
          _size := size + (variablesize - 1)
        else
          _size := size;

        ReadProcessMemory(phandle, pointer(current_base), memorybuffer, _size, actualread);

        if (actualread <> _size) then
        begin
          if can_overlap then
          begin
            _size := size;
            previous_actual_read := actualread;
            actualread := 0;
            ReadProcessMemory(phandle, pointer(current_base + previous_actual_read),
              pointer(ptruint(memorybuffer) + previous_actual_read), _size - previous_actual_read, actualread);

            Inc(actualread, previous_actual_read);
          end;
        end;

        if actualread > _size then actualread := _size;

        if scan_option = so_unknown_value then
        begin

          memregions[mem_region_pos].BaseAddress := current_base;
          memregions[mem_region_pos].MemorySize := actualread;

          {$ifdef lowmemoryusage}
          x:=PtrUint(OwningScanController.mem_region[i].startaddress)+(current_base-OwningScanController.mem_region[i].BaseAddress);
          previousmemoryfile.Position:=x;

          memregions[mem_region_pos].startaddress:=pointer(previousmemoryfile.Position);

          previousmemoryfile.WriteBuffer(memorybuffer^, actualread);

{$else}
          memregions[mem_region_pos].startaddress := memorybuffer;
          Inc(memorybuffer, size);
        {$endif}

          Inc(mem_region_pos);
          if (mem_region_pos mod 16) = 0 then
            setlength(memregions, length(memregions) + 16);
        end
        else
        begin

          lastpart := 1021;
          first_scanmem(current_base, memorybuffer, actualread);
          lastpart := 1022;

        end;

        current_base := current_base + size;

        Inc(scanned, size);

        Dec(toread, size);

        if (OnlyOne and (found > 0)) then exit;

      until terminated or (toread <= 0);
    end;

    lastpart := 103;

    if (scan_option <> so_unknown_value) then flush_routine;
    lastpart := 104;
  finally
    {$ifdef LOWMEMORYUSAGE}
    if previousmemoryfile<>nil then
      freeandnil(previousmemoryfile);

    if memorybuffer<>nil then
      virtualfree(memorybuffer,0,MEM_RELEASE);
{$else}
    if (scan_option <> so_unknown_value) and (memorybuffer <> nil) then
      virtualfree(memorybuffer, 0, MEM_RELEASE);
    {$endif}
  end;
end;

procedure t_scanner.Execute;
var
  i: integer;
begin

  tthread.NameThreadForDebugging('Memscan TScanner thread ' + IntToStr(scannernr));

  try
    lastpart := 0;
    SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow,
      exUnderflow, exPrecision]);

    try
      scan_writer := TScanfilewriter.Create(self, self.OwningScanController, address_file, memory_file);
      lastpart := 1;

      if scantype = st_first_scan then first_scan;
      if scantype = st_next_scan then
      begin
        if useNextNextScan then
          next_next_scan
        else
          first_next_scan;
      end;

      if savedscanhandler <> nil then FreeAndNil(savedscanhandler);

      lastpart := 2;
      scan_writer.flush;
      lastpart := 3;

      if scan_writer.writeError then
        raise Exception.Create(Format(rs_disk_write_error, [scan_writer.errorString]));

      if OnlyOne and (address_found <> 0) then
      begin
        for i := 0 to length(OwningScanController.scanners) - 1 do
          OwningScanController.scanners[i].Terminate;
      end;

    except
      on e: Exception do
      begin
        haserror := True;
        errorstring := rs_thread + IntToStr(scannernr) + ':' + e.message + ' (' + IntToStr(lastpart) + ')';

        log('Scanner exception:' + errorstring);

        {$if lcl_fullversion < 2000000}
        DebugLn('Scanner exception:' + errorstring);
        DumpExceptionBackTrace;
        {$endif}

        OwningScanController.Terminate;

      end;
    end;

  finally
    isdone := True;
  end;

end;

destructor t_scanner.Destroy;
begin

  if groupdata <> nil then
    FreeAndNil(groupdata);

  if address_file <> nil then
  begin
    FreeAndNil(address_file);
    DeleteFile(scandir + 'ADDRESSES-' + IntToStr(ptruint(ThreadID)) + '.TMP');
  end;

  if memory_file <> nil then
  begin
    FreeAndNil(memory_file);
    DeleteFile(scandir + 'MEMORY-' + IntToStr(ptruint(ThreadID)) + '.TMP');
  end;

  if scan_writer <> nil then
    FreeAndNil(scan_writer);

  if current_found_buffer <> nil then freememandnil(current_found_buffer);
  if secondary_found_buffer <> nil then freememandnil(secondary_found_buffer);
  if current_address_buffer <> nil then freememandnil(current_address_buffer);
  if secondary_address_buffer <> nil then freememandnil(secondary_address_buffer);

  if savedscanhandler <> nil then FreeAndNil(savedscanhandler);

  if lua_formula and (L <> nil) then
  begin
    lua_pop(L, lua_gettop(L));

    if new_lua_state then
      lua_close(L);
  end;

  inherited Destroy;
end;

constructor t_scanner.Create(suspended: boolean; scandir: string);
begin
  inherited Create(True);

  self.scandir := scandir;

  AddressFilename := scandir + 'ADDRESSES-' + IntToStr(ptruint(ThreadID)) + '.TMP';
  MemoryFilename := scandir + 'MEMORY-' + IntToStr(ptruint(ThreadID)) + '.TMP';
  address_file := TFileStream.Create(AddressFilename, fmCreate or fmSharedenynone);
  memory_file := TFileStream.Create(MemoryFilename, fmCreate or fmSharedenynone);

  Priority := Globals.scanpriority;

  all_byte := vt_byte in scan_all_types;
  all_word := vt_word in scan_all_types;
  all_dword := vt_dword in scan_all_types;
  all_qword := vtQword in scan_all_types;
  all_float := vt_single in scan_all_types;
  all_double := vt_double in scan_all_types;
  all_custom := vt_custom in scan_all_types;

  if not suspended then start;
end;

procedure t_scan_controller.updategui;
var
  progress: integer;
  total_addresses_to_scan, currently_scanned, foundcount: qword;
begin
  progress := owning_mem_scan.GetProgress(total_addresses_to_scan, currently_scanned, foundcount);
  if owning_mem_scan.progressbar <> nil then
  begin
    owning_mem_scan.progressbar.Position := progress;
    {$ifdef windows}
    SetProgressValue(owning_mem_scan.progressbar.Position, owning_mem_scan.progressbar.Max);
{$endif}
  end;

  if assigned(owning_mem_scan.on_gui_update) then
    owning_mem_scan.on_gui_update(owning_mem_scan, total_addresses_to_scan, currently_scanned,
      foundcount);
end;

procedure t_scan_controller.errorpopup;
begin
  {$IFNDEF jni}
  messagedlg(errorstring, mtError, [mbOK], 0);
  {$ENDIF}
end;

procedure t_scan_controller.fill_variable_and_fast_scan_align_size;
var
  s: string;
  i, c: integer;

  g: t_groupscan_command_parser;

  pointertypes: t_pointer_types;
begin
  fast_scan := fastscanmethod <> fsm_not_aligned;

  case variableType of
    vt_byte:
    begin
      fastscanalignsize := 1;
      variablesize := 1;
    end;

    vt_word:
    begin
      fastscanalignsize := 2;
      variablesize := 2;
    end;

    vt_dword:
    begin
      fastscanalignsize := 4;
      variablesize := 4;
    end;

    vtQWord:
    begin
      fastscanalignsize := 4;
      variablesize := 8;
    end;

    vt_single:
    begin
      fastscanalignsize := 4;
      variablesize := 4;
    end;

    vt_double:
    begin
      fastscanalignsize := 4;
      variablesize := 8;
    end;

    vt_byte_array:
    begin

      if scan_option <> so_unknown_value then
        variablesize := get_bytecount_array_of_byte_string(scanvalue1)
      else
        variablesize := 1;

      fastscanalignsize := 1;

      self.owning_mem_scan.arrayLength := variablesize;
    end;

    vt_byte_arrays:
    begin
      if scan_option <> so_unknown_value then
      begin
        c := WordCount(scanvalue1, ['(', ')']);
        variablesize := 1;

        for i := 0 to c - 1 do
        begin
          s := ExtractWord(i + 1, scanvalue1, ['(', ')']);
          variablesize := max(variablesize, get_bytecount_array_of_byte_string(s));
        end;
      end
      else
        variablesize := 1;

      fastscanalignsize := 1;

      self.owning_mem_scan.arrayLength := variablesize;
    end;

    vt_binary:
    begin
      if scan_option <> so_unknown_value then
        variablesize := get_bytecount_binary_string(scanvalue1, binary_string_as_decimal)
      else
        variablesize := 1;

      fastscanalignsize := 1;

      if binary_string_as_decimal then
        s := parsers.inttobin(StrToInt(scanvalue1))
      else
        s := trim(scanvalue1);

      self.owning_mem_scan.binary_length := length(s);
    end;

    vtString:
    begin
      if scan_option <> so_unknown_value then
      begin
        variablesize := length(scanvalue1);
        if unicode then variablesize := variablesize * 2;
      end
      else
        variablesize := 1;

      fastscanalignsize := 1;

      self.owning_mem_scan.string_unicode := unicode;
      self.owning_mem_scan.stringLength := length(scanvalue1);
    end;

    vt_all:
    begin

      variablesize := 8;
      {$ifdef customtypeimplemented}
      if vt_custom in scan_all_types then
      begin
        for i := 0 to custom_types.Count - 1 do
          variablesize := max(variablesize, t_custom_type(custom_types[i]).bytesize);
      end;
      {$ENDIF}

      fastscanalignsize := 1;
    end;

    {$ifdef customtypeimplemented}
    vt_custom:
    begin
      if customtype = nil then
        raise Exception.Create(rs_ms_custom_type_is_nil);

      variablesize := customtype.bytesize;
      fastscanalignsize := 1;
    end;
    {$ENDIF}

    vt_grouped:
    begin
      g := t_groupscan_command_parser.Create(scanvalue1);

      PointerTypes := [];

      for i := 0 to length(g.elements) - 1 do
      begin
        if g.elements[i].vartype = vtPointer then
          pointertypes := pointertypes + g.elements[i].pointertypes;
      end;

      fill_pointer_lookup_trees(pointertypes);

      g.Free;

    end;

  end;

  if fast_scan then
  begin
    if (fastscanmethod = fsm_last_digits) or (fastscanalignment <> 0) then
      fastscanalignsize := fastscanalignment;
  end;

end;

type
  t_memory_region_info = record
    baseaddress: ptruint;
    size: size_t;
  end;

  p_memory_region_info = ^t_memory_region_info;

function region_compare(Item1, Item2: Pointer): integer;
var
  e1, e2: p_memory_region_info;
begin
  e1 := item1;
  e2 := item2;

  if in_range_q(e1^.baseaddress, e2^.baseaddress, e2^.baseaddress + e2^.size) or
    in_range_q(e2^.baseaddress, e1^.baseaddress, e1^.baseaddress + e1^.size) then
    exit(0);

  if e1^.baseaddress < e2^.baseaddress then exit(-1)
  else
    exit(1);
end;

procedure t_scan_controller.fill_pointer_lookup_trees(pointertypes: t_pointer_types);
var
  a: ptruint;
  mbi: TMEMORYBASICINFORMATION;
  e: p_memory_region_info;
  matching_pointer_types: t_pointer_types;
begin
  if is_executable_pointer_lookup_tree = nil then
  begin
    is_executable_pointer_lookup_tree := TAvgLvlTree.Create(@region_compare);

    a := 0;
    zeromemory(@mbi, sizeof(mbi));
    while (Virtualqueryex(processhandle, pointer(a), mbi, sizeof(mbi)) <> 0) do
    begin
      if (ptruint(mbi.BaseAddress) < a) or (qword(mbi.baseaddress) > QWORD($8000000000000000)) then
        break;

      matching_pointer_types := [];
      if (pt_executable in pointertypes) and ((mbi.State = mem_commit) and
        ((mbi.Protect = PAGE_EXECUTE) or (mbi.Protect = PAGE_EXECUTE_READ) or
        (mbi.Protect = PAGE_EXECUTE_READWRITE) or (mbi.Protect = PAGE_EXECUTE_WRITECOPY))) then
        matching_pointer_types := [pt_executable];

      if (ptDynamic in pointertypes) and ((mbi.State = mem_commit) and not
        ((mbi._type = mem_mapped) or (mbi._type = mem_image))) then
        matching_pointer_types := matching_pointer_types + [ptDynamic];

      if (ptStatic in pointertypes) and (mbi.State = mem_commit) and
        ((mbi._type = mem_mapped) or (mbi._type = mem_image)) then
        matching_pointer_types := matching_pointer_types + [ptStatic];

      if matching_pointer_types <> [] then
      begin
        getmem(e, sizeof(t_memory_region_info));
        e^.baseaddress := ptruint(mbi.BaseAddress);
        e^.size := mbi.RegionSize;

        if pt_executable in matching_pointer_types then
        begin
          if is_executable_pointer_lookup_tree = nil then
            is_executable_pointer_lookup_tree := TAvgLvlTree.Create(@region_compare);

          is_executable_pointer_lookup_tree.Add(e);
        end;

        if ptDynamic in matching_pointer_types then
        begin
          if is_dynamic_pointer_lookup_tree = nil then
            is_dynamic_pointer_lookup_tree := TAvgLvlTree.Create(@region_compare);

          is_dynamic_pointer_lookup_tree.Add(e);
        end;

        if ptStatic in matching_pointer_types then
        begin
          if is_static_pointer_lookup_tree = nil then
            is_static_pointer_lookup_tree := TAvgLvlTree.Create(@region_compare);

          is_static_pointer_lookup_tree.Add(e);
        end;
      end;

      a := PtrUint(mbi.baseaddress) + mbi.RegionSize;
    end;
  end;
end;

function t_scan_controller.is_pointer(address: ptruint; pointertypes: t_pointer_types): boolean;
var
  e: t_memory_region_info;
begin
  e.baseaddress := address;
  e.size := 4;
  Result := ((ptDynamic in pointertypes) and (is_dynamic_pointer_lookup_tree.Find(@e) <> nil)) or
    ((ptStatic in pointertypes) and (is_static_pointer_lookup_tree.Find(@e) <> nil)) or
    ((pt_executable in pointertypes) and (is_executable_pointer_lookup_tree.Find(@e) <> nil));
end;

procedure t_scan_controller.cleanup_is_pointer_lookup_tree(var lookup_tree: TAvgLvlTree);
var
  e: TAVLTreeNodeEnumerator;
  n: TAvgLvlTreeNode;
begin
  if lookup_tree <> nil then
  begin
    e := lookup_tree.GetEnumerator;

    while e.MoveNext do
    begin
      n := e.Current;
      if n <> nil then
      begin
        freemem(n.Data);
        n.Data := nil;
      end;
    end;

    freemem(e);
    freemem(lookup_tree);

  end;

  lookup_tree := nil;
end;

procedure t_scan_controller.cleanup_is_pointer_lookup_trees;
begin
  cleanup_is_pointer_lookup_tree(is_static_pointer_lookup_tree);
  cleanup_is_pointer_lookup_tree(is_dynamic_pointer_lookup_tree);
  cleanup_is_pointer_lookup_tree(is_executable_pointer_lookup_tree);
end;

procedure t_scan_controller.next_next_scan;
var
  address_file: TFileStream;
  blocksize: qword;
  i: integer;

  current_entry: qword;
  datatype: string[6];
  offset_count: integer;
begin
  offset_count := 0;

  {$ifdef customtypeimplemented}
  if (variableType = vt_custom) and (customType <> nil) and
    (customtype.custom_type_type = ctt_lua_script) then
    threadcount := 1
  else
  {$ENDIF}
    threadcount := GetCPUCount;

  if lua_formula and (not new_lua_state) then
    threadcount := 1;

  address_file := TFileStream.Create(owning_mem_scan.scanresult_folder + 'ADDRESSES.TMP', fmOpenRead or
    fmShareDenyNone);
  try
    if variableType in [vt_binary, vt_all] then
      total_addresses := (address_file.size - 7) div sizeof(t_bit_address)
    else
    if variableType = vt_grouped then
    begin
      address_file.Position := 7;
      address_file.ReadBuffer(offset_count, sizeof(offset_count));
      address_file.Position := 0;

      total_addresses := (address_file.size - 7 - sizeof(offset_count)) div
        (sizeof(ptruint) + offset_count * sizeof(dword));
    end
    else
      total_addresses := (address_file.size - 7) div sizeof(ptruint);

    begin
      blocksize := total_addresses div threadcount;

      if (blocksize = 0) and (total_addresses > 0) then blocksize := 1;

      scanners_cs.Enter;
      try
        setlength(scanners, threadcount);

        current_entry := 0;
        for i := 0 to threadcount - 1 do
        begin
          scanners[i] := t_scanner.Create(True, owning_mem_scan.scanresult_folder);
          scanners[i].scannernr := i;
          scanners[i].OwningScanController := self;

          if total_addresses > 0 then
          begin
            scanners[i].startentry := current_entry;

            if i = threadcount - 1 then
              scanners[i].stopentry := total_addresses - 1
            else
              scanners[i].stopentry := current_entry + blocksize;

            if scanners[i].stopentry >= total_addresses then
              scanners[i].stopentry := total_addresses - 1;
          end
          else
          begin
            scanners[i].startentry := 1;
            scanners[i].stopEntry := 0;

          end;

          current_entry := scanners[i].stopentry + 1;

          scanners[i].compare_to_saved_scan := compare_to_saved_scan;
          scanners[i].saved_scan_name := saved_scan_name;
          scanners[i].scanType := scanType;
          scanners[i].scan_option := scan_option;
          scanners[i].variableType := VariableType;
          scanners[i].customType := CustomType;
          scanners[i].roundingtype := roundingtype;
          scanners[i].scanValue1 := scanvalue1;
          scanners[i].scanValue2 := scanValue2;
          scanners[i].unicode := unicode;
          scanners[i].caseSensitive := caseSensitive;
          scanners[i].percentage := percentage;
          scanners[i].hexadecimal := hexadecimal;
          scanners[i].binary_string_as_decimal := binary_string_as_decimal;

          scanners[i].fastscanalignsize := fastscanalignsize;
          scanners[i].fastscanmethod := fastscanmethod;
          scanners[i].fastscandigitcount := fastscandigitcount;
          scanners[i].variablesize := variablesize;
          scanners[i].useNextNextscan := True;
          scanners[i].floatscan_without_exponents := floatscan_without_exponents;
          scanners[i].inverse_scan := inverse_scan;
          scanners[i].lua_formula := lua_formula;
          scanners[i].new_lua_state := new_lua_state;

          if variableType = vt_grouped then
            scanners[i].PreviousOffsetCount := offset_count;

          if i = 0 then
          begin
            datatype := 'NORMAL';
            scanners[i].address_file.WriteBuffer(datatype, sizeof(datatype));
          end;

        end;

      finally
        scanners_cs.leave;
      end;

      for i := 0 to length(scanners) - 1 do
        scanners[i].start;

      owning_mem_scan.found := 0;
      for i := 0 to threadcount - 1 do
      begin
        while not (terminated or scanners[i].isdone or scanners[i].Finished) do
        begin
          scanners[i].wait_till_done(25);
          if (owning_mem_scan.progressbar <> nil) or (assigned(owning_mem_scan.on_gui_update)) then
            synchronize(updategui);
        end;

        if terminated then
        begin
          scanners[i].Terminate;
          scanners[i].WaitFor;
        end;

        if scanners[i].haserror then
        begin
          haserror := True;
          errorstring := scanners[i].errorstring;
          break;
        end;

        Inc(owning_mem_scan.found, scanners[i].totalfound);
      end;

      if (owning_mem_scan.progressbar <> nil) or (assigned(owning_mem_scan.on_gui_update)) then
        synchronize(updategui);

      if haserror then
      begin
        exit;
      end;

    end;

  finally
    address_file.Free;
  end;

  savescannerresults := True;

end;

procedure t_scan_controller.first_next_scan;
var

  i, j: integer;
  total_process_memory_size: qword;
  blocksize: qword;
  leftfromprevious: qword;
  offsetincurrentregion: PtrUint;

  currentblocksize: qword;
  datatype: string[6];
begin
  threadcount := GetCPUCount;
  {$ifdef customtypeimplemented}
  if (variableType = vt_custom) and (customType <> nil) and
    (customtype.custom_type_type = ctt_lua_script) then
    threadcount := 1;
  {$ENDIF}

  if lua_formula then
    threadcount := 1;

  total_process_memory_size := 0;

  mem_region := owning_mem_scan.mem_region;
  mem_region_pos := owning_mem_scan.mem_region_pos;

  {$ifdef LOWMEMORYUSAGE}
  if not compare_to_saved_scan then
  begin
    compare_to_saved_scan:=true;
    saved_scan_name:='First';
  end;
{$endif}

  for i := 0 to mem_region_pos do
    Inc(total_process_memory_size, mem_region[i].MemorySize);

  total_addresses := total_process_memory_size;

  Blocksize := total_process_memory_size div threadcount;
  Blocksize := blocksize - (blocksize mod 4096);

  scanners_cs.Enter;
  try
    setlength(scanners, threadcount);
    j := 0;
    leftfromprevious := 0;
    offsetincurrentregion := 0;

    for i := 0 to threadcount - 1 do
    begin
      scanners[i] := t_scanner.Create(True, owning_mem_scan.scanresult_folder);
      scanners[i].scannernr := i;
      scanners[i].OwningScanController := self;

      scanners[i]._startregion := j;
      scanners[i].startaddress := mem_region[j].BaseAddress + offsetincurrentregion;

      scanners[i].maxregionsize := 0;

      if i = (threadcount - 1) then
      begin
        scanners[i].stop_address := stop_address;
        scanners[i]._stopregion := mem_region_pos - 1;

        while j < mem_region_pos do
        begin
          if scanners[i].maxregionsize < mem_region[j].MemorySize then
            scanners[i].maxregionsize := mem_region[j].MemorySize;

          Inc(j);
        end;

      end
      else
      begin
        currentblocksize := 0;
        Inc(currentblocksize, mem_region[j].MemorySize - offsetincurrentregion);
        Inc(j);

        scanners[i].maxregionsize := currentblocksize;

        while (currentblocksize < blocksize) and (j < mem_region_pos) do
        begin
          if scanners[i].maxregionsize < mem_region[j].MemorySize then
            scanners[i].maxregionsize := mem_region[j].MemorySize;

          Inc(currentblocksize, mem_region[j].MemorySize);
          Inc(j);
        end;
        Dec(j);

        if scanners[i].maxregionsize = 0 then
          scanners[i].maxregionsize := mem_region[j].MemorySize;

        scanners[i]._stopregion := j;
        scanners[i].stop_address := mem_region[j].BaseAddress + mem_region[j].MemorySize;

        leftfromprevious := currentblocksize - blocksize;
        Dec(scanners[i].stop_address, leftfromprevious);

        if leftfromprevious = 0 then
        begin
          Inc(j);
          offsetincurrentregion := 0;
        end else
          offsetincurrentregion := mem_region[j].MemorySize - leftfromprevious;

      end;

      if scanners[i].maxregionsize > buffersize then
        scanners[i].maxregionsize := buffersize;

      scanners[i].compare_to_saved_scan := compare_to_saved_scan;
      scanners[i].saved_scan_name := saved_scan_name;

      scanners[i].scanType := scanType;
      scanners[i].scan_option := scan_option;
      scanners[i].variableType := VariableType;
      scanners[i].customType := CustomType;
      scanners[i].roundingtype := roundingtype;
      scanners[i].scanValue1 := scanvalue1;
      scanners[i].scanValue2 := scanValue2;
      scanners[i].unicode := unicode;
      scanners[i].caseSensitive := caseSensitive;
      scanners[i].percentage := percentage;
      scanners[i].hexadecimal := hexadecimal;
      scanners[i].binary_string_as_decimal := binary_string_as_decimal;

      scanners[i].fastscanalignsize := fastscanalignsize;
      scanners[i].fastscanmethod := fastscanmethod;
      scanners[i].fastscandigitcount := fastscandigitcount;
      scanners[i].variablesize := variablesize;
      scanners[i].useNextNextscan := False;
      scanners[i].floatscan_without_exponents := floatscan_without_exponents;
      scanners[i].inverse_scan := inverse_scan;
      scanners[i].lua_formula := lua_formula;
      scanners[i].new_lua_state := new_lua_state;

      if i = 0 then
      begin
        datatype := 'NORMAL';
        scanners[i].address_file.WriteBuffer(datatype, sizeof(datatype));
      end;

    end;
  finally
    scanners_cs.Leave;
  end;

  for i := 0 to length(scanners) - 1 do
    scanners[i].start;

  savescannerresults := True;

  owning_mem_scan.found := 0;
  for i := 0 to threadcount - 1 do
  begin
    while not (terminated or scanners[i].isdone or scanners[i].Finished) do
    begin
      scanners[i].wait_till_done(25);
      if (owning_mem_scan.progressbar <> nil) or (assigned(owning_mem_scan.on_gui_update)) then
        synchronize(updategui);
    end;

    if terminated then
    begin
      scanners[i].Terminate;
      scanners[i].WaitFor;
    end;

    if scanners[i].haserror then
    begin
      haserror := True;
      errorstring := scanners[i].errorstring;
      break;
    end;

    Inc(owning_mem_scan.found, scanners[i].totalfound);
  end;

  if (owning_mem_scan.progressbar <> nil) or (assigned(owning_mem_scan.on_gui_update)) then
    synchronize(updategui);

  if haserror then
  begin
    synchronize(errorpopup);
    exit;
  end;

  {$ifndef LOWMEMORYUSAGE}
  if owning_mem_scan.previous_memory_buffer <> nil then
  begin
    virtualfree(owning_mem_scan.previous_memory_buffer, 0, MEM_RELEASE);
    owning_mem_scan.previous_memory_buffer := nil;
  end;
  {$endif}

end;

procedure t_scan_controller.next_scan;
begin
  if owning_mem_scan.last_scan_was_region_scan then
    first_next_scan
  else
    next_next_scan;
end;

function vqevalidcachecompare(Item1, Item2: Pointer): integer;
begin
  if InRangeX(tvqe_valid_cache_entry(Item1).address, tvqe_valid_cache_entry(Item2).address,
    tvqe_valid_cache_entry(Item2).address + tvqe_valid_cache_entry(Item2).size - 1) then
    exit(0)
  else
    Result := CompareValue(tvqe_valid_cache_entry(Item1).address,
      tvqe_valid_cache_entry(Item2).address);
end;

function tvqe_valid_cache_entry.containsaddress(a: ptruint): boolean;
begin
  Result := (a >= address) and (a < address + size);
end;

function t_scan_controller.is_validregion(address: ptruint): boolean;
var
  mbi: TMemoryBasicInformation;
  isWritable, is_executable, is_copy_on_write: boolean;

  e: tvqe_valid_cache_entry;
  n: TAVLTreeNode;
begin
  Result := False;

  if address < startaddress then exit(False);
  if address > stop_address then exit(False);

  if (vqecache_lastregion <> nil) and (vqecache_lastregion.containsaddress(address)) then
    exit(vqecache_lastregion.valid);

  e := tvqe_valid_cache_entry.Create;
  e.address := address;
  n := vqevalidcache.Find(e);

  e.Free;

  if n <> nil then
  begin
    vqecache_lastregion := tvqe_valid_cache_entry(n.Data);
    exit(tvqe_valid_cache_entry(n.Data).valid);
  end;

  if VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi)) <> 0 then
  begin
    e := tvqe_valid_cache_entry.Create;
    e.address := ptruint(mbi.BaseAddress);
    e.size := mbi.RegionSize;
    e.valid := False;

    Result := (mbi.State = mem_commit);
    if not Result then
    begin
      vqevalidcache.Add(e);
      exit;
    end;

    Result := Result and (PtrUint(mbi.BaseAddress) < stop_address);
    Result := Result and ((mbi.Protect and page_guard) = 0);
    Result := Result and ((mbi.protect and page_noaccess) = 0);
    Result := Result and (not (not scan_mem_private and (mbi._type = mem_private)));
    Result := Result and (not (not scan_mem_image and (mbi._type = mem_image)));
    Result := Result and (not (not scan_mem_mapped and (mbi._type = mem_mapped)));
    Result := Result and (not (Skip_PAGE_NOCACHE and ((mbi._type and PAGE_NOCACHE) > 0)));
    Result := Result and (not (Skip_PAGE_WRITECOMBINE and ((mbi._type and PAGE_WRITECOMBINE) > 0)));

    if Result then
    begin

      isWritable := ((mbi.protect and PAGE_READWRITE) > 0) or
        ((mbi.protect and PAGE_WRITECOPY) > 0) or
        ((mbi.protect and PAGE_EXECUTE_READWRITE) > 0) or
        ((mbi.protect and PAGE_EXECUTE_WRITECOPY) > 0);

      is_executable := ((mbi.protect and PAGE_EXECUTE) > 0) or
        ((mbi.protect and PAGE_EXECUTE_READ) > 0) or
        ((mbi.protect and PAGE_EXECUTE_READWRITE) > 0) or
        ((mbi.protect and PAGE_EXECUTE_WRITECOPY) > 0);

      is_copy_on_write := ((mbi.protect and PAGE_WRITECOPY) > 0) or
        ((mbi.protect and PAGE_EXECUTE_WRITECOPY) > 0);

      case scan_writable of
        scan_include: Result := Result and isWritable;
        scan_exclude: Result := Result and (not isWritable);
      end;

      case scan_executable of
        scan_include: Result := Result and is_executable;
        scan_exclude: Result := Result and (not is_executable);
      end;

      case scan_copy_on_write of
        scan_include: Result := Result and is_copy_on_write;
        scan_exclude: Result := Result and (not is_copy_on_write);
      end;
    end;

    e.valid := Result;
    vqevalidcache.Add(e);
  end;
end;

procedure t_scan_controller.first_scan;
var
  current_base_address: PtrUint;
  mbi: TMemoryBasicInformation;

  i, j: integer;

  Blocksize: qword;
  currentblocksize: qword;
  total_process_memory_size: qword;
  leftfromprevious: qword;
  offsetincurrentregion: qword;

  isWritable, is_executable, is_copy_on_write
  {$ifdef darwin}
, isDirty
  {$endif}
  : boolean;

  valid_region: boolean;

  datatype: string[6];

  f: TFilestream;

  vqecacheflag: dword;

  starta, startb, stopa, stopb: ptruint;

  wsisize: dword;
  {$ifdef windows}
  wsi: PPSAPI_WORKING_SET_INFORMATION;
{$endif}

  getmemtimestart: qword;
  getmemtimestop: qword;

  parseregiontimestart: qword;
  parseregiontimestop: qword;
begin

  if (OnlyOne and (not isUnique)) or (lua_formula and (not new_lua_state)) then
    threadcount := 1
  else
    threadcount := GetCPUCount;

  {$ifdef customtypeimplemented}
  if (variableType = vt_custom) and (customType <> nil) and
    (customtype.custom_type_type = ctt_lua_script) then
    threadcount := 1;
  {$ENDIF}

  total_process_memory_size := 0;

  setlength(mem_region, 16);
  mem_region_pos := 0;

  if OnlyOne or isUnique then
  begin
  end
  else
  begin
    if (startaddress mod 8) > 0 then
      startaddress := startaddress - (startaddress mod 8);
  end;

  current_base_address := startaddress;
  ZeroMemory(@mbi, sizeof(mbi));

  vqecacheflag := 0;

  if not Scan_MEM_MAPPED then
    vqecacheflag := vqecacheflag or VQE_NOSHARED;

  if scan_pagedonly then
    vqecacheflag := vqecacheflag or VQE_PAGEDONLY;

  if scan_dirtyonly and (scan_writable = scan_include) then
    vqecacheflag := vqecacheflag or VQE_DIRTYONLY;

  virtual_query_ex_start_cache(processhandle, vqecacheflag);

  {$ifdef windows}
  if working_set_only and assigned(QueryWorkingSet) then
  begin
    getmemtimestart:=GetTickCount64;
    vqevalidcache:=TAvgLvlTree.Create(@vqevalidcachecompare);

    wsisize:=sizeof(PSAPI_WORKING_SET_INFORMATION);
    getmem(wsi, sizeof(PSAPI_WORKING_SET_INFORMATION));
    while (not QueryWorkingSet(processhandle, wsi, wsisize)) do
    begin
      if GetLastError<>ERROR_BAD_LENGTH then
        raise exception.create('Failure querying present memory: unexpected error');

      wsisize:=(wsi^.NumberOfEntries+(wsi^.NumberOfEntries shr 1))*sizeof(ptruint);
      freemem(wsi);
      if wsisize=0 then raise exception.create('Failure querying present memory: invalid size');
      getmem(wsi, wsisize);
    end;

    getmemtimestop:=GetTickCount64;

    parseregiontimestart:=GetTickCount64;
    valid_region:=false;
    for i:=0 to wsi^.NumberOfEntries-1 do
    begin

      if (not valid_region) or ((wsi^.working_set_info[i-1] and $fff)<>(wsi^.working_set_info[i] and $fff)) or ((wsi^.working_set_info[i-1] shr 12)+1<>(wsi^.working_set_info[i-1] shr 12)) then
      begin

        if is_validregion(wsi^.working_set_info[i] and qword($fffffffffffff000)) then
        begin
          mem_region[mem_region_pos].BaseAddress:=wsi^.working_set_info[i] and qword($fffffffffffff000);
          mem_region[mem_region_pos].MemorySize:=4096;
          mem_region[mem_region_pos].startaddress:=pointer(ptrUint(total_process_memory_size));

          inc(total_process_memory_size, 4096);
          inc(mem_region_pos);
          valid_region:=true;

          if (mem_region_pos mod 16)=0 then
            setlength(mem_region,length(mem_region)+16);
        end
        else
          valid_region:=false;
      end
      else
      begin
        if valid_region then
        begin
          inc(mem_region[mem_region_pos-1].MemorySize,4096);
          inc(total_process_memory_size, 4096);
        end;
      end;

    end;

    parseregiontimestop:=GetTickCount64;

    vqevalidcache.FreeAndClear;
    vqevalidcache.free;

    vqecache_lastregion:=nil;
  end
  else
{$endif}
  while (Virtualqueryex(processhandle, pointer(current_base_address), mbi, sizeof(mbi)) <> 0) and
    (current_base_address < stop_address) and
    ((current_base_address + mbi.RegionSize) > current_base_address) do
  begin

    begin

      if PtrUint(mbi.BaseAddress) < startaddress then
      begin
        Dec(mbi.RegionSize, startaddress - PtrUint(mbi.BaseAddress));
        mbi.BaseAddress := pointer(startaddress);
      end;

      if PtrUint(mbi.BaseAddress) + mbi.RegionSize >= stop_address then
        mbi.RegionSize := stop_address - PtrUint(mbi.BaseAddress);

      valid_region := (mbi.State = mem_commit);
      valid_region := valid_region and (PtrUint(mbi.BaseAddress) < stop_address);
      valid_region := valid_region and ((mbi.Protect and page_guard) = 0);
      valid_region := valid_region and ((mbi.protect and page_noaccess) = 0);
      valid_region := valid_region and (not (not scan_mem_private and (mbi._type = mem_private)));
      valid_region := valid_region and (not (not scan_mem_image and (mbi._type = mem_image)));
      valid_region := valid_region and (not (not scan_mem_mapped and (mbi._type = mem_mapped)));
      valid_region := valid_region and
        (not (Skip_PAGE_NOCACHE and ((mbi._type and PAGE_NOCACHE) > 0)));
      valid_region := valid_region and (not (Skip_PAGE_WRITECOMBINE and
        ((mbi._type and PAGE_WRITECOMBINE) > 0)));

      {$ifdef windows}

      if usedbkquery and dbk_loaded then
        valid_region:=valid_region and (mbi.RegionSize<qword($2ffffffff));
{$endif}

      if valid_region then
      begin

        isWritable := ((mbi.protect and PAGE_READWRITE) > 0) or
          ((mbi.protect and PAGE_WRITECOPY) > 0) or
          ((mbi.protect and PAGE_EXECUTE_READWRITE) > 0) or
          ((mbi.protect and PAGE_EXECUTE_WRITECOPY) > 0);

        is_executable := ((mbi.protect and PAGE_EXECUTE) > 0) or
          ((mbi.protect and PAGE_EXECUTE_READ) > 0) or
          ((mbi.protect and PAGE_EXECUTE_READWRITE) > 0) or
          ((mbi.protect and PAGE_EXECUTE_WRITECOPY) > 0);

        is_copy_on_write := ((mbi.protect and PAGE_WRITECOPY) > 0) or
          ((mbi.protect and PAGE_EXECUTE_WRITECOPY) > 0);

        {$ifdef darwin}
        isdirty:=(mbi.protect and PAGE_DIRTY)>0;
{$endif}

        case scan_writable of
          scan_include: valid_region := valid_region and isWritable;
          scan_exclude: valid_region := valid_region and (not isWritable);
        end;

        case scan_executable of
          scan_include: valid_region := valid_region and is_executable;
          scan_exclude: valid_region := valid_region and (not is_executable);
        end;

        case scan_copy_on_write of
          scan_include: valid_region := valid_region and is_copy_on_write;
          scan_exclude: valid_region := valid_region and (not is_copy_on_write);
        end;

        {$ifdef darwin}
        case scan_dirty of
          scan_include: valid_region:=valid_region and isDirty;
          scan_exclude: valid_region:=valid_region and (not isDirty);
        end;
{$endif}
      end;

      if not valid_region then
      begin
        current_base_address := PtrUint(mbi.BaseAddress) + mbi.RegionSize;

        continue;
      end;

      mem_region[mem_region_pos].BaseAddress := PtrUint(mbi.baseaddress);
      mem_region[mem_region_pos].MemorySize := mbi.RegionSize;
      mem_region[mem_region_pos].startaddress := pointer(ptrUint(total_process_memory_size));

      Inc(mem_region_pos);
      if (mem_region_pos mod 16) = 0 then
        setlength(mem_region, length(mem_region) + 16);

      Inc(total_process_memory_size, mbi.RegionSize);

    end;

    current_base_address := PtrUint(mbi.baseaddress) + mbi.RegionSize;

  end;

  virtual_query_ex_end_cache(processhandle);

  total_addresses := total_process_memory_size;

  if mem_region_pos = 0 then raise Exception.Create(rs_no_readable_memory_found);

  if scan_option = so_unknown_value then
  begin

    {$ifdef lowmemoryusage}
    OutputDebugString(format('Creating a memory.tmp file : %dKB',[total_process_memory_size div 1024]));
    f:=Tfilestream.Create(owning_mem_scan.scanresult_folder+'MEMORY.TMP', fmCreate);
    f.Size:=total_process_memory_size;
    f.free;

{$else}
    if owning_mem_scan.previous_memory_buffer <> nil then
      virtualfree(owning_mem_scan.previous_memory_buffer, 0, MEM_RELEASE);

    owning_mem_scan.previous_memory_buffer :=
      VirtualAlloc(nil, total_process_memory_size + 8192, MEM_COMMIT or MEM_RESERVE or
      MEM_TOP_DOWN, PAGE_READWRITE);
    if owning_mem_scan.previous_memory_buffer = nil then
      raise Exception.Create(Format(rs_failure_allocating_memory_for_copy_tried_allocating_kb,
        [IntToStr(8 + total_process_memory_size div 1024)]));

    {$endif}

  end;

  if total_process_memory_size < threadcount * 4096 then
    i := 1 + (total_process_memory_size div 4096)
  else
    i := threadcount;

  if i < threadcount then threadcount := i;

  Blocksize := total_process_memory_size div threadcount;
  if (Blocksize mod 4096) > 0 then
    Blocksize := blocksize - (blocksize mod 4096);

  scanners_cs.Enter;
  try
    setlength(scanners, threadcount);
    j := 0;
    leftfromprevious := 0;
    offsetincurrentregion := 0;

    for i := 0 to threadcount - 1 do
    begin
      scanners[i] := t_scanner.Create(True, owning_mem_scan.scanresult_folder);
      scanners[i].scannernr := i;
      scanners[i].OwningScanController := self;

      scanners[i]._startregion := j;
      scanners[i].startaddress := mem_region[j].BaseAddress + offsetincurrentregion;

      currentblocksize := 0;
      Inc(currentblocksize, mem_region[j].MemorySize - offsetincurrentregion);
      scanners[i].maxregionsize := currentblocksize;

      if i = (threadcount - 1) then
      begin
        scanners[i].stop_address := stop_address;
        scanners[i]._stopregion := mem_region_pos - 1;

        while j < mem_region_pos do
        begin
          if scanners[i].maxregionsize < mem_region[j].MemorySize then
            scanners[i].maxregionsize := mem_region[j].MemorySize;

          Inc(j);
        end;
      end
      else
      begin
        Inc(j);

        while (currentblocksize < blocksize) and (j < mem_region_pos) do
        begin
          if scan_option <> so_unknown_value then
          begin
            if scanners[i].maxregionsize < mem_region[j].MemorySize then
              scanners[i].maxregionsize := mem_region[j].MemorySize;
          end;

          Inc(currentblocksize, mem_region[j].MemorySize);
          Inc(j);
        end;
        Dec(j);

        if scanners[i].maxregionsize = 0 then
          scanners[i].maxregionsize := mem_region[j].MemorySize;

        scanners[i]._stopregion := j;
        scanners[i].stop_address := (mem_region[j].BaseAddress + mem_region[j].MemorySize);

        leftfromprevious := currentblocksize - blocksize;
        Dec(scanners[i].stop_address, leftfromprevious);

        if leftfromprevious = 0 then
        begin
          Inc(j);
          offsetincurrentregion := 0;
        end else
          offsetincurrentregion := mem_region[j].MemorySize - leftfromprevious;

      end;

      if scanners[i].maxregionsize > buffersize then
        scanners[i].maxregionsize := buffersize;

      scanners[i].compare_to_saved_scan := compare_to_saved_scan;
      scanners[i].saved_scan_name := saved_scan_name;
      scanners[i].scanType := scanType;
      scanners[i].scan_option := scan_option;
      scanners[i].variableType := VariableType;
      scanners[i].customType := CustomType;
      scanners[i].roundingtype := roundingtype;
      scanners[i].scanValue1 := scanvalue1;
      scanners[i].scanValue2 := scanValue2;
      scanners[i].unicode := unicode;
      scanners[i].OnlyOne := OnlyOne or isUnique;
      scanners[i].caseSensitive := caseSensitive;
      scanners[i].percentage := percentage;
      scanners[i].hexadecimal := hexadecimal;
      scanners[i].binary_string_as_decimal := binary_string_as_decimal;

      scanners[i].fastscanalignsize := fastscanalignsize;
      scanners[i].fastscanmethod := fastscanmethod;
      scanners[i].fastscandigitcount := fastscandigitcount;
      scanners[i].variablesize := variablesize;
      scanners[i].floatscan_without_exponents := floatscan_without_exponents;
      scanners[i].inverse_scan := inverse_scan;
      scanners[i].lua_formula := lua_formula;
      scanners[i].new_lua_state := new_lua_state;

      if i = 0 then
      begin
        if scan_option = so_unknown_value then
          datatype := 'REGION'
        else
          datatype := 'NORMAL';

        scanners[i].address_file.WriteBuffer(datatype, sizeof(datatype));

      end;

    end;
  finally
    scanners_cs.Leave;
  end;

  for i := 0 to length(scanners) - 1 do
    scanners[i].start;

  try

    owning_mem_scan.found := 0;

    for i := 0 to threadcount - 1 do
    begin
      while not (terminated or scanners[i].isdone or scanners[i].Finished) do
      begin
        scanners[i].wait_till_done(25);
        if (owning_mem_scan.progressbar <> nil) or (assigned(owning_mem_scan.on_gui_update)) then
          synchronize(updategui);
      end;

      if terminated then
      begin
        scanners[i].Terminate;
        scanners[i].WaitFor;
      end;

      if scanners[i].haserror then
      begin
        owning_mem_scan.found := 0;
        haserror := True;
        errorstring := scanners[i].errorstring;
        break;
      end;

      Inc(owning_mem_scan.found, scanners[i].totalfound);

      if IsUnique and (scanners[i].address_found <> 0) then
      begin
        found_something := True;
        address_found := scanners[i].address_found;
      end;
    end;

    if OnlyOne then
    begin
      if (scanners[0].found) or (scanners[0].totalfound) > 0 then
      begin
        found_something := True;
        address_found := scanners[0].address_found;
      end;

      setlength(addresses_found, length(scanners[0].mabs));
      for j := 0 to length(scanners[0].mabs) - 1 do
        addresses_found[j] := scanners[0].mabs[j].found_address;
    end;

    if (owning_mem_scan.progressbar <> nil) or (assigned(owning_mem_scan.on_gui_update)) then
      synchronize(updategui);

    if haserror then
    begin
      owning_mem_scan.found := 0;
      exit;
    end;

    if scan_option = so_unknown_value then
    begin

      mem_region_pos := 0;
      for i := 0 to threadcount - 1 do
        Inc(mem_region_pos, scanners[i].mem_region_pos);

      setlength(owning_mem_scan.mem_region, mem_region_pos);

      owning_mem_scan.mem_region_pos := 0;
      for i := 0 to threadcount - 1 do
      begin
        for j := 0 to scanners[i].mem_region_pos - 1 do
        begin
          Inc(owning_mem_scan.found, scanners[i].memregions[j].MemorySize);

          if owning_mem_scan.mem_region_pos > 0 then
          begin
            if owning_mem_scan.mem_region[owning_mem_scan.mem_region_pos - 1].BaseAddress +
            owning_mem_scan.mem_region[owning_mem_scan.mem_region_pos - 1].MemorySize =
              scanners[i].memregions[j].BaseAddress then
            begin
              Inc(owning_mem_scan.mem_region[owning_mem_scan.mem_region_pos - 1].MemorySize,
                scanners[i].memregions[j].MemorySize);
              continue;
            end;
          end;

          owning_mem_scan.mem_region[owning_mem_scan.mem_region_pos] := scanners[i].memregions[j];
          Inc(owning_mem_scan.mem_region_pos);
        end;

      end;

      if fast_scan then
      begin
        if fastscanmethod = fsm_aligned then
          owning_mem_scan.found := owning_mem_scan.found div fastscanalignsize
        else
        begin
          owning_mem_scan.found := owning_mem_scan.found div trunc(power(16, fastscandigitcount));
        end;
      end;

      savescannerresults := True;
    end
    else
    begin
      savescannerresults := True;
    end;

  finally
  end;

end;

procedure t_scan_controller.Execute;
var
  err: dword;
  i: integer;
  oldpos, oldmempos: qword;

  wantsize: qword;

  haserror2: boolean;
  datatype: string[6];
begin
  tthread.NameThreadForDebugging('Memscan TScanController thread');

  try

    err := 0;
    errorstring := '';

    try
      fill_variable_and_fast_scan_align_size;
      if scantype = st_first_scan then first_scan;
      if scantype = st_next_scan then next_scan;
    except
      on e: Exception do
      begin
        OutputDebugString(PChar('controller exception happened during the scan:' + e.message));
        haserror := True;
        errorstring := 'controller:' + e.message;
      end;
    end;

    if OnlyOne or isUnique then savescannerresults := False;

    {$ifdef LOWMEMORYUSAGE}
    if scan_option=so_unknown_value then
    begin
      if scanners[0].address_file<>nil then
        freeandnil(scanners[0].address_file);

      address_file:=TFileStream.Create(scanners[0].Addressfilename,fmCreate or fmShareDenyNone);
      datatype:='REGION';

      address_file.WriteBuffer(datatype,sizeof(datatype));

      for i:=0 to owning_mem_scan.mem_region_pos do
        address_file.WriteBuffer(owning_mem_scan.mem_region[i], sizeof(owning_mem_scan.mem_region[i]));

      freeandnil(address_file);

      for i:=0 to length(scanners)-1 do
        if scanners[i].memory_file<>nil then
          freeandnil(scanners[i].memory_file);

      deletefile(scanners[0].Memoryfilename);
      renamefile(owning_mem_scan.scanresult_folder+'MEMORY.TMP', scanners[0].Memoryfilename);
    end;
{$endif}

    if savescannerresults then
    begin
      try
        if scanners[0].address_file <> nil then
          FreeAndNil(scanners[0].address_file);

        if scanners[0].memory_file <> nil then
          FreeAndNil(scanners[0].memory_file);

        deletefile(owning_mem_scan.scanresult_folder + 'ADDRESSES.UNDO');
        renamefile(owning_mem_scan.scanresult_folder + 'ADDRESSES.TMP',
          owning_mem_scan.scanresult_folder + 'ADDRESSES.UNDO');
        if not renamefile(scanners[0].Addressfilename,
          owning_mem_scan.scanresult_folder + 'ADDRESSES.TMP') then
          RenameFileUTF8(scanners[0].Addressfilename,
            owning_mem_scan.scanresult_folder + 'ADDRESSES.TMP');

        deletefile(owning_mem_scan.scanresult_folder + 'MEMORY.UNDO');
        renamefile(owning_mem_scan.scanresult_folder + 'MEMORY.TMP',
          owning_mem_scan.scanresult_folder + 'MEMORY.UNDO');
        renamefile(scanners[0].Memoryfilename, owning_mem_scan.scanresult_folder + 'MEMORY.TMP');

        try
          address_file := TFileStream.Create(owning_mem_scan.scanresult_folder +
            'ADDRESSES.TMP', fmOpenWrite or fmShareDenyNone);
          memory_file := TFileStream.Create(owning_mem_scan.scanresult_folder +
            'MEMORY.TMP', fmOpenWrite or fmsharedenynone);
        except
          raise Exception.Create(rs_error_when_while_loading_result + ' (' +
            owning_mem_scan.scanresult_folder + 'ADDRESSES.TMP' + ')');
        end;

        oldpos := address_file.Size;
        oldmempos := memory_file.size;

        wantsize := address_file.size;
        for i := 1 to threadcount - 1 do
          wantsize := wantsize + scanners[i].address_file.Size;

        address_file.size := wantsize;

        if address_file.size <> wantsize then
          raise Exception.Create(rs_not_enough_diskspace_for_the_address_file);

        wantsize := memory_file.size;
        for i := 1 to threadcount - 1 do
          wantsize := wantsize + scanners[i].memory_file.size;

        memory_file.size := wantsize;

        if memory_file.size <> wantsize then
          raise Exception.Create(rs_not_enough_diskspace_for_the_memory_file);

      except
        on e: Exception do
        begin
          OutputDebugString(PChar(Format(rs_disk_write_error2, [e.message])));
          haserror := True;
          errorstring := 'controller:Cleanup:ResultsPrepare:' + e.message;
        end;
      end;
    end;

    if haserror then err := 1;

    isdone := True;

    owning_mem_scan.post_scan_state := ps_just_finished;

    {$ifdef windows}
    SetProgressState(tbps_none);
{$endif}

    isdone_event.setevent;

    haserror2 := False;

    if assigned(owning_mem_scan.on_initial_scan_done) then
      Queue(owning_mem_scan.initial_scan_done);

    if scan_option <> so_unknown_value then
    begin
      try
        if savescannerresults and (address_file <> nil) then
        begin
          owning_mem_scan.post_scan_state := ps_optimizing_scan_results;

          address_file.Seek(oldpos, soFromBeginning);
          memory_file.seek(oldmempos, soFromBeginning);

          for i := 1 to length(scanners) - 1 do
          begin
            if (scanners[i].address_file <> nil) and (scanners[i].memory_file <> nil) then
            begin
              address_file.CopyFrom(scanners[i].address_file, 0);
              memory_file.CopyFrom(scanners[i].memory_file, 0);
            end;
          end;
        end;
      except
        on e: Exception do
        begin
          OutputDebugString(PChar('Disk Write Error:' + e.message));
          haserror2 := True;
          errorstring := 'controller:Cleanup:ResultsWrite:' + e.message;
        end;
      end;
    end;

    is_really_done_event.setEvent;

    scanners_cs.enter;
    owning_mem_scan.post_scan_state := ps_terminating_threads;

    try

      for i := 0 to length(scanners) - 1 do
      begin
        FreeAndNil(scanners[i]);
      end;

      setlength(scanners, 0);
    finally
      scanners_cs.leave;
    end;

    if address_file <> nil then address_file.Free;
    if memory_file <> nil then memory_file.Free;

    try
      if scantype = st_first_scan then
      begin

        if not (OnlyOne or isUnique) then
        begin
          owning_mem_scan.post_scan_state := ps_saving_first_scan_results;

          {$IFDEF LOWMEMORYUSAGE}
          copyfile(owning_mem_scan.scanresult_folder+'ADDRESSES.TMP', owning_mem_scan.scanresult_folder+'ADDRESSES.First');
          copyfile(owning_mem_scan.scanresult_folder+'MEMORY.TMP', owning_mem_scan.scanresult_folder+'MEMORY.First')
{$else}
          owning_mem_scan.save_first_scan_thread :=
            t_save_first_scan_thread.Create(owning_mem_scan.scanresult_folder,
            False, @owning_mem_scan.mem_region, @owning_mem_scan.mem_region_pos,
            owning_mem_scan.previous_memory_buffer);
        {$ENDIF}
        end;
      end;
    except
      on e: Exception do
      begin
        OutputDebugString(PChar('First Scan Create:' + e.message));
        haserror2 := True;
        errorstring := 'controller:Cleanup:' + rs_failed_spawning_the_save_first_scan_thread +
          ':' + e.message;
      end;
    end;
  except
    on e: Exception do
    begin
      OutputDebugString(PChar('controller exception happened:Unknown!' + e.message));
      haserror2 := True;
      errorstring := 'controller:Unknown!' + e.message;
    end;
  end;

  owning_mem_scan.post_scan_state := ps_should_be_finished;

  {$IFNDEF jni}
  if haserror2 then
    MessageBox(0, PChar(errorstring), 'Scancontroller cleanup error', MB_ICONERROR or mb_ok);
  {$ENDIF}

  is_really_done_event.setEvent;

  {$IFNDEF jni}
  if assigned(owning_mem_scan.on_scan_done) then
  {$endif}
  begin
    Queue(owning_mem_scan.scan_done);
  end;

  cleanup_is_pointer_lookup_trees;
end;

constructor t_scan_controller.Create(suspended: boolean);
begin
  {$IFDEF WINDOWS}
  SetProgressstate(tbps_normal);
{$ENDIF}

  isdone_event := TEvent.Create(nil, True, False, '');
  is_really_done_event := TEvent.Create(nil, True, False, '');
  scanners_cs := TCriticalSection.Create;
  resultsave_cs := TCriticalsection.Create;

  inherited Create(suspended);
end;

destructor t_scan_controller.Destroy;
var
  i: integer;
begin
  terminate;
  WaitFor;

  scanners_cs.Enter;
  try
    for i := 0 to length(scanners) - 1 do
      scanners[i].Free;

    setlength(scanners, 0);
  finally
    scanners_cs.leave;
  end;

  isdone_event.Free;
  is_really_done_event.Free;

  scanners_cs.Free;
  resultsave_cs.Free;
  inherited Destroy;
end;

function t_mem_scan.get_last_scan_was_region_scan: boolean;
var
  address_file: TFilestream;
  datatype: string[6];
begin
  Result := False;
  if fileexists(scanresult_folder + 'ADDRESSES.TMP') then
  begin
    try
      address_file := TFileStream.Create(scanresult_folder + 'ADDRESSES.TMP', fmOpenRead or
        fmSharedenynone);
      try
        address_file.ReadBuffer(datatype, sizeof(datatype));
      finally
        address_file.Free;
      end;

      Result := datatype = 'REGION';
    except
      Result := False;
    end;
  end;
end;

procedure t_mem_scan.terminate_scan(force_termination: boolean);
var
  i: integer;
  lastwait: TWaitResult;
begin
  if scan_controller <> nil then
  begin
    if not force_termination then
    begin
      scan_controller.Terminate;
    end
    else
    begin

      for i := 0 to length(scan_controller.scanners) - 1 do
      begin
        scan_controller.scanners[i].Terminate;
        scan_controller.scanners[i].isdone := True;
      end;

      scan_controller.Terminate;

      for i := 0 to 100 do
      begin
        lastwait := scan_controller.isdone_event.WaitFor(50);

        if lastwait <> wrTimeout then
          break
        else
        begin
          if GetCurrentThreadID = MainThreadID then
            CheckSynchronize;
        end;
      end;

      if lastwait = wrTimeout then
      begin
        {$IFNDEF jni}
        {$ifdef windows}
        TerminateThread(scan_controller.Handle, $dead);
{$endif}
        {$ifdef darwin}
        KillThread(scan_controller.handle);
{$endif}
        messagedlg(rs_ms_the_scan_was_forced_to_terminate_subsequent_scans_may_not_function_properly_etc, mtWarning, [mbOK], 0);
        {$else}
        KillThread(scan_controller.handle);
{$ENDIF}

        scan_controller.isdone_event.SetEvent;
        if assigned(f_on_scan_done) then
          f_on_scan_done(self);

      end;

    end;
  end
  else
    raise Exception.Create(rs_for_some_reason_the_scan_controller_does_not_exist);
end;

function t_mem_scan.hasError;
begin
  Result := False;
  if scan_controller <> nil then
    Result := scan_controller.haserror;
end;

function t_mem_scan.get_error_string: string;
begin
  Result := '';
  if scan_controller <> nil then
    Result := scan_controller.errorstring;
end;

function t_mem_scan.canUndo: boolean;
var
  u: TFileStream;
begin
  Result := False;
  try
    u := tfilestream.Create(fScanResultFolder + 'MEMORY.UNDO', fmopenread or fmShareDenyNone);
    try
      Result := u.Size > 0;
    finally
      u.Free;
    end;
  except
  end;
end;

function t_mem_scan.getsavedresults(r: TStrings): integer;
begin
  r.Clear;
  if savedresults = nil then
  begin
    r.add('First');
    Result := 1;
  end
  else
    r.AddStrings(savedresults);

  Result := r.Count;
end;

function t_mem_scan.get_saved_scan_count: integer;
begin
  if savedresults = nil then exit(0);
  Result := savedresults.Count - 1;
end;

function t_mem_scan.delete_saved_result(resultname: string): boolean;
var
  i: integer;
begin
  if resultname = '' then exit(False);

  if (resultname = 'TMP') or (resultname = 'UNDO') then
    raise Exception.Create(rs_tmp_and_undo_are_names_that_may_not_be_used_try_another_name);

  if savedresults = nil then exit(False);

  i := savedresults.IndexOf(resultname);
  if i = -1 then exit(False);

  savedresults.Delete(i);

  DeleteFile(PChar(fScanResultFolder + 'MEMORY.' + resultname));
  DeleteFile(PChar(fScanResultFolder + 'ADDRESSES.' + resultname));
  Result := True;
end;

procedure t_mem_scan.saveresults(resultname: string);
var
  fname: string;
begin

  fname := uppercase(resultname);
  if (fname = 'TMP') or (fname = 'UNDO') then
    raise Exception.Create(rs_tmp_and_undo_are_names_that_may_not_be_used_try_another_name);

  if savedresults = nil then
  begin
    savedresults := TStringList.Create;
    savedresults.CaseSensitive := False;
    savedresults.Duplicates := dupError;
    savedresults.Add('First');
  end;

  if savedresults.IndexOf(resultname) <> -1 then
    raise Exception.Create(Format(rs_a_result_set_with_this_name_already_exists, [resultname]));

  waittillreallydone;

  CopyFile(PChar(fScanResultFolder + 'MEMORY.TMP'), PChar(fScanResultFolder + 'MEMORY.' + resultname),
    False, False);
  CopyFile(PChar(fScanResultFolder + 'ADDRESSES.TMP'),
    PChar(fScanResultFolder + 'ADDRESSES.' + resultname), False, False);

  savedresults.Add(resultname);

end;

procedure t_mem_scan.undo_last_scan;
begin
  {$IFNDEF jni}
  if attached_foundlist <> nil then
    t_found_list(attached_foundlist).Deinitialize;
  {$ENDIF}

  if canUndo then
  begin
    deletefile(fScanResultFolder + 'MEMORY.TMP');
    deletefile(fScanResultFolder + 'ADDRESSES.TMP');

    renamefile(fScanResultFolder + 'MEMORY.UNDO', fScanResultFolder + 'MEMORY.TMP');
    renamefile(fScanResultFolder + 'ADDRESSES.UNDO', fScanResultFolder + 'ADDRESSES.TMP');
  end;
end;

function t_mem_scan.wait_till_done(timeout: DWORD = INFINITE): boolean;
begin
  Result := True;
  if scan_controller <> nil then
    Result := scan_controller.isdone_event.WaitFor(timeout) <> wrTimeout;
end;

function t_mem_scan.waittillreallydone(timeout: DWORD = INFINITE): boolean;
begin
  Result := True;
  if scan_controller <> nil then
    Result := scan_controller.is_really_done_event.WaitFor(timeout) <> wrTimeout;
end;

procedure t_mem_scan.initial_scan_done;
begin
  if assigned(f_on_initial_scan_done) then
    f_on_initial_scan_done(self);
end;

procedure t_mem_scan.scan_done;
begin
  if assigned(f_on_scan_done) then
    f_on_scan_done(self);
end;

function t_mem_scan.get_only_one_results(var addresses: t_addresses): boolean;
begin
  if self.scan_controller <> nil then
  begin
    Result := scan_controller.found_something;
    addresses := scan_controller.addresses_found;
  end
  else
    Result := False;
end;

function t_mem_scan.get_only_one_result(var address: ptruint): boolean;
begin
  if self.scan_controller <> nil then
  begin
    Result := scan_controller.found_something;
    address := scan_controller.address_found;
  end
  else
    Result := False;
end;

function t_mem_scan.can_write_results: boolean;
var
  f: tfilestream = nil;
  s: string;
begin
  try
    try
      f := TFileStream.Create(scanresult_folder + 'ADDRESSES.TMP.FILETEST', fmCreate);
      f.WriteAnsiString('This file can be written');
      FreeAndNil(f);

      f := TFileStream.Create(scanresult_folder + 'ADDRESSES.TMP.FILETEST', fmOpenRead or
        fmShareDenyNone);
      s := f.ReadAnsiString;
      if s <> 'This file can be written' then raise Exception.Create('Invalid data read');
      FreeAndNil(f);

      f := TFileStream.Create(scanresult_folder + 'ADDRESSES.TMP.FILETEST', fmOpenWrite or
        fmShareDenyNone);
      f.WriteAnsiString('Overwrite works properly');
      FreeAndNil(f);

      f := TFileStream.Create(scanresult_folder + 'ADDRESSES.TMP.FILETEST', fmOpenRead or
        fmShareDenyNone);
      s := f.ReadAnsiString;
      if s <> 'Overwrite works properly' then raise Exception.Create('Invalid data read2');
      FreeAndNil(f);

      DeleteFile(scanresult_folder + 'ADDRESSES.TMP.FILETEST');

      f := TFileStream.Create(scanresult_folder + 'ADDRESSES.TMP.FILETEST', fmCreate);
      f.WriteAnsiString('This file can be recreated');
      FreeAndNil(f);

      f := TFileStream.Create(scanresult_folder + 'ADDRESSES.TMP.FILETEST', fmOpenRead or
        fmShareDenyNone);
      s := f.ReadAnsiString;
      if s <> 'This file can be recreated' then raise Exception.Create('Invalid data read 3');
      FreeAndNil(f);

      Result := True;
    finally
      if f <> nil then
        f.Free;

      DeleteFile(scanresult_folder + 'ADDRESSES.TMP.FILETEST');
    end;

  except
    Result := False;
  end;
end;

function t_mem_scan.get_scan_folder: string;
begin
  Result := scanresult_folder;
end;

function t_mem_scan.GetProgress(var total_addresses_to_scan: qword;
  var currently_scanned: qword; var results_found: qword): integer;
var
  i: integer;
begin
  Result := 0;
  total_addresses_to_scan := 0;
  currently_scanned := 0;
  results_found := 0;

  if self.scan_controller <> nil then
  begin
    total_addresses_to_scan := self.scan_controller.total_addresses;
    currently_scanned := 0;
    scan_controller.scanners_cs.enter;
    try
      for i := 0 to length(self.scan_controller.scanners) - 1 do
      begin
        Inc(currently_scanned, self.scan_controller.scanners[i].scanned);
        Inc(results_found, self.scan_controller.scanners[i].totalfound +
          self.scan_controller.scanners[i].found);
      end;

    finally
      scan_controller.scanners_cs.Leave;
    end;

    if total_addresses_to_scan > 0 then
      Result := trunc((currently_scanned / total_addresses_to_scan) * 1000);
  end;
end;

function t_mem_scan.get_found_count: uint64;
begin
  Result := found;
end;

function t_mem_scan.Getbinarysize: int64;
var
  i: integer;
begin
  case fVariableType of
    vt_byte: Result := 8;
    vt_word: Result := 16;
    vt_dword: Result := 32;
    vtQWord: Result := 64;
    vt_single: Result := 32;
    vt_double: Result := 64;
    vt_all:
    begin
      Result := 8;

      {$ifdef customtypeimplemented}
      if vt_custom in scan_all_types then
        for i := 0 to custom_types.Count - 1 do
          Result := max(Result, t_custom_type(custom_types[i]).bytesize);
      {$ENDIF}

      Result := Result * 8;

    end;
    vtString: if string_unicode then Result := 16 * stringLength
      else
        Result := 8 * stringLength;
    vt_binary: Result := binary_length;
    vt_byte_array: Result := arrayLength * 8;
    {$ifdef customtypeimplemented}
    vt_custom: Result := customtype.bytesize * 8;
    {$ENDIF}
    else
      Result := 8;
  end;
end;

procedure t_mem_scan.newscan;
begin
  {$IFNDEF JNI}
  if attached_foundlist <> nil then
    t_found_list(attached_foundlist).Deinitialize;
  {$ENDIF}

  if scan_controller <> nil then
  begin
    scan_controller.terminate;
    scan_controller.WaitFor;
    FreeAndNil(scan_controller);
  end;

  {$IFNDEF LOWMEMORYUSAGE}
  if save_first_scan_thread <> nil then
  begin
    save_first_scan_thread.Terminate;
    save_first_scan_thread.WaitFor;
    FreeAndNil(save_first_scan_thread);
  end;

  if previous_memory_buffer <> nil then virtualfree(previous_memory_buffer, 0, MEM_RELEASE);
  {$endif}

  f_last_scan_type := st_new_scan;
  f_last_scan_value := '';

  if savedresults <> nil then
    savedresults.Clear;

  delete_scanfolder;
  create_scanfolder;

  fnextscan_count := 0;

  f_scan_option := so_exact_value;
  fpercentage := False;
  fcompare_to_saved_scan := False;
  fsavedscanname := '';

end;

procedure t_mem_scan.next_scan(_scan_option: t_scan_option; _roundingtype: t_rounding_type;
  _scanvalue1, _scanvalue2: string;
  _hexadecimal, _binary_string_as_decimal, _unicode, _casesensitive, _percentage,
  _compare_to_saved_scan: boolean; _savedscanname: string);
begin
  self.Hexadecimal := _hexadecimal;
  self.scan_option := _scan_option;
  self.roundingtype := _roundingtype;
  self.Scanvalue1 := _scanvalue1;
  self.ScanValue2 := _scanvalue2;
  self.Hexadecimal := _hexadecimal;
  self.binary_string_as_decimal := _binary_string_as_decimal;
  self.unicode := _unicode;
  self.Casesensitive := _casesensitive;
  self.Percentage := _percentage;
  self.compare_to_saved_scan := _compare_to_saved_scan;
  self.saved_scan_name := _savedscanname;
  next_scan;
end;

procedure t_mem_scan.next_scan;
var
  frm_busy: tfrm_busy;
  r: TModalResult;
begin

  if assigned(f_on_scan_start) then
    f_on_scan_start(self);

  {$IFNDEF jni}
  if attached_foundlist <> nil then
    t_found_list(attached_foundlist).Deinitialize;
  {$ENDIF}

  Inc(fnextscan_count);

  if scan_controller <> nil then
  begin
    if gui_scanner and (not scan_controller.wait_till_done(500)) then
    begin
      frm_busy := tfrm_busy.Create(nil);
      frm_busy.WaitForThread := scan_controller;
      frm_busy.memscan := self;
      frm_busy.Reason := post_scan_state;

      if busyform_is_modal then
        r := frm_busy.Showmodal
      else
      begin
        frm_busy.FormStyle := fsStayOnTop;
        frm_busy.Show;

        while frm_busy.Visible do
        begin
          Application.ProcessMessages;
          CheckSynchronize(10);
        end;
      end;

      frm_busy.Free;
    end;

    scan_controller.WaitFor;
    FreeAndNil(scan_controller);
  end;

  {$IFNDEF LOWMEMORYUSAGE}
  if save_first_scan_thread <> nil then
  begin

    if gui_scanner and (not save_first_scan_thread.wait_till_done(500)) then
    begin
      post_scan_state := ps_saving_first_scan_results2;
      frm_busy := tfrm_busy.Create(nil);
      frm_busy.WaitForThread := save_first_scan_thread;
      frm_busy.memscan := self;
      frm_busy.Reason := post_scan_state;

      if busyform_is_modal then
        r := frm_busy.Showmodal
      else
      begin
        frm_busy.FormStyle := fsStayOnTop;
        frm_busy.Show;

        while frm_busy.Visible do
        begin
          Application.ProcessMessages;
          CheckSynchronize(10);
        end;
      end;

      frm_busy.Free;
    end;

    save_first_scan_thread.WaitFor;
    FreeAndNil(save_first_scan_thread);
  end;
  {$ENDIF}

  scan_controller := t_scan_controller.Create(True);
  scan_controller.owning_mem_scan := self;
  scan_controller.scantype := st_next_scan;
  scan_controller.scan_option := scan_option;

  scan_controller.compare_to_saved_scan := compare_to_saved_scan;
  scan_controller.saved_scan_name := saved_scan_name;
  scan_controller.variableType := fVariableType;
  scan_controller.customType := customtype;

  scan_controller.roundingtype := roundingtype;

  scan_controller.fastscanalignment := fastscanalignment;
  scan_controller.fastscanmethod := fastscanmethod;
  scan_controller.fastscandigitcount := fastscandigitcount;

  if codepage then
  begin
    scanvalue1 := UTF8ToWinCP(scanvalue1);
    scanValue2 := UTF8ToWinCP(scanvalue1);
  end;

  scan_controller.scanValue1 := scanvalue1;
  scan_controller.scanValue2 := scanValue2;
  scan_controller.startaddress := self.startaddress;
  scan_controller.stop_address := self.stop_address;

  scan_controller.hexadecimal := hexadecimal;
  scan_controller.binary_string_as_decimal := binary_string_as_decimal;
  scan_controller.unicode := unicode;
  scan_controller.casesensitive := casesensitive;
  scan_controller.floatscan_without_exponents := floatscan_without_exponents;
  scan_controller.inverse_scan := inverse_scan;
  scan_controller.percentage := percentage;
  scan_controller.lua_formula := f_lua_formula;
  scan_controller.new_lua_state := f_new_lua_state;

  f_last_scan_type := st_next_scan;
  f_last_scan_value := scanvalue1;

  scan_controller.start;

end;

procedure t_mem_scan.first_scan(_scan_option: t_scan_option; _variable_type: t_variable_type;
  _roundingtype: t_rounding_type; _scanvalue1, _scanvalue2: string;
  _startaddress, _stopaddress: ptruint;
  _hexadecimal, _binary_string_as_decimal, _unicode, _casesensitive: boolean;
  _fastscanmethod: t_fast_scan_method = fsm_not_aligned; _fastscanparameter: string = '';
  _customtype: t_custom_type = nil);
begin

  Hexadecimal := _hexadecimal;

  self.fastscanparameter := _fastscanparameter;
  self.fastscanmethod := _fastscanmethod;

  self.startaddress := _startaddress;
  self.stop_address := _stopaddress;

  self.scan_option := _scan_option;
  self.VariableType := _variable_type;
  self.Roundingtype := _roundingtype;
  self.Scanvalue1 := _scanvalue1;
  self.Scanvalue2 := _scanvalue2;
  self.Startaddress := _startaddress;
  self.stop_address := _stopaddress;
  self.binary_string_as_decimal := _binary_string_as_decimal;
  self.Unicode := _unicode;
  self.Casesensitive := _CaseSensitive;
  self.fastscanmethod := _fastscanmethod;
  self.fastscanparameter := _fastscanparameter;
  self.customtype := _customtype;

  first_scan;
end;

procedure t_mem_scan.first_scan;
begin
  if assigned(f_on_scan_start) then
    f_on_scan_start(self);

  if (variableType = vt_custom) and (customtype = nil) then
    raise Exception.Create('customType=nil');

  {$IFNDEF jni}
  if attached_foundlist <> nil then
    t_found_list(attached_foundlist).Deinitialize;
  {$ENDIF}

  if scan_controller <> nil then FreeAndNil(scan_controller);

  {$IFNDEF LOWMEMORYUSAGE}
  if save_first_scan_thread <> nil then
  begin
    save_first_scan_thread.Terminate;
    save_first_scan_thread.WaitFor;
    FreeAndNil(save_first_scan_thread);
  end;
  {$ENDIF}

  if fastscanparameter <> '' then
    self.fastscanalignment := StrToInt('$' + fastscanparameter)
  else
    self.fastscanalignment := 1;

  self.fastscandigitcount := length(fastscanparameter);

  scan_controller := t_scan_controller.Create(True);
  scan_controller.owning_mem_scan := self;
  scan_controller.scantype := st_first_scan;
  scan_controller.scan_option := scan_option;
  scan_controller.variableType := VariableType;
  scan_controller.customType := customtype;

  scan_controller.scan_writable := scan_writable;
  scan_controller.scan_executable := scan_executable;
  scan_controller.scan_copy_on_write := scan_copy_on_write;
  {$ifdef darwin}
  scan_controller.scan_dirty:=scan_dirty;
{$endif}

  scan_controller.roundingtype := roundingtype;

  scan_controller.fastscanalignment := fastscanalignment;
  scan_controller.fastscanmethod := fastscanmethod;
  scan_controller.fastscandigitcount := fastscandigitcount;

  if codepage then
  begin
    scanvalue1 := UTF8ToWinCP(scanvalue1);
    scanValue2 := UTF8ToWinCP(scanvalue1);
  end;

  scan_controller.scanValue1 := scanvalue1;
  scan_controller.scanValue2 := scanValue2;

  scan_controller.startaddress := startaddress;
  scan_controller.stop_address := stop_address;

  scan_controller.hexadecimal := hexadecimal;
  scan_controller.binary_string_as_decimal := binary_string_as_decimal;
  scan_controller.unicode := unicode;
  scan_controller.casesensitive := casesensitive;
  scan_controller.floatscan_without_exponents := floatscan_without_exponents;
  scan_controller.inverse_scan := inverse_scan;
  scan_controller.percentage := False;
  scan_controller.lua_formula := f_lua_formula;
  scan_controller.new_lua_state := f_new_lua_state;
  scan_controller.isUnique := f_is_unique;
  scan_controller.OnlyOne := fonly_one;
  scan_controller.working_set_only := fworkingsetonly;

  f_last_scan_type := st_first_scan;
  f_last_scan_value := scanValue1;

  scan_controller.start;

end;

procedure t_mem_scan.parse_protectionflags(protectionflags: string);
var
  i: integer;
  currentstate: Tscanregionpreference;
begin
  scan_writable := scan_dont_care;
  scan_copy_on_write := scan_dont_care;
  scan_executable := scan_dont_care;
  {$ifdef darwin}
  scan_dirty:=scan_dont_care;
{$endif}

  protectionflags := uppercase(protectionflags);

  currentstate := scan_dont_care;
  for i := 1 to length(protectionflags) do
  begin
    case protectionflags[i] of
      '-': currentState := scan_exclude;
      '+': currentState := scan_include;
      '*': currentstate := scan_dont_care;
      'W':
      begin
        scan_writable := currentState;
        currentState := scan_dont_care;
      end;

      'C':
      begin
        scan_copy_on_write := currentState;
        currentState := scan_dont_care;
      end;

      'X':
      begin
        scan_executable := currentState;
        currentState := scan_dont_care;
      end;

      {$ifdef darwin}
      'D':
      begin
        scan_dirty:=currentState;
        currentState:=scan_dont_care;
      end;
{$endif}
    end;
  end;
end;

procedure t_mem_scan.setVariableType(t: t_variable_type);
begin
  if f_last_scan_type = st_new_scan then
    fVariableType := t;
end;

constructor t_mem_scan.Create(progressbar: TCustomProgressbar);
begin
  self.progressbar := progressbar;

  busyform_is_modal := True;

  create_scanfolder;

  self.VariableType := vt_dword;
  self.scan_option := so_exact_value;
  self.Startaddress := 0;
  self.stop_address :=
  {$ifdef cpu32}
DWORD($ffffffff)
    {$else}
    QWORD($ffffffffffffffff)
  {$endif}
  ;
end;

procedure t_mem_scan.create_scanfolder;
var
  guid: TGUID;
  usedtempdir: string;

  utf8: boolean;
begin
  CreateGUID(guid);
  if (length(trim(tempdiralternative)) > 2) and dontusetempdir then
    usedtempdir := trim(tempdiralternative)
  else
    usedtempdir := GetTempDir;

  usedtempdir := IncludeTrailingPathDelimiter(usedtempdir);

  fScanResultFolder := usedtempdir + strDebloatEngine + pathdelim;

  if DirectoryExistsUTF8(usedtempdir) then
    utf8 := True
  else
  if DirectoryExists(usedtempdir) then
    utf8 := False
  else
    raise Exception.Create(Format(rs_the_temporary_scan_directory_does_not_exist_check_your_scan,
      [usedtempdir]));

  if (utf8 and (not DirectoryExistsUTF8(fScanResultFolder))) or
    ((not utf8) and (not DirectoryExists(fScanResultFolder))) then
  begin
    if (utf8 and (not CreateDirUTF8(fScanResultFolder))) or ((not utf8) and
      (not CreateDir(fScanResultFolder))) then
    begin
      {$IFDEF windows}
      make_path_accessible(fScanResultFolder);
{$ENDIF}
      if (utf8 and (not CreateDirUTF8(fScanResultFolder))) or
        ((not utf8) and (not CreateDirUTF8(fScanResultFolder))) then
        raise Exception.Create(rs_failure_creating_the_scan_directory);
    end;
  end;

  {$IFDEF windows}
  make_path_accessible(fScanResultFolder);
{$ENDIF}

  fScanResultFolder := fScanResultFolder + GUIDToString(guid) + pathdelim;
  CreateDir(fScanResultFolder);

  inuse_file := TFilestream.Create(fScanResultFolder + pathdelim + 'inuse.lock', fmCreate or
    fmShareExclusive);
  inuse_file.WriteDword(GetCurrentProcessId);

end;

procedure t_mem_scan.delete_scanfolder;
var
  usedtempdir: string;
  Info: TSearchRec;
  f: string;
  age: longint;
  currenttime: longint;

  pid: dword;
  iuf: TFilestream;
begin

  if fScanResultFolder <> '' then
  begin
    try
      if inuse_file <> nil then
      begin
        FreeAndNil(inuse_file);
        deletefile(fScanResultFolder + pathdelim + 'inuse.lock');
      end;

      if not delete_folder(fScanResultFolder) then
        outputdebugstring('Failure deleting the scanresults');

      if (length(tempdiralternative) > 2) and dontusetempdir then
      begin
        usedtempdir := tempdiralternative;

        tempdiralternative := trim(tempdiralternative);
        if tempdiralternative[length(tempdiralternative)] <> pathdelim then
          tempdiralternative := tempdiralternative + pathdelim;
      end
      else
        usedtempdir := GetTempDir;

      pidlookup_init;

      if FindFirst(usedtempdir + strDebloatEngine + pathdelim + '{*}', faDirectory, info) = 0 then
      begin
        repeat
          if (info.Attr and faDirectory) = faDirectory then
          begin
            if length(info.Name) > 5 then
            begin
              {$ifndef windows}
              f := usedtempdir + strDebloatEngine + pathdelim + info.Name;
              if FileExists(f + PathDelim + 'inuse.lock') then
              begin
                iuf := nil;
                try
                  iuf := tfilestream.Create(f + PathDelim + 'inuse.lock', fmOpenRead);
                  pid := iuf.ReadDWord;
                  FreeAndNil(iuf);
                  if (pid = GetCurrentProcessId) or pidexists(pid) then continue;

                  deletefile(f + PathDelim + 'inuse.lock');
                except
                end;

                if iuf <> nil then
                  FreeAndNil(iuf);
              end;
              {$endif}

              if (not FileExists(f + PathDelim + 'inuse.lock'))
              {$ifdef windows}
or deletefile(f+PathDelim+'inuse.lock')
              {$endif}
              then
                delete_folder(f);

            end;
          end;

        until FindNext(info) <> 0;
        FindClose(info);
      end;

    except
      outputdebugstring('Fatal error while trying to delete the scanresults');
    end;
  end;
end;

function t_mem_scan.delete_folder(dir: string): boolean;
var
  DirInfo: TSearchRec;
  r: integer;
begin
  ZeroMemory(@DirInfo, sizeof(TSearchRec));
  Result := True;

  while dir[length(dir)] = pathdelim do
    dir := copy(dir, 1, length(dir) - 1);

  {$warn 5044 off}

  r := FindFirst(dir + pathdelim + '*.*', FaAnyfile, DirInfo);
  while (r = 0) and Result do
  begin
    if (DirInfo.Attr and FaVolumeId <> FaVolumeID) then
    begin
      if ((DirInfo.Attr and FaDirectory) <> FaDirectory) then
        Result := DeleteFile(dir + pathdelim + DirInfo.Name);
    end;
    r := FindNext(DirInfo);
  end;
  FindClose(DirInfo);

  if Result then
    Result := RemoveDir(dir);
end;

destructor t_mem_scan.Destroy;
begin
  if scan_controller <> nil then
    FreeAndNil(scan_controller);

  {$IFNDEF LOWMEMORYUSAGE}
  if save_first_scan_thread <> nil then
  begin
    save_first_scan_thread.Terminate;

    save_first_scan_thread.WaitFor;

    save_first_scan_thread.Free;
  end;

  if previous_memory_buffer <> nil then virtualfree(previous_memory_buffer, 0, MEM_RELEASE);
  {$endif}

  delete_scanfolder;

  inherited Destroy;
end;

end.
