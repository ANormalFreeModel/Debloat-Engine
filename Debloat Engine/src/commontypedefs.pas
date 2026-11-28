unit commonTypeDefs;

{$mode delphi}

interface

uses
  {$ifdef windows}windows,{$endif}{$ifdef unix}unixporthelper,{$endif} Classes, SysUtils;

type
  t_scan_option = (so_unknown_value = 0, so_exact_value = 1, so_value_between = 2,
    so_bigger_than = 3, so_smaller_than = 4, so_increased_value = 5, so_increased_value_by = 6,
    so_decreased_value = 7, so_decreased_value_by = 8, so_changed = 9, so_unchanged = 10,
    so_forgot = 11, so_custom);

type
  t_scan_type = (st_new_scan = 0, st_first_scan = 1, st_next_scan = 2);

type
  t_rounding_type = (rt_rounded = 0, rt_extremerounded = 1, rt_truncated = 2);

type
  t_variable_type = (vt_byte = 0, vt_word = 1, vt_dword = 2, vtQword = 3, vt_single = 4,
    vt_double = 5, vtString = 6, vtUnicodeString = 7, vt_byte_array = 8, vt_binary = 9,
    vt_all = 10, vt_auto_assembler = 11, vtPointer = 12, vt_custom = 13, vt_grouped = 14,
    vt_byte_arrays = 15, vt_code_page_string = 16);

type
  t_pointer_type = (ptStatic, ptDynamic, pt_executable);

type
  t_pointer_types = set of t_pointer_type;

type
  t_custom_scan_type = (cst_none, cst_auto_assembler, cst_cpp, cst_dll_function);

type
  t_fast_scan_method = (fsm_not_aligned = 0, fsm_aligned = 1, fsm_last_digits = 2);

type
  taccess_right = (ar_execute, arRead, arWrite);

type
  t_access_rights = set of taccess_right;

type
  t_variable_types = set of t_variable_type;

type
  TAddressArray = array of ptruint;

type
  TBytes = array of integer;
  t_window_pos_array = TBytes;

type
  tfloatscan = (rounded, extremerounded, truncated);

type
  t_memory_region_small = record
    Address: ptruint;
    size: qword;
  end;

type
  TMemoryRegion = record
    BaseAddress: ptrUint;
    MemorySize: qword;
    IsChild: boolean;
    startaddress: pointer;
  end;

type
  t_memory_regions = array of TMemoryRegion;

type
  p_memory_regions = ^t_memory_regions;

type
  t_group_address = record
    address: ptruint;
    offsets: array [0..999999] of dword;
  end;
  p_group_address = ^t_group_address;
  pp_group_address = ^p_group_address;
  t_group_address_array = array [0..0] of t_group_address;
  p_group_address_array = ^t_group_address_array;

type
  t_bit_address = record
    address: ptruint;
    bit: ptruint;
  end;

type
  t_bit_address_array = array [0..999999] of t_bit_address;

type
  p_bit_address_array = ^t_bit_address_array;

type
  toffset_list = array of integer;
  t_dyn_dword_array = array of dword;

  {$IFDEF WINDOWS}
type t_process_list_info=record
  processID: dword;
  winhandle: HWND;
  process_icon: HICON;

end;
p_process_list_info=^t_process_list_info;
  {$ENDIF}

type
  tmoduledata = class
  public
    moduleaddress: ptrUint;
    modulesize: dword;
  end;

type
  TPtrUintArray = array[0..100] of ptruint;

type
  PPtrUintArray = ^TPtrUintArray;

type
  t_dyn_ptr_uint_array = array of ptruint;

type
  TDwordArray = array[0..100] of dword;

type
  PDwordArray = ^TDwordArray;

type
  TSingleArray = array[0..100] of single;

type
  p_single_array = ^TSingleArray;

type
  TdoubleArray = array[0..100] of double;

type
  PdoubleArray = ^TdoubleArray;

type
  Tint64Array = array[0..100] of int64;

type
  pint64_array = ^Tint64Array;

type
  tuint64_array = array[0..100] of uint64;

type
  puint64_array = ^tuint64_array;

type
  PQWordArray = puint64_array;

type
  t_extended_array = array[0..100] of extended;

type
  p_extended_array = ^t_extended_array;

type
  tce_pointer = record
    Address: ptrUint;
    Interpretableaddress: string;
    offset: integer;
  end;

type
  tce_alloc = record
    address: ptrUint;
    varname: string;
    size: dword;
    prefered: ptrUint;
    protection: dword;

  end;

type
  pce_alloc = ^tce_alloc;

type
  tce_alloc_array = array of tce_alloc;

type
  tce_exception_list_array = t_dyn_ptr_uint_array;

type
  t_key_combo = array [0..4] of word;

implementation

end.
