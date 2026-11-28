unit debuggertypedefinitions;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  Windows,
  {$endif}
  Classes, SysUtils,
  cefuncproc, NewKernelHandler, commonTypeDefs;

type
  t_new_procedure_data = record
    processid: dword;
    processhandle: dword;
    filehandle: dword;
    EntryPoint: dword;
    original_entry_byte: byte;
    dot_net: boolean;
    first_break: boolean;
  end;

type
  t_debug_register_type = (drt_any, drt_execute, drt_watch);

type
  t_continue_option = (co_run = 0, co_stepinto = 1, co_stepover = 2, co_runtill = 3);

type
  t_breakpoint_method = (bpm_int3 = 0, bpm_debug_register = 1, bpm_exception = 2,
    bpm_deengvm = 3, bpm_deengvm_native = 4, bpm_gdb = 5);

type
  t_break_option = (bo_Break = 0, bo_ChangeRegister = 1, bo_find_code = 2,
    bo_find_what_code_accesses = 3, bo_BreakAndTrace = 4, bo_on_breakpoint = 5,
    bo_change_register_ex = 6);
  t_break_point_action = t_break_option;

type
  t_breakpoint_trigger = (bpt_execute = 0, bpt_access = 1, bpt_write = 2);

  {$ifdef cpu32}
  M128A= record
    low,high: qword;
  end;
  {$endif}

  TXMMFIELDS = array [0..3] of DWORD;
  PXMMFIELDS = ^TXMMFIELDS;

  t_register_modification_float_list = bitpacked record
    change_fp0: 0..1;
    change_fp1: 0..1;
    change_fp2: 0..1;
    change_fp3: 0..1;
    change_fp4: 0..1;
    change_fp5: 0..1;
    change_fp6: 0..1;
    change_fp7: 0..1;
  end;
  p_register_modification_float_list = ^t_register_modification_float_list;

  t_register_modification_xmm_list_single_entry = bitpacked record
    change_part1: 0..1;
    change_part2: 0..1;
    change_part3: 0..1;
    change_part4: 0..1;
  end;
  p_register_modification_xmm_list_single_entry = ^t_register_modification_xmm_list_single_entry;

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

    change_FP: byte;
    new_FP0: double;
    new_FP1: double;
    new_FP2: double;
    new_FP3: double;
    new_FP4: double;
    new_FP5: double;
    new_FP6: double;
    new_FP7: double;

    change_XMM: DWORD;
    new_XMM0: TXMMFIELDS;
    new_XMM1: TXMMFIELDS;
    new_XMM2: TXMMFIELDS;
    new_XMM3: TXMMFIELDS;
    new_XMM4: TXMMFIELDS;
    new_XMM5: TXMMFIELDS;
    new_XMM6: TXMMFIELDS;
    new_XMM7: TXMMFIELDS;

    uses_double: byte;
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

    change_FP: byte;
    new_FP0: M128A;
    new_FP1: M128A;
    new_FP2: M128A;
    new_FP3: M128A;
    new_FP4: M128A;
    new_FP5: M128A;
    new_FP6: M128A;
    new_FP7: M128A;

    change_XMM: QWORD;
    new_XMM0: TXMMFIELDS;
    new_XMM1: TXMMFIELDS;
    new_XMM2: TXMMFIELDS;
    new_XMM3: TXMMFIELDS;
    new_XMM4: TXMMFIELDS;
    new_XMM5: TXMMFIELDS;
    new_XMM6: TXMMFIELDS;
    new_XMM7: TXMMFIELDS;
    new_XMM8: TXMMFIELDS;
    new_XMM9: TXMMFIELDS;
    new_XMM10: TXMMFIELDS;
    new_XMM11: TXMMFIELDS;
    new_XMM12: TXMMFIELDS;
    new_XMM13: TXMMFIELDS;
    new_XMM14: TXMMFIELDS;
    new_XMM15: TXMMFIELDS;

    uses_double: word;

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

  t_register_modification_bp_ex = record
    address: ptruint;
    mask: pointer;
    context: Pointer;
  end;

  p_register_modification_bp_ex = ^t_register_modification_bp_ex;

function break_point_trigger_is_watchpoint(bpt: t_breakpoint_trigger): boolean; inline;

function breakpoint_trigger_to_string(bpt: t_breakpoint_trigger): string;
function breakpoint_method_to_string(bpm: t_breakpoint_method): string;
function breakpoint_action_to_string(bpa: t_break_point_action): string;

function size_to_break_length(size: integer): TBreakLength;
function break_point_trigger_to_break_type(bpt: t_breakpoint_trigger): TBreakType;

var
  int3byte: byte = $cc;

implementation

resourcestring
  rs_on_execute = 'On Execute';
  rs_on_write = 'On Write';
  rs_on_read_write = 'On Read/Write';
  rs_software_breakpoint = 'Software Breakpoint';
  rs_hardware_breakpoint = 'Hardware Breakpoint';
  rs_exception_breakpoint = 'Exception Breakpoint';
  rs_deengvm_breakpoint = 'DEENGVM Breakpoint';
  rs_deengvm_native_breakpoint = 'DEENGVM-Level Breakpoint';
  rs_break = 'Break';
  rs_change_reg = 'Change reg';
  rs_find_code = 'Find code';
  rs_find_code_access = 'Find code access';
  rs_break_and_trace = 'Break and trace';

function size_to_break_length(size: integer): TBreakLength;
begin
  case size of
    1: Result := bl_1byte;
    2: Result := bl_2byte;
    4: Result := bl_4byte;
    8: Result := bl_8byte;
    else
      Result := bl_1byte;
  end;
end;

function break_point_trigger_is_watchpoint(bpt: t_breakpoint_trigger): boolean; inline;
begin
  Result := bpt in [bpt_access, bpt_write];
end;

function break_point_trigger_to_break_type(bpt: t_breakpoint_trigger): TBreakType;
begin
  case bpt of
    bpt_execute: Result := bt_OnInstruction;
    bpt_access: Result := bt_OnReadsAndWrites;
    bpt_write: Result := bt_OnWrites;
    else
      Result := bt_OnInstruction;
  end;
end;

function breakpoint_trigger_to_string(bpt: t_breakpoint_trigger): string;
begin
  case bpt of
    bpt_execute: Result := rs_on_execute;
    bpt_write: Result := rs_on_write;
    bpt_access: Result := rs_on_read_write;
    else
      Result := 'Error';
  end;
end;

function breakpoint_method_to_string(bpm: t_breakpoint_method): string;
begin
  case bpm of
    bpm_int3: Result := rs_software_breakpoint;
    bpm_debug_register: Result := rs_hardware_breakpoint;
    bpm_exception: Result := rs_exception_breakpoint;
    bpm_deengvm: Result := rs_deengvm_breakpoint;
    bpm_deengvm_native: Result := rs_deengvm_native_breakpoint;
    else
      Result := 'Error';
  end;
end;

function breakpoint_action_to_string(bpa: t_break_point_action): string;
begin
  case bpa of
    bo_Break: Result := rs_break;
    bo_ChangeRegister: Result := rs_change_reg;
    bo_find_code: Result := rs_find_code;
    bo_find_what_code_accesses: Result := rs_find_code_access;
    bo_BreakAndTrace: Result := rs_break_and_trace;
    else
      Result := 'Error';
  end;
end;

end.
