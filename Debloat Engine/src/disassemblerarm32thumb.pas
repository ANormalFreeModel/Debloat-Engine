
unit disassemblerArm32Thumb;

{$mode objfpc}{$H+}
{$WARN 3177 off : Some fields coming after "$1" were not initialized}
interface

uses
  Classes, SysUtils, LastDisassembleData;

type
  t_instruction_group_pointer_type = (igp_group, igp_instructions);
  t_instruction_group = record
    mask: DWORD;
    value: DWORD;
    list: pointer;
    listType: t_instruction_group_pointer_type;
    name: string;
  end;
  t_instruction_group_array = array of t_instruction_group;
  p_instruction_group_array = ^t_instruction_group_array;

  t_indexed_parameter = (ind_no, ind_index, ind_stop, ind_stopexp, ind_single, ind_singleexp);
  t_thumb_parameter_type = (pt_rreg3,
                       pt_rreg3_same,
                       pt_rreg3_exp,
                       pt_rreg3_1,
                       pt_rreg4,

                       pt_spreg,
                       pt_imm_val0,
                       pt_imm,
                       pt_imm5_1_shl1_label,
                       pt_imm_shl2_poslabel,
                       pt_imm_shl2,
                       pt_immx,
                       pt_simm_shl1_label,
                       pt_reglist13,
                       pt_reglist8,
                       pt_reglist8_exclude_rreg3,
                       pt_reglist8_with_extra,
                       pt_cond,

                       pt_const_thumb,
                       pt_const_thumb_noenc,
                       pt_const_thumb_noenc16,
                       pt_const_thumb_poslabel,
                       pt_const_thumb_neglabel,

                       pt_shift5_thumb
);

  ta_parameters = record
    ptype: t_thumb_parameter_type;
    offset: dword;
    maxval: dword;
    extra:  qword;
    optional: boolean;
    defvalue: integer;
    index: t_indexed_parameter;
  end;

  ta_parameters_list = array of ta_parameters;

  t_instruction_use = (iu_both = 0, iu_assembler = 1, iu_disassembler = 2);

  t_opcode_additions = (
                    opa_s20,
                    opa_it_cond_s,
                    opa_tcond8

);

  p_opcode_array = ^t_opcode_array;
  TOpcode = record
    mnemonic: string;
    additions: set of t_opcode_additions;
    params: ta_parameters_list;
    mask: DWORD;
    value:DWORD;
    use: t_instruction_use;
    alt: p_opcode_array;
  end;
  p_opcode = ^TOpcode;
  t_opcode_array = array of TOpcode;

  e_invalid_instruction = class(Exception);

  t_thumb_parameter_types = set of t_thumb_parameter_type;

  t_thumb_instructionset = object
  private
    address: dword;
    opcode: uint32;
    size: integer;

    procedure init_thumb_support;

    function parse_parameters_for_disassembler(plist: ta_parameters_list): boolean;
    function scan_opcode_list(const list: t_opcode_array): boolean;
    function scan_group_list(const list: t_instruction_group_array): boolean;

    function parse_parameter_for_assembler(param:ta_parameters; paramstr: string): boolean;
    function guess_types(param: string): t_thumb_parameter_types;
  public
    LastDisassembleData: t_last_disassemble_data;
    function disassemble(var disassemble_address: ptruint{$ifdef armdev}; _opcode: dword{$endif}): string;
    function assemble(_address: ptruint; instruction: string): DWORD;
  end;

  {$ifdef armdev}
  procedure get_thumb_instructions_assembler_list_debug(r: tstrings);
  {$endif}

implementation

{$ifndef armdev}
uses math, NewKernelHandler, ProcessHandlerUnit, StringHashList;
{$else}
uses StringHashList, math, windows, Rtti, RttiUtils, TypInfo;
{$endif}

const
  arm_registers : array [0..15] of string = ('R0', 'R1', 'R2', 'R3', 'R4', 'R5', 'R6', 'R7', 'R8', 'R9', 'R10', 'FP', 'IP', 'SP', 'LR', 'PC');
  arm_conditions: array [0..15] of string = ('EQ', 'NE', 'CS', 'CC', 'MI', 'PL', 'VS', 'VC', 'HI', 'LS', 'GE', 'LT', 'GT', 'LE', '', 'NV');

  thumb_instructions_base16: array of TOpcode = (
    (mnemonic:'LDR';  additions:[];  params:((ptype:pt_rreg3; offset:8; maxval:7), (ptype:pt_imm_shl2_poslabel; offset:0; maxval:255));          mask: %1111100000000000; value: %0100100000000000),
    (mnemonic:'ADR';  additions:[];  params:((ptype:pt_rreg3; offset:8; maxval:7), (ptype:pt_imm_shl2_poslabel; offset:0; maxval:255));          mask: %1111100000000000; value: %1010000000000000),
    (mnemonic:'ADD';  additions:[];  params:((ptype:pt_rreg3; offset:8; maxval:7), (ptype:pt_spreg), (ptype:pt_imm_shl2; offset:0; maxval:255)); mask: %1111100000000000; value: %1010100000000000),
    (mnemonic:'STM';  additions:[];  params:((ptype:pt_rreg3_exp; offset:8; maxval:7), (ptype:pt_reglist13; offset:0));                          mask: %1111100000000000; value: %1100000000000000),
    (mnemonic:'LDM';  additions:[];  params:((ptype:pt_rreg3_exp; offset:8; maxval:7), (ptype:pt_reglist8_exclude_rreg3; offset:0;maxval:0; extra:8));   mask: %1111100000000000; value: %1100100000000000),
    (mnemonic:'B';    additions:[];  params:((ptype:pt_simm_shl1_label; offset:0; maxval:$7ff));                                                 mask: %1111100000000000; value: %1110000000000000)
);

  thumb_instructions_miscellaneous16_bit_instructions: array of TOpcode = (

    (mnemonic:'ADD';  additions:[];  params:((ptype:pt_spreg), (ptype:pt_spreg), (ptype:pt_imm_shl2; offset:0; maxval:127));  mask: %1111111110000000; value: %1011000000000000),
    (mnemonic:'SUB';  additions:[];  params:((ptype:pt_spreg), (ptype:pt_spreg), (ptype:pt_imm_shl2; offset:0; maxval:127));  mask: %1111111110000000; value: %1011000010000000),

    (mnemonic:'CBZ'; additions:[];params:((ptype:pt_rreg3;offset:0), (ptype:pt_imm5_1_shl1_label;offset:3;maxval:$1f;extra:9));mask: %1111110100000000; value: %1011000100000000),
    (mnemonic:'CBNZ';additions:[];params:((ptype:pt_rreg3;offset:0), (ptype:pt_imm5_1_shl1_label;offset:3;maxval:$1f;extra:9));mask: %1111110100000000; value: %1011100100000000),

    (mnemonic:'PUSH'; additions:[];  params:((ptype:pt_reglist8_with_extra; offset:0; maxval:0; extra:$080e));                 mask: %1111111000000000; value: %1011010000000000),
    (mnemonic:'SETEND'; additions:[];  params:((ptype:pt_imm; offset:3; maxval:1));                                           mask: %1111111111110111; value: %1011011001010000),

    (mnemonic:'CPS'; additions:[];  params:();                                                                                mask: %1111111111101000; value: %1011011001100000),

    (mnemonic:'REV';  additions:[];params:((ptype:pt_rreg3;offset:0), (ptype:pt_rreg3;offset:3));                              mask: %1111111111000000; value: %1011101000000000),
    (mnemonic:'REV16';additions:[];params:((ptype:pt_rreg3;offset:0), (ptype:pt_rreg3;offset:3));                              mask: %1111111111000000; value: %1011101001000000),
    (mnemonic:'REVSH';additions:[];params:((ptype:pt_rreg3;offset:0), (ptype:pt_rreg3;offset:3));                              mask: %1111111111000000; value: %1011101011000000),

    (mnemonic:'POP'; additions:[];  params:((ptype:pt_reglist8_with_extra; offset:0; maxval:0; extra:$080f));                  mask: %1111111000000000; value: %1011110000000000),

    (mnemonic:'BKPT'; additions:[]; params:((ptype:pt_imm; offset:0; maxval:255));                                            mask: %1111111100000000; value: %1011111000000000),

    (mnemonic:'NOP'; additions:[]; params:();                                                                                 mask: %1111111111111111; value: %1011111100000000),
    (mnemonic:'YIELD'; additions:[]; params:();                                                                               mask: %1111111111111111; value: %1011111100010000),
    (mnemonic:'WFE'; additions:[]; params:();                                                                                 mask: %1111111111111111; value: %1011111100100000),
    (mnemonic:'WFI'; additions:[]; params:();                                                                                 mask: %1111111111111111; value: %1011111100110000),
    (mnemonic:'SEV'; additions:[]; params:();                                                                                 mask: %1111111111111111; value: %1011111101000000),

    (mnemonic:'IT'; additions:[];  params:((ptype:pt_cond; offset:4; maxval:15), (ptype:pt_imm; offset:0; maxval:15));        mask: %1111111100000000; value: %1011111100000000)

);

  thumb_instructions_shift_add_subtract_move_and_compare16:array of TOpcode = (

    (mnemonic:'MOVS'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                                    mask: %1111111111000000; value: %0000000000000000),
    (mnemonic:'LSL';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_imm; offset:5; maxval: 63));  mask: %1111100000000000; value: %0000000000000000),
    (mnemonic:'LSR';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_imm; offset:5; maxval: 63));  mask: %1111100000000000; value: %0000100000000000),
    (mnemonic:'ASR';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_imm; offset:5; maxval: 63));  mask: %1111100000000000; value: %0001000000000000),
    (mnemonic:'ADD';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_rreg3; offset:6));            mask: %1111111000000000; value: %0001100000000000),
    (mnemonic:'SUB';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_rreg3; offset:6));            mask: %1111111000000000; value: %0001111000000000),
    (mnemonic:'MOV';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:8), (ptype:pt_imm; offset:0; maxval: 255));                             mask: %1111100000000000; value: %0010000000000000),
    (mnemonic:'CMP';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:8), (ptype:pt_imm; offset:0; maxval: 255));                             mask: %1111100000000000; value: %0010100000000000),
    (mnemonic:'ADD';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_imm; offset:6; maxval: 7));   mask: %1111111000000000; value: %0001110000000000),
    (mnemonic:'ADD';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:8), (ptype:pt_imm; offset:6; maxval: 255));                             mask: %1111100000000000; value: %0011000000000000),
    (mnemonic:'SUB';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_imm; offset:6; maxval: 7));   mask: %1111111000000000; value: %0001111000000000),
    (mnemonic:'SUB';  additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:8), (ptype:pt_imm; offset:6; maxval: 255));                             mask: %1111100000000000; value: %0011100000000000)
);

  thumb_instructions_data_processing16:array of TOpcode = (

    (mnemonic:'AND'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000000000000),
    (mnemonic:'EOR'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000001000000),
    (mnemonic:'LSL'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000010000000),
    (mnemonic:'LSR'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000011000000),
    (mnemonic:'ASR'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000100000000),
    (mnemonic:'ADC'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000101000000),
    (mnemonic:'SBC'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000110000000),
    (mnemonic:'ROR'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100000111000000),
    (mnemonic:'TST'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100001000000000),
    (mnemonic:'RSB'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_imm_val0));            mask: %1111111111000000; value: %0100001001000000),
    (mnemonic:'CMP'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100001010000000),
    (mnemonic:'CMN'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100001011000000),
    (mnemonic:'ORR'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100001100000000),
    (mnemonic:'MUL'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100001101000000),
    (mnemonic:'BIC'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3), (ptype:pt_rreg3_same; offset:0));mask: %1111111111000000; value: %0100001110000000),
    (mnemonic:'MVN'; additions:[opa_it_cond_s];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3));                                 mask: %1111111111000000; value: %0100001111000000)
);

  thumb_instructions_special_data_instructions_and_branch_and_exchange16:array of TOpcode = (

    (mnemonic:'ADD';  additions:[];  params:((ptype:pt_rreg3_1; offset:0; maxval:15; extra:7), (ptype:pt_rreg4; offset:3));     mask: %1111111100000000; value: %0100010000000000),
    (mnemonic:'CMP';  additions:[];  params:((ptype:pt_rreg3_1; offset:0; maxval:15; extra:7), (ptype:pt_rreg4; offset:3));     mask: %1111111100000000; value: %0100010100000000),
    (mnemonic:'MOV';  additions:[];  params:((ptype:pt_rreg3_1; offset:0; maxval:15; extra:7), (ptype:pt_rreg4; offset:3));     mask: %1111111100000000; value: %0100011000000000),
    (mnemonic:'BX';   additions:[];  params:((ptype:pt_rreg4; offset:3));                                                       mask: %1111111110000111; value: %0100011100000000),
    (mnemonic:'BLX';  additions:[];  params:((ptype:pt_rreg4; offset:3));                                                       mask: %1111111110000111; value: %0100011110000000)
);

  thumb_instructions_load_store_single_data_item:array of TOpcode = (

    (mnemonic:'STR';  additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101000000000000),
    (mnemonic:'STRH'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101001000000000),
    (mnemonic:'STRB'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101010000000000),
    (mnemonic:'LDRSB';additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101011000000000),
    (mnemonic:'LDR';  additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101100000000000),
    (mnemonic:'LDRH'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101101000000000),
    (mnemonic:'LDRB'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101110000000000),
    (mnemonic:'LDRSH';additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_rreg3; offset:6; maxval:7; extra:0; optional:false; defvalue:0; index: ind_stop));   mask: %1111111000000000; value: %0101111000000000),

    (mnemonic:'STR';  additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %0110000000000000),
    (mnemonic:'LDR';  additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %0110100000000000),

    (mnemonic:'STRB'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %0111000000000000),
    (mnemonic:'LDRB'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %0111100000000000),

    (mnemonic:'STRH'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %1000000000000000),
    (mnemonic:'LDRH'; additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %1000100000000000),

    (mnemonic:'STR';  additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %1001000000000000),
    (mnemonic:'LDR';  additions:[];  params:((ptype:pt_rreg3; offset:0), (ptype:pt_rreg3; offset:3; maxval:7; extra:0; optional:false; defvalue:0; index: ind_index), (ptype:pt_imm_shl2;offset:6; maxval:$1f; extra:0; optional:true; defvalue:0; index: ind_stop));mask: %1111100000000000; value: %1001100000000000)

);

  thumb_instructions_conditional_branch_and_supervisor_call16: array of TOpcode = (

    (mnemonic:'UDF';  additions:[];  params:((ptype:pt_imm; offset:0; maxval:255));                      mask: %1111111100000000; value: %1101111000000000),
    (mnemonic:'SVC';  additions:[];  params:((ptype:pt_imm; offset:0; maxval:255));                      mask: %1111111100000000; value: %1101111100000000),
    (mnemonic:'B';    additions:[opa_tcond8]; params:((ptype:pt_simm_shl1_label; offset:0; maxval:255)); mask: %1111000000000000; value: %1101000000000000)
);

  thumb_instructions_undefined: array of TOpcode = (
    (mnemonic:'UNDEFINED';  additions:[];  params:();  mask: %00000000000000000000000000000000; value: %00000000000000000000000000000000)
);

  thumb_instructions_data_processing_modified_immediate: array of TOpcode = (

    (mnemonic:'TST';  additions:[]; params:((ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb));                                    mask: %11111011111100001000111100000000; value: %11110000000100000000111100000000),
    (mnemonic:'TEQ';  additions:[]; params:((ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb));                                    mask: %11111011111100001000111100000000; value: %11110000100100000000111100000000),
    (mnemonic:'CMN';  additions:[]; params:((ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb));                                    mask: %11111011111100001000111100000000; value: %11110001000100000000111100000000),
    (mnemonic:'CMP';  additions:[]; params:((ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb));                                    mask: %11111011111100001000111100000000; value: %11110001101100000000111100000000),
    (mnemonic:'MOV';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_const_thumb));                              mask: %11111011111011111000000000000000; value: %11110000010011110000000000000000),
    (mnemonic:'MVN';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_const_thumb));                              mask: %11111011111011111000000000000000; value: %11110000011011110000000000000000),
    (mnemonic:'AND';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110000000000000000000000000000),
    (mnemonic:'BIC';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110000001000000000000000000000),
    (mnemonic:'ORR';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110000010000000000000000000000),
    (mnemonic:'ORN';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110000011000000000000000000000),
    (mnemonic:'EOR';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110000100000000000000000000000),
    (mnemonic:'ADD';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110001000000000000000000000000),
    (mnemonic:'ADC';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110001010000000000000000000000),
    (mnemonic:'SBC';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110001011000000000000000000000),
    (mnemonic:'SUB';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110001101000000000000000000000),
    (mnemonic:'RSB';  additions:[opa_s20]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb)); mask: %11111011111000001000000000000000; value: %11110001110000000000000000000000)
);

  thumb_instructions_data_processing_plain_binary_immediate: array of TOpcode = (

    (mnemonic:'ADR.W';additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_const_thumb_poslabel));                          mask: %11111011111111111000000000000000; value: %11110010000011110000000000000000),
    (mnemonic:'ADR.W';additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_const_thumb_neglabel));                          mask: %11111011111111111000000000000000; value: %11110010101011110000000000000000),
    (mnemonic:'ADDW'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb_noenc)); mask: %11111011111100001000000000000000; value: %11110010000000000000000000000000),
    (mnemonic:'MOVW'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_const_thumb_noenc16));                           mask: %11111011111100001000000000000000; value: %11110010010000000000000000000000),
    (mnemonic:'SUBW'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_const_thumb_noenc)); mask: %11111011111100001000000000000000; value: %11110010101000000000000000000000),
    (mnemonic:'MOVT'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_const_thumb_noenc16));                           mask: %11111011111100001000000000000000; value: %11110010110000000000000000000000),

    (mnemonic:'SBFX'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_immx; offset:$00000c06; maxval:$00000302), (ptype:pt_imm; offset:0; maxval:$1f)); mask: %11111111111100001000000000100000; value: %11110011010000000000000000000000),
    (mnemonic:'SSAT16';additions:[];params:((ptype:pt_rreg4; offset:8), (ptype:pt_imm; offset:0; maxval:$f), (ptype:pt_rreg4; offset:16));                                                       mask: %11111111111100001111000011110000; value: %11110011001000000000000000000000),
    (mnemonic:'SSAT'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_imm; offset:0; maxval:$1f), (ptype:pt_rreg4; offset:16), (ptype:pt_shift5_thumb; offset:4));                   mask: %11111111110100001000000000100000; value: %11110011000000000000000000000000),

    (mnemonic:'BFC'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_immx; offset:$00000c06; maxval:$00000302), (ptype:pt_imm; offset:0; maxval:$1f));                              mask: %11111111111111111000000000100000; value: %11110011011011110000000000000000),
    (mnemonic:'BFI'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_immx; offset:$00000c06; maxval:$00000302), (ptype:pt_imm; offset:0; maxval:$1f));  mask: %11111111111100001000000000100000; value: %11110011011000000000000000000000),

    (mnemonic:'USAT16';additions:[];params:((ptype:pt_rreg4; offset:8), (ptype:pt_imm; offset:0; maxval:$f), (ptype:pt_rreg4; offset:16));                                                       mask: %11111111111100001111000011110000; value: %11110011101000000000000000000000),
    (mnemonic:'USAT'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_imm; offset:0; maxval:$1f), (ptype:pt_rreg4; offset:16), (ptype:pt_shift5_thumb; offset:4));                   mask: %11111111110100001000000000100000; value: %11110011100000000000000000000000),

    (mnemonic:'UBFX'; additions:[]; params:((ptype:pt_rreg4; offset:8), (ptype:pt_rreg4; offset:16), (ptype:pt_immx; offset:$00000c06; maxval:$00000302), (ptype:pt_imm; offset:0; maxval:$1f)); mask: %11111111111100001000000000100000; value: %11110011110000000000000000000000)

);

  thumb_instructions_branches_and_miscellaneous_control:array of TOpcode = ();

  thumb_instructions_load_store_multiple32: array of TOpcode = ();
  thumb_instructions_load_store_dual_load_store_exclusive_table_branch32: array of TOpcode = ();
  thumb_instructions_data_processing_shifted_register: array of TOpcode = ();

  thumb_instructions_store_single_data_item: array of TOpcode = ();
  thumb_instructions_load_byte_memory_hints: array of TOpcode = ();
  thumb_instructions_load_half_word_memory_hints: array of TOpcode = ();
  thumb_instructions_load_word:   array of TOpcode = ();
  thumb_instructions_multiply_multiply_accumulate_and_absole_difference:array of TOpcode = ();
  thumb_instructions_long_multiply_long_multiply_accumulate_and_divide:array of TOpcode = ();

  thumb_instructions_change_processor_state:array of TOpcode = ();
  thumb_instructions_miscellaneous_control_instructions:array of TOpcode = ();

  thumb_group_base16: array of t_instruction_group = (
    (mask:%1111110000000000; value: %0100000000000000; list: @thumb_instructions_data_processing16; listType: igp_instructions; name: 'ThumbInstructionsDataProcessing'),
    (mask:%1111110000000000; value: %0100010000000000; list: @thumb_instructions_special_data_instructions_and_branch_and_exchange16; listType: igp_instructions; name: 'ThumbGroupSpecialDataInstructionsAndBranchAndExchange'),
    (mask:%1111100000000000; value: %0100100000000000; list: @thumb_instructions_base16; listType: igp_instructions; name: 'ThumbInstructionsBase16'),
    (mask:%1111100000000000; value: %1010000000000000; list: @thumb_instructions_base16; listType: igp_instructions; name: 'ThumbInstructionsBase16'),
    (mask:%1111100000000000; value: %1010100000000000; list: @thumb_instructions_base16; listType: igp_instructions; name: 'ThumbInstructionsBase16'),
    (mask:%1111100000000000; value: %1100000000000000; list: @thumb_instructions_base16; listType: igp_instructions; name: 'ThumbInstructionsBase16'),
    (mask:%1111100000000000; value: %1100100000000000; list: @thumb_instructions_base16; listType: igp_instructions; name: 'ThumbInstructionsBase16'),
    (mask:%1111100000000000; value: %1110000000000000; list: @thumb_instructions_base16; listType: igp_instructions; name: 'ThumbInstructionsBase16'),

    (mask:%1111000000000000; value: %1011000000000000; list: @thumb_instructions_miscellaneous16_bit_instructions; listType: igp_instructions; name: 'ThumbInstructionsMiscellaneous16BitInstructions'),

    (mask:%1111000000000000; value: %1101000000000000; list: @thumb_instructions_conditional_branch_and_supervisor_call16; listType: igp_instructions; name: 'ThumbGroupConditionalBranchAndSupervisorCall'),

    (mask:%1111000000000000; value: %0101000000000000; list: @thumb_instructions_load_store_single_data_item; listType: igp_instructions; name: 'ThumbInstructionsLoadStoreSingleDataItem'),
    (mask:%1110000000000000; value: %0110000000000000; list: @thumb_instructions_load_store_single_data_item; listType: igp_instructions; name: 'ThumbInstructionsLoadStoreSingleDataItem'),
    (mask:%1110000000000000; value: %1000000000000000; list: @thumb_instructions_load_store_single_data_item; listType: igp_instructions; name: 'ThumbInstructionsLoadStoreSingleDataItem'),

    (mask:%1100000000000000; value: %0000000000000000; list: @thumb_instructions_shift_add_subtract_move_and_compare16; listType: igp_instructions; name: 'ThumbInstructionsShiftAddSubtractMoveAndCompare')
);

  thumb_group_coprocessor_advanced_simd_and_floating_point_instructions: array of t_instruction_group = ();

  thumb_group_branches_and_miscellaneous_control: array of t_instruction_group = (

    (mask:%11111111111100001101000000000000; value: %11110011101000001000000000000000; list: @thumb_instructions_change_processor_state; listType: igp_instructions; name: 'ThumbInstructionsChangeProcessorState'),
    (mask:%11111111111100001101000000000000; value: %11110011101100001000000000000000; list: @thumb_instructions_miscellaneous_control_instructions; listType: igp_instructions; name: 'ThumbInstructionsMiscellaneousControlInstructions'),
    (mask:%00000000000000000000000000000000; value: %00000000000000000000000000000000; list: @thumb_instructions_branches_and_miscellaneous_control; listType: igp_instructions; name: 'ThumbInstructionsBranchesAndMiscellaneousControl')
);

  thumb_group_advanced_simd_element_or_structure_load_store_instructions: array of t_instruction_group = ();
  thumb_group_data_processing_register: array of t_instruction_group = ();

  thumb_group_base32: array of t_instruction_group = (

    (mask:%11111110010000000000000000000000; value: %11101000000000000000000000000000; list: @thumb_instructions_load_store_multiple32; listType: igp_instructions; name: 'ThumbInstructionsLoadStoreMultiple32'),
    (mask:%11111110010000000000000000000000; value: %11101000010000000000000000000000; list: @thumb_instructions_load_store_dual_load_store_exclusive_table_branch32; listType: igp_instructions; name: 'ThumbInstructionsLoadStoreDualLoadStoreExclusiveTableBranch32'),
    (mask:%11111110000000000000000000000000; value: %11101010000000000000000000000000; list: @thumb_instructions_data_processing_shifted_register; listType: igp_instructions; name: 'ThumbInstructionsDataProcessingShiftedRegister'),
    (mask:%11111100000000000000000000000000; value: %11101100000000000000000000000000; list: @thumb_group_coprocessor_advanced_simd_and_floating_point_instructions; listType: igp_group; name: 'ThumbGroupCoprocessorAdvancedSUMDAndFloatingPointInstructions'),

    (mask:%11111010000000001000000000000000; value: %11110000000000000000000000000000; list: @thumb_instructions_data_processing_modified_immediate; listType: igp_instructions; name: 'ThumbInstructionsDataProcessingModifiedImmediate'),
    (mask:%11111010000000001000000000000000; value: %11110010000000000000000000000000; list: @thumb_instructions_data_processing_plain_binary_immediate; listType: igp_instructions; name: 'ThumbInstructionsDataProcessingPlainBinaryImmediate'),
    (mask:%11111000000000001000000000000000; value: %11110000000000001000000000000000; list: @thumb_group_branches_and_miscellaneous_control; listType: igp_group; name: 'ThumbGroupBranchesAndMiscellaneousControl'),

    (mask:%11111111000100000000000000000000; value: %11111000000000000000000000000000; list: @thumb_instructions_store_single_data_item; listType: igp_instructions; name: 'ThumbInstructionsStoreSingleDataItem'),
    (mask:%11111110011100000000000000000000; value: %11111000000100000000000000000000; list: @thumb_instructions_load_byte_memory_hints; listType: igp_instructions; name: 'ThumbInstructionsLoadByteMemoryHints'),
    (mask:%11111110011100000000000000000000; value: %11111000001100000000000000000000; list: @thumb_instructions_load_half_word_memory_hints; listType: igp_instructions; name: 'ThumbInstructionsLoadHalfWordMemoryHints'),
    (mask:%11111110011100000000000000000000; value: %11111000010100000000000000000000; list: @thumb_instructions_load_word; listType: igp_instructions; name: 'ThumbInstructionsLoadWord'),

    (mask:%11111110011100000000000000000000; value: %11111000011100000000000000000000; list: @thumb_instructions_undefined; listType: igp_instructions; name: 'ThumbInstructionsUndefined'),

    (mask:%11111111000100000000000000000000; value: %11111001000000000000000000000000; list: @thumb_group_advanced_simd_element_or_structure_load_store_instructions; listType: igp_group; name: 'ThumbGroupAdvancedSIMDElementOrStructureLoadStoreInstructions'),
    (mask:%11111111000000000000000000000000; value: %11111010000000000000000000000000; list: @thumb_group_data_processing_register; listType: igp_group; name: 'ThumbGroupDataProcessingRegister'),

    (mask:%11111111100000000000000000000000; value: %11111011000000000000000000000000; list: @thumb_instructions_multiply_multiply_accumulate_and_absole_difference; listType: igp_instructions; name: 'ThumbInstructionsMultiplyMultiplyAccumulateAndAbsoleDifference'),
    (mask:%11111111100000000000000000000000; value: %11111011100000000000000000000000; list: @thumb_instructions_long_multiply_long_multiply_accumulate_and_divide; listType: igp_instructions; name: 'ThumbInstructionsLongMultiplyLongMultiplyAccumulateAndDivide'),

    (mask:%11111100000000000000000000000000; value: %11111100000000000000000000000000; list: @thumb_group_coprocessor_advanced_simd_and_floating_point_instructions;  listType: igp_group; name: 'ThumbGroupCoprocessorAdvancedSIMDAndFloatingPointInstructions')

);

var
  thumb_instructions_assembler_list: TStringHashList;

  tlbilist: TStringHashList;

{$ifdef armdev}
procedure debug_output_opcode(opcode: p_opcode);
var
  s: string;
  i: integer;
  ti: PTypeInfo;
  tn: string;

  inside_index: boolean;
begin
  s := '';
  inside_index := false;
  for i := 0 to length(opcode^.params)-1 do
  begin
    tn := '';
    if (not inside_index) and (opcode^.params[i].index <> ind_no) then
    begin
      inside_index := true;
      tn := tn+'[';
    end;

    ti := TypeInfo(t_thumb_parameter_type);
    tn := tn+GetEnumName(ti, integer(opcode^.params[i].ptype));

    if i>0 then s := s+', ';
    s := s+tn;
  end;

  if inside_index then
    s := s+']';

  outputdebugstring(pchar(opcode^.mnemonic+'('+s+')'));
end;
{$endif}

function SignExtend(value: qword; most_significant_bit: integer): qword; inline;
begin
  if (value and (1 shl most_significant_bit)) <> 0 then
      value := value or ((qword($ffffffffffffffff) shl most_significant_bit));

  result := value;
end;

function highestbit(v: dword): integer;
var i: integer;
begin
  case v of
        $ff: exit(8);
       $1ff: exit(9);
      $3fff: exit(14);
      $7fff: exit(15);
      $ffff: exit(16);
     $1ffff: exit(17);
     $3ffff: exit(18);
     $7ffff: exit(19);
    $ffffff: exit(23);

    $7ffffff: exit(26);
    else
    begin
      result := 0;
      for i := 31 downto 0 do
        if (v and (1 shl i)) <> 0 then exit(i);
    end;
  end;
end;

function ones(len: integer): qword;
begin
  result := qword(qword(1) shl len)-1;
end;

function zeroextend(v: qword; bitlen: integer): qword;
begin
  result := v and ones(bitlen);
end;

function ror(v: qword; esize: integer; r: integer): qword;
var a, b: qword;
begin
  a := v shl (esize-r) and ones(esize);
  b := v shr r and ones(esize);

  result := (a or b) and ones(esize);

end;

function replicate(v: qword; sourceSize: integer; destination_size: integer): qword;
var
  repval: qword;
  times: integer;
  i: integer;
  r: qword;
begin
  if sourcesize = 0 then exit;

  repval := v and zeroextend(v, sourcesize);

  times := destination_size div sourcesize;
  result := 0;
  for i := 1 to times do
    result := (result shl sourcesize) or repval;

  result := result or repval;
end;

function armbitmask(v: qword; datasize: integer): qword;
var
  d: bitpacked record
    imms: 0..$3f;
    immr: 0..$3f;
    imm_n: 0..1;
  end absolute v;

  len, len2: integer;
  levels, level2: integer;

  s: integer;
  r: integer;
  diff: integer;
  esize: integer;
  welem: qword;
  telem: qword;

  _d: integer;

  scratch: bitpacked record
    v: 0..$3f;
    tmask_and, wmask_and: 0..$3f;
    tmask_or, wmask_or: 0..$3f;
    levels: 0..$3f;
  end;

  tmask: qword;
  wmask: qword;
begin
  result := 0;
  scratch.v := d.imms;
  scratch.v := not scratch.v;

  len := highestbit((d.imm_n shl 6) or (scratch.v));
  if len<1 then exit(0);

  scratch.v := ones(len);
  levels := scratch.v;

  s := d.imms and levels;
  r := d.immr and levels;
  diff := s-r;

  esize := 1 shl len;

  _d := diff and (ones(len-1));

  welem := zeroextend(ones(s+1), esize);
  telem := zeroextend(ones(_d+1), esize);

  wmask := replicate(ror(welem, esize, r), esize, datasize);
  tmask := replicate(telem, esize, datasize);

  exit(wmask);
end;

function bhsd(encoding2: integer): string;
begin
  case encoding2 and 3 of
    %00: exit('B');
    %01: exit('H');
    %10: exit('S');
    %11: exit('D');
  end;
end;

function bhsd2(encoding2: integer): string;
begin
  case encoding2 and 3 of
    %01: exit('B');
    %10: exit('H');
    %11: exit('S');
  end;
end;

function float_to_fp8(f: single): byte;
var
  fi: single;
  fib: bitpacked record
    frac: 0..$3FFFFF;
    exp: 0..255;
    sign: 0..1;
  end absolute fi;

  rb: byte;
  r: bitpacked record
    frac: 0..$f;
    exp: 0..7;
    sign: 0..1;
  end absolute rb;

begin
  fi := f;

  rb := 0;
  r.sign := fib.sign;
  r.exp := fib.Exp;
  r.frac := fib.frac shr 18;

  result := rb;

end;

function fp8tofloat(v: byte): single;
var
  n: integer;
  e: integer;
  f: integer;
  sign: integer;
  exp: integer;
  frac: integer;

  r: single;
  fr: bitpacked record
    sign: 1..1;
    exp: 0..255;
    frac: 0..$3FFFFF;
  end absolute r;

begin
  r := 0;
  n := 32;
  e := 8;
  f := n-e-1;

  fr.sign := (v shr 7) and 1;
  fr.exp := (not((v shr 6) and 1) shr 7) or (replicate((v shr 6) and 1, 1, e-3) shl 2) or ((v shr 4) and 3);
  fr.frac := (v and $f) shl 18;

  result := r;

end;

function shift_type_to_integer(s: string): integer;
begin
  if s = 'LSL' then exit(0);
  if s = 'LSR' then exit(1);
  if s = 'ASR' then exit(2);
  if s = 'ROR' then exit(3);
  result := -1;
end;

function get_shift_type_string(t: integer): string;
begin
  case t and $3 of
    0: exit('LSL');
    1: exit('LSR');
    2: exit('ASR');
    3: exit('ROR');
  end;
end;

function arm_register_string_to_integer(s: string):integer;
begin
  result := -1;
  if length(s)<2 then exit;
  s := uppercase(s);

  try
    if s[1] = 'R' then exit(strtoint(s.Substring(1)));
  except
    exit;
  end;

  if s = 'FP' then exit(11);
  if s = 'IP' then exit(12);
  if s = 'SP' then exit(13);
  if s = 'LR' then exit(14);
  if s = 'PC' then exit(15);
end;

function thumb_encode_imm(v: dword): dword;
var
  i: integer;
  ba: PByte;
begin

  ba := @v;

  if (ba[1] = 0) and (ba[2] = 0) and (ba[3] = 0) then exit(v);
  if (ba[1] = 0) and (ba[2] = ba[0]) and (ba[3] = 0) then exit((1 shl 8) or ba[0]);
  if (ba[0] = 0) and (ba[1] = ba[3]) and (ba[2] = 0) then exit((2 shl 8) or ba[1]);
  if (ba[0] = ba[1]) and (ba[1] = ba[2]) and (ba[2] = ba[3]) then exit((3 shl 8) or ba[1]);

  i := 0;
  while v and (1 shl 31) = 0 do
  begin
    v := v shl 1;
    inc(i);
  end;
  v := v shl 1;
  if (v and $007fffff) <> 0 then raise exception.create('Value can not be encoded');

  v := v shr 25;
  v := v or ((i+8) shl 7);
  exit(v);

end;

function thumb_expand_imm(v: dword): dword;
var v2: dword;
  rot: integer;
begin
  if (v shr 10) = 0 then
  begin
    v2 := v and $ff;
    case v shr 8 and 3 of
      0: result := v2;
      1: result := (v2 shl 16) or v2;
      2: result := (v2 shl 24) or (v2 shl 8);
      3: result := (v2 shl 24) or (v2 shl 16) or (v2 shl 8) or v2;
    end;
  end
  else
  begin
    v2 := v and $7f;
    v2 := v2 or (1 shl 7);

    rot := v shr 7;
    result := RorDWord(v2, rot);
  end;
end;

function getimmx(value: dword; offsets, bitcounts: PByte; arraylength: integer): dword;
var
  i: integer;
  bitlen: integer;
  mask: dword;
  t: dword;
begin
  result := 0;
  bitlen := 0;
  for i := 0 to arraylength-1 do
  begin
    if bitcounts[i] = 0 then break;
    mask := (1 shl bitcounts[i])-1;

    t := ((value shr offsets[i]) and mask) shl bitlen;
    result := result or t;
    inc(bitlen, bitcounts[i]);
  end;
end;

procedure setimmx(var value: dword; value_to_set: dword; offsets, bitcounts: PByte; arraylength: integer);
var
  i: integer;
  bitpos: integer;
  mask: dword;

  t: dword;
begin
  bitpos := 0;
  for i := 0 to arraylength-1 do
  begin
    mask := (1 shl bitcounts[i])-1;
    value := value and ((not mask) shl offsets[i]);

    t := ((value_to_set shr bitpos) and mask) shl offsets[i];
    value := value or t;

    inc(bitpos, bitcounts[i]);
  end;
end;

function t_thumb_instructionset.parse_parameters_for_disassembler(plist: ta_parameters_list): boolean;
var
  i, j: integer;
  v, v2, v3: dword;
  qv, qv2: qword;

  p, s: string;

  inside_index: boolean;
  first: boolean;

  pb, pb2: pbyte;
begin
  result := true;
  inside_index := false;

  for i := 0 to length(plist)-1 do
  begin

    p := '';
    case plist[i].ptype of
      pt_rreg3, pt_rreg3_exp:
      begin
        v := (opcode shr plist[i].offset) and 7;
        p := arm_registers[v];

        if plist[i].ptype = pt_rreg3_exp then p := p+'!';
      end;

      pt_rreg3_1:
      begin
        v := (opcode shr plist[i].offset) and 7;
        v := v or (((opcode shr plist[i].extra) and 1) shl 3);
        p := arm_registers[v];
      end;

      pt_rreg4:
      begin
        v := (opcode shr plist[i].offset) and $f;
        p := arm_registers[v];
      end;

      pt_spreg: p := 'SP';
      pt_imm_val0: p := '#0';

      pt_imm:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        p := '#'+v.ToHexString(1);
      end;

      pt_simm_shl1_label:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v := SignExtend(v, 7);
        v := v shl 1;

        v := address+v+2*size;
        p := v.ToHexString(1);
      end;

      pt_imm5_1_shl1_label:
      begin
        v := (opcode shr plist[i].offset) and $1f;
        v := v or (((opcode shr plist[i].extra) and 1) shl 5);
        v := v shl 1;

        v := address+v+2*size;
        p := v.ToHexString(1);
      end;

      pt_imm_shl2_poslabel:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v := v shl 2;
        v := (address and $fffffffc)+v+2*size;
        p := v.ToHexString(1);
      end;

      pt_imm_shl2:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v := v shl 2;
        p := '#'+v.ToHexString(1);
      end;

      pt_immx:
      begin
        v := getimmx(opcode, @plist[i].offset, @plist[i].maxval, 4);
        p := '#'+v.ToHexString(1);
      end;

      pt_reglist8,
      pt_reglist8_with_extra:
      begin
        p := '{';
        first := true;
        for j := 0 to 7 do
        begin
          if ((opcode shr plist[i].offset) and (1 shl j)) <> 0 then
          begin
            if not first then
              p := p+', '
            else
              first := false;

            p := p+arm_registers[j];
          end;
        end;

        if plist[i].ptype = pt_reglist8_with_extra then
        begin
          if ((opcode shr (pbyte(@plist[i].extra)[1])) and 1) = 1 then
          begin
            j := pbyte(@plist[i].extra)[0];
            p := p+', '+arm_registers[j];
          end;
        end;
        p := p+'}';
      end;

      pt_reglist8_exclude_rreg3:
      begin
        p := '{';
        first := true;
        v := opcode shr plist[i].extra and 7;

        for j := 0 to 7 do
        begin
          if ((opcode shr plist[i].offset) and (1 shl j)) <> 0 then
          begin
            if j = v then exit(false);

            if not first then
              p := p+', '
            else
              first := false;

            p := p+arm_registers[j];
          end;
        end;
        p := p+'}';
      end;

      pt_reglist13:
      begin
        p := '{';
        first := true;
        for j := 0 to 12 do
        begin
          if ((opcode shr plist[i].offset) and (1 shl j)) <> 0 then
          begin
            if not first then
              p := p+', '
            else
              first := false;

            p := p+arm_registers[j];
          end;
        end;
        p := p+'}';
      end;

      pt_cond:
      begin
        v := (opcode shr plist[i].offset) and $f;
        p := arm_conditions[v];
      end;

      pt_const_thumb, pt_const_thumb_noenc, pt_const_thumb_noenc16:
      begin
        v := opcode and $ff;

        v2 := (opcode shr 12) and 7;
        v2 := v2 or (((opcode shr 26) and 1) shl 3);
        v := (v2 shl 8) or v;

        if plist[i].ptype = pt_const_thumb then
          v := thumb_expand_imm(v);

        if plist[i].ptype = pt_const_thumb_noenc16 then
          v := v or (((opcode shr 16) and $f) shl 12);

        p := '#'+v.ToHexString(1);
      end;

      pt_const_thumb_poslabel:
      begin
        v := opcode and $ff;

        v2 := (opcode shr 12) and 7;
        v2 := v2 or (((opcode shr 26) and 1) shl 3);
        v := (v2 shl 8) or v;

        v := address+v+4;

        p := v.ToHexString(1);
      end;

      pt_const_thumb_neglabel:
      begin
        v := opcode and $ff;

        v2 := (opcode shr 12) and 7;
        v2 := v2 or (((opcode shr 26) and 1) shl 3);
        v := (v2 shl 8) or v;

        v := address-v+4;

        p := v.ToHexString(1);
      end;

      pt_shift5_thumb:
      begin
        v := (opcode shr 6) and 3;
        v := v or ((opcode shr 12) and 7);
        v2 := (opcode shr plist[i].offset) and 3;

        case v2 of
          0: if v = 0 then continue else p := 'LSL #'+inttohex(v, 1);
          1: if v = 0 then p := 'LSR #20' else p := 'LSR #'+inttohex(v, 1);
          2: if v = 0 then p := 'ASR #20' else p := 'ASR #'+inttohex(v, 1);
          3: if v = 0 then p := 'RRX' else p := 'ROR #'+inttohex(v, 1);
        end;
      end;

    end;

    if i>0 then
      LastDisassembleData.parameters := LastDisassembleData.parameters+', ';

    if (not inside_index) and (plist[i].index in [ind_index, ind_single, ind_singleexp]) then
    begin
      LastDisassembleData.parameters := LastDisassembleData.parameters+'[';
      inside_index := true;
    end;

    LastDisassembleData.parameters := LastDisassembleData.parameters+p;

    if inside_index and (plist[i].index in [ind_single, ind_singleexp, ind_stop, ind_stopexp, ind_index]) then
    begin

      if (plist[i].index <> ind_index) or (i = length(plist)-1) then
      begin
        LastDisassembleData.parameters := LastDisassembleData.parameters+']';
        if plist[i].index in [ind_singleexp, ind_stopexp] then
          LastDisassembleData.parameters := LastDisassembleData.parameters+'!';

        inside_index := false;
      end;
    end;
  end;

end;

function t_thumb_instructionset.scan_opcode_list(const list: t_opcode_array): boolean;
var i: integer;
begin
  result := false;
  for i := 0 to length(list)-1 do
  begin
    if ((opcode and list[i].mask) = list[i].value) and (list[i].use in [iu_both, iu_disassembler]) then
    begin
      if list[i].alt <> nil then
      begin
        result := scan_opcode_list(list[i].alt^);
        if result then exit;
      end;

      {$ifdef armdev}
      debug_output_opcode(@list[i]);
      {$endif}

      LastDisassembleData.opcode := list[i].mnemonic;

      if (opa_s20 in list[i].additions) and ((list[i].mask and $100000) = 0) and ((opcode and $100000) = $100000) then
        LastDisassembleData.opcode := LastDisassembleData.opcode+LastDisassembleData.opcode+'S';

      if (opa_tcond8 in list[i].additions) then
        LastDisassembleData.opcode := LastDisassembleData.opcode+arm_conditions[(opcode shr 8) and $f];

      if parse_parameters_for_disassembler(list[i].params) then
        exit(true);
    end;
  end;
end;

function t_thumb_instructionset.scan_group_list(const list: t_instruction_group_array):boolean;
var i: integer;
begin
  result := false;
  for i := 0 to length(list)-1 do
  begin
    if (opcode and list[i].mask) = list[i].value then
    begin
      if list[i].listType = igp_group then
        result := scan_group_list(p_instruction_group_array(list[i].list)^)
      else
        result := scan_opcode_list(p_opcode_array(list[i].list)^);

      if result then
        exit;
    end;
  end;
end;

function t_thumb_instructionset.disassemble(var disassemble_address: ptruint{$ifdef armdev}; _opcode: dword{$endif}): string;
var
  x: ptruint;
  i: integer;

  t: dword;
begin
  init_thumb_support;

  address := disassemble_address;
  x := 0;
  setlength(LastDisassembleData.Bytes, 4);

  {$ifdef armdev}
  PDWORD(@LastDisassembleData.Bytes[0])^ := _opcode;
  opcode := _opcode;
  x := 4;
  {$else}
  readprocessmemory(processhandle, pointer(address), @LastDisassembleData.Bytes[0], 4, x);
  opcode := pdword(@LastDisassembleData.Bytes[0])^;
  {$endif}

  LastDisassembleData.opcode := 'UNDEFINED';
  Lastdisassembledata.parameters := '';
  LastDisassembleData.address := address;
  LastDisassembleData.seperator_count := 0;
  LastDisassembleData.prefix := '';
  LastDisassembleData.PrefixSize := 0;
  LastDisassembleData.opcode := '';
  LastDisassembleData.parameters := '';
  lastdisassembledata.isjump := false;
  lastdisassembledata.iscall := false;
  lastdisassembledata.isret := false;
  lastdisassembledata.isconditionaljump := false;
  lastdisassembledata.modrm_value_type := dvt_none;
  lastdisassembledata.parameter_value_type := dvt_none;
  lastdisassembledata.Disassembler := dc_arm;

  case (opcode and %1111100000000000) shr 11 of
    %11101,
    %11110,
    %11111:
    begin
      size := 4;

      t := opcode;

      opcode := t shr 16;
      opcode := opcode or (t shl 16);
      scan_group_list(thumb_group_base32);
    end
    else
    begin
      setlength(LastDisassembleData.Bytes, 2);
      size := 2;
      opcode := opcode and $ffff;
      scan_group_list(thumb_group_base16);
    end;
  end;

  result := inttohex(LastDisassembleData.address, 8);
  result := result+' - ';
  if x>0 then
  begin
    for i := 0 to length(LastDisassembleData.bytes)-1 do
      result := result+inttohex(LastDisassembleData.Bytes[i], 2)+' ';
  end
  else
  begin
    for i := 0 to length(LastDisassembleData.bytes)-1 do
      result := result+'?? ';
  end;

  result := result+' - ';
  result := result+LastDisassembleData.opcode;
  result := result+' ';
  result := result+LastDisassembleData.parameters;

  inc(disassemble_address, 4);
end;

function t_thumb_instructionset.guess_types(param: string): t_thumb_parameter_types;
var
  li: longint;
  i64: int64;
  i: integer;
  s: string;
  f: single;
  v: dword;
  isforced_signed: boolean;
  has_exp: boolean;

  notlabel: boolean;
begin

  result := [];
  param := trim(param);
  if length(param) = 0 then exit;

  i := arm_register_string_to_integer(param);
  if i <> -1 then
  begin
    if i <= 7 then
      result := result+[pt_rreg3, pt_rreg3_same, pt_rreg4, pt_rreg3_1]
    else
      result := result+[pt_rreg4, pt_rreg3_1];

    if i = 13 then
      result := result+[pt_spreg];
  end;

  if (param[1] = '#') then
  begin
    param := param.Substring(1);
    notlabel := true;
  end
  else
    notlabel := false;

  if (param[1] = '-') then
  begin
    if TryStrToUInt('-$'+param.Substring(1), v) then
      result := result+[pt_imm_shl2, pt_imm];
  end
  else
  begin
    if TryStrToUInt('$'+param, v) then
    begin
      result := result+[pt_imm_shl2, pt_imm, pt_immx, pt_const_thumb, pt_const_thumb_noenc, pt_const_thumb_noenc16];

      if v = 0 then
        result := result+[pt_imm_val0];

      if not notlabel then
        result := result+[pt_imm_shl2_poslabel, pt_simm_shl1_label, pt_imm5_1_shl1_label, pt_const_thumb_poslabel, pt_const_thumb_neglabel];
    end;
  end;

  case param[1] of
    '{':
    begin
      if param.EndsWith('}') then
        result := result+[pt_reglist13, pt_reglist8_exclude_rreg3, pt_reglist8, pt_reglist8_with_extra];
    end;

    'R':
    begin
      if (param.Substring(0, 3) = 'ROR') or (param.Substring(0, 3) = 'RRX') then
        result := result+[pt_shift5_thumb];
    end;

    'L':
    begin
      if (param.Substring(0, 3) = 'LSL') or (param.Substring(0, 3) = 'LSR') then
        result := result+[pt_shift5_thumb];
    end;

    'A':
    begin
      if (param.Substring(0, 3) = 'ASR') then
        result := result+[pt_shift5_thumb];
    end;
  end;

  for i := 0 to 15 do
  begin
    if param = arm_conditions[i] then
    begin
      result := result+[pt_cond];
      break;
    end;
  end;

end;

function t_thumb_instructionset.parse_parameter_for_assembler(param:ta_parameters; paramstr: string): boolean;
var
  s, s2, s3: string;
  qv, qv2: qword;
  v, v2, v3: dword;
  sv: integer;

  i, j, k: integer;
  b: boolean;

  reglist: array of string;

begin
  result := false;
  if paramstr = '' then exit;

  case param.ptype of
    pt_rreg3, pt_rreg3_exp:
    begin
      if param.ptype = pt_rreg3_exp then
      begin
        if paramstr.EndsWith('!') then
        begin
          paramstr := paramstr.Substring(0, length(paramstr)-2);
        end
        else
          exit;
      end;

      j := arm_register_string_to_integer(paramstr);
      if j = -1 then exit;
      if j>7 then exit;

      opcode := opcode or (j shl param.offset);
    end;

    pt_rreg3_same:
    begin
      j := arm_register_string_to_integer(paramstr);
      if (opcode shr param.offset) and $7 <> j then exit;
    end;

    pt_rreg3_1:
    begin
      j := arm_register_string_to_integer(paramstr);
      if j = -1 then exit;
      if j>15 then exit;
      opcode := opcode or ((j shl param.offset) and 7);
      opcode := opcode or ((j shr 3) shl param.extra);

    end;

    pt_rreg4:
    begin
      j := arm_register_string_to_integer(paramstr);
      if j = -1 then exit;
      if j>15 then exit;
      opcode := opcode or (j shl param.offset);
    end;

    pt_spreg: if paramstr <> 'SP' then exit;

    pt_imm_val0:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      if v <> 0 then exit;
    end;

    pt_imm:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      opcode := opcode or ((v and param.maxval) shl param.offset);
    end;

    pt_immx:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      setimmx(opcode, v, @param.offset, @param.maxval, 4);
    end;

    pt_simm_shl1_label:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      v := v-(address+4);
      if (v and 1) <> 0 then exit;
      v := v shr 1;

      opcode := opcode or ((v and param.maxval) shl param.offset);
    end;

    pt_imm5_1_shl1_label:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      v := v-(address+2*size);
      if (v and 1) <> 0 then exit;
      v := v shr 1;

      opcode := opcode or ((v and $1f) shl param.offset);
      opcode := opcode or (((v shr 5) and 1) shl param.extra);

    end;

    pt_imm_shl2_poslabel:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      v := v-(address+2*size);
      if (v and 3) <> 0 then exit;
      v := v shr 2;
      opcode := opcode or ((v and param.maxval) shl param.offset);
    end;

    pt_imm_shl2:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      opcode := opcode or (1 shl param.extra);

      v := StrToInt('$'+paramstr);

      opcode := opcode or ((v and param.maxval) shl param.offset);
    end;

    pt_reglist8,
    pt_reglist8_with_extra:
    begin
      paramstr := trim(paramstr);
      if not paramstr.StartsWith('{') then exit;

      paramstr := copy(paramstr, 2, length(paramstr)-2);
      reglist := paramstr.Split(',');

      for i := 0 to length(reglist)-1 do
      begin
        reglist[i] := trim(reglist[i]);
        if reglist[i].StartsWith('R') then
        begin
          j := reglist[i].Substring(1).ToInteger;
          if (j >= 0) and (j <= 7) then
            opcode := (opcode or (1 shl j)) shl param.offset
          else
            exit;
        end
        else
        begin
          if (param.ptype = pt_reglist8_with_extra) then
          begin
            if reglist[i] <> arm_registers[pbyte(param.extra)[0]] then exit(false);
            opcode := opcode or (1 shl pbyte(param.extra)[1]);
          end
          else
            exit;
        end;
      end;
    end;

    pt_reglist8_exclude_rreg3:
    begin
      paramstr := trim(paramstr);
      if not paramstr.StartsWith('{') then exit;

      paramstr := copy(paramstr, 2, length(paramstr)-2);
      reglist := paramstr.Split(',');

      k := (opcode shr param.extra) and 7;

      for i := 0 to length(reglist)-1 do
      begin
        reglist[i] := trim(reglist[i]);
        if reglist[i].StartsWith('R') then
        begin
          j := reglist[i].Substring(1).ToInteger;

          if j = k then exit;

          if (j >= 0) and (j <= 7) then
            opcode := (opcode or (1 shl j)) shl param.offset
          else
            exit;
        end;
      end;
    end;

    pt_reglist13:
    begin
      paramstr := trim(paramstr);
      if not paramstr.StartsWith('{') then exit;

      paramstr := copy(paramstr, 2, length(paramstr)-2);
      reglist := paramstr.Split(',');

      if param.extra <> 0 then
      begin
        if length(reglist)<param.extra then exit;
      end;

      for i := 0 to length(reglist)-1 do
      begin
        reglist[i] := trim(reglist[i]);
        if reglist[i].StartsWith('R') then
        begin
          j := reglist[i].Substring(1).ToInteger;
          if (j >= 0) and (j <= 15) then
            opcode := (opcode or (1 shl j)) shl param.offset
          else
            exit;
        end
        else
        begin
          if reglist[i] = 'FP' then
            opcode := (opcode or (1 shl 11)) shl param.offset
          else
          if reglist[i] = 'IP' then
            opcode := (opcode or (1 shl 12)) shl param.offset;
        end;
      end;
    end;

    pt_cond:
    begin
      b := false;
      for i := 0 to length(arm_conditions)-1 do
      begin
        if paramstr = arm_conditions[i] then
        begin
          opcode := opcode or (i shl param.offset);
          b := true;
        end;
      end;
      if not b then exit;
    end;

    pt_const_thumb, pt_const_thumb_noenc, pt_const_thumb_noenc16:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);

      if param.ptype = pt_const_thumb then
        v := thumb_encode_imm(v);

      opcode := opcode or (v and $ff);
      opcode := opcode or (((v shr 8) and 7) shl 12);
      opcode := opcode or (((v shr 11) and 1) shl 26);

      if param.ptype = pt_const_thumb_noenc16 then
        opcode := opcode or (((v shr 12) and $f) shl 16);
    end;

    pt_const_thumb_poslabel:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      v := v-(address+2*size);

      if v>4096 then exit;

      opcode := opcode or (v and $ff);
      opcode := opcode or (((v shr 8) and 7) shl 12);
      opcode := opcode or (((v shr 11) and 1) shl 26);
    end;

    pt_const_thumb_neglabel:
    begin
      if trim(paramstr).StartsWith('#') then
        paramstr := trim(paramstr).Substring(1);

      v := StrToInt('$'+paramstr);
      v := (address+2*size)-v;

      if v>4096 then exit;

      opcode := opcode or (v and $ff);
      opcode := opcode or (((v shr 8) and 7) shl 12);
      opcode := opcode or (((v shr 11) and 1) shl 26);
    end;

    pt_shift5_thumb:
    begin
      if paramstr.Substring(0, 3) = 'RRX' then opcode := opcode or (3 shl param.offset) else
      begin
        i := paramstr.IndexOf('#');
        if i = -1 then exit;

        s := trim(paramstr.Substring(0, i-1));
        s2 := paramstr.Substring(i+1);

        case s of
          'LSL':;
          'LSR': opcode := opcode or (1 shl (param.offset));
          'ASR': opcode := opcode or (2 shl (param.offset));
          'ROR': opcode := opcode or (3 shl (param.offset));
          else exit;
        end;

        i := strtoint('$'+s2);
        i := i and 63;

        opcode := opcode or ((i and 3) shl 6);
        opcode := opcode or (((i shr 2) and 7) shl 12);
      end;
    end;

  end;
  exit(true);
end;

function t_thumb_instructionset.assemble(_address: ptruint; instruction: string): dword;

var
  opcode_string, parameterstring: string;
  opcodeend: string;
  parameterstringsplit: array of string;
  i: integer;
  listindex: integer;
  selectedopcode: p_opcode;
  parameters: array of record
    str: string;
    possibletypes: t_thumb_parameter_types;
    index: integer;
  end;
  inindex: boolean;

  preindexed: boolean;

  match: boolean;
  condition: integer;
begin
  init_thumb_support;

  result := 0;
  parameters := [];

  i := pos(' ', instruction);
  if i>0 then
  begin
    opcode_string := copy(instruction, 1, i-1);
    parameterstring := trim(copy(instruction, i+1));
  end
  else
  begin
    opcode_string := instruction;
    parameterstring := '';
  end;

  opcodeend := uppercase(copy(opcode_string, length(opcode_string)-1, 2));
  condition := 14;

  if thumb_instructions_assembler_list.Find(opcode_string) = -1 then
  begin
    for i := 0 to 13 do
      if opcodeend = arm_conditions[i] then
      begin
        opcode_string := copy(opcode_string, 1, length(opcode_string)-2);
        condition := i;
        break;
      end;
  end;

  if pos(',', parameterstring)>0 then
  begin
    parameterstringsplit := parameterstring.Split([','], '{', '}');
    setlength(parameters, length(parameterstringsplit));
  end
  else
  begin
    if parameterstring = '' then
    begin
      setlength(parameters, 0);
      parameterstringsplit := [];
    end
    else
    begin
      setlength(parameters, 1);
      parameterstringsplit := [parameterstring];
    end;
  end;

  preindexed := false;
  inindex := false;

  self.address := _address;

  for i := 0 to length(parameterstringsplit)-1 do
  begin
    if inindex then
      parameters[i].index := 1
    else
      parameters[i].index := 0;

    parameters[i].possibletypes := [];
    parameters[i].str := trim(parameterstringsplit[i]);

    if parameters[i].str[1] = '[' then
    begin
      parameters[i].index := 1;
      parameters[i].str := trim(copy(parameters[i].str, 2));
      inindex := true;
    end;

    if parameters[i].str.EndsWith(']!') then
    begin
      parameters[i].str := copy(parameters[i].str, 1, length(parameters[i].str)-2);
      inindex := false;
      preindexed := true;
    end;

    if parameters[i].str.EndsWith(']') then
    begin
      parameters[i].str := copy(parameters[i].str, 1, length(parameters[i].str)-1);
      inindex := false;
    end;

    parameters[i].possibletypes := guess_types(parameters[i].str);
  end;

  listindex := thumb_instructions_assembler_list.Find(opcode_string);
  if listindex = -1 then
  begin
    if opcode_string.EndsWith('S') then
    begin

      opcode_string := copy(opcode_string, 1, length(opcode_string)-1);
      listindex := thumb_instructions_assembler_list.Find(opcode_string);
    end;

    if listindex = -1 then
      exit;
  end;

  while (listindex>0) and (uppercase(thumb_instructions_assembler_list.List[listindex-1]^.Key) = uppercase(opcode_string)) do
    dec(listindex);

  while (listindex<thumb_instructions_assembler_list.Count) and (uppercase(thumb_instructions_assembler_list.List[listindex]^.Key) = uppercase(opcode_string)) do
  begin

    selectedopcode := p_opcode(thumb_instructions_assembler_list.List[listindex]^.Data);

    {$ifdef armdev}
    debug_output_opcode(selectedopcode);
    {$endif}

    if length(parameters)>length(selectedopcode^.params) then
    begin
      inc(listindex);
      continue;
    end;

    if (selectedopcode^.mask shr 16) = 0 then
      size := 2
    else
      size := 4;

    match := true;

    for i := 0 to length(selectedopcode^.params)-1 do
    begin
      if i<length(parameters) then
      begin
        if (not (selectedopcode^.params[i].ptype in parameters[i].possibletypes))  or
           ((parameters[i].index <> 0) and (selectedopcode^.params[i].index = ind_no)) or
           ((parameters[i].index = 0) and (selectedopcode^.params[i].index <> ind_no)) or
           ((selectedopcode^.params[i].index in [ind_singleexp, ind_stopexp]) and (not preindexed)) or
           ((selectedopcode^.params[i].index in [ind_single, ind_stop]) and (preindexed))
 then
        begin
          match := false;
          break;
        end;
      end
      else if (not selectedopcode^.params[i].optional) then
      begin
        match := false;
        break;
      end;
    end;

    if match then
    begin

      opcode := selectedopcode^.value;

      if (opa_tcond8 in selectedopcode^.additions) then
        opcode := opcode or (condition shl 8);

      for i := 0 to length(parameters)-1 do
      begin
        try
          if not parse_parameter_for_assembler(selectedopcode^.params[i], parameters[i].str) then
          begin

            match := false;
            break;
          end;
        except
          match := false;
          break;
        end;
      end;

    end;

    if match then
    begin
      if selectedopcode^.value>65535 then
      begin

        result := 0;
        result := opcode shl 16;
        result := result or (opcode shr 16);
        exit;
      end;

      result := opcode;
      exit;
    end;
    opcode := 0;
    inc(listindex);
  end;

  raise e_invalid_instruction.create('Invalid instruction');
end;

{$ifdef armdev}
procedure get_thumb_instructions_assembler_list_debug(r: tstrings);
var i, j: integer;
  x: string;

  d: t_thumb_instructionset;
begin
  d.init_thumb_support;

  for i := 0 to thumb_instructions_assembler_list.Count-1 do
  begin
    x := '';
    for j := 0 to length(p_opcode(thumb_instructions_assembler_list.List[i]^.Data)^.params)-1 do
    begin
      if p_opcode(thumb_instructions_assembler_list.List[i]^.Data)^.params[j].optional then
        x := '(has optional field)';
    end;
    r.add(inttostr(i)+'='+thumb_instructions_assembler_list.List[i]^.Key+' - '+inttohex(ptruint(thumb_instructions_assembler_list.List[i]^.Data), 8)+'  '+x);
  end;

end;
{$endif}

procedure fill_thumb_instructions_assembler_list_with_opcode_array(const list: t_opcode_array);
var i: integer;
begin
  for i := length(list)-1 downto 0 do
  begin
    if list[i].use = iu_disassembler then continue;

    thumb_instructions_assembler_list.Add(list[i].mnemonic, @list[i]);
  end;
end;

procedure fill_thumb_instructions_assembler_list_with_instruction_group_array(const list: t_instruction_group_array);
var i: integer;
begin
  for i := 0 to length(list)-1 do
  begin
    if list[i].listType = igp_group then
      fill_thumb_instructions_assembler_list_with_instruction_group_array(p_instruction_group_array(list[i].list)^)
    else
      fill_thumb_instructions_assembler_list_with_opcode_array(p_opcode_array(list[i].list)^);
  end;

end;

procedure initialize_thumb_instructions_assembler_list;
begin
  thumb_instructions_assembler_list := TStringHashList.Create(false);
  fill_thumb_instructions_assembler_list_with_instruction_group_array(thumb_group_base16);
  fill_thumb_instructions_assembler_list_with_instruction_group_array(thumb_group_base32);
end;

procedure t_thumb_instructionset.init_thumb_support;
const initialized: boolean = false;
begin
  if not initialized then
  begin
    initialize_thumb_instructions_assembler_list;
    initialized := true;
  end;
end;

end.
