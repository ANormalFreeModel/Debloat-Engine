
unit contexthandler;

{$mode ObjFPC}{$H+}
{$MODESWITCH ADVANCEDRECORDS}

interface

uses
  {$ifdef darwin}macport,{$endif}{$ifdef windows}windows, {$endif}Classes, SysUtils, StringHashList, NewKernelHandler, Math;

type

  t_context_element_register = record
    entrytype: integer;
    Name: string;
    size: integer;
    displayType: integer;
    context_offset: integer;
    bit_start: integer;
    internalidentifier: integer;
  public
    function getPointer(context: pointer): pointer;
    function get_d_word(context: pointer): dword;
    function get_q_word(context: pointer): qword;
    function getValue(context: pointer): qword;
    function get_value_string(context: pointer): string;
    function get_full_value_string(context: pointer): string;
    function get_flag(context: pointer): dword;

    procedure setValue(context: pointer; Value: string); overload;
    procedure setValue(context: pointer; Value: qword); overload;
  end;
  p_context_element_register = ^t_context_element_register;

  t_context_element_register_list = array of t_context_element_register;
  p_context_element_register_list = ^t_context_element_register_list;

  t_context_info = class
  private

  protected
    name_to_entry_lookup: TStringHashList;
    fcontextsize: integer;
    general: p_context_element_register_list;
    altgeneral: p_context_element_register_list;
    specialized: p_context_element_register_list;
    flags: p_context_element_register_list;
    mainfpu: p_context_element_register_list;
    mainfpuname: string;
    secondaryfpu: p_context_element_register_list;
    secondaryfpuname: string;

    f_general_purpose_register_max_char_count: integer;
    f_general_purpose_flag_max_char_count: integer;
    Name: string;

    f_instruction_pointer_register: p_context_element_register;
    f_stack_pointer_register: p_context_element_register;
    f_frame_pointer_register: p_context_element_register;
    f_context_flags_field: p_context_element_register;

    procedure set_general_purpose_registers(list: p_context_element_register_list);
    procedure set_general_purpose_flags(list: p_context_element_register_list);
    procedure set_floating_point_registers(list: p_context_element_register_list);
    procedure set_specialized_registers(list: p_context_element_register_list);
    procedure set_secondary_floating_point_registers(list: p_context_element_register_list);
    procedure set_altname_registers(list: p_context_element_register_list);
  public
    function get_general_purpose_registers: p_context_element_register_list;
    function get_general_purpose_flags: p_context_element_register_list;
    function get_floating_point_registers: p_context_element_register_list;
    function get_specialized_registers: p_context_element_register_list;
    function get_alternate_floating_point_registers: p_context_element_register_list;
    function getRegister(regname: string): p_context_element_register;

    function get_floating_point_register_set_name: string;
    function get_alternate_floating_point_register_set_name: string;

    function getCopy(context: pointer): pointer;
    function is_different(context1, context2: pointer): boolean;
    procedure setcontextflags(context: pointer; contextflags: qword);

    property general_purpose_register_max_char_count: integer
      read f_general_purpose_register_max_char_count;
    property general_purpose_flag_max_char_count: integer
      read f_general_purpose_flag_max_char_count;
    property instruction_pointer_register: p_context_element_register
      read f_instruction_pointer_register;
    property stack_pointer_register: p_context_element_register read f_stack_pointer_register;
    property frame_pointer_register: p_context_element_register read f_frame_pointer_register;
    property ContextSize: integer read fcontextsize;

    constructor Create;
    destructor Destroy; override;
  end;

  t_smart_context = class
  private
    context: pointer;
    contextinfo: t_context_info;
  public
  end;

var
  context_info_x86_32: t_context_info;
  {$ifdef cpu64}
  context_info_x86_64: t_context_info;
{$endif}

  context_info_arm_32: t_context_info;
  context_info_arm_64: t_context_info;

  specialized_context_info: t_context_info;

function get_best_context_handler: t_context_info;
procedure set_specialized_contex_handler(handler: t_context_info);

implementation

{$ifndef STANDALONEDEBUG}
uses ProcessHandlerUnit, parsers, symbolhandler;
{$endif}

  {$ifdef cpu32}
const x86_32_context: array of t_context_element_register=(
  (entrytype:0; name:'EAX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Eax); bit_start:0),
  (entrytype:0; name:'EBX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Ebx); bit_start:0),
  (entrytype:0; name:'ECX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Ecx); bit_start:0),
  (entrytype:0; name:'EDX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Edx); bit_start:0),
  (entrytype:0; name:'ESI'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Esi); bit_start:0),
  (entrytype:0; name:'EDI'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Edi); bit_start:0),
  (entrytype:0; name:'EBP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Ebp); bit_start:0),
  (entrytype:0; name:'ESP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Esp); bit_start:0),
  (entrytype:0; name:'EIP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.Eip); bit_start:0)
);

const x86_32_context_flags:  array of t_context_element_register=(
  (entrytype:1; name:'CF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.EFlags); bit_start: 0),
  (entrytype:1; name:'PF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.EFlags); bit_start: 2),
  (entrytype:1; name:'AF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.EFlags); bit_start: 4),
  (entrytype:1; name:'ZF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.EFlags); bit_start: 6),
  (entrytype:1; name:'SF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.EFlags); bit_start: 7),
  (entrytype:1; name:'DF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.EFlags); bit_start: 10),
  (entrytype:1; name:'OF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.EFlags); bit_start: 11)
);

var x86_32_context_fpu, x86_32_context_fpu2: array of t_context_element_register;

const x86_32_context_specialized: array of t_context_element_register=(
 (entrytype:0; name:'CS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.SegCs); bit_start:0),
 (entrytype:0; name:'SS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.SegSs); bit_start:0),
 (entrytype:0; name:'DS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.SegDs); bit_start:0),
 (entrytype:0; name:'ES'; size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.SegEs); bit_start:0),
 (entrytype:0; name:'FS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.SegFs); bit_start:0),
 (entrytype:0; name:'GS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.SegGs); bit_start:0)
);

const x86_32_context_altnames: array of t_context_element_register=(
  (entrytype:0; name:'AX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.eax); bit_start:0),
  (entrytype:0; name:'AH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.eax)+1; bit_start:0),
  (entrytype:0; name:'AL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.eax); bit_start:0),

  (entrytype:0; name:'CX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ecx); bit_start:0),
  (entrytype:0; name:'CH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ecx)+1; bit_start:0),
  (entrytype:0; name:'CL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ecx); bit_start:0),

  (entrytype:0; name:'DX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.edx); bit_start:0),
  (entrytype:0; name:'DH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.edx)+1; bit_start:0),
  (entrytype:0; name:'DL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.edx); bit_start:0),

  (entrytype:0; name:'BX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ebx); bit_start:0),
  (entrytype:0; name:'BH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ebx)+1; bit_start:0),
  (entrytype:0; name:'BL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ebx); bit_start:0),

  (entrytype:0; name:'SP';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.esp); bit_start:0),
  (entrytype:0; name:'BP';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ebp); bit_start:0),
  (entrytype:0; name:'SI';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.esi); bit_start:0),
  (entrytype:0; name:'DI';  size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.edi); bit_start:0)
);

const x86_32_context_controlreg: t_context_element_register=(entrytype:0; name:'ContextFlags'; size:2; displayType: 0; context_offset: integer(@PCONTEXT32(nil)^.ContextFlags); bit_start:0);
{$endif}

  {$ifdef cpu64}
const x86_32_context: array of t_context_element_register=(
  (entrytype:0; name:'EAX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rax); bit_start:0),
  (entrytype:0; name:'EBX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rbx); bit_start:0),
  (entrytype:0; name:'ECX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rcx); bit_start:0),
  (entrytype:0; name:'EDX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rdx); bit_start:0),
  (entrytype:0; name:'ESI'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rsi); bit_start:0),
  (entrytype:0; name:'EDI'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rdi); bit_start:0),
  (entrytype:0; name:'EBP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rbp); bit_start:0),
  (entrytype:0; name:'ESP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rsp); bit_start:0),
  (entrytype:0; name:'EIP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rip); bit_start:0)
);

const x86_32_context_flags:  array of t_context_element_register=(
  (entrytype:1; name:'CF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 0),
  (entrytype:1; name:'PF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 2),
  (entrytype:1; name:'AF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 4),
  (entrytype:1; name:'ZF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 6),
  (entrytype:1; name:'SF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 7),
  (entrytype:1; name:'DF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 10),
  (entrytype:1; name:'OF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 11)
);

const x86_32_context_specialized: array of t_context_element_register=(
 (entrytype:0; name:'CS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegCs); bit_start:0),
 (entrytype:0; name:'SS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegSs); bit_start:0),
 (entrytype:0; name:'DS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegDs); bit_start:0),
 (entrytype:0; name:'ES'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegEs); bit_start:0),
 (entrytype:0; name:'FS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegFs); bit_start:0),
 (entrytype:0; name:'GS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegGs); bit_start:0)
);

const x86_32_context_altnames: array of t_context_element_register=(
  (entrytype:0; name:'AX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rax); bit_start:0),
  (entrytype:0; name:'AH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rax)+1; bit_start:0),
  (entrytype:0; name:'AL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rax); bit_start:0),

  (entrytype:0; name:'CX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rcx); bit_start:0),
  (entrytype:0; name:'CH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rcx)+1; bit_start:0),
  (entrytype:0; name:'CL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rcx); bit_start:0),

  (entrytype:0; name:'DX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdx); bit_start:0),
  (entrytype:0; name:'DH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdx)+1; bit_start:0),
  (entrytype:0; name:'DL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdx); bit_start:0),

  (entrytype:0; name:'BX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbx); bit_start:0),
  (entrytype:0; name:'BH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbx)+1; bit_start:0),
  (entrytype:0; name:'BL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbx); bit_start:0),

  (entrytype:0; name:'SP';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsp); bit_start:0),
  (entrytype:0; name:'BP';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbp); bit_start:0),
  (entrytype:0; name:'SI';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsi); bit_start:0),
  (entrytype:0; name:'DI';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdi); bit_start:0)
);

const x86_32_context_controlreg: t_context_element_register=(entrytype:0; name:'ContextFlags'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.ContextFlags); bit_start:0);

var x86_32_context_fpu, x86_32_context_fpu2: array of t_context_element_register;

const x86_64_context: array of t_context_element_register=(
  (entrytype:0; name:'RAX'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rax); bit_start:0),
  (entrytype:0; name:'RBX'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbx); bit_start:0),
  (entrytype:0; name:'RCX'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rcx); bit_start:0),
  (entrytype:0; name:'RDX'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdx); bit_start:0),
  (entrytype:0; name:'RSI'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsi); bit_start:0),
  (entrytype:0; name:'RDI'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdi); bit_start:0),
  (entrytype:0; name:'RBP'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbp); bit_start:0),
  (entrytype:0; name:'RSP'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsp); bit_start:0),
  (entrytype:0; name:'R8'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R8); bit_start:0),
  (entrytype:0; name:'R9'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R9); bit_start:0),
  (entrytype:0; name:'R10'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R10); bit_start:0),
  (entrytype:0; name:'R11'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R11); bit_start:0),
  (entrytype:0; name:'R12'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R12); bit_start:0),
  (entrytype:0; name:'R13'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R13); bit_start:0),
  (entrytype:0; name:'R14'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R14); bit_start:0),
  (entrytype:0; name:'R15'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R15); bit_start:0),
  (entrytype:0; name:'RIP'; size:8; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rip); bit_start:0)
);

const x86_64_context_altnames: array of t_context_element_register=(
  (entrytype:0; name:'EAX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rax); bit_start:0),
  (entrytype:0; name:'EBX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rbx); bit_start:0),
  (entrytype:0; name:'ECX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rcx); bit_start:0),
  (entrytype:0; name:'EDX'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rdx); bit_start:0),
  (entrytype:0; name:'ESI'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rsi); bit_start:0),
  (entrytype:0; name:'EDI'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rdi); bit_start:0),
  (entrytype:0; name:'EBP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rbp); bit_start:0),
  (entrytype:0; name:'ESP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rsp); bit_start:0),
  (entrytype:0; name:'EIP'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.rip); bit_start:0),

  (entrytype:0; name:'AX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rax); bit_start:0),
  (entrytype:0; name:'AH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rax)+1; bit_start:0),
  (entrytype:0; name:'AL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rax); bit_start:0),

  (entrytype:0; name:'CX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rcx); bit_start:0),
  (entrytype:0; name:'CH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rcx)+1; bit_start:0),
  (entrytype:0; name:'CL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rcx); bit_start:0),

  (entrytype:0; name:'DX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdx); bit_start:0),
  (entrytype:0; name:'DH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdx)+1; bit_start:0),
  (entrytype:0; name:'DL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdx); bit_start:0),

  (entrytype:0; name:'BX';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbx); bit_start:0),
  (entrytype:0; name:'BH';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbx)+1; bit_start:0),
  (entrytype:0; name:'BL';  size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbx); bit_start:0),

  (entrytype:0; name:'SP';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsp); bit_start:0),
  (entrytype:0; name:'SPL'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsp); bit_start:0),
  (entrytype:0; name:'BP';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbp); bit_start:0),
  (entrytype:0; name:'BPL'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rbp); bit_start:0),
  (entrytype:0; name:'SI';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsi); bit_start:0),
  (entrytype:0; name:'SIL'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rsi); bit_start:0),
  (entrytype:0; name:'DI';  size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdi); bit_start:0),
  (entrytype:0; name:'DIL'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.Rdi); bit_start:0),
  (entrytype:0; name:'R8B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R8); bit_start:0),
  (entrytype:0; name:'R8L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R8); bit_start:0),
  (entrytype:0; name:'R8W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R8); bit_start:0),
  (entrytype:0; name:'R8D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R8); bit_start:0),

  (entrytype:0; name:'R9B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R9); bit_start:0),
  (entrytype:0; name:'R9L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R9); bit_start:0),
  (entrytype:0; name:'R9W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R9); bit_start:0),
  (entrytype:0; name:'R9D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R9); bit_start:0),

  (entrytype:0; name:'R10B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R10); bit_start:0),
  (entrytype:0; name:'R10L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R10); bit_start:0),
  (entrytype:0; name:'R10W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R10); bit_start:0),
  (entrytype:0; name:'R10D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R10); bit_start:0),

  (entrytype:0; name:'R11B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R11); bit_start:0),
  (entrytype:0; name:'R11L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R11); bit_start:0),
  (entrytype:0; name:'R11W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R11); bit_start:0),
  (entrytype:0; name:'R11D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R11); bit_start:0),

  (entrytype:0; name:'R12B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R12); bit_start:0),
  (entrytype:0; name:'R12L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R12); bit_start:0),
  (entrytype:0; name:'R12W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R12); bit_start:0),
  (entrytype:0; name:'R12D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R12); bit_start:0),

  (entrytype:0; name:'R13B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R13); bit_start:0),
  (entrytype:0; name:'R13L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R13); bit_start:0),
  (entrytype:0; name:'R13W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R13); bit_start:0),
  (entrytype:0; name:'R13D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R13); bit_start:0),

  (entrytype:0; name:'R14B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R14); bit_start:0),
  (entrytype:0; name:'R14L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R14); bit_start:0),
  (entrytype:0; name:'R14W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R14); bit_start:0),
  (entrytype:0; name:'R14D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R14); bit_start:0),

  (entrytype:0; name:'R15B'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R15); bit_start:0),
  (entrytype:0; name:'R15L'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R15); bit_start:0),
  (entrytype:0; name:'R15W'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R15); bit_start:0),
  (entrytype:0; name:'R15D'; size:4; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.R15); bit_start:0)
);

const x86_64_context_flags:  array of t_context_element_register=(

  (entrytype:1; name:'CF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 0),
  (entrytype:1; name:'PF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 2),
  (entrytype:1; name:'AF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 4),
  (entrytype:1; name:'ZF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 6),
  (entrytype:1; name:'SF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 7),
  (entrytype:1; name:'DF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 10),
  (entrytype:1; name:'OF'; size:1; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.EFlags); bit_start: 11)
);

var x86_64_context_fpu: array of t_context_element_register;

const x86_64_context_specialized: array of t_context_element_register=(
 (entrytype:0; name:'CS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegCs); bit_start:0),
 (entrytype:0; name:'SS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegSs); bit_start:0),
 (entrytype:0; name:'DS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegDs); bit_start:0),
 (entrytype:0; name:'ES'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegEs); bit_start:0),
 (entrytype:0; name:'FS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegFs); bit_start:0),
 (entrytype:0; name:'GS'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.SegGs); bit_start:0)
);
const x86_64_context_controlreg: t_context_element_register=(entrytype:0; name:'ContextFlags'; size:2; displayType: 0; context_offset: integer(@PCONTEXT(nil)^.ContextFlags); bit_start:0);

{$endif}

const
  arm_32_context: array of t_context_element_register = (
    (entrytype: 0; Name: 'ORIG_R0'; size: 4; displayType: 0;
    context_offset: integer(@PARMCONTEXT(nil)^.ORIG_R0); bit_start: 0),
    (entrytype: 0; Name: 'R0'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R0);
    bit_start: 0),
    (entrytype: 0; Name: 'R1'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R1);
    bit_start: 0),
    (entrytype: 0; Name: 'R2'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R2);
    bit_start: 0),
    (entrytype: 0; Name: 'R3'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R3);
    bit_start: 0),
    (entrytype: 0; Name: 'R4'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R4);
    bit_start: 0),
    (entrytype: 0; Name: 'R5'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R5);
    bit_start: 0),
    (entrytype: 0; Name: 'R6'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R6);
    bit_start: 0),
    (entrytype: 0; Name: 'R7'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R7);
    bit_start: 0),
    (entrytype: 0; Name: 'R8'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R8);
    bit_start: 0),
    (entrytype: 0; Name: 'R9'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.R9);
    bit_start: 0),
    (entrytype: 0; Name: 'R10'; size: 4; displayType: 0;
    context_offset: integer(@PARMCONTEXT(nil)^.R10); bit_start: 0),
    (entrytype: 0; Name: 'FP'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.FP);
    bit_start: 0),
    (entrytype: 0; Name: 'IP'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.IP);
    bit_start: 0),
    (entrytype: 0; Name: 'SP'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.SP);
    bit_start: 0),
    (entrytype: 0; Name: 'LR'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.LR);
    bit_start: 0),
    (entrytype: 0; Name: 'PC'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.PC);
    bit_start: 0));

const
  arm_32_context_flags: array of t_context_element_register = (
    (entrytype: 1; Name: 'N'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 31),
    (entrytype: 1; Name: 'Z'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 30),
    (entrytype: 1; Name: 'C'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 29),
    (entrytype: 1; Name: 'V'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 28),
    (entrytype: 1; Name: 'Q'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 27),
    (entrytype: 1; Name: 'J'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 24),
    (entrytype: 1; Name: 'GE'; size: 4; displayType: 0;
    context_offset: integer(@PARMCONTEXT(nil)^.CPSR); bit_start: 16),
    (entrytype: 1; Name: 'E'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 9),
    (entrytype: 1; Name: 'A'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 8),
    (entrytype: 1; Name: 'I'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 7),
    (entrytype: 1; Name: 'F'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 6),
    (entrytype: 1; Name: 'T'; size: 1; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 5),
    (entrytype: 1; Name: 'M'; size: 4; displayType: 0; context_offset: integer(@PARMCONTEXT(nil)^.CPSR);
    bit_start: 0));

var
  arm_32_context_fpu: array of t_context_element_register;

var
  arm_64_context: array of t_context_element_register;

const
  arm_64_context_flags: array of t_context_element_register = (
    (entrytype: 1; Name: 'N'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 31),
    (entrytype: 1; Name: 'Z'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 30),
    (entrytype: 1; Name: 'C'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 29),
    (entrytype: 1; Name: 'V'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 28),
    (entrytype: 1; Name: 'SS'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 21),
    (entrytype: 1; Name: 'IL'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 20),
    (entrytype: 1; Name: 'D'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 9),
    (entrytype: 1; Name: 'A'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 8),
    (entrytype: 1; Name: 'I'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 7),
    (entrytype: 1; Name: 'F'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 6),
    (entrytype: 1; Name: 'M32'; size: 1; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 4),
    (entrytype: 1; Name: 'M'; size: 4; displayType: 0;
    context_offset: integer(@PARM64CONTEXT(nil)^.PSTATE); bit_start: 0));

  {$ifdef darwin}
const arm_64_context_controlreg: t_context_element_register=(entrytype:0; name:'ContextFlags'; size:2; displayType: 0; context_offset: integer(@PARM64CONTEXT(nil)^.ContextFlags); bit_start:0);
{$endif}

var
  arm_64_context_fpu: array of t_context_element_register;

function t_context_element_register.getPointer(context: pointer): pointer;
begin
  Result := pointer(ptruint(context) + context_offset);
end;

function t_context_element_register.get_d_word(context: pointer): dword;
begin
  if entrytype = 0 then
    Result := pdword(getPointer(context))^
  else
    Result := get_flag(context);
end;

function t_context_element_register.get_q_word(context: pointer): qword;
begin
  if entrytype = 0 then
    Result := pqword(getPointer(context))^
  else
    Result := get_flag(context);
end;

function t_context_element_register.getValue(context: pointer): qword;
var
  mask: qword;
  v: qword;
begin
  if entrytype = 0 then
  begin
    case size of
      1: exit(get_d_word(context) and $ff);
      2: exit(get_d_word(context) and $ffff);
      4: exit(get_d_word(context));
      8: exit(get_q_word(context));
      16: exit(get_q_word(context));
      else
      begin
        mask := (1 shl (size * 8)) - 1;
        v := get_q_word(context);
        v := v and mask;
        exit(v);
      end;
    end;
  end
  else
    exit(get_flag(context));
end;

function t_context_element_register.get_value_string(context: pointer): string;
var
  v: qword;
begin
  v := getValue(context);
  if entrytype = 0 then
  begin
    if size >= 4 then
      Result := inttohex(v, 8)
    else
    if size >= 2 then
      Result := inttohex(v, 4)
    else
      Result := inttohex(v, 2);
  end
  else
    Result := IntToStr(v);
end;

function t_context_element_register.get_full_value_string(context: pointer): string;
var
  v: qword;
begin
  v := getValue(context);
  if entrytype = 0 then
  begin
    if size = 8 then
      Result := inttohex(v, 16)
    else
    if size = 4 then
      Result := inttohex(v, 8)
    else
    if size >= 2 then
      Result := inttohex(v, 4)
    else
      Result := inttohex(v, 2);
  end
  else
    Result := IntToStr(v);
end;

procedure t_context_element_register.setValue(context: pointer; Value: qword);
var
  p: pointer;
  v: qword;
  m: qword;
begin
  p := getPointer(context);

  if entrytype = 0 then
  begin
    case size of
      1: pbyte(p)^ := byte(Value);
      2: pword(p)^ := word(Value);
      4: pdword(p)^ := dword(Value);
      8: pqword(p)^ := qword(Value);
      else
      begin
        v := pqword(p)^;
        m := (1 shl (size * 8)) - 1;
        v := v and (not m);
        Value := Value or m;
        pqword(p)^ := v or Value;
      end;
    end;
  end
  else
  begin
    v := pqword(p)^;
    m := (1 shl size) - 1;
    m := m shl bit_start;
    v := v and (not m);

    Value := Value shl bit_start;
    pqword(p)^ := v or Value;
  end;
end;

procedure t_context_element_register.setValue(context: pointer; Value: string);
var
  v: QWORD;
begin
  {$ifndef STANDALONEDEBUG}
  if entrytype = 0 then
    v := symhandler.get_address_from_name(Value)
  else
  {$endif}
    v := StrToInt64(Value);

  setValue(context, v);
end;

function t_context_element_register.get_flag(context: pointer): dword;
var
  p: pointer;
  v: dword;
begin
  if entrytype = 0 then
  begin
    if size = 4 then exit(get_d_word(context))
    else
    if size = 8 then exit(get_q_word(context))
    else
      exit(0);
  end
  else
  begin
    v := pdword(getPointer(context))^;
    exit((v shr bit_start) and ((1 shl size) - 1));
  end;
end;

procedure t_context_info.set_general_purpose_registers(list: p_context_element_register_list);
var
  i: integer;
begin
  general := list;
  for i := 0 to length(list^) - 1 do
  begin
    name_to_entry_lookup.Add(list^[i].Name, @list^[i]);
    f_general_purpose_register_max_char_count :=
      max(f_general_purpose_register_max_char_count, length(list^[i].Name));
  end;
end;

procedure t_context_info.set_altname_registers(list: p_context_element_register_list);
var
  i: integer;
begin
  altgeneral := list;
  for i := 0 to length(list^) - 1 do
    name_to_entry_lookup.Add(list^[i].Name, @list^[i]);
end;

procedure t_context_info.set_general_purpose_flags(list: p_context_element_register_list);
var
  i: integer;
begin
  flags := list;
  for i := 0 to length(list^) - 1 do
  begin
    name_to_entry_lookup.Add(list^[i].Name, @list^[i]);
    f_general_purpose_flag_max_char_count :=
      max(f_general_purpose_flag_max_char_count, length(list^[i].Name));
  end;
end;

procedure t_context_info.set_floating_point_registers(list: p_context_element_register_list);
var
  i: integer;
begin
  mainfpu := list;
  for i := 0 to length(list^) - 1 do
    name_to_entry_lookup.Add(list^[i].Name, @list^[i]);
end;

procedure t_context_info.set_specialized_registers(list: p_context_element_register_list);
var
  i: integer;
begin
  specialized := list;
  for i := 0 to length(list^) - 1 do
    name_to_entry_lookup.Add(list^[i].Name, @list^[i]);
end;

procedure t_context_info.set_secondary_floating_point_registers(
  list: p_context_element_register_list);
var
  i: integer;
begin
  secondaryfpu := list;
  for i := 0 to length(list^) - 1 do
    name_to_entry_lookup.Add(list^[i].Name, @list^[i]);
end;

function t_context_info.get_general_purpose_registers: p_context_element_register_list;
begin
  Result := general;
end;

function t_context_info.get_general_purpose_flags: p_context_element_register_list;
begin
  Result := flags;
end;

function t_context_info.get_floating_point_registers: p_context_element_register_list;
begin
  Result := mainfpu;
end;

function t_context_info.get_specialized_registers: p_context_element_register_list;
begin
  Result := specialized;
end;

function t_context_info.get_alternate_floating_point_registers: p_context_element_register_list;
begin
  Result := secondaryfpu;
end;

function t_context_info.get_floating_point_register_set_name: string;
begin
  Result := mainfpuname;
end;

function t_context_info.get_alternate_floating_point_register_set_name: string;
begin
  Result := secondaryfpuname;
end;

function t_context_info.getRegister(regname: string): p_context_element_register;
begin
  Result := name_to_entry_lookup.Data[regname];
end;

function t_context_info.getCopy(context: pointer): pointer;
begin
  getmem(Result, contextsize + 64);
  copymemory(Result, context, contextsize);
end;

function t_context_info.is_different(context1, context2: pointer): boolean;
begin
  Result := not CompareMem(context1, context2, contextsize);
end;

procedure t_context_info.setcontextflags(context: pointer; contextflags: qword);
begin
  if f_context_flags_field <> nil then
    f_context_flags_field^.setValue(context, contextflags);

end;

constructor t_context_info.Create;
begin
  name_to_entry_lookup := TStringHashList.Create(False);
end;

destructor t_context_info.Destroy;
begin
  if name_to_entry_lookup <> nil then
    FreeAndNil(name_to_entry_lookup);
end;

function get_best_context_handler: t_context_info;
begin
  Result := nil;
  if specialized_context_info <> nil then
    exit(specialized_context_info);

  {$ifndef STANDALONEDEBUG}
  if processhandler.system_architecture = arch_x86 then
  begin
    {$ifdef cpu64}
    if processhandler.is64Bit then
      result:=context_info_x86_64
    else
{$endif}
    Result := context_info_x86_32;
  end
  else
  begin
    if processhandler.is64Bit then
      Result := context_info_arm_64
    else
      Result := context_info_arm_32;
  end;
  {$endif}
end;

procedure set_specialized_contex_handler(handler: t_context_info);
begin
  specialized_context_info := handler;
end;

procedure init_context_infos;
var
  i: integer;
  e: t_context_element_register;
begin
  {$ifdef cpu32}
  context_info_x86_32:=t_context_info.Create;
  context_info_x86_32.Name:='ContextInfo_X86_64';
  context_info_x86_32.fcontextsize:=sizeof(CONTEXT32);
  context_info_x86_32.set_general_purpose_registers(@x86_32_context);
  context_info_x86_32.set_general_purpose_flags(@x86_32_context_flags);
  context_info_x86_32.set_specialized_registers(@x86_32_context_specialized);
  context_info_x86_32.set_altname_registers(@x86_32_context_altnames);

  setlength(x86_32_context_fpu, 8);

  e.entrytype:=0;
  e.size:=16;
  e.displayType:=0;

  for i:=0 to 7 do
  begin
    e.name:='XMM'+inttostr(i);
    e.context_offset:=integer(@PCONTEXT32(nil)^.Ext.XmmRegisters[i]);
  end;

  context_info_x86_32.set_floating_point_registers(@x86_32_context_fpu);

  e.entrytype:=0;
  e.size:=10;
  e.displayType:=0;
  setlength(x86_32_context_fpu2,8);

  for i:=0 to 7 do
  begin
    e.name:='FP('+inttostr(i)+')';
    e.context_offset:=integer(@PCONTEXT32(nil)^.FloatSave.RegisterArea[i*10]);
    x86_32_context_fpu2[i]:=e;
  end;
  context_info_x86_32.set_secondary_floating_point_registers(@x86_32_context_fpu2);
  context_info_x86_32.secondaryfpuname:='FPU';

  context_info_x86_32.f_instruction_pointer_register:=context_info_x86_32.getRegister('EIP');
  context_info_x86_32.f_stack_pointer_register:=context_info_x86_32.getRegister('ESP');
  context_info_x86_32.f_frame_pointer_register:=context_info_x86_32.getRegister('EBP');
  context_info_x86_32.f_context_flags_field:=@x86_32_context_controlreg;

{$endif}

  {$ifdef cpu64}
  context_info_x86_32:=t_context_info.Create;
  context_info_x86_32.Name:='ContextInfo_X86_32';
  context_info_x86_32.fContextSize:=sizeof(CONTEXT);
  context_info_x86_32.set_general_purpose_registers(@x86_32_context);
  context_info_x86_32.set_general_purpose_flags(@x86_32_context_flags);
  context_info_x86_32.set_specialized_registers(@x86_32_context_specialized);
  context_info_x86_32.set_altname_registers(@x86_32_context_altnames);

  setlength(x86_32_context_fpu, 8);

  e.entrytype:=0;
  e.size:=16;
  e.displayType:=0;

  for i:=0 to 7 do
  begin
    e.name:='XMM'+inttostr(i);
    e.context_offset:=integer(@PCONTEXT(nil)^.FltSave.XmmRegisters[i]);
    x86_32_context_fpu[i]:=e;
  end;
  context_info_x86_32.set_floating_point_registers(@x86_32_context_fpu);
  context_info_x86_32.mainfpuname:='XMM';

  setlength(x86_32_context_fpu2, 8);

  e.entrytype:=0;
  e.size:=10;
  e.displayType:=0;

  for i:=0 to 7 do
  begin
    e.name:='FP'+inttostr(i);
    e.context_offset:=integer(@PCONTEXT(nil)^.FltSave.FloatRegisters[i]);
    x86_32_context_fpu2[i]:=e;
    context_info_x86_32.name_to_entry_lookup.Add(e.name,@x86_32_context_fpu2[i]);
  end;
  context_info_x86_32.set_secondary_floating_point_registers(@x86_32_context_fpu2);
  context_info_x86_32.secondaryfpuname:='FPU';
  context_info_x86_32.f_instruction_pointer_register:=context_info_x86_32.getRegister('EIP');
  context_info_x86_32.f_stack_pointer_register:=context_info_x86_32.getRegister('ESP');
  context_info_x86_32.f_frame_pointer_register:=context_info_x86_32.getRegister('EBP');
  context_info_x86_32.f_context_flags_field:=@x86_32_context_controlreg;

  context_info_x86_64:=t_context_info.Create;
  context_info_x86_64.Name:='ContextInfo_X86_64';
  context_info_x86_64.fContextSize:=sizeof(CONTEXT);
  context_info_x86_64.set_general_purpose_registers(@x86_64_context);
  context_info_x86_64.set_general_purpose_flags(@x86_64_context_flags);
  context_info_x86_64.set_specialized_registers(@x86_64_context_specialized);
  context_info_x86_64.set_altname_registers(@x86_64_context_altnames);

  setlength(x86_64_context_fpu, 16);

  e.entrytype:=0;
  e.size:=16;
  e.displayType:=0;

  for i:=0 to 15 do
  begin
    e.name:='XMM'+inttostr(i);
    e.context_offset:=integer(@PCONTEXT(nil)^.FltSave.XmmRegisters[i]);
    x86_64_context_fpu[i]:=e;

    context_info_x86_64.name_to_entry_lookup.Add('YMM'+inttostr(i),@x86_64_context_fpu[i]);
  end;

  context_info_x86_64.set_floating_point_registers(@x86_64_context_fpu);

  context_info_x86_64.set_secondary_floating_point_registers(@x86_32_context_fpu2);
  context_info_x86_64.secondaryfpuname:='FPU';
  context_info_x86_64.f_instruction_pointer_register:=context_info_x86_64.getRegister('RIP');
  context_info_x86_64.f_stack_pointer_register:=context_info_x86_64.getRegister('RSP');
  context_info_x86_64.f_frame_pointer_register:=context_info_x86_64.getRegister('RBP');
  context_info_x86_64.f_context_flags_field:=@x86_64_context_controlreg;
{$endif}

  context_info_arm_32 := t_context_info.Create;
  context_info_arm_32.Name := 'ContextInfo_ARM_32';
  context_info_arm_32.fContextSize := sizeof(TARMCONTEXT);
  context_info_arm_32.set_general_purpose_registers(@arm_32_context);
  context_info_arm_32.set_general_purpose_flags(@arm_32_context_flags);
  setlength(arm_32_context_fpu, 32);

  e.entrytype := 0;
  e.size := 8;
  e.displayType := 0;
  for i := 0 to 31 do
  begin
    e.Name := 'VFP-D32' + IntToStr(i);
    e.context_offset := integer(@PARMCONTEXT(nil)^.fpu[i]);
    arm_32_context_fpu[i] := e;
  end;
  context_info_arm_32.set_floating_point_registers(@arm_32_context_fpu);
  context_info_arm_32.f_instruction_pointer_register := context_info_arm_32.getRegister('PC');
  context_info_arm_32.f_stack_pointer_register := context_info_arm_32.getRegister('SP');

  context_info_arm_64 := t_context_info.Create;
  context_info_arm_64.Name := 'ContextInfo_ARM_64';
  context_info_arm_64.fcontextsize := sizeof(TARM64CONTEXT);

  setlength(arm_64_context, 33);
  ZeroMemory(@e, sizeof(e));
  e.entrytype := 0;
  e.size := 8;
  e.displayType := 0;
  for i := 0 to 30 do
  begin
    e.Name := 'X' + IntToStr(i);
    e.context_offset := integer(@PARM64CONTEXT(nil)^.regs.X[i]);
    arm_64_context[i] := e;
  end;

  e.Name := 'SP';
  e.context_offset := integer(@PARM64CONTEXT(nil)^.SP);
  arm_64_context[31] := e;

  e.Name := 'PC';
  e.context_offset := integer(@PARM64CONTEXT(nil)^.PC);
  arm_64_context[32] := e;

  context_info_arm_64.set_general_purpose_registers(@arm_64_context);
  context_info_arm_64.set_general_purpose_flags(@arm_64_context_flags);

  setlength(arm_64_context_fpu, 32);
  e.size := 16;
  for i := 0 to 30 do
  begin
    e.Name := 'V' + IntToStr(i);
    e.context_offset := integer(@PARM64CONTEXT(nil)^.fp.vregs[i]);
    arm_64_context_fpu[i] := e;
  end;
  context_info_arm_64.set_floating_point_registers(@arm_64_context_fpu);
  context_info_arm_64.f_instruction_pointer_register := context_info_arm_64.getRegister('PC');
  context_info_arm_64.f_stack_pointer_register := context_info_arm_64.getRegister('SP');
  context_info_arm_64.f_frame_pointer_register := context_info_arm_64.getRegister('FP');
  {$ifdef darwin}
  context_info_arm_64.f_context_flags_field:=@arm_64_context_controlreg;
{$endif}
end;

initialization
  init_context_infos;

end.
