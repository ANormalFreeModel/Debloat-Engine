unit DisAssemblerARM64;

{$mode objfpc}{$H+}
{$WARN 3177 off : Some fields coming after "$1" were not initialized}
interface

uses
  {$ifdef darwin}macport,{$endif}{$ifdef windows}windows,{$endif}Classes, SysUtils, LastDisassembleData;

type

  t_instruction_group_pointer_type = (igp_group, igp_instructions);

  t_instruction_group = record
    mask: DWORD;
    Value: DWORD;
    list: pointer;
    listType: t_instruction_group_pointer_type;
  end;
  t_instruction_group_array = array of t_instruction_group;
  p_instruction_group_array = ^t_instruction_group_array;

  t_indexed_parameter = (ind_no, ind_index, ind_stop, ind_stopexp, ind_single, ind_singleexp);
  t_arm64_parameter_type = (pt_reglist_vector, pt_reglist_vector_specificsize,
    pt_reglist_vectorsingle, pt_prfop, pt_sysop_at, pt_sysop_dc, pt_sysop_ic,
    pt_sysop_tlbi, pt_pstatefield_SP, pt_pstatefield_daif_set,
    pt_pstatefield_daif_clr, pt_barrier_option, pt_systemreg, pt_creg, pt_xreg,
    pt_wreg, pt_wreg2x, pt_xreg2x, pt_wreg_or_wsp, pt_xreg_or_sp, pt_breg,
    pt_hreg, pt_sreg, pt_dreg, pt_qreg, pt_sdreg, pt_hsreg,
    pt_imm, pt_xminimm, pt_immminx, pt_imm2, pt_imm2_8, pt_imm32or64, pt_imm_bitmask,
    pt_imm_1shlval, pt_imm_val0_0, pt_imm_val0, pt_imm_val1,
    pt_imm_val2, pt_imm_val4, pt_imm_val8, pt_imm_mul4, pt_imm_mul8,
    pt_imm_mul16, pt_simm, pt_pimm, pt_fpimm8, pt_scale, pt_label, pt_addrlabel,
    pt_indexwidthspecifier, pt_extend_amount, pt_extend_amount_Extended_Register,
    pt_lsl_specific, pt_msl_specific, pt_lsl0or12, pt_lsldiv16, pt_shift16,
    pt_cond, pt_vreg_8B, pt_vreg_16B,
    pt_vreg_4H, pt_vreg_8H, pt_vreg_2S, pt_vreg_4S, pt_vreg_2D, pt_vreg_B_1bit,
    pt_vreg_T, pt_vreg_T2, pt_vreg_t2_assume_q1, pt_vreg_T_sizenot3, pt_vreg_T_sizenot3or0,
    pt_vreg_SD_2bit, pt_vreg_B_Index, pt_vreg_H_Index, pt_vreg_S_Index, pt_vreg_D_Index,
    pt_vreg_D_Index1,
    pt_vreg_h_hlm_index, pt_vreg_s_hl_index, pt_vreg_hs_hlm_index, pt_vreg_sd_hl_index,
    pt_vreg_d_h_index);

  ta_parameters = record
    ptype: t_arm64_parameter_type;
    offset: dword;
    maxval: dword;
    extra: qword;
    optional: boolean;
    defvalue: integer;
    index: t_indexed_parameter;
  end;

  ta_parameters_list = array of ta_parameters;

  t_instruction_use = (iu_both = 0, iu_assembler = 1, iu_disassembler = 2);

  p_opcode_array = ^t_opcode_array;

  TOpcode = record
    mnemonic: string;
    params: ta_parameters_list;
    mask: DWORD;
    Value: DWORD;
    use: t_instruction_use;
    alt: p_opcode_array;
  end;
  p_opcode = ^TOpcode;
  t_opcode_array = array of TOpcode;

  e_invalid_instruction = class(Exception);

  t_arm64_parameter_types = set of t_arm64_parameter_type;

  t_arm64_instructionset = object
  private
    address: qword;
    opcode: uint32;
    syntaxcheck: boolean;

    procedure init_arm64_support;

    function get_imm2_value(mask: dword): dword;
    function get_imm2_8_value(mask: dword): qword;
    procedure set_imm2_value(mask: dword; v: dword);

    function parse_parameters_for_disassembler(plist: ta_parameters_list): boolean;
    function scan_opcode_list(const list: t_opcode_array): boolean;
    function scan_group_list(const list: t_instruction_group_array): boolean;
    function parse_parameter_for_assembler(param: ta_parameters; ParamStr: string): boolean;
    function guess_types(param: string): t_arm64_parameter_types;
  public
    LastDisassembleData: t_last_disassemble_data;
    function disassemble(var disassemble_address:
      ptruint{$ifdef armdev}; _opcode: dword{$endif}): string;
    function assemble(_address: ptruint; instruction: string): DWORD;
  end;

  {$ifdef armdev}
  procedure get_arm_instructions_assembler_list_debug(r: tstrings);
{$endif}

implementation

{$ifndef armdev}
uses Math, NewKernelHandler, ProcessHandlerUnit, StringHashList, symbolhandler;
{$else}
uses StringHashList, math, Rtti, RttiUtils, TypInfo;
{$endif}

const
  arm_conditions: array [0..15] of
    string = ('EQ', 'NE', 'CS', 'CC', 'MI', 'PL', 'VS', 'VC', 'HI', 'LS', 'GE', 'LT',
    'GT', 'LE', 'AL', 'NV');
  arm_registers_no_name32: array [0..31] of
    string = ('W0', 'W1', 'W2', 'W3', 'W4', 'W5', 'W6', 'W7', 'W8', 'W9', 'W10', 'W11', 'W12',
    'W13', 'W14', 'W15', 'W16', 'W17', 'W18', 'W19', 'W20', 'W21', 'W22', 'W23', 'W24', 'W25',
    'W26', 'W27', 'W28', 'W29', 'W30', 'W31');
  arm_registers_no_name: array [0..31] of
    string = ('X0', 'X1', 'X2', 'X3', 'X4', 'X5', 'X6', 'X7', 'X8', 'X9', 'X10', 'X11', 'X12',
    'X13', 'X14', 'X15', 'X16', 'X17', 'X18', 'X19', 'X20', 'X21', 'X22', 'X23', 'X24', 'X25',
    'X26', 'X27', 'X28', 'X29', 'X30', 'X31');

  arm_instructions_compare_and_branch: array of TOpcode = (
    (mnemonic: 'CBZ'; params: ((ptype: pt_wreg), (ptype: pt_label; offset: 5; maxval: $7ffff));
    mask: %11111111000000000000000000000000; Value: %00110100000000000000000000000000),
    (mnemonic: 'CBZ'; params: ((ptype: pt_xreg), (ptype: pt_label; offset: 5; maxval: $7ffff));
    mask: %11111111000000000000000000000000; Value: %10110100000000000000000000000000),
    (mnemonic: 'CBNZ'; params: ((ptype: pt_wreg), (ptype: pt_label; offset: 5; maxval: $7ffff));
    mask: %11111111000000000000000000000000; Value: %00110101000000000000000000000000),
    (mnemonic: 'CBNZ'; params: ((ptype: pt_xreg), (ptype: pt_label; offset: 5; maxval: $7ffff));
    mask: %11111111000000000000000000000000; Value: %10110101000000000000000000000000));

  arm_instructions_test_and_branch_imm: array of TOpcode = (
    (mnemonic: 'TBZ'; params: ((ptype: pt_xreg), (ptype: pt_imm2;
    offset: %10000000111110000000000000000000), (ptype: pt_label; offset: 5; maxval: $3FFF));
    mask: %11111111000000000000000000000000; Value: %10110110000000000000000000000000),
    (mnemonic: 'TBZ'; params: ((ptype: pt_wreg), (ptype: pt_imm2;
    offset: %10000000111110000000000000000000), (ptype: pt_label; offset: 5; maxval: $3FFF));
    mask: %11111111000000000000000000000000; Value: %00110110000000000000000000000000),
    (mnemonic: 'TBNZ'; params: ((ptype: pt_xreg), (ptype: pt_imm2;
    offset: %10000000111110000000000000000000), (ptype: pt_label; offset: 5; maxval: $3FFF));
    mask: %11111111000000000000000000000000; Value: %10110111000000000000000000000000),
    (mnemonic: 'TBNZ'; params: ((ptype: pt_wreg), (ptype: pt_imm2;
    offset: %10000000111110000000000000000000), (ptype: pt_label; offset: 5; maxval: $3FFF));
    mask: %11111111000000000000000000000000; Value: %00110111000000000000000000000000)
    );

  arm_instructions_unconditional_branch_imm: array of TOpcode = (
    (mnemonic: 'B'; params: ((ptype: pt_label; offset: 0; maxval: $3FFFFFF));
    mask: %11111100000000000000000000000000; Value: %00010100000000000000000000000000),
    (mnemonic: 'BL'; params: ((ptype: pt_label; offset: 0; maxval: $3FFFFFF));
    mask: %11111100000000000000000000000000; Value: %10010100000000000000000000000000));

  arm_instructions_conditional_branch_imm: array of TOpcode = (
    (mnemonic: 'B.EQ'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000000),
    (mnemonic: 'B.NE'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000001),
    (mnemonic: 'B.CS'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000010),
    (mnemonic: 'B.CC'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000011),
    (mnemonic: 'B.MI'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000100),
    (mnemonic: 'B.PL'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000101),
    (mnemonic: 'B.VS'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000110),
    (mnemonic: 'B.VC'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000000111),
    (mnemonic: 'B.HI'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001000),
    (mnemonic: 'B.LS'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001001),
    (mnemonic: 'B.GE'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001010),
    (mnemonic: 'B.LT'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001011),
    (mnemonic: 'B.GT'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001100),
    (mnemonic: 'B.LE'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001101),
    (mnemonic: 'B.AL'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001110),
    (mnemonic: 'B.NV'; params: ((ptype: pt_label; offset: 5; maxval: $7FFFF));
    mask: %11111111000000000000000000010000; Value: %01010100000000000000000000001111));

  arm_instructions_unconditional_branch_reg: array of TOpcode = (
    (mnemonic: 'ERET'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010110100111110000001111100000),
    (mnemonic: 'DRPS'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010110101111110000001111100000),

    (mnemonic: 'RETAA'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010110010111110000101111111111),
    (mnemonic: 'RETAB'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010110010111110000111111111111),

    (mnemonic: 'BR'; params: ((ptype: pt_xreg; offset: 5)); mask: %11111111111111111111110000011111;
    Value: %11010110000111110000000000000000),
    (mnemonic: 'BLR'; params: ((ptype: pt_xreg; offset: 5)); mask: %11111111111111111111110000011111;
    Value: %11010110001111110000000000000000),
    (mnemonic: 'RET'; params: ((ptype: pt_xreg; offset: 5; maxval: 31; extra: 0;
    optional: True; defvalue: 30)); mask: %11111111111111111111110000011111;
    Value: %11010110010111110000000000000000)
    );

  arm_instructions_exception_gen: array of TOpcode = (
    (mnemonic: 'SVC'; params: ((ptype: pt_imm; offset: 5; maxval: 65535));
    mask: %11111111111000000000000000011111; Value: %11010100000000000000000000000001),
    (mnemonic: 'HVC'; params: ((ptype: pt_imm; offset: 5; maxval: 65535));
    mask: %11111111111000000000000000011111; Value: %11010100000000000000000000000010),
    (mnemonic: 'SMC'; params: ((ptype: pt_imm; offset: 5; maxval: 65535));
    mask: %11111111111000000000000000011111; Value: %11010100000000000000000000000011),
    (mnemonic: 'BRK'; params: ((ptype: pt_imm; offset: 5; maxval: 65535));
    mask: %11111111111000000000000000011111; Value: %11010100001000000000000000000000),
    (mnemonic: 'HLT'; params: ((ptype: pt_imm; offset: 5; maxval: 65535));
    mask: %11111111111000000000000000011111; Value: %11010100010000000000000000000000),
    (mnemonic: 'DCPS1'; params: ((ptype: pt_imm; offset: 5; maxval: 65535;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111111000000000000000011111;
    Value: %11010100101000000000000000000001),
    (mnemonic: 'DCPS2'; params: ((ptype: pt_imm; offset: 5; maxval: 65535;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111111000000000000000011111;
    Value: %11010100101000000000000000000010),
    (mnemonic: 'DCPS3'; params: ((ptype: pt_imm; offset: 5; maxval: 65535;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111111000000000000000011111;
    Value: %11010100101000000000000000000011)
    );

  arm_instructions_sys_alts: array of topcode = (
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111100000000000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011000111100000000000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011100111100000000000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111100000100000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011000111100000100000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011100111100000100000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111100001000000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111100001100000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011000111100010000000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011000111100010100000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011000111100011000000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011000111100011100000;
    use: iu_disassembler),
    (mnemonic: 'AT'; params: ((ptype: pt_sysop_at; offset: 5), (ptype: pt_xreg));
    mask: %11111111111110000000000000000000; Value: %11010101000010000000000000000000;
    use: iu_assembler),

    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010110111010000100000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111011000100000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111011001000000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010110111101000100000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111101001000000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010110111101100100000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010110111111000100000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111111001000000;
    use: iu_disassembler),
    (mnemonic: 'DC'; params: ((ptype: pt_sysop_dc; offset: 5), (ptype: pt_xreg));
    mask: %11111111111110000000000000000000; Value: %11010101000010000000000000000000;
    use: iu_assembler),

    (mnemonic: 'IC'; params: ((ptype: pt_sysop_ic; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111000100000000;
    use: iu_disassembler),
    (mnemonic: 'IC'; params: ((ptype: pt_sysop_ic; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010000111010100000000;
    use: iu_disassembler),
    (mnemonic: 'IC'; params: ((ptype: pt_sysop_ic; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010110111010100100000;
    use: iu_disassembler),
    (mnemonic: 'IC'; params: ((ptype: pt_sysop_ic; offset: 5), (ptype: pt_xreg));
    mask: %11111111111110000000000000000000; Value: %11010101000010000000000000000000;
    use: iu_assembler),

    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000000000100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000000010100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000001100000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000001100000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011101000001100000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000001100100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000001100100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011101000001100100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000001101000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000001101100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000001110000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000001110100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000001110100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011101000001110100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000001111000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000001111100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000010010100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000011100000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000011100000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011101000011100000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000011100100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000011100100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011101000011100100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000011101000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000011101100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000011110000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000011110100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000011110100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011101000011110100000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000011001000011111000000;
    use: iu_disassembler),
    (mnemonic: 'TLBI'; params: ((ptype: pt_sysop_tlbi; offset: 5), (ptype: pt_xreg));
    mask: %11111111111111111111111111100000; Value: %11010101000010001000011111100000;
    use: iu_disassembler)
    );

  arm_instructions_system: array of TOpcode = (
    (mnemonic: 'MSR'; params: ((ptype: pt_pstatefield_SP), (ptype: pt_imm; offset: 8; maxval: 15));
    mask: %11111111111111111111000011111111; Value: %11010101000000000100000010111111),
    (mnemonic: 'MSR'; params: ((ptype: pt_pstatefield_daif_set), (ptype: pt_imm; offset: 8; maxval: 15));
    mask: %11111111111111111111000011111111;
    Value:
    %11010101000000110100000011011111),

    (mnemonic: 'MSR'; params: ((ptype: pt_pstatefield_daif_clr), (ptype: pt_imm; offset: 8; maxval: 15));
    mask: %11111111111111111111000011111111;
    Value:
    %11010101000000110100000011111111),

    (mnemonic: 'NOP'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000000011111),
    (mnemonic: 'YIELD'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000000111111),
    (mnemonic: 'WFE'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000001011111),
    (mnemonic: 'WFI'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000001111111),

    (mnemonic: 'SEV'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000010011111),
    (mnemonic: 'SEVL'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000010111111),
    (mnemonic: 'XPACLRI'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000011111111),
    (mnemonic: 'PACIA1716'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000100011111),
    (mnemonic: 'PACIB1716'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000101011111),
    (mnemonic: 'AUTIA1716'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000110011111),
    (mnemonic: 'AUTIB1716'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010000111011111),

    (mnemonic: 'ESB'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001000011111),
    (mnemonic: 'PSB'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001000111111),
    (mnemonic: 'TSB'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001001011111),
    (mnemonic: 'CSDB'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001010011111),

    (mnemonic: 'PACIAZ'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001100011111),
    (mnemonic: 'PACIASP'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001100111111),
    (mnemonic: 'PACIBZ'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001101011111),
    (mnemonic: 'PACIBSP'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001101111111),
    (mnemonic: 'AUTIAZ'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001110011111),
    (mnemonic: 'AUTHASP'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001110111111),
    (mnemonic: 'AUTIBZ'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001111011111),
    (mnemonic: 'AUTIBSP'; params: (); mask: %11111111111111111111111111111111;
    Value: %11010101000000110010001111111111),

    (mnemonic: 'BTI'; params: ((ptype: pt_imm; offset: 6; maxval: 3));
    mask: %11111111111111111111111100111111; Value: %11010101000000110010010000011111),

    (mnemonic: 'HINT'; params: ((ptype: pt_imm; offset: 5; maxval: 127));
    mask: %11111111111111111111000000011111; Value: %11010101000000110010000000011111),

    (mnemonic: 'CLREX'; params: ((ptype: pt_imm; offset: 8; maxval: 15; extra: 0;
    optional: True; defvalue: 15)); mask: %11111111111111111111000011111111;
    Value: %11010101000000110011000001011111),

    (mnemonic: 'DSB'; params: ((ptype: pt_barrier_option; offset: 4; maxval: 15));
    mask: %11111111111111111111000011111111; Value: %11010101000000110011000010011111),
    (mnemonic: 'DMB'; params: ((ptype: pt_barrier_option; offset: 4; maxval: 15));
    mask: %11111111111111111111000011111111; Value: %11010101000000110011000010111111),
    (mnemonic: 'ISB'; params: ((ptype: pt_barrier_option; offset: 4; maxval: 15;
    extra: 0; optional: True; defvalue: 15)); mask: %11111111111111111111000011111111;
    Value: %11010101000000110011000011011111),

    (mnemonic: 'SYS'; params: ((ptype: pt_imm; offset: 16; maxval: 7), (ptype: pt_creg;
    offset: 12), (ptype: pt_creg; offset: 8), (ptype: pt_imm; offset: 5; maxval: 7), (ptype: pt_xreg;
    offset: 0; maxval: 31; extra: 0; optional: True; defvalue: 31));
    mask: %11111111111110000000000000000000; Value: %11010101000010000000000000000000;
    use: iu_both; alt: @arm_instructions_sys_alts),
    (mnemonic: 'MSR'; params: ((ptype: pt_systemreg; offset: 5), (ptype: pt_xreg; offset: 0));
    mask: %11111111111110000000000000000000; Value: %11010101000100000000000000000000),
    (mnemonic: 'SYSL'; params: ((ptype: pt_imm; offset: 16; maxval: 7), (ptype: pt_creg;
    offset: 12), (ptype: pt_creg; offset: 8), (ptype: pt_imm; offset: 5; maxval: 7), (ptype: pt_xreg;
    offset: 0; maxval: 31; extra: 0; optional: True; defvalue: 31));
    mask: %11111111111110000000000000000000; Value: %11010101001010000000000000000000),
    (mnemonic: 'MRS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_systemreg; offset: 5));
    mask: %11111111111110000000000000000000; Value: %11010101001100000000000000000000));

  arm_instructions_unallocated: array of TOpcode = (
    (mnemonic: 'UNALLOCATED'; params: (); mask: %00011000000000000000000000000000;
    Value: %00000000000000000000000000000000));

  arm_instructions_load_store_exlusive: array of TOpcode = (
    (mnemonic: 'STXRB'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %00001000000000000111110000000000),
    (mnemonic: 'STLXRB'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %00001000000000001111110000000000),
    (mnemonic: 'LDXRB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %00001000010111110111110000000000),
    (mnemonic: 'LDAXRB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %00001000010111111111110000000000),
    (mnemonic: 'STLRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %00001000100111111111110000000000),
    (mnemonic: 'LDARB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %00001000110111111111110000000000),
    (mnemonic: 'STXRH'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %01001000000000000111110000000000),
    (mnemonic: 'STLXRH'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %01001000000000001111110000000000),
    (mnemonic: 'LDXRH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %01001000010111110111110000000000),
    (mnemonic: 'LDAXRH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %01001000010111111111110000000000),
    (mnemonic: 'STLRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %01001000100111111111110000000000),
    (mnemonic: 'LDARH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %01001000110111111111110000000000),
    (mnemonic: 'STXR'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %10001000000000000111110000000000),
    (mnemonic: 'STLXR'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %10001000000000001111110000000000),
    (mnemonic: 'STXP'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_wreg; offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31;
    extra: 0; optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000001000000000000000;
    Value: %10001000001000000000000000000000),
    (mnemonic: 'STLXP'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_wreg;
    offset: 0), (ptype: pt_wreg; offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31;
    extra: 0; optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000001000000000000000;
    Value: %10001000001000001000000000000000),
    (mnemonic: 'LDXR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %10001000010111110111110000000000),
    (mnemonic: 'LDAXR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %10001000010111111111110000000000),
    (mnemonic: 'LDXP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111111111000000000000000;
    Value: %10001000011111110000000000000000),
    (mnemonic: 'LDAXP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111111111000000000000000;
    Value: %10001000011111111000000000000000),
    (mnemonic: 'STLR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %10001000100111111111110000000000),
    (mnemonic: 'LDAR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %10001000110111111111110000000000),
    (mnemonic: 'STXR'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_xreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %11001000000000000111110000000000),
    (mnemonic: 'STLXR'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_xreg;
    offset: 0), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111000001111110000000000;
    Value: %11001000000000001111110000000000),
    (mnemonic: 'STXP'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_xreg;
    offset: 0), (ptype: pt_xreg; offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31;
    extra: 0; optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000001000000000000000;
    Value: %11001000001000000000000000000000),
    (mnemonic: 'STLXP'; params: ((ptype: pt_wreg; offset: 16), (ptype: pt_xreg;
    offset: 0), (ptype: pt_xreg; offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31;
    extra: 0; optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000001000000000000000;
    Value: %11001000001000001000000000000000),
    (mnemonic: 'LDXR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %11001000010111110111110000000000),
    (mnemonic: 'LDAXR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %11001000010111111111110000000000),
    (mnemonic: 'LDXP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111111111000000000000000;
    Value: %11001000011111110000000000000000),
    (mnemonic: 'LDAXP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index)); mask: %11111111111111111000000000000000;
    Value: %11001000011111111000000000000000),
    (mnemonic: 'STLR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %11001000100111111111110000000000),
    (mnemonic: 'LDAR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111111111111110000000000; Value: %11001000110111111111110000000000));
  arm_instructions_load_register_literal: array of TOpcode = (
    (mnemonic: 'LDR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_label;
    offset: 5; maxval: $7ffff)); mask: %11111111000000000000000000000000;
    Value: %00011000000000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_label;
    offset: 5; maxval: $7ffff)); mask: %11111111000000000000000000000000;
    Value: %00011100000000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_label;
    offset: 5; maxval: $7ffff)); mask: %11111111000000000000000000000000;
    Value: %01011000000000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_label;
    offset: 5; maxval: $7ffff)); mask: %11111111000000000000000000000000;
    Value: %01011100000000000000000000000000),
    (mnemonic: 'LDRSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_label;
    offset: 5; maxval: $7ffff)); mask: %11111111000000000000000000000000;
    Value: %10011000000000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_label;
    offset: 5; maxval: $7ffff)); mask: %11111111000000000000000000000000;
    Value: %10011100000000000000000000000000),
    (mnemonic: 'PRFM'; params: ((ptype: pt_prfop; offset: 0), (ptype: pt_label;
    offset: 5; maxval: $7ffff)); mask: %11111111000000000000000000000000;
    Value: %11011000000000000000000000000000));
  arm_instructions_load_store_no_allocate_pair_offset: array of TOpcode = (
    (mnemonic: 'STNP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101000000000000000000000000000),
    (mnemonic: 'STNP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101000000000000000000000000000),
    (mnemonic: 'STNP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101100000000000000000000000000),
    (mnemonic: 'STNP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %01101100000000000000000000000000),
    (mnemonic: 'STNP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101100000000000000000000000000),

    (mnemonic: 'LDNP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101000010000000000000000000000),
    (mnemonic: 'LDNP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101000010000000000000000000000),
    (mnemonic: 'LDNP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101100010000000000000000000000),
    (mnemonic: 'LDNP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %01101100010000000000000000000000),
    (mnemonic: 'LDNP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101100010000000000000000000000)
    );

  arm_instructions_load_store_register_pair_post_indexed: array of TOpcode = (
    (mnemonic: 'STP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %00101000100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %10101000100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %00101100100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %01101100100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %10101100100000000000000000000000),

    (mnemonic: 'LDP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %00101000110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %10101000110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %00101100110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %01101100110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %10101100110000000000000000000000),

    (mnemonic: 'LDPSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_single), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0)); mask: %11111111110000000000000000000000;
    Value: %01101000110000000000000000000000)
    );
  arm_instructions_load_store_register_pair_offset: array of TOpcode = (
    (mnemonic: 'STP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101001000000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101001000000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101101000000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %01101101000000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101101000000000000000000000000),

    (mnemonic: 'LDP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101001010000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101001010000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %00101101010000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %01101101010000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %10101101010000000000000000000000),

    (mnemonic: 'LDPSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index));
    mask: %11111111110000000000000000000000; Value: %01101001010000000000000000000000)
    );
  arm_instructions_load_store_register_pair_pre_indexed: array of TOpcode = (
    (mnemonic: 'STP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %00101001100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %10101001100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %00101101100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %01101101100000000000000000000000),
    (mnemonic: 'STP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %10101101100000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %00101001110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %10101001110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul4; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %00101101110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul8; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %01101101110000000000000000000000),
    (mnemonic: 'LDP'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_qreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_stopexp)); mask: %11111111110000000000000000000000;
    Value: %10101101110000000000000000000000),
    (mnemonic: 'LDPSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 10), (ptype: pt_xreg_or_sp; offset: 5; maxval: 31; extra: 0; optional: False;
    defvalue: 0; index: ind_index), (ptype: pt_imm_mul16; offset: 15; maxval: $7f;
    extra: 0; optional: True; defvalue: 0; index: ind_index)); mask: %11111111110000000000000000000000;
    Value: %01101001110000000000000000000000));

  arm_instructions_load_store_register_unscaled_immediate: array of TOpcode = (
    (mnemonic: 'STURB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000000000000000000000000000),
    (mnemonic: 'STURH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111000000000000000000000000000),

    (mnemonic: 'LDURB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000010000000000000000000000),
    (mnemonic: 'LDURH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111000010000000000000000000000),

    (mnemonic: 'LDURSB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000110000000000000000000000),
    (mnemonic: 'LDURSB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000100000000000000000000000),
    (mnemonic: 'LDURSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111000100000000000000000000000),

    (mnemonic: 'STUR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111000000000000000000000000000),
    (mnemonic: 'STUR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111000000000000000000000000000),
    (mnemonic: 'STUR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100000000000000000000000000),
    (mnemonic: 'STUR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111100000000000000000000000000),
    (mnemonic: 'STUR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111100000000000000000000000000),
    (mnemonic: 'STUR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111100000000000000000000000000),
    (mnemonic: 'STUR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100100000000000000000000000),
    (mnemonic: 'LDUR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111000010000000000000000000000),
    (mnemonic: 'LDUR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111000010000000000000000000000),
    (mnemonic: 'LDUR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100010000000000000000000000),
    (mnemonic: 'LDUR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111100010000000000000000000000),
    (mnemonic: 'LDUR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111100010000000000000000000000),
    (mnemonic: 'LDUR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111100010000000000000000000000),
    (mnemonic: 'LDUR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100110000000000000000000000),

    (mnemonic: 'PRFUM'; params: ((ptype: pt_prfop; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111000100000000000000000000000)
    );

  arm_instructions_load_store_register_immediate_post_indexed: array of TOpcode = (
    (mnemonic: 'STRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000000000000000010000000000),
    (mnemonic: 'STRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111000000000000000010000000000),
    (mnemonic: 'LDRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000010000000000010000000000),
    (mnemonic: 'LDRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111000010000000000010000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000110000000000010000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111000100000000000010000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111000110000000000010000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111000100000000000010000000000),
    (mnemonic: 'LDRSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111000100000000000010000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111000000000000000010000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111000000000000000010000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100000000000000010000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111100000000000000010000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111100000000000000010000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111100000000000000010000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100100000000000010000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111000010000000000010000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111000010000000000010000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100010000000000010000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %01111100010000000000010000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %10111100010000000000010000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %11111100010000000000010000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_simm;
    offset: 12; maxval: $1ff)); mask: %11111111111000000000110000000000;
    Value: %00111100110000000000010000000000)
    );
  arm_instructions_load_store_register_unprivileged: array of TOpcode = (
    (mnemonic: 'STTRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %00111000000000000000100000000000),
    (mnemonic: 'STTRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %01111000000000000000100000000000),

    (mnemonic: 'LDTRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %00111000010000000000100000000000),
    (mnemonic: 'LDTRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %01111000010000000000100000000000),

    (mnemonic: 'LDTRSB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %00111000110000000000100000000000),
    (mnemonic: 'LDTRSB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %00111000100000000000100000000000),

    (mnemonic: 'LDTRSH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %01111000110000000000100000000000),
    (mnemonic: 'LDTRSH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %01111000100000000000100000000000),

    (mnemonic: 'STTR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %10111000000000000000100000000000),
    (mnemonic: 'STTR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %11111000000000000000100000000000),

    (mnemonic: 'LDTR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %10111000010000000000100000000000),
    (mnemonic: 'LDTR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %11111000010000000000100000000000),

    (mnemonic: 'LDTRSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111111000000000110000000000; Value: %10111000100000000000100000000000)
    );

  arm_instructions_load_store_register_immediate_pre_indexed: array of TOpcode = (
    (mnemonic: 'STRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111000000000000000110000000000),
    (mnemonic: 'STRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %01111000000000000000110000000000),
    (mnemonic: 'LDRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111000010000000000110000000000),
    (mnemonic: 'LDRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %01111000010000000000110000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111000110000000000110000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111000100000000000110000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %01111000110000000000110000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %01111000100000000000110000000000),
    (mnemonic: 'LDRSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %10111000100000000000110000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %10111000000000000000110000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %11111000000000000000110000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111100000000000000110000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %01111100000000000000110000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %10111100000000000000110000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %11111100000000000000110000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111100100000000000110000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %10111000010000000000110000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %11111000010000000000110000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111100010000000000110000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %01111100010000000000110000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %10111100010000000000110000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %11111100010000000000110000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_simm;
    offset: 12; maxval: $1ff; extra: 0; optional: False; defvalue: 0; index: ind_stopexp));
    mask: %11111111111000000000110000000000; Value: %00111100110000000000110000000000)
    );
  arm_instructions_load_store_register_register_offset: array of TOpcode = (
    (mnemonic: 'STRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 0; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %10111000001000000000100000000000),
    (mnemonic: 'LDRB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 0; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %11111000011000000000100000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0; extra: 16;
    optional: False; defvalue: 0; index: ind_index), (ptype: pt_extend_amount;
    offset: 13; maxval: 0; extra: 12; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111000000000110000000000; Value: %00111000111000000000100000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0; extra: 16;
    optional: False; defvalue: 0; index: ind_index), (ptype: pt_extend_amount;
    offset: 13; maxval: 0; extra: 12; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111000000000110000000000; Value: %00111000101000000000100000000000),

    (mnemonic: 'STR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 2; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %10111000001000000000100000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 3; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %10111000001000000000100000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 0; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %00111100001000000000100000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 1; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %01111100001000000000100000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 2; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %10111100001000000000100000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 3; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %11111100001000000000100000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 4; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %00111100101000000000100000000000),

    (mnemonic: 'LDR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 2; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %10111000011000000000100000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 3; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %10111000011000000000100000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 0; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %00111100011000000000100000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 1; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %01111100011000000000100000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 2; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %10111100011000000000100000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 3; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %11111100011000000000100000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 4; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %00111100111000000000100000000000),

    (mnemonic: 'STRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 1; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %01111000001000000000100000000000),
    (mnemonic: 'LDRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 0; extra: 16; optional: False; defvalue: 0; index: ind_index), (ptype: pt_indexwidthspecifier;
    offset: 13; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_extend_amount; offset: 13; maxval: 1; extra: 12;
    optional: False; defvalue: 0; index: ind_index)); mask: %11111111111000000000110000000000;
    Value: %01111000011000000000100000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0; extra: 16;
    optional: False; defvalue: 0; index: ind_index), (ptype: pt_extend_amount;
    offset: 13; maxval: 1; extra: 12; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111000000000110000000000; Value: %01111000111000000000100000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0; extra: 16;
    optional: False; defvalue: 0; index: ind_index), (ptype: pt_extend_amount;
    offset: 13; maxval: 1; extra: 12; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111000000000110000000000; Value: %01111000101000000000100000000000),

    (mnemonic: 'LDRSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0; extra: 16;
    optional: False; defvalue: 0; index: ind_index), (ptype: pt_extend_amount;
    offset: 13; maxval: 2; extra: 12; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111000000000110000000000; Value: %10111000101000000000100000000000),
    (mnemonic: 'PRFM'; params: ((ptype: pt_prfop; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 0; extra: 16; optional: False; defvalue: 0;
    index: ind_index), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0; extra: 16;
    optional: False; defvalue: 0; index: ind_index), (ptype: pt_extend_amount;
    offset: 13; maxval: 2; extra: 12; optional: False; defvalue: 0; index: ind_index));
    mask: %11111111111000000000110000000000; Value: %11111000101000000000100000000000)
    );

  arm_instructions_load_store_register_unsigned_immediate: array of TOpcode = (
    (mnemonic: 'STRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 1; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111001000000000000000000000000),
    (mnemonic: 'STRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 2; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %01111001000000000000000000000000),
    (mnemonic: 'LDRB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 1; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111001010000000000000000000000),
    (mnemonic: 'LDRH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 2; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %01111001010000000000000000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 1; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111001110000000000000000000000),
    (mnemonic: 'LDRSB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 1; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111001100000000000000000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 2; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %01111001110000000000000000000000),
    (mnemonic: 'LDRSH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 2; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %01111001100000000000000000000000),
    (mnemonic: 'LDRSW'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 4; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %10111001100000000000000000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 4; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %10111001000000000000000000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 8; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %11111001000000000000000000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 1; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111101000000000000000000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 2; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %01111101000000000000000000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 4; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %10111101000000000000000000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 8; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %11111101000000000000000000000000),
    (mnemonic: 'STR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 16; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111101100000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 4; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %10111001010000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 8; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %11111001010000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 1; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111101010000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 2; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %01111101010000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 4; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %10111101010000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 8; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %11111101010000000000000000000000),
    (mnemonic: 'LDR'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_xreg; offset: 5;
    maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 16; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %00111101110000000000000000000000),
    (mnemonic: 'PRFM'; params: ((ptype: pt_prfop; offset: 0), (ptype: pt_xreg;
    offset: 5; maxval: 31; extra: 0; optional: False; defvalue: 0; index: ind_index), (ptype: pt_pimm;
    offset: 10; maxval: $fff; extra: 8; optional: False; defvalue: 0; index: ind_stop));
    mask: %11111111110000000000000000000000; Value: %11111001100000000000000000000000)
    );

  arm_instructions_adv_simd_load_store_multiple_structures: array of TOpcode = (
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100000000000111000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100000000001010000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100000000000110000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100000000000010000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100000000001000000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100000000000100000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100000000000000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100010000000111000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100010000001010000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100010000000110000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100010000000010000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100010000001000000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100010000000100000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001100010000000000000000000000));
  arm_instructions_adv_simd_load_store_multiple_structures_post_indexed: array of TOpcode = (
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100100111110111000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100100000000111000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100100111111010000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100100000001010000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100100111110110000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100100000000110000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100100111110010000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100100000000010000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100100111111000000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100100000001000000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100100111110100000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100100000000100000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111111111111111000000000000; Value: %00001100100111110000000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100100000000000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100110111110111000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100110000000111000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100110111111010000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100110000001010000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100110111110110000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100110000000110000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100110111110010000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100110000000010000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100110111111000000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100110000001000000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111100111111111000000000000; Value: %00001100110111110100000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100110000000100000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm32or64; offset: 30));
    mask: %10111111111111111111000000000000; Value: %00001100110111110000000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 4;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg; offset: 16));
    mask: %10111111111000001111000000000000; Value: %00001100110000000000000000000000)
    );
  arm_instructions_adv_simd_load_store_single_structure: array of TOpcode = (
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101000000000000000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101000000000100000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101000000001000000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101000000001000010000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101001000000000000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101001000000100000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101001000001000000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101001000001000010000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101000000000010000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101000000000110000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101000000001010000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101000000001010010000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101001000000010000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101001000000110000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101001000001010000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101001000001010010000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101010000000000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101010000000100000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101010000001000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 1; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101010000001000010000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101011000000000000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101011000000100000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101011000001000000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101011000001000010000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101010000000010000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101010000000110000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101010000001010000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101010000001010010000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110000000000000; Value: %00001101011000000010000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110010000000000; Value: %00001101011000000110000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111110110000000000; Value: %00001101011000001010000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 5; maxval: 3; extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111110000000000; Value: %00001101011000001010010000000000),
    (mnemonic: 'LD1R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001101010000001100000000000000),
    (mnemonic: 'LD2R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001101011000001100000000000000),
    (mnemonic: 'LD3R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001101010000001110000000000000),
    (mnemonic: 'LD4R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000000110000000000; ), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single));
    mask: %10111111111111111111000000000000; Value: %00001101011000001110000000000000));
  arm_instructions_adv_simd_load_store_single_structure_post_indexed: array of TOpcode = (
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101100111110000000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101100000000000000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101100111110100000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101100000000100000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101100111111000000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101100000001000000000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101100111111000010000000000),
    (mnemonic: 'ST1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101100000001000010000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101101111110000000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101101000000000000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101101111110100000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101101000000100000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101101111111000000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101101000001000000000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101101111111000010000000000),
    (mnemonic: 'ST2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101101000001000010000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101100111110010000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101100000000010000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101100111110110000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101100000000110000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101100111111010000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101100000001010000000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101100111111010010000000000),
    (mnemonic: 'ST3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101100000001010010000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101101111110010000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101101000000010000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101101111110110000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101101000000110000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101101111111010000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101101000001010000000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101101111111010010000000000),
    (mnemonic: 'ST4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101101000001010010000000000),

    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101100111110000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101100000000000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101100111110100000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101100000000100000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101100111111000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101100000001000000000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101100111111000010000000000),
    (mnemonic: 'LD1'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 1;
    extra: %01000000000000000001110000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101100000001000010000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101101111110000000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101101000000000000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101101111110100000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101101000000100000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101101111111000000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101101000001000000000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101101111111000010000000000),
    (mnemonic: 'LD2'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101101000001000010000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101100111110010000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101100000000010000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101100111110110000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101100000000110000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101100111111010000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101100000001010000000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101100111111010010000000000),
    (mnemonic: 'LD3'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 3;
    extra: %01000000000000000001000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101100000001010010000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val1; ));
    mask: %10111111111111111110000000000000; Value: %00001101101111110010000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('B')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110000000000000; Value: %00001101101000000010000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val2; ));
    mask: %10111111111111111110010000000000; Value: %00001101101111110110000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('H')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110010000000000; Value: %00001101101000000110000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val4; ));
    mask: %10111111111111111110110000000000; Value: %00001101101111111010000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('S')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001110110000000000; Value: %00001101101000001010000000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0;
    index: ind_single), (ptype: pt_imm_val8; ));
    mask: %10111111111111111111110000000000; Value: %00001101101111111010010000000000),
    (mnemonic: 'LD4'; params: ((ptype: pt_reglist_vectorsingle; offset: 0; maxval: 4;
    extra: %01000000000000000000000000000000 or (qword(Ord('D')) shl 32)), (ptype: pt_xreg;
    offset: 0; maxval: 0; extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_xreg;
    offset: 16)); mask: %10111111111000001111110000000000; Value: %00001101101000001010010000000000),

    (mnemonic: 'LD1R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111111111111000000000000;
    Value: %00001101110111111100000000000000),
    (mnemonic: 'LD1R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 1;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111000001111000000000000;
    Value: %00001101110000001100000000000000),
    (mnemonic: 'LD2R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111111111111000000000000;
    Value: %00001101111111111100000000000000),
    (mnemonic: 'LD2R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 2;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111000001111000000000000;
    Value: %00001101111000001110000000000000),
    (mnemonic: 'LD3R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111111111111000000000000;
    Value: %00001101110111111110000000000000),
    (mnemonic: 'LD3R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111000001111000000000000;
    Value: %00001101110000001110000000000000),
    (mnemonic: 'LD4R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111111111111000000000000;
    Value: %00001101111111111110000000000000),
    (mnemonic: 'LD4R'; params: ((ptype: pt_reglist_vector; offset: 0; maxval: 3;
    extra: %01000000000000000001100000000000), (ptype: pt_xreg; offset: 0; maxval: 0;
    extra: 0; optional: False; defvalue: 0; index: ind_single), (ptype: pt_imm_1shlval;
    offset: 10; maxval: 3)); mask: %10111111111000001111000000000000;
    Value: %00001101111000001110000000000000));

  arm_instructions_pc_rel_addressing: array of TOpcode = (
    (mnemonic: 'ADR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_addrlabel;
    offset: 5; maxval: 0; extra: 0)); mask: %10011111000000000000000000000000;
    Value: %00010000000000000000000000000000),
    (mnemonic: 'ADRP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_addrlabel;
    offset: 5; maxval: 0; extra: 1)); mask: %10011111000000000000000000000000;
    Value: %10010000000000000000000000000000));

  arm_instructions_add_subtract_imm: array of TOpcode = (
    (mnemonic: 'MOV'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_wreg_or_wsp; offset: 5));
    mask: %11111111111111111111111111100000; Value: %00010001000000000000001111100000),
    (mnemonic: 'MOV'; params: ((ptype: pt_xreg_or_sp; offset: 0), (ptype: pt_xreg_or_sp; offset: 5));
    mask: %11111111111111111111111111100000; Value: %10010001000000000000001111100000),
    (mnemonic: 'MOV'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_wreg_or_wsp; offset: 5));
    mask: %11111111111111111111100000111111; Value: %00010001000000000000000000011111),
    (mnemonic: 'MOV'; params: ((ptype: pt_xreg_or_sp; offset: 0), (ptype: pt_xreg_or_sp; offset: 5));
    mask: %11111111111111111111100000111111; Value: %10010001000000000000000000011111),

    (mnemonic: 'CMN'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_imm;
    offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22; maxval: 3; extra: 0;
    optional: True; defvalue: 0)); mask: %11111111000000000000000000011111;
    Value: %00110001000000000000000000011111),
    (mnemonic: 'CMN'; params: ((ptype: pt_xreg_or_sp; offset: 0), (ptype: pt_imm;
    offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22; maxval: 3; extra: 0;
    optional: True; defvalue: 0)); mask: %11111111000000000000000000011111;
    Value: %10110001000000000000000000011111),
    (mnemonic: 'CMP'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_imm;
    offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22; maxval: 3; extra: 0;
    optional: True; defvalue: 0)); mask: %11111111000000000000000000011111;
    Value: %01110001000000000000000000011111),
    (mnemonic: 'CMP'; params: ((ptype: pt_xreg_or_sp; offset: 0), (ptype: pt_imm;
    offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22; maxval: 3; extra: 0;
    optional: True; defvalue: 0)); mask: %11111111000000000000000000011111;
    Value: %11110001000000000000000000011111),

    (mnemonic: 'ADD'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_wreg_or_wsp;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %00010001000000000000000000000000),
    (mnemonic: 'ADD'; params: ((ptype: pt_xreg_or_sp; offset: 0), (ptype: pt_xreg_or_sp;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %10010001000000000000000000000000),
    (mnemonic: 'ADDS'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_wreg_or_wsp;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %00110001000000000000000000000000),
    (mnemonic: 'ADDS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg_or_sp;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %10110001000000000000000000000000),

    (mnemonic: 'SUB'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_wreg_or_wsp;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %01010001000000000000000000000000),
    (mnemonic: 'SUB'; params: ((ptype: pt_xreg_or_sp; offset: 0), (ptype: pt_xreg_or_sp;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %11010001000000000000000000000000),
    (mnemonic: 'SUBS'; params: ((ptype: pt_wreg_or_wsp; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %01110001000000000000000000000000),
    (mnemonic: 'SUBS'; params: ((ptype: pt_xreg_or_sp; offset: 0), (ptype: pt_xreg_or_sp;
    offset: 5), (ptype: pt_imm; offset: 10; maxval: $fff), (ptype: pt_lsl0or12; offset: 22;
    maxval: 3; extra: 0; optional: True; defvalue: 0)); mask: %11111111000000000000000000000000;
    Value: %11110001000000000000000000000000)
    );

  arm_instructions_logical_imm: array of TOpcode = (
    (mnemonic: 'AND'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 32));
    mask: %11111111100000000000000000000000; Value: %00010010000000000000000000000000),
    (mnemonic: 'AND'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 64));
    mask: %11111111100000000000000000000000; Value: %10010010000000000000000000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 32));
    mask: %11111111110000000000000000000000; Value: %00110010000000000000000000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 64));
    mask: %11111111100000000000000000000000; Value: %10110010000000000000000000000000),
    (mnemonic: 'EOR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 32));
    mask: %11111111110000000000000000000000; Value: %01010010000000000000000000000000),
    (mnemonic: 'EOR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 64));
    mask: %11111111100000000000000000000000; Value: %11010010000000000000000000000000),
    (mnemonic: 'TST'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_imm_bitmask;
    offset: 10; maxval: $1fff; extra: 32)); mask: %11111111110000000000000000011111;
    Value: %01110010000000000000000000011111),
    (mnemonic: 'TST'; params: ((ptype: pt_xreg; offset: 5), (ptype: pt_imm_bitmask;
    offset: 10; maxval: $1fff; extra: 64)); mask: %11111111100000000000000000011111;
    Value: %11110010000000000000000000011111),
    (mnemonic: 'ANDS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 32));
    mask: %11111111110000000000000000000000; Value: %01110010000000000000000000000000),
    (mnemonic: 'ANDS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_imm_bitmask; offset: 10; maxval: $1fff; extra: 64));
    mask: %11111111100000000000000000000000; Value: %11110010000000000000000000000000));

  arm_instructions_move_wide_imm: array of TOpcode = (
    (mnemonic: 'MOVN'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_imm; offset: 5;
    maxval: $ffff), (ptype: pt_lsldiv16; offset: 21; maxval: 3; extra: 0; optional: True; defvalue: 0));
    mask: %11111111100000000000000000000000; Value: %00010010100000000000000000000000),
    (mnemonic: 'MOVN'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_imm; offset: 5;
    maxval: $ffff), (ptype: pt_lsldiv16; offset: 21; maxval: 3; extra: 0; optional: True; defvalue: 0));
    mask: %11111111100000000000000000000000; Value: %10010010100000000000000000000000),
    (mnemonic: 'MOVZ'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_imm; offset: 5;
    maxval: $ffff), (ptype: pt_lsldiv16; offset: 21; maxval: 3; extra: 0; optional: True; defvalue: 0));
    mask: %11111111100000000000000000000000; Value: %01010010100000000000000000000000),
    (mnemonic: 'MOVZ'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_imm; offset: 5;
    maxval: $ffff), (ptype: pt_lsldiv16; offset: 21; maxval: 3; extra: 0; optional: True; defvalue: 0));
    mask: %11111111100000000000000000000000; Value: %11010010100000000000000000000000),
    (mnemonic: 'MOVK'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_imm; offset: 5;
    maxval: $ffff), (ptype: pt_lsldiv16; offset: 21; maxval: 3; extra: 0; optional: True; defvalue: 0));
    mask: %11111111100000000000000000000000; Value: %01110010100000000000000000000000),
    (mnemonic: 'MOVK'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_imm; offset: 5;
    maxval: $ffff), (ptype: pt_lsldiv16; offset: 21; maxval: 3; extra: 0; optional: True; defvalue: 0));
    mask: %11111111100000000000000000000000; Value: %11110010100000000000000000000000));

  arm_instructions_bit_field: array of TOpcode = (
    (mnemonic: 'SBFM'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm; offset: 16; maxval: $3f), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111110000000000000000000000; Value: %00010011000000000000000000000000),
    (mnemonic: 'SBFM'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_imm; offset: 16; maxval: $3f), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111110000000000000000000000; Value: %10010011010000000000000000000000),

    (mnemonic: 'BFM'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm; offset: 16; maxval: $3f), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111110000000000000000000000; Value: %00110011000000000000000000000000),
    (mnemonic: 'BFM'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_imm; offset: 16; maxval: $3f), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111110000000000000000000000; Value: %00110011010000000000000000000000),

    (mnemonic: 'UBFM'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_imm; offset: 16; maxval: $3f), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111110000000000000000000000; Value: %01010011000000000000000000000000),
    (mnemonic: 'UBFM'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_imm; offset: 16; maxval: $3f), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111110000000000000000000000; Value: %11010011010000000000000000000000));

  arm_instructions_extract: array of TOpcode = (
    (mnemonic: 'ROR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg2x;
    offset: 5; maxval: 0; extra: 16), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %01111111111000000000000000000000; Value: %00010011100000000000000000000000),
    (mnemonic: 'ROR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg2x;
    offset: 5; maxval: 0; extra: 16), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %01111111111000000000000000000000; Value: %00010011100000000000000000000000),
    (mnemonic: 'EXTR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 5), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111111000000000000000000000; Value: %00010011100000000000000000000000),
    (mnemonic: 'EXTR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 5), (ptype: pt_imm; offset: 10; maxval: $3f));
    mask: %11111111111000000000000000000000; Value: %10010011110000000000000000000000));

  arm_instructions_logical_shifted_register: array of TOpcode = (
    (mnemonic: 'AND'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %00001010000000000000000000000000),
    (mnemonic: 'AND'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %10001010000000000000000000000000),

    (mnemonic: 'BIC'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %00001010001000000000000000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %10001010001000000000000000000000),

    (mnemonic: 'MOV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg; offset: 16));
    mask: %11111111111000001111111111100000; Value: %00101010000000000000001111100000),
    (mnemonic: 'MOV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 16));
    mask: %11111111111000001111111111100000; Value: %10101010000000000000001111100000),
    (mnemonic: 'ORR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %00101010000000000000000000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %10101010000000000000000000000000),

    (mnemonic: 'MVN'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000001111100000; Value: %00101010001000000000001111100000),
    (mnemonic: 'MVN'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000001111100000; Value: %10101010001000000000001111100000),
    (mnemonic: 'ORN'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %00101010001000000000000000000000),
    (mnemonic: 'ORN'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %10101010001000000000000000000000),

    (mnemonic: 'EOR'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %01001010000000000000000000000000),
    (mnemonic: 'EOR'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %11001010000000000000000000000000),

    (mnemonic: 'EON'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %01001010001000000000000000000000),
    (mnemonic: 'EON'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %11001010001000000000000000000000),

    (mnemonic: 'TST'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_wreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000011111; Value: %01101010000000000000000000011111),
    (mnemonic: 'TST'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_xreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000011111; Value: %11101010000000000000000000011111),
    (mnemonic: 'ANDS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %01101010000000000000000000000000),
    (mnemonic: 'ANDS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %11101010000000000000000000000000),

    (mnemonic: 'BICS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %01101010001000000000000000000000),
    (mnemonic: 'BICS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %11101010001000000000000000000000));

  arm_instructions_add_subtract_shifted_register: array of TOpcode = (
    (mnemonic: 'ADD'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %00001011000000000000000000000000),
    (mnemonic: 'ADD'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %10001011000000000000000000000000),

    (mnemonic: 'CMN'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_wreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000011111;
    Value: %00101011000000000000000000011111),
    (mnemonic: 'CMN'; params: ((ptype: pt_xreg; offset: 5), (ptype: pt_xreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000011111;
    Value: %10101011000000000000000000011111),

    (mnemonic: 'ADDS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %00101011000000000000000000000000),
    (mnemonic: 'ADDS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %10101011000000000000000000000000),

    (mnemonic: 'NEG'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000001111100000;
    Value: %01001011000000000000001111100000),
    (mnemonic: 'NEG'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000001111100000;
    Value: %11001011000000000000001111100000),
    (mnemonic: 'SUB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %01001011000000000000000000000000),
    (mnemonic: 'SUB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %11001011000000000000000000000000),

    (mnemonic: 'CMP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000011111; Value: %01101011000000000000000000011111),
    (mnemonic: 'CMP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000011111; Value: %11101011000000000000000000011111),
    (mnemonic: 'NEGS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000001111100000;
    Value: %01101011000000000000001111100000),
    (mnemonic: 'NEGS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000001111100000;
    Value: %11101011000000000000001111100000),
    (mnemonic: 'SUBS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %01101011000000000000000000000000),
    (mnemonic: 'SUBS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_shift16; offset: 22; maxval: $3f; extra: 10; ));
    mask: %11111111001000000000000000000000; Value: %11101011000000000000000000000000));

  arm_instructions_add_subtract_extended_register: array of TOpcode = (
    (mnemonic: 'ADD'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 13), (ptype: pt_extend_amount_Extended_Register;
    offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000;
    Value: %00001011001000000000000000000000),
    (mnemonic: 'ADD'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0;
    extra: 16), (ptype: pt_extend_amount_Extended_Register; offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000; Value: %10001011001000000000000000000000),

    (mnemonic: 'CMN'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 13), (ptype: pt_extend_amount_Extended_Register;
    offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000011111;
    Value: %00101011001000000000000000011111),
    (mnemonic: 'CMN'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0;
    extra: 16), (ptype: pt_extend_amount_Extended_Register; offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000011111; Value: %10101011001000000000000000011111),
    (mnemonic: 'ADDS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 13), (ptype: pt_extend_amount_Extended_Register;
    offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000;
    Value: %00101011001000000000000000000000),
    (mnemonic: 'ADDS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0;
    extra: 16), (ptype: pt_extend_amount_Extended_Register; offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000; Value: %10101011001000000000000000000000),

    (mnemonic: 'SUB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 13), (ptype: pt_extend_amount_Extended_Register;
    offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000;
    Value: %01001011001000000000000000000000),
    (mnemonic: 'SUB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0;
    extra: 16), (ptype: pt_extend_amount_Extended_Register; offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000; Value: %11001011001000000000000000000000),

    (mnemonic: 'CMP'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 13), (ptype: pt_extend_amount_Extended_Register;
    offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000011111;
    Value: %01101011001000000000000000011111),
    (mnemonic: 'CMP'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0;
    extra: 16), (ptype: pt_extend_amount_Extended_Register; offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000011111; Value: %11101011001000000000000000011111),

    (mnemonic: 'SUBS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 13), (ptype: pt_extend_amount_Extended_Register;
    offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000;
    Value: %01101011001000000000000000000000),
    (mnemonic: 'SUBS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_indexwidthspecifier; offset: 13; maxval: 0;
    extra: 16), (ptype: pt_extend_amount_Extended_Register; offset: 13; maxval: 0; extra: 10));
    mask: %11111111111000000000000000000000; Value: %11101011001000000000000000000000));

  arm_instructions_add_subtract_with_carry: array of TOpcode = (
    (mnemonic: 'ADC'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010000000000000000000000000),
    (mnemonic: 'ADC'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010000000000000000000000000),

    (mnemonic: 'ADCS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00111010000000000000000000000000),
    (mnemonic: 'ADCS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10111010000000000000000000000000),

    (mnemonic: 'NGC'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg; offset: 16));
    mask: %11111111111000001111111111100000;
    Value: %01011010000000000000001111100000),
    (mnemonic: 'NGC'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 16));
    mask: %11111111111000001111111111100000;
    Value: %11011010000000000000001111100000),
    (mnemonic: 'SBC'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011010000000000000000000000000),
    (mnemonic: 'SBC'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %11011010000000000000000000000000),

    (mnemonic: 'NGCS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111111111100000;
    Value: %01111010000000000000001111100000),
    (mnemonic: 'NGCS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111111111100000;
    Value: %11111010000000000000001111100000),
    (mnemonic: 'SBCS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111010000000000000000000000000),
    (mnemonic: 'SBCS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %11111010000000000000000000000000));

  arm_instructions_conditional_compare_register: array of TOpcode = (
    (mnemonic: 'CCMN'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_wreg;
    offset: 16), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %00111010010000000000000000000000),
    (mnemonic: 'CCMN'; params: ((ptype: pt_xreg; offset: 5), (ptype: pt_wreg;
    offset: 16), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %10111010010000000000000000000000),

    (mnemonic: 'CCMP'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_wreg;
    offset: 16), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %01111010010000000000000000000000),
    (mnemonic: 'CCMP'; params: ((ptype: pt_xreg; offset: 5), (ptype: pt_wreg;
    offset: 16), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %11111010010000000000000000000000));

  arm_instructions_conditional_compare_immediate: array of TOpcode = (
    (mnemonic: 'CCMN'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_imm; offset: 16;
    maxval: $1f), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %00111010010000000000100000000000),
    (mnemonic: 'CCMN'; params: ((ptype: pt_xreg; offset: 5), (ptype: pt_imm; offset: 16;
    maxval: $1f), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %10111010010000000000100000000000),

    (mnemonic: 'CCMP'; params: ((ptype: pt_wreg; offset: 5), (ptype: pt_imm; offset: 16;
    maxval: $1f), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %01111010010000000000100000000000),
    (mnemonic: 'CCMP'; params: ((ptype: pt_xreg; offset: 5), (ptype: pt_imm; offset: 16;
    maxval: $1f), (ptype: pt_imm; offset: 0; maxval: $f), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000010000; Value: %11111010010000000000100000000000));

  arm_instructions_condional_select: array of TOpcode = (
    (mnemonic: 'CSEL'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %00011010100000000000000000000000),
    (mnemonic: 'CSEL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %10011010100000000000000000000000),

    (mnemonic: 'CSINC'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %00011010100000000000010000000000),
    (mnemonic: 'CSINC'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %10011010100000000000010000000000),

    (mnemonic: 'CSINV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %01011010100000000000000000000000),
    (mnemonic: 'CSINV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %11011010100000000000010000000000),

    (mnemonic: 'CSNEG'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %01011010100000000000010000000000),
    (mnemonic: 'CSNEG'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_cond; offset: 12));
    mask: %11111111111000000000110000000000; Value: %11011010100000000000010000000000)
    );

  arm_instructions_data_processing3_source: array of TOpcode = (
    (mnemonic: 'MUL'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011011000000000111110000000000),
    (mnemonic: 'MUL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011000000000111110000000000),

    (mnemonic: 'MADD'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_wreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011011000000000000000000000000),
    (mnemonic: 'MADD'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_xreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %10011011000000000000000000000000),

    (mnemonic: 'MNEG'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011011000000001111110000000000),
    (mnemonic: 'MNEG'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011000000001111110000000000),

    (mnemonic: 'MSUB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_wreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011011000000001000000000000000),
    (mnemonic: 'MSUB'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16), (ptype: pt_xreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %10011011000000001000000000000000),

    (mnemonic: 'SMULL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011001000000111110000000000),
    (mnemonic: 'SMADDL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_xreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %10011011001000000000000000000000),

    (mnemonic: 'SMNEGL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011001000001111110000000000),
    (mnemonic: 'SMSUBL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_xreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %10011011001000001000000000000000),

    (mnemonic: 'SMULH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011010000000111110000000000),

    (mnemonic: 'UMULL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011101000000111110000000000),
    (mnemonic: 'UMADDL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_xreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %10011011101000000000000000000000),

    (mnemonic: 'UMNEGL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011101000001111110000000000),
    (mnemonic: 'UMSUBL'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16), (ptype: pt_xreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %10011011101000001000000000000000),

    (mnemonic: 'UMULLH'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011011110000000111110000000000)
    );

  arm_instructions_data_processing2_source: array of TOpcode = (
    (mnemonic: 'UDIV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000000100000000000),
    (mnemonic: 'UDIV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000000100000000000),

    (mnemonic: 'SDIV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000000110000000000),
    (mnemonic: 'SDIV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000000110000000000),

    (mnemonic: 'LSLV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000010000000000000),
    (mnemonic: 'LSLV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000010000000000000),

    (mnemonic: 'LSRV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000010010000000000),
    (mnemonic: 'LSRV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000010010000000000),

    (mnemonic: 'ASRV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000010100000000000),
    (mnemonic: 'ASRV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000010100000000000),

    (mnemonic: 'RORV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000010110000000000),
    (mnemonic: 'RORV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000010110000000000),

    (mnemonic: 'CRC32B'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000100000000000000),
    (mnemonic: 'CRC32H'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000100010000000000),
    (mnemonic: 'CRC32W'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000100100000000000),
    (mnemonic: 'CRC32X'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000100110000000000),

    (mnemonic: 'CRC32CB'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000101000000000000),
    (mnemonic: 'CRC32CH'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000101010000000000),
    (mnemonic: 'CRC32CW'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_wreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011010110000000101100000000000),
    (mnemonic: 'CRC32CX'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_xreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %10011010110000000101110000000000)
    );

  arm_instructions_data_processing1_source: array of TOpcode = (
    (mnemonic: 'RBIT'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011010110000000000000000000000),
    (mnemonic: 'RBIT'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %11011010110000000000000000000000),

    (mnemonic: 'REV16'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011010110000000000010000000000),
    (mnemonic: 'REV16'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %11011010110000000000010000000000),

    (mnemonic: 'REV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011010110000000000100000000000),
    (mnemonic: 'REV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %11011010110000000000110000000000),

    (mnemonic: 'CLZ'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011010110000000001000000000000),
    (mnemonic: 'CLZ'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %11011010110000000001000000000000),

    (mnemonic: 'CLS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011010110000000001010000000000),
    (mnemonic: 'CLS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %11011010110000000001010000000000),

    (mnemonic: 'REV32'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %11011010110000000000100000000000));

  arm_instructions_floating_point_fixed_point_conversions: array of TOpcode = (
    (mnemonic: 'SCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110000000100000000000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110010000100000000000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110000000100000000000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110010000100000000000000000),

    (mnemonic: 'UCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110000000110000000000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110010000110000000000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110000000110000000000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110010000110000000000000000),

    (mnemonic: 'FCVTZS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110000110000000000000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110010110000000000000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110000110000000000000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110010110000000000000000000),

    (mnemonic: 'FCVTZU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110000110010000000000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_wreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %00011110010110010000000000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110000110010000000000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg;
    offset: 5), (ptype: pt_scale; offset: 10), (ptype: pt_cond; offset: 12; MaxVal: $3f));
    mask: %11111111111111110000000000000000; Value: %10011110010110010000000000000000));

  arm_instructions_floating_point_conditional_compare: array of TOpcode = (
    (mnemonic: 'FCCMP'; params: ((ptype: pt_sreg; offset: 5), (ptype: pt_sreg;
    offset: 16), (ptype: pt_imm; offset: 16; MaxVal: $f), (ptype: pt_cond; offset: 12; MaxVal: $f));
    mask: %11111111111000001111110000011111; Value: %00011110001000000010000000000000),
    (mnemonic: 'FCCMP'; params: ((ptype: pt_dreg; offset: 5), (ptype: pt_dreg;
    offset: 16), (ptype: pt_imm; offset: 16; MaxVal: $f), (ptype: pt_cond; offset: 12; MaxVal: $f));
    mask: %11111111111000001111110000011111; Value: %00011110011000000010000000000000),

    (mnemonic: 'FCCMPE'; params: ((ptype: pt_sreg; offset: 5), (ptype: pt_sreg;
    offset: 16), (ptype: pt_imm; offset: 16; MaxVal: $f), (ptype: pt_cond; offset: 12; MaxVal: $f));
    mask: %11111111111000001111110000011111; Value: %00011110001000000010000000010000),
    (mnemonic: 'FCCMPE'; params: ((ptype: pt_dreg; offset: 5), (ptype: pt_dreg;
    offset: 16), (ptype: pt_imm; offset: 16; MaxVal: $f), (ptype: pt_cond; offset: 12; MaxVal: $f));
    mask: %11111111111000001111110000011111; Value: %00011110011000000010000000010000)
    );

  arm_instructions_floating_point_data_processing2_source: array of TOpcode = (
    (mnemonic: 'FMUL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000000100000000000),
    (mnemonic: 'FMUL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000000100000000000),

    (mnemonic: 'FDIV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000001100000000000),
    (mnemonic: 'FDIV'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000001100000000000),

    (mnemonic: 'FADD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000010100000000000),
    (mnemonic: 'FADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000010100000000000),

    (mnemonic: 'FSUB'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000011100000000000),
    (mnemonic: 'FSUB'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000011100000000000),

    (mnemonic: 'FMAX'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000100100000000000),
    (mnemonic: 'FMAX'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000100100000000000),

    (mnemonic: 'FMIN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000101100000000000),
    (mnemonic: 'FMIN'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000101100000000000),

    (mnemonic: 'FMAXNM'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000110100000000000),
    (mnemonic: 'FMAXNM'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000110100000000000),

    (mnemonic: 'FMINNM'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000000111100000000000),
    (mnemonic: 'FMINNM'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000000111100000000000),

    (mnemonic: 'FNMUL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110001000001000100000000000),
    (mnemonic: 'FNMUL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00011110011000001000100000000000)
    );

  arm_instructions_floating_point_conditional_select: array of TOpcode = (
    (mnemonic: 'FCSEL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16), (ptype: pt_cond; offset: 12; MaxVal: $f));
    mask: %11111111111000000000110000000000; Value: %00011110001000000000110000000000),
    (mnemonic: 'FCSEL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16), (ptype: pt_cond; offset: 12; MaxVal: $f));
    mask: %11111111111000000000110000000000; Value: %00011110011000000000110000000000));

  arm_instructions_floating_point_immediate: array of TOpcode = (
    (mnemonic: 'FMOV'; params: ((ptype: pt_sreg; offset: 5), (ptype: pt_fpimm8; offset: 14; ));
    mask: %11111111111000000001111111100000; Value: %00011110001000000001000000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_dreg; offset: 5), (ptype: pt_fpimm8; offset: 14; ));
    mask: %11111111111000000001111111100000; Value: %00011110011000000001000000000000));

  arm_instructions_floating_point_compare: array of TOpcode = (
    (mnemonic: 'FCMP'; params: ((ptype: pt_sreg; offset: 5), (ptype: pt_sreg; offset: 16));
    mask: %11111111111000001111110000011111; Value: %00011110001000000010000000000000),
    (mnemonic: 'FCMP'; params: ((ptype: pt_sreg; offset: 5), (ptype: pt_imm_val0_0));
    mask: %11111111111111111111110000011111; Value: %00011110001000000010000000001000),
    (mnemonic: 'FCMP'; params: ((ptype: pt_dreg; offset: 5), (ptype: pt_dreg; offset: 16));
    mask: %11111111111000001111110000011111; Value: %00011110011000000010000000000000),
    (mnemonic: 'FCMP'; params: ((ptype: pt_dreg; offset: 5), (ptype: pt_imm_val0_0));
    mask: %11111111111111111111110000011111; Value: %00011110011000000010000000001000),

    (mnemonic: 'FCMPE'; params: ((ptype: pt_sreg; offset: 5), (ptype: pt_sreg; offset: 16));
    mask: %11111111111000001111110000011111; Value: %00011110001000000010000000010000),
    (mnemonic: 'FCMPE'; params: ((ptype: pt_sreg; offset: 5), (ptype: pt_imm_val0_0));
    mask: %11111111111111111111110000011111; Value: %00011110001000000010000000011000),
    (mnemonic: 'FCMPE'; params: ((ptype: pt_dreg; offset: 5), (ptype: pt_dreg; offset: 16));
    mask: %11111111111000001111110000011111; Value: %00011110011000000010000000010000),
    (mnemonic: 'FCMPE'; params: ((ptype: pt_dreg; offset: 5), (ptype: pt_imm_val0_0));
    mask: %11111111111111111111110000011111; Value: %00011110011000000010000000011000)
    );

  arm_instructions_floating_point_data_processing1_source: array of TOpcode = (
    (mnemonic: 'FMOV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000000100000000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000000100000000000000),

    (mnemonic: 'FABS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000001100000000000000),
    (mnemonic: 'FABS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000001100000000000000),

    (mnemonic: 'FNEG'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000010100000000000000),
    (mnemonic: 'FNEG'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000010100000000000000),

    (mnemonic: 'FSQRT'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000011100000000000000),
    (mnemonic: 'FSQRT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000011100000000000000),

    (mnemonic: 'FCVT'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110111000100100000000000000),
    (mnemonic: 'FCVT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110111000101100000000000000),
    (mnemonic: 'FCVT'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000111100000000000000),
    (mnemonic: 'FCVT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000101100000000000000),
    (mnemonic: 'FCVT'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000111100000000000000),
    (mnemonic: 'FCVT'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000100100000000000000),

    (mnemonic: 'FRINTN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001000100000000000000),
    (mnemonic: 'FRINTN'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001000100000000000000),

    (mnemonic: 'FRINTP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001001100000000000000),
    (mnemonic: 'FRINTP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001001100000000000000),

    (mnemonic: 'FRINTM'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001010100000000000000),
    (mnemonic: 'FRINTM'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001010100000000000000),

    (mnemonic: 'FRINTZ'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001011100000000000000),
    (mnemonic: 'FRINTZ'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001011100000000000000),

    (mnemonic: 'FRINTA'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001100100000000000000),
    (mnemonic: 'FRINTA'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001100100000000000000),

    (mnemonic: 'FRINTX'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001110100000000000000),
    (mnemonic: 'FRINTX'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001110100000000000000),

    (mnemonic: 'FRINTI'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001111100000000000000),
    (mnemonic: 'FRINTI'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001111100000000000000));

  arm_instructions_floating_point_integer_conversions: array of TOpcode = (
    (mnemonic: 'FCVTNS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000000000000000000000),
    (mnemonic: 'FCVTNS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001000000000000000000000),
    (mnemonic: 'FCVTNS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000000000000000000000),
    (mnemonic: 'FCVTNS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011000000000000000000000),

    (mnemonic: 'FCVTNU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000010000000000000000),
    (mnemonic: 'FCVTNU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001000010000000000000000),
    (mnemonic: 'FCVTNU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000010000000000000000),
    (mnemonic: 'FCVTNU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011000010000000000000000),

    (mnemonic: 'SCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000100000000000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001000100000000000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000100000000000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011000100000000000000000),

    (mnemonic: 'UCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001000110000000000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001000110000000000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011000110000000000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011000110000000000000000),

    (mnemonic: 'FCVTAS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001000000000000000000),
    (mnemonic: 'FCVTAS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001001000000000000000000),
    (mnemonic: 'FCVTAS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001000000000000000000),
    (mnemonic: 'FCVTAS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011001000000000000000000),

    (mnemonic: 'FCVTAU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001010000000000000000),
    (mnemonic: 'FCVTAU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001001010000000000000000),
    (mnemonic: 'FCVTAU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011001010000000000000000),
    (mnemonic: 'FCVTAU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011001010000000000000000),

    (mnemonic: 'FMOV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001110000000000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001001100000000000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011001110000000000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_vreg_D_Index1; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110101011110000000000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011001100000000000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_vreg_D_Index1; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110101011100000000000000000),

    (mnemonic: 'FCVTPS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001010000000000000000000),
    (mnemonic: 'FCVTPS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001010000000000000000000),
    (mnemonic: 'FCVTPS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011010000000000000000000),
    (mnemonic: 'FCVTPS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011010000000000000000000),

    (mnemonic: 'FCVTPU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001010010000000000000000),
    (mnemonic: 'FCVTPU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001010010000000000000000),
    (mnemonic: 'FCVTPU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011010010000000000000000),
    (mnemonic: 'FCVTPU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011010010000000000000000),

    (mnemonic: 'FCVTMS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001100000000000000000000),
    (mnemonic: 'FCVTMS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001100000000000000000000),
    (mnemonic: 'FCVTMS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011100000000000000000000),
    (mnemonic: 'FCVTMS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011100000000000000000000),

    (mnemonic: 'FCVTMU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001100010000000000000000),
    (mnemonic: 'FCVTMU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001100010000000000000000),
    (mnemonic: 'FCVTMU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011100010000000000000000),
    (mnemonic: 'FCVTMU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011100010000000000000000),

    (mnemonic: 'FCVTZS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001110000000000000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001110000000000000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011110000000000000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011110000000000000000000),

    (mnemonic: 'FCVTZU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110001110010000000000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110001110010000000000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00011110011110010000000000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %10011110011110010000000000000000));

  arm_instructions_floating_point_data_processing3_source: array of TOpcode = (
    (mnemonic: 'FMADD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16), (ptype: pt_sreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111000000000000000000000000),
    (mnemonic: 'FMADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16), (ptype: pt_dreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111010000000000000000000000),

    (mnemonic: 'FMSUB'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16), (ptype: pt_sreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111000000001000000000000000),
    (mnemonic: 'FMSUB'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16), (ptype: pt_dreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111010000001000000000000000),

    (mnemonic: 'FNMADD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16), (ptype: pt_sreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111001000000000000000000000),
    (mnemonic: 'FNMADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16), (ptype: pt_dreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111011000000000000000000000),

    (mnemonic: 'FNMSUB'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16), (ptype: pt_sreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111001000001000000000000000),
    (mnemonic: 'FNMSUB'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16), (ptype: pt_dreg; offset: 10));
    mask: %11111111111000001000000000000000; Value: %00011111011000001000000000000000));

  arm_instructions_adv_simd_three_same: array of TOpcode = (
    (mnemonic: 'SHADD'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000000010000000000),
    (mnemonic: 'SQADD'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00001110001000000000110000000000),
    (mnemonic: 'SRHADD'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000001010000000000),
    (mnemonic: 'SHSUB'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000010010000000000),
    (mnemonic: 'SQSUB'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000010110000000000),
    (mnemonic: 'CMGT'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000011010000000000),
    (mnemonic: 'CMGE'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000011110000000000),
    (mnemonic: 'SSHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000100010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000100110000000000),
    (mnemonic: 'SRSHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000101010000000000),
    (mnemonic: 'SQRSHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000101110000000000),
    (mnemonic: 'SMAX'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000110010000000000),
    (mnemonic: 'SMIN'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000110110000000000),
    (mnemonic: 'SABD'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000111010000000000),
    (mnemonic: 'SABA'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000000111110000000000),
    (mnemonic: 'ADD'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00001110001000001000010000000000),
    (mnemonic: 'CMTST'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00001110001000001000110000000000),
    (mnemonic: 'MLA'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000001001010000000000),
    (mnemonic: 'MUL'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000001001110000000000),
    (mnemonic: 'SMAXP'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000001010010000000000),
    (mnemonic: 'SMINP'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000001010110000000000),
    (mnemonic: 'SQDMULH'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00001110001000001011010000000000),
    (mnemonic: 'ADDP'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00001110001000001011110000000000),

    (mnemonic: 'FMAXNM'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110001000001100010000000000),
    (mnemonic: 'FMLA'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110001000001100110000000000),
    (mnemonic: 'FADD'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110001000001101010000000000),
    (mnemonic: 'FMULX'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110001000001101110000000000),
    (mnemonic: 'FCMEQ'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110001000001110010000000000),
    (mnemonic: 'FMAX'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110001000001111010000000000),
    (mnemonic: 'FRECPS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110001000001111110000000000),

    (mnemonic: 'ADD'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00001110001000000001110000000000),
    (mnemonic: 'ADD'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01001110001000000001110000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00001110011000000001110000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01001110011000000001110000000000),

    (mnemonic: 'FMINNM'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110101000001100010000000000),
    (mnemonic: 'FMLS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16));
    mask: %10111111101000001111110000000000; Value: %00001110101000001100110000000000),
    (mnemonic: 'FSUB'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16));
    mask: %10111111101000001111110000000000; Value: %00001110101000001101010000000000),
    (mnemonic: 'FMIN'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16));
    mask: %10111111101000001111110000000000; Value: %00001110101000001111010000000000),
    (mnemonic: 'FRSQRTS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00001110101000001111110000000000),

    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00001110101000000001110000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01001110101000000001110000000000),
    (mnemonic: 'ORN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00001110111000000001110000000000),
    (mnemonic: 'ORN'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01001110111000000001110000000000),

    (mnemonic: 'UHADD'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000000010000000000),
    (mnemonic: 'UQADD'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00101110001000000000110000000000),
    (mnemonic: 'URHADD'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000001010000000000),
    (mnemonic: 'UHSUB'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000010010000000000),
    (mnemonic: 'UQSUB'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00101110001000000010110000000000),

    (mnemonic: 'CMHI'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000011010000000000),
    (mnemonic: 'CMHS'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000011110000000000),
    (mnemonic: 'USHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000100010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000100110000000000),
    (mnemonic: 'URSHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000101010000000000),
    (mnemonic: 'UQRSHL'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000101110000000000),
    (mnemonic: 'UMAX'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000110010000000000),
    (mnemonic: 'UMIN'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000110110000000000),
    (mnemonic: 'UABD'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000111010000000000),
    (mnemonic: 'UABA'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000000111110000000000),

    (mnemonic: 'SUB'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00101110001000001000010000000000),
    (mnemonic: 'CMEQ'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_vreg_T; offset: 16));
    mask: %10111111001000001111110000000000;
    Value: %00101110001000001000110000000000),
    (mnemonic: 'MLS'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000001001010000000000),

    (mnemonic: 'PMUL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %00101110001000001001110000000000),
    (mnemonic: 'PMUL'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01101110001000001001110000000000),
    (mnemonic: 'UMAXP'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000001010010000000000),
    (mnemonic: 'UMINP'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16)); mask: %10111111001000001111110000000000;
    Value: %00101110001000001010110000000000),
    (mnemonic: 'SQRDMULH'; params: ((ptype: pt_vreg_T_sizenot3or0;
    offset: 0), (ptype: pt_vreg_T_sizenot3or0; offset: 5), (ptype: pt_vreg_T_sizenot3or0; offset: 16));
    mask: %10111111001000001111110000000000; Value: %00101110001000001011010000000000),

    (mnemonic: 'FMAXNMP'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110001000001100010000000000),
    (mnemonic: 'FADDP'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16));
    mask: %10111111101000001111110000000000; Value: %00101110001000001101010000000000),
    (mnemonic: 'FMUL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16));
    mask: %10111111101000001111110000000000; Value: %00101110001000001101110000000000),
    (mnemonic: 'FCMGE'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110001000001110010000000000),
    (mnemonic: 'FACGE'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110001000001110110000000000),
    (mnemonic: 'FMAXP'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110001000001111010000000000),
    (mnemonic: 'FDIV'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16));
    mask: %10111111101000001111110000000000; Value: %00101110001000001111110000000000),

    (mnemonic: 'EOR'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00101110001000000001110000000000),
    (mnemonic: 'EOR'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01101110001000000001110000000000),
    (mnemonic: 'BSL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00101110011000000001110000000000),
    (mnemonic: 'BSL'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01101110011000000001110000000000),

    (mnemonic: 'FMINNMP'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110101000001100010000000000),
    (mnemonic: 'FABD'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110101000001101010000000000),
    (mnemonic: 'FCMGT'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110101000001110010000000000),
    (mnemonic: 'FACGT'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110101000001110110000000000),
    (mnemonic: 'FMINP'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_SD_2bit; offset: 16)); mask: %10111111101000001111110000000000;
    Value: %00101110101000001111010000000000),

    (mnemonic: 'BIT'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00101110101000000001110000000000),
    (mnemonic: 'BIT'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01101110101000000001110000000000),
    (mnemonic: 'BIF'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %00101110111000000001110000000000),
    (mnemonic: 'BIF'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000;
    Value: %01101110111000000001110000000000));

  arm_instructions_adv_simd_three_different: array of TOpcode = (
    (mnemonic: 'SADDL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000000000000000000),
    (mnemonic: 'SADDL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000000000000000000),
    (mnemonic: 'SADDL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000000000000000000),
    (mnemonic: 'SADDL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000000000000000000),
    (mnemonic: 'SADDL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000000000000000000),
    (mnemonic: 'SADDL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000000000000000000),

    (mnemonic: 'SADDW'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000001000000000000),
    (mnemonic: 'SADDW2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000001000000000000),
    (mnemonic: 'SADDW'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000001000000000000),
    (mnemonic: 'SADDW2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000001000000000000),
    (mnemonic: 'SADDW'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000001000000000000),
    (mnemonic: 'SADDW2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000001000000000000),

    (mnemonic: 'SSUBL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000010000000000000),
    (mnemonic: 'SSUBL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000010000000000000),
    (mnemonic: 'SSUBL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000010000000000000),
    (mnemonic: 'SSUBL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000010000000000000),
    (mnemonic: 'SSUBL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000010000000000000),
    (mnemonic: 'SSUBL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000010000000000000),

    (mnemonic: 'SSUBW'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000011000000000000),
    (mnemonic: 'SSUBW2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000011000000000000),
    (mnemonic: 'SSUBW'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000011000000000000),
    (mnemonic: 'SSUBW2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000011000000000000),
    (mnemonic: 'SSUBW'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000011000000000000),
    (mnemonic: 'SSUBW2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000011000000000000),

    (mnemonic: 'ADDHN'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000100000000000000),
    (mnemonic: 'ADDHN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000100000000000000),
    (mnemonic: 'ADDHN'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000100000000000000),
    (mnemonic: 'ADDHN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000100000000000000),
    (mnemonic: 'ADDHN'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000100000000000000),
    (mnemonic: 'ADDHN2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000100000000000000),

    (mnemonic: 'SABAL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000101000000000000),
    (mnemonic: 'SABAL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000101000000000000),
    (mnemonic: 'SABAL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000101000000000000),
    (mnemonic: 'SABAL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000101000000000000),
    (mnemonic: 'SABAL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000101000000000000),
    (mnemonic: 'SABAL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000101000000000000),

    (mnemonic: 'SUBHN'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000110000000000000),
    (mnemonic: 'SUBHN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000110000000000000),
    (mnemonic: 'SUBHN'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000110000000000000),
    (mnemonic: 'SUBHN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000110000000000000),
    (mnemonic: 'SUBHN'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000110000000000000),
    (mnemonic: 'SUBHN2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000110000000000000),

    (mnemonic: 'SABDL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000000111000000000000),
    (mnemonic: 'SABDL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000000111000000000000),
    (mnemonic: 'SABDL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000000111000000000000),
    (mnemonic: 'SABDL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000000111000000000000),
    (mnemonic: 'SABDL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000000111000000000000),
    (mnemonic: 'SABDL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000000111000000000000),

    (mnemonic: 'SMLAL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000001000000000000000),
    (mnemonic: 'SMLAL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000001000000000000000),
    (mnemonic: 'SMLAL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000001000000000000000),
    (mnemonic: 'SMLAL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000001000000000000000),
    (mnemonic: 'SMLAL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000001000000000000000),
    (mnemonic: 'SMLAL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000001000000000000000),

    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000001001000000000000),
    (mnemonic: 'SQDMLAL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000001001000000000000),
    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000001001000000000000),
    (mnemonic: 'SQDMLAL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000001001000000000000),
    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000001001000000000000),
    (mnemonic: 'SQDMLAL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000001001000000000000),

    (mnemonic: 'SMLSL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000001010000000000000),
    (mnemonic: 'SMLSL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000001010000000000000),
    (mnemonic: 'SMLSL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000001010000000000000),
    (mnemonic: 'SMLSL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000001010000000000000),
    (mnemonic: 'SMLSL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000001010000000000000),
    (mnemonic: 'SMLSL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000001010000000000000),

    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000001011000000000000),
    (mnemonic: 'SQDMLSL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000001011000000000000),
    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000001011000000000000),
    (mnemonic: 'SQDMLSL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000001011000000000000),
    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000001011000000000000),
    (mnemonic: 'SQDMLSL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000001011000000000000),

    (mnemonic: 'SMULL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000001100000000000000),
    (mnemonic: 'SMULL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000001100000000000000),
    (mnemonic: 'SMULL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000001100000000000000),
    (mnemonic: 'SMULL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000001100000000000000),
    (mnemonic: 'SMULL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000001100000000000000),
    (mnemonic: 'SMULL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000001100000000000000),

    (mnemonic: 'SQDMULL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000001101000000000000),
    (mnemonic: 'SQDMULL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000001101000000000000),
    (mnemonic: 'SQDMULL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000001101000000000000),
    (mnemonic: 'SQDMULL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000001101000000000000),
    (mnemonic: 'SQDMULL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000001101000000000000),
    (mnemonic: 'SQDMULL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000001101000000000000),

    (mnemonic: 'PMULL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110001000001110000000000000),
    (mnemonic: 'PMULL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110001000001110000000000000),
    (mnemonic: 'PMULL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110011000001110000000000000),
    (mnemonic: 'PMULL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110011000001110000000000000),
    (mnemonic: 'PMULL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00001110101000001110000000000000),
    (mnemonic: 'PMULL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01001110101000001110000000000000),

    (mnemonic: 'UADDL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000000000000000000),
    (mnemonic: 'UADDL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000000000000000000),
    (mnemonic: 'UADDL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000000000000000000),
    (mnemonic: 'UADDL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000000000000000000),
    (mnemonic: 'UADDL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000000000000000000),
    (mnemonic: 'UADDL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000000000000000000),

    (mnemonic: 'UADDW'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000001000000000000),
    (mnemonic: 'UADDW2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000001000000000000),
    (mnemonic: 'UADDW'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000001000000000000),
    (mnemonic: 'UADDW2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000001000000000000),
    (mnemonic: 'UADDW'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000001000000000000),
    (mnemonic: 'UADDW2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000001000000000000),

    (mnemonic: 'USUBL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000010000000000000),
    (mnemonic: 'USUBL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000010000000000000),
    (mnemonic: 'USUBL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000010000000000000),
    (mnemonic: 'USUBL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000010000000000000),
    (mnemonic: 'USUBL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000010000000000000),
    (mnemonic: 'USUBL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000010000000000000),

    (mnemonic: 'USUBW'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000011000000000000),
    (mnemonic: 'USUBW2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000011000000000000),
    (mnemonic: 'USUBW'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000011000000000000),
    (mnemonic: 'USUBW2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000011000000000000),
    (mnemonic: 'USUBW'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000011000000000000),
    (mnemonic: 'USUBW2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000011000000000000),

    (mnemonic: 'RADDHN'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000100000000000000),
    (mnemonic: 'RADDHN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000100000000000000),
    (mnemonic: 'RADDHN'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000100000000000000),
    (mnemonic: 'RADDHN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000100000000000000),
    (mnemonic: 'RADDHN'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000100000000000000),
    (mnemonic: 'RADDHN2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000100000000000000),

    (mnemonic: 'UABAL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000101000000000000),
    (mnemonic: 'UABAL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000101000000000000),
    (mnemonic: 'UABAL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000101000000000000),
    (mnemonic: 'UABAL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000101000000000000),
    (mnemonic: 'UABAL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000101000000000000),
    (mnemonic: 'UABAL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000101000000000000),

    (mnemonic: 'RSUBHN'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000110000000000000),
    (mnemonic: 'RSUBHN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000110000000000000),
    (mnemonic: 'RSUBHN'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000110000000000000),
    (mnemonic: 'RSUBHN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000110000000000000),
    (mnemonic: 'RSUBHN'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000110000000000000),
    (mnemonic: 'RSUBHN2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000110000000000000),

    (mnemonic: 'UABDL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000000111000000000000),
    (mnemonic: 'UABDL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000000111000000000000),
    (mnemonic: 'UABDL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000000111000000000000),
    (mnemonic: 'UABDL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000000111000000000000),
    (mnemonic: 'UABDL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000000111000000000000),
    (mnemonic: 'UABDL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000000111000000000000),

    (mnemonic: 'UMLAL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000001000000000000000),
    (mnemonic: 'UMLAL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000001000000000000000),
    (mnemonic: 'UMAXP'; params: ((ptype: pt_vreg_T_sizenot3;
    offset: 0), (ptype: pt_vreg_T_sizenot3; offset: 5), (ptype: pt_vreg_T_sizenot3; offset: 16));
    mask: %10111111001000001111110000000000; Value: %00101110001000001010010000000000),
    (mnemonic: 'UMLAL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000001000000000000000),
    (mnemonic: 'UMLAL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000001000000000000000),
    (mnemonic: 'UMLAL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000001000000000000000),
    (mnemonic: 'UMLAL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000001000000000000000),

    (mnemonic: 'UMLSL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000001010000000000000),
    (mnemonic: 'UMLSL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000001010000000000000),
    (mnemonic: 'UMLSL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000001010000000000000),
    (mnemonic: 'UMLSL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000001010000000000000),
    (mnemonic: 'UMLSL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000001010000000000000),
    (mnemonic: 'UMLSL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000001010000000000000),

    (mnemonic: 'UMULL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110001000001100000000000000),
    (mnemonic: 'UMULL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_16B;
    offset: 5), (ptype: pt_vreg_16B; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110001000001100000000000000),
    (mnemonic: 'UMULL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4H;
    offset: 5), (ptype: pt_vreg_4H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110011000001100000000000000),
    (mnemonic: 'UMULL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_8H;
    offset: 5), (ptype: pt_vreg_8H; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110011000001100000000000000),
    (mnemonic: 'UMULL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2S;
    offset: 5), (ptype: pt_vreg_2S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %00101110101000001100000000000000),
    (mnemonic: 'UMULL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_4S;
    offset: 5), (ptype: pt_vreg_4S; offset: 5)); mask: %11111111111000001111110000000000;
    Value: %01101110101000001100000000000000)
    );

  arm_instructions_adv_simd_two_reg_misc: array of TOpcode = (
    (mnemonic: 'REV64'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5)); mask: %10111111001111111111110000000000; Value: %00001110001000000000100000000000),
    (mnemonic: 'REV16'; params: ((ptype: pt_vreg_B_1bit; offset: 0), (ptype: pt_vreg_B_1bit;
    offset: 5));
    mask: %10111111111111111111110000000000; Value: %00001110001000000000100000000000),

    (mnemonic: 'SADDLP'; params: ((ptype: pt_vreg_T2; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000; Value: %00001110001000000010100000000000),
    (mnemonic: 'SUQADD'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000;
    Value: %00001110001000000011100000000000),

    (mnemonic: 'CLS'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5)); mask: %10111111001111111111110000000000; Value: %00001110001000000100100000000000),
    (mnemonic: 'CNT'; params: ((ptype: pt_vreg_B_1bit; offset: 0), (ptype: pt_vreg_B_1bit; offset: 5));
    mask: %10111111111111111111110000000000; Value: %00001110001000000101100000000000),
    (mnemonic: 'SADALP'; params: ((ptype: pt_vreg_T2; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000; Value: %00001110001000000110100000000000),

    (mnemonic: 'SQABS'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000;
    Value: %00001110001000000111100000000000),
    (mnemonic: 'CMGT'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111001111111111110000000000;
    Value: %00001110001000001000100000000000),
    (mnemonic: 'CMEQ'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111001111111111110000000000;
    Value: %00001110001000001001100000000000),
    (mnemonic: 'CMLT'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111001111111111110000000000;
    Value: %00001110001000001010100000000000),
    (mnemonic: 'ABS'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000;
    Value: %00001110001000001011100000000000),

    (mnemonic: 'XTN'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1; offset: 5));
    mask: %11111111001111111111110000000000; Value: %00001110001000010010100000000000),
    (mnemonic: 'XTN2'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1; offset: 5));
    mask: %11111111001111111111110000000000; Value: %01001110001000010010100000000000),

    (mnemonic: 'SQXTN'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1;
    offset: 5)); mask: %11111111001111111111110000000000;
    Value: %00001110001000010100100000000000),
    (mnemonic: 'SQXTN2'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1;
    offset: 5)); mask: %11111111001111111111110000000000;
    Value: %01001110001000010100100000000000),

    (mnemonic: 'FCVTN'; params: ((ptype: pt_vreg_T_sizenot3or0; offset: 0), (ptype: pt_vreg_4S;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %00001110001000010110100000000000),
    (mnemonic: 'FCVTN'; params: ((ptype: pt_vreg_T_sizenot3or0; offset: 0), (ptype: pt_vreg_2D;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %00001110011000010110100000000000),
    (mnemonic: 'FCVTN2'; params: ((ptype: pt_vreg_T_sizenot3or0; offset: 0), (ptype: pt_vreg_4S;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %01001110001000010110100000000000),
    (mnemonic: 'FCVTN2'; params: ((ptype: pt_vreg_T_sizenot3or0; offset: 0), (ptype: pt_vreg_2D;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %01001110011000010110100000000000),

    (mnemonic: 'FCVTL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %00001110001000010111100000000000),
    (mnemonic: 'FCVTL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %00001110011000010111100000000000),
    (mnemonic: 'FCVTL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %01001110001000010111100000000000),
    (mnemonic: 'FCVTL2'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5)); mask: %11111111111111111111110000000000; Value: %01001110011000010111100000000000),

    (mnemonic: 'FRINTN'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5)); mask: %10111111101111111111110000000000;
    Value: %00001110001000011000100000000000),
    (mnemonic: 'FRINTM'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5)); mask: %10111111101111111111110000000000;
    Value: %00001110001000011001100000000000),

    (mnemonic: 'FCVTNS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5)); mask: %10111111101111111111110000000000;
    Value: %00001110001000011010100000000000),
    (mnemonic: 'FCVTMS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5)); mask: %10111111101111111111110000000000;
    Value: %00001110001000011011100000000000),
    (mnemonic: 'FCVTAS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5)); mask: %10111111101111111111110000000000;
    Value: %00001110001000011100100000000000),

    (mnemonic: 'SCVTF'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5)); mask: %10111111101111111111110000000000;
    Value: %00001110001000011101100000000000),

    (mnemonic: 'FCMGT'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00001110101000001100100000000000),
    (mnemonic: 'FCMEQ'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00001110101000001101100000000000),
    (mnemonic: 'FCMLT'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00001110101000001110100000000000),

    (mnemonic: 'FABS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00001110101000001111100000000000),
    (mnemonic: 'FPRINTP'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00001110101000011000100000000000),
    (mnemonic: 'FCVTPS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00001110101000011010100000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00001110101000011011100000000000),

    (mnemonic: 'URECPE'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit; offset: 5));
    mask: %10111111111111111111110000000000; Value: %00001110101000011100100000000000),
    (mnemonic: 'FRECPE'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00001110101000011101100000000000),

    (mnemonic: 'REV32'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T_sizenot3; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00101110001000000000100000000000),
    (mnemonic: 'UADDLP'; params: ((ptype: pt_vreg_T2; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5)); mask: %10111111001111111111110000000000;
    Value: %00101110001000000010100000000000),
    (mnemonic: 'USQADD'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000;
    Value: %00101110001000000011100000000000),
    (mnemonic: 'CLZ'; params: ((ptype: pt_vreg_T_sizenot3; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5)); mask: %10111111001111111111110000000000; Value: %00101110001000000100100000000000),
    (mnemonic: 'UADALP'; params: ((ptype: pt_vreg_T2; offset: 0), (ptype: pt_vreg_T_sizenot3;
    offset: 5)); mask: %10111111001111111111110000000000;
    Value: %00101110001000000110100000000000),
    (mnemonic: 'SQNEG'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000;
    Value: %00101110001000000111100000000000),

    (mnemonic: 'CMGE'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111001111111111110000000000;
    Value: %00101110001000001000100000000000),
    (mnemonic: 'CMLE'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111001111111111110000000000;
    Value: %00101110001000001001100000000000),

    (mnemonic: 'NEG'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_T; offset: 5));
    mask: %10111111001111111111110000000000;
    Value: %00101110001000001011100000000000),

    (mnemonic: 'SQXTN'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1;
    offset: 5)); mask: %11111111001111111111110000000000;
    Value: %00101110001000010010100000000000),
    (mnemonic: 'SQXTN2'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1;
    offset: 5)); mask: %11111111001111111111110000000000;
    Value: %01101110001000010010100000000000),

    (mnemonic: 'SHLL'; params: ((ptype: pt_vreg_t2_assume_q1; offset: 0), (ptype: pt_vreg_T;
    offset: 5));
    mask: %11111111001111111111110000000000; Value: %00101110001000010011100000000000),
    (mnemonic: 'SHLL2'; params: ((ptype: pt_vreg_t2_assume_q1; offset: 0), (ptype: pt_vreg_T;
    offset: 5));
    mask: %11111111001111111111110000000000; Value: %01101110001000010011100000000000),

    (mnemonic: 'UQXTN'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1;
    offset: 5)); mask: %11111111001111111111110000000000;
    Value: %00101110001000010011100000000000),
    (mnemonic: 'UQXTN2'; params: ((ptype: pt_vreg_T; offset: 0), (ptype: pt_vreg_t2_assume_q1;
    offset: 5)); mask: %11111111001111111111110000000000;
    Value: %01101110001000010011100000000000),

    (mnemonic: 'FCVTN'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000;
    Value: %00101110011000010110100000000000),
    (mnemonic: 'FCVTN2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01101110011000010110100000000000),

    (mnemonic: 'FRINTA'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00101110011000011000100000000000),
    (mnemonic: 'FRINTX'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00101110001000011001100000000000),
    (mnemonic: 'FCVTNU'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00101110001000011010100000000000),
    (mnemonic: 'FCVTMU'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00101110001000011011100000000000),
    (mnemonic: 'FCVTAU'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %10111111101111111111110000000000; Value: %00101110001000011100100000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %10111111101111111111110000000000;
    Value: %00101110001000011101100000000000),

    (mnemonic: 'NOT'; params: ((ptype: pt_vreg_B_1bit; offset: 0), (ptype: pt_vreg_B_1bit; offset: 5));
    mask: %10111111111111111111110000000000; Value: %00101110001000000101100000000000),

    (mnemonic: 'FCMGE'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000001100100000000000),
    (mnemonic: 'FCMLE'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000001101100000000000),
    (mnemonic: 'FNEG'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000001111100000000000),
    (mnemonic: 'FRINTI'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000011001100000000000),
    (mnemonic: 'FCVTPU'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000011010100000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000011011100000000000),

    (mnemonic: 'URSQRTE'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %00101110101000011100100000000000),
    (mnemonic: 'URSQRTE'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01101110101000011100100000000000),

    (mnemonic: 'FRSQRTE'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000011101100000000000),
    (mnemonic: 'FSQRT'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_imm_val0)); mask: %10111111101111111111110000000000;
    Value: %00101110101000011111100000000000)
    );

  arm_instructions_adv_simd_across_lanes: array of TOpcode = (
    (mnemonic: 'SADDLV'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110001100000011100000000000),
    (mnemonic: 'SADDLV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110011100000011100000000000),
    (mnemonic: 'SADDLV'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110101100000011100000000000),

    (mnemonic: 'SMAXV'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110001100001010100000000000),
    (mnemonic: 'SMAXV'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110011100001010100000000000),
    (mnemonic: 'SMAXV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110101100001010100000000000),

    (mnemonic: 'SMINV'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110001100011010100000000000),
    (mnemonic: 'SMINV'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110011100011010100000000000),
    (mnemonic: 'SMINV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110101100011010100000000000),

    (mnemonic: 'ADDV'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110001100011011100000000000),
    (mnemonic: 'ADDV'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110011100011011100000000000),
    (mnemonic: 'ADDV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00001110101100011011100000000000),

    (mnemonic: 'UADDLV'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110001100000011100000000000),
    (mnemonic: 'UADDLV'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110011100000011100000000000),
    (mnemonic: 'UADDLV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110101100000011100000000000),

    (mnemonic: 'UMAXV'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110001100001010100000000000),
    (mnemonic: 'UMAXV'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110011100001010100000000000),
    (mnemonic: 'UMAXV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110101100001010100000000000),

    (mnemonic: 'UMINV'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110001100011010100000000000),
    (mnemonic: 'UMINV'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110011100011010100000000000),
    (mnemonic: 'UMINV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_T;
    offset: 5; maxval: $1f; extra: %01000000110000000000000000000000));
    mask: %10111111111111111111110000000000; Value: %00101110101100011010100000000000),

    (mnemonic: 'FMAXNVM'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_4S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01001110001100001100100000000000),
    (mnemonic: 'FMAXV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_4S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01101110001100001111100000000000),
    (mnemonic: 'FMINNVM'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_4S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01101110101100001100100000000000),
    (mnemonic: 'FMINV'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_4S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01101110101100001111100000000000));

  arm_instructions_adv_simd_copy: array of TOpcode = (
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_B_Index;
    offset: 5; maxval: $f; extra: 17)); mask: %11111111111000011111110000000000;
    Value: %00001110000000010000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_B_Index;
    offset: 5; maxval: $f; extra: 17)); mask: %11111111111000011111110000000000;
    Value: %01001110000000010000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_H_Index;
    offset: 5; maxval: $7; extra: 18)); mask: %11111111111000111111110000000000;
    Value: %00001110000000100000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_H_Index;
    offset: 5; maxval: $7; extra: 18)); mask: %11111111111000111111110000000000;
    Value: %01001110000000100000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_S_Index;
    offset: 5; maxval: $3; extra: 19)); mask: %11111111111001111111110000000000;
    Value: %00001110000001000000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_S_Index;
    offset: 5; maxval: $3; extra: 19)); mask: %11111111111001111111110000000000;
    Value: %01001110000001000000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_D_Index;
    offset: 5; maxval: $1; extra: 20)); mask: %11111111111011111111110000000000;
    Value: %01001110000010000000010000000000),

    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111000011111110000000000; Value: %00001110000000010000110000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111000011111110000000000; Value: %01001110000000010000110000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111000111111110000000000; Value: %00001110000000100000110000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111000111111110000000000; Value: %01001110000000100000110000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111001111111110000000000; Value: %00001110000001000000110000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_wreg; offset: 5));
    mask: %11111111111001111111110000000000; Value: %01001110000001000000110000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_xreg; offset: 5));
    mask: %11111111111011111111110000000000; Value: %01001110000010000000110000000000),

    (mnemonic: 'SMOV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_vreg_B_Index;
    offset: 5; maxval: $f; extra: 17)); mask: %11111111111000011111110000000000;
    Value: %00001110000000010010110000000000),
    (mnemonic: 'SMOV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_vreg_B_Index;
    offset: 5; maxval: $f; extra: 17)); mask: %11111111111000011111110000000000;
    Value: %01001110000000010010110000000000),
    (mnemonic: 'SMOV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_vreg_H_Index;
    offset: 5; maxval: $7; extra: 18)); mask: %11111111111000111111110000000000;
    Value: %00001110000000100010110000000000),
    (mnemonic: 'SMOV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_vreg_H_Index;
    offset: 5; maxval: $7; extra: 18)); mask: %11111111111000111111110000000000;
    Value: %01001110000000100010110000000000),
    (mnemonic: 'SMOV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_vreg_S_Index;
    offset: 5; maxval: $3; extra: 19)); mask: %11111111111001111111110000000000;
    Value: %01001110000001000010110000000000),

    (mnemonic: 'SMOV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_vreg_B_Index;
    offset: 5; maxval: $f; extra: 17)); mask: %11111111111000011111110000000000;
    Value: %00001110000000010011110000000000),
    (mnemonic: 'SMOV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_vreg_H_Index;
    offset: 5; maxval: $7; extra: 18)); mask: %11111111111000111111110000000000;
    Value: %00001110000000100011110000000000),
    (mnemonic: 'SMOV'; params: ((ptype: pt_wreg; offset: 0), (ptype: pt_vreg_S_Index;
    offset: 5; maxval: $3; extra: 19)); mask: %11111111111001111111110000000000;
    Value: %00001110000001000011110000000000),
    (mnemonic: 'SMOV'; params: ((ptype: pt_xreg; offset: 0), (ptype: pt_vreg_S_Index;
    offset: 5; maxval: $1; extra: 20)); mask: %11111111111011111111110000000000;
    Value: %00001110000010000011110000000000),

    (mnemonic: 'INS'; params: ((ptype: pt_vreg_B_Index; offset: 0; maxval: $f;
    extra: 17), (ptype: pt_wreg; offset: 5)); mask: %11111111111000011111110000000000;
    Value: %01001110000000010001110000000000),
    (mnemonic: 'INS'; params: ((ptype: pt_vreg_H_Index; offset: 0; maxval: $7;
    extra: 18), (ptype: pt_wreg; offset: 5)); mask: %11111111111000111111110000000000;
    Value: %01001110000000100001110000000000),
    (mnemonic: 'INS'; params: ((ptype: pt_vreg_S_Index; offset: 0; maxval: $3;
    extra: 19), (ptype: pt_wreg; offset: 5)); mask: %11111111111001111111110000000000;
    Value: %01001110000001000001110000000000),
    (mnemonic: 'INS'; params: ((ptype: pt_vreg_d_Index; offset: 0; maxval: $1;
    extra: 20), (ptype: pt_xreg; offset: 5)); mask: %11111111111011111111110000000000;
    Value: %01001110000010000001110000000000),

    (mnemonic: 'INS'; params: ((ptype: pt_vreg_B_Index; offset: 0; maxval: $f;
    extra: 17), (ptype: pt_vreg_B_Index; offset: 5; maxval: $f; extra: 11));
    mask: %11111111111000011000010000000000; Value: %01101110000000010000010000000000),
    (mnemonic: 'INS'; params: ((ptype: pt_vreg_H_Index; offset: 0; maxval: $7;
    extra: 18), (ptype: pt_vreg_H_Index; offset: 5; maxval: $7; extra: 12));
    mask: %11111111111000111000010000000000; Value: %01101110000000100000010000000000),
    (mnemonic: 'INS'; params: ((ptype: pt_vreg_S_Index; offset: 0; maxval: $3;
    extra: 19), (ptype: pt_vreg_S_Index; offset: 5; maxval: $3; extra: 13));
    mask: %11111111111001111000010000000000; Value: %01101110000001000000010000000000),
    (mnemonic: 'INS'; params: ((ptype: pt_vreg_D_Index; offset: 0; maxval: $1;
    extra: 20), (ptype: pt_vreg_S_Index; offset: 5; maxval: $1; extra: 14));
    mask: %11111111111011111000010000000000; Value: %01101110000010000000010000000000)
    );

  arm_instructions_adv_simd_vector_x_indexed_element: array of TOpcode = (
    (mnemonic: 'SMLAL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000000010000000000000),
    (mnemonic: 'SMLAL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %01001111000000000010000000000000),

    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000000011000000000000),
    (mnemonic: 'SQDMLAL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %01001111000000000011000000000000),

    (mnemonic: 'SMLSL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000000110000000000000),
    (mnemonic: 'SMLSL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000000110000000000000),

    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000000111000000000000),
    (mnemonic: 'SQDMLSL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %01001111000000000111000000000000),

    (mnemonic: 'MUL'; params: ((ptype: pt_vreg_T_sizenot3or0; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %10111111000000001111010000000000;
    Value: %00001111000000001000000000000000),

    (mnemonic: 'SMULL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000001010000000000000),
    (mnemonic: 'SMULL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %01001111000000001010000000000000),

    (mnemonic: 'SQDMULL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000001011000000000000),
    (mnemonic: 'SQDMULL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00001111000000001011000000000000),

    (mnemonic: 'SQDMULH'; params: ((ptype: pt_vreg_T_sizenot3or0;
    offset: 0), (ptype: pt_vreg_T_sizenot3or0; offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16));
    mask: %10111111000000001111010000000000; Value: %00001111000000001100000000000000),
    (mnemonic: 'SQRDMULH'; params: ((ptype: pt_vreg_T_sizenot3or0;
    offset: 0), (ptype: pt_vreg_T_sizenot3or0; offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16));
    mask: %10111111000000001111010000000000; Value: %00001111000000001101000000000000),

    (mnemonic: 'FMLA'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_sd_hl_index; offset: 16)); mask: %10111111100000001111010000000000;
    Value: %00001111100000000001000000000000),
    (mnemonic: 'FMLS'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_sd_hl_index; offset: 16)); mask: %10111111100000001111010000000000;
    Value: %00001111100000000101000000000000),
    (mnemonic: 'FMUL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_SD_2bit;
    offset: 5), (ptype: pt_vreg_sd_hl_index; offset: 16)); mask: %10111111100000001111010000000000;
    Value: %00001111100000001001000000000000),

    (mnemonic: 'MLA'; params: ((ptype: pt_vreg_T_sizenot3or0; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %10111111000000001111010000000000;
    Value: %00101111000000000000000000000000),

    (mnemonic: 'UMLAL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00101111000000000010000000000000),
    (mnemonic: 'UMLAL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %01101111000000000010000000000000),

    (mnemonic: 'MLS'; params: ((ptype: pt_vreg_T_sizenot3or0; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %10111111000000001111010000000000;
    Value: %00101111000000000100000000000000),

    (mnemonic: 'UMLSL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00101111000000000110000000000000),
    (mnemonic: 'UMLSL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %01101111000000000110000000000000),

    (mnemonic: 'UMULL'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %00101111000000001010000000000000),
    (mnemonic: 'UMULL2'; params: ((ptype: pt_vreg_SD_2bit; offset: 0), (ptype: pt_vreg_T_sizenot3or0;
    offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16)); mask: %11111111000000001111010000000000;
    Value: %01101111000000001010000000000000),

    (mnemonic: 'FMULX'; params: ((ptype: pt_vreg_T_sizenot3or0;
    offset: 0), (ptype: pt_vreg_T_sizenot3or0; offset: 5), (ptype: pt_vreg_hs_hlm_index; offset: 16));
    mask: %10111111000000001111010000000000; Value: %00101111100000001001000000000000));

  arm_instructions_adv_simd_modified_immediate: array of TOpcode = (
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %00001111000000001110010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %01001111000000001110010000000000),

    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %00001111000000001000010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %01001111000000001000010000000000),

    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00001111000000001010010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01001111000000001010010000000000),

    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %00001111000000000000010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %01001111000000000000010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00001111000000000010010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01001111000000000010010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000000000100010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000000000100010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %00001111000000000110010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %01001111000000000110010000000000),

    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00001111000000001100010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01001111000000001100010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000000001101010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000000001101010000000000),

    (mnemonic: 'MOVI'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_imm2_8;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000000001110010000000000),
    (mnemonic: 'MOVI'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_imm2_8;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000000001110010000000000),

    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %00001111000000001001010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %01001111000000001001010000000000),

    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00001111000000001011010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01001111000000001011010000000000),

    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %00001111000000000001010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %01001111000000000001010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00001111000000000011010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01001111000000000011010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000000000101010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000000000101010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %00001111000000000111010000000000),
    (mnemonic: 'ORR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %01001111000000000111010000000000),

    (mnemonic: 'FMOV'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2_8;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %00001111000000001111010000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2_8;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %01001111000000001111010000000000),
    (mnemonic: 'FMOV'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_imm2_8;
    offset: %00000000000001110000001111100000)); mask: %11111111111110001111110000000000;
    Value: %01101111000000001111010000000000),

    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %00101111000000001000010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %01101111000000001000010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000000001010010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000000001010010000000000),

    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %00101111000000000000010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %01101111000000000000010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000000000010010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000000000010010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000000000100010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000000000100010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %00101111000000000110010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %01101111000000000110010000000000),

    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000000001100010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000000001100010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000000001101010000000000),
    (mnemonic: 'MVNI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_msl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000000001101010000000000),

    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %00101111000000001001010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %01101111000000001001010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000000001011010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000000001011010000000000),

    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %00101111000000000001010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000));
    mask: %11111111111110001111110000000000;
    Value: %01101111000000000001010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000000000011010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000000000011010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000000000101010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000000000101010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %00101111000000000111010000000000),
    (mnemonic: 'BIC'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_imm2;
    offset: %00000000000001110000001111100000), (ptype: pt_lsl_specific; offset: 24));
    mask: %11111111111110001111110000000000; Value: %01101111000000000111010000000000)
    );

  arm_instructions_adv_simd_shift_by_immediate: array of TOpcode = (
    (mnemonic: 'SSHR'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010000000010000000000),
    (mnemonic: 'SSHR'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010000000010000000000),
    (mnemonic: 'SSHR'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100000000010000000000),
    (mnemonic: 'SSHR'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100000000010000000000),
    (mnemonic: 'SSHR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000000000010000000000),
    (mnemonic: 'SSHR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000000000010000000000),
    (mnemonic: 'SSHR'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01001111010000000000010000000000),

    (mnemonic: 'SSRA'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010000000010000000000),
    (mnemonic: 'SSRA'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010000000010000000000),
    (mnemonic: 'SSRA'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100000000010000000000),
    (mnemonic: 'SSRA'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100000000010000000000),
    (mnemonic: 'SSRA'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000000000010000000000),
    (mnemonic: 'SSRA'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000000000010000000000),
    (mnemonic: 'SSRA'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01001111010000000000010000000000),

    (mnemonic: 'SRSHR'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010000010010000000000),
    (mnemonic: 'SRSHR'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010000010010000000000),
    (mnemonic: 'SRSHR'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100000010010000000000),
    (mnemonic: 'SRSHR'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100000010010000000000),
    (mnemonic: 'SRSHR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000000010010000000000),
    (mnemonic: 'SRSHR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000000010010000000000),
    (mnemonic: 'SRSHR'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01001111010000000010010000000000),

    (mnemonic: 'SRSRA'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010000011010000000000),
    (mnemonic: 'SRSRA'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010000011010000000000),
    (mnemonic: 'SRSRA'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100000011010000000000),
    (mnemonic: 'SRSRA'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100000011010000000000),
    (mnemonic: 'SRSRA'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000000011010000000000),
    (mnemonic: 'SRSRA'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000000011010000000000),
    (mnemonic: 'SRSRA'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01001111010000000011010000000000),

    (mnemonic: 'SHL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %00001111000010000101010000000000),
    (mnemonic: 'SHL'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01001111000010000101010000000000),
    (mnemonic: 'SHL'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %00001111000100000101010000000000),
    (mnemonic: 'SHL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01001111000100000101010000000000),
    (mnemonic: 'SHL'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %00001111001000000101010000000000),
    (mnemonic: 'SHL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01001111001000000101010000000000),
    (mnemonic: 'SHL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01001111010000000101010000000000),

    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %00001111000010000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01001111000010000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %00001111000100000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01001111000100000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %00001111001000000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01001111001000000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01001111010000000111010000000000),

    (mnemonic: 'SHRN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010000101010000000000),
    (mnemonic: 'SHRN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010000101010000000000),
    (mnemonic: 'SHRN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100000101010000000000),
    (mnemonic: 'SHRN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100000101010000000000),
    (mnemonic: 'SHRN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000000101010000000000),
    (mnemonic: 'SHRN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000000101010000000000),

    (mnemonic: 'RSHRN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010001000110000000000),
    (mnemonic: 'RSHRN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010001000110000000000),
    (mnemonic: 'RSHRN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100001000110000000000),
    (mnemonic: 'RSHRN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100001000110000000000),
    (mnemonic: 'RSHRN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000001000110000000000),
    (mnemonic: 'RSHRN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000001000110000000000),

    (mnemonic: 'SQSHRN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010001001010000000000),
    (mnemonic: 'SQSHRN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010001001010000000000),
    (mnemonic: 'SQSHRN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100001001010000000000),
    (mnemonic: 'SQSHRN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100001001010000000000),
    (mnemonic: 'SQSHRN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000001001010000000000),
    (mnemonic: 'SQSHRN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000001001010000000000),

    (mnemonic: 'SQRSHRN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00001111000010001001110000000000),
    (mnemonic: 'SQRSHRN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010001001110000000000),
    (mnemonic: 'SQRSHRN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00001111000100001001110000000000),
    (mnemonic: 'SQRSHRN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01001111000100001001110000000000),
    (mnemonic: 'SQRSHRN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000001001110000000000),
    (mnemonic: 'SQRSHRN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000001001110000000000),

    (mnemonic: 'SCVTF'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000001110010000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000001110010000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01001111010000001110010000000000),

    (mnemonic: 'FCVTZS'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00001111001000001111110000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01001111001000001111110000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01001111010000001111110000000000),

    (mnemonic: 'USHR'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010000000010000000000),
    (mnemonic: 'USHR'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010000000010000000000),
    (mnemonic: 'USHR'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100000000010000000000),
    (mnemonic: 'USHR'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100000000010000000000),
    (mnemonic: 'USHR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000000000010000000000),
    (mnemonic: 'USHR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000000000010000000000),
    (mnemonic: 'USHR'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01101111010000000000010000000000),

    (mnemonic: 'USRA'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010000000010000000000),
    (mnemonic: 'USRA'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010000000010000000000),
    (mnemonic: 'USRA'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100000000010000000000),
    (mnemonic: 'USRA'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100000000010000000000),
    (mnemonic: 'USRA'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000000000010000000000),
    (mnemonic: 'USRA'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000000000010000000000),
    (mnemonic: 'USRA'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01101111010000000000010000000000),

    (mnemonic: 'URSHR'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010000010010000000000),
    (mnemonic: 'URSHR'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010000010010000000000),
    (mnemonic: 'URSHR'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100000010010000000000),
    (mnemonic: 'URSHR'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100000010010000000000),
    (mnemonic: 'URSHR'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000000010010000000000),
    (mnemonic: 'URSHR'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000000010010000000000),
    (mnemonic: 'URSHR'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01101111010000000010010000000000),

    (mnemonic: 'URSRA'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010000011010000000000),
    (mnemonic: 'URSRA'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010000011010000000000),
    (mnemonic: 'URSRA'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100000011010000000000),
    (mnemonic: 'URSRA'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100000011010000000000),
    (mnemonic: 'URSRA'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000000011010000000000),
    (mnemonic: 'URSRA'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000000011010000000000),
    (mnemonic: 'URSRA'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01101111010000000011010000000000),

    (mnemonic: 'SRI'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010000100010000000000),
    (mnemonic: 'SRI'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010000100010000000000),
    (mnemonic: 'SRI'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100000100010000000000),
    (mnemonic: 'SRI'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100000100010000000000),
    (mnemonic: 'SRI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000000100010000000000),
    (mnemonic: 'SRI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000000100010000000000),
    (mnemonic: 'SRI'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01101111010000000100010000000000),

    (mnemonic: 'SLI'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000010000101010000000000),
    (mnemonic: 'SLI'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000010000101010000000000),
    (mnemonic: 'SLI'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %00101111000100000101010000000000),
    (mnemonic: 'SLI'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01101111000100000101010000000000),
    (mnemonic: 'SLI'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %00101111001000000101010000000000),
    (mnemonic: 'SLI'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01101111001000000101010000000000),
    (mnemonic: 'SLI'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01101111010000000101010000000000),

    (mnemonic: 'SQSHLU'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000010000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000010000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %00101111000100000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01101111000100000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %00101111001000000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01101111001000000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01101111010000000110010000000000),

    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %00101111000010000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01101111000010000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %00101111000100000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01101111000100000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %00101111001000000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01101111001000000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01101111010000000111010000000000),

    (mnemonic: 'SQSHRUN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010001000010000000000),
    (mnemonic: 'SQSHRUN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010001000010000000000),
    (mnemonic: 'SQSHRUN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100001000010000000000),
    (mnemonic: 'SQSHRUN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100001000010000000000),
    (mnemonic: 'SQSHRUN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000001000010000000000),
    (mnemonic: 'SQSHRUN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000001000010000000000),

    (mnemonic: 'SQRSHRUN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010001000110000000000),
    (mnemonic: 'SQRSHRUN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010001000110000000000),
    (mnemonic: 'SQRSHRUN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100001000110000000000),
    (mnemonic: 'SQRSHRUN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100001000110000000000),
    (mnemonic: 'SQRSHRUN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000001000110000000000),
    (mnemonic: 'SQRSHRUN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000001000110000000000),

    (mnemonic: 'UQSHRN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010001001010000000000),
    (mnemonic: 'UQSHRN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010001001010000000000),
    (mnemonic: 'UQSHRN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100001001010000000000),
    (mnemonic: 'UQSHRN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100001001010000000000),
    (mnemonic: 'UQSHRN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000001001010000000000),
    (mnemonic: 'UQSHRN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000001001010000000000),

    (mnemonic: 'UQRSHRN'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010001001110000000000),
    (mnemonic: 'UQRSHRN2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010001001110000000000),
    (mnemonic: 'UQRSHRN'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100001001110000000000),
    (mnemonic: 'UQRSHRN2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100001001110000000000),
    (mnemonic: 'UQRSHRN'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000001001110000000000),
    (mnemonic: 'UQRSHRN2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000001001110000000000),

    (mnemonic: 'USHLL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %00101111000010001010010000000000),
    (mnemonic: 'USHLL2'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8H;
    offset: 5; maxval: $f; extra: 17), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01101111000010001010010000000000),
    (mnemonic: 'USHLL'; params: ((ptype: pt_vreg_4H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %00101111000100001010010000000000),
    (mnemonic: 'USHLL2'; params: ((ptype: pt_vreg_8H; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $7; extra: 18), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01101111000100001010010000000000),
    (mnemonic: 'USHLL'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000001010010000000000),
    (mnemonic: 'USHLL2'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000001010010000000000),

    (mnemonic: 'UCVTF'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000001110010000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000001110010000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01101111010000001110010000000000),

    (mnemonic: 'FCVTZU'; params: ((ptype: pt_vreg_2S; offset: 0), (ptype: pt_vreg_2S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %00101111001000001111110000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_vreg_4S; offset: 0), (ptype: pt_vreg_4S;
    offset: 5; maxval: $3; extra: 19), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01101111001000001111110000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_vreg_2D; offset: 0), (ptype: pt_vreg_2D;
    offset: 5; maxval: $1; extra: 20), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01101111010000001111110000000000)
    );

  arm_instructions_adv_simdtbltbx: array of TOpcode = (
    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 1; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000000000000000000),
    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 1; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000000000000000000),

    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 2; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000010000000000000),
    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 2; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000010000000000000),

    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 3; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000100000000000000),
    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 3; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000100000000000000),

    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 4; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000110000000000000),
    (mnemonic: 'TBL'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 4; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000110000000000000),

    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 1; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000001000000000000),
    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 1; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000001000000000000),

    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 2; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000011000000000000),
    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 2; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000011000000000000),

    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 3; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000101000000000000),
    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 3; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000101000000000000),

    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 4; extra: %100), (ptype: pt_vreg_8B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %00001110000000000111000000000000),
    (mnemonic: 'TBX'; params: ((ptype: pt_vreg_16b; offset: 0), (ptype: pt_reglist_vector_specificsize;
    offset: 5; maxval: 4; extra: %100), (ptype: pt_vreg_16B; offset: 16));
    mask: %11111111111000001111110000000000; Value: %01001110000000000111000000000000)
    );
  arm_instructions_adv_simdzipunztrn: array of TOpcode = (
    (mnemonic: 'UZP1'; params: ((ptype: pt_vreg_T; offset: 0; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 5; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 16; maxval: $1f;
    extra: %01000000110000000000000000000000)); mask: %10111111001000001111110000000000;
    Value: %00001110000000000001100000000000),
    (mnemonic: 'TRN1'; params: ((ptype: pt_vreg_T; offset: 0; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 5; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 16; maxval: $1f;
    extra: %01000000110000000000000000000000)); mask: %10111111001000001111110000000000;
    Value: %00001110000000000010100000000000),
    (mnemonic: 'ZIP1'; params: ((ptype: pt_vreg_T; offset: 0; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 5; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 16; maxval: $1f;
    extra: %01000000110000000000000000000000)); mask: %10111111001000001111110000000000;
    Value: %00001110000000000011100000000000),

    (mnemonic: 'UZP2'; params: ((ptype: pt_vreg_T; offset: 0; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 5; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 16; maxval: $1f;
    extra: %01000000110000000000000000000000)); mask: %10111111001000001111110000000000;
    Value: %00001110000000000101100000000000),
    (mnemonic: 'TRN2'; params: ((ptype: pt_vreg_T; offset: 0; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 5; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 16; maxval: $1f;
    extra: %01000000110000000000000000000000)); mask: %10111111001000001111110000000000;
    Value: %00001110000000000110100000000000),
    (mnemonic: 'ZIP2'; params: ((ptype: pt_vreg_T; offset: 0; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 5; maxval: $1f;
    extra: %01000000110000000000000000000000), (ptype: pt_vreg_T; offset: 16; maxval: $1f;
    extra: %01000000110000000000000000000000)); mask: %10111111001000001111110000000000;
    Value: %00001110000000000111100000000000)
    );

  arm_instructions_adv_simdext: array of TOpcode = (
    (mnemonic: 'EXT'; params: ((ptype: pt_vreg_8B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16), (ptype: pt_imm; offset: 11; maxval: $f));
    mask: %11111111111000001000010000000000; Value: %00101110000000000000000000000000),
    (mnemonic: 'EXT'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_8B;
    offset: 5), (ptype: pt_vreg_8B; offset: 16), (ptype: pt_imm; offset: 11; maxval: $f));
    mask: %11111111111000001000010000000000; Value: %01101110000000000000000000000000));

  arm_instructions_adv_simd_scalar_three_same: array of TOpcode = (
    (mnemonic: 'SQADD'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110001000000000110000000000),
    (mnemonic: 'SQADD'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000000000110000000000),
    (mnemonic: 'SQADD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000000000110000000000),
    (mnemonic: 'SQADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000000110000000000),

    (mnemonic: 'SQSUB'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110001000000010110000000000),
    (mnemonic: 'SQSUB'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000000010110000000000),
    (mnemonic: 'SQSUB'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000000010110000000000),
    (mnemonic: 'SQSUB'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000010110000000000),

    (mnemonic: 'CMGT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000011010000000000),
    (mnemonic: 'CMGE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000011110000000000),

    (mnemonic: 'SSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000100010000000000),

    (mnemonic: 'SQSHL'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110001000000100110000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000000100110000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000000100110000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000100110000000000),

    (mnemonic: 'SRSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000101010000000000),

    (mnemonic: 'SQRSHL'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110001000000101110000000000),
    (mnemonic: 'SQRSHL'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000000101110000000000),
    (mnemonic: 'SQRSHL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000000101110000000000),
    (mnemonic: 'SQRSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000000101110000000000),

    (mnemonic: 'ADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000001000010000000000),
    (mnemonic: 'CMTST'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000001000110000000000),

    (mnemonic: 'SQDMULH'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000001011010000000000),
    (mnemonic: 'SQDMULH'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000001011010000000000),

    (mnemonic: 'FMULX'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110001000001101110000000000),
    (mnemonic: 'FMULX'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000001101110000000000),

    (mnemonic: 'FCMEQ'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110001000001110010000000000),
    (mnemonic: 'FCMEQ'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000001110010000000000),

    (mnemonic: 'FRECPS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110001000001111110000000000),
    (mnemonic: 'FRECPS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000001111110000000000),

    (mnemonic: 'FRSQRTS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000001111110000000000),
    (mnemonic: 'FRSQRTS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110111000001111110000000000),

    (mnemonic: 'UQADD'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110001000000000110000000000),
    (mnemonic: 'UQADD'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110011000000000110000000000),
    (mnemonic: 'UQADD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000000000110000000000),
    (mnemonic: 'UQADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000000110000000000),

    (mnemonic: 'UQSUB'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110001000000010110000000000),
    (mnemonic: 'UQSUB'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110011000000010110000000000),
    (mnemonic: 'UQSUB'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000000010110000000000),
    (mnemonic: 'UQSUB'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000010110000000000),

    (mnemonic: 'CMHI'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000011010000000000),
    (mnemonic: 'CMHS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000011110000000000),
    (mnemonic: 'USHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000100010000000000),

    (mnemonic: 'UQSHL'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110001000000100110000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110011000000100110000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000000100110000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000100110000000000),

    (mnemonic: 'URSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000101010000000000),

    (mnemonic: 'UQRSHL'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_breg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110001000000101110000000000),
    (mnemonic: 'UQRSHL'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110011000000101110000000000),
    (mnemonic: 'UQRSHL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000000101110000000000),
    (mnemonic: 'UQRSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000000101110000000000),

    (mnemonic: 'SUB'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000001000010000000000),

    (mnemonic: 'CMEQ'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000001000110000000000),

    (mnemonic: 'SQRDMULH'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110011000001011010000000000),
    (mnemonic: 'SQRDMULH'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000001011010000000000),

    (mnemonic: 'FCMGE'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110001000001110010000000000),
    (mnemonic: 'FCMGE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110011000001110010000000000),

    (mnemonic: 'FACGE'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110001000001110110000000000),
    (mnemonic: 'FACGE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110011000001110110000000000),

    (mnemonic: 'FABD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000001101010000000000),
    (mnemonic: 'FABD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000001101010000000000),

    (mnemonic: 'FCMGT'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000001110010000000000),
    (mnemonic: 'FCMGT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000001110010000000000),

    (mnemonic: 'FACGT'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110101000001110110000000000),
    (mnemonic: 'FACGT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_dreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01111110111000001110110000000000)
    );

  arm_instructions_adv_simd_scalar_three_different: array of TOpcode = (
    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000001001000000000000),
    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000001001000000000000),

    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000001011000000000000),
    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000001011000000000000),

    (mnemonic: 'SQDMULL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_hreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110011000001101000000000000),
    (mnemonic: 'SQDMULL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_sreg; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110101000001101000000000000)
    );

  arm_instructions_adv_simd_scalar_two_reg_misc: array of TOpcode = (
    (mnemonic: 'SUQADD'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001000000011100000000000),
    (mnemonic: 'SUQADD'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110011000000011100000000000),
    (mnemonic: 'SUQADD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000000011100000000000),
    (mnemonic: 'SUQADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111000000011100000000000),

    (mnemonic: 'SQABS'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001000000111100000000000),
    (mnemonic: 'SQABS'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110011000000111100000000000),
    (mnemonic: 'SQABS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000000111100000000000),
    (mnemonic: 'SQABS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111000000111100000000000),

    (mnemonic: 'CMGT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110111000001000100000000000),
    (mnemonic: 'CMEQ'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110111000001001100000000000),
    (mnemonic: 'CMLT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110111000001010100000000000),
    (mnemonic: 'ABS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111011111111110000000000;
    Value: %01011110111000001011100000000000),

    (mnemonic: 'SQXTN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001000010100100000000000),
    (mnemonic: 'SQXTN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110011000010100100000000000),
    (mnemonic: 'SQXTN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000010100100000000000),

    (mnemonic: 'FCVTNS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001000011010100000000000),
    (mnemonic: 'FCVTNS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110011000011010100000000000),

    (mnemonic: 'FCVTMS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001000011011100000000000),
    (mnemonic: 'FCVTMS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110011000011011100000000000),

    (mnemonic: 'FCVTAS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001000011100100000000000),
    (mnemonic: 'FCVTAS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110011000011100100000000000),

    (mnemonic: 'SCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001000011101100000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110011000011101100000000000),

    (mnemonic: 'FCMGT'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110101000001100100000000000),
    (mnemonic: 'FCMGT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110111000001100100000000000),

    (mnemonic: 'FCMEQ'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110101000001101100000000000),
    (mnemonic: 'FCMEQ'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110111000001101100000000000),

    (mnemonic: 'FCMLT'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110101000001110100000000000),
    (mnemonic: 'FCMLT'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01011110111000001110100000000000),

    (mnemonic: 'FCVTPS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000011010100000000000),
    (mnemonic: 'FCVTPS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111000011010100000000000),

    (mnemonic: 'FCVTZS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000011011100000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111000011011100000000000),

    (mnemonic: 'FRECPE'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000011101100000000000),
    (mnemonic: 'FRECPE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111000011101100000000000),

    (mnemonic: 'FRECPX'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000011111100000000000),
    (mnemonic: 'FRECPX'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111000011111100000000000),

    (mnemonic: 'USQADD'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001000000011100000000000),
    (mnemonic: 'USQADD'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000000011100000000000),
    (mnemonic: 'USQADD'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101000000011100000000000),
    (mnemonic: 'USQADD'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111000000011100000000000),

    (mnemonic: 'SQNEG'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001000000111100000000000),
    (mnemonic: 'SQNEG'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000000111100000000000),
    (mnemonic: 'SQNEG'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101000000111100000000000),
    (mnemonic: 'SQNEG'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111000000111100000000000),

    (mnemonic: 'CMGE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01111110111000001000100000000000),
    (mnemonic: 'CMLE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01111110111000001001100000000000),
    (mnemonic: 'NEG'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111000001011100000000000),

    (mnemonic: 'SQXTUN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001000010010100000000000),
    (mnemonic: 'SQXTUN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000010010100000000000),
    (mnemonic: 'SQXTUN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101000010010100000000000),

    (mnemonic: 'UQXTN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001000010100100000000000),
    (mnemonic: 'UQXTN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000010100100000000000),
    (mnemonic: 'UQXTN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101000010100100000000000),

    (mnemonic: 'FCVTXN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000010110100000000000),
    (mnemonic: 'FCVTNU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110101000011010100000000000),
    (mnemonic: 'FCVTNU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111000011010100000000000),
    (mnemonic: 'FCVTMU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001000011011100000000000),
    (mnemonic: 'FCVTMU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000011011100000000000),
    (mnemonic: 'FCVTAU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001000011100100000000000),
    (mnemonic: 'FCVTAU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000011100100000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001000011101100000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011000011101100000000000),
    (mnemonic: 'FCMGE'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01111110101000001100100000000000),
    (mnemonic: 'FCMGE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01111110111000001100100000000000),
    (mnemonic: 'FCMLE'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01111110101000001101100000000000),
    (mnemonic: 'FCMLE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_imm_val0)); mask: %11111111111111111111110000000000;
    Value: %01111110111000001101100000000000),
    (mnemonic: 'FCVTPU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101000011010100000000000),
    (mnemonic: 'FCVTPU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111000011010100000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101000011011100000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111000011011100000000000),
    (mnemonic: 'FRSQRTE'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101000011101100000000000),
    (mnemonic: 'FRSQRTE'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111000011101100000000000));

  arm_instructions_adv_simd_scalar_pairwise: array of TOpcode = (
    (mnemonic: 'ADDP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110111100011011100000000000),
    (mnemonic: 'FMAXNMP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_2S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001100011001000000000000),
    (mnemonic: 'FMAXNMP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011100011001000000000000),

    (mnemonic: 'FADDP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_2S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001100001101100000000000),
    (mnemonic: 'FADDP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011100001101100000000000),

    (mnemonic: 'FMAXP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_2S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110001100001111100000000000),
    (mnemonic: 'FMAXP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110011100001111100000000000),

    (mnemonic: 'FMINNMP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_2S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101100001100100000000000),
    (mnemonic: 'FMINNMP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111100001100100000000000),

    (mnemonic: 'FMINP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_2S; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110101100001111100000000000),
    (mnemonic: 'FMINP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_2D; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01111110111100001111100000000000)
    );

  arm_instructions_adv_simd_scalar_copy: array of TOpcode = (
    (mnemonic: 'DUP'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_vreg_B_Index;
    offset: 5; maxval: $f; extra: 17)); mask: %11111111111000011111110000000000;
    Value: %01011110000000010000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_vreg_H_Index;
    offset: 5; maxval: $7; extra: 18)); mask: %11111111111000111111110000000000;
    Value: %01011110000000100000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_vreg_S_Index;
    offset: 5; maxval: $3; extra: 19)); mask: %11111111111001111111110000000000;
    Value: %01011110000001000000010000000000),
    (mnemonic: 'DUP'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_vreg_D_Index;
    offset: 5; maxval: $1; extra: 20)); mask: %11111111111011111111110000000000;
    Value: %01011110000010000000010000000000)
    );

  arm_instructions_adv_simd_scalar_x_indexed_element: array of TOpcode = (
    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_vreg_h_hlm_index; offset: 16; maxval: $f));
    mask: %11111111110000001111010000000000; Value: %01011111010000000011000000000000),
    (mnemonic: 'SQDMLAL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000000011000000000000),

    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_vreg_h_hlm_index; offset: 16; maxval: $f));
    mask: %11111111110000001111010000000000; Value: %01011111010000000111000000000000),
    (mnemonic: 'SQDMLSL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000000111000000000000),

    (mnemonic: 'SQDMULL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_vreg_h_hlm_index; offset: 16; maxval: $f));
    mask: %11111111110000001111010000000000; Value: %01011111010000001011000000000000),
    (mnemonic: 'SQDMULL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000001011000000000000),

    (mnemonic: 'SQDMULH'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_vreg_h_hlm_index; offset: 16; maxval: $f));
    mask: %11111111110000001111010000000000; Value: %01011111010000001100000000000000),
    (mnemonic: 'SQDMULH'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000001100000000000000),

    (mnemonic: 'SQRDMULH'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_vreg_h_hlm_index; offset: 16; maxval: $f));
    mask: %11111111110000001111010000000000; Value: %01011111010000001101000000000000),
    (mnemonic: 'SQRDMULH'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000001101000000000000),

    (mnemonic: 'FMLA'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000000001000000000000),
    (mnemonic: 'FMLA'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_vreg_d_h_index; offset: 16; maxval: $1f));
    mask: %11111111111000001111010000000000; Value: %01011111110000000001000000000000),

    (mnemonic: 'FMLS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000000101000000000000),
    (mnemonic: 'FMLS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_vreg_d_h_index; offset: 16; maxval: $1f));
    mask: %11111111111000001111010000000000; Value: %01011111110000000101000000000000),

    (mnemonic: 'FMUL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01011111100000001001000000000000),
    (mnemonic: 'FMUL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_vreg_d_h_index; offset: 16; maxval: $1f));
    mask: %11111111111000001111010000000000; Value: %01011111110000001001000000000000),

    (mnemonic: 'FMULX'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_s_hl_index; offset: 16; maxval: $1f));
    mask: %11111111110000001111010000000000; Value: %01111111100000001001000000000000),
    (mnemonic: 'FMULX'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_vreg_d_h_index; offset: 16; maxval: $1f));
    mask: %11111111111000001111010000000000; Value: %01111111110000001001000000000000)
    );

  arm_instructions_adv_simd_scalar_shift_by_immediate: array of TOpcode = (
    (mnemonic: 'SSHR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01011111010000000000010000000000),
    (mnemonic: 'SSRA'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01011111010000000001010000000000),
    (mnemonic: 'SRSHR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01011111010000000010010000000000),
    (mnemonic: 'SRSRA'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01011111010000000011010000000000),
    (mnemonic: 'SHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01011111010000000101010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01011111000010000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01011111000100000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01011111001000000111010000000000),
    (mnemonic: 'SQSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01011111010000000111010000000000),

    (mnemonic: 'SQSHRN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01011111000010001001010000000000),
    (mnemonic: 'SQSHRN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01011111000100001001010000000000),
    (mnemonic: 'SQSHRN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01011111001000001001010000000000),

    (mnemonic: 'SQRSHRN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01001111000010001001110000000000),
    (mnemonic: 'SQRSHRN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01011111000100001001110000000000),
    (mnemonic: 'SQRSHRN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01011111001000001001110000000000),

    (mnemonic: 'SCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01011111001000001110010000000000),
    (mnemonic: 'SCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01011111010000001110010000000000),

    (mnemonic: 'FCVTZS'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01011111001000001111110000000000),
    (mnemonic: 'FCVTZS'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01011111010000001111110000000000),

    (mnemonic: 'USHR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000000000010000000000),
    (mnemonic: 'USRA'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000000001010000000000),
    (mnemonic: 'URSHR'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000000010010000000000),
    (mnemonic: 'URSRA'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000000011010000000000),
    (mnemonic: 'SRI'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000000100010000000000),
    (mnemonic: 'SLI'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000000101010000000000),

    (mnemonic: 'SQSHLU'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01111111000010000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01111111000100000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01111111001000000110010000000000),
    (mnemonic: 'SQSHLU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01111111010000000110010000000000),

    (mnemonic: 'UQSHL'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_breg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 8));
    mask: %11111111111110001111110000000000; Value: %01111111000010000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111100001111110000000000; Value: %01111111000100000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111000001111110000000000; Value: %01111111001000000111010000000000),
    (mnemonic: 'UQSHL'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_immminx; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111110000001111110000000000; Value: %01111111010000000111010000000000),

    (mnemonic: 'SQSHRUN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01111111000010001000010000000000),
    (mnemonic: 'SQSHRUN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01111111000100001000010000000000),
    (mnemonic: 'SQSHRUN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01111111001000001000010000000000),

    (mnemonic: 'SQRSHRUN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01111111000010001000110000000000),
    (mnemonic: 'SQRSHRUN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01111111000100001000110000000000),
    (mnemonic: 'SQRSHRUN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01111111001000001000110000000000),

    (mnemonic: 'UQSHRN'; params: ((ptype: pt_breg; offset: 0), (ptype: pt_hreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 16));
    mask: %11111111111110001111110000000000; Value: %01111111000010001001010000000000),
    (mnemonic: 'UQSHRN'; params: ((ptype: pt_hreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 32));
    mask: %11111111111100001111110000000000; Value: %01111111000100001001010000000000),
    (mnemonic: 'UQSHRN'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01111111001000001001010000000000),

    (mnemonic: 'UCVTF'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01111111001000001110010000000000),
    (mnemonic: 'UCVTF'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000001110010000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 64));
    mask: %11111111111000001111110000000000; Value: %01111111001000001111110000000000),
    (mnemonic: 'FCVTZU'; params: ((ptype: pt_dreg; offset: 0), (ptype: pt_dreg;
    offset: 5), (ptype: pt_xminimm; offset: 16; maxval: $7f; extra: 128));
    mask: %11111111110000001111110000000000; Value: %01111111010000001111110000000000)
    );

  arm_instructions_crypto_aes: array of TOpcode = (
    (mnemonic: 'AESE'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01001110001010000100100000000000),
    (mnemonic: 'AESD'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01001110001010000101100000000000),
    (mnemonic: 'AESMC'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01001110001010000110100000000000),
    (mnemonic: 'AESIMC'; params: ((ptype: pt_vreg_16B; offset: 0), (ptype: pt_vreg_16B; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01001110001010000111100000000000));

  arm_instructions_crypto_three_reg_sha: array of TOpcode = (
    (mnemonic: 'SHA1C'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_4S; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110000000000000000000000000),
    (mnemonic: 'SHA1P'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_4S; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110000000000001000000000000),
    (mnemonic: 'SHA1M'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_4S; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110000000000010000000000000),
    (mnemonic: 'SHA1SU0'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_4S; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110000000000011000000000000),
    (mnemonic: 'SHA256H'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_4S; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110000000000100000000000000),
    (mnemonic: 'SHA256H2'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_4S; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110000000000101000000000000),
    (mnemonic: 'SHA256SU1'; params: ((ptype: pt_qreg; offset: 0), (ptype: pt_sreg;
    offset: 5), (ptype: pt_vreg_4S; offset: 16)); mask: %11111111111000001111110000000000;
    Value: %01011110000000000110000000000000));

  arm_instructions_crypto_two_reg_sha: array of TOpcode = (
    (mnemonic: 'SHA1H'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001010000000100000000000),
    (mnemonic: 'SHA1SU1'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001010000001100000000000),
    (mnemonic: 'SHA256SU0'; params: ((ptype: pt_sreg; offset: 0), (ptype: pt_sreg; offset: 5));
    mask: %11111111111111111111110000000000; Value: %01011110001010000010100000000000));

  arm_group_data_processing: array of t_instruction_group = (
    (mask: %00011111000000000000000000000000; Value: %00010000000000000000000000000000;
    list: @arm_instructions_pc_rel_addressing; listType: igp_instructions),
    (mask: %00011111000000000000000000000000; Value: %00010001000000000000000000000000;
    list: @arm_instructions_add_subtract_imm; listType: igp_instructions),
    (mask: %00011111100000000000000000000000; Value: %00010010000000000000000000000000;
    list: @arm_instructions_logical_imm; listType: igp_instructions),
    (mask: %00011111100000000000000000000000; Value: %00010010100000000000000000000000;
    list: @arm_instructions_move_wide_imm; listType: igp_instructions),
    (mask: %00011111100000000000000000000000; Value: %00010011000000000000000000000000;
    list: @arm_instructions_bit_field; listType: igp_instructions),
    (mask: %00011111100000000000000000000000; Value: %00010011100000000000000000000000;
    list: @arm_instructions_extract; listType: igp_instructions));

  arm_group_branch_exception_generation_and_system_instructions: array of t_instruction_group = (
    (mask: %01111100000000000000000000000000; Value: %00010100000000000000000000000000;
    list: @arm_instructions_unconditional_branch_imm; listType: igp_instructions),
    (mask: %01111110000000000000000000000000; Value: %00110100000000000000000000000000;
    list: @arm_instructions_compare_and_branch; listType: igp_instructions),
    (mask: %01111110000000000000000000000000; Value: %00110110000000000000000000000000;
    list: @arm_instructions_test_and_branch_imm; listType: igp_instructions),
    (mask: %11111110000000000000000000000000; Value: %01010100000000000000000000000000;
    list: @arm_instructions_conditional_branch_imm; listType: igp_instructions),
    (mask: %11111111000000000000000000000000; Value: %11010100000000000000000000000000;
    list: @arm_instructions_exception_gen; listType: igp_instructions),
    (mask: %11111111110000000000000000000000; Value: %11010101000000000000000000000000;
    list: @arm_instructions_system; listType: igp_instructions),
    (mask: %11111110000000000000000000000000; Value: %11010110000000000000000000000000;
    list: @arm_instructions_unconditional_branch_reg; listType: igp_instructions));

  arm_group_loads_and_stores: array of t_instruction_group = (
    (mask: %00111111000000000000000000000000; Value: %00001000000000000000000000000000;
    list: @arm_instructions_load_store_exlusive; listType: igp_instructions),
    (mask: %00111011000000000000000000000000; Value: %00011000000000000000000000000000;
    list: @arm_instructions_load_register_literal; listType: igp_instructions),
    (mask: %00111011100000000000000000000000; Value: %00101000000000000000000000000000;
    list: @arm_instructions_load_store_no_allocate_pair_offset; listType: igp_instructions),
    (mask: %00111011100000000000000000000000; Value: %00101000100000000000000000000000;
    list: @arm_instructions_load_store_register_pair_post_indexed; listType: igp_instructions),
    (mask: %00111011100000000000000000000000; Value: %00101001000000000000000000000000;
    list: @arm_instructions_load_store_register_pair_offset; listType: igp_instructions),
    (mask: %00111011100000000000000000000000; Value: %00101001100000000000000000000000;
    list: @arm_instructions_load_store_register_pair_pre_indexed; listType: igp_instructions),
    (mask: %00111011001000000000110000000000; Value: %00111000000000000000000000000000;
    list: @arm_instructions_load_store_register_unscaled_immediate; listType: igp_instructions),
    (mask: %00111011001000000000110000000000; Value: %00111000000000000000010000000000;
    list: @arm_instructions_load_store_register_immediate_post_indexed; listType: igp_instructions),
    (mask: %00111011001000000000110000000000; Value: %00111000000000000000100000000000;
    list: @arm_instructions_load_store_register_unprivileged; listType: igp_instructions),
    (mask: %00111011001000000000110000000000; Value: %00111000000000000000110000000000;
    list: @arm_instructions_load_store_register_immediate_pre_indexed; listType: igp_instructions),
    (mask: %00111011001000000000110000000000; Value: %00111000001000000000100000000000;
    list: @arm_instructions_load_store_register_register_offset; listType: igp_instructions),
    (mask: %00111011000000000000000000000000; Value: %00111001000000000000000000000000;
    list: @arm_instructions_load_store_register_unsigned_immediate; listType: igp_instructions),
    (mask: %10111111101111110000000000000000; Value: %00001100000000000000000000000000;
    list: @arm_instructions_adv_simd_load_store_multiple_structures; listType: igp_instructions),
    (mask: %10111111101000000000000000000000; Value: %00001100100000000000000000000000;
    list: @arm_instructions_adv_simd_load_store_multiple_structures_post_indexed;
    listType: igp_instructions),
    (mask: %10111111100111110000000000000000; Value: %00001101000000000000000000000000;
    list: @arm_instructions_adv_simd_load_store_single_structure; listType: igp_instructions),
    (mask: %10111111100000000000000000000000; Value: %00001101100000000000000000000000;
    list: @arm_instructions_adv_simd_load_store_single_structure_post_indexed;
    listType: igp_instructions)
    );

  arm_group_data_processing_register: array of t_instruction_group = (
    (mask: %00011111000000000000000000000000; Value: %00001010000000000000000000000000;
    list: @arm_instructions_logical_shifted_register; listType: igp_instructions),
    (mask: %00011111001000000000000000000000; Value: %00001011000000000000000000000000;
    list: @arm_instructions_add_subtract_shifted_register; listType: igp_instructions),
    (mask: %00011111001000000000000000000000; Value: %00001011001000000000000000000000;
    list: @arm_instructions_add_subtract_extended_register; listType: igp_instructions),
    (mask: %00011111111000000000000000000000; Value: %00011010000000000000000000000000;
    list: @arm_instructions_add_subtract_with_carry; listType: igp_instructions),
    (mask: %00011111111000000000000000000010; Value: %00011010010000000000000000000000;
    list: @arm_instructions_conditional_compare_register; listType: igp_instructions),
    (mask: %00011111111000000000000000000010; Value: %00011010010000000000000000000010;
    list: @arm_instructions_conditional_compare_immediate; listType: igp_instructions),
    (mask: %00011111111000000000000000000000; Value: %00011010100000000000000000000000;
    list: @arm_instructions_condional_select; listType: igp_instructions),
    (mask: %00011111000000000000000000000000; Value: %00011011000000000000000000000000;
    list: @arm_instructions_data_processing3_source; listType: igp_instructions),
    (mask: %01011111111000000000000000000000; Value: %00011010110000000000000000000000;
    list: @arm_instructions_data_processing2_source; listType: igp_instructions),
    (mask: %01011111111000000000000000000000; Value: %01011010110000000000000000000000;
    list: @arm_instructions_data_processing1_source; listType: igp_instructions));

  arm_group_simd_and_fp: array of t_instruction_group = (
    (mask: %01011111001000000000000000000000; Value: %00011110000000000000000000000000;
    list: @arm_instructions_floating_point_fixed_point_conversions; listType: igp_instructions),
    (mask: %01011111001000000000110000000000; Value: %00011110001000000000010000000000;
    list: @arm_instructions_floating_point_conditional_compare; listType: igp_instructions),
    (mask: %01011111001000000000110000000000; Value: %00011110001000000000100000000000;
    list: @arm_instructions_floating_point_data_processing2_source; listType: igp_instructions),
    (mask: %01011111001000000000110000000000; Value: %00011110001000000000110000000000;
    list: @arm_instructions_floating_point_conditional_select; listType: igp_instructions),
    (mask: %01011111001000000001110000000000; Value: %00011110001000000001000000000000;
    list: @arm_instructions_floating_point_immediate; listType: igp_instructions),
    (mask: %01011111001000000011110000000000; Value: %00011110001000000010000000000000;
    list: @arm_instructions_floating_point_compare; listType: igp_instructions),
    (mask: %01011111001000000111110000000000; Value: %00011110001000000100000000000000;
    list: @arm_instructions_floating_point_data_processing1_source; listType: igp_instructions),
    (mask: %01011111001000001111110000000000; Value: %00011110001000000000000000000000;
    list: @arm_instructions_floating_point_integer_conversions; listType: igp_instructions),
    (mask: %01011111000000000000000000000000; Value: %00011111000000000000000000000000;
    list: @arm_instructions_floating_point_data_processing3_source; listType: igp_instructions),
    (mask: %10011111001000000000010000000000; Value: %00001110001000000000010000000000;
    list: @arm_instructions_adv_simd_three_same; listType: igp_instructions),
    (mask: %10011111001000000000110000000000; Value: %00001110001000000000000000000000;
    list: @arm_instructions_adv_simd_three_different; listType: igp_instructions),
    (mask: %10011111001111100000110000000000; Value: %00001110001000000000100000000000;
    list: @arm_instructions_adv_simd_two_reg_misc; listType: igp_instructions),
    (mask: %10011111001111100000110000000000; Value: %00001110001100000000100000000000;
    list: @arm_instructions_adv_simd_across_lanes; listType: igp_instructions),
    (mask: %10011111111000001000010000000000; Value: %00001110000000000000010000000000;
    list: @arm_instructions_adv_simd_copy; listType: igp_instructions),
    (mask: %10011111000000000000010000000000; Value: %00001111000000000000000000000000;
    list: @arm_instructions_adv_simd_vector_x_indexed_element; listType: igp_instructions),
    (mask: %10011111111110000000010000000000; Value: %00001111000000000000010000000000;
    list: @arm_instructions_adv_simd_modified_immediate; listType: igp_instructions),
    (mask: %10011111100000000000010000000000; Value: %00001111000000000000010000000000;
    list: @arm_instructions_adv_simd_shift_by_immediate; listType: igp_instructions),
    (mask: %10111111001000001000110000000000; Value: %00001110000000000000000000000000;
    list: @arm_instructions_adv_simdtbltbx; listType: igp_instructions),
    (mask: %10111111001000001000110000000000; Value: %00001110000000000000100000000000;
    list: @arm_instructions_adv_simdzipunztrn; listType: igp_instructions),
    (mask: %10111111001000001000010000000000; Value: %00101110000000000000000000000000;
    list: @arm_instructions_adv_simdext; listType: igp_instructions),
    (mask: %11011111001000000000010000000000; Value: %01011110001000000000010000000000;
    list: @arm_instructions_adv_simd_scalar_three_same; listType: igp_instructions),
    (mask: %11011111001000000000110000000000; Value: %01011110001000000000000000000000;
    list: @arm_instructions_adv_simd_scalar_three_different; listType: igp_instructions),
    (mask: %11011111001111100000110000000000; Value: %01011110001000000000100000000000;
    list: @arm_instructions_adv_simd_scalar_two_reg_misc; listType: igp_instructions),
    (mask: %11011111001111100000110000000000; Value: %01011110001100000000100000000000;
    list: @arm_instructions_adv_simd_scalar_pairwise; listType: igp_instructions),
    (mask: %11011111111000001000010000000000; Value: %01011110000000000000010000000000;
    list: @arm_instructions_adv_simd_scalar_copy; listType: igp_instructions),
    (mask: %11011111000000000000000000000000; Value: %01011111000000000000000000000000;
    list: @arm_instructions_adv_simd_scalar_x_indexed_element; listType: igp_instructions),
    (mask: %11011111100000000000010000000000; Value: %01011111000000000000010000000000;
    list: @arm_instructions_adv_simd_scalar_shift_by_immediate; listType: igp_instructions),
    (mask: %11111111001111100000110000000000; Value: %01001110001010000000100000000000;
    list: @arm_instructions_crypto_aes; listType: igp_instructions),
    (mask: %11111111001000001000110000000000; Value: %01011110000000000000000000000000;
    list: @arm_instructions_crypto_three_reg_sha; listType: igp_instructions),
    (mask: %11111111001111100000110000000000; Value: %01011110001010000000100000000000;
    list: @arm_instructions_crypto_two_reg_sha; listType: igp_instructions));

  arm_group_base: array of t_instruction_group = (
    (mask: %00011000000000000000000000000000; Value: %00000000000000000000000000000000;
    list: @arm_instructions_unallocated; listType: igp_instructions),
    (mask: %00011100000000000000000000000000; Value: %00010000000000000000000000000000;
    list: @arm_group_data_processing; listType: igp_group),
    (mask: %00011100000000000000000000000000; Value: %00010100000000000000000000000000;
    list: @arm_group_branch_exception_generation_and_system_instructions; listType: igp_group),
    (mask: %00001010000000000000000000000000; Value: %00001000000000000000000000000000;
    list: @arm_group_loads_and_stores; listType: igp_group),
    (mask: %00001110000000000000000000000000; Value: %00001010000000000000000000000000;
    list: @arm_group_data_processing_register; listType: igp_group),
    (mask: %00001110000000000000000000000000; Value: %00001110000000000000000000000000;
    list: @arm_group_simd_and_fp; listType: igp_group));

var
  arm_instructions_assembler_list: TStringHashList;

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
  s:='';
  inside_index:=false;
  for i:=0 to length(opcode^.params)-1 do
  begin
    tn:='';
    if (not inside_index) and (opcode^.params[i].index<>ind_no) then
    begin
      inside_index:=true;
      tn:=tn+'[';
    end;

    ti:=TypeInfo(t_arm64_parameter_type);
    tn:=tn+GetEnumName(ti, integer(opcode^.params[i].ptype));

    if opcode^.params[i].ptype=pt_lsl_specific then
      tn:=tn+' LSL #'+inttohex(opcode^.params[i].offset,1);

    if opcode^.params[i].ptype=pt_simm then
    begin
      tn:=tn+format('(max=%x)',[opcode^.params[i].maxval]);
    end;

    if (inside_index) and (opcode^.params[i].index in [ind_no, ind_stop, ind_stopexp, ind_single, ind_singleexp]) then
    begin
      inside_index:=false;
      tn:=tn+']';

      if opcode^.params[i].index in [ind_stopexp, ind_singleexp] then
        tn:=tn+'!';
    end;

    if i>0 then s:=s+', ';
    s:=s+tn;
  end;

  if inside_index then
    s:=s+']';

  outputdebugstring(pchar(opcode^.mnemonic+'('+s+')'));
end;
{$endif}

function SignExtend(Value: qword; most_significant_bit: integer): qword; inline;
begin
  if (Value shr most_significant_bit) = 1 then
    Value := Value or ((qword($ffffffffffffffff) shl most_significant_bit));

  Result := Value;
end;

function t_arm64_instructionset.get_imm2_value(mask: dword): dword;
var
  i: integer;
  startbit: integer;
  bitcount: integer;
begin
  Result := 0;
  startbit := -1;
  for i := 0 to 31 do
  begin
    if (mask and (1 shl i)) <> 0 then
    begin
      startbit := i;
      break;
    end;
  end;

  if startbit = -1 then exit;

  bitcount := 0;
  for i := startbit to 31 do
  begin
    if (mask and (1 shl i)) <> 0 then
    begin
      if (opcode and (1 shl i)) <> 0 then
        Result := Result or (1 shl bitcount);

      Inc(bitcount);
    end;
  end;
end;

function t_arm64_instructionset.get_imm2_8_value(mask: dword): qword;
var
  v: byte;
  r: qword;
  i, j: integer;
begin
  Result := 0;
  v := get_imm2_value(mask);
  for i := 0 to 7 do
  begin
    for j := i * 8 to (i + 1) * 8 - 1 do
      Result := Result or (((v shr i) and 1) shl j);
  end;

end;

function highestbit(v: dword): integer;
var
  i: integer;
begin
  case v of
    $1ff: exit(8);
    $3fff: exit(13);
    $7fff: exit(14);
    $ffff: exit(15);
    $1ffff: exit(16);
    $3ffff: exit(17);
    $7ffff: exit(18);
    $7ffffff: exit(26);
    else
    begin
      Result := 0;
      for i := 31 downto 0 do
        if (v and (1 shl i)) <> 0 then exit(i);
    end;
  end;
end;

function ones(len: integer): qword;
begin
  Result := qword(qword(1) shl len) - 1;
end;

function zeroextend(v: qword; bitlen: integer): qword;
begin
  Result := v and ones(bitlen);
end;

function ror(v: qword; esize: integer; r: integer): qword;
var
  a, b: qword;
begin
  a := v shl (esize - r) and ones(esize);
  b := v shr r and ones(esize);

  Result := (a or b) and ones(esize);

end;

function replicate(v: qword; sourceSize: integer; destination_size: integer): qword;
var
  repval: qword;
  times: integer;
  i: integer;
  r: qword;
begin
  if sourcesize = 0 then exit(0);

  repval := v and zeroextend(v, sourcesize);

  times := destination_size div sourcesize;
  Result := 0;
  for i := 1 to times do
    Result := (Result shl sourcesize) or repval;

  Result := Result or repval;
end;

function armbitmask(v: qword; datasize: integer): qword;
var
  d: bitpacked record
    imms: 0..$3f;
    immr: 0..$3f;
    imm_n: 0..1;
    end
  absolute v;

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
  Result := 0;
  scratch.v := d.imms;
  scratch.v := not scratch.v;

  len := highestbit((d.imm_n shl 6) or (scratch.v));
  if len < 1 then exit(0);

  scratch.v := ones(len);
  levels := scratch.v;

  s := d.imms and levels;
  r := d.immr and levels;
  diff := s - r;

  esize := 1 shl len;

  _d := diff and (ones(len - 1));

  welem := zeroextend(ones(s + 1), esize);
  telem := zeroextend(ones(_d + 1), esize);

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

function get_vector_size2_from_string(s: string): integer;
begin
  Result := -1;
  case s of
    '4H': exit(%000);
    '2S': exit(%001);
    '1D': exit(%010);
    '8H': exit(%100);
    '4S': exit(%101);
    '2D': exit(%110);
  end;
end;

function get_vector_size_from_string(s: string): integer;
begin
  Result := -1;
  case s of
    '8B': exit(%000);
    '4H': exit(%001);
    '2S': exit(%010);
    '1D': exit(%011);
    '16B': exit(%100);
    '8H': exit(%101);
    '4S': exit(%110);
    '2D': exit(%111);
  end;
end;

function get_vector_size_string(encoding3: integer): string;
begin
  case encoding3 of
    %000: Result := '8B';
    %001: Result := '4H';
    %010: Result := '2S';
    %011: Result := '1D';
    %100: Result := '16B';
    %101: Result := '8H';
    %110: Result := '4S';
    %111: Result := '2D';
    else
      Result := 'invalid';
  end;
end;

function get_vector_size_string2(encoding3: integer): string;
begin
  case encoding3 of
    %000: Result := '4H';
    %001: Result := '2S';
    %010: Result := '1D';
    %100: Result := '8H';
    %101: Result := '4S';
    %110: Result := '2D';
    else
      Result := 'invalid';
  end;
end;

function get_vector_register_string(regnr: integer; encoding3: integer): string;
begin
  Result := 'V' + IntToStr(regnr) + '.' + get_vector_size_string(encoding3);
end;

function get_vector_register_list_string(startreg: integer; encoding3: integer;
  len: integer): string;
var
  s: string;
begin
  s := get_vector_size_string(encoding3);
  Result := '{V' + IntToStr(startreg) + '.' + s;
  if len > 1 then
    Result := Result + '-V' + IntToStr((startreg + len - 1) mod 32) + '.' + s;

  Result := Result + '}';
end;

function float_to_fp8(f: single): byte;
var
  fi: single;
  fib: bitpacked record
    frac: 0..$3FFFFF;
    exp: 0..255;
    sign: 0..1;
    end
  absolute fi;

  rb: byte;
  r: bitpacked record
    frac: 0..$f;
    exp: 0..7;
    sign: 0..1;
    end
  absolute rb;
begin
  fi := f;

  rb := 0;
  r.sign := fib.sign;
  r.exp := fib.Exp;
  r.frac := fib.frac shr 18;

  Result := rb;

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
    end
  absolute r;
begin
  r := 0;
  n := 32;
  e := 8;
  f := n - e - 1;

  fr.sign := (v shr 7) and 1;
  fr.exp := (not ((v shr 6) and 1) shr 7) or (replicate((v shr 6) and 1, 1, e - 3) shl 2) or
    ((v shr 4) and 3);
  fr.frac := (v and $f) shl 18;

  Result := r;

end;

function t_arm64_instructionset.parse_parameters_for_disassembler(plist:
  ta_parameters_list): boolean;
var
  i, j: integer;
  v, v2, v3: dword;
  qv, qv2: qword;

  p, s: string;

  inside_index: boolean;
begin
  Result := True;
  inside_index := False;

  for i := 0 to length(plist) - 1 do
  begin

    p := '';

    case plist[i].ptype of
      pt_creg:
      begin
        v := (opcode shr plist[i].offset) and 15;
        p := 'C' + IntToStr(v);
      end;

      pt_xreg, pt_wreg:
      begin
        v := (opcode shr plist[i].offset) and 31;

        if plist[i].optional and (plist[i].defvalue = v) then continue;

        if plist[i].ptype = pt_xreg then
          p := arm_registers_no_name[v]
        else
          p := arm_registers_no_name32[v];

      end;

      pt_wreg_or_wsp:
      begin
        v := (opcode shr plist[i].offset) and 31;
        if v = 31 then
          p := 'WSP'
        else
          p := 'W' + IntToStr(v);
      end;

      pt_xreg_or_sp:
      begin
        v := (opcode shr plist[i].offset) and 31;
        if v = 31 then
          p := 'SP'
        else
          p := 'X' + IntToStr(v);
      end;

      pt_wreg2x, pt_xreg2x:
      begin
        v := (opcode shr plist[i].offset) and 31;
        v2 := (opcode shr plist[i].extra) and 31;

        if v <> v2 then exit(False);
      end;

      pt_breg:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'B' + IntToStr(v);
      end;

      pt_hreg:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'H' + IntToStr(v);
      end;

      pt_sreg:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'S' + IntToStr(v);
      end;

      pt_dreg:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'D' + IntToStr(v);
      end;

      pt_qreg:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'Q' + IntToStr(v);
      end;

      pt_sdreg:
      begin
        v := (opcode shr plist[i].offset) and 31;
        case (opcode shr 22) and 3 of
          0, 3: exit(False);
          1: p := 'S' + IntToStr(v);
          2: p := 'D' + IntToStr(v);
        end;
      end;

      pt_hsreg:
      begin
        v := (opcode shr plist[i].offset) and 31;
        case (opcode shr 22) and 3 of
          0, 3: exit(False);
          1: p := 'H' + IntToStr(v);
          2: p := 'S' + IntToStr(v);
        end;
      end;

      pt_vreg_8B:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'V' + IntToStr(v) + '.8B';
      end;

      pt_vreg_16B:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'V' + IntToStr(v) + '.16B';
      end;

      pt_vreg_4H:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'V' + IntToStr(v) + '.4H';
      end;

      pt_vreg_8H:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'V' + IntToStr(v) + '.8H';
      end;

      pt_vreg_2S:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'V' + IntToStr(v) + '.2S';
      end;

      pt_vreg_4S:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'V' + IntToStr(v) + '.4S';
      end;

      pt_vreg_2D:
      begin
        v := (opcode shr plist[i].offset) and 31;
        p := 'V' + IntToStr(v) + '.2D';
      end;

      pt_vreg_B_Index:
      begin
        v := (opcode shr plist[i].offset) and 31;
        v2 := (opcode shr plist[i].extra) and (plist[i].maxval);
        p := 'V' + IntToStr(v) + '.B[' + inttohex(v2, 1) + ']';
      end;

      pt_vreg_sd_hl_index:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        p := 'V' + IntToStr(v) + '.';

        v := (opcode shr 22) and 1;
        case v of
          0:
          begin
            v2 := ((opcode shr 21) and 1) or ((opcode shr 10) and 4);
            p := '.S[' + inttohex(v2, 1) + ']';
          end;

          1:
          begin
            v2 := (opcode shr 11) and 1;
            p := '.D[' + inttohex(v2, 1) + ']';
          end;
        end;
      end;

      pt_vreg_hs_hlm_index:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        p := 'V' + IntToStr(v) + '.';

        v := (opcode shr 22) and 3;
        case v of
          1:
          begin
            v2 := ((opcode shr 20) and 3) or ((opcode shr 9) and 4);
            p := '.H[' + inttohex(v2, 1) + ']';
          end;

          2:
          begin
            v2 := ((opcode shr 21) and 1) or ((opcode shr 10) and 2);
            p := '.S[' + inttohex(v2, 1) + ']';
          end;
        end;
      end;

      pt_vreg_h_hlm_index:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v2 := ((opcode shr 20) and 3) or ((opcode shr 9) and 4);
        p := 'V' + IntToStr(v) + '.H[' + inttohex(v2, 1) + ']';
      end;

      pt_vreg_s_hl_index:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v2 := ((opcode shr 21) and 1) or ((opcode shr 10) and 2);
        p := 'V' + IntToStr(v) + '.S[' + inttohex(v2, 1) + ']';
      end;

      pt_vreg_d_h_index:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v2 := (opcode shr 11) and 1;
        p := 'V' + IntToStr(v) + '.D[' + inttohex(v2, 1) + ']';
      end;

      pt_vreg_H_Index:
      begin
        v := (opcode shr plist[i].offset) and 31;
        v2 := (opcode shr plist[i].extra) and (plist[i].maxval);
        p := 'V' + IntToStr(v) + '.H[' + inttohex(v2, 1) + ']';
      end;

      pt_vreg_S_Index:
      begin
        v := (opcode shr plist[i].offset) and 31;
        v2 := (opcode shr plist[i].extra) and (plist[i].maxval);
        p := 'V' + IntToStr(v) + '.S[' + inttohex(v2, 1) + ']';
      end;

      pt_vreg_D_Index:
      begin
        v := (opcode shr plist[i].offset) and 31;
        v2 := (opcode shr plist[i].extra) and (plist[i].maxval);
        p := 'V' + IntToStr(v) + '.D[' + inttohex(v2, 1) + ']';
      end;

      pt_vreg_D_Index1:
      begin
        v := (opcode shr plist[i].offset) and 31;
        v2 := (opcode shr plist[i].extra) and (plist[i].maxval);
        p := 'V' + IntToStr(v) + '.D[1]';
      end;

      pt_label:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        j := highestbit(plist[i].maxval);
        qv2 := SignExtend(v, j);
        qv2 := qv2 shl 2;

        j := highestbit(plist[i].maxval);

        qv := address + qv2;

        {$ifdef armdev}
        p:=inttohex(qv,8);
{$else}
        p := symhandler.get_name_from_address(qv);
        {$endif}
      end;

      pt_addrlabel:
      begin
        v := (((opcode shr 5) and $7FFFF) shl 2) or ((opcode shr 29) and 3);
        v := signextend(v, 20);
        if plist[i].extra = 1 then
        begin
          v := v shl 12;
          qv := (address and QWORD($fffffffffffff000)) + v;
        end
        else
        begin
          qv := address + v;
        end;

        {$ifdef armdev}
        p:=inttohex(qv,8);
{$else}
        p := symhandler.get_name_from_address(qv);
        {$endif}
      end;

      pt_pstatefield_SP: p := 'SPSEL';
      pt_pstatefield_daif_set: p := 'DAIFSET';
      pt_pstatefield_daif_clr: p := 'DAIFCLR';

      pt_barrier_option:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        if plist[i].optional and (plist[i].defvalue = v) then continue;
        case v of
          1: p := 'OSHLD';
          2: p := 'OSHST';
          3: p := 'OSH';
          5: p := 'NSHLD';
          6: p := 'NSHST';
          7: p := 'NSH';
          9: p := 'ISHLD';
          10: p := 'ISHST';
          11: p := 'ISH';
          13: p := 'LD';
          14: p := 'ST';
          15: p := 'SY';
          else
            p := '#' + inttohex(v, 1);
        end;
      end;

      pt_imm_1shlval:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        p := '#' + inttohex(1 shl v, 1);
      end;

      pt_imm_val0_0: p := '#0.0';
      pt_imm_val0: p := '#0';
      pt_imm_val1: p := '#1';
      pt_imm_val2: p := '#2';
      pt_imm_val4: p := '#4';
      pt_imm_val8: p := '#8';

      pt_imm_mul4:
      begin
        v := ((opcode shr plist[i].offset) and plist[i].maxval);

        v := SignExtend(v, highestbit(plist[i].maxval));
        v := v shl 2;
        if (v and (1 shl 9)) <> 0 then
          p := '#-' + inttohex(integer(-v), 1)
        else
          p := '#' + inttohex(integer(v), 1);
      end;

      pt_imm_mul8:
      begin
        v := ((opcode shr plist[i].offset) and plist[i].maxval);

        v := SignExtend(v, highestbit(plist[i].maxval));
        v := v shl 3;
        if (v and (1 shl 9)) <> 0 then
          p := '#-' + inttohex(integer(-v), 1)
        else
          p := '#' + inttohex(integer(v), 1);
      end;

      pt_imm_mul16:
      begin
        v := ((opcode shr plist[i].offset) and plist[i].maxval) * 16;
        p := '#' + inttohex(v, 1);
      end;

      pt_imm32or64:
      begin
        v := (opcode shr plist[i].offset) and 1;
        if v = 0 then
          v := 32
        else
          v := 64;

        p := p + '#' + inttohex(v, 1);
      end;

      pt_imm2:
      begin
        v := get_imm2_value(plist[i].offset);
        p := '#' + inttohex(v, 2);
      end;

      pt_imm2_8:
      begin
        v := get_imm2_8_value(plist[i].offset);
        p := '#' + inttohex(v, 2);
      end;

      pt_immminx:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v := v - plist[i].extra;
        p := '#' + inttohex(v, 2);
      end;

      pt_xminimm:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        v := plist[i].extra - v;
        p := '#' + inttohex(v, 2);
      end;

      pt_imm:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        if plist[i].optional and (plist[i].defvalue = v) then continue;

        p := '#' + inttohex(v, 1);
      end;

      pt_simm:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        if plist[i].optional and (plist[i].defvalue = v) then continue;

        v := SignExtend(v, highestbit(plist[i].maxval));

        p := '#' + inttohex(int16(v), 1);
      end;

      pt_pimm:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        if plist[i].optional and (plist[i].defvalue = v) then continue;

        if plist[i].extra <> 0 then
          v := v * plist[i].extra;

        p := '#' + inttohex(v, 1);
      end;

      pt_fpimm8:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        try
          p := FloatToStr(fp8tofloat(v));
        except
          p := '#' + inttohex(v, 1);
        end;
      end;

      pt_scale:
      begin
        v := (opcode shr plist[i].offset) and plist[i].maxval;
        p := '#' + inttohex(64 - v, 1);
      end;

      pt_imm_bitmask:
      begin
        qv := armbitmask((opcode shr plist[i].offset) and plist[i].maxval, plist[i].extra);

        p := '#' + inttohex(qv, 1);
      end;

      pt_prfop:
      begin
        v := (opcode shr plist[i].offset) and $1f;
        case v of
          %00000: p := 'PLDL1KEEP';
          %00001: p := 'PLDL1STRM';
          %00010: p := 'PLDL2KEEP';
          %00011: p := 'PLDL2STRM';
          %00100: p := 'PLDL3KEEP';
          %00101: p := 'PLDL3STRM';
          %01000: p := 'PLIL1KEEP';
          %01001: p := 'PLIL1STRM';
          %01010: p := 'PLIL2KEEP';
          %01011: p := 'PLIL2STRM';
          %01100: p := 'PLIL3KEEP';
          %01101: p := 'PLIL3STRM';
          %10000: p := 'PSTL1KEEP';
          %10001: p := 'PSTL1STRM';
          %10010: p := 'PSTL2KEEP';
          %10011: p := 'PSTL2STRM';
          %10100: p := 'PSTL3KEEP';
          %10101: p := 'PSTL3STRM';
          else
            p := '#' + inttohex(v, 1);
        end;
      end;

      pt_sysop_at:
      begin
        v := (opcode shr plist[i].offset) and $3fff;
        case v of
          %00001111000000: p := 'S1E1R';
          %10001111000000: p := 'S1E2R';
          %11001111000000: p := 'S1E3R';
          %00001111000001: p := 'S1E1W';
          %10001111000001: p := 'S1E2W';
          %11001111000001: p := 'S1E3W';
          %00001111000010: p := 'S1E0R';
          %00001111000011: p := 'S1E0W';
          %10001111000100: p := 'S12E1R';
          %10001111000101: p := 'S12E1W';
          %10001111000110: p := 'S12E0R';
          %10001111000111: p := 'S12E0W';
        end;
      end;

      pt_sysop_dc:
      begin
        v := (opcode shr plist[i].offset) and $3fff;
        case v of
          %01101110100001: p := 'ZVA';
          %00001110110001: p := 'IVAC';
          %00001110110010: p := 'ISW';
          %01101111010001: p := 'CVAC';
          %00001111010010: p := 'CSW';
          %01101111011001: p := 'CVAU';
          %01101111110001: p := 'CIVAC';
          %00001111110010: p := 'CISW';
        end;
      end;

      pt_sysop_ic:
      begin
        v := (opcode shr plist[i].offset) and $3fff;
        case v of
          %00001110001000: p := 'IALLUIS';
          %00001110101000: p := 'IALLU';
          %01101110101001: p := 'IVAU';
        end;
      end;

      pt_sysop_tlbi:
      begin
        v := (opcode shr plist[i].offset) and $3fff;
        case v of
          %10010000000001: p := 'IPAS2E1IS';
          %10010000000101: p := 'IPAS2LE1IS';
          %00010000011000: p := 'VMALLE1IS';
          %10010000011000: p := 'ALLE2IS';
          %11010000011000: p := 'ALLE3IS';
          %00010000011001: p := 'VAE1IS';
          %10010000011001: p := 'VAE2IS';
          %11010000011001: p := 'VAE3IS';
          %00010000011010: p := 'ASIDE1IS';
          %00010000011011: p := 'VAAE1IS';
          %10010000011100: p := 'ALLE1IS';
          %00010000011101: p := 'VALE1IS';
          %10010000011101: p := 'VALE2IS';
          %11010000011101: p := 'VALE3IS';
          %10010000011110: p := 'VMALLS12E1IS';
          %00010000011111: p := 'VAALE1IS';
          %10010000100001: p := 'IPAS2E1';
          %10010000100101: p := 'IPAS2LE1';
          %00010000111000: p := 'VMALLE1';
          %10010000111000: p := 'ALLE2';
          %11010000111000: p := 'ALLE3';
          %00010000111001: p := 'VAE1';
          %10010000111001: p := 'VAE2';
          %11010000111001: p := 'VAE3';
          %00010000111010: p := 'ASIDE1';
          %00010000111011: p := 'VAAE1';
          %10010000111100: p := 'ALLE1';
          %00010000111101: p := 'VALE1';
          %10010000111101: p := 'VALE2';
          %11010000111101: p := 'VALE3';
          %10010000111110: p := 'VMALLS12E1';
          %00010000111111: p := 'VAALE1';
        end;
      end;

      pt_systemreg:
      begin
        v := (opcode shr plist[i].offset) and $7fff;
        p := '#' + IntToHex(v, 4);
      end;

      pt_vreg_T_sizenot3or0:
      begin
        v2 := (opcode shr 22 and 3);
        if (v2 = 3) or (v2 = 0) then exit(False);

        v2 := v2 or ((opcode shr (30 - 2)) and 4);

        v := (opcode shr plist[i].offset) and $1f;
        p := 'V' + IntToStr(v) + '.' + get_vector_size_string(v2);
      end;

      pt_vreg_T_sizenot3:
      begin
        v2 := (opcode shr 22 and 3);
        if v2 = 3 then exit(False);

        v2 := v2 or ((opcode shr (30 - 2)) and 4);

        v := (opcode shr plist[i].offset) and $1f;
        p := 'V' + IntToStr(v) + '.' + get_vector_size_string(v2);
      end;

      pt_vreg_B_1bit:
      begin
        p := 'V' + IntToStr(v) + '.';
        if ((opcode shr 22) and 3) <> 0 then exit;
        if ((opcode shr 30) and 1) = 0 then
          p := p + '8B'
        else
          p := p + '16B';
      end;

      pt_vreg_SD_2bit:
      begin
        v2 := (opcode shr 22 and 1);
        v2 := v2 or (opcode shr (30 - 1)) and 2;
        v := (opcode shr plist[i].offset) and $1f;

        p := 'V' + IntToStr(v) + '.';

        case v2 of
          0: p := p + '2S';
          1: p := p + '4S';
          2: exit(False);
          3: p := p + '2D';
        end;

      end;

      pt_vreg_T:
      begin
        v2 := (opcode shr 22 and 3);
        v2 := v2 or ((opcode shr (30 - 2)) and 4);
        v := (opcode shr plist[i].offset) and $1f;
        p := 'V' + IntToStr(v) + '.' + get_vector_size_string(v2);
      end;

      pt_vreg_T2:
      begin
        v2 := (opcode shr 22 and 3);
        v2 := v2 or ((opcode shr (30 - 2)) and 4);
        v := (opcode shr plist[i].offset) and $1f;
        p := 'V' + IntToStr(v) + '.' + get_vector_size_string2(v2);
      end;

      pt_vreg_t2_assume_q1:
      begin
        v2 := (opcode shr 22 and 3);
        v2 := v2 or 4;
        v := (opcode shr plist[i].offset) and $1f;
        p := 'V' + IntToStr(v) + '.' + get_vector_size_string2(v2);
      end;

      pt_reglist_vector_specificsize:
      begin
        v := (opcode shr plist[i].offset) and $1f;
        p := get_vector_register_list_string(v, plist[i].extra, plist[i].maxval);
      end;

      pt_reglist_vector:
      begin
        v := (opcode shr plist[i].offset) and $1f;
        v2 := get_imm2_value(plist[i].extra);

        get_vector_register_list_string(v, v2, plist[i].maxval);
      end;

      pt_reglist_vectorsingle:
      begin
        v := (opcode shr plist[i].offset) and $1f;
        v2 := get_imm2_value(dword(plist[i].extra));
        v3 := (plist[i].extra shr 32) and $ff;
        if plist[i].maxval > 1 then
          p := '{V' + IntToStr(v) + '.' + chr(v3) + '-V' + IntToStr((v + plist[i].maxval) mod
            32) + '.' + chr(v3) + '}[' + IntToStr(v2) + ']'
        else
          p := '{V' + IntToStr(v) + '.' + chr(v3) + '}[' + IntToStr(v2) + ']';
      end;

      pt_indexwidthspecifier:
      begin
        v := (opcode shr plist[i].offset) and $3;
        if v = %11 then
          p := 'X'
        else
          p := 'W';

        v := (opcode shr plist[i].extra) and $1f;
        p := p + IntToStr(v);
      end;

      pt_extend_amount:
      begin
        v := (opcode shr plist[i].offset) and $7;
        case v of
          %010: p := 'UXTW';
          %011: p := 'LSL';
          %110: p := 'SXTW';
          %111: p := 'SXTX';
        end;

        v2 := (opcode shr plist[i].extra) and 1;
        if (v2 = 0) and (v = %011) then continue;

        p := p + ' #' + inttohex(plist[i].maxval, 1);
      end;

      pt_extend_amount_Extended_Register:
      begin
        v := opcode shr plist[i].offset and 7;
        case v of
          %000: p := 'UXTB';
          %001: p := 'UXTH';
          %010:
          begin
            if ((opcode shr 31) and 1 = 0) and ((opcode and %11111) = %11111) or
              ((opcode and %1111100000) = %1111100000) then
              p := 'LSL'
            else
              p := 'UXTW';
          end;
          %011:
          begin
            if ((opcode shr 31) and 1 = 1) and ((opcode and %11111) = %11111) or
              ((opcode and %1111100000) = %1111100000) then
              p := 'LSL'
            else
              p := 'UXTX';
          end;
          %100: p := 'SXTB';
          %101: p := 'SXTH';
          %110: p := 'SXTW';
          %111: p := 'SXTX';
        end;

        v := opcode shr plist[i].extra and 7;
        if (v > 0) or (p = 'LSL') then
          p := p + ' #' + inttohex(v, 1);

      end;

      pt_lsl_specific:
      begin
        v := plist[i].offset;
        p := 'LSL #' + inttohex(v, 1);
      end;

      pt_msl_specific:
      begin
        v := plist[i].offset;

        if v = 1 then
          p := 'MSL #' + inttohex(v, 1);
      end;

      pt_lsl0or12:
      begin
        v := (opcode shr plist[i].offset) and 3;
        if plist[i].optional and (v = 0) then continue;

        if v = 1 then
          p := 'LSL #C';
      end;

      pt_lsldiv16:
      begin
        v := (opcode shr plist[i].offset) and 3;
        if plist[i].optional and (v = 0) then continue;

        p := 'LSL #' + inttohex(v * 16, 1);
      end;

      pt_shift16:
      begin
        v := (opcode shr plist[i].offset) and 3;
        v2 := (opcode shr plist[i].extra) and $3f;

        case v of
          0: p := 'LSL';
          1: p := 'LSR';
          2: p := 'ASR';
          3: p := 'RESERVED';
        end;

        p := p + ' #' + inttohex(v2, 1);
      end;

      pt_cond:
      begin
        v := (opcode shr plist[i].offset) and $f;
        p := arm_conditions[v];
      end;

      else
        p := specialize IfThen<string>(i > 0, ', ', '') + 'NYI';
    end;

    if i > 0 then
      LastDisassembleData.parameters := LastDisassembleData.parameters + ', ';

    if (not inside_index) and (plist[i].index in [ind_index, ind_single, ind_singleexp]) then
    begin
      LastDisassembleData.parameters := LastDisassembleData.parameters + '[';
      inside_index := True;
    end;

    LastDisassembleData.parameters := LastDisassembleData.parameters + p;

    if inside_index and (plist[i].index in [ind_single, ind_singleexp, ind_stop,
      ind_stopexp, ind_index]) then
    begin

      if (plist[i].index <> ind_index) or (i = length(plist) - 1) then
      begin
        LastDisassembleData.parameters := LastDisassembleData.parameters + ']';
        if plist[i].index in [ind_singleexp, ind_stopexp] then
          LastDisassembleData.parameters := LastDisassembleData.parameters + '!';

        inside_index := False;
      end;
    end;
  end;

end;

function t_arm64_instructionset.scan_opcode_list(const list: t_opcode_array): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to length(list) - 1 do
  begin
    if ((opcode and list[i].mask) = list[i].Value) and
      (list[i].use in [iu_both, iu_disassembler]) then
    begin
      if list[i].alt <> nil then
      begin
        Result := scan_opcode_list(list[i].alt^);
        if Result then exit;
      end;

      {$ifdef armdev}
      debug_output_opcode(@list[i]);
{$endif}

      LastDisassembleData.opcode := list[i].mnemonic;

      if parse_parameters_for_disassembler(list[i].params) then
        exit(True);
    end;
  end;
end;

function t_arm64_instructionset.scan_group_list(const list: t_instruction_group_array): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to length(list) - 1 do
  begin
    if (opcode and list[i].mask) = list[i].Value then
    begin
      if list[i].listType = igp_group then
        Result := scan_group_list(p_instruction_group_array(list[i].list)^)
      else
        Result := scan_opcode_list(p_opcode_array(list[i].list)^);

      exit;
    end;
  end;
end;

function t_arm64_instructionset.disassemble(
  var disassemble_address: ptruint{$ifdef armdev}; _opcode: dword{$endif}): string;
var
  x: ptruint;
  i: integer;
begin
  init_arm64_support;

  address := disassemble_address;
  x := 0;
  setlength(LastDisassembleData.Bytes, 4);

  {$ifdef armdev}
  PDWORD(@LastDisassembleData.Bytes[0])^:=_opcode;
  opcode:=_opcode;
  x:=4;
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
  lastdisassembledata.isjump := False;
  lastdisassembledata.iscall := False;
  lastdisassembledata.isret := False;
  lastdisassembledata.isconditionaljump := False;
  lastdisassembledata.modrm_value_type := dvt_none;
  lastdisassembledata.parameter_value_type := dvt_none;
  lastdisassembledata.Disassembler := dc_arm64;

  scan_group_list(arm_group_base);

  Result := inttohex(LastDisassembleData.address, 8);
  Result := Result + ' - ';
  if x > 0 then
  begin
    Result := Result + opcode.ToHexString(8) + ' ';
  end
  else
  begin
    Result := Result + '???????? ';
  end;

  Result := Result + ' - ';
  Result := Result + LastDisassembleData.opcode;
  Result := Result + ' ';
  Result := Result + LastDisassembleData.parameters;

  Inc(disassemble_address, 4);
end;

function t_arm64_instructionset.guess_types(param: string): t_arm64_parameter_types;
var
  li: longint;
  i64: int64;
  i: integer;
  s: string;
  f: single;
  r: boolean;
begin
  Result := [];
  if length(param) = 0 then exit;

  param := uppercase(param);

  if ((param[1] = '#') and (TryStrToInt64('$' + param.Substring(1), i64))) or
    ((param[1] in ['0'..'9', 'A'..'F']) and (TryStrToInt64('$' + param, i64))) then
    Result := Result + [pt_label, pt_addrlabel, pt_systemreg];

  {$ifndef armdev}
  symhandler.get_address_from_name(param, False, r);
  if not r then
    Result := Result + [pt_label, pt_addrlabel];

  {$endif}

  if tlbilist.Find(param) <> -1 then
    Result := Result + [pt_sysop_tlbi];

  for i := 0 to 15 do
  begin
    if param = arm_conditions[i] then
    begin
      Result := Result + [pt_cond];
      break;
    end;
  end;

  case param[1] of
    '#':
    begin
      Result := Result + [pt_barrier_option, pt_prfop];
      if param = '#0.0' then Result := Result + [pt_imm_val0_0];

      if TryStrToFloat(param.Substring(1), f) then
        Result := Result + [pt_fpimm8];

      param := param.Substring(1);
      if param.Substring(0, 1) = '-' then
      begin
        r := TryStrToInt64('$' + param.Substring(1), i64);
        i64 := -i64;
      end
      else
        r := TryStrToInt64('$' + param, i64);

      if r then
      begin
        Result := Result + [pt_imm_1shlval, pt_imm2, pt_imm2_8, pt_immminx, pt_xminimm,
          pt_imm, pt_simm, pt_pimm, pt_fpimm8, pt_scale, pt_imm_bitmask];
        case i64 of
          0: Result := Result + [pt_imm_val0];
          1: Result := Result + [pt_imm_val1];
          2: Result := Result + [pt_imm_val2];
          4: Result := Result + [pt_imm_val4];
          8: Result := Result + [pt_imm_val8];
          32, 64: Result := Result + [pt_imm32or64];
        end;

        if i64 mod 4 = 0 then
          Result := Result + [pt_imm_mul4];

        if i64 mod 8 = 0 then
          Result := Result + [pt_imm_mul8];

        if i64 mod 16 = 0 then
          Result := Result + [pt_imm_mul16];

      end;
    end;

    '{':
    begin
      if param.EndsWith('}') then
        Result := Result + [pt_reglist_vector_specificsize, pt_reglist_vector, pt_reglist_vectorsingle];
    end;

    'A':
    begin
      if param.Substring(0, 3) = 'ASR' then Result := Result + [pt_shift16];
    end;

    'B': if TryStrToInt(param.Substring(1), li) then Result := Result + [pt_breg];
    'C':
    begin
      if TryStrToInt(param.Substring(1), li) then Result := Result + [pt_creg];

      if (param = 'CVAC') or (param = 'CSW') or (param = 'CVAU') or (param = 'CIVAC') or
        (param = 'CISW') then
        Result := Result + [pt_sysop_dc];
    end;
    'D':
    begin
      if param = 'DAIFSET' then Result := Result + [pt_pstatefield_daif_set]
      else if param = 'DAIFCLR' then Result := Result + [pt_pstatefield_daif_set];

      if TryStrToInt(param.Substring(1), li) then Result := Result + [pt_dreg, pt_sdreg, pt_hsreg];
    end;

    'H': if TryStrToInt(param.Substring(1), li) then Result := Result + [pt_hreg, pt_hsreg];

    'I':
    begin
      if param = 'ISHLD' then Result := Result + [pt_barrier_option];
      if param = 'ISHST' then Result := Result + [pt_barrier_option];
      if param = 'ISH' then Result := Result + [pt_barrier_option];

      if (param = 'IVAC') or (param = 'ISW') then Result := Result + [pt_sysop_dc];
      if (param = 'IALLUIS') or (param = 'IALLU') or (param = 'IVAU') then Result := Result + [pt_sysop_ic];

    end;

    'L':
    begin
      if param = 'LD' then Result := Result + [pt_barrier_option];
      if param.Substring(0, 3) = 'LSL' then
      begin
        Result := Result + [pt_extend_amount, pt_extend_amount_Extended_Register,
          pt_lsl_specific, pt_shift16];
        if (param = 'LSL #C') or (param = 'LSL #0') then
          Result := Result + [pt_lsl0or12];

        if TryStrToInt64('$' + param.Substring(5), i64) then
        begin
          if i64 mod 16 = 0 then
            Result := Result + [pt_lsldiv16];
        end;
      end;

      if param.Substring(0, 3) = 'LSR' then
        Result := Result + [pt_shift16];

    end;

    'M':
    begin
      if param.Substring(0, 3) = 'MSL' then Result := Result + [pt_msl_specific];
    end;

    'N':
    begin
      if param = 'NSHLD' then Result := Result + [pt_barrier_option];
      if param = 'NSHST' then Result := Result + [pt_barrier_option];
      if param = 'NSH' then Result := Result + [pt_barrier_option];
    end;

    'O':
    begin
      if param = 'OSHLD' then Result := Result + [pt_barrier_option];
      if param = 'OSHST' then Result := Result + [pt_barrier_option];
      if param = 'OSH' then Result := Result + [pt_barrier_option];
    end;

    'P':
    begin
      if param.EndsWith('KEEP') or param.EndsWith('STRM') then Result := Result + [pt_prfop];

    end;

    'Q':
    begin
      if TryStrToInt(param.Substring(1), li) then
      begin

        if li in [0..31] then
          Result := Result + [pt_qreg];
      end;
    end;

    'S':
    begin
      if param = 'SP' then Result := Result + [pt_xreg_or_sp];
      if param = 'SPSEL' then Result := Result + [pt_pstatefield_SP];
      if param = 'ST' then Result := Result + [pt_barrier_option];
      if param = 'SY' then Result := Result + [pt_barrier_option];

      if param.Substring(0, 4) = 'SXTW' then
        Result := Result + [pt_extend_amount, pt_extend_amount_Extended_Register];
      if param.Substring(0, 4) = 'SXTX' then
        Result := Result + [pt_extend_amount, pt_extend_amount_Extended_Register];

      if param.Substring(0, 4) = 'SXTB' then Result := Result + [pt_extend_amount_Extended_Register];
      if param.Substring(0, 4) = 'SXTH' then Result := Result + [pt_extend_amount_Extended_Register];

      if (length(param) > 4) and (param[2] = '1') and (param.EndsWith('R') or param.EndsWith('W')) then
        Result := Result + [pt_sysop_at];

      if TryStrToInt(param.Substring(1), li) then Result := Result + [pt_sreg, pt_sdreg];
    end;

    'U':
    begin
      if param.Substring(0, 4) = 'UXTW' then
        Result := Result + [pt_extend_amount, pt_extend_amount_Extended_Register];
      if param.Substring(0, 4) = 'UXTB' then Result := Result + [pt_extend_amount_Extended_Register];
      if param.Substring(0, 4) = 'UXTH' then Result := Result + [pt_extend_amount_Extended_Register];
      if param.Substring(0, 4) = 'UXTX' then Result := Result + [pt_extend_amount_Extended_Register];

    end;

    'V':
    begin
      i := param.IndexOf('.');
      if i > 0 then
      begin
        s := param.Substring(i + 1);
        case s of
          '8B': Result := Result + [pt_vreg_8B, pt_vreg_T_sizenot3, pt_vreg_B_1bit, pt_vreg_T];
          '16B': Result := Result + [pt_vreg_16B, pt_vreg_T_sizenot3, pt_vreg_B_1bit, pt_vreg_T];
          '4H': Result := Result + [pt_vreg_4H, pt_vreg_T_sizenot3, pt_vreg_T_sizenot3or0,
              pt_vreg_T, pt_vreg_T2];
          '8H': Result := Result + [pt_vreg_8H, pt_vreg_T_sizenot3, pt_vreg_T_sizenot3or0,
              pt_vreg_T, pt_vreg_T2, pt_vreg_t2_assume_q1];
          '2S': Result := Result + [pt_vreg_2S, pt_vreg_T_sizenot3, pt_vreg_T_sizenot3or0,
              pt_vreg_SD_2bit, pt_vreg_T, pt_vreg_T2];
          '4S': Result := Result + [pt_vreg_4S, pt_vreg_T_sizenot3, pt_vreg_T_sizenot3or0,
              pt_vreg_SD_2bit, pt_vreg_T, pt_vreg_T2, pt_vreg_t2_assume_q1];
          '1D': Result := Result + [pt_vreg_T, pt_vreg_T2];
          '2D': Result := Result + [pt_vreg_2D, pt_vreg_SD_2bit, pt_vreg_T, pt_vreg_T2,
              pt_vreg_t2_assume_q1];
          'B[': Result := Result + [pt_vreg_B_Index];
          'H[': Result := Result + [pt_vreg_H_Index, pt_vreg_h_hlm_index, pt_vreg_hs_hlm_index];
          'S[': Result := Result + [pt_vreg_S_Index, pt_vreg_s_hl_index,
              pt_vreg_sd_hl_index, pt_vreg_hs_hlm_index];
          'D[': Result := Result + [pt_vreg_D_Index, pt_vreg_d_h_index,
              pt_vreg_sd_hl_index, pt_vreg_D_Index1];
        end;
      end;
    end;
    'W':
    begin
      if TryStrToInt(param.Substring(1), li) then
        Result := Result + [pt_wreg2x, pt_wreg, pt_wreg_or_wsp, pt_indexwidthspecifier];
      if param = 'WSP' then Result := Result + [pt_wreg_or_wsp];
    end;
    'X': if TryStrToInt(param.Substring(1), li) then
        Result := Result + [pt_xreg2x, pt_xreg, pt_xreg_or_sp, pt_indexwidthspecifier];
    'Z': if param = 'ZVA' then Result := Result + [pt_sysop_dc];
  end;
end;

procedure t_arm64_instructionset.set_imm2_value(mask: dword; v: dword);
var
  i: integer;
  bitcount: integer;
begin
  bitcount := 0;
  for i := 0 to 31 do
  begin
    if (mask and (1 shl i)) <> 0 then
    begin
      opcode := opcode or (v shl bitcount);
      Inc(bitcount);
    end;
  end;

end;

function t_arm64_instructionset.parse_parameter_for_assembler(param: ta_parameters;
  ParamStr: string): boolean;
var
  s, s2, s3: string;
  qv, qv2: qword;
  v, v2: dword;
  sv: integer;

  i, j, k: integer;
  b: boolean;
begin
  Result := False;

  case param.ptype of
    pt_creg:
    begin
      s := ParamStr.Substring(1);
      v := StrToInt(s);
      if v > 15 then exit(False);

      opcode := opcode or (v shl param.offset);
    end;

    pt_xreg, pt_wreg, pt_breg, pt_hreg, pt_sreg, pt_dreg, pt_qreg:
    begin
      s := ParamStr.Substring(1);
      v := StrToInt(s);
      if v > 31 then exit(False);

      opcode := opcode or (v shl param.offset);
    end;

    pt_wreg_or_wsp:
    begin
      if ParamStr = 'WSP' then
        v := 31
      else
      begin
        s := ParamStr.Substring(1);
        v := StrToInt(s);
        if v > 31 then exit(False);
      end;

      opcode := opcode or (v shl param.offset);
    end;

    pt_xreg_or_sp:
    begin
      if ParamStr = 'SP' then
        v := 31
      else
      begin
        s := ParamStr.Substring(1);
        v := StrToInt(s);
        if v > 31 then exit(False);
      end;

      opcode := opcode or (v shl param.offset);
    end;

    pt_sdreg:
    begin
      s := ParamStr.Substring(1);
      v := StrToInt(s);
      if v > 31 then exit(False);
      opcode := opcode or (v shl param.offset);

      if ParamStr[1] = 'S' then
        opcode := opcode or (1 shl 22);

      if ParamStr[1] = 'D' then
        opcode := opcode or (2 shl 22);
    end;

    pt_hsreg:
    begin
      s := ParamStr.Substring(1);
      v := StrToInt(s);
      if v > 31 then exit(False);
      opcode := opcode or (v shl param.offset);

      if ParamStr[1] = 'H' then
        opcode := opcode or (1 shl 22);

      if ParamStr[1] = 'S' then
        opcode := opcode or (2 shl 22);
    end;

    pt_wreg2x, pt_xreg2x:
    begin
      s := ParamStr.Substring(1);
      v := StrToInt(s);
      if v > 31 then exit(False);

      opcode := opcode or (v shl param.offset);
      opcode := opcode or (v shl param.extra);
    end;

    pt_vreg_8B, pt_vreg_16B, pt_vreg_4H, pt_vreg_8H, pt_vreg_2S, pt_vreg_4S, pt_vreg_2D:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);
      if v > 31 then exit(False);

      opcode := opcode or (v shl param.offset);
    end;

    pt_vreg_B_Index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt(s);

      v2 := v2 and param.maxval;
      opcode := opcode or (v2 shl param.extra);
    end;

    pt_vreg_sd_hl_index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      case ParamStr[i + 2] of
        'S':
        begin
          opcode := opcode or (((v2 shr 1) and 1) shl 11);
          opcode := opcode or ((v2 and 1) shl 21);
        end;

        'D':
        begin
          opcode := opcode or (1 shl 22);
          opcode := opcode or ((v2 and 1) shl 11);
        end

        else
          exit;
      end;
    end;

    pt_vreg_hs_hlm_index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      case ParamStr[i + 2] of
        'H':
        begin
          opcode := opcode or (1 shl 22);

          opcode := opcode or ((v2 and 3) shl 20);
          opcode := opcode or (((v2 shr 2) and 1) shl 11);
        end;

        'S':
        begin
          opcode := opcode or (2 shl 22);

          opcode := opcode or ((v2 and 1) shl 21);
          opcode := opcode or (((v2 shr 1) and 1) shl 11);
        end

        else
          exit;
      end;
    end;

    pt_vreg_h_hlm_index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      if ParamStr[i + 2] <> 'H' then exit;

      opcode := opcode or (1 shl 22);

      opcode := opcode or ((v2 and 3) shl 20);
      opcode := opcode or (((v2 shr 2) and 1) shl 11);
    end;

    pt_vreg_s_hl_index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      if ParamStr[i + 2] <> 'S' then exit;

      opcode := opcode or (2 shl 22);

      opcode := opcode or ((v2 and 1) shl 21);
      opcode := opcode or (((v2 shr 1) and 1) shl 11);
    end;

    pt_vreg_d_h_index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      if ParamStr[i + 2] <> 'D' then exit;
      opcode := opcode or (1 shl 22);
      opcode := opcode or ((v2 and 1) shl 11);
    end;

    pt_vreg_H_Index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      v2 := v2 and param.maxval;

      if ParamStr[i + 2] <> 'H' then exit;

      opcode := opcode or (v2 shl param.extra);
    end;

    pt_vreg_S_Index:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      v2 := v2 and param.maxval;

      if ParamStr[i + 2] <> 'S' then exit;

      opcode := opcode or (v2 shl param.extra);
    end;

    pt_vreg_D_Index, pt_vreg_D_Index1:
    begin
      if ParamStr[1] <> 'V' then exit;
      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      j := ParamStr.indexof('[');
      k := ParamStr.indexof(']');

      if (j = -1) or (k = -1) then exit;

      s := ParamStr.Substring(j + 1, k - j - 1);
      v2 := StrToInt('$' + s);

      v2 := v2 and param.maxval;

      if (param.ptype = pt_vreg_D_Index1) and (v2 <> 1) then exit;

      if ParamStr[i + 2] <> 'D' then exit;

      opcode := opcode or (v2 shl param.extra);
    end;

    pt_label:
    begin
      if ParamStr[1] = '#' then ParamStr := ParamStr.Substring(1);

      {$ifdef armdev}
      qv:=StrToInt64('$'+paramstr);
{$else}
      qv := symhandler.get_address_from_name(ParamStr);
      {$endif}

      if syntaxcheck then qv := address and $fffffffff0;

      outputdebugstring(PChar(format('assembling pt_label.  origin=%.8x target destination=%.8x',
        [address, qv])));
      qv := qv - address;

      outputdebugstring(PChar(format('offset=%x abs offset=%x', [qv, abs(int64(qv))])));

      if address and %11 > 0 then exit;

      if abs(int64(qv)) > param.maxval then exit;

      qv := qv shr 2;
      qv2 := qv and param.maxval;

      opcode := opcode or (qv2 shl param.offset);
    end;

    pt_addrlabel:
    begin
      {$ifdef armdev}
      qv:=StrToInt64('$'+paramstr);
{$else}
      qv := symhandler.get_address_from_name(ParamStr);
      {$endif}
      if syntaxcheck then qv := address and $fffffffff0;

      if param.extra = 0 then
      begin

        if abs(int64(qv) - int64(address)) > $7ffff then exit;
        qv := qv - address;
        qv := qv shr 2;

        opcode := opcode or ((qv and 3) shl 29);
        qv := qv shr 2;
        opcode := opcode or (qv shl 5);
      end
      else
      begin
        qv2 := address;
        qv2 := qv2 and QWORD($fffffffffffff000);

        if (qv and $fff) <> 0 then exit;
        if abs(int64(qv) - int64(qv2)) > $7ffff000 then exit;

        qv := qv - qv2;
        qv := qv shr 12;

        opcode := opcode or ((qv and 3) shl 29);
        qv := qv shr 2;
        opcode := opcode or (qv shl 5);
      end;
    end;

    pt_pstatefield_SP: if ParamStr <> 'SPSEL' then exit;
    pt_pstatefield_daif_set: if ParamStr <> 'DAIFSET' then exit;
    pt_pstatefield_daif_clr: if ParamStr <> 'DAIFCLR' then exit;

    pt_barrier_option:
    begin
      v := 0;
      case ParamStr of
        'OSHLD': v := 1;
        'OSHST': v := 2;
        'OSH': v := 3;
        'NSHLD': v := 5;
        'NSHST': v := 6;
        'NSH': v := 7;
        'ISHLD': v := 9;
        'ISHST': v := 10;
        'ISH': v := 11;
        'LD': v := 13;
        'ST': v := 14;
        'SY': v := 15;
        else
        begin
          if ParamStr[1] = '#' then
          begin
            s := ParamStr.Substring(1);
            v := StrToInt('$' + s);
          end else
            exit;
        end;

          v := v and param.maxval;

          opcode := opcode or (v shl param.offset);
      end;

    end;

    pt_imm_1shlval:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      v := v and param.maxval;
      opcode := opcode or (v shl param.offset);
    end;

    pt_imm_val0_0, pt_imm_val0, pt_imm_val1, pt_imm_val2, pt_imm_val4, pt_imm_val8: ;

    pt_imm_mul4:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      if s.Substring(0, 1) = '-' then
      begin
        s := s.Substring(1);
        sv := -StrToInt('$' + s);
        b := True;
      end
      else
      begin
        sv := StrToInt('$' + s);
        b := False;
      end;

      if (sv mod 4) <> 0 then exit;

      sv := sv div 4;

      if b then
      begin
        if (-sv and (not param.maxval)) <> 0 then exit;
      end
      else
      begin
        if sv and (not param.maxval) <> 0 then exit;
      end;

      sv := sv and param.maxval;
      opcode := opcode or (sv shl param.offset);
    end;

    pt_imm_mul8:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      if s.Substring(0, 1) = '-' then
      begin
        s := s.Substring(1);
        sv := -StrToInt('$' + s);
        b := True;
      end
      else
      begin
        sv := StrToInt('$' + s);
        b := False;
      end;

      if (sv mod 8) <> 0 then exit;

      sv := sv div 8;

      if b then
      begin
        if (-sv and (not param.maxval)) <> 0 then exit;
      end
      else
      begin
        if sv and (not param.maxval) <> 0 then exit;
      end;

      sv := sv and param.maxval;
      opcode := opcode or (sv shl param.offset);
    end;

    pt_imm_mul16:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      if s.Substring(0, 1) = '-' then
      begin
        s := s.Substring(1);
        sv := -StrToInt('$' + s);
        b := True;
      end
      else
      begin
        sv := StrToInt('$' + s);
        b := False;
      end;

      if (sv mod 16) <> 0 then exit;

      sv := sv div 16;

      if b then
      begin
        if (-sv and (not param.maxval)) <> 0 then exit;
      end
      else
      begin
        if sv and (not param.maxval) <> 0 then exit;
      end;

      sv := sv and param.maxval;
      opcode := opcode or (sv shl param.offset);
    end;

    pt_imm32or64:
    begin
      if ParamStr = '#20' then v := 32
      else if ParamStr = '#40' then v := 64
      else
        exit;

      opcode := opcode or (v shl param.offset);
    end;

    pt_imm2, pt_imm2_8:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      set_imm2_value(param.offset, v);
    end;

    pt_immminx:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      v := param.extra - v;
      v := v and param.maxval;
      opcode := opcode or (v shl param.offset);
    end;

    pt_xminimm:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      v := v - param.extra;
      v := v and param.maxval;
      opcode := opcode or (v shl param.offset);
    end;

    pt_imm:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      if (param.maxval <> 0) and (v > param.maxval) then exit;

      opcode := opcode or (v shl param.offset);
    end;

    pt_simm:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);

      i := highestbit(param.maxval);
      ;

      v2 := v shr (i + 1);
      if (v2 <> 0) and (v2 <> ones(64 - i)) then exit;

      opcode := opcode or (v shl param.offset);
    end;

    pt_pimm:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      if param.extra = 0 then exit;

      if (v mod param.extra) <> 0 then exit;

      v := v div param.extra;
      if (v and (not param.maxval)) <> 0 then exit;

      opcode := opcode or (v shl param.offset);
    end;

    pt_fpimm8:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := float_to_fp8(StrToFloat(s));
      opcode := opcode or (v shl param.offset);
    end;

    pt_scale:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      v := v - 64;
      opcode := opcode or (v shl param.offset);
    end;

    pt_imm_bitmask:
    begin
      exit;
    end;

    pt_prfop:
    begin
      case ParamStr of
        'PLDL1KEEP': v := %00000;
        'PLDL1STRM': v := %00001;
        'PLDL2KEEP': v := %00010;
        'PLDL2STRM': v := %00011;
        'PLDL3KEEP': v := %00100;
        'PLDL3STRM': v := %00101;
        'PLIL1KEEP': v := %01000;
        'PLIL1STRM': v := %01001;
        'PLIL2KEEP': v := %01010;
        'PLIL2STRM': v := %01011;
        'PLIL3KEEP': v := %01100;
        'PLIL3STRM': v := %01101;
        'PSTL1KEEP': v := %10000;
        'PSTL1STRM': v := %10001;
        'PSTL2KEEP': v := %10010;
        'PSTL2STRM': v := %10011;
        'PSTL3KEEP': v := %10100;
        'PSTL3STRM': v := %10101;
        else
          v := StrToInt('$' + ParamStr);
      end;
      opcode := opcode or (v shl param.offset);
    end;

    pt_sysop_at:
    begin
      case ParamStr of
        'S1E1R': v := %00001111000000;
        'S1E2R': v := %10001111000000;
        'S1E3R': v := %11001111000000;
        'S1E1W': v := %00001111000001;
        'S1E2W': v := %10001111000001;
        'S1E3W': v := %11001111000001;
        'S1E0R': v := %00001111000010;
        'S1E0W': v := %00001111000011;
        'S12E1R': v := %10001111000100;
        'S12E1W': v := %10001111000101;
        'S12E0R': v := %10001111000110;
        'S12E0W': v := %10001111000111;
        else
          v := StrToInt('$' + ParamStr);
      end;
      opcode := opcode or (v shl param.offset);
    end;

    pt_sysop_dc:
    begin
      case ParamStr of
        'ZVA': v := %01101110100001;
        'IVAC': v := %00001110110001;
        'ISW': v := %00001110110010;
        'CVAC': v := %01101111010001;
        'CSW': v := %00001111010010;
        'CVAU': v := %01101111011001;
        'CIVAC': v := %01101111110001;
        'CISW': v := %00001111110010;
        else
          v := StrToInt('$' + ParamStr);
      end;
      opcode := opcode or (v shl param.offset);
    end;

    pt_sysop_ic:
    begin
      case ParamStr of
        'IALLUIS': v := %00001110001000;
        'IALLU': v := %00001110101000;
        'IVAU': v := %01101110101001;
        else
          v := StrToInt('$' + ParamStr);
      end;
      opcode := opcode or (v shl param.offset);
    end;

    pt_sysop_tlbi:
    begin
      case ParamStr of
        'IPAS2E1IS': v := %10010000000001;
        'IPAS2LE1IS': v := %10010000000101;
        'VMALLE1IS': v := %00010000011000;
        'ALLE2IS': v := %10010000011000;
        'ALLE3IS': v := %11010000011000;
        'VAE1IS': v := %00010000011001;
        'VAE2IS': v := %10010000011001;
        'VAE3IS': v := %11010000011001;
        'ASIDE1IS': v := %00010000011010;
        'VAAE1IS': v := %00010000011011;
        'ALLE1IS': v := %10010000011100;
        'VALE1IS': v := %00010000011101;
        'VALE2IS': v := %10010000011101;
        'VALE3IS': v := %11010000011101;
        'VMALLS12E1IS': v := %10010000011110;
        'VAALE1IS': v := %00010000011111;
        'IPAS2E1': v := %10010000100001;
        'IPAS2LE1': v := %10010000100101;
        'VMALLE1': v := %00010000111000;
        'ALLE2': v := %10010000111000;
        'ALLE3': v := %11010000111000;
        'VAE1': v := %00010000111001;
        'VAE2': v := %10010000111001;
        'VAE3': v := %11010000111001;
        'ASIDE1': v := %00010000111010;
        'VAAE1': v := %00010000111011;
        'ALLE1': v := %10010000111100;
        'VALE1': v := %00010000111101;
        'VALE2': v := %10010000111101;
        'VALE3': v := %11010000111101;
        'VMALLS12E1': v := %10010000111110;
        'VAALE1': v := %00010000111111;
        else
          v := StrToInt('$' + ParamStr);

      end;

      opcode := opcode or (v shl param.offset);
    end;

    pt_systemreg:
    begin
      if ParamStr[1] <> '#' then exit;
      s := ParamStr.Substring(1);
      v := StrToInt('$' + s);
      opcode := opcode or (v shl param.offset);
    end;

    pt_vreg_T_sizenot3or0:
    begin
      if ParamStr[1] <> 'V' then exit;

      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      s := ParamStr.Substring(i + 1);
      i := get_vector_size_from_string(s);
      if i = -1 then exit;

      if (i and 3) in [0, 3] then exit;

      opcode := opcode or (((i shr 3) and 1) shl 30);
      opcode := opcode or ((i and 3) shl 22);
    end;

    pt_vreg_T_sizenot3:
    begin
      if ParamStr[1] <> 'V' then exit;

      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      s := ParamStr.Substring(i + 1);
      i := get_vector_size_from_string(s);
      if i = -1 then exit;

      if (i and 3) = 3 then exit;

      opcode := opcode or (((i shr 3) and 1) shl 30);
      opcode := opcode or ((i and 3) shl 22);
    end;

    pt_vreg_B_1bit:
    begin
      if ParamStr[1] <> 'V' then exit;

      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);
      s := ParamStr.Substring(i + 1);

      if not ((s = '8B') or (s = '16B')) then exit;

      if s = '16B' then
        opcode := opcode or (1 shl 30);
    end;

    pt_vreg_SD_2bit:
    begin
      if ParamStr[1] <> 'V' then exit;

      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);
      s := ParamStr.Substring(i + 1);

      case s of
        '2S': ;
        '4S': opcode := opcode or (1 shl 22);
        '2D': opcode := opcode or (1 shl 22) or (1 shl 30);
      end;
    end;

    pt_vreg_T:
    begin
      if ParamStr[1] <> 'V' then exit;

      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      s := ParamStr.Substring(i + 1);
      i := get_vector_size_from_string(s);
      if i = -1 then exit;

      opcode := opcode or (((i shr 3) and 1) shl 30);
      opcode := opcode or ((i and 3) shl 22);
    end;

    pt_vreg_T2:
    begin
      if ParamStr[1] <> 'V' then exit;

      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      s := ParamStr.Substring(i + 1);
      i := get_vector_size2_from_string(s);
      if i = -1 then exit;

      opcode := opcode or (((i shr 3) and 1) shl 30);
      opcode := opcode or ((i and 3) shl 22);
    end;

    pt_vreg_t2_assume_q1:
    begin
      if ParamStr[1] <> 'V' then exit;

      i := ParamStr.IndexOf('.');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);
      v := StrToInt(s);

      opcode := opcode or (v shl param.offset);

      s := ParamStr.Substring(i + 1);
      i := get_vector_size2_from_string(s);
      if i = -1 then exit;

      opcode := opcode or ((i and 3) shl 22);
    end;

    pt_reglist_vector_specificsize:
    begin
      if ParamStr[1] <> '{' then exit;
      i := ParamStr.IndexOf('}');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);

      i := s.IndexOf('-');
      if i = -1 then exit;

      s2 := trim(s.Substring(i + 1));
      s := trim(s.Substring(0, i));

      if s[1] <> 'V' then exit;
      if s2[1] <> 'V' then exit;

      i := s.IndexOf('.');
      if i = -1 then exit;

      s3 := s.Substring(1, i - 1);
      v := StrToInt(s3);
      opcode := opcode or (v shl param.offset);

      j := s2.indexof('.');
      if j = -1 then exit;
      s3 := s2.Substring(1, j - 1);
      v2 := StrToInt(s3);

      if param.maxval <> (v2 - v) then exit;

      s3 := s.Substring(i + 1);
      if s3 <> s2.Substring(j) then exit;

      i := get_vector_size_from_string(s3);
      if param.extra <> i then exit;
    end;

    pt_reglist_vector:
    begin
      if ParamStr[1] <> '{' then exit;
      i := ParamStr.IndexOf('}');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);

      i := s.IndexOf('-');
      if i = -1 then exit;

      s2 := trim(s.Substring(i + 1));
      s := trim(s.Substring(0, i));

      if s[1] <> 'V' then exit;
      if s2[1] <> 'V' then exit;

      i := s.IndexOf('.');
      if i = -1 then exit;

      s3 := s.Substring(1, i - 1);
      v := StrToInt(s3);
      opcode := opcode or (v shl param.offset);

      j := s2.indexof('.');
      if j = -1 then exit;
      s3 := s2.Substring(1, j - 1);
      v2 := StrToInt(s3);

      if param.maxval <> (v2 - v) then exit;

      s3 := s.Substring(i + 1);
      if s3 <> s2.Substring(j) then exit;

      i := get_vector_size_from_string(s3);
      set_imm2_value(param.extra, i);

    end;

    pt_reglist_vectorsingle:
    begin
      if ParamStr[1] <> '{' then exit;
      i := ParamStr.IndexOf('}');
      if i = -1 then exit;

      s := ParamStr.Substring(1, i - 1);

      i := s.IndexOf('-');
      if i <> -1 then
      begin
        s2 := trim(s.Substring(i + 1));
        s := trim(s.Substring(0, i));

        if s[1] <> 'V' then exit;
        if s2[1] <> 'V' then exit;

        i := s.IndexOf('.');
        if i = -1 then exit;

        s3 := s.Substring(1, i - 1);
        v := StrToInt(s3);
        opcode := opcode or (v shl param.offset);

        j := s2.indexof('.');
        if j = -1 then exit;
        s3 := s2.Substring(1, j - 1);
        v2 := StrToInt(s3);

        if param.maxval <> (v2 - v) then exit;

        s3 := s.Substring(i + 1);
        if s3 <> s2.Substring(j) then exit;
      end
      else
      begin
        if param.maxval <> 0 then exit;
        i := s.IndexOf('.');
        if i = -1 then exit;

        s3 := s.Substring(i + 1);
      end;

      if Ord(s3[1]) <> ((param.extra shr 32) and $ff) then exit;

      i := s3.IndexOf('[');
      j := s3.indexof(']');
      if (i = -1) or (j = -1) then exit;

      s := s3.Substring(i, j - i);
      v2 := StrToInt('$' + s);
      set_imm2_value(dword(param.extra), v2);
    end;

    pt_indexwidthspecifier:
    begin
      s := ParamStr.Substring(1);
      v := StrToInt(s);
      if v > 31 then exit(False);

      if ParamStr[1] = 'X' then opcode := opcode or (%11 shl param.offset);
      opcode := opcode or (v shl param.extra);
    end;

    pt_extend_amount:
    begin
      i := ParamStr.IndexOf(' ');
      if i = -1 then
        s := ParamStr
      else
        s := ParamStr.Substring(0, i);

      s := trim(s);
      v := %011;
      case s of
        'UXTW': v := %010;
        'LSL': v := %011;
        'SXTW': v := %110;
        'SXTX': v := %111;
      end;
      opcode := opcode or (v shl param.offset);

      v := 0;
      if i <> -1 then
      begin
        s := ParamStr.Substring(i + 1);
        if s[1] <> '#' then exit;

        s := s.Substring(1);
        v := StrToInt('$' + s);
        if v <> param.maxval then exit;
        opcode := opcode or (1 shl param.extra);
      end;

    end;

    pt_extend_amount_Extended_Register:
    begin
      i := ParamStr.IndexOf(' ');
      if i = -1 then
        s := ParamStr
      else
        s := ParamStr.Substring(0, i);

      s := trim(s);
      case s of
        'UXTB': v := %000;
        'UXTH': v := %001;
        'LSL':
        begin
          if not ((opcode and %11111 = %11111) or (opcode and %1111100000 = %1111100000)) then exit;
          if (opcode and (1 shl 31)) = 1 then
            v := %011
          else
            v := %010;
        end;
        'UXTW': v := %010;
        'UXTX': v := %011;
        'SXTB': v := %100;
        'SXTH': v := %101;
        'SXTW': v := %110;
        'SXTX': v := %111;
      end;

      v := 0;
      if i <> -1 then
      begin
        s2 := ParamStr.Substring(i + 1);
        if s2[1] <> '#' then exit;
        s2 := s2.Substring(1);
        v := StrToInt('$' + s2);
      end;

      opcode := opcode or (v shl param.extra);
    end;

    pt_lsl_specific: if ParamStr <> 'LSL #' + inttohex(param.extra, 1) then exit;

    pt_msl_specific: if ParamStr <> 'MSL #' + inttohex(param.extra, 1) then exit;

    pt_lsl0or12:
    begin
      if not ((ParamStr = 'LSL #0') or (ParamStr = 'LSL #C')) then exit;

      if ParamStr = 'LSL #C' then
        opcode := opcode or (1 shl param.offset);
    end;

    pt_lsldiv16:
    begin
      if not ParamStr.StartsWith('LSL #') then exit;
      s := ParamStr.Substring(5);
      v := StrToInt('$' + s);
      if (v mod 16) > 0 then exit;

      v := v div 16;

      opcode := opcode or (v shl param.offset);
    end;

    pt_shift16:
    begin
      i := ParamStr.IndexOf(' ');
      s := ParamStr.Substring(0, i);
      s2 := ParamStr.Substring(i + 1);

      case s of
        'LSL': v := 0;
        'LSR': v := 1;
        'ASR': v := 2;
        else
          exit;
      end;

      if s2[1] <> '#' then exit;
      s2 := s2.Substring(1);
      v2 := StrToInt('$' + s2);
      if v2 > param.maxval then exit;

      opcode := opcode or (v shl param.offset);
      opcode := opcode or (v2 shl param.extra);
    end;

    pt_cond:
    begin
      b := False;
      for i := 0 to length(arm_conditions) - 1 do
      begin
        if ParamStr = arm_conditions[i] then
        begin
          opcode := opcode or (i shl param.offset);
          b := True;
        end;
      end;
      if not b then exit;
    end;
  end;

  Result := True;
end;

function t_arm64_instructionset.assemble(_address: ptruint; instruction: string): dword;
var
  opcode_string, parameterstring: string;
  parameterstringsplit: array of string;
  i: integer;
  listindex: integer;
  selectedopcode: p_opcode;
  parameters: array of record
    str: string;
    possibletypes: t_arm64_parameter_types;
    index: integer;
    end;
  inindex: boolean;

  preindexed: boolean;

  match: boolean;
begin
  init_arm64_support;

  syntaxcheck := _address = 0;

  if syntaxcheck then
    outputdebugstring(PChar('Syntaxcheck: Assembling ARM64 instruction ' +
      instruction + ' at ' + inttohex(_address, 8)))
  else
    outputdebugstring(PChar('Assembling ARM64 instruction ' + instruction + ' at ' +
      inttohex(_address, 8)));
  Result := 0;
  parameters := [];

  i := pos(' ', instruction);
  if i > 0 then
  begin
    opcode_string := copy(instruction, 1, i - 1);
    parameterstring := trim(copy(instruction, i + 1));
  end
  else
  begin
    opcode_string := instruction;
    parameterstring := '';
  end;

  if pos(',', parameterstring) > 0 then
  begin
    parameterstringsplit := parameterstring.Split([',']);
    setlength(parameters, length(parameterstringsplit));
  end
  else
  begin
    if length(trim(parameterstring)) = 0 then
    begin
      parameterstringsplit := [];
      setlength(parameters, 0);
    end
    else
    begin
      parameterstringsplit := [parameterstring];
      setlength(parameters, 1);
    end;
  end;

  preindexed := False;
  inindex := False;

  self.address := _address;

  for i := 0 to length(parameterstringsplit) - 1 do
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
      inindex := True;
    end;

    if parameters[i].str.EndsWith(']!') then
    begin
      parameters[i].str := copy(parameters[i].str, 1, length(parameters[i].str) - 2);
      inindex := False;
      preindexed := True;
    end;

    if parameters[i].str.EndsWith(']') then
    begin
      parameters[i].str := copy(parameters[i].str, 1, length(parameters[i].str) - 1);
      inindex := False;
    end;

    parameters[i].possibletypes := guess_types(parameters[i].str);
  end;

  listindex := arm_instructions_assembler_list.Find(opcode_string);
  if listindex = -1 then exit;

  while (listindex > 0) and (uppercase(arm_instructions_assembler_list.List[listindex - 1]^.Key) =
      uppercase(opcode_string)) do
    Dec(listindex);

  while (listindex < arm_instructions_assembler_list.Count) and
    (uppercase(arm_instructions_assembler_list.List[listindex]^.Key) = uppercase(opcode_string)) do
  begin
    selectedopcode := p_opcode(arm_instructions_assembler_list.List[listindex]^.Data);

    {$ifdef armdev}
    debug_output_opcode(selectedopcode);
{$endif}

    if length(parameters) > length(selectedopcode^.params) then
    begin
      Inc(listindex);
      continue;
    end;

    match := True;
    for i := 0 to length(selectedopcode^.params) - 1 do
    begin
      if i < length(parameters) then
      begin
        if (not (selectedopcode^.params[i].ptype in parameters[i].possibletypes)) or
          ((parameters[i].index <> 0) and (selectedopcode^.params[i].index = ind_no)) or
          ((parameters[i].index = 0) and (selectedopcode^.params[i].index <> ind_no)) or
          ((selectedopcode^.params[i].index in [ind_singleexp, ind_stopexp]) and
          (not preindexed)) or ((selectedopcode^.params[i].index in [ind_single, ind_stop]) and
          (preindexed)) then
        begin
          match := False;
          break;
        end;
      end
      else if (not selectedopcode^.params[i].optional) then
      begin
        match := False;
        break;
      end;
    end;

    if match then
    begin
      opcode := selectedopcode^.Value;

      for i := 0 to length(parameters) - 1 do
      begin
        try
          if not parse_parameter_for_assembler(selectedopcode^.params[i], parameters[i].str) then
          begin
            match := False;
            break;
          end;
        except
          match := False;
          break;
        end;
      end;

    end;

    if match then
    begin
      Result := opcode;
      exit;
    end;

    Inc(listindex);
  end;

  raise e_invalid_instruction.Create('Invalid instruction');
end;

{$ifdef armdev}
procedure get_arm_instructions_assembler_list_debug(r: tstrings);
var i,j: integer;
  x: string;

  d: t_arm64_instructionset;
begin
  d.init_arm64_support;

  for i:=0 to arm_instructions_assembler_list.Count-1 do
  begin
    x:='';
    for j:=0 to length(p_opcode(arm_instructions_assembler_list.List[i]^.Data)^.params)-1 do
    begin
      if p_opcode(arm_instructions_assembler_list.List[i]^.Data)^.params[j].optional then
        x:='(has optional field)';
    end;
    r.add(inttostr(i)+'='+arm_instructions_assembler_list.List[i]^.Key+' - '+inttohex(ptruint(arm_instructions_assembler_list.List[i]^.Data),8)+'  '+x);
  end;

  r.add('');
  i:=arm_instructions_assembler_list.Find('MSR');
  r.add('MSR is at index '+inttostr(i));
  i:=arm_instructions_assembler_list.Find('CBZ');
  r.add('CBZ is at index '+inttostr(i));

  i:=arm_instructions_assembler_list.Find('DUP');
  r.add('DUP is at index '+inttostr(i));

end;
{$endif}

procedure fill_arm_instructions_assembler_list_with_opcode_array(const list: t_opcode_array);
var
  i: integer;
begin
  for i := length(list) - 1 downto 0 do
  begin
    if list[i].use = iu_disassembler then continue;

    arm_instructions_assembler_list.Add(list[i].mnemonic, @list[i]);
  end;
end;

procedure initialize_arm_instructions_assembler_list;
begin
  arm_instructions_assembler_list := TStringHashList.Create(False);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_compare_and_branch);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_system);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_sys_alts);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_conditional_branch_imm);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_exception_gen);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_test_and_branch_imm);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_unconditional_branch_imm);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_unconditional_branch_reg);

  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_load_store_exlusive);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_load_register_literal);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_no_allocate_pair_offset);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_pair_post_indexed);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_load_store_register_pair_offset);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_pair_pre_indexed);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_unscaled_immediate);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_immediate_post_indexed);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_unprivileged);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_immediate_pre_indexed);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_register_offset);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_load_store_register_unsigned_immediate);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_load_store_multiple_structures);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_load_store_multiple_structures_post_indexed);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_load_store_single_structure);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_load_store_single_structure_post_indexed);

  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_pc_rel_addressing);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_add_subtract_imm);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_logical_imm);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_move_wide_imm);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_bit_field);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_extract);

  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_logical_shifted_register);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_add_subtract_shifted_register);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_add_subtract_extended_register);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_add_subtract_with_carry);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_conditional_compare_register);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_conditional_compare_immediate);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_condional_select);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_data_processing3_source);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_data_processing2_source);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_data_processing1_source);

  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_fixed_point_conversions);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_conditional_compare);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_data_processing2_source);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_conditional_select);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_immediate);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_floating_point_compare);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_data_processing1_source);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_integer_conversions);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_floating_point_data_processing3_source);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_three_same);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_three_different);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_two_reg_misc);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_across_lanes);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_copy);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_vector_x_indexed_element);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_modified_immediate);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_shift_by_immediate);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simdtbltbx);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simdzipunztrn);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simdext);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_scalar_three_same);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_scalar_three_different);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_scalar_two_reg_misc);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_scalar_pairwise);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_adv_simd_scalar_copy);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_scalar_x_indexed_element);
  fill_arm_instructions_assembler_list_with_opcode_array(
    arm_instructions_adv_simd_scalar_shift_by_immediate);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_crypto_aes);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_crypto_three_reg_sha);
  fill_arm_instructions_assembler_list_with_opcode_array(arm_instructions_crypto_two_reg_sha);

  tlbilist := TStringHashList.Create(False);
  tlbilist.Add('IPAS2E1IS', pointer(%10010000000001));
  tlbilist.Add('IPAS2LE1IS', pointer(%10010000000101));

  tlbilist.Add('VMALLE1IS', pointer(%00010000011000));
  tlbilist.Add('ALLE2IS', pointer(%10010000011000));
  tlbilist.Add('ALLE3IS', pointer(%11010000011000));
  tlbilist.Add('VAE1IS', pointer(%00010000011001));
  tlbilist.Add('VAE2IS', pointer(%10010000011001));
  tlbilist.Add('VAE3IS', pointer(%11010000011001));
  tlbilist.Add('ASIDE1IS', pointer(%00010000011010));
  tlbilist.Add('VAAE1IS', pointer(%00010000011011));
  tlbilist.Add('ALLE1IS', pointer(%10010000011100));
  tlbilist.Add('VALE1IS', pointer(%00010000011101));
  tlbilist.Add('VALE2IS', pointer(%10010000011101));
  tlbilist.Add('VALE3IS', pointer(%11010000011101));
  tlbilist.Add('VMALLS12E1IS', pointer(%10010000011110));
  tlbilist.Add('VAALE1IS', pointer(%00010000011111));
  tlbilist.Add('IPAS2E1', pointer(%10010000100001));
  tlbilist.Add('IPAS2LE1', pointer(%10010000100101));
  tlbilist.Add('VMALLE1', pointer(%00010000111000));
  tlbilist.Add('ALLE2', pointer(%10010000111000));
  tlbilist.Add('ALLE3', pointer(%11010000111000));
  tlbilist.Add('VAE1', pointer(%00010000111001));
  tlbilist.Add('VAE2', pointer(%10010000111001));
  tlbilist.Add('VAE3', pointer(%11010000111001));
  tlbilist.Add('ASIDE1', pointer(%00010000111010));
  tlbilist.Add('VAAE1', pointer(%00010000111011));
  tlbilist.Add('ALLE1', pointer(%10010000111100));
  tlbilist.Add('VALE1', pointer(%00010000111101));
  tlbilist.Add('VALE2', pointer(%10010000111101));
  tlbilist.Add('VALE3', pointer(%11010000111101));
  tlbilist.Add('VMALLS12E1', pointer(%10010000111110));
  tlbilist.Add('VAALE1', pointer(%00010000111111));

end;

procedure t_arm64_instructionset.init_arm64_support;
const
  initialized: boolean = False;
begin
  if not initialized then
  begin
    initialize_arm_instructions_assembler_list;
    initialized := True;
  end;
end;

end.
