
unit Assemblerunit;

{$MODE Delphi}

interface

{$ifdef jni}
uses  sysutils, ProcessHandlerUnit;
{$else}

uses
  Dialogs, LCLIntf, SysUtils{$ifdef windows},imagehlp{$endif}, ProcessHandlerUnit, vextypedef;
  {$endif}

const
  opcode_count = 1917 + 14;

type
  e_assembler_exception = class(Exception);
  e_assembler_exception_offset_too_big = class(e_assembler_exception);

type
  tceaa_token_type = (
    tt_invalidtoken, tt_register8_bit, tt_register16_bit, tt_register32_bit,
    tt_register64_bit, tt_register8_bit_with_prefix,
    tt_register_mm, tt_register_xmm, tt_register_ymm, tt_register_st, tt_register_sreg,
    tt_register_cr, tt_register_dr, tt_memory_location, tt_memory_location8,
    tt_memory_location16, tt_memory_location32, tt_memory_location64,
    tt_memory_location80, tt_memory_location128, tt_memory_location256, ttValue);

type
  Textraopcode = (eo_none,
    eo_reg0, eo_reg1, eo_reg2, eo_reg3, eo_reg4, eo_reg5, eo_reg6, eo_reg7,
    eo_reg,
    eo_cb, eo_cw, eo_cd, eo_cp,
    eo_ib, eo_iw, eo_id,
    eo_prb, eo_prw, eo_prd,
    eo_pi);

type
  tparam = (par_noparam,

    par_1,
    par_3,
    par_al,
    par_ax,
    par_eax,
    par_cl,
    par_dx,
    par_cs,
    par_ds,
    par_es,
    par_ss,
    par_fs,
    par_gs,

    par_r8,
    par_r16,
    par_r32,
    par_r64,
    par_mm,
    par_xmm,
    par_ymm,
    par_st,
    par_st0,
    par_sreg,
    par_cr,
    par_dr,

    par_m8,
    par_m16,
    par_m32,
    par_m64,
    par_m80,
    par_m128,
    par_m256,
    par_moffs8,
    par_moffs16,
    par_moffs32,

    par_rm8,
    par_rm16,
    par_rm32,
    par_r32_m8,
    par_r32_m16,
    par_mm_m32,
    par_mm_m64,
    par_xmm_m8,
    par_xmm_m16,
    par_xmm_m32,
    par_xmm_m64,
    par_xmm_m128,
    par_ymm_m256,
    par_vm32x,
    par_vm32y,
    par_vm64x,
    par_vm64y,

    par_imm8,
    par_imm16,
    par_imm32,

    par_rel8,
    par_rel16,
    par_rel32);

type
  tvex_opcode_extention = (oe_none = 0, oe_66 = 1, oe_F3 = 2, oe_F2 = 3);
  tvex_leadingopcode = (lo_none = 0, lo_0F = 1, lo_0F_38 = 2, lo_0F_3A = 3);
  t_param_encoding = (enc_notimplemented = 0, enc_RM, enc_MR, enc_RVM, enc_RVMI);

type
  topcode = record
    mnemonic: string;
    opcode1, opcode2: textraopcode;
    paramtype1, paramtype2, paramtype3, paramtype4: tparam;
    bytes: byte;
    bt1, bt2, bt3, bt4: byte;
    signed: boolean;
    W0: boolean;
    W1: boolean;
    invalidin64bit: boolean;
    invalidin32bit: boolean;
    can_do_address_switch: boolean;
    defaulttype: boolean;
    hasvex: boolean;
    vex_l: byte;
    vex_opcode_extension: tvex_opcode_extention;
    vex_leading_opcode: tvex_leadingopcode;
    vex_extra_param: integer;
    vex_sib: boolean;
    continue_searching_when_offset_too_big: boolean;

  end;

  {$warn 3175 off}
  {$warn 3177 off}

const
  opcodes: array [1..opcode_count] of topcode = (
    (mnemonic: 'AAA'; opcode1: eo_none; opcode2: eo_none; paramtype1: par_noparam;
    paramtype2: par_noparam; paramtype3: par_noparam; bytes: 1; bt1: $37; bt2: 0; bt3: 0),
    (mnemonic: 'AAD'; opcode1: eo_none; opcode2: eo_none; paramtype1: par_noparam;
    paramtype2: par_noparam; paramtype3: par_noparam; bytes: 2; bt1: $d5; bt2: $0a; bt3: 0),
    (mnemonic: 'AAD'; opcode1: eo_ib; opcode2: eo_none; paramtype1: par_imm8;
    paramtype2: par_noparam; paramtype3: par_noparam; bytes: 1; bt1: $d5; bt2: 0; bt3: 0),
    (mnemonic: 'AAM'; opcode1: eo_none; paramtype1: par_noparam; bytes: 2; bt1: $d4; bt2: $0a),
    (mnemonic: 'AAM'; opcode1: eo_ib; paramtype1: par_imm8; bytes: 1; bt1: $d4),
    (mnemonic: 'AAS'; opcode1: eo_none; paramtype1: par_noparam; bytes: 1; bt1: $3F; invalidin64bit: True),
    (mnemonic: 'ADC'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $14),
    (mnemonic: 'ADC'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $15),
    (mnemonic: 'ADC'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $15),
    (mnemonic: 'ADC'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $80),
    (mnemonic: 'ADC'; opcode1: eo_reg2; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $81),
    (mnemonic: 'ADC'; opcode1: eo_reg2; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'ADC'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'ADC'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),
    (mnemonic: 'ADC'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $10),
    (mnemonic: 'ADC'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $11),
    (mnemonic: 'ADC'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $11),
    (mnemonic: 'ADC'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $12),
    (mnemonic: 'ADC'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $13),
    (mnemonic: 'ADC'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $13),
    (mnemonic: 'ADCX'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 4;
    bt1: $66; bt2: $0f; bt3: $38; bt4: $f6),

    (mnemonic: 'ADD'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $04),
    (mnemonic: 'ADD'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $05),
    (mnemonic: 'ADD'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $05),
    (mnemonic: 'ADD'; opcode1: eo_reg0; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $80),
    (mnemonic: 'ADD'; opcode1: eo_reg0; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $81),
    (mnemonic: 'ADD'; opcode1: eo_reg0; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'ADD'; opcode1: eo_reg0; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'ADD'; opcode1: eo_reg0; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),
    (mnemonic: 'ADD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $01),
    (mnemonic: 'ADD'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $01),
    (mnemonic: 'ADD'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $00),
    (mnemonic: 'ADD'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $03),
    (mnemonic: 'ADD'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $03),
    (mnemonic: 'ADD'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $02),

    (mnemonic: 'ADDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $58),
    (mnemonic: 'ADDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $58),
    (mnemonic: 'ADDSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $58),
    (mnemonic: 'ADDSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $58),

    (mnemonic: 'ADDSUBPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d0),
    (mnemonic: 'ADDSUBPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $d0),
    (mnemonic: 'ADOX'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 4;
    bt1: $f3; bt2: $0f; bt3: $38; bt4: $f6),
    (mnemonic: 'AESDEC'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $de),
    (mnemonic: 'AESDECLAST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $df),
    (mnemonic: 'AESENC'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $dc),
    (mnemonic: 'AESENCLAST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $dd),
    (mnemonic: 'AESIMC'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $db),
    (mnemonic: 'AESKEYGENASSIST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $df),

    (mnemonic: 'AND'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $24),
    (mnemonic: 'AND'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $25),
    (mnemonic: 'AND'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $25),
    (mnemonic: 'AND'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $80),
    (mnemonic: 'AND'; opcode1: eo_reg4; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $81),
    (mnemonic: 'AND'; opcode1: eo_reg4; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'AND'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'AND'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),
    (mnemonic: 'AND'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $20),
    (mnemonic: 'AND'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $21),
    (mnemonic: 'AND'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $21),
    (mnemonic: 'AND'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $22),
    (mnemonic: 'AND'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $23),
    (mnemonic: 'AND'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $23),

    (mnemonic: 'ANDN'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_r32;
    paramtype3: par_m32; bytes: 1; bt1: $f2; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 2),

    (mnemonic: 'ANDNPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $ff),
    (mnemonic: 'ANDNPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $55),

    (mnemonic: 'ANDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $54),
    (mnemonic: 'ANDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $54),

    (mnemonic: 'ARPL'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 1; bt1: $63),

    (mnemonic: 'BEXTR'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    paramtype3: par_r32; bytes: 1; bt1: $f7; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 3),
    (mnemonic: 'BLENDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $0d),
    (mnemonic: 'BLENDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $0c),
    (mnemonic: 'BLENDVPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_noparam; bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $15),
    (mnemonic: 'BLENDVPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_noparam; bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $14),
    (mnemonic: 'BLSI'; opcode1: eo_reg3; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 1; bt1: $f3; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 1),
    (mnemonic: 'BLSMSK'; opcode1: eo_reg2; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 1; bt1: $f3; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 1),
    (mnemonic: 'BLSR'; opcode1: eo_reg1; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 1; bt1: $f3; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 1),
    (mnemonic: 'BOUND'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $62),
    (mnemonic: 'BOUND'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $62),
    (mnemonic: 'BSF'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $bc),
    (mnemonic: 'BSF'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $bc),
    (mnemonic: 'BSR'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $bd),
    (mnemonic: 'BSR'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $bd),
    (mnemonic: 'BSWAP'; opcode1: eo_prd; paramtype1: par_r32; bytes: 2; bt1: $0f; bt2: $c8),
    (mnemonic: 'BSWAP'; opcode1: eo_prw; paramtype1: par_r16; bytes: 3; bt1: $66; bt2: $0f; bt3: $c8),

    (mnemonic: 'BT'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $a3),
    (mnemonic: 'BT'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $a3),
    (mnemonic: 'BT'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $ba),
    (mnemonic: 'BT'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $ba),

    (mnemonic: 'BTC'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $bb),
    (mnemonic: 'BTC'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $bb),
    (mnemonic: 'BTC'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $ba),
    (mnemonic: 'BTC'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $ba),

    (mnemonic: 'BTR'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $b3),
    (mnemonic: 'BTR'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $b3),
    (mnemonic: 'BTR'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $ba),
    (mnemonic: 'BTR'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $ba),

    (mnemonic: 'BTS'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $ab),
    (mnemonic: 'BTS'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $ab),
    (mnemonic: 'BTS'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $ba),
    (mnemonic: 'BTS'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $ba),
    (mnemonic: 'BZHI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    paramtype3: par_r32; bytes: 1; bt1: $f5; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 3),

    (mnemonic: 'CALL'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 1; bt1: $e8),

    (mnemonic: 'CALL'; opcode1: eo_reg2; paramtype1: par_rm32; bytes: 1; bt1: $ff; W0: True),
    (mnemonic: 'CBW'; opcode1: eo_none; paramtype1: par_noparam; bytes: 2; bt1: $66; bt2: $98),
    (mnemonic: 'CDQ'; bytes: 1; bt1: $99),
    (mnemonic: 'CDQE'; bytes: 2; bt1: $48; bt2: $98),
    (mnemonic: 'CLAC'; bytes: 3; bt1: $0f; bt2: $01; bt3: $ca),
    (mnemonic: 'CLC'; bytes: 1; bt1: $f8),
    (mnemonic: 'CLD'; bytes: 1; bt1: $fc),
    (mnemonic: 'CLFLUSH'; opcode1: eo_reg7; paramtype1: par_m8; bytes: 2; bt1: $0f; bt2: $ae),
    (mnemonic: 'CLI'; bytes: 1; bt1: $fa),
    (mnemonic: 'CLTS'; bytes: 2; bt1: $0f; bt2: $06),
    (mnemonic: 'CMC'; bytes: 1; bt1: $f5),
    (mnemonic: 'CMOVA'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $47),
    (mnemonic: 'CMOVA'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $47),
    (mnemonic: 'CMOVAE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $43),
    (mnemonic: 'CMOVAE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $43),
    (mnemonic: 'CMOVB'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $42),
    (mnemonic: 'CMOVB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $42),
    (mnemonic: 'CMOVBE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $46),
    (mnemonic: 'CMOVBE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $46),
    (mnemonic: 'CMOVC'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $42),
    (mnemonic: 'CMOVC'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $42),
    (mnemonic: 'CMOVE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $44),
    (mnemonic: 'CMOVE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $44),
    (mnemonic: 'CMOVG'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4f),
    (mnemonic: 'CMOVG'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $4f),
    (mnemonic: 'CMOVGE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4d),
    (mnemonic: 'CMOVGE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4d),
    (mnemonic: 'CMOVL'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4c),
    (mnemonic: 'CMOVL'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $4c),
    (mnemonic: 'CMOVLE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4e),
    (mnemonic: 'CMOVLE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4e),
    (mnemonic: 'CMOVNA'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $46),
    (mnemonic: 'CMOVNA'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $46),
    (mnemonic: 'CMOVNAE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $42),
    (mnemonic: 'CMOVNAE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $42),
    (mnemonic: 'CMOVNB'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $43),
    (mnemonic: 'CMOVNB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $43),
    (mnemonic: 'CMOVNBE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $47),
    (mnemonic: 'CMOVNBE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $47),
    (mnemonic: 'CMOVNC'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $43),
    (mnemonic: 'CMOVNC'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $43),
    (mnemonic: 'CMOVNE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $45),
    (mnemonic: 'CMOVNE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $45),
    (mnemonic: 'CMOVNG'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4e),
    (mnemonic: 'CMOVNG'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4e),
    (mnemonic: 'CMOVNGE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4c),
    (mnemonic: 'CMOVNGE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4c),
    (mnemonic: 'CMOVNL'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4d),
    (mnemonic: 'CMOVNL'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4d),
    (mnemonic: 'CMOVNLE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4f),
    (mnemonic: 'CMOVNLE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4f),
    (mnemonic: 'CMOVNO'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $41),
    (mnemonic: 'CMOVNO'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $41),
    (mnemonic: 'CMOVNP'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4b),
    (mnemonic: 'CMOVNP'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4b),
    (mnemonic: 'CMOVNS'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $49),
    (mnemonic: 'CMOVNS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $49),
    (mnemonic: 'CMOVNZ'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $45),
    (mnemonic: 'CMOVNZ'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $45),
    (mnemonic: 'CMOVO'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $40),
    (mnemonic: 'CMOVO'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $40),
    (mnemonic: 'CMOVP'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4a),
    (mnemonic: 'CMOVP'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $4a),
    (mnemonic: 'CMOVPE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4a),
    (mnemonic: 'CMOVPE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4a),
    (mnemonic: 'CMOVPO'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $4b),
    (mnemonic: 'CMOVPO'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $4b),
    (mnemonic: 'CMOVS'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $48),
    (mnemonic: 'CMOVS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $48),
    (mnemonic: 'CMOVZ'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $44),
    (mnemonic: 'CMOVZ'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $44),

    (mnemonic: 'CMP'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $3C),
    (mnemonic: 'CMP'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $3D),
    (mnemonic: 'CMP'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $3D),
    (mnemonic: 'CMP'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $80),
    (mnemonic: 'CMP'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'CMP'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),

    (mnemonic: 'CMP'; opcode1: eo_reg7; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $81),
    (mnemonic: 'CMP'; opcode1: eo_reg7; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'CMP'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $38),
    (mnemonic: 'CMP'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $39),
    (mnemonic: 'CMP'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $39),
    (mnemonic: 'CMP'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $3A),
    (mnemonic: 'CMP'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $3B),
    (mnemonic: 'CMP'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $3B),

    (mnemonic: 'CMPPD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m128; paramtype3: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $c2),
    (mnemonic: 'CMPPS'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m128; paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $c2),

    (mnemonic: 'CMPSB'; bytes: 1; bt1: $a6),
    (mnemonic: 'CMPSD'; bytes: 1; bt1: $a7),
    (mnemonic: 'CMPSD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m64; paramtype3: par_imm8; bytes: 3; bt1: $f2; bt2: $0f; bt3: $c2),
    (mnemonic: 'CMPSS'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m32; paramtype3: par_imm8; bytes: 3; bt1: $f3; bt2: $0f; bt3: $c2),

    (mnemonic: 'CMPSW'; bytes: 2; bt1: $66; bt2: $a7),
    (mnemonic: 'CMPXCHG'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 2; bt1: $0f; bt2: $b0),
    (mnemonic: 'CMPXCHG'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $b1),
    (mnemonic: 'CMPXCHG'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32;
    bytes: 2; bt1: $0f; bt2: $b1),
    (mnemonic: 'CMPXCHG8B'; opcode1: eo_reg1; paramtype1: par_m64; bytes: 2; bt1: $0f; bt2: $c7),

    (mnemonic: 'COMISD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $2f),
    (mnemonic: 'COMISS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 2; bt1: $0f; bt2: $2f),

    (mnemonic: 'CPUID'; bytes: 2; bt1: $0f; bt2: $a2),
    (mnemonic: 'CQO'; bytes: 2; bt1: $48; bt2: $99),

    (mnemonic: 'CRC32'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm8; bytes: 4;
    bt1: $f2; bt2: $0f; bt3: $38; bt4: $f0),
    (mnemonic: 'CRC32'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 4; bt1: $f2; bt2: $0f; bt3: $38; bt4: $f1),

    (mnemonic: 'CVTDQ2PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $e6),
    (mnemonic: 'CVTDQ2PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $5b),
    (mnemonic: 'CVTPD2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $e6),
    (mnemonic: 'CVTPD2PI'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $2d),

    (mnemonic: 'CVTPD2PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $5a),
    (mnemonic: 'CVTPI2PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $2a),
    (mnemonic: 'CVTPI2PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $2a),
    (mnemonic: 'CVTPS2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $5b),

    (mnemonic: 'CVTPS2PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 2; bt1: $0f; bt2: $5a),
    (mnemonic: 'CVTPS2PI'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_xmm_m64;
    bytes: 2; bt1: $0f; bt2: $2d),
    (mnemonic: 'CVTSD2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $2d),
    (mnemonic: 'CVTSD2SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $5a),
    (mnemonic: 'CVTSI2SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_rm32;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $2a),
    (mnemonic: 'CVTSI2SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_rm32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $2a),

    (mnemonic: 'CVTSS2SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $5a),
    (mnemonic: 'CVTSS2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $2d),

    (mnemonic: 'CVTTPD2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e6),
    (mnemonic: 'CVTTPD2PI'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $2c),

    (mnemonic: 'CVTTPS2PI'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $0f; bt2: $2c),
    (mnemonic: 'CVTTSD2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $2c),
    (mnemonic: 'CVTTSS2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $2c),

    (mnemonic: 'CWD'; bytes: 1; bt1: $99),
    (mnemonic: 'CWDE'; opcode1: eo_none; paramtype1: par_noparam; bytes: 1; bt1: $98),
    (mnemonic: 'DAA'; bytes: 1; bt1: $27),
    (mnemonic: 'DAS'; bytes: 1; bt1: $2F),
    (mnemonic: 'DEC'; opcode1: eo_prw; paramtype1: par_r16; bytes: 2; bt1: $66; bt2: $48; invalidin64bit: True),
    (mnemonic: 'DEC'; opcode1: eo_prd; paramtype1: par_r32; bytes: 1; bt1: $48; invalidin64bit: True),
    (mnemonic: 'DEC'; opcode1: eo_reg1; paramtype1: par_rm8; bytes: 1; bt1: $fe),
    (mnemonic: 'DEC'; opcode1: eo_reg1; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $ff),
    (mnemonic: 'DEC'; opcode1: eo_reg1; paramtype1: par_rm32; bytes: 1; bt1: $ff),
    (mnemonic: 'DIV'; opcode1: eo_reg6; paramtype1: par_rm8; bytes: 1; bt1: $f6),
    (mnemonic: 'DIV'; opcode1: eo_reg6; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $f7),
    (mnemonic: 'DIV'; opcode1: eo_reg6; paramtype1: par_rm32; bytes: 1; bt1: $f7),
    (mnemonic: 'DIVPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $5e),
    (mnemonic: 'DIVPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $5e),
    (mnemonic: 'DIVSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $5e),
    (mnemonic: 'DIVSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $5e),
    (mnemonic: 'DPPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $41),
    (mnemonic: 'DPPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $40),
    (mnemonic: 'EMMS'; bytes: 2; bt1: $0f; bt2: $77),
    (mnemonic: 'ENTER'; opcode1: eo_iw; opcode2: eo_ib; paramtype1: par_imm16;
    paramtype2: par_imm8; bytes: 1; bt1: $c8),
    (mnemonic: 'EXTRACTPS'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_xmm;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $17),
    (mnemonic: 'F2XM1'; bytes: 2; bt1: $d9; bt2: $f0),
    (mnemonic: 'FABS'; bytes: 2; bt1: $d9; bt2: $e1),
    (mnemonic: 'FADD'; opcode1: eo_reg0; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FADD'; opcode1: eo_reg0; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FADD'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $d8; bt2: $c0),
    (mnemonic: 'FADD'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d8; bt2: $c0),
    (mnemonic: 'FADD'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $dc; bt2: $c0),
    (mnemonic: 'FADDP'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $de; bt2: $c0),
    (mnemonic: 'FADDP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $de; bt2: $c0),
    (mnemonic: 'FADDP'; bytes: 2; bt1: $de; bt2: $c1),

    (mnemonic: 'FBLD'; opcode1: eo_reg4; paramtype1: par_m80; bytes: 1; bt1: $df),
    (mnemonic: 'FBSTP'; opcode1: eo_reg6; paramtype1: par_m80; bytes: 1; bt1: $df),
    (mnemonic: 'FCHS'; bytes: 2; bt1: $D9; bt2: $e0),
    (mnemonic: 'FCLEX'; bytes: 3; bt1: $9b; bt2: $db; bt3: $e2),
    (mnemonic: 'FCMOVB'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DA; bt2: $c0),
    (mnemonic: 'FCMOVB'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DA; bt2: $c0),
    (mnemonic: 'FCMOVBE'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DA; bt2: $d0),
    (mnemonic: 'FCMOVBE'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DA; bt2: $d0),
    (mnemonic: 'FCMOVE'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DA; bt2: $c8),
    (mnemonic: 'FCMOVE'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DA; bt2: $c8),
    (mnemonic: 'FCMOVNB'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DB; bt2: $c0),
    (mnemonic: 'FCMOVNB'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DB; bt2: $c0),
    (mnemonic: 'FCMOVNBE'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DB; bt2: $d0),
    (mnemonic: 'FCMOVNBE'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DB; bt2: $d0),
    (mnemonic: 'FCMOVNE'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DB; bt2: $c8),
    (mnemonic: 'FCMOVNE'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DB; bt2: $c8),
    (mnemonic: 'FCMOVNU'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DB; bt2: $d8),
    (mnemonic: 'FCMOVNU'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DB; bt2: $d8),
    (mnemonic: 'FCMOVU'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $DA; bt2: $d8),
    (mnemonic: 'FCMOVU'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $DA; bt2: $d8),
    (mnemonic: 'FCOM'; opcode1: eo_reg2; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FCOM'; opcode1: eo_reg2; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FCOM'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $d8; bt2: $d0),
    (mnemonic: 'FCOM'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d8; bt2: $d0),
    (mnemonic: 'FCOM'; bytes: 2; bt1: $d8; bt2: $d1),
    (mnemonic: 'FCOMI'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $db; bt2: $f0),
    (mnemonic: 'FCOMI'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $db; bt2: $f0),
    (mnemonic: 'FCOMIP'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $df; bt2: $f0),
    (mnemonic: 'FCOMIP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $df; bt2: $f0),
    (mnemonic: 'FCOMP'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FCOMP'; opcode1: eo_reg3; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FCOMP'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $d8; bt2: $d8),
    (mnemonic: 'FCOMP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d8; bt2: $d8),
    (mnemonic: 'FCOMP'; bytes: 2; bt1: $d8; bt2: $d9),

    (mnemonic: 'FCOMPP'; bytes: 2; bt1: $de; bt2: $d9),
    (mnemonic: 'FCOS'; bytes: 2; bt1: $D9; bt2: $ff),

    (mnemonic: 'FDECSTP'; bytes: 2; bt1: $d9; bt2: $f6),

    (mnemonic: 'FDIV'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FDIV'; opcode1: eo_reg6; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FDIV'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $d8; bt2: $f0),
    (mnemonic: 'FDIV'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d8; bt2: $f0),
    (mnemonic: 'FDIV'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $dc; bt2: $f8),
    (mnemonic: 'FDIVP'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $de; bt2: $f8),
    (mnemonic: 'FDIVP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $de; bt2: $f8),
    (mnemonic: 'FDIVP'; bytes: 2; bt1: $de; bt2: $f9),
    (mnemonic: 'FDIVR'; opcode1: eo_reg7; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FDIVR'; opcode1: eo_reg7; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FDIVR'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $d8; bt2: $f8),
    (mnemonic: 'FDIVR'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d8; bt2: $f8),
    (mnemonic: 'FDIVR'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $dc; bt2: $f0),
    (mnemonic: 'FDIVRP'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $de; bt2: $f0),
    (mnemonic: 'FDIVRP'; bytes: 2; bt1: $de; bt2: $f1),
    (mnemonic: 'FFREE'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $dd; bt2: $c0),
    (mnemonic: 'FFREEP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $df; bt2: $c0),

    (mnemonic: 'FIADD'; opcode1: eo_reg0; paramtype1: par_m32; bytes: 1; bt1: $DA),
    (mnemonic: 'FIADD'; opcode1: eo_reg0; paramtype1: par_m16; bytes: 1; bt1: $DE),

    (mnemonic: 'FICOM'; opcode1: eo_reg2; paramtype1: par_m32; bytes: 1; bt1: $da),
    (mnemonic: 'FICOM'; opcode1: eo_reg2; paramtype1: par_m16; bytes: 1; bt1: $de),
    (mnemonic: 'FICOMP'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 1; bt1: $da),
    (mnemonic: 'FICOMP'; opcode1: eo_reg3; paramtype1: par_m16; bytes: 1; bt1: $de),

    (mnemonic: 'FIDIV'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 1; bt1: $da),
    (mnemonic: 'FIDIV'; opcode1: eo_reg6; paramtype1: par_m16; bytes: 1; bt1: $de),

    (mnemonic: 'FIDIVR'; opcode1: eo_reg7; paramtype1: par_m32; bytes: 1; bt1: $da),
    (mnemonic: 'FIDIVR'; opcode1: eo_reg7; paramtype1: par_m16; bytes: 1; bt1: $de),

    (mnemonic: 'FILD'; opcode1: eo_reg0; paramtype1: par_m32; bytes: 1; bt1: $db; W0: True),
    (mnemonic: 'FILD'; opcode1: eo_reg0; paramtype1: par_m16; bytes: 1; bt1: $df; W0: True),
    (mnemonic: 'FILD'; opcode1: eo_reg5; paramtype1: par_m64; bytes: 1; bt1: $df; W0: True),

    (mnemonic: 'FIMUL'; opcode1: eo_reg1; paramtype1: par_m32; bytes: 1; bt1: $da; W0: True),
    (mnemonic: 'FIMUL'; opcode1: eo_reg1; paramtype1: par_m16; bytes: 1; bt1: $de; W0: True),

    (mnemonic: 'FINCSTP'; bytes: 2; bt1: $d9; bt2: $f7),
    (mnemonic: 'FINIT'; bytes: 3; bt1: $9b; bt2: $db; bt3: $e3),

    (mnemonic: 'FIST'; opcode1: eo_reg2; paramtype1: par_m32; bytes: 1; bt1: $db; W0: True),
    (mnemonic: 'FIST'; opcode1: eo_reg2; paramtype1: par_m16; bytes: 1; bt1: $df; W0: True),

    (mnemonic: 'FISTP'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 1; bt1: $db; W0: True),
    (mnemonic: 'FISTP'; opcode1: eo_reg3; paramtype1: par_m16; bytes: 1; bt1: $df; W0: True),
    (mnemonic: 'FISTP'; opcode1: eo_reg7; paramtype1: par_m64; bytes: 1; bt1: $df; W0: True),

    (mnemonic: 'FISTTP'; opcode1: eo_reg1; paramtype1: par_m32; bytes: 1; bt1: $db; W0: True),
    (mnemonic: 'FISTTP'; opcode1: eo_reg1; paramtype1: par_m16; bytes: 1; bt1: $df; W0: True),
    (mnemonic: 'FISTTP'; opcode1: eo_reg1; paramtype1: par_m64; bytes: 1; bt1: $dd; W0: True),

    (mnemonic: 'FISUB'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 1; bt1: $da; W0: True),
    (mnemonic: 'FISUB'; opcode1: eo_reg4; paramtype1: par_m16; bytes: 1; bt1: $de; W0: True),
    (mnemonic: 'FISUBR'; opcode1: eo_reg5; paramtype1: par_m32; bytes: 1; bt1: $da; W0: True),
    (mnemonic: 'FISUBR'; opcode1: eo_reg5; paramtype1: par_m16; bytes: 1; bt1: $de; W0: True),

    (mnemonic: 'FLD'; opcode1: eo_reg0; paramtype1: par_m32; bytes: 1; bt1: $d9; W0: True),
    (mnemonic: 'FLD'; opcode1: eo_reg0; paramtype1: par_m64; bytes: 1; bt1: $dd; W0: True),
    (mnemonic: 'FLD'; opcode1: eo_reg5; paramtype1: par_m80; bytes: 1; bt1: $db; W0: True),
    (mnemonic: 'FLD'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d9; bt2: $c0; W0: True),

    (mnemonic: 'FLD1'; bytes: 2; bt1: $d9; bt2: $e8),
    (mnemonic: 'FLDCW'; opcode1: eo_reg5; paramtype1: par_m16; bytes: 1; bt1: $d9),
    (mnemonic: 'FLDENV'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 1; bt1: $d9),
    (mnemonic: 'FLDL2E'; bytes: 2; bt1: $d9; bt2: $ea),
    (mnemonic: 'FLDL2T'; bytes: 2; bt1: $d9; bt2: $e9),
    (mnemonic: 'FLDLG2'; bytes: 2; bt1: $d9; bt2: $ec),
    (mnemonic: 'FLDLN2'; bytes: 2; bt1: $d9; bt2: $ed),
    (mnemonic: 'FLDPI'; bytes: 2; bt1: $d9; bt2: $eb),
    (mnemonic: 'FLDZ'; bytes: 2; bt1: $d9; bt2: $ee),

    (mnemonic: 'FMUL'; opcode1: eo_reg1; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FMUL'; opcode1: eo_reg1; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FMUL'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $d8; bt2: $C8),
    (mnemonic: 'FMUL'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d8; bt2: $C8),
    (mnemonic: 'FMUL'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $dc; bt2: $C8),
    (mnemonic: 'FMULP'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $de; bt2: $C8),
    (mnemonic: 'FMULP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $de; bt2: $C8),
    (mnemonic: 'FMULP'; bytes: 2; bt1: $de; bt2: $c9),

    (mnemonic: 'FNCLEX'; bytes: 2; bt1: $Db; bt2: $e2),
    (mnemonic: 'FNINIT'; bytes: 2; bt1: $db; bt2: $e3),
    (mnemonic: 'FNOP'; bytes: 2; bt1: $d9; bt2: $d0),
    (mnemonic: 'FNSAVE'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 1; bt1: $dd),
    (mnemonic: 'FNSTCW'; opcode1: eo_reg7; paramtype1: par_m16; bytes: 1; bt1: $d9),
    (mnemonic: 'FNSTENV'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 1; bt1: $d9),

    (mnemonic: 'FNSTSW'; paramtype1: par_ax; bytes: 2; bt1: $df; bt2: $e0),
    (mnemonic: 'FNSTSW'; opcode1: eo_reg7; paramtype1: par_m16; bytes: 1; bt1: $dd),

    (mnemonic: 'FPATAN'; bytes: 2; bt1: $d9; bt2: $f3),
    (mnemonic: 'FPREM'; bytes: 2; bt1: $d9; bt2: $f8),
    (mnemonic: 'FPREM1'; bytes: 2; bt1: $d9; bt2: $f5),
    (mnemonic: 'FPTAN'; bytes: 2; bt1: $d9; bt2: $f2),
    (mnemonic: 'FRNDINT'; bytes: 2; bt1: $d9; bt2: $fc),
    (mnemonic: 'FRSTOR'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 1; bt1: $dd),

    (mnemonic: 'FSAVE'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 2; bt1: $9b; bt2: $dd),

    (mnemonic: 'FSCALE'; bytes: 2; bt1: $d9; bt2: $fd),
    (mnemonic: 'FSIN'; bytes: 2; bt1: $d9; bt2: $fe),
    (mnemonic: 'FSINCOS'; bytes: 2; bt1: $d9; bt2: $fb),
    (mnemonic: 'FSQRT'; bytes: 2; bt1: $d9; bt2: $fa),

    (mnemonic: 'FST'; opcode1: eo_reg2; paramtype1: par_m32; bytes: 1; bt1: $d9; W0: True),
    (mnemonic: 'FST'; opcode1: eo_reg2; paramtype1: par_m64; bytes: 1; bt1: $dd; W0: True),
    (mnemonic: 'FST'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $dd; bt2: $d0; W0: True),
    (mnemonic: 'FSTCW'; opcode1: eo_reg7; paramtype1: par_m16; bytes: 2; bt1: $9b; bt2: $d9),
    (mnemonic: 'FSTENV'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 2; bt1: $9b; bt2: $d9),
    (mnemonic: 'FSTP'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 1; bt1: $d9; W0: True),
    (mnemonic: 'FSTP'; opcode1: eo_reg3; paramtype1: par_m64; bytes: 1; bt1: $dd; W0: True),
    (mnemonic: 'FSTP'; opcode1: eo_reg7; paramtype1: par_m80; bytes: 1; bt1: $db; W0: True),
    (mnemonic: 'FSTP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $dd; bt2: $d8; W0: True),

    (mnemonic: 'FSTSW'; opcode1: eo_reg7; paramtype1: par_m16; bytes: 2; bt1: $9b; bt2: $dd),
    (mnemonic: 'FSTSW'; paramtype1: par_ax; bytes: 3; bt1: $9b; bt2: $df; bt3: $e0),

    (mnemonic: 'FSUB'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FSUB'; opcode1: eo_reg4; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FSUB'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2;
    bt1: $d8; bt2: $e0; W0: True),
    (mnemonic: 'FSUB'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $dc; bt2: $e8; W0: True),
    (mnemonic: 'FSUB'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2;
    bt1: $dc; bt2: $e8; W0: True),
    (mnemonic: 'FSUBP'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $de; bt2: $e8;
    W0: True),
    (mnemonic: 'FSUBP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $de; bt2: $e8; W0: True),
    (mnemonic: 'FSUBP'; bytes: 2; bt1: $de; bt2: $e9; W0: True),
    (mnemonic: 'FSUBR'; opcode1: eo_reg5; paramtype1: par_m32; bytes: 1; bt1: $d8; W0: True),
    (mnemonic: 'FSUBR'; opcode1: eo_reg5; paramtype1: par_m64; bytes: 1; bt1: $dc; W0: True),
    (mnemonic: 'FSUBR'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $d8; bt2: $e8;
    W0: True),
    (mnemonic: 'FSUBR'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d8; bt2: $e8; W0: True),
    (mnemonic: 'FSUBR'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $dc; bt2: $e0;
    W0: True),
    (mnemonic: 'FSUBRP'; opcode1: eo_pi; paramtype1: par_st; paramtype2: par_st0; bytes: 2; bt1: $de; bt2: $e0;
    W0: True),
    (mnemonic: 'FSUBRP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $de; bt2: $e0; W0: True),
    (mnemonic: 'FSUBRP'; bytes: 2; bt1: $de; bt2: $e1; W0: True),
    (mnemonic: 'FTST'; bytes: 2; bt1: $d9; bt2: $e4),

    (mnemonic: 'FUCOM'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $dd; bt2: $e0),
    (mnemonic: 'FUCOM'; bytes: 2; bt1: $dd; bt2: $e1),
    (mnemonic: 'FUCOMI'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $db; bt2: $e8),
    (mnemonic: 'FUCOMI'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $db; bt2: $e8),
    (mnemonic: 'FUCOMIP'; opcode1: eo_pi; paramtype1: par_st0; paramtype2: par_st; bytes: 2; bt1: $df; bt2: $e8),
    (mnemonic: 'FUCOMIP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $df; bt2: $e8),
    (mnemonic: 'FUCOMP'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $dd; bt2: $e8),
    (mnemonic: 'FUCOMP'; bytes: 2; bt1: $dd; bt2: $e9),
    (mnemonic: 'FUCOMPP'; bytes: 2; bt1: $da; bt2: $e9),

    (mnemonic: 'FWAIT'; bytes: 1; bt1: $9b),

    (mnemonic: 'FXAM'; bytes: 2; bt1: $d9; bt2: $e5),
    (mnemonic: 'FXCH'; opcode1: eo_pi; paramtype1: par_st; bytes: 2; bt1: $d9; bt2: $c8),
    (mnemonic: 'FXCH'; bytes: 2; bt1: $d9; bt2: $c9),
    (mnemonic: 'FXRSTOR'; opcode1: eo_reg1; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $ae),
    (mnemonic: 'FXSAVE'; opcode1: eo_reg0; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $ae),
    (mnemonic: 'FXTRACT'; bytes: 2; bt1: $d9; bt2: $f4),
    (mnemonic: 'FYL2X'; bytes: 2; bt1: $d9; bt2: $f1),
    (mnemonic: 'FYL2XP1'; bytes: 2; bt1: $d9; bt2: $f9),

    (mnemonic: 'HADDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $7c),
    (mnemonic: 'HADDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $7c),
    (mnemonic: 'HLT'; bytes: 1; bt1: $f4),
    (mnemonic: 'HSUBPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $7d),
    (mnemonic: 'HSUBPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $7d),

    (mnemonic: 'IDIV'; opcode1: eo_reg7; paramtype1: par_rm8; bytes: 1; bt1: $f6),
    (mnemonic: 'IDIV'; opcode1: eo_reg7; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $f7),
    (mnemonic: 'IDIV'; opcode1: eo_reg7; paramtype1: par_rm32; bytes: 1; bt1: $f7),

    (mnemonic: 'IMUL'; opcode1: eo_reg5; paramtype1: par_rm8; bytes: 1; bt1: $f6),
    (mnemonic: 'IMUL'; opcode1: eo_reg5; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $f7),
    (mnemonic: 'IMUL'; opcode1: eo_reg5; paramtype1: par_rm32; bytes: 1; bt1: $f7),

    (mnemonic: 'IMUL'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $af),
    (mnemonic: 'IMUL'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $af),

    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r16;
    paramtype2: par_rm16; paramtype3: par_imm8; bytes: 2; bt1: $66; bt2: $6b),
    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_rm32; paramtype3: par_imm8; bytes: 1; bt1: $6b),

    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_iw; paramtype1: par_r16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $69),
    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_id; paramtype1: par_r32;
    paramtype2: par_imm32; bytes: 1; bt1: $69),

    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $6b),
    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_imm8; bytes: 1; bt1: $6b),

    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_iw; paramtype1: par_r16;
    paramtype2: par_rm16; paramtype3: par_imm16; bytes: 2; bt1: $66; bt2: $69),
    (mnemonic: 'IMUL'; opcode1: eo_reg; opcode2: eo_id; paramtype1: par_r32;
    paramtype2: par_rm32; paramtype3: par_imm32; bytes: 1; bt1: $69),

    (mnemonic: 'IN'; opcode1: eo_ib; paramtype1: par_al; paramtype2: par_imm8; bytes: 1; bt1: $e4),
    (mnemonic: 'IN'; opcode1: eo_ib; paramtype1: par_ax; paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $e5),
    (mnemonic: 'IN'; opcode1: eo_ib; paramtype1: par_eax; paramtype2: par_imm8; bytes: 1; bt1: $e5),

    (mnemonic: 'IN'; paramtype1: par_al; paramtype2: par_dx; bytes: 1; bt1: $ec),
    (mnemonic: 'IN'; paramtype1: par_ax; paramtype2: par_dx; bytes: 2; bt1: $66; bt2: $ed),
    (mnemonic: 'IN'; paramtype1: par_eax; paramtype2: par_dx; bytes: 1; bt1: $ed),

    (mnemonic: 'INC'; opcode1: eo_prw; paramtype1: par_r16; bytes: 2; bt1: $66; bt2: $40; invalidin64bit: True),
    (mnemonic: 'INC'; opcode1: eo_prd; paramtype1: par_r32; bytes: 1; bt1: $40; invalidin64bit: True),
    (mnemonic: 'INC'; opcode1: eo_reg0; paramtype1: par_rm8; bytes: 1; bt1: $fe),
    (mnemonic: 'INC'; opcode1: eo_reg0; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $ff),
    (mnemonic: 'INC'; opcode1: eo_reg0; paramtype1: par_rm32; bytes: 1; bt1: $ff),

    (mnemonic: 'INSB'; bytes: 1; bt1: $6c),
    (mnemonic: 'INSD'; bytes: 1; bt1: $6d),
    (mnemonic: 'INSERTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $21),

    (mnemonic: 'INSW'; bytes: 2; bt1: $66; bt2: $6d),

    (mnemonic: 'INT'; paramtype1: par_3; bytes: 1; bt1: $cc),
    (mnemonic: 'INT'; opcode1: eo_ib; paramtype1: par_imm8; bytes: 1; bt1: $cd),
    (mnemonic: 'INTO'; bytes: 1; bt1: $ce),

    (mnemonic: 'INVD'; bytes: 2; bt1: $0f; bt2: $08),
    (mnemonic: 'INVLPG'; opcode1: eo_reg7; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $01),
    (mnemonic: 'INVPCID'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $82),

    (mnemonic: 'IRET'; bytes: 2; bt1: $66; bt2: $cf),
    (mnemonic: 'IRETD'; bytes: 1; bt1: $cf),
    (mnemonic: 'IRETQ'; bytes: 2; bt1: $48; bt2: $cf),

    (mnemonic: 'JA'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $77),
    (mnemonic: 'JA'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $87),
    (mnemonic: 'JAE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $73),
    (mnemonic: 'JAE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $83),
    (mnemonic: 'JB'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $72),
    (mnemonic: 'JB'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $82),
    (mnemonic: 'JBE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $76),
    (mnemonic: 'JBE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $86),
    (mnemonic: 'JC'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $72),
    (mnemonic: 'JC'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $82),

    (mnemonic: 'JCXZ'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 2; bt1: $66; bt2: $e3),
    (mnemonic: 'JE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $74),
    (mnemonic: 'JE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $84),
    (mnemonic: 'JECXZ'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $e3),
    (mnemonic: 'JG'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7f),
    (mnemonic: 'JG'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8f),
    (mnemonic: 'JGE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7d),
    (mnemonic: 'JGE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8d),
    (mnemonic: 'JL'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7c),
    (mnemonic: 'JL'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8c),
    (mnemonic: 'JLE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7e),
    (mnemonic: 'JLE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8e),

    (mnemonic: 'JMP'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $eb),
    (mnemonic: 'JMP'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 1; bt1: $e9),
    (mnemonic: 'JMP'; opcode1: eo_reg4; paramtype1: par_rm32; bytes: 1; bt1: $ff; W0: True),

    (mnemonic: 'JNA'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $76),
    (mnemonic: 'JNA'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $86),
    (mnemonic: 'JNAE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $72),
    (mnemonic: 'JNAE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $82),
    (mnemonic: 'JNB'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $73),
    (mnemonic: 'JNB'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $83),
    (mnemonic: 'JNBE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $77),
    (mnemonic: 'JNBE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $87),
    (mnemonic: 'JNC'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $73),
    (mnemonic: 'JNC'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $83),
    (mnemonic: 'JNE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $75),
    (mnemonic: 'JNE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $85),
    (mnemonic: 'JNG'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7e),
    (mnemonic: 'JNG'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8e),
    (mnemonic: 'JNGE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7c),
    (mnemonic: 'JNGE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8c),
    (mnemonic: 'JNL'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7d),
    (mnemonic: 'JNL'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8d),

    (mnemonic: 'JNLE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7f),
    (mnemonic: 'JNLE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8f),
    (mnemonic: 'JNO'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $71),
    (mnemonic: 'JNO'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $81),
    (mnemonic: 'JNP'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7b),
    (mnemonic: 'JNP'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8b),
    (mnemonic: 'JNS'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $79),
    (mnemonic: 'JNS'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $89),
    (mnemonic: 'JNZ'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $75),
    (mnemonic: 'JNZ'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $85),
    (mnemonic: 'JO'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $70),
    (mnemonic: 'JO'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $80),
    (mnemonic: 'JP'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7a),
    (mnemonic: 'JP'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8a),
    (mnemonic: 'JPE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7a),
    (mnemonic: 'JPE'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8a),
    (mnemonic: 'JPO'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $7b),
    (mnemonic: 'JPO'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $8b),
    (mnemonic: 'JS'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $78),
    (mnemonic: 'JS'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $88),
    (mnemonic: 'JZ'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $74),
    (mnemonic: 'JZ'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 2; bt1: $0f; bt2: $84),

    (mnemonic: 'LAHF'; bytes: 1; bt1: $9f),
    (mnemonic: 'LAR'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $02),
    (mnemonic: 'LAR'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $02),

    (mnemonic: 'LDDQU'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m128;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $f0),
    (mnemonic: 'LDMXCSR'; opcode1: eo_reg2; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $ae),
    (mnemonic: 'LDS'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_m16; bytes: 2; bt1: $66; bt2: $c5),
    (mnemonic: 'LDS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_m32; bytes: 1; bt1: $c5),

    (mnemonic: 'LEA'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_m16; bytes: 2;
    bt1: $66; bt2: $8d; can_do_address_switch: True),
    (mnemonic: 'LEA'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_m32; bytes: 1;
    bt1: $8d; can_do_address_switch: True),
    (mnemonic: 'LEAVE'; bytes: 1; bt1: $c9),

    (mnemonic: 'LES'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $c4),
    (mnemonic: 'LES'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $c4),
    (mnemonic: 'LFENCE'; bytes: 3; bt1: $0f; bt2: $ae; bt3: $e8),

    (mnemonic: 'LFS'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_m16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $b4),
    (mnemonic: 'LFS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_m32; bytes: 2; bt1: $0f; bt2: $b4),

    (mnemonic: 'LGDT'; opcode1: eo_reg2; paramtype1: par_m16; bytes: 2; bt1: $0f; bt2: $01),
    (mnemonic: 'LGDT'; opcode1: eo_reg2; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $01),

    (mnemonic: 'LGS'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_m16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $b5),
    (mnemonic: 'LGS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_m32; bytes: 2; bt1: $0f; bt2: $b5),

    (mnemonic: 'LIDT'; opcode1: eo_reg3; paramtype1: par_m16; bytes: 2; bt1: $0f; bt2: $01),
    (mnemonic: 'LIDT'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $01),

    (mnemonic: 'LLDT'; opcode1: eo_reg2; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $00),
    (mnemonic: 'LMSW'; opcode1: eo_reg6; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $01),

    (mnemonic: 'LODSB'; bytes: 1; bt1: $ac),
    (mnemonic: 'LODSD'; bytes: 1; bt1: $ad),
    (mnemonic: 'LODSQ'; bytes: 2; bt1: $48; bt2: $ad),
    (mnemonic: 'LODSW'; bytes: 2; bt1: $66; bt2: $ad),

    (mnemonic: 'LOOP'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $e2),
    (mnemonic: 'LOOPE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $e1),
    (mnemonic: 'LOOPNE'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $e0),
    (mnemonic: 'LOOPNZ'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $e0),
    (mnemonic: 'LOOPZ'; opcode1: eo_cb; paramtype1: par_rel8; bytes: 1; bt1: $e1),

    (mnemonic: 'LSL'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $03),
    (mnemonic: 'LSL'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $03),

    (mnemonic: 'LSS'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_m16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $b2),
    (mnemonic: 'LSS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_m32; bytes: 2; bt1: $0f; bt2: $b2),

    (mnemonic: 'LTR'; opcode1: eo_reg3; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $00),

    (mnemonic: 'LZCNT'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 4; bt1: $66; bt2: $F3; bt3: $0f; bt4: $bd),
    (mnemonic: 'LZCNT'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 3; bt1: $F3; bt2: $0f; bt3: $bd),

    (mnemonic: 'MASKMOVDQU'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f7),
    (mnemonic: 'MASKMOVQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm; bytes: 2; bt1: $0f; bt2: $f7),
    (mnemonic: 'MAXPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $5f),
    (mnemonic: 'MAXPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $5f),
    (mnemonic: 'MAXSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $5f),
    (mnemonic: 'MAXSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $5f),
    (mnemonic: 'MFENCE'; bytes: 3; bt1: $0f; bt2: $ae; bt3: $f0),
    (mnemonic: 'MINPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $5d),
    (mnemonic: 'MINPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $5d),
    (mnemonic: 'MINSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $5d),
    (mnemonic: 'MINSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $5d),

    (mnemonic: 'MONITOR'; bytes: 3; bt1: $0f; bt2: $01; bt3: $c8),

    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $8b;
    continue_searching_when_offset_too_big: True),

    (mnemonic: 'MOV'; opcode1: eo_id; paramtype1: par_al; paramtype2: par_moffs8; bytes: 1; bt1: $a0),
    (mnemonic: 'MOV'; opcode1: eo_id; paramtype1: par_ax; paramtype2: par_moffs16; bytes: 2; bt1: $66; bt2: $a1),
    (mnemonic: 'MOV'; opcode1: eo_id; paramtype1: par_eax; paramtype2: par_moffs32; bytes: 1; bt1: $a1),
    (mnemonic: 'MOV'; opcode1: eo_id; paramtype1: par_moffs8; paramtype2: par_al; bytes: 1; bt1: $a2),
    (mnemonic: 'MOV'; opcode1: eo_id; paramtype1: par_moffs16; paramtype2: par_ax; bytes: 2; bt1: $66; bt2: $a3),
    (mnemonic: 'MOV'; opcode1: eo_id; paramtype1: par_moffs32; paramtype2: par_eax; bytes: 1; bt1: $a3),

    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $88),
    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $89),

    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $89),
    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $8a),
    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $8b),

    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_sreg; bytes: 2; bt1: $66; bt2: $8c),
    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_sreg; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $8e),

    (mnemonic: 'MOV'; opcode1: eo_prb; paramtype1: par_r8; paramtype2: par_imm8; bytes: 1; bt1: $b0),
    (mnemonic: 'MOV'; opcode1: eo_prw; paramtype1: par_r16; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $b8),
    (mnemonic: 'MOV'; opcode1: eo_prd; paramtype1: par_r32; paramtype2: par_imm32; bytes: 1; bt1: $b8),

    (mnemonic: 'MOV'; opcode1: eo_reg0; paramtype1: par_rm8; paramtype2: par_imm8; bytes: 1; bt1: $c6),
    (mnemonic: 'MOV'; opcode1: eo_reg0; paramtype1: par_rm16; paramtype2: par_imm16;
    bytes: 2; bt1: $66; bt2: $c7),
    (mnemonic: 'MOV'; opcode1: eo_reg0; paramtype1: par_rm32; paramtype2: par_imm32; bytes: 1; bt1: $c7),

    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_CR; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $22),
    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_CR; bytes: 2; bt1: $0f; bt2: $20),

    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_DR; bytes: 2; bt1: $0f; bt2: $21),
    (mnemonic: 'MOV'; opcode1: eo_reg; paramtype1: par_DR; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $23),

    (mnemonic: 'MOVAPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $28),

    (mnemonic: 'MOVAPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $28),
    (mnemonic: 'MOVAPS'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 2; bt1: $0f; bt2: $29),

    (mnemonic: 'MOVBE'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $f0),
    (mnemonic: 'MOVBE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $f0),

    (mnemonic: 'MOVBE'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $f1),
    (mnemonic: 'MOVBE'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $f1),

    (mnemonic: 'MOVD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $6e),
    (mnemonic: 'MOVD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_mm; bytes: 2; bt1: $0f; bt2: $7e),

    (mnemonic: 'MOVD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_rm32; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $6e),
    (mnemonic: 'MOVD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_xmm; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $7e),

    (mnemonic: 'MOVDQ2Q'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_xmm;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $d6),
    (mnemonic: 'MOVDQA'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $6f),
    (mnemonic: 'MOVDQA'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $7f),

    (mnemonic: 'MOVDQU'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $6f),
    (mnemonic: 'MOVDQU'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $7f),

    (mnemonic: 'MOVDDUP'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $12),

    (mnemonic: 'MOVHLPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    bytes: 2; bt1: $0f; bt2: $12),

    (mnemonic: 'MOVHPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m64;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $16),
    (mnemonic: 'MOVHPD'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $17),

    (mnemonic: 'MOVHPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m64; bytes: 2; bt1: $0f; bt2: $16),
    (mnemonic: 'MOVHPS'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm; bytes: 2; bt1: $0f; bt2: $17),

    (mnemonic: 'MOVLHPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    bytes: 2; bt1: $0f; bt2: $16),

    (mnemonic: 'MOVLPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m64;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $12),
    (mnemonic: 'MOVLPD'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $13),

    (mnemonic: 'MOVLPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m64; bytes: 2; bt1: $0f; bt2: $12),
    (mnemonic: 'MOVLPS'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm; bytes: 2; bt1: $0f; bt2: $13),

    (mnemonic: 'MOVMSKPD'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $50),
    (mnemonic: 'MOVMSKPS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm;
    bytes: 2; bt1: $0f; bt2: $50),
    (mnemonic: 'MOVNTDQ'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e7),
    (mnemonic: 'MOVNTDQA'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $2a),
    (mnemonic: 'MOVNTI'; opcode1: eo_reg; paramtype1: par_m32; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $c3),

    (mnemonic: 'MOVNTPD'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $2b),
    (mnemonic: 'MOVNTPS'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm;
    bytes: 2; bt1: $0f; bt2: $2b),

    (mnemonic: 'MOVNTQ'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_mm; bytes: 2; bt1: $0f; bt2: $e7),

    (mnemonic: 'MOVQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64; bytes: 2; bt1: $0f; bt2: $6f),
    (mnemonic: 'MOVQ'; opcode1: eo_reg; paramtype1: par_mm_m64; paramtype2: par_mm; bytes: 2; bt1: $0f; bt2: $7f),

    (mnemonic: 'MOVQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $7e),
    (mnemonic: 'MOVQ'; opcode1: eo_reg; paramtype1: par_xmm_m64; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d6),

    (mnemonic: 'MOVQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_rm32; bytes: 2; bt1: $0f; bt2: $6e),
    (mnemonic: 'MOVQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_rm32; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $6e),
    (mnemonic: 'MOVQ'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_xmm; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $7e),

    (mnemonic: 'MOVQ2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_mm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d6),

    (mnemonic: 'MOVSB'; bytes: 1; bt1: $a4),
    (mnemonic: 'MOVSD'; bytes: 1; bt1: $a5),

    (mnemonic: 'MOVSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $10),
    (mnemonic: 'MOVSD'; opcode1: eo_reg; paramtype1: par_xmm_m64; paramtype2: par_xmm;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $11),

    (mnemonic: 'MOVSHDUP'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $16),
    (mnemonic: 'MOVSLDUP'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $12),

    (mnemonic: 'MOVSQ'; bytes: 1; bt1: $a5; W1: True; invalidin32bit: True),

    (mnemonic: 'MOVSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $10),
    (mnemonic: 'MOVSS'; opcode1: eo_reg; paramtype1: par_xmm_m32; paramtype2: par_xmm;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $11),
    (mnemonic: 'MOVSW'; bytes: 2; bt1: $66; bt2: $a5),

    (mnemonic: 'MOVSX'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm8; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $be),
    (mnemonic: 'MOVSX'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm8; bytes: 2; bt1: $0f; bt2: $be),
    (mnemonic: 'MOVSX'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm16; bytes: 2; bt1: $0f; bt2: $bf),
    (mnemonic: 'MOVSXD'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $63),

    (mnemonic: 'MOVUPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $10),
    (mnemonic: 'MOVUPD'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $11),

    (mnemonic: 'MOVUPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $10),
    (mnemonic: 'MOVUPS'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 2; bt1: $0f; bt2: $11),

    (mnemonic: 'MOVZX'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm8; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $b6),
    (mnemonic: 'MOVZX'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm8; bytes: 2; bt1: $0f; bt2: $b6),
    (mnemonic: 'MOVZX'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm16; bytes: 2; bt1: $0f; bt2: $b7),

    (mnemonic: 'MPSADBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $42),

    (mnemonic: 'MUL'; opcode1: eo_reg4; paramtype1: par_rm8; bytes: 1; bt1: $f6),
    (mnemonic: 'MUL'; opcode1: eo_reg4; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $f7),
    (mnemonic: 'MUL'; opcode1: eo_reg4; paramtype1: par_rm32; bytes: 1; bt1: $f7),

    (mnemonic: 'MULPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $59),
    (mnemonic: 'MULPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $59),
    (mnemonic: 'MULSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $59),
    (mnemonic: 'MULSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $59),

    (mnemonic: 'MULX'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_r32; paramtype3: par_rm32;
    bytes: 1; bt1: $f6; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'MWAIT'; bytes: 3; bt1: $0f; bt2: $01; bt3: $c9),

    (mnemonic: 'NEG'; opcode1: eo_reg3; paramtype1: par_rm8; bytes: 1; bt1: $f6),
    (mnemonic: 'NEG'; opcode1: eo_reg3; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $f7),
    (mnemonic: 'NEG'; opcode1: eo_reg3; paramtype1: par_rm32; bytes: 1; bt1: $f7),

    (mnemonic: 'NOP'; bytes: 1; bt1: $90),
    (mnemonic: 'NOP'; opcode1: eo_reg0; paramtype1: par_rm16; bytes: 3; bt1: $66; bt2: $0f; bt3: $1f),
    (mnemonic: 'NOP'; opcode1: eo_reg0; paramtype1: par_rm32; bytes: 2; bt1: $0f; bt2: $1f),

    (mnemonic: 'NOT'; opcode1: eo_reg2; paramtype1: par_rm8; bytes: 1; bt1: $f6),
    (mnemonic: 'NOT'; opcode1: eo_reg2; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $f7),
    (mnemonic: 'NOT'; opcode1: eo_reg2; paramtype1: par_rm32; bytes: 1; bt1: $f7),

    (mnemonic: 'OR'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $0c),
    (mnemonic: 'OR'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $0d),
    (mnemonic: 'OR'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $0d),
    (mnemonic: 'OR'; opcode1: eo_reg1; opcode2: eo_ib; paramtype1: par_rm8; paramtype2: par_imm8;
    bytes: 1; bt1: $80),
    (mnemonic: 'OR'; opcode1: eo_reg1; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $81),
    (mnemonic: 'OR'; opcode1: eo_reg1; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'OR'; opcode1: eo_reg1; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'OR'; opcode1: eo_reg1; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),

    (mnemonic: 'OR'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $08),
    (mnemonic: 'OR'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $09),
    (mnemonic: 'OR'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $09),
    (mnemonic: 'OR'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $0a),
    (mnemonic: 'OR'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $0b),
    (mnemonic: 'OR'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $0b),

    (mnemonic: 'ORPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $56),
    (mnemonic: 'ORPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $56),

    (mnemonic: 'OUT'; opcode1: eo_ib; paramtype1: par_imm8; paramtype2: par_al; bytes: 1; bt1: $e6),
    (mnemonic: 'OUT'; opcode1: eo_ib; paramtype1: par_imm8; paramtype2: par_ax; bytes: 2; bt1: $66; bt2: $e7),
    (mnemonic: 'OUT'; opcode1: eo_ib; paramtype1: par_imm8; paramtype2: par_eax; bytes: 1; bt1: $e7),

    (mnemonic: 'OUT'; paramtype1: par_dx; paramtype2: par_al; bytes: 1; bt1: $ee),
    (mnemonic: 'OUT'; paramtype1: par_dx; paramtype2: par_ax; bytes: 2; bt1: $66; bt2: $ef),
    (mnemonic: 'OUT'; paramtype1: par_dx; paramtype2: par_eax; bytes: 1; bt1: $ef),

    (mnemonic: 'OUTSB'; bytes: 1; bt1: $6e),
    (mnemonic: 'OUTSD'; bytes: 1; bt1: $6f),
    (mnemonic: 'OUTSW'; bytes: 2; bt1: $66; bt2: $6f),

    (mnemonic: 'PABSB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $1c),
    (mnemonic: 'PABSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $1c),
    (mnemonic: 'PABSD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $1e),
    (mnemonic: 'PABSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $1e),
    (mnemonic: 'PABSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $1d),
    (mnemonic: 'PABSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $1d),

    (mnemonic: 'PACKSSDW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $6b),
    (mnemonic: 'PACKSSDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $6b),

    (mnemonic: 'PACKSSWB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $63),
    (mnemonic: 'PACKSSWB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $63),

    (mnemonic: 'PACKUSDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $2b),

    (mnemonic: 'PACKUSWB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $67),
    (mnemonic: 'PACKUSWB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $67),

    (mnemonic: 'PADDB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $fc),
    (mnemonic: 'PADDB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $fc),

    (mnemonic: 'PADDD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $fe),
    (mnemonic: 'PADDD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $fe),
    (mnemonic: 'PADDQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $d4),
    (mnemonic: 'PADDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d4),

    (mnemonic: 'PADDSB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $ec),
    (mnemonic: 'PADDSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $ec),

    (mnemonic: 'PADDSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $ed),
    (mnemonic: 'PADDSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $ed),

    (mnemonic: 'PADDUSB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $dc),
    (mnemonic: 'PADDUSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $dc),

    (mnemonic: 'PADDUSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $dd),
    (mnemonic: 'PADDUSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $dd),

    (mnemonic: 'PADDW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $fd),
    (mnemonic: 'PADDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $fd),

    (mnemonic: 'PALIGNR'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $fd),
    (mnemonic: 'PALIGNR'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $fd),

    (mnemonic: 'PAND'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64; bytes: 2; bt1: $0f; bt2: $db),
    (mnemonic: 'PAND'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $db),

    (mnemonic: 'PANDN'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $df),
    (mnemonic: 'PANDN'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $df),

    (mnemonic: 'PAUSE'; bytes: 2; bt1: $f3; bt2: $90),

    (mnemonic: 'PAVGB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e0),
    (mnemonic: 'PAVGB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e0),

    (mnemonic: 'PAVGW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e3),
    (mnemonic: 'PAVGW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e3),

    (mnemonic: 'PBLENDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $0e),

    (mnemonic: 'PCMPEQB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $74),
    (mnemonic: 'PCMPEQB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $74),

    (mnemonic: 'PCMPEQD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $76),
    (mnemonic: 'PCMPEQD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $76),

    (mnemonic: 'PCMPEQQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $29),

    (mnemonic: 'PCMPEQW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $75),
    (mnemonic: 'PCMPEQW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $75),

    (mnemonic: 'PCMPESTRI'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $61),
    (mnemonic: 'PCMPESTRM'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $60),

    (mnemonic: 'PCMPGTB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $64),
    (mnemonic: 'PCMPGTB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $64),

    (mnemonic: 'PCMPGTD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $66),
    (mnemonic: 'PCMPGTD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $66),

    (mnemonic: 'PCMPGTW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $65),
    (mnemonic: 'PCMPGTW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $65),

    (mnemonic: 'PCMPISTRI'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $63),
    (mnemonic: 'PCMPISTRM'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $62),

    (mnemonic: 'PCMULQDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $44),

    (mnemonic: 'PCPPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $53),
    (mnemonic: 'PCPSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $53),

    (mnemonic: 'PDEP'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    paramtype3: par_r32; bytes: 1; bt1: $f5; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 3),
    (mnemonic: 'PEXT'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    paramtype3: par_r32; bytes: 1; bt1: $f5; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 3),

    (mnemonic: 'PEXTRB'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $14),
    (mnemonic: 'PEXTRD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $16),
    (mnemonic: 'PEXTRQ'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $16; w1: True),
    (mnemonic: 'PEXTRW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_mm; paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $c5),
    (mnemonic: 'PEXTRW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $c5),
    (mnemonic: 'PEXTRW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $15),

    (mnemonic: 'PHADDD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $01),
    (mnemonic: 'PHADDD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $01),
    (mnemonic: 'PHADDSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $03),
    (mnemonic: 'PHADDSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $03),

    (mnemonic: 'PHADDW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $02),
    (mnemonic: 'PHADDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $02),

    (mnemonic: 'PHMINPOSUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $41),

    (mnemonic: 'PHSUBD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $06),
    (mnemonic: 'PHSUBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $06),
    (mnemonic: 'PHSUBSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $07),
    (mnemonic: 'PHSUBSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $07),
    (mnemonic: 'PHSUBW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $05),
    (mnemonic: 'PHSUBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $05),

    (mnemonic: 'PINSRB'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_r32_m8; paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $20),
    (mnemonic: 'PINSRD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_rm32; paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $22),
    (mnemonic: 'PINSRQ'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_rm32; paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $22; W1: True),
    (mnemonic: 'PINSRW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_r32_m16; paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $c4),
    (mnemonic: 'PINSRW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_r32_m16; paramtype3: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $c4),

    (mnemonic: 'PMADDUBSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $04),
    (mnemonic: 'PMADDUBSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $04),
    (mnemonic: 'PMADDWD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f5),
    (mnemonic: 'PMADDWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f5),

    (mnemonic: 'PMAXSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $3c),
    (mnemonic: 'PMAXSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $3d),

    (mnemonic: 'PMAXSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $ee),
    (mnemonic: 'PMAXSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $ee),

    (mnemonic: 'PMAXUB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $de),
    (mnemonic: 'PMAXUB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $de),

    (mnemonic: 'PMAXUD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $3f),
    (mnemonic: 'PMAXUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $3e),

    (mnemonic: 'PMINSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $38),
    (mnemonic: 'PMINSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $39),

    (mnemonic: 'PMINSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $ea),
    (mnemonic: 'PMINSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $ea),

    (mnemonic: 'PMINUB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $da),
    (mnemonic: 'PMINUB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $da),
    (mnemonic: 'PMINUD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $3b),
    (mnemonic: 'PMINUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $3a),

    (mnemonic: 'PMOVMSKB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_mm;
    bytes: 2; bt1: $0f; bt2: $d7),
    (mnemonic: 'PMOVMSKB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d7),

    (mnemonic: 'PMOVSXBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $21),
    (mnemonic: 'PMOVSXBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m16;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $22),
    (mnemonic: 'PMOVSXBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $20),
    (mnemonic: 'PMOVSXDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $25),
    (mnemonic: 'PMOVSXWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $23),
    (mnemonic: 'PMOVSXWQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $24),

    (mnemonic: 'PMOVZXBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $31),
    (mnemonic: 'PMOVZXBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m16;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $32),
    (mnemonic: 'PMOVZXBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $30),
    (mnemonic: 'PMOVZXDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $35),
    (mnemonic: 'PMOVZXWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $33),
    (mnemonic: 'PMOVZXWQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $34),
    (mnemonic: 'PMULDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $28),

    (mnemonic: 'PMULHRSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $0b),
    (mnemonic: 'PMULHRSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $0b),

    (mnemonic: 'PMULHUW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e4),
    (mnemonic: 'PMULHUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e4),

    (mnemonic: 'PMULHW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e5),
    (mnemonic: 'PMULHW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e5),

    (mnemonic: 'PMULLD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $40),

    (mnemonic: 'PMULLW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $d5),
    (mnemonic: 'PMULLW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d5),

    (mnemonic: 'PMULUDQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f4),
    (mnemonic: 'PMULUDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f4),

    (mnemonic: 'POP'; opcode1: eo_prd; paramtype1: par_r32; bytes: 1; bt1: $58; W0: True),
    (mnemonic: 'POP'; opcode1: eo_prw; paramtype1: par_r16; bytes: 2; bt1: $66; bt2: $58),

    (mnemonic: 'POP'; opcode1: eo_reg0; paramtype1: par_rm32; bytes: 1; bt1: $8f),
    (mnemonic: 'POP'; opcode1: eo_reg0; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $8f),

    (mnemonic: 'POP'; paramtype1: par_ds; bytes: 1; bt1: $1f),
    (mnemonic: 'POP'; paramtype1: par_es; bytes: 1; bt1: $07),
    (mnemonic: 'POP'; paramtype1: par_ss; bytes: 1; bt1: $17),
    (mnemonic: 'POP'; paramtype1: par_fs; bytes: 2; bt1: $0f; bt2: $a1),
    (mnemonic: 'POP'; paramtype1: par_gs; bytes: 2; bt1: $0f; bt2: $a9),

    (mnemonic: 'POPA'; bytes: 2; bt1: $66; bt2: $61),
    (mnemonic: 'POPAD'; bytes: 1; bt1: $61),
    (mnemonic: 'POPALL'; bytes: 1; bt1: $61),

    (mnemonic: 'POPCNT'; paramtype1: par_rm16; paramtype2: par_rm16; bytes: 4; bt1: $66;
    bt2: $f3; bt3: $0f; bt4: $b8),
    (mnemonic: 'POPCNT'; paramtype1: par_rm32; paramtype2: par_rm32; bytes: 3; bt1: $f3; bt2: $0f; bt3: $b8),

    (mnemonic: 'POPF'; bytes: 2; bt1: $66; bt2: $9d),
    (mnemonic: 'POPFD'; bytes: 1; bt1: $9d; invalidin64bit: True),
    (mnemonic: 'POPFQ'; bytes: 1; bt1: $9d; invalidin32bit: True),

    (mnemonic: 'POR'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64; bytes: 2; bt1: $0f; bt2: $eb),
    (mnemonic: 'POR'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $eb),

    (mnemonic: 'PREFETCH0'; opcode1: eo_reg1; paramtype1: par_m8; bytes: 2; bt1: $0f; bt2: $18),
    (mnemonic: 'PREFETCH1'; opcode1: eo_reg2; paramtype1: par_m8; bytes: 2; bt1: $0f; bt2: $18),
    (mnemonic: 'PREFETCH2'; opcode1: eo_reg3; paramtype1: par_m8; bytes: 2; bt1: $0f; bt2: $18),
    (mnemonic: 'PREFETCHA'; opcode1: eo_reg0; paramtype1: par_m8; bytes: 2; bt1: $0f; bt2: $18),

    (mnemonic: 'PREFETCHW'; opcode1: eo_reg1; paramtype1: par_m8; bytes: 2; bt1: $0f; bt2: $0d),
    (mnemonic: 'PREFETCHWT1'; opcode1: eo_reg2; paramtype1: par_m8; bytes: 2; bt1: $0f; bt2: $0d),

    (mnemonic: 'PSADBW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f6),
    (mnemonic: 'PSADBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f6),

    (mnemonic: 'PSHUFB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $00),
    (mnemonic: 'PSHUFB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $00),
    (mnemonic: 'PSHUFD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m128; paramtype3: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $70),
    (mnemonic: 'PSHUFHW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m128; paramtype3: par_imm8; bytes: 3; bt1: $f3; bt2: $0f; bt3: $70),
    (mnemonic: 'PSHUFLW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m128; paramtype3: par_imm8; bytes: 3; bt1: $f2; bt2: $0f; bt3: $70),
    (mnemonic: 'PSHUFW'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_mm_m64; paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $70),

    (mnemonic: 'PSIGNB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $08),
    (mnemonic: 'PSIGNB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $08),
    (mnemonic: 'PSIGND'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $0a),
    (mnemonic: 'PSIGND'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $0a),
    (mnemonic: 'PSIGNW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 3; bt1: $0f; bt2: $38; bt3: $09),
    (mnemonic: 'PSIGNW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $09),

    (mnemonic: 'PSLLD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f2),
    (mnemonic: 'PSLLD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f2),
    (mnemonic: 'PSLLD'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $72),
    (mnemonic: 'PSLLD'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $72),

    (mnemonic: 'PSLLDQ'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $73),

    (mnemonic: 'PSLLQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f3),
    (mnemonic: 'PSLLQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f3),
    (mnemonic: 'PSLLQ'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $73),
    (mnemonic: 'PSLLQ'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $73),

    (mnemonic: 'PSLLW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f1),
    (mnemonic: 'PSLLW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f1),
    (mnemonic: 'PSLLW'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $71),
    (mnemonic: 'PSLLW'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $71),

    (mnemonic: 'PSQRTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $52),
    (mnemonic: 'PSQRTSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $52),

    (mnemonic: 'PSRAD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e2),
    (mnemonic: 'PSRAD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e2),
    (mnemonic: 'PSRAD'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $72),
    (mnemonic: 'PSRAD'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $72),

    (mnemonic: 'PSRAW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e1),
    (mnemonic: 'PSRAW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e1),
    (mnemonic: 'PSRAW'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $71),
    (mnemonic: 'PSRAW'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $71),

    (mnemonic: 'PSRLD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $d2),
    (mnemonic: 'PSRLD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d2),

    (mnemonic: 'PSRLD'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $72),
    (mnemonic: 'PSRLD'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $72),
    (mnemonic: 'PSRLDQ'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $73),

    (mnemonic: 'PSRLQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $d3),
    (mnemonic: 'PSRLQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d3),

    (mnemonic: 'PSRLQ'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $73),
    (mnemonic: 'PSRLQ'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $73),

    (mnemonic: 'PSRLW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $d1),
    (mnemonic: 'PSRLW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d1),

    (mnemonic: 'PSRLW'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_mm;
    paramtype2: par_imm8; bytes: 2; bt1: $0f; bt2: $71),
    (mnemonic: 'PSRLW'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $71),

    (mnemonic: 'PSUBB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f8),
    (mnemonic: 'PSUBB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f8),

    (mnemonic: 'PSUBD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $fa),
    (mnemonic: 'PSUBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $fa),

    (mnemonic: 'PSUBQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $fb),
    (mnemonic: 'PSUBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $fb),

    (mnemonic: 'PSUBSB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e8),
    (mnemonic: 'PSUBSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e8),

    (mnemonic: 'PSUBSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e9),
    (mnemonic: 'PSUBSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e9),

    (mnemonic: 'PSUBUSB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $d8),
    (mnemonic: 'PSUBUSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d8),

    (mnemonic: 'PSUBUSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $d9),
    (mnemonic: 'PSUBUSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $d9),

    (mnemonic: 'PSUBW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $f9),
    (mnemonic: 'PSUBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $f9),

    (mnemonic: 'PSUSB'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e8),
    (mnemonic: 'PSUSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e8),

    (mnemonic: 'PSUSW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $e9),
    (mnemonic: 'PSUSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $e9),

    (mnemonic: 'PTEST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 4; bt1: $66; bt2: $0f; bt3: $38; bt4: $17),

    (mnemonic: 'PUNPCKHBW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $68),
    (mnemonic: 'PUNPCKHBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $68),

    (mnemonic: 'PUNPCKHDQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $6a),
    (mnemonic: 'PUNPCKHDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $6a),

    (mnemonic: 'PUNPCKHQDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $6d),

    (mnemonic: 'PUNPCKHWD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $69),
    (mnemonic: 'PUNPCKHWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $69),

    (mnemonic: 'PUNPCKLBW'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $60),
    (mnemonic: 'PUNPCKLBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $60),

    (mnemonic: 'PUNPCKLDQ'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $62),
    (mnemonic: 'PUNPCKLDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $62),

    (mnemonic: 'PUNPCKLQDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $6c),

    (mnemonic: 'PUNPCKLWD'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64;
    bytes: 2; bt1: $0f; bt2: $61),
    (mnemonic: 'PUNPCKLWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $61),

    (mnemonic: 'PUSH'; opcode1: eo_ib; paramtype1: par_imm8; bytes: 1; bt1: $6a),
    (mnemonic: 'PUSH'; opcode1: eo_id; paramtype1: par_imm32; bytes: 1; bt1: $68),

    (mnemonic: 'PUSH'; opcode1: eo_prd; paramtype1: par_r32; bytes: 1; bt1: $50; W0: True),
    (mnemonic: 'PUSH'; opcode1: eo_prw; paramtype1: par_r16; bytes: 2; bt1: $66; bt2: $50),

    (mnemonic: 'PUSH'; opcode1: eo_reg6; paramtype1: par_rm32; bytes: 1; bt1: $ff),
    (mnemonic: 'PUSH'; opcode1: eo_reg6; paramtype1: par_rm16; bytes: 2; bt1: $66; bt2: $ff),

    (mnemonic: 'PUSH'; paramtype1: par_CS; bytes: 1; bt1: $0e),
    (mnemonic: 'PUSH'; paramtype1: par_ss; bytes: 1; bt1: $16),
    (mnemonic: 'PUSH'; paramtype1: par_ds; bytes: 1; bt1: $1e),
    (mnemonic: 'PUSH'; paramtype1: par_es; bytes: 1; bt1: $06),
    (mnemonic: 'PUSH'; paramtype1: par_fs; bytes: 2; bt1: $0f; bt2: $a0),
    (mnemonic: 'PUSH'; paramtype1: par_gs; bytes: 2; bt1: $0f; bt2: $a8),

    (mnemonic: 'PUSHA'; bytes: 2; bt1: $66; bt2: $60; invalidin64bit: True),
    (mnemonic: 'PUSHAD'; bytes: 1; bt1: $60; invalidin64bit: True),
    (mnemonic: 'PUSHALL'; bytes: 1; bt1: $60; invalidin64bit: True),
    (mnemonic: 'PUSHF'; bytes: 2; bt1: $66; bt2: $9c),
    (mnemonic: 'PUSHFD'; bytes: 1; bt1: $9c; invalidin64bit: True),
    (mnemonic: 'PUSHFQ'; bytes: 1; bt1: $9c; invalidin32bit: True),

    (mnemonic: 'PXOR'; opcode1: eo_reg; paramtype1: par_mm; paramtype2: par_mm_m64; bytes: 2; bt1: $0f; bt2: $ef),
    (mnemonic: 'PXOR'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $ef),

    (mnemonic: 'RCL'; opcode1: eo_reg2; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'RCL'; opcode1: eo_reg2; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'RCL'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'RCL'; opcode1: eo_reg2; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'RCL'; opcode1: eo_reg2; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'RCL'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'RCL'; opcode1: eo_reg2; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'RCL'; opcode1: eo_reg2; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'RCL'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'RCPPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $53),
    (mnemonic: 'RCPSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $53),

    (mnemonic: 'RCR'; opcode1: eo_reg3; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'RCR'; opcode1: eo_reg3; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'RCR'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'RCR'; opcode1: eo_reg3; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'RCR'; opcode1: eo_reg3; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'RCR'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'RCR'; opcode1: eo_reg3; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'RCR'; opcode1: eo_reg3; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'RCR'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'RDFSBASE'; opcode1: eo_reg0; paramtype1: par_r32; bytes: 3; bt1: $f3; bt2: $0f; bt3: $ae),
    (mnemonic: 'RDGSBASE'; opcode1: eo_reg1; paramtype1: par_r32; bytes: 3; bt1: $f3; bt2: $0f; bt3: $ae),

    (mnemonic: 'RDMSR'; bytes: 2; bt1: $0f; bt2: $32),
    (mnemonic: 'RDPMC'; bytes: 2; bt1: $0f; bt2: $33),

    (mnemonic: 'RDRAND'; opcode1: eo_reg6; paramtype1: par_r16; bytes: 3; bt1: $66; bt2: $0f; bt3: $c7),
    (mnemonic: 'RDRAND'; opcode1: eo_reg6; paramtype1: par_r32; bytes: 2; bt1: $0f; bt2: $c7),

    (mnemonic: 'RDSEED'; opcode1: eo_reg7; paramtype1: par_r16; bytes: 3; bt1: $66; bt2: $0f; bt3: $c7),
    (mnemonic: 'RDSEED'; opcode1: eo_reg7; paramtype1: par_r32; bytes: 2; bt1: $0f; bt2: $c7),

    (mnemonic: 'RDTSC'; bytes: 2; bt1: $0f; bt2: $31),
    (mnemonic: 'RDTSCP'; bytes: 3; bt1: $0f; bt2: $01; bt3: $f9),

    (mnemonic: 'RET'; bytes: 1; bt1: $c3),
    (mnemonic: 'RET'; bytes: 1; bt1: $cb),
    (mnemonic: 'RET'; opcode1: eo_iw; paramtype1: par_imm16; bytes: 1; bt1: $c2),
    (mnemonic: 'RETN'; bytes: 1; bt1: $c3),
    (mnemonic: 'RETN'; opcode1: eo_iw; paramtype1: par_imm16; bytes: 1; bt1: $c2),

    (mnemonic: 'ROL'; opcode1: eo_reg0; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'ROL'; opcode1: eo_reg0; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'ROL'; opcode1: eo_reg0; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'ROL'; opcode1: eo_reg0; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'ROL'; opcode1: eo_reg0; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'ROL'; opcode1: eo_reg0; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'ROL'; opcode1: eo_reg0; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'ROL'; opcode1: eo_reg0; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'ROL'; opcode1: eo_reg0; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'ROR'; opcode1: eo_reg1; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'ROR'; opcode1: eo_reg1; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'ROR'; opcode1: eo_reg1; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'ROR'; opcode1: eo_reg1; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'ROR'; opcode1: eo_reg1; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'ROR'; opcode1: eo_reg1; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'ROR'; opcode1: eo_reg1; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'ROR'; opcode1: eo_reg1; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'ROR'; opcode1: eo_reg1; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'RORX'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_rm32; paramtype3: par_imm8; bytes: 1; bt1: $f0; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F_3a),

    (mnemonic: 'ROUNDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $09),
    (mnemonic: 'ROUNDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $08),
    (mnemonic: 'ROUNDSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $0b),
    (mnemonic: 'ROUNDSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 4; bt1: $66; bt2: $0f; bt3: $3a; bt4: $0a),

    (mnemonic: 'RSM'; bytes: 2; bt1: $0f; bt2: $aa),

    (mnemonic: 'RSQRTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $52),
    (mnemonic: 'RSQRTSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $52),

    (mnemonic: 'SAHF'; bytes: 1; bt1: $9e),

    (mnemonic: 'SAL'; opcode1: eo_reg4; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'SAL'; opcode1: eo_reg4; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'SAL'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'SAL'; opcode1: eo_reg4; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'SAL'; opcode1: eo_reg4; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'SAL'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'SAL'; opcode1: eo_reg4; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'SAL'; opcode1: eo_reg4; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'SAL'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'SAR'; opcode1: eo_reg7; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'SAR'; opcode1: eo_reg7; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'SAR'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'SAR'; opcode1: eo_reg7; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'SAR'; opcode1: eo_reg7; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'SAR'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'SAR'; opcode1: eo_reg7; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'SAR'; opcode1: eo_reg7; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'SAR'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'SARX'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_rm32; bytes: 1; bt1: $f7; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F_38; vex_extra_param: 3),

    (mnemonic: 'SBB'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $1c),
    (mnemonic: 'SBB'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $1d),
    (mnemonic: 'SBB'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $1d),
    (mnemonic: 'SBB'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $80),
    (mnemonic: 'SBB'; opcode1: eo_reg3; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $80),
    (mnemonic: 'SBB'; opcode1: eo_reg3; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'SBB'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'SBB'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),
    (mnemonic: 'SBB'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $18),
    (mnemonic: 'SBB'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $19),
    (mnemonic: 'SBB'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $19),
    (mnemonic: 'SBB'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $1a),
    (mnemonic: 'SBB'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $1b),
    (mnemonic: 'SBB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $1b),

    (mnemonic: 'SCASB'; bytes: 1; bt1: $ae),
    (mnemonic: 'SCASD'; bytes: 1; bt1: $af),
    (mnemonic: 'SCASQ'; bytes: 2; bt1: $af; W1: True),
    (mnemonic: 'SCASW'; bytes: 2; bt1: $66; bt2: $af),

    (mnemonic: 'SETA'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $97; defaulttype: True),
    (mnemonic: 'SETAE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $93; defaulttype: True),
    (mnemonic: 'SETB'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $92; defaulttype: True),
    (mnemonic: 'SETBE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $96; defaulttype: True),
    (mnemonic: 'SETC'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $92; defaulttype: True),
    (mnemonic: 'SETE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $94; defaulttype: True),
    (mnemonic: 'SETG'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9f; defaulttype: True),
    (mnemonic: 'SETGE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9d; defaulttype: True),
    (mnemonic: 'SETL'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9c; defaulttype: True),
    (mnemonic: 'SETLE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9e; defaulttype: True),
    (mnemonic: 'SETNA'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $96; defaulttype: True),

    (mnemonic: 'SETNAE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $92; defaulttype: True),
    (mnemonic: 'SETNB'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $93; defaulttype: True),
    (mnemonic: 'SETNBE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $97; defaulttype: True),
    (mnemonic: 'SETNC'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $93; defaulttype: True),
    (mnemonic: 'SETNE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $95; defaulttype: True),
    (mnemonic: 'SETNG'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9e; defaulttype: True),
    (mnemonic: 'SETNGE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9c; defaulttype: True),
    (mnemonic: 'SETNL'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9d; defaulttype: True),
    (mnemonic: 'SETNLE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9f; defaulttype: True),
    (mnemonic: 'SETNO'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $91; defaulttype: True),
    (mnemonic: 'SETNP'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9b; defaulttype: True),

    (mnemonic: 'SETNS'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $99; defaulttype: True),
    (mnemonic: 'SETNZ'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $95; defaulttype: True),
    (mnemonic: 'SETO'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $90; defaulttype: True),
    (mnemonic: 'SETP'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9a; defaulttype: True),
    (mnemonic: 'SETPE'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9a; defaulttype: True),
    (mnemonic: 'SETPO'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $9b; defaulttype: True),
    (mnemonic: 'SETS'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $98; defaulttype: True),
    (mnemonic: 'SETZ'; opcode1: eo_reg; paramtype1: par_rm8; bytes: 2; bt1: $0f; bt2: $94; defaulttype: True),

    (mnemonic: 'SFENCE'; bytes: 3; bt1: $0f; bt2: $ae; bt3: $f8),

    (mnemonic: 'SGDT'; opcode1: eo_reg0; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $01),

    (mnemonic: 'SHL'; opcode1: eo_reg4; paramtype1: par_rm32; bytes: 1; bt1: $d1),
    (mnemonic: 'SHL'; opcode1: eo_reg4; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'SHL'; opcode1: eo_reg4; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'SHL'; opcode1: eo_reg4; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'SHL'; opcode1: eo_reg4; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'SHL'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'SHL'; opcode1: eo_reg4; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'SHL'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'SHL'; opcode1: eo_reg4; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'SHL'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'SHLD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_r16; paramtype3: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $a4),
    (mnemonic: 'SHLD'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16;
    paramtype3: par_cl; bytes: 3; bt1: $66; bt2: $0f; bt3: $a5),

    (mnemonic: 'SHLD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_r32; paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $a4),
    (mnemonic: 'SHLD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32;
    paramtype3: par_cl; bytes: 2; bt1: $0f; bt2: $a5),

    (mnemonic: 'SHLX'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_rm32; bytes: 1; bt1: $f7; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 3),

    (mnemonic: 'SHR'; opcode1: eo_reg5; paramtype1: par_rm8; paramtype2: par_1; bytes: 1; bt1: $d0),
    (mnemonic: 'SHR'; opcode1: eo_reg5; paramtype1: par_rm8; paramtype2: par_cl; bytes: 1; bt1: $d2),
    (mnemonic: 'SHR'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $c0),

    (mnemonic: 'SHR'; opcode1: eo_reg5; paramtype1: par_rm16; paramtype2: par_1; bytes: 2; bt1: $66; bt2: $d1),
    (mnemonic: 'SHR'; opcode1: eo_reg5; paramtype1: par_rm16; paramtype2: par_cl; bytes: 2; bt1: $66; bt2: $d3),
    (mnemonic: 'SHR'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $c1),

    (mnemonic: 'SHR'; opcode1: eo_reg5; paramtype1: par_rm32; bytes: 1; bt1: $d1),
    (mnemonic: 'SHR'; opcode1: eo_reg5; paramtype1: par_rm32; paramtype2: par_1; bytes: 1; bt1: $d1),
    (mnemonic: 'SHR'; opcode1: eo_reg5; paramtype1: par_rm32; paramtype2: par_cl; bytes: 1; bt1: $d3),
    (mnemonic: 'SHR'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $c1),

    (mnemonic: 'SHRD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_r32; paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $ac),
    (mnemonic: 'SHRD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32;
    paramtype3: par_cl; bytes: 2; bt1: $0f; bt2: $ad),

    (mnemonic: 'SHRX'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_r32;
    paramtype2: par_rm32; bytes: 1; bt1: $f7; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F_38; vex_extra_param: 3),

    (mnemonic: 'SHUFPD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m128; paramtype3: par_imm8; bytes: 3; bt1: $66; bt2: $0f; bt3: $c6),
    (mnemonic: 'SHUFPS'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm_m128; paramtype3: par_imm8; bytes: 2; bt1: $0f; bt2: $c6),

    (mnemonic: 'SIDT'; opcode1: eo_reg1; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $01),
    (mnemonic: 'SLDT'; opcode1: eo_reg0; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $00),

    (mnemonic: 'SMSW'; opcode1: eo_reg4; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $01),

    (mnemonic: 'SQRTPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $51),
    (mnemonic: 'SQRTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $51),
    (mnemonic: 'SQRTSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $51),
    (mnemonic: 'SQRTSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $51),

    (mnemonic: 'STC'; bytes: 1; bt1: $f9),
    (mnemonic: 'STD'; bytes: 1; bt1: $fd),
    (mnemonic: 'STI'; bytes: 1; bt1: $fb),

    (mnemonic: 'STMXCSR'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $ae),

    (mnemonic: 'STOSB'; bytes: 1; bt1: $aa),
    (mnemonic: 'STOSD'; bytes: 1; bt1: $ab),
    (mnemonic: 'STOSQ'; bytes: 1; bt1: $ab; W1: True),
    (mnemonic: 'STOSW'; bytes: 2; bt1: $66; bt2: $ab),

    (mnemonic: 'STR'; opcode1: eo_reg1; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $00),

    (mnemonic: 'SUB'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $2c),
    (mnemonic: 'SUB'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $2d),
    (mnemonic: 'SUB'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $2d),
    (mnemonic: 'SUB'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $80),
    (mnemonic: 'SUB'; opcode1: eo_reg5; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $81),
    (mnemonic: 'SUB'; opcode1: eo_reg5; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'SUB'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'SUB'; opcode1: eo_reg5; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),
    (mnemonic: 'SUB'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $28),
    (mnemonic: 'SUB'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $29),
    (mnemonic: 'SUB'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $29),
    (mnemonic: 'SUB'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $2a),
    (mnemonic: 'SUB'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $2b),
    (mnemonic: 'SUB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $2b),

    (mnemonic: 'SUBPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $5c),
    (mnemonic: 'SUBPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $5c),
    (mnemonic: 'SUBSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $f2; bt2: $0f; bt3: $5c),
    (mnemonic: 'SUBSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 3; bt1: $f3; bt2: $0f; bt3: $5c),
    (mnemonic: 'SWAPGS'; bytes: 3; bt1: $0f; bt2: $01; bt3: $f8),

    (mnemonic: 'SYSCALL'; bytes: 2; bt1: $0f; bt2: $05),
    (mnemonic: 'SYSENTER'; bytes: 2; bt1: $0f; bt2: $34),
    (mnemonic: 'SYSEXIT'; bytes: 2; bt1: $0f; bt2: $35),

    (mnemonic: 'TEST'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $a8),
    (mnemonic: 'TEST'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $a9),
    (mnemonic: 'TEST'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $a9),

    (mnemonic: 'TEST'; opcode1: eo_reg0; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $f6),
    (mnemonic: 'TEST'; opcode1: eo_reg0; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $f7),
    (mnemonic: 'TEST'; opcode1: eo_reg0; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $f7),

    (mnemonic: 'TEST'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $84),
    (mnemonic: 'TEST'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $85),
    (mnemonic: 'TEST'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $85),

    (mnemonic: 'TZCNT'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16;
    bytes: 4; bt1: $66; bt2: $F3; bt3: $0f; bt4: $bc),
    (mnemonic: 'TZCNT'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 3; bt1: $F3; bt2: $0f; bt3: $bc),

    (mnemonic: 'UCOMISD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $2e),
    (mnemonic: 'UCOMISS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 2; bt1: $0f; bt2: $2e),

    (mnemonic: 'UD2'; bytes: 2; bt1: $0f; bt2: $0b),

    (mnemonic: 'UNPCKHPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $15),
    (mnemonic: 'UNPCKHPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $15),

    (mnemonic: 'UNPCKLPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $14),
    (mnemonic: 'UNPCKLPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $14),

    (mnemonic: 'VADDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $58; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $58; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $58; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $58; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m64;
    bytes: 1; bt1: $58; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m32;
    bytes: 1; bt1: $58; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDSUBPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $d0; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDSUBPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $d0; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDSUBPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $d0; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VADDSUBPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $d0; hasvex: True; vex_l: 1; vex_opcode_extension: oe_F2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VAEKEYGENASSIST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_imm8; bytes: 1; bt1: $df; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f_3a; vex_extra_param: 0),
    (mnemonic: 'VAESDEC'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $de; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 2),
    (mnemonic: 'VAESDECLAST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $df; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 2),
    (mnemonic: 'VAESENC'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $dc; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 2),
    (mnemonic: 'VAESENCLAST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $dd; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 2),
    (mnemonic: 'VAESIMC'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $db; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f_38; vex_extra_param: 2),
    (mnemonic: 'VANDNPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $55; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VANDNPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $55; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VANDNPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $55; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f;
    vex_extra_param: 2),
    (mnemonic: 'VANDNPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $55; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f;
    vex_extra_param: 2),
    (mnemonic: 'VANDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $54; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VANDPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $54; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VANDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $54; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VANDPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $54; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VBLENDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $0d; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VBLENDPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $0d; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VBLENDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $0c; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VBLENDPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $0c; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VBLENDVPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_xmm; bytes: 1; bt1: $4b; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VBLENDVPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_ymm; bytes: 1; bt1: $4b; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VBLENDVPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_xmm; bytes: 1; bt1: $4a; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VBLENDVPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_ymm; bytes: 1; bt1: $4a; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VBROADCASTF128'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_m128;
    bytes: 1; bt1: $1a; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VBROADCASTSD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $19; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VBROADCASTSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $18; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VBROADCASTSS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $18; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VCMPPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $c2; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VCMPPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $c2; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VCMPPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $c2; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VCMPPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $c2; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VCMPSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; paramtype4: par_imm8; bytes: 1; bt1: $c2; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VCMPSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; paramtype4: par_imm8; bytes: 1; bt1: $c2; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VCOMISD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $2f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCOMISS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $2f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTDQ2PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $e6; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTDQ2PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $e6; hasvex: True; vex_l: 1; vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTDQ2PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $5b; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTDQ2PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $5b; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTPD2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $e6; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTPD2DQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $e6; hasvex: True; vex_l: 1; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTPD2PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $5a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTPD2PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $5a; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTPH2PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $13; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VCVTPH2PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $13; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VCVTPS2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $5b; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTPS2DQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $5b; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTPS2PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $5a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTPS2PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $5a; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTPS2PH'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_ymm;
    paramtype3: par_imm8; bytes: 1; bt1: $1d; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VCVTPS2PH'; opcode1: eo_reg; paramtype1: par_xmm_m64; paramtype2: par_xmm;
    paramtype3: par_imm8; bytes: 1; bt1: $1d; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),

    (mnemonic: 'VCVTSD2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $2d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTSD2SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $5a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VCVTSI2SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_rm32;
    bytes: 1; bt1: $2a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VCVTSI2SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_rm32;
    bytes: 1; bt1: $2a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VCVTSS2SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $5a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),

    (mnemonic: 'VCVTSS2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $2d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTTPD2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $e6; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTTPD2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $e6; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTTPS2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $5b; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTTPS2DQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $5b; hasvex: True; vex_l: 1; vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F),

    (mnemonic: 'VCVTTSD2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $2c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F),
    (mnemonic: 'VCVTTSS2SI'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $2c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F),

    (mnemonic: 'VDIVPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VDIVPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5e; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),

    (mnemonic: 'VDIVPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VDIVPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5e; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),

    (mnemonic: 'VDIVSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m64;
    bytes: 1; bt1: $5e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VDIVSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m32;
    bytes: 1; bt1: $5e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),

    (mnemonic: 'VDPPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $41; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VDPPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $40; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VDPPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $40; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VERR'; opcode1: eo_reg4; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $00),
    (mnemonic: 'VERW'; opcode1: eo_reg5; paramtype1: par_rm16; bytes: 2; bt1: $0f; bt2: $00),

    (mnemonic: 'VEXTRACTF128'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_ymm;
    paramtype3: par_imm8; bytes: 1; bt1: $19; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VEXTRACTI128'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_ymm;
    paramtype3: par_imm8; bytes: 1; bt1: $39; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VEXTRACTPS'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_xmm; paramtype3: par_imm8;
    bytes: 1; bt1: $17; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VFMADD132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $98; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $98; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $98; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $98; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD132SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $99; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD132SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $99; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A8; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A8; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A8; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A8; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD213SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $A9; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD213SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $A9; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B8; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B8; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B8; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B8; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD231SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $B9; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADD231SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $B9; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VFMADDSUB132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $96; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $96; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $96; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $96; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A6; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A6; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A6; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A6; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B6; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B6; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B6; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMADDSUB231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B6; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VFMSUB132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $9A; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $9A; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $9A; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $9A; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB132SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $9B; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB132SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $9B; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $AA; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $AA; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $AA; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $AA; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB213SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $AB; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB213SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $AB; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $BA; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $BA; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $BA; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $BA; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB231SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $BB; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUB231SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $BB; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VFMSUBADD132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $97; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $97; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $97; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $97; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A7; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A7; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A7; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A7; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B7; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B7; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B7; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFMSUBADD231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B7; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VFNMADD132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $9C; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $9C; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $9C; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $9C; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD132SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $9D; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD132SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $9D; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $AC; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $AC; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $AC; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $AC; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD213SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $AD; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD213SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $AD; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $BC; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $BC; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $BC; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $BC; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD231SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $BD; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADD231SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $BD; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VFNMADDSUB132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $96; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $96; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $96; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $96; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A6; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A6; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A6; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A6; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B6; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B6; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B6; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMADDSUB231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B6; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VFNMSUB132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $9E; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $9E; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $9E; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $9E; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB132SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $9F; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB132SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $9F; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $AE; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $AE; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $AE; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $AE; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB213SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $AF; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB213SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $AF; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $BE; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $BE; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $BE; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $BE; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB231SD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m64; bytes: 1; bt1: $BF; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUB231SS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; bytes: 1; bt1: $BF; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VFNMSUBADD132PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $97; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD132PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $97; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD132PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $97; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD132PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $97; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD213PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A7; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD213PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A7; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD213PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $A7; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD213PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $A7; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD231PD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B7; W1: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD231PD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B7; W1: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD231PS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $B7; W0: True; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VFNMSUBADD231PS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $B7; W0: True; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VGATHERDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm32x; paramtype3: par_xmm;
    bytes: 1; bt1: $92; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VGATHERQPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm64x; paramtype3: par_xmm;
    bytes: 1; bt1: $93; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VGATHERDPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_vm32x; paramtype3: par_ymm;
    bytes: 1; bt1: $92; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VGATHERQPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_vm64y; paramtype3: par_ymm;
    bytes: 1; bt1: $93; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VGATHERDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm32x; paramtype3: par_xmm;
    bytes: 1; bt1: $92; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VGATHERQPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm64x; paramtype3: par_xmm;
    bytes: 1; bt1: $93; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VGATHERDPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_vm32x; paramtype3: par_ymm;
    bytes: 1; bt1: $92; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VGATHERQPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm64y; paramtype3: par_xmm;
    bytes: 1; bt1: $93; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERDD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm32x; paramtype3: par_xmm;
    bytes: 1; bt1: $90; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERQD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm64x; paramtype3: par_xmm;
    bytes: 1; bt1: $91; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERDD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_vm32x; paramtype3: par_ymm;
    bytes: 1; bt1: $90; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERQD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_vm64y; paramtype3: par_ymm;
    bytes: 1; bt1: $91; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm32x; paramtype3: par_xmm;
    bytes: 1; bt1: $90; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERQQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm64x; paramtype3: par_xmm;
    bytes: 1; bt1: $91; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERDQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_vm32x; paramtype3: par_ymm;
    bytes: 1; bt1: $90; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),
    (mnemonic: 'VPGATHERQQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_vm64y; paramtype3: par_xmm;
    bytes: 1; bt1: $91; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 3; vex_sib: True),

    (mnemonic: 'VHADDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $7c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VHADDPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $7c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VHADDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $7c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VHADDPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $7c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VHSUBPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $7d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VHSUBPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $7d; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VHSUBPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $7d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VHSUBPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $7d; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VINSERTF128'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $18; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VINSERTI128'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $38; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VINSERTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m32; paramtype4: par_imm8; bytes: 1; bt1: $21; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VLDDQU'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m128;
    bytes: 1; bt1: $f0; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F),
    (mnemonic: 'VLDDQU'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m256;
    bytes: 1; bt1: $f0; hasvex: True; vex_l: 1; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0F),

    (mnemonic: 'VLDMXCSR'; opcode1: eo_reg2; paramtype1: par_m32; bytes: 1; bt1: $ae; W0: True;
    hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),
    (mnemonic: 'VMASKMOVDQU'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    bytes: 1; bt1: $f7; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VMASKMOVPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $2d; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VMASKMOVPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $2d; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VMASKMOVPD'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm; paramtype3: par_xmm;
    bytes: 1; bt1: $2f; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VMASKMOVPD'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm; paramtype3: par_ymm;
    bytes: 1; bt1: $2f; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VMASKMOVPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $2c; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VMASKMOVPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $2c; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VMASKMOVPS'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm; paramtype3: par_xmm;
    bytes: 1; bt1: $2e; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VMASKMOVPS'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm; paramtype3: par_ymm;
    bytes: 1; bt1: $2e; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VMAXPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMAXPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMAXPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMAXPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMAXSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m64;
    bytes: 1; bt1: $5f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMAXSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m32;
    bytes: 1; bt1: $5f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VMCALL'; bytes: 3; bt1: $0f; bt2: $01; bt3: $c1),
    (mnemonic: 'VMCLEAR'; opcode1: eo_reg6; paramtype1: par_m64; bytes: 3; bt1: $66; bt2: $0f; bt3: $c7),

    (mnemonic: 'VMINPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMINPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5d; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMINPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMINPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5d; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMINSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m64;
    bytes: 1; bt1: $5d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMINSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m32;
    bytes: 1; bt1: $5d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VMLAUNCH'; bytes: 3; bt1: $0f; bt2: $01; bt3: $c2),

    (mnemonic: 'VMOVAPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $28; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVAPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $28; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVAPD'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $29; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVAPD'; opcode1: eo_reg; paramtype1: par_ymm_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $29; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVAPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $28; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVAPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $28; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVAPS'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $29; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVAPS'; opcode1: eo_reg; paramtype1: par_ymm_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $29; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_rm32;
    bytes: 1; bt1: $6e; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_xmm;
    bytes: 1; bt1: $7e; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVDDUP'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $12; hasvex: True; vex_opcode_extension: oe_f2; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVDDUP'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $12; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f2; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVDQA'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $6f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVDQA'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $6f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVDQA'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $7f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVDQA'; opcode1: eo_reg; paramtype1: par_ymm_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $7f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVDQU'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $6f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVDQU'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $6f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVDQU'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $7f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVDQU'; opcode1: eo_reg; paramtype1: par_ymm_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $7f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVHLPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm;
    bytes: 1; bt1: $12; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVHPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_m64; bytes: 1; bt1: $16; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVHPD'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm;
    bytes: 1; bt1: $17; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVHPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_m64; bytes: 1; bt1: $16; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVHPS'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm;
    bytes: 1; bt1: $17; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVLHPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm; bytes: 1; bt1: $16; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),

    (mnemonic: 'VMOVLPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_m64; bytes: 1; bt1: $12; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVLPD'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm;
    bytes: 1; bt1: $13; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVLPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_m64; bytes: 1; bt1: $12; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVLPS'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm;
    bytes: 1; bt1: $13; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVMSKPD'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm;
    bytes: 1; bt1: $50; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVMSKPD'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_ymm;
    bytes: 1; bt1: $50; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVMSKPS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm;
    bytes: 1; bt1: $50; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVMSKPS'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_ymm;
    bytes: 1; bt1: $50; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVNTDQ'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $e7; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VMOVNTDQ'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $e7; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VMOVNTDQA'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m128;
    bytes: 1; bt1: $2a; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VMOVNTDQA'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_m256;
    bytes: 1; bt1: $2a; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VMOVNTPD'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $2b; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VMOVNTPD'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $2b; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VMOVNTPS'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $2b; hasvex: True; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),
    (mnemonic: 'VMOVNTPS'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $2b; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),

    (mnemonic: 'VMOVQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $7e; hasvex: True; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVQ'; opcode1: eo_reg; paramtype1: par_xmm_m64; paramtype2: par_xmm;
    bytes: 1; bt1: $d6; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_rm32;
    bytes: 1; bt1: $6e; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVQ'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_xmm;
    bytes: 1; bt1: $7e; hasvex: True; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm; bytes: 1; bt1: $10; hasvex: True; vex_opcode_extension: oe_F2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m64;
    bytes: 1; bt1: $10; hasvex: True; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm; bytes: 1; bt1: $11; hasvex: True; vex_opcode_extension: oe_F2;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVSD'; opcode1: eo_reg; paramtype1: par_m64; paramtype2: par_xmm;
    bytes: 1; bt1: $11; hasvex: True; vex_opcode_extension: oe_F2; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVSHDUP'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $16; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVSHDUP'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $16; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVSLDUP'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $12; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVSLDUP'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $12; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm; bytes: 1; bt1: $10; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_m32;
    bytes: 1; bt1: $10; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm; bytes: 1; bt1: $11; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VMOVSS'; opcode1: eo_reg; paramtype1: par_m32; paramtype2: par_xmm;
    bytes: 1; bt1: $11; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVUPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $10; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVUPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $10; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVUPD'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $11; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVUPD'; opcode1: eo_reg; paramtype1: par_ymm_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $11; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMOVUPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $10; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVUPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $10; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVUPS'; opcode1: eo_reg; paramtype1: par_xmm_m128; paramtype2: par_xmm;
    bytes: 1; bt1: $11; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),
    (mnemonic: 'VMOVUPS'; opcode1: eo_reg; paramtype1: par_ymm_m256; paramtype2: par_ymm;
    bytes: 1; bt1: $11; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f),

    (mnemonic: 'VMPSADBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $42; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VMPSADBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $42; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VMPTRLD'; opcode1: eo_reg6; paramtype1: par_m64; bytes: 2; bt1: $0f; bt2: $c7),
    (mnemonic: 'VMPTRST'; opcode1: eo_reg7; paramtype1: par_m64; bytes: 2; bt1: $0f; bt2: $c7),

    (mnemonic: 'VMREAD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32;
    bytes: 2; bt1: $0f; bt2: $78; W0: True),
    (mnemonic: 'VMRESUME'; bytes: 3; bt1: $0f; bt2: $01; bt3: $c3),

    (mnemonic: 'VMULPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMULPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMULPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMULPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMULSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMULSD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMULSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VMULSS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VMWRITE'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32;
    bytes: 2; bt1: $0f; bt2: $79; W0: True),
    (mnemonic: 'VMXOFF'; bytes: 3; bt1: $0f; bt2: $01; bt3: $c4),
    (mnemonic: 'VMXON'; opcode1: eo_reg6; paramtype1: par_m64; bytes: 3; bt1: $f3; bt2: $0f; bt3: $c7),

    (mnemonic: 'VORPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $56; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VORPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $56; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VORPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $56; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f;
    vex_extra_param: 2),
    (mnemonic: 'VORPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $56; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0f;
    vex_extra_param: 2),

    (mnemonic: 'VPABSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $1c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPABSB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $1c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPABSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $1e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPABSD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $1e; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPABSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $1d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPABSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $1d; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VPACKSSDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $6b; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VPACKSSDW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $6b; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VPACKSSWB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $63; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VPACKSSWB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $63; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VPACKUSDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $2b; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPACKUSDW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $2b; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPACKUSWB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $67; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPACKUSWB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $67; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPADDB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $fc; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $fc; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $fe; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $fe; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $d4; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $d4; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPADDSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $ec; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDSB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $ec; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $ed; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $ed; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPADDUSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $dc; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPADDUSB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $dc; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPADDUSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $dd; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPADDUSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $dd; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPADDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $fd; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPADDW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $fd; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPALIGNR'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $0f; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VPALIGNR'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $0f; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VPAND'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $db; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPAND'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $db; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPANDN'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $df; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPANDN'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $df; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPAVGB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $e0; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPAVGB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $e0; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPAVGW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $e3; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPAVGW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $e3; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPBLEND'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $02; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VPBLEND'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $02; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VPBLENDVB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_xmm; bytes: 1; bt1: $10; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPBLENDVB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_ymm; bytes: 1; bt1: $10; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPBLENDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $0e; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VPBLENDW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $0e; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VPBROADCASTB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m8;
    bytes: 1; bt1: $78; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m8;
    bytes: 1; bt1: $78; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $58; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $58; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTI128'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_m128;
    bytes: 1; bt1: $50; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $59; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m16;
    bytes: 1; bt1: $79; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPBROADCASTW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m16;
    bytes: 1; bt1: $79; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VPCLMULQDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $44; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VPCMPEQB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $74; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPEQB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $74; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPEQD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $76; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPEQD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $76; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPEQQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $29; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPCMPEQQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $29; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPCMPEQW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $75; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPEQW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $75; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPCMPESTRI'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_imm8;
    bytes: 1; bt1: $61; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VPCMPESTRM'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_imm8;
    bytes: 1; bt1: $60; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),

    (mnemonic: 'VPCMPGTB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $64; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPGTB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $64; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPGTD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $66; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPGTD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $66; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPGTQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $37; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPCMPGTQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $37; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPCMPGTW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $65; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPCMPGTW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $65; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPCMPISTRI'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $63; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VPCMPISTRM'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $62; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_3A),

    (mnemonic: 'VPERM2F128'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $06; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VPERM2I128'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $46; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A; vex_extra_param: 2),
    (mnemonic: 'VPERMD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $36; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPERMILPD'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm; paramtype3: par_xmm;
    bytes: 1; bt1: $0d; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPERMILPD'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm; paramtype3: par_ymm;
    bytes: 1; bt1: $0d; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPERMILPD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_m128;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $05; W1: True; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VPERMILPD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_m256;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $05; W1: True; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VPERMILPS'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm; paramtype3: par_xmm;
    bytes: 1; bt1: $0c; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPERMILPS'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm; paramtype3: par_ymm;
    bytes: 1; bt1: $0c; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPERMILPS'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_m128;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $04; W1: True; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VPERMILPS'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_m256;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $04; W1: True; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VPERMPD'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm_m256; paramtype3: par_imm8; bytes: 1; bt1: $01; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VPERMPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $16; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPERMQ'; opcode1: eo_reg; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm_m256; paramtype3: par_imm8; bytes: 1; bt1: $00; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),

    (mnemonic: 'VPEXTRB'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_xmm; paramtype3: par_imm8;
    bytes: 1; bt1: $14; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VPEXTRD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_xmm; paramtype3: par_imm8;
    bytes: 1; bt1: $16; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VPEXTRQ'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_ymm; paramtype3: par_imm8;
    bytes: 1; bt1: $16; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VPEXTRW'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm; paramtype3: par_imm8;
    bytes: 1; bt1: $c5; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VPEXTRW'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_xmm; paramtype3: par_imm8;
    bytes: 1; bt1: $15; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),

    (mnemonic: 'VPHADDD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $02; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPHADDD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $02; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPHADDSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $03; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPHADDSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $03; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPHADDW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $01; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPHADDW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $01; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),

    (mnemonic: 'VPHMINPOSUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $41; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VPHSUBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $06; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPHSUBD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $06; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPHSUBSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $07; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPHSUBSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $07; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPHSUBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $05; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPHSUBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $05; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),

    (mnemonic: 'VPINSRB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_r32_m8; paramtype4: par_imm8; bytes: 1; bt1: $20; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VPINSRD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_rm32; paramtype4: par_imm8; bytes: 1; bt1: $22; W0: True; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3A),
    (mnemonic: 'VPINSRW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_r32_m16; paramtype4: par_imm8; bytes: 1; bt1: $c4; W1: True; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VPMADDUBSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $04; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMADDUBSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $04; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VPMADDWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $f5; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPMADDWD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $f5; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPMASKMOVD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $8c; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMASKMOVD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $8c; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMASKMOVD'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm; paramtype3: par_xmm;
    bytes: 1; bt1: $8e; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMASKMOVD'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm; paramtype3: par_ymm;
    bytes: 1; bt1: $8e; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VPMASKMOVQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $8c; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMASKMOVQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $8c; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMASKMOVQ'; opcode1: eo_reg; paramtype1: par_m128; paramtype2: par_xmm; paramtype3: par_xmm;
    bytes: 1; bt1: $8e; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMASKMOVQ'; opcode1: eo_reg; paramtype1: par_m256; paramtype2: par_ymm; paramtype3: par_ymm;
    bytes: 1; bt1: $8e; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VPMAXSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $3c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXSB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $3c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $3d; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXSD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $3d; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $ee; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $ee; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXUB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $de; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXUB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $de; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXUD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $3f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXUD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $3f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $3e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMAXUW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $3e; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),

    (mnemonic: 'VPMINSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $38; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMINSB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $38; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMINSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $39; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMINSD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $39; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMINSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $ea; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMINSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $ea; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMINUB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $da; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMINUB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $da; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMINUD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $3b; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMINUD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $3b; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMINUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $3a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMINUW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $3a; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),

    (mnemonic: 'VPMOVMSKB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_xmm;
    bytes: 1; bt1: $d7; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VPMOVMSKB'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_ymm;
    bytes: 1; bt1: $d7; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VPMOVSXBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $21; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXBD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $21; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m16;
    bytes: 1; bt1: $22; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXBQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m16;
    bytes: 1; bt1: $22; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $20; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $20; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $25; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXDQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $25; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $23; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXWD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $23; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXWQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $24; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVSXWQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $24; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VPMOVZXBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $31; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXBD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $31; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m16;
    bytes: 1; bt1: $32; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXBQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m16;
    bytes: 1; bt1: $32; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $30; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $30; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $35; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXDQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $35; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXWD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $33; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXWD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $33; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXWQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $34; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPMOVZXWQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $34; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VPMULDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $28; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMULDQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $28; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),

    (mnemonic: 'VPMULHRSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $0b; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMULHRSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $0b; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPMULHUW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $e4; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPMULHUW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $e4; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPMULHW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $e5; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMULHW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $e5; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPMULLD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $40; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMULLD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $40; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPMULLW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $d5; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMULLW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $d5; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPMULUDQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $f4; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPMULUDQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $f4; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPOR'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $eb; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPOR'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $eb; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSADBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $f6; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSADBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $f6; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSHUFB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $00; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPSHUFB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $00; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPSHUFD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $70; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F),
    (mnemonic: 'VPSHUFD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    paramtype3: par_imm8; bytes: 1; bt1: $70; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F),
    (mnemonic: 'VPSHUFHW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $70; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0F),
    (mnemonic: 'VPSHUFHW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    paramtype3: par_imm8; bytes: 1; bt1: $70; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3;
    vex_leading_opcode: lo_0F),
    (mnemonic: 'VPSHUFLW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $70; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F),
    (mnemonic: 'VPSHUFLW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    paramtype3: par_imm8; bytes: 1; bt1: $70; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f2;
    vex_leading_opcode: lo_0F),

    (mnemonic: 'VPSIGNB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $08; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPSIGNB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $08; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPSIGND'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $0a; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPSIGND'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $0a; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPSIGNW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $09; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),
    (mnemonic: 'VPSIGNW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $09; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38;
    vex_extra_param: 2),

    (mnemonic: 'VPSLLD'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $72; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSLLD'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $72; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSLLD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $f2; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSLLD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $f2; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSLLDQ'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSLLDQ'; opcode1: eo_reg7; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),

    (mnemonic: 'VPSLLQ'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSLLQ'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSLLQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $f3; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSLLQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $f3; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSLLVD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $8c; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPSLLVD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $8c; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPSLLVQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $8c; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPSLLVQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $8c; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VPSLLW'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $71; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSLLW'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $71; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSLLW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $f1; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSLLW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $f1; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSRAD'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $72; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRAD'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $72; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRAD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $e2; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSRAD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $e2; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSRAVD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $46; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPSRAVD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $46; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VPSRAW'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $71; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRAW'; opcode1: eo_reg4; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $71; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRAW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $e1; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSRAW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $e1; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSRLD'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $72; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRLD'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $72; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRLD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $d2; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSRLD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $d2; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSRLDQ'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRLDQ'; opcode1: eo_reg3; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),

    (mnemonic: 'VPSRLQ'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRLQ'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $73; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRLQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $d3; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSRLQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $d3; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSRLVD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $45; W0: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPSRLVD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $45; W0: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPSRLVQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_m128;
    bytes: 1; bt1: $45; W1: True; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),
    (mnemonic: 'VPSRLVQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_m256;
    bytes: 1; bt1: $45; W1: True; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0F_38; vex_extra_param: 2),

    (mnemonic: 'VPSRLW'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_xmm;
    paramtype2: par_xmm; paramtype3: par_imm8; bytes: 1; bt1: $71; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRLW'; opcode1: eo_reg2; opcode2: eo_ib; paramtype1: par_ymm;
    paramtype2: par_ymm; paramtype3: par_imm8; bytes: 1; bt1: $71; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 1),
    (mnemonic: 'VPSRLW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $d1; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSRLW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $d1; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSUBB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $f8; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $f8; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $fa; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $fa; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $fb; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $fb; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSUBSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $e8; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBSB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $e8; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $e9; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $e9; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPSUBUSB'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $d8; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPSUBUSB'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $d8; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPSUBUSW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $d9; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPSUBUSW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $d9; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPSUBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $f9; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPSUBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $f9; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VPTEST'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $17; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VPTEST'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $17; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VPUNPCKHBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $69; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKHBD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $69; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKHBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $6a; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKHBQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $6a; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKHBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $68; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKHBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $68; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPUNPCKLBD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $61; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKLBD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $61; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKLBQ'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $62; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKLBQ'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $62; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKLBW'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $60; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VPUNPCKLBW'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $60; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VPXOR'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $ef; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VPXOR'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $ef; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VRCPPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $53; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VRCPPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $53; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VRCPSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $53; hasvex: True; vex_l: 0; vex_opcode_extension: oe_F3; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VROUNDPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $09; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VROUNDPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $08; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a),
    (mnemonic: 'VROUNDSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $0b; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a; vex_extra_param: 2),
    (mnemonic: 'VROUNDSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $0a; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_3a; vex_extra_param: 2),

    (mnemonic: 'VRSQRTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    paramtype3: par_imm8; bytes: 1; bt1: $52; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VRSQRTSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $52; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VSHUFPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $c6; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VSHUFPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $c6; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VSHUFPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; paramtype4: par_imm8; bytes: 1; bt1: $c6; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VSHUFPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; paramtype4: par_imm8; bytes: 1; bt1: $c6; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VSQRTPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VSQRTPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VSQRTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),
    (mnemonic: 'VSQRTPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),
    (mnemonic: 'VSQRTSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSQRTSD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f2; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSQRTSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSQRTSS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $51; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VSTMXCSR'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 1; bt1: $ae; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),

    (mnemonic: 'VSUBPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSUBPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSUBPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSUBPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSUBSD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f2; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSUBSD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f2; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSUBSS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 0; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),
    (mnemonic: 'VSUBSS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $5c; hasvex: True; vex_l: 1; vex_opcode_extension: oe_f3; vex_leading_opcode: lo_0F;
    vex_extra_param: 2),

    (mnemonic: 'VTESTPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $0e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VTESTPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $0e; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VTESTPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 1; bt1: $0f; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),
    (mnemonic: 'VTESTPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm_m256;
    bytes: 1; bt1: $0f; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F_38),

    (mnemonic: 'VUCOMISD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m64;
    bytes: 1; bt1: $2e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F),
    (mnemonic: 'VUCOMISS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m32;
    bytes: 1; bt1: $2e; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),

    (mnemonic: 'VUNPCKHPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $15; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VUNPCKHPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $15; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VUNPCKHPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $15; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VUNPCKHPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $15; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VUNPCKLPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $14; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VUNPCKLPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $14; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_66; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VUNPCKLPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm;
    paramtype3: par_xmm_m128; bytes: 1; bt1: $14; hasvex: True; vex_l: 0;
    vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),
    (mnemonic: 'VUNPCKLPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm;
    paramtype3: par_ymm_m256; bytes: 1; bt1: $14; hasvex: True; vex_l: 1;
    vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F; vex_extra_param: 2),

    (mnemonic: 'VXORPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $57; hasvex: True; vex_l: 0; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VXORPD'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $57; hasvex: True; vex_l: 1; vex_opcode_extension: oe_66;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VXORPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm; paramtype3: par_xmm_m128;
    bytes: 1; bt1: $57; hasvex: True; vex_l: 0; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),
    (mnemonic: 'VXORPS'; opcode1: eo_reg; paramtype1: par_ymm; paramtype2: par_ymm; paramtype3: par_ymm_m256;
    bytes: 1; bt1: $57; hasvex: True; vex_l: 1; vex_opcode_extension: oe_none;
    vex_leading_opcode: lo_0f; vex_extra_param: 2),

    (mnemonic: 'VZEROALL'; bytes: 1; bt1: $77; hasvex: True;
    vex_l: 1; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),
    (mnemonic: 'VZEROUPPER'; bytes: 1; bt1: $77; hasvex: True;
    vex_l: 0; vex_opcode_extension: oe_none; vex_leading_opcode: lo_0F),

    (mnemonic: 'WAIT'; bytes: 1; bt1: $9b),
    (mnemonic: 'WBINVD'; bytes: 2; bt1: $0f; bt2: $09),
    (mnemonic: 'WRFSBASE'; opcode1: eo_reg2; paramtype1: par_r32; bytes: 3; bt1: $f3; bt2: $0f; bt3: $ae),
    (mnemonic: 'WRGSBASE'; opcode1: eo_reg3; paramtype1: par_r32; bytes: 3; bt1: $f3; bt2: $0f; bt3: $ae),
    (mnemonic: 'WRMSR'; bytes: 2; bt1: $0f; bt2: $30),

    (mnemonic: 'XABORT'; opcode1: eo_ib; paramtype1: par_imm8; bytes: 2; bt1: $c6; bt2: $f8),

    (mnemonic: 'XADD'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 2; bt1: $0f; bt2: $c0),
    (mnemonic: 'XADD'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 3;
    bt1: $66; bt2: $0f; bt3: $c1),
    (mnemonic: 'XADD'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 2; bt1: $0f; bt2: $c1),

    (mnemonic: 'XBEGIN'; opcode1: eo_cd; paramtype1: par_rel32; bytes: 1; bt1: $e8),

    (mnemonic: 'XCHG'; opcode1: eo_prd; paramtype1: par_eax; paramtype2: par_r32; bytes: 1; bt1: $90),
    (mnemonic: 'XCHG'; opcode1: eo_prw; paramtype1: par_ax; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $90),

    (mnemonic: 'XCHG'; opcode1: eo_prw; paramtype1: par_r16; paramtype2: par_ax; bytes: 2; bt1: $66; bt2: $90),

    (mnemonic: 'XCHG'; opcode1: eo_prd; paramtype1: par_r32; paramtype2: par_eax; bytes: 1; bt1: $90),

    (mnemonic: 'XCHG'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $86),
    (mnemonic: 'XCHG'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $86),

    (mnemonic: 'XCHG'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $87),
    (mnemonic: 'XCHG'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $87),

    (mnemonic: 'XCHG'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $87),
    (mnemonic: 'XCHG'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $87),

    (mnemonic: 'XEND'; bytes: 3; bt1: $0f; bt2: $01; bt3: $d5),
    (mnemonic: 'XGETBV'; bytes: 3; bt1: $0f; bt2: $01; bt3: $d0),
    (mnemonic: 'XLATB'; bytes: 1; bt1: $d7),

    (mnemonic: 'XOR'; opcode1: eo_ib; paramtype1: par_AL; paramtype2: par_imm8; bytes: 1; bt1: $34),
    (mnemonic: 'XOR'; opcode1: eo_iw; paramtype1: par_AX; paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $35),
    (mnemonic: 'XOR'; opcode1: eo_id; paramtype1: par_EAX; paramtype2: par_imm32; bytes: 1; bt1: $35),
    (mnemonic: 'XOR'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_rm8;
    paramtype2: par_imm8; bytes: 1; bt1: $80),
    (mnemonic: 'XOR'; opcode1: eo_reg6; opcode2: eo_id; paramtype1: par_rm32;
    paramtype2: par_imm32; bytes: 1; bt1: $81),
    (mnemonic: 'XOR'; opcode1: eo_reg6; opcode2: eo_iw; paramtype1: par_rm16;
    paramtype2: par_imm16; bytes: 2; bt1: $66; bt2: $81),
    (mnemonic: 'XOR'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_rm16;
    paramtype2: par_imm8; bytes: 2; bt1: $66; bt2: $83; signed: True),
    (mnemonic: 'XOR'; opcode1: eo_reg6; opcode2: eo_ib; paramtype1: par_rm32;
    paramtype2: par_imm8; bytes: 1; bt1: $83; signed: True),
    (mnemonic: 'XOR'; opcode1: eo_reg; paramtype1: par_rm8; paramtype2: par_r8; bytes: 1; bt1: $30),
    (mnemonic: 'XOR'; opcode1: eo_reg; paramtype1: par_rm16; paramtype2: par_r16; bytes: 2; bt1: $66; bt2: $31),
    (mnemonic: 'XOR'; opcode1: eo_reg; paramtype1: par_rm32; paramtype2: par_r32; bytes: 1; bt1: $31),
    (mnemonic: 'XOR'; opcode1: eo_reg; paramtype1: par_r8; paramtype2: par_rm8; bytes: 1; bt1: $32),
    (mnemonic: 'XOR'; opcode1: eo_reg; paramtype1: par_r16; paramtype2: par_rm16; bytes: 2; bt1: $66; bt2: $33),
    (mnemonic: 'XOR'; opcode1: eo_reg; paramtype1: par_r32; paramtype2: par_rm32; bytes: 1; bt1: $33),

    (mnemonic: 'XORPD'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 3; bt1: $66; bt2: $0f; bt3: $57),
    (mnemonic: 'XORPS'; opcode1: eo_reg; paramtype1: par_xmm; paramtype2: par_xmm_m128;
    bytes: 2; bt1: $0f; bt2: $57; ),

    (mnemonic: 'XRSTOR'; opcode1: eo_reg5; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $ae; W0: True),
    (mnemonic: 'XRSTOR64'; opcode1: eo_reg5; paramtype1: par_m32; bytes: 2; bt1: $0f; bt3: $ae; W1: True),
    (mnemonic: 'XRSTORS'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $c7; W0: True),
    (mnemonic: 'XRSTORS64'; opcode1: eo_reg3; paramtype1: par_m32; bytes: 2; bt1: $0f; bt3: $c7; W1: True),

    (mnemonic: 'XSAVE'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $ae; W0: True),
    (mnemonic: 'XSAVE64'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 2; bt1: $0f; bt3: $ae; W1: True),

    (mnemonic: 'XSAVEC'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $c7; W0: True),
    (mnemonic: 'XSAVEC64'; opcode1: eo_reg4; paramtype1: par_m32; bytes: 2; bt1: $0f; bt3: $c7; W1: True),

    (mnemonic: 'XSAVEOPT'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $ae; W0: True),
    (mnemonic: 'XSAVEOPT64'; opcode1: eo_reg6; paramtype1: par_m32; bytes: 2; bt1: $0f; bt3: $ae; W1: True),

    (mnemonic: 'XSAVES'; opcode1: eo_reg5; paramtype1: par_m32; bytes: 2; bt1: $0f; bt2: $c7; W0: True),
    (mnemonic: 'XSAVES64'; opcode1: eo_reg5; paramtype1: par_m32; bytes: 2; bt1: $0f; bt3: $c7; W1: True),

    (mnemonic: 'XSETBV'; bytes: 3; bt1: $0f; bt2: $01; bt3: $d1),
    (mnemonic: 'XTEST'; bytes: 3; bt1: $0f; bt2: $01; bt3: $d6));

  {$warn 3175 on}
  {$warn 3177 on}

type
  p_index_array = ^TIndexArray;

  TIndex = record
    startentry: integer;
    SubIndex: p_index_array;
    NextEntry: integer;
  end;
  TIndexArray = array [0..25] of TIndex;

type
  ttokens = array of string;

type
  t_assembler_bytes = array of byte;

type
  t_assembler_event = procedure(address: qword; instruction: string;
    var bytes: t_assembler_bytes) of object;

type
  tassembler_preference = (apNone = 0, ap_short = 1, ap_long = 2, ap_far = 3);

function Assemble(opcode: string; address: ptrUint;
  var bytes: t_assembler_bytes; assembler_preference: tassembler_preference = apNone;
  skiprangecheck: boolean = False): boolean;
function get_opcodes_index(opcode: string): integer;

function gettokentype(var token: string; token2: string): tceaa_token_type;
function get_reg(reg: string; exceptonerror: boolean): integer; overload;
function get_reg(reg: string): integer; overload;
function token_to_registerbit(token: string): tceaa_token_type;

type
  t_single_line_assembler = class
  private
    rex_prefix: byte;
    rex_prefix_location: integer;

    relative_address_location: integer;
    actualdisplacement: qword;
    needs_address_switch_prefix: boolean;
    uses_vex_sib: boolean;
    faddress: qword;

    function get_rex_w: boolean;
    procedure set_rex_w(state: boolean);
    function get_rex_r: boolean;
    procedure set_rex_r(state: boolean);
    function get_rex_x: boolean;
    procedure set_rex_x(state: boolean);
    function get_rex_b: boolean;
    procedure set_rex_b(state: boolean);

    procedure setrm(var modrm: byte; i: byte);
    procedure setsibindex(var sib: byte; i: byte);
    procedure setsibbase(var sib: byte; i: byte);
    procedure setmodrm(var modrm: t_assembler_bytes; address: string; offset: integer);
    procedure createsibscaleindex(var sib: byte; reg: string);
    procedure addopcode(var bytes: t_assembler_bytes; i: integer);
    function create_mod_rm(var bytes: t_assembler_bytes; reg: integer; param: string): boolean;
    function get_reg(reg: string; exceptonerror: boolean): integer; overload;
    function get_reg(reg: string): integer; overload;

    function handle_too_big_address(opcode: string; address: ptrUint;
      var bytes: t_assembler_bytes; actualdisplacement: integer): boolean;
    procedure invalid64_bit_value_for32_bit_field(v: qword);
  public
    function Assemble(opcode: string; address: ptrUint;
      var bytes: t_assembler_bytes; assembler_preference: tassembler_preference = apNone;
      skiprangecheck: boolean = False): boolean;

    property REX_W: boolean read get_rex_w write set_rex_w;
    property REX_R: boolean read get_rex_r write set_rex_r;
    property REX_X: boolean read get_rex_x write set_rex_x;
    property REX_B: boolean read get_rex_b write set_rex_b;

  end;

threadvar
  sla: t_single_line_assembler;

var
  parameter1, parameter2, parameter3: integer;
  opcodenr: integer;

  assemblerindex: TIndexArray;

function register_assembler(m: t_assembler_event): integer;
procedure unregister_assembler(id: integer);

implementation

{$ifdef jni}
uses symbolhandler, assemblerArm, Parsers, NewKernelHandler;
{$else}

uses {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  CEFuncProc, symbolhandler, lua, luahandler, lualib, assemblerArm, Parsers,
  NewKernelHandler, LuaCaller, Math, cpuidUnit, Classes, Controls, StringHashList;
  {$endif}

resourcestring
  rs_invalid_register = 'Invalid register';
  rs_invalid = 'Invalid';
  rs_invalid_multiplier = 'Invalid multiplier';
  rs_wtf_is_a = 'WTF is a ';
  rs_i_don_t_understand_what_you_mean_with = 'I don''t understand what you mean with ';
  rs_negative_registers_can_not_be_encoded = 'Negative registers can not be encoded';
  rs_invalid_address = 'Invalid address';
  rs_the_assembler_tried_to_set_a_registe_value_that_is_too_high =
    'The assembler tried to set a register value that is too high';
  rs_assembler_error = 'Assembler error';
  rs_offset_too_big =
    'This instruction can not be assembled because the distance between the current address and addressed address is too big. Try placing the address in a register first and use that';
  rs_invalid_value_for32_bit = 'The value provided can not be encoded in a 32-bit field';
  rs_invalid64_bit_value_for32_bit_field =
    'The value %.16x can not be encoded using a 32-bit signed value. But if you meant %.16x then that''s ok and you should have provided it like that in the first place.  Is it ok to change it to this?'#13#10'(This is the only time asked and will be remembered until you restart CE)';

var
  extra_assemblers: array of t_assembler_event;
  nagged_the_user_about_wrong_signed_value: boolean;
  nagged_the_user_about_wrong_signed_value_answer: boolean;

  pseudooplist: TStringHashList;

function register_assembler(m: t_assembler_event): integer;
var
  i: integer;
begin
  for i := 0 to length(extra_assemblers) - 1 do
  begin
    if not assigned(extra_assemblers[i]) then
    begin
      extra_assemblers[i] := m;
      Result := i;
      exit;
    end;
  end;

  Result := length(extra_assemblers);
  setlength(extra_assemblers, Result + 1);
  extra_assemblers[Result] := m;
end;

procedure unregister_assembler(id: integer);
begin
  if id < length(extra_assemblers) then
  begin
    {$ifndef jni}
    cleanup_lua_call(TMethod(extra_assemblers[id]));
    {$endif}
    extra_assemblers[id] := nil;
  end;
end;

function get_opcodes_index(opcode: string): integer;
var
  i: integer;
  index1, index2: integer;
  bestindex: p_index_array;
  minindex, maxindex: integer;
begin
  opcode := uppercase(opcode);
  Result := -1;
  if length(opcode) > 0 then
  begin
    index1 := Ord(opcode[1]) - Ord('A');
    if (index1 < 0) or (index1 > 25) then exit;

    bestindex := @assemblerindex[index1];
    if (bestindex[0].startentry = -1) then exit;

    if (assemblerindex[index1].SubIndex <> nil) and (length(opcode) > 1) then
    begin
      index2 := Ord(opcode[2]) - Ord('A');
      if (index2 >= 0) and (index2 <= 25) then
      begin
        bestindex := @assemblerindex[index1].SubIndex[index2];
        if bestindex[0].startentry = -1 then exit;
      end;

    end;

    minindex := bestindex[0].startentry;
    maxindex := bestindex[0].NextEntry;

    if maxindex = -1 then
      if assemblerindex[index1].NextEntry <> -1 then
        maxindex := assemblerindex[index1].NextEntry
      else
        maxindex := opcode_count;

    if maxindex > opcode_count then
    begin

      maxindex := opcode_count;
    end;

    for i := minindex to maxindex do
      if opcodes[i].mnemonic = opcode then
      begin
        Result := i;
        exit;
      end else if opcodes[i].mnemonic[1] <> opcode[1] then exit;

  end;
end;

function is_memory_location_default(parameter: string): boolean;
begin
  Result := (parameter[1] = '[') and (parameter[length(parameter)] = ']');
end;

procedure Add(var bytes: t_assembler_bytes; const A: array of byte);
var
  i: integer;
begin
  setlength(bytes, length(bytes) + length(a));
  for i := 0 to length(a) - 1 do
    bytes[length(bytes) - length(a) + i] := a[i];
end;

procedure AddWord(var Bytes: t_assembler_bytes; a: word);
begin
  add(bytes, [byte(a)]);
  add(bytes, [byte(a shr 8)]);
end;

procedure add_dword(var bytes: t_assembler_bytes; a: dword);
begin
  add(bytes, [byte(a)]);
  add(bytes, [byte(a shr 8)]);
  add(bytes, [byte(a shr 16)]);
  add(bytes, [byte(a shr 24)]);
end;

procedure add_qword(var bytes: t_assembler_bytes; a: uint64);
begin
  add(bytes, [byte(a)]);
  add(bytes, [byte(a shr 8)]);
  add(bytes, [byte(a shr 16)]);
  add(bytes, [byte(a shr 24)]);
  add(bytes, [byte(a shr 32)]);
  add(bytes, [byte(a shr 40)]);
  add(bytes, [byte(a shr 48)]);
  add(bytes, [byte(a shr 56)]);
end;

procedure AddString(var bytes: t_assembler_bytes; s: string);
var
  i, j: integer;
begin
  j := length(bytes);
  setlength(bytes, length(bytes) + length(s) - 2);

  for i := 2 to length(s) - 1 do
  begin
    bytes[j] := Ord(s[i]);
    Inc(j);
  end;
end;

procedure add_wide_string(var bytes: t_assembler_bytes; s: widestring);
var
  i, j: integer;
  size: integer;
begin
  size := ptruint(@s[length(s)]) - ptruint(@s[2]);

  j := length(bytes);
  setlength(bytes, length(bytes) + size);

  copymemory(@bytes[j], @s[2], size);
end;

function signed_value_to_type(Value: ptrint): integer;
var
  vup: dword;
  msb: integer;
begin
  Result := 8;

  if ((Value < -128) or (Value > 127)) then Result := 16;
  if ((Value < -32768) or (Value > 32767)) then Result := 32;

  vup := Value shr 32;
  msb := (Value shr 31) and 1;

  if ((msb = 1) and (vup <> $ffffffff)) or ((msb = 0) and (vup <> $00000000)) then
    Result := 64;

end;

function value_to_type(Value: ptruint): integer;
var
  msb: integer;
  vup: dword;
begin
  Result := 32;
  if Value <= $ffff then
  begin
    Result := 16;
    if Value >= $8000 then Result := 32;
  end;

  if Value <= $ff then
  begin
    Result := 8;
    if Value >= $80 then Result := 16;
  end;

  if Result = 32 then
  begin
    if PtrInt(Value) < 0 then
    begin
      if PtrInt(Value) >= -128 then Result := 8
      else
      if PtrInt(Value) >= -32768 then Result := 16;
    end;
  end;

  if Result = 32 then
  begin

    vup := Value shr 32;
    msb := (Value shr 31) and 1;

    if ((msb = 1) and (vup <> $ffffffff)) or ((msb = 0) and (vup <> $00000000)) then
      Result := 64;
  end;
end;

function string_value_to_type(Value: string): integer;
var
  x: qword;
  err: integer;
begin

  Result := 0;

  val(Value, x, err);
  if err > 0 then exit;

  if length(Value) = 17 then Result := 64
  else
  if length(Value) = 9 then Result := 32
  else
  if length(Value) = 5 then
  begin
    Result := 16;
    if x > 65535 then Result := 32;
  end
  else
  if length(Value) = 3 then
  begin
    Result := 8;
    if x > 255 then
      Result := 16;
  end;

  if Result = 0 then Result := value_to_type(x);
end;

function get_reg(reg: string; exceptonerror: boolean): integer; overload;
begin
  reg := uppercase(reg);
  Result := -1;
  if processhandler.system_architecture = arch_x86 then
  begin
    if (reg = 'RAX') or (reg = 'EAX') or (reg = 'AX') or (reg = 'AL') or (reg = 'MM0') or
      (reg = 'XMM0') or (reg = 'ST(0)') or (reg = 'ST') or (reg = 'ES') or (reg = 'CR0') or (reg = 'DR0') then
      exit(0);
    if (reg = 'RCX') or (reg = 'ECX') or (reg = 'CX') or (reg = 'CL') or (reg = 'MM1') or
      (reg = 'XMM1') or (reg = 'ST(1)') or (reg = 'CS') or (reg = 'CR1') or (reg = 'DR1') then exit(1);
    if (reg = 'RDX') or (reg = 'EDX') or (reg = 'DX') or (reg = 'DL') or (reg = 'MM2') or
      (reg = 'XMM2') or (reg = 'ST(2)') or (reg = 'SS') or (reg = 'CR2') or (reg = 'DR2') then exit(2);
    if (reg = 'RBX') or (reg = 'EBX') or (reg = 'BX') or (reg = 'BL') or (reg = 'MM3') or
      (reg = 'XMM3') or (reg = 'ST(3)') or (reg = 'DS') or (reg = 'CR3') or (reg = 'DR3') then exit(3);
    if (reg = 'SPL') or (reg = 'RSP') or (reg = 'ESP') or (reg = 'SP') or (reg = 'AH') or
      (reg = 'MM4') or (reg = 'XMM4') or (reg = 'ST(4)') or (reg = 'FS') or (reg = 'CR4') or (reg = 'DR4') then
      exit(4);
    if (reg = 'BPL') or (reg = 'RBP') or (reg = 'EBP') or (reg = 'BP') or (reg = 'CH') or
      (reg = 'MM5') or (reg = 'XMM5') or (reg = 'ST(5)') or (reg = 'GS') or (reg = 'CR5') or (reg = 'DR5') then
      exit(5);
    if (reg = 'SIL') or (reg = 'RSI') or (reg = 'ESI') or (reg = 'SI') or (reg = 'DH') or
      (reg = 'MM6') or (reg = 'XMM6') or (reg = 'ST(6)') or (reg = 'HS') or (reg = 'CR6') or (reg = 'DR6') then
      exit(6);
    if (reg = 'DIL') or (reg = 'RDI') or (reg = 'EDI') or (reg = 'DI') or (reg = 'BH') or
      (reg = 'MM7') or (reg = 'XMM7') or (reg = 'ST(7)') or (reg = 'IS') or (reg = 'CR7') or (reg = 'DR7') then
      exit(7);
    if (reg = 'R8') or (reg = 'XMM8') or (reg = 'YMM8') then exit(8);
    if (reg = 'R9') or (reg = 'XMM9') or (reg = 'YMM9') then exit(9);
    if (reg = 'R10') or (reg = 'XMM10') or (reg = 'YMM10') then exit(10);
    if (reg = 'R11') or (reg = 'XMM11') or (reg = 'YMM11') then exit(11);
    if (reg = 'R12') or (reg = 'XMM12') or (reg = 'YMM12') then exit(12);
    if (reg = 'R13') or (reg = 'XMM13') or (reg = 'YMM13') then exit(13);
    if (reg = 'R14') or (reg = 'XMM14') or (reg = 'YMM14') then exit(14);
    if (reg = 'R15') or (reg = 'XMM15') or (reg = 'YMM15') then exit(15);
  end
  else
  begin
    if processhandler.is64Bit then
    begin

      if length(reg) >= 2 then
      begin
        if (reg[1] = 'X') and (reg[2] in ['0'..'9']) then
        begin
          try
            exit(reg.Substring(1).ToInteger);
          except
            if exceptonerror then raise e_assembler_exception.Create(rs_invalid_register);
            exit(-1);
          end;
        end;

        if reg = 'PC' then exit(32);
      end;

    end
    else
    begin
      if length(reg) >= 2 then
      begin
        if (reg[1] = 'R') and (reg[2] in ['0'..'9']) then
        begin
          try
            exit(reg.Substring(1).ToInteger);
          except
            if exceptonerror then raise e_assembler_exception.Create(rs_invalid_register);
            exit(-1);
          end;
        end;

        if reg = 'FP' then exit(11);
        if reg = 'IP' then exit(12);
        if reg = 'SP' then exit(13);
        if reg = 'LR' then exit(14);
        if reg = 'PC' then exit(15);
      end;
    end;
  end;

  if (Result = -1) and exceptonerror then raise e_assembler_exception.Create(rs_invalid_register);
end;

function get_reg(reg: string): integer; overload;
begin
  Result := get_reg(reg, True);
end;

function t_single_line_assembler.get_reg(reg: string; exceptonerror: boolean): integer; overload;
begin
  reg := uppercase(reg);

  Result := 1000;
  if (reg = 'RAX') or (reg = 'EAX') or (reg = 'AX') or (reg = 'AL') or (reg = 'MM0') or
    (reg = 'XMM0') or (reg = 'YMM0') or (reg = 'ST(0)') or (reg = 'ST') or (reg = 'ES') or
    (reg = 'CR0') or (reg = 'DR0') then exit(0);
  if (reg = 'RCX') or (reg = 'ECX') or (reg = 'CX') or (reg = 'CL') or (reg = 'MM1') or
    (reg = 'XMM1') or (reg = 'YMM1') or (reg = 'ST(1)') or (reg = 'CS') or (reg = 'CR1') or (reg = 'DR1') then
    exit(1);
  if (reg = 'RDX') or (reg = 'EDX') or (reg = 'DX') or (reg = 'DL') or (reg = 'MM2') or
    (reg = 'XMM2') or (reg = 'YMM2') or (reg = 'ST(2)') or (reg = 'SS') or (reg = 'CR2') or (reg = 'DR2') then
    exit(2);
  if (reg = 'RBX') or (reg = 'EBX') or (reg = 'BX') or (reg = 'BL') or (reg = 'MM3') or
    (reg = 'XMM3') or (reg = 'YMM3') or (reg = 'ST(3)') or (reg = 'DS') or (reg = 'CR3') or (reg = 'DR3') then
    exit(3);
  if (reg = 'RSP') or (reg = 'ESP') or (reg = 'SP') or (reg = 'AH') or (reg = 'MM4') or
    (reg = 'XMM4') or (reg = 'YMM4') or (reg = 'ST(4)') or (reg = 'FS') or (reg = 'CR4') or (reg = 'DR4') then
    exit(4);
  if (reg = 'RBP') or (reg = 'EBP') or (reg = 'BP') or (reg = 'CH') or (reg = 'MM5') or
    (reg = 'XMM5') or (reg = 'YMM5') or (reg = 'ST(5)') or (reg = 'GS') or (reg = 'CR5') or (reg = 'DR5') then
    exit(5);
  if (reg = 'RSI') or (reg = 'ESI') or (reg = 'SI') or (reg = 'DH') or (reg = 'MM6') or
    (reg = 'XMM6') or (reg = 'YMM6') or (reg = 'ST(6)') or (reg = 'HS') or (reg = 'CR6') or (reg = 'DR6') then
    exit(6);
  if (reg = 'RDI') or (reg = 'EDI') or (reg = 'DI') or (reg = 'BH') or (reg = 'MM7') or
    (reg = 'XMM7') or (reg = 'YMM7') or (reg = 'ST(7)') or (reg = 'IS') or (reg = 'CR7') or (reg = 'DR7') then
    exit(7);
  if processhandler.is64Bit then
  begin
    if (reg = 'SPL') then exit(4);
    if (reg = 'BPL') then exit(5);
    if (reg = 'SIL') then exit(6);
    if (reg = 'DIL') then exit(7);
    if (reg = 'R8') or (reg = 'R8D') or (reg = 'R8W') or (reg = 'R8L') or
      (reg = 'R8B') or (reg = 'MM8') or (reg = 'XMM8') or (reg = 'YMM8') or (reg = 'ST(8)') or
      (reg = 'JS') or (reg = 'CR8') or (reg = 'DR8') then exit(8);
    if (reg = 'R9') or (reg = 'R9D') or (reg = 'R9W') or (reg = 'R9L') or
      (reg = 'R9B') or (reg = 'MM9') or (reg = 'XMM9') or (reg = 'YMM9') or (reg = 'ST(9)') or
      (reg = 'KS') or (reg = 'CR9') or (reg = 'DR9') then exit(9);
    if (reg = 'R10') or (reg = 'R10D') or (reg = 'R10W') or (reg = 'R10L') or
      (reg = 'R10B') or (reg = 'MM10') or (reg = 'XMM10') or (reg = 'YMM10') or (reg = 'ST(10)') or
      (reg = 'KS') or (reg = 'CR10') or (reg = 'DR10') then exit(10);
    if (reg = 'R11') or (reg = 'R11D') or (reg = 'R11W') or (reg = 'R11L') or
      (reg = 'R11B') or (reg = 'MM11') or (reg = 'XMM11') or (reg = 'YMM11') or (reg = 'ST(11)') or
      (reg = 'LS') or (reg = 'CR11') or (reg = 'DR11') then exit(11);
    if (reg = 'R12') or (reg = 'R12D') or (reg = 'R12W') or (reg = 'R12L') or
      (reg = 'R12B') or (reg = 'MM12') or (reg = 'XMM12') or (reg = 'YMM12') or (reg = 'ST(12)') or
      (reg = 'MS') or (reg = 'CR12') or (reg = 'DR12') then exit(12);
    if (reg = 'R13') or (reg = 'R13D') or (reg = 'R13W') or (reg = 'R13L') or
      (reg = 'R13B') or (reg = 'MM13') or (reg = 'XMM13') or (reg = 'YMM13') or (reg = 'ST(13)') or
      (reg = 'NS') or (reg = 'CR13') or (reg = 'DR13') then exit(13);
    if (reg = 'R14') or (reg = 'R14D') or (reg = 'R14W') or (reg = 'R14L') or
      (reg = 'R14B') or (reg = 'MM14') or (reg = 'XMM14') or (reg = 'YMM14') or (reg = 'ST(14)') or
      (reg = 'OS') or (reg = 'CR14') or (reg = 'DR14') then exit(14);
    if (reg = 'R15') or (reg = 'R15D') or (reg = 'R15W') or (reg = 'R15L') or
      (reg = 'R15B') or (reg = 'MM15') or (reg = 'XMM15') or (reg = 'YMM15') or (reg = 'ST(15)') or
      (reg = 'PS') or (reg = 'CR15') or (reg = 'DR15') then exit(15);
  end;

  if (Result = 1000) and exceptonerror then raise e_assembler_exception.Create(rs_invalid_register);
end;

function t_single_line_assembler.get_reg(reg: string): integer; overload;
begin
  Result := get_reg(reg, True);
end;

function token_to_registerbit(token: string): tceaa_token_type;
begin
  token := uppercase(token);
  Result := tt_register32_bit;

  if length(token) >= 2 then
  begin
    case token[1] of
      'X':
      begin
        if token = 'XMM0' then exit(tt_register_xmm)
        else
        if token = 'XMM1' then exit(tt_register_xmm)
        else
        if token = 'XMM2' then exit(tt_register_xmm)
        else
        if token = 'XMM3' then exit(tt_register_xmm)
        else
        if token = 'XMM4' then exit(tt_register_xmm)
        else
        if token = 'XMM5' then exit(tt_register_xmm)
        else
        if token = 'XMM6' then exit(tt_register_xmm)
        else
        if token = 'XMM7' then exit(tt_register_xmm)
        else
        if processhandler.is64bit then
        begin
          if token = 'XMM8' then exit(tt_register_xmm)
          else
          if token = 'XMM9' then exit(tt_register_xmm)
          else
          if token = 'XMM10' then exit(tt_register_xmm)
          else
          if token = 'XMM11' then exit(tt_register_xmm)
          else
          if token = 'XMM12' then exit(tt_register_xmm)
          else
          if token = 'XMM13' then exit(tt_register_xmm)
          else
          if token = 'XMM14' then exit(tt_register_xmm)
          else
          if token = 'XMM15' then exit(tt_register_xmm);
        end;

        exit(tt_invalidtoken);
      end;

      'Y':
      begin
        if token = 'YMM0' then exit(tt_register_ymm)
        else
        if token = 'YMM1' then exit(tt_register_ymm)
        else
        if token = 'YMM2' then exit(tt_register_ymm)
        else
        if token = 'YMM3' then exit(tt_register_ymm)
        else
        if token = 'YMM4' then exit(tt_register_ymm)
        else
        if token = 'YMM5' then exit(tt_register_ymm)
        else
        if token = 'YMM6' then exit(tt_register_ymm)
        else
        if token = 'YMM7' then exit(tt_register_ymm)
        else
        if token = 'YMM8' then exit(tt_register_ymm)
        else
        if token = 'YMM9' then exit(tt_register_ymm)
        else
        if token = 'YMM10' then exit(tt_register_ymm)
        else
        if token = 'YMM11' then exit(tt_register_ymm)
        else
        if token = 'YMM12' then exit(tt_register_ymm)
        else
        if token = 'YMM13' then exit(tt_register_ymm)
        else
        if token = 'YMM14' then exit(tt_register_ymm)
        else
        if token = 'YMM15' then exit(tt_register_ymm);

        exit(tt_invalidtoken);
      end;
    end;

    if token = 'AL' then Result := tt_register8_bit
    else
    if token = 'CL' then Result := tt_register8_bit
    else
    if token = 'DL' then Result := tt_register8_bit
    else
    if token = 'BL' then Result := tt_register8_bit
    else
    if token = 'AH' then Result := tt_register8_bit
    else
    if token = 'CH' then Result := tt_register8_bit
    else
    if token = 'DH' then Result := tt_register8_bit
    else
    if token = 'BH' then Result := tt_register8_bit
    else

    if token = 'AX' then Result := tt_register16_bit
    else
    if token = 'CX' then Result := tt_register16_bit
    else
    if token = 'DX' then Result := tt_register16_bit
    else
    if token = 'BX' then Result := tt_register16_bit
    else
    if token = 'SP' then Result := tt_register16_bit
    else
    if token = 'BP' then Result := tt_register16_bit
    else
    if token = 'SI' then Result := tt_register16_bit
    else
    if token = 'DI' then Result := tt_register16_bit
    else

    if token = 'EAX' then Result := tt_register32_bit
    else
    if token = 'ECX' then Result := tt_register32_bit
    else
    if token = 'EDX' then Result := tt_register32_bit
    else
    if token = 'EBX' then Result := tt_register32_bit
    else
    if token = 'ESP' then Result := tt_register32_bit
    else
    if token = 'EBP' then Result := tt_register32_bit
    else
    if token = 'ESI' then Result := tt_register32_bit
    else
    if token = 'EDI' then Result := tt_register32_bit
    else

    if token = 'MM0' then Result := tt_register_mm
    else
    if token = 'MM1' then Result := tt_register_mm
    else
    if token = 'MM2' then Result := tt_register_mm
    else
    if token = 'MM3' then Result := tt_register_mm
    else
    if token = 'MM4' then Result := tt_register_mm
    else
    if token = 'MM5' then Result := tt_register_mm
    else
    if token = 'MM6' then Result := tt_register_mm
    else
    if token = 'MM7' then Result := tt_register_mm
    else

    if token = 'XMM0' then Result := tt_register_xmm
    else
    if token = 'XMM1' then Result := tt_register_xmm
    else
    if token = 'XMM2' then Result := tt_register_xmm
    else
    if token = 'XMM3' then Result := tt_register_xmm
    else
    if token = 'XMM4' then Result := tt_register_xmm
    else
    if token = 'XMM5' then Result := tt_register_xmm
    else
    if token = 'XMM6' then Result := tt_register_xmm
    else
    if token = 'XMM7' then Result := tt_register_xmm
    else

    if token = 'ST' then Result := tt_register_st
    else
    if token = 'ST(0)' then Result := tt_register_st
    else
    if token = 'ST(1)' then Result := tt_register_st
    else
    if token = 'ST(2)' then Result := tt_register_st
    else
    if token = 'ST(3)' then Result := tt_register_st
    else
    if token = 'ST(4)' then Result := tt_register_st
    else
    if token = 'ST(5)' then Result := tt_register_st
    else
    if token = 'ST(6)' then Result := tt_register_st
    else
    if token = 'ST(7)' then Result := tt_register_st
    else

    if token = 'ES' then Result := tt_register_sreg
    else
    if token = 'CS' then Result := tt_register_sreg
    else
    if token = 'SS' then Result := tt_register_sreg
    else
    if token = 'DS' then Result := tt_register_sreg
    else
    if token = 'FS' then Result := tt_register_sreg
    else
    if token = 'GS' then Result := tt_register_sreg
    else
    if token = 'HS' then Result := tt_register_sreg
    else
    if token = 'IS' then Result := tt_register_sreg
    else

    if token = 'CR0' then Result := tt_register_cr
    else
    if token = 'CR1' then Result := tt_register_cr
    else
    if token = 'CR2' then Result := tt_register_cr
    else
    if token = 'CR3' then Result := tt_register_cr
    else
    if token = 'CR4' then Result := tt_register_cr
    else
    if token = 'CR5' then Result := tt_register_cr
    else
    if token = 'CR6' then Result := tt_register_cr
    else
    if token = 'CR7' then Result := tt_register_cr
    else

    if token = 'DR0' then Result := tt_register_dr
    else
    if token = 'DR1' then Result := tt_register_dr
    else
    if token = 'DR2' then Result := tt_register_dr
    else
    if token = 'DR3' then Result := tt_register_dr
    else
    if token = 'DR4' then Result := tt_register_dr
    else
    if token = 'DR5' then Result := tt_register_dr
    else
    if token = 'DR6' then Result := tt_register_dr
    else
    if token = 'DR7' then Result := tt_register_dr
    else

    if processhandler.is64Bit then
    begin
      if token = 'RAX' then Result := tt_register64_bit
      else
      if token = 'RCX' then Result := tt_register64_bit
      else
      if token = 'RDX' then Result := tt_register64_bit
      else
      if token = 'RBX' then Result := tt_register64_bit
      else
      if token = 'RSP' then Result := tt_register64_bit
      else
      if token = 'RBP' then Result := tt_register64_bit
      else
      if token = 'RSI' then Result := tt_register64_bit
      else
      if token = 'RDI' then Result := tt_register64_bit
      else
      if token = 'R8' then Result := tt_register64_bit
      else
      if token = 'R9' then Result := tt_register64_bit
      else
      if token = 'R10' then Result := tt_register64_bit
      else
      if token = 'R11' then Result := tt_register64_bit
      else
      if token = 'R12' then Result := tt_register64_bit
      else
      if token = 'R13' then Result := tt_register64_bit
      else
      if token = 'R14' then Result := tt_register64_bit
      else
      if token = 'R15' then Result := tt_register64_bit
      else

      if token = 'SPL' then Result := tt_register8_bit_with_prefix
      else
      if token = 'BPL' then Result := tt_register8_bit_with_prefix
      else
      if token = 'SIL' then Result := tt_register8_bit_with_prefix
      else
      if token = 'DIL' then Result := tt_register8_bit_with_prefix
      else

      if (token = 'R8L') or (token = 'R8B') then Result := tt_register8_bit
      else
      if (token = 'R9L') or (token = 'R9B') then Result := tt_register8_bit
      else
      if (token = 'R10L') or (token = 'R10B') then Result := tt_register8_bit
      else
      if (token = 'R11L') or (token = 'R11B') then Result := tt_register8_bit
      else
      if (token = 'R12L') or (token = 'R12B') then Result := tt_register8_bit
      else
      if (token = 'R13L') or (token = 'R13B') then Result := tt_register8_bit
      else
      if (token = 'R14L') or (token = 'R14B') then Result := tt_register8_bit
      else
      if (token = 'R15L') or (token = 'R15B') then Result := tt_register8_bit
      else

      if token = 'R8W' then Result := tt_register16_bit
      else
      if token = 'R9W' then Result := tt_register16_bit
      else
      if token = 'R10W' then Result := tt_register16_bit
      else
      if token = 'R11W' then Result := tt_register16_bit
      else
      if token = 'R12W' then Result := tt_register16_bit
      else
      if token = 'R13W' then Result := tt_register16_bit
      else
      if token = 'R14W' then Result := tt_register16_bit
      else
      if token = 'R15W' then Result := tt_register16_bit
      else

      if token = 'R8D' then Result := tt_register32_bit
      else
      if token = 'R9D' then Result := tt_register32_bit
      else
      if token = 'R10D' then Result := tt_register32_bit
      else
      if token = 'R11D' then Result := tt_register32_bit
      else
      if token = 'R12D' then Result := tt_register32_bit
      else
      if token = 'R13D' then Result := tt_register32_bit
      else
      if token = 'R14D' then Result := tt_register32_bit
      else
      if token = 'R15D' then Result := tt_register32_bit
      else

      if token = 'XMM8' then Result := tt_register_xmm
      else
      if token = 'XMM9' then Result := tt_register_xmm
      else
      if token = 'XMM10' then Result := tt_register_xmm
      else
      if token = 'XMM11' then Result := tt_register_xmm
      else
      if token = 'XMM12' then Result := tt_register_xmm
      else
      if token = 'XMM13' then Result := tt_register_xmm
      else
      if token = 'XMM14' then Result := tt_register_xmm
      else
      if token = 'XMM15' then Result := tt_register_xmm
      else

      if token = 'CR8' then Result := tt_register_cr
      else
      if token = 'CR9' then Result := tt_register_cr
      else
      if token = 'CR10' then Result := tt_register_cr
      else
      if token = 'CR11' then Result := tt_register_cr
      else
      if token = 'CR12' then Result := tt_register_cr
      else
      if token = 'CR13' then Result := tt_register_cr
      else
      if token = 'CR14' then Result := tt_register_cr
      else
      if token = 'CR15' then Result := tt_register_cr;
    end;
  end;
end;

function gettokentype(var token: string; token2: string): tceaa_token_type;
var
  err: integer;
  temp: string;
  i64: int64;
  brp: integer;
begin
  Result := tt_invalidtoken;
  if length(token) = 0 then exit;

  Result := token_to_registerbit(token);

  token := StringReplace(token, 'LONG ', '', [rfIgnoreCase]);
  token := StringReplace(token, 'SHORT ', '', [rfIgnoreCase]);
  token := StringReplace(token, 'FAR ', '', [rfIgnoreCase]);

  temp := convert_hex_str_to_real_str(token);
  if temp <> '' then
  begin
    val(temp, i64, err);
    if err = 0 then
    begin
      Result := ttValue;
      token := temp;
    end;
  end;

  brp := pos('[', token);
  if brp > 0 then
  begin
    temp := uppercase(token);
    if (pos('YMMWORD', temp) in [1..brp]) then Result := tt_memory_location256
    else
    if (pos('XMMWORD', temp) in [1..brp]) then Result := tt_memory_location128
    else
    if (pos('DQWORD', temp) in [1..brp]) then Result := tt_memory_location128
    else
    if (pos('TBYTE', temp) in [1..brp]) then Result := tt_memory_location80
    else
    if (pos('TWORD', temp) in [1..brp]) then Result := tt_memory_location80
    else
    if (pos('QWORD', temp) in [1..brp]) then Result := tt_memory_location64
    else
    if (pos('DWORD', temp) in [1..brp]) then Result := tt_memory_location32
    else
    if (pos('WORD', temp) in [1..brp]) then Result := tt_memory_location16
    else
    if (pos('BYTE', temp) in [1..brp]) then Result := tt_memory_location8
    else
      Result := tt_memory_location;
  end;

  if Result = tt_memory_location then
  begin
    if token2 = '' then
    begin
      Result := tt_memory_location32;
      exit;
    end;

    case token_to_registerbit(token2) of
      tt_register8_bit, tt_register8_bit_with_prefix:
        Result := tt_memory_location8;
      tt_register_sreg, tt_register16_bit:
        Result := tt_memory_location16;
      tt_register64_bit:
        Result := tt_memory_location64;

      else
        Result := tt_memory_location32;
    end;
  end;

end;

function isrm8(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_memory_location8) or (parametertype = tt_register8_bit);
end;

function isrm16(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_memory_location16) or (parametertype = tt_register16_bit);
end;

function isrm32(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_memory_location32) or (parametertype = tt_register32_bit);
end;

function ismm_m32(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_register_mm) or (parametertype = tt_memory_location32);
end;

function ismm_m64(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_register_mm) or (parametertype = tt_memory_location64);
end;

function isxmm_m32(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_register_xmm) or (parametertype = tt_memory_location32);
end;

function isxmm_m16(parametertype: tceaa_token_type; params: string): boolean;
begin
  Result := (parametertype = tt_register_xmm) or (parametertype = tt_memory_location16) or
    ((parametertype = tt_memory_location32) and is_memory_location_default(params));
end;

function isxmm_m8(parametertype: tceaa_token_type; params: string): boolean;
begin
  Result := (parametertype = tt_register_xmm) or (parametertype = tt_memory_location8) or
    ((parametertype = tt_memory_location32) and is_memory_location_default(params));
end;

function isxmm_m64(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_register_xmm) or (parametertype = tt_memory_location64);
end;

function isxmm_m128(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_register_xmm) or (parametertype = tt_memory_location128);
end;

function isymm_m256(parametertype: tceaa_token_type): boolean;
begin
  Result := (parametertype = tt_register_ymm) or (parametertype = tt_memory_location256);
end;

function is_reserved_token(t: string): boolean;
begin
  t := uppercase(t);
  Result := False;
  if length(t) < 3 then exit(False);

  case t[1] of
    'B':
    begin
      if (t[2] = 'Y') and (t[3] = 'T') then
        exit((t = 'BYTE') or (t = 'BYTE PTR'));
    end;

    'D':
    begin
      case t[2] of
        'Q':
        begin
          if t[3] = 'W' then
            exit((t = 'DQWORD') or (t = 'DQWORD PTR'));
        end;

        'W':
        begin
          if t[3] = 'O' then
            exit((t = 'DWORD') or (t = 'DWORD PTR'));
        end;
      end;
    end;

    'F':
    begin
      if (t[2] = 'A') and (t[3] = 'R') then
        exit(t = 'FAR');
    end;

    'L':
    begin
      if (t[2] = 'O') and (t[3] = 'N') then
        exit(t = 'LONG');
    end;

    'Q':
    begin
      if (t[2] = 'W') and (t[3] = 'O') then
        exit((t = 'QWORD') or (t = 'QWORD PTR'));
    end;

    'S':
    begin
      if (t[2] = 'H') and (t[3] = 'O') then
        exit(t = 'SHORT');
    end;

    'T':
    begin
      case t[2] of
        'B':
        begin
          if t[3] = 'Y' then
            exit((t = 'TBYTE') or (t = 'TBYTE PTR'));
        end;

        'W':
        begin
          if t[3] = 'O' then
            exit((t = 'TWORD') or (t = 'TWORD PTR'));
        end;
      end;

    end;

    'W':
    begin
      if (t[2] = 'O') and (t[3] = 'R') then
        exit((t = 'WORD') or (t = 'WORD PTR'));
    end;

    'P':
    begin
      exit(t = 'PTR');
    end;
  end;
end;

function rewrite(var token: string): boolean;
var
  i, j, err, err2: integer;
  a, b: qword;
  tokens: array of string;
  last: integer;

  temp: string;
  haserror: boolean;
  inQuote: boolean;
  quotechar: char;

  split: array of string;
begin
  if length(token) = 0 then exit(False);

  if token[1] = '#' then
  begin
    val(copy(token, 1), i, err);
    if err = 0 then exit(True);
  end;

  quotechar := #0;

  setlength(tokens, 0);
  Result := False;
  last := -1;

  if (length(token) > 4) and (token[1] + token[2] = '[[') and (token[length(token)] = ']') then
  begin

    temp := '[' + inttohex(symhandler.get_address_from_name(copy(token, 2, length(token) - 2),
      True, haserror), 8) + ']';
    if not haserror then
      token := temp
    else
      raise e_assembler_exception.Create(rs_invalid);
  end;

  temp := '';
  i := 1;
  inquote := False;
  while i <= length(token) do
  begin
    if token[i] in ['''', '"'] then
    begin
      if inQuote then
      begin
        if token[i] = quotechar then
          inQuote := False;
      end
      else
      begin

        quotechar := token[i];
        inquote := True;
      end;
    end;

    if not inquote then
    begin
      if token[i] in ['[', ']', '+', '-', ' '] then
      begin
        if temp <> '' then
        begin
          setlength(tokens, length(tokens) + 1);

          tokens[length(tokens) - 1] := temp;
          temp := '';
        end;

        if (length(tokens) > 0) and (token[i] in ['+', '-']) and (tokens[length(tokens) - 1] = ' ') then
        begin
          temp := temp + token[i];
          Inc(i);
          continue;
        end;

        setlength(tokens, length(tokens) + 1);
        tokens[length(tokens) - 1] := token[i];
        Inc(i);
        continue;
      end;
    end;
    temp := temp + token[i];
    Inc(i);
  end;

  if temp <> '' then
  begin
    setlength(tokens, length(tokens) + 1);
    tokens[length(tokens) - 1] := temp;
    temp := '';
  end;

  for i := 0 to length(tokens) - 1 do
  begin
    if (length(tokens[i]) >= 1) and (not (tokens[i][1] in ['[', ']', '+', '-', '*', ' '])) then
    begin
      val('$' + tokens[i], j, err);
      if (err <> 0) and (get_reg(tokens[i], False) = -1) and (not is_reserved_token(tokens[i])) then
      begin
        j := pos('*', tokens[i]);
        if j > 0 then
        begin
          split := tokens[i].Split('*');
          if (length(split) = 2) and
            ((get_reg(trim(split[0]), False) <> -1) or
            (get_reg(trim(split[1]), False) <> -1)) then continue;
        end;

        temp := inttohex(symhandler.get_address_from_name(tokens[i], True, haserror, nil), 8);
        if not haserror then
          tokens[i] := temp
        else
        begin
          if (i < length(tokens) - 1) then
          begin

            if (length(tokens[i + 1]) > 0) and
              (not (tokens[i + 1][1] in ['''', '"', '[', ']', '(', ')', ' '])) then
            begin
              tokens[i + 1] := tokens[i] + tokens[i + 1];
              tokens[i] := '';
            end;
          end;
        end;
      end;
    end;
  end;

  for i := 1 to length(tokens) - 2 do
  begin
    if tokens[i] = '*' then
    begin
      val('$' + tokens[i - 1], a, err);
      val('$' + tokens[i + 1], b, err2);
      if (err = 0) and (err2 = 0) then
      begin
        a := a * b;
        tokens[i - 1] := inttohex(a, 8);
        tokens[i] := '';
        tokens[i + 1] := '';
      end;
    end;
  end;

  for i := 1 to length(tokens) - 2 do
  begin

    val('$' + tokens[i - 1], a, err);
    val('$' + tokens[i + 1], b, err2);

    if (err = 0) and (err2 = 0) then
    begin
      case tokens[i][1] of
        '+':
        begin
          a := a + b;
          tokens[i - 1] := inttohex(a, 8);
          tokens[i] := '';
          tokens[i + 1] := '';
        end;

        '-':
        begin
          a := a - b;
          tokens[i - 1] := inttohex(a, 8);
          tokens[i] := '';
          tokens[i + 1] := '';
        end;
      end;
    end
    else
    begin
      if (err2 = 0) and (tokens[i] <> '') and (tokens[i][1] = '-') and (tokens[i - 1] <> '#') then
      begin
        tokens[i] := '+';
        tokens[i + 1] := inttohex(-b, 8);
      end;
    end;
  end;

  token := '';
  for i := 0 to length(tokens) - 1 do
    token := token + tokens[i];

  setlength(tokens, 0);
  Result := True;
end;

function tokenize(opcode: string; var tokens: ttokens): boolean;
var
  i, j, last: integer;

  quoted: boolean;
  quotechar: char;

  t: string;
  ispartial: boolean;
begin
  quotechar := #0;
  setlength(tokens, 0);

  while (length(opcode) > 0) and ((opcode[length(opcode)] = ' ') or (opcode[length(opcode)] = ',')) do
    opcode := copy(opcode, 1, length(opcode) - 1);

  last := 1;
  quoted := False;
  for i := 1 to length(opcode) do
  begin

    if (opcode[i] = '''') or (opcode[i] = '"') then
    begin
      if quoted then
      begin
        if opcode[i] = quotechar then
          quoted := False;
      end
      else
      begin
        quoted := True;
        quotechar := opcode[i];
      end;
    end;

    if (i = length(opcode)) or ((not quoted) and ((opcode[i] = ' ') or (opcode[i] = ','))) then
    begin

      setlength(tokens, length(tokens) + 1);
      if i = length(opcode) then
        j := i - last + 1
      else
        j := i - last;

      tokens[length(tokens) - 1] := copy(opcode, last, j);

      t := uppercase(tokens[length(tokens) - 1]);

      isPartial := False;
      if length(t) >= 3 then
      begin
        case t[1] of
          'B':
          begin
            if (t[2] = 'Y') and (t[3] = 'T') then
              isPartial := (t = 'BYTE') or (t = 'BYTE PTR');

          end;

          'D':
          begin
            case t[2] of
              'Q':
              begin
                if t[3] = 'W' then
                  isPartial := (t = 'DQWORD') or (t = 'DQWORD PTR');
              end;

              'W':
              begin
                if t[3] = 'O' then
                  isPartial := (t = 'DWORD') or (t = 'DWORD PTR');
              end;
            end;
          end;

          'F':
          begin
            if (t[2] = 'A') and (t[3] = 'R') then
              isPartial := (t = 'FAR');
          end;

          'L':
          begin
            if (t[2] = 'O') and (t[3] = 'N') then
              isPartial := (t = 'LONG');
          end;

          'Q':
          begin
            if (t[2] = 'W') and (t[3] = 'O') then
              isPartial := (t = 'QWORD') or (t = 'QWORD PTR');
          end;

          'S':
          begin
            if (t[2] = 'H') and (t[3] = 'O') then
              isPartial := (t = 'SHORT');
          end;

          'T':
          begin
            case t[2] of
              'B':
              begin
                if t[3] = 'Y' then
                  isPartial := (t = 'TBYTE') or (t = 'TBYTE PTR');
              end;

              'W':
              begin
                if t[3] = 'O' then
                  isPartial := (t = 'TWORD') or (t = 'TWORD PTR');
              end;
            end;

          end;

          'W':
          begin
            if (t[2] = 'O') and (t[3] = 'R') then
              isPartial := (t = 'WORD') or (t = 'WORD PTR');
          end;

        end;
      end;

      if ispartial then
      begin
        setlength(tokens, length(tokens) - 1);
      end
      else
      begin
        last := i + 1;

        if (length(tokens) > 1) then
        begin

          rewrite(tokens[length(tokens) - 1]);
        end;
      end;
    end;

  end;

  i := 0;
  while i < length(tokens) do
  begin
    if (tokens[i] = '') or (tokens[i] = ' ') or (tokens[i] = ',') then
    begin
      for j := i to length(tokens) - 2 do
        tokens[j] := tokens[j + 1];
      setlength(tokens, length(tokens) - 1);
      continue;
    end;
    Inc(i);
  end;

  Result := True;
end;

procedure setsibscale(var sib: byte; i: byte);
begin

  sib := (sib and $3f) or (i shl 6);
end;

procedure t_single_line_assembler.setsibindex(var sib: byte; i: byte);
begin
  sib := (sib and $c7) or ((i and 7) shl 3);
  if i > 7 then
    REX_X := True;
end;

procedure t_single_line_assembler.setsibbase(var sib: byte; i: byte);
begin
  sib := (sib and $f8) or (i and 7);
  if i > 7 then
    REX_B := True;
end;

procedure t_single_line_assembler.setrm(var modrm: byte; i: byte);
begin
  modrm := (modrm and $f8) or (i and 7);
  if i > 7 then
    REX_B := True;
end;

procedure setmod(var modrm: byte; i: byte);
begin
  modrm := (modrm and $3f) or (i shl 6);
end;

function getmod(modrm: byte): byte;
begin
  Result := modrm shr 6;
end;

procedure t_single_line_assembler.createsibscaleindex(var sib: byte; reg: string);
var
  i: integer;
  hasmultiply: boolean;
  s: string;
begin
  reg := uppercase(reg);
  hasmultiply := False;

  for i := 1 to length(reg) - 1 do
  begin

    if reg[i] = '*' then
    begin
      hasmultiply := True;
      case reg[i + 1] of
        '1': setsibscale(sib, 0);
        '2': setsibscale(sib, 1);
        '4': setsibscale(sib, 2);
        '8': setsibscale(sib, 3);
        else
          raise e_assembler_exception.Create(rs_invalid_multiplier);

      end;

      if length(reg) > i + 1 then
        raise e_assembler_exception.Create(rs_invalid_multiplier);

      break;
    end;

  end;

  if not hasmultiply then
    setsibscale(sib, 0);

  if not processhandler.is64Bit then
  begin
    if pos('EAX', reg) > 0 then setsibindex(sib, 0)
    else
    if pos('ECX', reg) > 0 then setsibindex(sib, 1)
    else
    if pos('EDX', reg) > 0 then setsibindex(sib, 2)
    else
    if pos('EBX', reg) > 0 then setsibindex(sib, 3)
    else
    if ((reg = '') or (pos('ESP', reg) > 0)) then setsibindex(sib, 4)
    else
    if pos('EBP', reg) > 0 then setsibindex(sib, 5)
    else
    if pos('ESI', reg) > 0 then setsibindex(sib, 6)
    else
    if pos('EDI', reg) > 0 then setsibindex(sib, 7)
    else
      raise e_assembler_exception.Create(rs_wtf_is_a + reg);
  end
  else
  begin
    if uses_vex_sib then
    begin
      if ((reg = '') or (pos('RSP', reg) > 0)) then setsibindex(sib, 4)
      else
      begin
        if reg.StartsWith('XMM') or reg.StartsWith('YMM') then
        begin
          s := reg.Split('*')[0];

          setsibindex(sib, s.Substring(3).ToInteger);
          exit;
        end;
      end;

      raise e_assembler_exception.Create(rs_wtf_is_a + reg);
    end
    else
    begin
      if pos('RAX', reg) > 0 then setsibindex(sib, 0)
      else
      if pos('RCX', reg) > 0 then setsibindex(sib, 1)
      else
      if pos('RDX', reg) > 0 then setsibindex(sib, 2)
      else
      if pos('RBX', reg) > 0 then setsibindex(sib, 3)
      else
      if ((reg = '') or (pos('RSP', reg) > 0)) then setsibindex(sib, 4)
      else
      if pos('RBP', reg) > 0 then setsibindex(sib, 5)
      else
      if pos('RSI', reg) > 0 then setsibindex(sib, 6)
      else
      if pos('RDI', reg) > 0 then setsibindex(sib, 7)
      else
      if pos('R8', reg) > 0 then setsibindex(sib, 8)
      else
      if pos('R9', reg) > 0 then setsibindex(sib, 9)
      else
      if pos('R10', reg) > 0 then setsibindex(sib, 10)
      else
      if pos('R11', reg) > 0 then setsibindex(sib, 11)
      else
      if pos('R12', reg) > 0 then setsibindex(sib, 12)
      else
      if pos('R13', reg) > 0 then setsibindex(sib, 13)
      else
      if pos('R14', reg) > 0 then setsibindex(sib, 14)
      else
      if pos('R15', reg) > 0 then setsibindex(sib, 15)
      else
      begin

        if pos('EAX', reg) > 0 then setsibindex(sib, 0)
        else
        if pos('ECX', reg) > 0 then setsibindex(sib, 1)
        else
        if pos('EDX', reg) > 0 then setsibindex(sib, 2)
        else
        if pos('EBX', reg) > 0 then setsibindex(sib, 3)
        else
        if pos('ESP', reg) > 0 then setsibindex(sib, 4)
        else
        if pos('EBP', reg) > 0 then setsibindex(sib, 5)
        else
        if pos('ESI', reg) > 0 then setsibindex(sib, 6)
        else
        if pos('EDI', reg) > 0 then setsibindex(sib, 7)
        else
          raise e_assembler_exception.Create(rs_wtf_is_a + reg);

        needs_address_switch_prefix := True;
      end;
    end;
  end;
end;

procedure t_single_line_assembler.setmodrm(var modrm: t_assembler_bytes; address: string;
  offset: integer);
var
  regs: string;
  disp, test: qword;
  i, j, k: integer;
  start: integer;
  increase: boolean;

  go: boolean;
  splitup: array of string;
  temp: string;

  reg1, reg2: string;
  reg: array[-1..1] of string;
  found: boolean;
begin

  setlength(splitup, 0);
  found := False;
  go := False;
  start := 1;
  for i := 1 to length(address) do
  begin
    if i = length(address) then
    begin
      if not (address[i] in ['+', '-']) then
      begin
        setlength(splitup, length(splitup) + 1);
        splitup[length(splitup) - 1] := copy(address, start, (i + 1) - start);
      end;
    end
    else
    if not (address[i] in ['+', '-']) then go := True
    else
    if address[i] in ['+', '-'] then
    begin
      if go then
      begin
        setlength(splitup, length(splitup) + 1);
        splitup[length(splitup) - 1] := copy(address, start, i - start);
        start := i;
        go := False;
      end;
    end;
  end;

  disp := 0;
  regs := '';
  for i := 0 to length(splitup) - 1 do
  begin
    increase := True;
    for j := 1 to length(splitup[i]) do
      if (splitup[i][j] in ['+', '-']) then
      begin
        if splitup[i][j] = '-' then increase := not increase;
      end else
      begin
        if j = length(splitup[i]) then
          temp := copy(splitup[i], j, length(splitup[i]) - j + 1)
        else
          temp := copy(splitup[i], j, length(splitup[i]) - j + 1);
        break;
      end;

    if length(temp) = 0 then raise e_assembler_exception.Create(
        rs_i_don_t_understand_what_you_mean_with + address);
    if temp[1] = '$' then val(temp, test, j)
    else
      val('$' + temp, test, j);

    if j > 0 then
    begin
      if not increase then
        raise e_assembler_exception.Create(rs_negative_registers_can_not_be_encoded);
      regs := regs + temp + '+';
    end
    else
    begin
      if increase then Inc(disp, test)
      else
        Dec(disp, test);
    end;

  end;
  if length(regs) > 0 then regs := copy(regs, 1, length(regs) - 1);

  j := 0;
  k := 0;

  for i := 1 to length(regs) do
  begin
    if regs[i] = '+' then Inc(j);
    if regs[i] = '*' then Inc(k);
  end;

  if (j > 1) or (k > 1) then raise e_assembler_exception.Create(
      rs_i_don_t_understand_what_you_mean_with + address);

  if disp = 0 then setmod(modrm[0], 0)
  else
  if (integer(disp) >= -128) and (integer(disp) <= 127) then setmod(modrm[0], 1)
  else
    setmod(modrm[0], 2);

  reg1 := '';
  reg2 := '';
  if pos('+', regs) > 0 then
  begin
    reg1 := copy(regs, 1, pos('+', regs) - 1);
    reg2 := copy(regs, pos('+', regs) + 1, length(regs));

    k := 2;
  end else
  begin
    reg1 := regs;
    k := 1;
  end;

  reg[-1] := reg1;
  reg[1] := reg2;

  k := 1;

  if (reg1 <> '') and (reg2 = '') and (pos('*', reg1) > 0) then
  begin
    setmod(modrm[0], 0);
    setrm(modrm[0], 4);
    setlength(modrm, 2);
    setsibbase(modrm[1], 5);
    createsibscaleindex(modrm[1], reg[-1]);
    add_dword(modrm, disp);
    found := True;

  end;

  if (reg[k] = '') and (reg[-k] = '') then
  begin

    setrm(modrm[0], 5);
    setmod(modrm[0], 0);

    if processhandler.is64Bit then
    begin
      if (disp <= $7FFFFFFF) and (abs(int64(faddress - disp)) > $7FFFFFF0) then
      begin

        setlength(modrm, 2);
        setrm(modrm[0], 4);
        setsibbase(modrm[1], 5);
        setsibindex(modrm[1], 4);
        setsibscale(modrm[1], 0);
      end
      else
      begin
        actualdisplacement := disp;
        relative_address_location := offset + 1;
      end;
    end;

    add_dword(modrm, disp);

    found := True;
  end;

  try
    reg[k] := uppercase(reg[k]);
    reg[-k] := uppercase(reg[-k]);

    if (reg[k] = 'ESP') or (reg[-k] = 'ESP') or (reg[k] = 'RSP') or (reg[-k] = 'RSP') then
    begin
      if reg[-k] = 'ESP' then k := -k;
      if reg[-k] = 'RSP' then k := -k;

      setrm(modrm[0], 4);
      setlength(modrm, 2);
      setsibbase(modrm[1], 4);
      createsibscaleindex(modrm[1], reg[-k]);
      found := True;
      exit;
    end;

    if (reg[k] = 'EAX') or (reg[-k] = 'EAX') or (reg[k] = 'RAX') or (reg[-k] = 'RAX') then
    begin
      if reg[-k] = 'EAX' then k := -k;
      if reg[-k] = 'RAX' then k := -k;

      if (reg[-k] <> '') then
      begin
        setrm(modrm[0], 4);
        setlength(modrm, 2);

        setsibbase(modrm[1], 0);
        createsibscaleindex(modrm[1], reg[-k]);
      end else
        setrm(modrm[0], 0);
      found := True;
      exit;
    end;

    if (reg[k] = 'ECX') or (reg[-k] = 'ECX') or (reg[k] = 'RCX') or (reg[-k] = 'RCX') then
    begin
      if reg[-k] = 'ECX' then k := -k;
      if reg[-k] = 'RCX' then k := -k;

      if (reg[-k] <> '') then
      begin
        setrm(modrm[0], 4);
        setlength(modrm, 2);
        setsibbase(modrm[1], 1);
        createsibscaleindex(modrm[1], reg[-k]);
      end else
        setrm(modrm[0], 1);
      found := True;
      exit;
    end;

    if (reg[k] = 'EDX') or (reg[-k] = 'EDX') or (reg[k] = 'RDX') or (reg[-k] = 'RDX') then
    begin
      if reg[-k] = 'EDX' then k := -k;
      if reg[-k] = 'RDX' then k := -k;

      if (reg[-k] <> '') then
      begin
        setrm(modrm[0], 4);
        setlength(modrm, 2);
        setsibbase(modrm[1], 2);
        createsibscaleindex(modrm[1], reg[-k]);
      end else
        setrm(modrm[0], 2);
      found := True;
      exit;
    end;

    if (reg[k] = 'EBX') or (reg[-k] = 'EBX') or (reg[k] = 'RBX') or (reg[-k] = 'RBX') then
    begin
      if reg[-k] = 'EBX' then k := -k;
      if reg[-k] = 'RBX' then k := -k;

      if (reg[-k] <> '') then
      begin
        setrm(modrm[0], 4);
        setlength(modrm, 2);
        setsibbase(modrm[1], 3);
        createsibscaleindex(modrm[1], reg[-k]);
      end else
        setrm(modrm[0], 3);
      found := True;
      exit;
    end;

    if (reg[k] = 'ESP') or (reg[-k] = 'ESP') or (reg[k] = 'RSP') or (reg[-k] = 'RSP') then
    begin
      if reg[-k] = 'ESP' then k := -k;
      if reg[-k] = 'RSP' then k := -k;

      setrm(modrm[0], 4);
      setlength(modrm, 2);
      setsibbase(modrm[1], 4);
      createsibscaleindex(modrm[1], reg[-k]);
      found := True;
      exit;
    end;

    if (reg[k] = 'EBP') or (reg[-k] = 'EBP') or (reg[k] = 'RBP') or (reg[-k] = 'RBP') then
    begin
      if reg[-k] = 'EBP' then k := -k;
      if reg[-k] = 'RBP' then k := -k;

      if disp = 0 then setmod(modrm[0], 1);

      if (reg[-k] <> '') then
      begin
        setrm(modrm[0], 4);
        setlength(modrm, 2);
        setsibbase(modrm[1], 5);
        createsibscaleindex(modrm[1], reg[-k]);
      end else
        setrm(modrm[0], 5);
      found := True;
      exit;
    end;

    if (reg[k] = 'ESI') or (reg[-k] = 'ESI') or (reg[k] = 'RSI') or (reg[-k] = 'RSI') then
    begin
      if reg[-k] = 'ESI' then k := -k;
      if reg[-k] = 'RSI' then k := -k;

      if (reg[-k] <> '') then
      begin
        setrm(modrm[0], 4);
        setlength(modrm, 2);
        setsibbase(modrm[1], 6);
        createsibscaleindex(modrm[1], reg[-k]);
      end else
        setrm(modrm[0], 6);
      found := True;
      exit;
    end;

    if (reg[k] = 'EDI') or (reg[-k] = 'EDI') or (reg[k] = 'RDI') or (reg[-k] = 'RDI') then
    begin
      if reg[-k] = 'EDI' then k := -k;
      if reg[-k] = 'RDI' then k := -k;

      if (reg[-k] <> '') then
      begin
        setrm(modrm[0], 4);
        setlength(modrm, 2);
        setsibbase(modrm[1], 7);
        createsibscaleindex(modrm[1], reg[-k]);
      end else
        setrm(modrm[0], 7);
      found := True;
      exit;
    end;

    if processhandler.is64Bit then
    begin
      if (reg[k] = 'R8') or (reg[-k] = 'R8') then
      begin
        if reg[-k] = 'R8' then k := -k;

        if (reg[-k] <> '') then
        begin
          setrm(modrm[0], 4);
          setlength(modrm, 2);
          setsibbase(modrm[1], 8);
          createsibscaleindex(modrm[1], reg[-k]);
        end else
          setrm(modrm[0], 8);
        found := True;
        exit;
      end;

      if (reg[k] = 'R9') or (reg[-k] = 'R9') then
      begin
        if reg[-k] = 'R9' then k := -k;

        if (reg[-k] <> '') then
        begin
          setrm(modrm[0], 4);
          setlength(modrm, 2);
          setsibbase(modrm[1], 9);
          createsibscaleindex(modrm[1], reg[-k]);
        end else
          setrm(modrm[0], 9);
        found := True;
        exit;
      end;

      if (reg[k] = 'R10') or (reg[-k] = 'R10') then
      begin
        if reg[-k] = 'R10' then k := -k;

        if (reg[-k] <> '') then
        begin
          setrm(modrm[0], 4);
          setlength(modrm, 2);
          setsibbase(modrm[1], 10);
          createsibscaleindex(modrm[1], reg[-k]);
        end else
          setrm(modrm[0], 10);
        found := True;
        exit;
      end;

      if (reg[k] = 'R11') or (reg[-k] = 'R11') then
      begin
        if reg[-k] = 'R11' then k := -k;

        if (reg[-k] <> '') then
        begin
          setrm(modrm[0], 4);
          setlength(modrm, 2);
          setsibbase(modrm[1], 11);
          createsibscaleindex(modrm[1], reg[-k]);
        end else
          setrm(modrm[0], 11);
        found := True;
        exit;
      end;

      if (reg[k] = 'R12') or (reg[-k] = 'R12') then
      begin

        if reg[-k] = 'R12' then k := -k;

        setrm(modrm[0], 4);
        setlength(modrm, 2);
        setsibbase(modrm[1], 12);
        createsibscaleindex(modrm[1], reg[-k]);
        found := True;
        exit;
      end;

      if (reg[k] = 'R13') or (reg[-k] = 'R13') then
      begin
        if reg[-k] = 'R13' then k := -k;
        if disp = 0 then setmod(modrm[0], 1);

        if (reg[-k] <> '') then
        begin
          setrm(modrm[0], 4);
          setlength(modrm, 2);
          setsibbase(modrm[1], 13);
          createsibscaleindex(modrm[1], reg[-k]);
        end else
          setrm(modrm[0], 13);
        found := True;
        exit;
      end;

      if (reg[k] = 'R14') or (reg[-k] = 'R14') then
      begin
        if reg[-k] = 'R14' then k := -k;

        if (reg[-k] <> '') then
        begin
          setrm(modrm[0], 4);
          setlength(modrm, 2);
          setsibbase(modrm[1], 14);
          createsibscaleindex(modrm[1], reg[-k]);
        end else
          setrm(modrm[0], 14);
        found := True;
        exit;
      end;

      if (reg[k] = 'R15') or (reg[-k] = 'R15') then
      begin
        if reg[-k] = 'R15' then k := -k;

        if (reg[-k] <> '') then
        begin
          setrm(modrm[0], 4);
          setlength(modrm, 2);
          setsibbase(modrm[1], 15);
          createsibscaleindex(modrm[1], reg[-k]);
        end else
          setrm(modrm[0], 15);
        found := True;
        exit;
      end;

    end;

  finally
    if not found then raise e_assembler_exception.Create(rs_invalid_address);

    i := getmod(modrm[0]);
    if i = 1 then add(modrm, [byte(disp)]);
    if i = 2 then add_dword(modrm, disp);
  end;

end;

function t_single_line_assembler.create_mod_rm(var bytes: t_assembler_bytes;
  reg: integer; param: string): boolean;
var
  address: string;
  modrm: t_assembler_bytes;
  i, j: integer;
begin
  setlength(modrm, 1);
  modrm[0] := 0;
  Result := False;

  address := copy(param, pos('[', param) + 1, pos(']', param) - pos('[', param) - 1);
  if address = '' then
  begin

    setmod(modrm[0], 3);

    param := uppercase(param);

    if (param = 'RAX') or (param = 'EAX') or (param = 'AX') or (param = 'AL') or
      (param = 'MM0') or (param = 'XMM0') or (param = 'YMM0') then setrm(modrm[0], 0)
    else
    if (param = 'RCX') or (param = 'ECX') or (param = 'CX') or (param = 'CL') or
      (param = 'MM1') or (param = 'XMM1') or (param = 'YMM1') then setrm(modrm[0], 1)
    else
    if (param = 'RDX') or (param = 'EDX') or (param = 'DX') or (param = 'DL') or
      (param = 'MM2') or (param = 'XMM2') or (param = 'YMM2') then setrm(modrm[0], 2)
    else
    if (param = 'RBX') or (param = 'EBX') or (param = 'BX') or (param = 'BL') or
      (param = 'MM3') or (param = 'XMM3') or (param = 'YMM3') then setrm(modrm[0], 3)
    else
    if (param = 'SPL') or (param = 'RSP') or (param = 'ESP') or (param = 'SP') or
      (param = 'AH') or (param = 'MM4') or (param = 'XMM4') or (param = 'YMM4') then setrm(modrm[0], 4)
    else
    if (param = 'BPL') or (param = 'RBP') or (param = 'EBP') or (param = 'BP') or
      (param = 'CH') or (param = 'MM5') or (param = 'XMM5') or (param = 'YMM5') then setrm(modrm[0], 5)
    else
    if (param = 'SIL') or (param = 'RSI') or (param = 'ESI') or (param = 'SI') or
      (param = 'DH') or (param = 'MM6') or (param = 'XMM6') or (param = 'YMM6') then setrm(modrm[0], 6)
    else
    if (param = 'DIL') or (param = 'RDI') or (param = 'EDI') or (param = 'DI') or
      (param = 'BH') or (param = 'MM7') or (param = 'XMM7') or (param = 'YMM7') then setrm(modrm[0], 7)
    else
    if (param = 'R8') or (param = 'R8D') or (param = 'R8W') or (param = 'R8L') or
      (param = 'R8B') or (param = 'MM8') or (param = 'XMM8') or (param = 'YMM8') then setrm(modrm[0], 8)
    else
    if (param = 'R9') or (param = 'R9D') or (param = 'R9W') or (param = 'R9L') or
      (param = 'R9B') or (param = 'MM9') or (param = 'XMM9') or (param = 'YMM9') then setrm(modrm[0], 9)
    else
    if (param = 'R10') or (param = 'R10D') or (param = 'R10W') or (param = 'R10L') or
      (param = 'R10B') or (param = 'MM10') or (param = 'XMM10') or (param = 'YMM10') then setrm(modrm[0], 10)
    else
    if (param = 'R11') or (param = 'R11D') or (param = 'R11W') or (param = 'R11L') or
      (param = 'R11B') or (param = 'MM11') or (param = 'XMM11') or (param = 'YMM11') then setrm(modrm[0], 11)
    else
    if (param = 'R12') or (param = 'R12D') or (param = 'R12W') or (param = 'R12L') or
      (param = 'R12B') or (param = 'MM12') or (param = 'XMM12') or (param = 'YMM12') then setrm(modrm[0], 12)
    else
    if (param = 'R13') or (param = 'R13D') or (param = 'R13W') or (param = 'R13L') or
      (param = 'R13B') or (param = 'MM13') or (param = 'XMM13') or (param = 'YMM13') then setrm(modrm[0], 13)
    else
    if (param = 'R14') or (param = 'R14D') or (param = 'R14W') or (param = 'R14L') or
      (param = 'R14B') or (param = 'MM14') or (param = 'XMM14') or (param = 'YMM14') then setrm(modrm[0], 14)
    else
    if (param = 'R15') or (param = 'R15D') or (param = 'R15W') or (param = 'R15L') or
      (param = 'R15B') or (param = 'MM15') or (param = 'XMM15') or (param = 'YMM15') then setrm(modrm[0], 15)
    else
      raise e_assembler_exception.Create(rs_i_don_t_understand_what_you_mean_with + param);
  end else
    setmodrm(modrm, address, length(bytes));

  if reg > 7 then
  begin
    if processhandler.is64bit then
    begin
      REX_R := True;
    end
    else
      raise e_assembler_exception.Create(
        rs_the_assembler_tried_to_set_a_registe_value_that_is_too_high);
  end;
  if reg = -1 then reg := 0;

  reg := reg and 7;
  modrm[0] := modrm[0] + (reg shl 3);

  j := length(bytes);
  setlength(bytes, length(bytes) + length(modrm));
  for i := 0 to length(modrm) - 1 do
    bytes[j + i] := modrm[i];

  Result := True;
end;

procedure t_single_line_assembler.addopcode(var bytes: t_assembler_bytes; i: integer);
begin
  rex_prefix_location := length(bytes);

  if opcodes[i].bt1 in [$66, $f2, $f3] then
    Inc(rex_prefix_location);

  add(bytes, [opcodes[i].bt1]);
  if opcodes[i].bytes > 1 then add(bytes, [opcodes[i].bt2]);
  if opcodes[i].bytes > 2 then add(bytes, [opcodes[i].bt3]);
  if opcodes[i].bytes > 3 then add(bytes, [opcodes[i].bt4]);
end;

function eo_to_reg(eo: TExtraOpcode): integer;
begin
  Result := -1;
  case eo of
    eo_reg0: Result := 0;
    eo_reg1: Result := 1;
    eo_reg2: Result := 2;
    eo_reg3: Result := 3;
    eo_reg4: Result := 4;
    eo_reg5: Result := 5;
    eo_reg6: Result := 6;
    eo_reg7: Result := 7;
  end;
end;

function t_single_line_assembler.get_rex_w: boolean;
begin
  Result := ((rex_prefix shr 3) and 1) = 1;
end;

procedure t_single_line_assembler.set_rex_w(state: boolean);
begin
  if state then
    rex_prefix := (rex_prefix and $f7) or 8
  else
    rex_prefix := (rex_prefix and $F7);
end;

function t_single_line_assembler.get_rex_r: boolean;
begin
  Result := ((rex_prefix shr 2) and 1) = 1;
end;

procedure t_single_line_assembler.set_rex_r(state: boolean);
begin
  if state then
    rex_prefix := (rex_prefix and $fb) or 4
  else
    rex_prefix := (rex_prefix and $Fb);

end;

function t_single_line_assembler.get_rex_x: boolean;
begin
  Result := ((rex_prefix shr 1) and 1) = 1;
end;

procedure t_single_line_assembler.set_rex_x(state: boolean);
begin
  if state then
    rex_prefix := (rex_prefix and $fd) or 2
  else
    rex_prefix := (rex_prefix and $Fd);

end;

function t_single_line_assembler.get_rex_b: boolean;
begin
  Result := (rex_prefix and 1) = 1;
end;

procedure t_single_line_assembler.set_rex_b(state: boolean);
begin
  if state then
    rex_prefix := (rex_prefix and $fe) or 1
  else
    rex_prefix := (rex_prefix and $Fe);

end;

function Assemble(opcode: string; address: ptrUint;
  var bytes: t_assembler_bytes; assembler_preference: tassembler_preference = apNone;
  skiprangecheck: boolean = False): boolean;
begin
  if sla = nil then sla := t_single_line_assembler.Create;
  Result := sla.assemble(opcode, address, bytes, assembler_preference, skiprangecheck);
end;

type
  t_pseudo_op_handler = procedure(var tokens: ttokens; mnemonic: integer; optval: integer);

  t_pseudo_op_data = record
    handler: t_pseudo_op_handler;
    optval: integer;
  end;
  p_pseudo_op_data = ^t_pseudo_op_data;

procedure pseudo_op_cmpsd(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'CMPSD';
end;

procedure pseudo_op_vcmpsd(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'VCMPSD';
end;

procedure pseudo_op_cmpss(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'CMPSS';
end;

procedure pseudo_op_vcmpss(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'VCMPSS';
end;

procedure pseudo_op_cmppd(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'CMPPD';
end;

procedure pseudo_op_vcmppd(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'VCMPPD';
end;

procedure pseudo_op_cmpps(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'CMPPS';
end;

procedure pseudo_op_vcmpps(var tokens: ttokens; mnemonic: integer; optval: integer);
begin
  setlength(tokens, length(tokens) + 1);
  tokens[length(tokens) - 1] := IntToStr(optval);
  tokens[mnemonic] := 'VCMPPS';
end;

function handle_pseudo_ops(var tokens: ttokens; mnemonic: integer): boolean;
var
  h: p_pseudo_op_data;
begin
  h := pseudooplist.Data[tokens[mnemonic]];
  if h <> nil then
  begin
    h^.handler(tokens, mnemonic, h^.optval);
    Result := True;
  end
  else
    Result := False;

end;

function t_single_line_assembler.Assemble(opcode: string; address: ptrUint;
  var bytes: t_assembler_bytes; assembler_preference: tassembler_preference = apNone;
  skiprangecheck: boolean = False): boolean;
var
  tokens: ttokens;
  i, j, k, l: integer;
  v, v2, newv: qword;
  mnemonic, nroftokens: integer;
  old_paramtype1, old_paramtype2: tceaa_token_type;
  paramtype1, paramtype2, paramtype3, paramtype4: tceaa_token_type;
  parameter1, parameter2, parameter3, parameter4: string;
  parameter1uc, parameter2uc: string;
  vtype, v2type: integer;
  signedvtype, signedv2type: integer;

  startoflist, endoflist: integer;

  tempstring: string;
  tempwstring: widestring;
  override_short: boolean = False;
  override_long: boolean = False;
  override_far: boolean = False;

  is64bit: boolean = False;

  b: byte = 0;
  br: PTRUINT = 0;
  can_do_address_switch: boolean = False;

  bigvex: boolean = False;
  ve_xvvvv: integer = 0;

  cannotencodewithrexw: boolean = False;

  bts: t_assembler_bytes;
  errorifnotfound: string;
begin
  errorifnotfound := '';
  i := 0;
  j := 0;
  k := 0;
  l := 0;
  v := 0;
  v2 := 0;
  newv := 0;
  mnemonic := 0;
  nroftokens := 0;

  old_paramtype1 := tt_invalidtoken;
  old_paramtype2 := tt_invalidtoken;
  paramtype1 := tt_invalidtoken;
  paramtype2 := tt_invalidtoken;
  paramtype3 := tt_invalidtoken;
  paramtype4 := tt_invalidtoken;
  parameter1 := '';
  parameter2 := '';
  parameter3 := '';
  parameter4 := '';

  vtype := 0;
  v2type := 0;
  signedvtype := 0;
  signedv2type := 0;

  setlength(bts, 0);

  faddress := address;
  ve_xvvvv := $f;
  needs_address_switch_prefix := False;

  setlength(bytes, 0);
  is64bit := processhandler.is64Bit;

  {$ifdef checkassembleralphabet}
  for i:=2 to opcode_count do
    if opcodes[i].mnemonic<opcodes[i-1].mnemonic then
    begin
      outputdebugstring('FUCK YOU! THE PROGRAMMER WAS STUPID ENOUGH TO MESS THIS PART UP IN PART '+IntToStr(i)+' '+opcodes[i-1].mnemonic+'<'+opcodes[i].mnemonic);
    end;
  {$endif}

  relative_address_location := -1;
  rex_prefix := 0;
  rex_prefix_location := 0;
  actualdisplacement := 0;
  needs_address_switch_prefix := False;
  uses_vex_sib := False;

  Result := False;

  tokenize(opcode, tokens);

  nroftokens := length(tokens);

  if nroftokens = 0 then exit;

  tokens[0] := uppercase(tokens[0]);

  case tokens[0][1] of
    'A':
    begin
      if tokens[0] = 'ALIGN' then
      begin
        if nroftokens >= 2 then
        begin
          i := hex_str_to_int(tokens[1]);

          if nroftokens >= 3 then
            b := hex_str_to_int(tokens[2])
          else
            b := 0;

          k := i - (address mod i);

          if k = i then exit(True);

          for i := 0 to k - 1 do
            Add(bytes, b);

          Result := True;
          exit;
        end;
      end;
    end;

    'D':
    begin
      if tokens[0] = 'DB' then
      begin
        for i := 1 to nroftokens - 1 do
        begin
          if tokens[i][1] = '''' then
          begin

            j := pos(tokens[i], uppercase(opcode));

            if j > 0 then
            begin
              tempstring := copy(opcode, j, length(tokens[i]));
              addstring(bytes, tempstring);
            end
            else
              addstring(bytes, tokens[i]);
          end
          else
          begin
            if ((length(tokens[i]) >= 1) and (tokens[i][1] in ['?', '*'])) and
              ((length(tokens[i]) < 2) or ((length(tokens[i]) = 2) and
              (tokens[i][2] = tokens[i][1]))) then
            begin

              v := 0;
              ReadProcessMemory(processhandle, pointer(address + i - 1), @b, 1, br);
              add(bytes, b);
            end
            else
            if (length(tokens[i]) >= 1) and (tokens[i][1] in ['-', '+']) then
            begin

              v := 0;
              ReadProcessMemory(processhandle, pointer(address + i - 1), @b, 1, br);
              j := hex_str_to_int(tokens[i]);
              b := b + j;
              add(bytes, b);
            end
            else
              add(bytes, [hex_str_to_int(tokens[i])]);
          end;
        end;

        Result := True;
        exit;
      end;

      if tokens[0] = 'DW' then
      begin
        for i := 1 to nroftokens - 1 do
        begin
          if tokens[i][1] = '''' then
          begin
            j := pos(tokens[i], uppercase(opcode));

            if j > 0 then
            begin
              tempwstring := copy(opcode, j, length(tokens[i]));
              add_wide_string(bytes, tempwstring);
            end
            else
              add_wide_string(bytes, tokens[i]);
          end
          else
            addword(bytes, hex_str_to_int(tokens[i]));
        end;

        Result := True;
        exit;
      end;

      if tokens[0] = 'DD' then
      begin
        for i := 1 to nroftokens - 1 do
          add_dword(bytes, hex_str_to_int(tokens[i]));

        Result := True;
        exit;
      end;

      if tokens[0] = 'DQ' then
      begin
        for i := 1 to nroftokens - 1 do
          add_qword(bytes, hex_str_to_int64(tokens[i]));

        Result := True;
        exit;
      end;
    end;

    'N':
    begin
      if (processhandler.system_architecture = arch_x86) and (length(tokens) = 2) and
        ((tokens[0] = 'NOP') and (length(tokens[1]) >= 1) and (tokens[1][1] in
        ['a'..'f', 'A'..'F', '0'..'9'])) then
      begin
        try
          j := hex_str_to_int(tokens[1]);

          if is_intel and (((CPUID(1).eax shr 8) and $f) in [$6, $f]) or isAMD then
          begin
            while j > 0 do
            begin
              k := j;
              if k > 9 then k := 9;

              case k of
                1: Add(bytes, [$90]);
                2: Add(bytes, [$66, $90]);
                3: Add(bytes, [$0f, $1f, $00]);
                4: Add(bytes, [$0f, $1f, $40, $00]);
                5: Add(bytes, [$0f, $1f, $44, $00, $00]);
                6: Add(bytes, [$66, $0f, $1f, $44, $00, $00]);
                7: Add(bytes, [$0f, $1f, $80, $00, $00, $00, $00]);
                8: Add(bytes, [$0f, $1f, $84, $00, $00, $00, $00, $00]);
                9: Add(bytes, [$66, $0f, $1f, $84, $00, $00, $00, $00, $00]);
              end;

              Dec(j, k);
            end;
          end
          else
          begin
            while j > 0 do
            begin
              add(bytes, [$90]);
              Dec(j);
            end;
          end;

          exit(True);
        except

        end;

      end;

    end;
  end;

  for i := 0 to length(extra_assemblers) - 1 do
  begin
    if assigned(extra_assemblers[i]) then
      extra_assemblers[i](address, opcode, bytes);

    Result := length(bytes) > 0;
    if Result then exit;
  end;

  if processhandler.system_architecture = arch_arm then
  begin

    outputdebugstring('TSingleLineAssembler.Assembler: Assembling ARM instruction ' +
      opcode + ' at ' + inttohex(address, 8));
    exit(arm_assemble(address, opcode, bytes));
  end;

  mnemonic := -1;
  for i := 0 to length(tokens) - 1 do
  begin
    tempstring := uppercase(tokens[i]);
    if not ((tempstring = 'LOCK') or (tempstring = 'REP') or (tempstring = 'REPNE') or
      (tempstring = 'REPE')) then
    begin
      mnemonic := i;
      break;
    end;
  end;

  if mnemonic = -1 then exit;

  for i := mnemonic downto 0 do
    tokens[i] := uppercase(tokens[i]);

  if handle_pseudo_ops(tokens, mnemonic) then
    nroftokens := length(tokens);

  setlength(bytes, mnemonic);
  for i := 0 to mnemonic - 1 do
  begin
    if tokens[i] = 'REP' then bytes[i] := $f3
    else
    if tokens[i] = 'REPNE' then bytes[i] := $f2
    else
    if tokens[i] = 'REPE' then bytes[i] := $f3
    else
    if tokens[i] = 'LOCK' then bytes[i] := $f0;
  end;

  if (nroftokens - 1) >= mnemonic + 1 then parameter1 := tokens[mnemonic + 1]
  else
    parameter1 := '';
  if (nroftokens - 1) >= mnemonic + 2 then parameter2 := tokens[mnemonic + 2]
  else
    parameter2 := '';
  if (nroftokens - 1) >= mnemonic + 3 then parameter3 := tokens[mnemonic + 3]
  else
    parameter3 := '';
  if (nroftokens - 1) >= mnemonic + 4 then parameter4 := tokens[mnemonic + 4]
  else
    parameter4 := '';

  parameter1uc := uppercase(parameter1);

  override_short := Pos('SHORT ', parameter1uc) > 0;
  override_long := Pos('LONG ', parameter1uc) > 0;
  if processhandler.is64Bit then
    override_far := (Pos('FAR ', parameter1uc) > 0)
  else
    override_far := override_long or (Pos('FAR ', tempstring) > 0);

  if not (override_short or override_long or override_far) and (assembler_preference <> apNone) then
  begin
    case assembler_preference of
      ap_far: override_far := True;
      ap_long: override_long := True;
      ap_short: override_short := True;
    end;
  end;

  paramtype1 := gettokentype(parameter1, parameter2);
  paramtype2 := gettokentype(parameter2, parameter1);
  paramtype3 := gettokentype(parameter3, '');
  paramtype4 := gettokentype(parameter4, '');

  parameter1uc := uppercase(parameter1);
  parameter2uc := uppercase(parameter2);

  if processhandler.is64Bit then
  begin
    if (paramtype1 = tt_register8_bit_with_prefix) then
    begin
      rex_prefix := rex_prefix or $40;
      paramtype1 := tt_register8_bit;
    end;

    if (paramtype2 = tt_register8_bit_with_prefix) then
    begin
      rex_prefix := rex_prefix or $40;
      paramtype2 := tt_register8_bit;
    end;

    if (paramtype1 = tt_register64_bit) then
    begin
      REX_W := True;
      paramtype1 := tt_register32_bit;
    end;

    if (paramtype2 = tt_register64_bit) then
    begin
      REX_W := True;
      paramtype2 := tt_register32_bit;
    end;

    if (paramtype3 = tt_register64_bit) then
    begin
      REX_W := True;
      paramtype3 := tt_register32_bit;
    end;

    if paramtype1 = tt_memory_location64 then
    begin
      REX_W := True;
      paramtype1 := tt_memory_location32;
    end;

    if paramtype2 = tt_memory_location64 then
    begin
      REX_W := True;
      paramtype2 := tt_memory_location32;
    end;
  end;

  if tokens[0][1] = 'R' then
  begin
    if (length(tokens) = 2) and (length(tokens[0]) = 4) and (copy(tokens[0], 1, 3) = 'RES') then
    begin

      case tokens[0][4] of
        'B': i := 1;
        'W': i := 2;
        'D': i := 4;
        'Q': i := 8;
        else
          raise e_assembler_exception.Create(rs_invalid);
      end;

      i := i * StrToInt(tokens[1]);
      setlength(bytes, i);

      if not ReadProcessMemory(processhandle, pointer(address), @bytes[0], i, br) then
      begin
        for j := 0 to i - 1 do
          bytes[j] := 0;
      end;

      Result := True;
      exit;
    end;
  end;

  if (paramtype1 >= tt_memory_location) and (paramtype1 <= tt_memory_location128) then
  begin
    if pos('ES:', parameter1uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $26;
    end;

    if pos('CS:', parameter1uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $2e;
    end;

    if pos('SS:', parameter1uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $36;
    end;

    if pos('FS:', parameter1uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $64;
    end;

    if pos('GS:', parameter1uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $65;
    end;
  end;

  if (paramtype2 >= tt_memory_location) and (paramtype2 <= tt_memory_location128) then
  begin
    if pos('ES:', parameter2uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $26;
    end;

    if pos('CS:', parameter2uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $2e;
    end;

    if pos('SS:', parameter2uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $36;
    end;

    if pos('FS:', parameter2uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $64;
    end;

    if pos('GS:', parameter2uc) > 0 then
    begin
      setlength(bytes, length(bytes) + 1);
      bytes[length(bytes) - 1] := $65;
    end;
  end;

  v := 0;
  v2 := 0;
  vtype := 0;
  v2type := 0;

  if paramtype1 = ttValue then
  begin
    v := str_to_q_word_ex(parameter1);
    vtype := string_value_to_type(parameter1);
  end;

  if paramtype2 = ttValue then
  begin
    if paramtype1 <> ttValue then
    begin
      v := str_to_q_word_ex(parameter2);
      vtype := string_value_to_type(parameter2);
    end
    else
    begin

      v2 := str_to_q_word_ex(parameter2);
      v2type := string_value_to_type(parameter2);
    end;
  end;

  if paramtype3 = ttValue then
  begin
    if paramtype1 <> ttvalue then
    begin
      v := str_to_q_word_ex(parameter3);
      vtype := string_value_to_type(parameter3);
    end
    else
    begin

      v2 := str_to_q_word_ex(parameter3);
      v2type := string_value_to_type(parameter3);
    end;
  end;

  if paramtype4 = ttvalue then
  begin
    v := str_to_q_word_ex(parameter4);
    vtype := string_value_to_type(parameter4);
  end;

  signedvtype := signed_value_to_type(v);
  signedv2type := signed_value_to_type(v2);

  Result := False;

  if (not override_short) and (not override_long) and (processhandler.is64Bit) then
  begin

    if (tokens[mnemonic] = 'JMP') or (tokens[mnemonic] = 'CALL') or (tokens[mnemonic][1] = 'J') then
    begin
      if paramtype1 = ttValue then
      begin

        if address > v then
          v2 := address - v
        else
          v2 := v - address;

        if (v2 > $7fffffff) or (override_far) then
        begin

          setlength(bytes, 0);
          rex_prefix := 0;

          add(bytes, [$ff]);
          if (tokens[mnemonic] = 'JMP') then
          begin
            add(bytes, [$25]);
            add_dword(bytes, 0);
          end
          else
          if (tokens[mnemonic] = 'CALL') then
          begin
            add(bytes, [$15]);
            add_dword(bytes, 2);
            Add(bytes, [$eb, $08]);
          end
          else
          if (tokens[mnemonic][1] = 'J') then
          begin

            bytes := [];
            assemble(tokens[mnemonic] + ' +2', 0, bytes);

            bts := [];

            assemble('jmp short +e', 0, bts);
            insert(bts, bytes, length(bytes));

            bts := [];
            assemble('jmp far ' + inttohex(v, 8), address + length(bytes), bts);
            insert(bts, bytes, length(bytes));

            Result := True;
            exit;
          end;

          add_qword(bytes, v);
          Result := True;
          exit;
        end;
      end;

    end;
  end;

  j := get_opcodes_index(tokens[mnemonic]);
  if j = -1 then exit;

  startoflist := j;
  endoflist := startoflist;

  while (endoflist <= opcode_count) and (opcodes[endoflist].mnemonic = tokens[mnemonic]) do
    Inc(endoflist);
  Dec(endoflist);

  try

    while j <= opcode_count do
    begin
      if opcodes[j].mnemonic <> tokens[mnemonic] then exit;

      if (opcodes[j].invalidin32bit and (not is64bit)) or
        (opcodes[j].invalidin64bit and (is64bit)) then
      begin
        Inc(j);
        continue;
      end;

      old_paramtype1 := paramtype1;
      old_paramtype2 := paramtype2;

      if (opcodes[j].W0) then
      begin

        if paramtype1 = tt_memory_location32 then
          paramtype1 := gettokentype(parameter1, parameter2);

        if paramtype2 = tt_memory_location32 then
          paramtype2 := gettokentype(parameter2, parameter3);
      end;

      can_do_address_switch := opcodes[j].can_do_address_switch;
      uses_vex_sib := opcodes[j].vex_sib;

      case opcodes[j].paramtype1 of
        par_noparam: if (parameter1 = '') then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if (opcodes[j].opcode1 = eo_none) and (opcodes[j].opcode1 = eo_none) then
                begin

                  addopcode(bytes, j);
                  Result := True;
                  exit;
                end;
              end;
            end;
          end;

        par_imm8: if (paramtype1 = ttValue) then
          begin

            if (opcodes[j].paramtype2 = par_al) and (parameter2uc = 'AL') then
            begin

              addopcode(bytes, j);
              add(bytes, [v]);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_ax) and (parameter2uc = 'AX') then
            begin

              addopcode(bytes, j);
              add(bytes, [v]);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_eax) and ((parameter2uc = 'EAX') or (parameter2uc = 'RAX')) then
            begin

              addopcode(bytes, j);
              add(bytes, [v]);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              if vtype = 16 then
              begin

                k := startoflist;
                while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                begin
                  if (opcodes[k].paramtype1 = par_imm16) then
                  begin
                    addopcode(bytes, k);
                    addword(bytes, v);
                    Result := True;
                    exit;
                  end;

                  Inc(k);
                end;
              end;

              if (vtype = 32) or (signedvtype > 8) then
              begin

                k := startoflist;
                while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                begin
                  if (opcodes[k].paramtype1 = par_imm32) then
                  begin
                    if (signedvtype = 64) and rex_w then invalid64_bit_value_for32_bit_field(v);

                    addopcode(bytes, k);
                    add_dword(bytes, v);
                    Result := True;
                    exit;
                  end;

                  Inc(k);
                end;
              end;

              addopcode(bytes, j);
              add(bytes, [byte(v)]);
              Result := True;
              exit;
            end;
          end;

        par_imm16: if (paramtype1 = ttValue) then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              if (vtype = 32) or (signedvtype > 8) then
              begin

                k := startoflist;
                while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                begin
                  if (opcodes[k].paramtype1 = par_imm32) then
                  begin
                    if (signedvtype = 64) and rex_w then invalid64_bit_value_for32_bit_field(v);

                    addopcode(bytes, k);
                    add_dword(bytes, v);
                    Result := True;
                    exit;
                  end;

                  Inc(k);
                end;
              end;

              addopcode(bytes, j);
              addword(bytes, v);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                addword(bytes, v);
                add(bytes, [v2]);
                Result := True;
                exit;
              end;
            end;
          end;

        par_imm32: if (paramtype1 = ttValue) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              if (signedvtype = 64) and rex_w then invalid64_bit_value_for32_bit_field(v);

              addopcode(bytes, j);
              add_dword(bytes, v);
              Result := True;
              exit;
            end;
          end;

        par_moffs8: if ((paramtype1 = tt_memory_location8) or
            (is_memory_location_default(parameter1))) then
          begin
            if (opcodes[j].paramtype2 = par_al) and (parameter2uc = 'AL') then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                k := pos('[', parameter1);
                l := pos(']', parameter1);
                val('$' + copy(parameter1, k + 1, l - k - 1), v, k);
                if k = 0 then
                begin

                  addopcode(bytes, j);

                  if processhandler.is64Bit then
                    add_qword(bytes, v)
                  else
                    add_dword(bytes, v);

                  Result := True;
                  exit;
                end;
              end;
            end;
          end;

        par_moffs16: if ((paramtype1 = tt_memory_location16) or
            (is_memory_location_default(parameter1))) then
          begin
            if (opcodes[j].paramtype2 = par_ax) and (parameter2uc = 'AX') then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                k := pos('[', parameter1);
                l := pos(']', parameter1);
                val('$' + copy(parameter1, k + 1, l - k - 1), v, k);
                if k = 0 then
                begin

                  addopcode(bytes, j);
                  if processhandler.is64Bit then
                    add_qword(bytes, v)
                  else
                    add_dword(bytes, v);

                  Result := True;
                  exit;
                end;
              end;
            end;
          end;

        par_moffs32: if (paramtype1 = tt_memory_location32) then
          begin
            if (opcodes[j].paramtype2 = par_eax) and ((parameter2uc = 'EAX') or (parameter2uc = 'RAX')) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                k := pos('[', parameter1);
                l := pos(']', parameter1);
                val('$' + copy(parameter1, k + 1, l - k - 1), v, k);
                if k = 0 then
                begin

                  addopcode(bytes, j);
                  if processhandler.is64Bit then
                    add_qword(bytes, v)
                  else
                    add_dword(bytes, v);

                  Result := True;
                  exit;
                end;
              end;
            end;
          end;

        par_3: if (paramtype1 = ttValue) and (v = 3) then
          begin

            addopcode(bytes, j);
            Result := True;
            exit;
          end;

        PAR_AL: if (parameter1uc = 'AL') then
          begin

            if (opcodes[j].paramtype2 = par_dx) and (parameter2uc = 'DX') then
            begin

              addopcode(bytes, j);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if (opcodes[j].opcode1 = eo_ib) and (opcodes[j].opcode2 = eo_none) then
                begin

                  addopcode(bytes, j);
                  add(bytes, [byte(v)]);
                  Result := True;
                  exit;
                end;
              end;

            end;

            if (opcodes[j].paramtype2 = par_moffs8) and ((paramtype2 = tt_memory_location8) or
              (is_memory_location_default(parameter2))) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                k := pos('[', parameter2);
                l := pos(']', parameter2);
                val('$' + copy(parameter2, k + 1, l - k - 1), v, k);
                if k = 0 then
                begin

                  addopcode(bytes, j);
                  if processhandler.is64Bit then
                    add_qword(bytes, v)
                  else
                    add_dword(bytes, v);

                  Result := True;
                  exit;
                end;

              end;
            end;
          end;

        PAR_AX: if (parameter1uc = 'AX') then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2uc = '') then
            begin

              addopcode(bytes, j);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_dx) and (parameter2uc = 'DX') then
            begin

              addopcode(bytes, j);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_r16) and (paramtype2 = tt_register16_bit) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if opcodes[j].opcode1 = eo_prw then
                begin

                  addopcode(bytes, j);
                  Inc(bytes[length(bytes) - 1], get_reg(parameter2));
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm16) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if (opcodes[j].opcode1 = eo_iw) and (opcodes[j].opcode2 = eo_none) then
                begin
                  addopcode(bytes, j);
                  addword(bytes, word(v));
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_moffs16) and
              ((paramtype2 = tt_memory_location16) or (is_memory_location_default(parameter2))) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                k := pos('[', parameter2);
                l := pos(']', parameter2);
                val('$' + copy(parameter2, k + 1, l - k - 1), v, k);
                if k = 0 then
                begin

                  addopcode(bytes, j);
                  if processhandler.is64bit then
                    add_qword(bytes, v)
                  else
                    add_dword(bytes, v);

                  Result := True;
                  exit;
                end;
              end;
            end;

          end;

        PAR_EAX: if ((parameter1uc = 'EAX') or (parameter1uc = 'RAX')) then
          begin

            if (opcodes[j].paramtype2 = par_dx) and (parameter2uc = 'DX') then
            begin

              addopcode(bytes, j);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_r32) and (paramtype2 = tt_register32_bit) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if opcodes[j].opcode1 = eo_prd then
                begin

                  addopcode(bytes, j);
                  k := get_reg(parameter2);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;

                  Inc(bytes[length(bytes) - 1], k);
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                add(bytes, [v]);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm32) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if signedvtype = 8 then
                begin

                  k := startoflist;
                  while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                  begin
                    if (opcodes[k].paramtype1 = par_rm32) and
                      (opcodes[k].paramtype2 = par_imm8) then
                    begin

                      addopcode(bytes, k);
                      Result := create_mod_rm(bytes, eo_to_reg(opcodes[k].opcode1), parameter1);
                      add(bytes, [v]);
                      exit;
                    end;
                    Inc(k);
                  end;
                end;

                if (opcodes[j].opcode1 = eo_id) and (opcodes[j].opcode2 = eo_none) then
                begin
                  if (signedvtype = 64) and rex_w then invalid64_bit_value_for32_bit_field(v);

                  addopcode(bytes, j);
                  add_dword(bytes, v);
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_moffs32) and
              ((paramtype2 = tt_memory_location32) or (is_memory_location_default(parameter2))) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                k := pos('[', parameter2);
                l := pos(']', parameter2);
                val('$' + copy(parameter2, k + 1, l - k - 1), v, k);
                if k = 0 then
                begin

                  addopcode(bytes, j);

                  if processhandler.is64Bit then
                    add_qword(bytes, v)
                  else
                    add_dword(bytes, v);

                  Result := True;
                  exit;
                end;
              end;
            end;

          end;

        par_dx: if (parameter1uc = 'DX') then
          begin
            if (opcodes[j].paramtype2 = par_al) and (parameter2uc = 'AL') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_ax) and (parameter2uc = 'AX') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_eax) and ((parameter2uc = 'EAX') or (parameter2uc = 'RAX')) then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;
          end;

        par_cs: if (parameter1uc = 'CS') then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;
          end;

        par_ds: if (parameter1uc = 'DS') then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;
          end;

        par_es: if (parameter1uc = 'ES') then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;
          end;

        par_ss: if (parameter1uc = 'SS') then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;
          end;

        par_fs: if (parameter1uc = 'FS') then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;
          end;

        par_gs: if (parameter1uc = 'GS') then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := True;
              exit;
            end;
          end;

        par_r8: if (paramtype1 = tt_register8_bit) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              if opcodes[j].opcode1 = eo_prb then
              begin

                addopcode(bytes, j);
                k := get_reg(parameter1);
                if k > 7 then
                begin
                  REX_B := True;
                  k := k and 7;
                end;
                Inc(bytes[length(bytes) - 1], k);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if opcodes[j].opcode1 = eo_prb then
                begin
                  addopcode(bytes, j);
                  k := get_reg(parameter1);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;
                  Inc(bytes[length(bytes) - 1], k);
                  add(bytes, [v]);
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_rm8) and (isrm8(paramtype2)) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;
          end;

        par_r16: if (paramtype1 = tt_register16_bit) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              if opcodes[j].opcode1 = eo_prw then
              begin

                addopcode(bytes, j);
                k := get_reg(parameter1);
                if k > 7 then
                begin
                  rex_b := True;
                  k := k and 7;
                end;
                Inc(bytes[length(bytes) - 1], k);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_ax) and (parameter2uc = 'AX') then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if opcodes[j].opcode1 = eo_prw then
                begin

                  addopcode(bytes, j);
                  k := get_reg(parameter1);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;
                  Inc(bytes[length(bytes) - 1], k);
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].opcode1 = eo_reg) and (opcodes[j].opcode2 = eo_ib) then
              begin
                if vtype > 8 then
                begin

                  k := startoflist;
                  while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                  begin
                    if (opcodes[k].paramtype1 = par_r16) and
                      (opcodes[k].paramtype2 = par_imm16) then
                    begin
                      if (opcodes[k].opcode1 = eo_reg) and (opcodes[j].opcode2 = eo_ib) then
                      begin
                        addopcode(bytes, k);
                        Result := create_mod_rm(bytes, get_reg(parameter1), parameter1);
                        addword(bytes, v);
                        exit;
                      end;
                    end;
                    Inc(k);
                  end;

                end;

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm16) and (paramtype2 = ttValue) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if opcodes[j].opcode1 = eo_prw then
                begin
                  addopcode(bytes, j);
                  k := get_reg(parameter1);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;

                  Inc(bytes[length(bytes) - 1], k);
                  addword(bytes, v);
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_rm8) and (isrm8(paramtype2)) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

            end;

            if (opcodes[j].paramtype2 = par_rm16) and (isrm16(paramtype2)) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                if (opcodes[j].opcode2 = eo_ib) then
                begin

                  if vtype > 8 then
                  begin

                    k := startoflist;
                    while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                    begin
                      if (opcodes[k].paramtype1 = par_r16) and
                        (opcodes[k].paramtype2 = par_rm16) and
                        (opcodes[k].paramtype3 = par_imm16) then
                      begin
                        addopcode(bytes, k);
                        Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                        addword(bytes, v);
                        exit;
                      end;
                      Inc(k);
                    end;
                  end;

                  addopcode(bytes, j);
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                  add(bytes, [v]);
                  exit;
                end;
              end;
            end;
          end;

        par_r32: if (paramtype1 = tt_register32_bit) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              if opcodes[j].opcode1 = eo_prd then
              begin

                addopcode(bytes, j);
                k := get_reg(parameter1);
                if k > 7 then
                begin
                  rex_b := True;
                  k := k and 7;
                end;
                Inc(bytes[length(bytes) - 1], k);
                Result := True;
                exit;
              end
              else
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_r32) and (paramtype2 = tt_register32_bit) then
            begin

              if (opcodes[j].paramtype3 = par_rm32) and (isrm32(paramtype3)) then
              begin

                if opcodes[j].vex_extra_param = 2 then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_m32) and (paramtype3 = tt_memory_location32) then
              begin

                if opcodes[j].vex_extra_param = 2 then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_eax) and ((parameter2uc = 'EAX') or (parameter2uc = 'RAX')) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if opcodes[j].opcode1 = eo_prd then
                begin

                  addopcode(bytes, j);
                  k := get_reg(parameter1);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;
                  Inc(bytes[length(bytes) - 1], k);
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_mm) and (paramtype2 = tt_register_mm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                exit;
              end;

            end;

            if (opcodes[j].paramtype2 = par_ymm) and (paramtype2 = tt_register_ymm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                exit;
              end;

            end;

            if (opcodes[j].paramtype2 = par_cr) and (paramtype2 = tt_register_cr) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_dr) and (paramtype2 = tt_register_dr) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m32) and (isxmm_m32(paramtype2)) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_mm_m64) and (ismm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m64) and (isxmm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m128) and (isxmm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_m32) and (paramtype2 = tt_memory_location32) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_m128) and ((paramtype2 = tt_memory_location128) or
              (is_memory_location_default(parameter2))) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_rm8) and (isrm8(paramtype2) or
              (is_memory_location_default(parameter2))) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_rm16) and (isrm16(paramtype2) or
              (is_memory_location_default(parameter2))) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_rm32) and (isrm32(paramtype2)) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if (opcodes[j].opcode1 = eo_reg) then
                begin
                  addopcode(bytes, j);
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);

                  if opcodes[j].continue_searching_when_offset_too_big and
                    (relative_address_location <> -1) then
                  begin

                    if actualdisplacement > (address + length(bytes)) then
                      v := actualdisplacement - (address + length(bytes))
                    else
                      v := (address + length(bytes)) - actualdisplacement;

                    if v > $7fffffff then
                    begin

                      errorifnotfound := rs_offset_too_big;
                      setlength(bytes, 0);
                      paramtype1 := old_paramtype1;
                      paramtype2 := old_paramtype2;
                      relative_address_location := -1;
                      Inc(j);
                      Result := False;
                      continue;
                    end;
                  end;
                  exit;
                end
                else
                begin
                  if opcodes[j].vex_extra_param = 1 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter1)) and $f;
                    Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                    exit;
                  end;
                end;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                if (opcodes[j].opcode2 = eo_ib) then
                begin
                  if vtype > 8 then
                  begin
                    k := startoflist;
                    while (k <= endoflist) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                    begin
                      if (opcodes[k].paramtype1 = par_r32) and
                        (opcodes[k].paramtype2 = par_rm32) and
                        (opcodes[k].paramtype3 = par_imm32) then
                      begin
                        if (signedvtype = 64) and rex_w then invalid64_bit_value_for32_bit_field(v);

                        addopcode(bytes, k);
                        Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                        add_dword(bytes, v);
                        exit;
                      end;
                      Inc(k);
                    end;
                  end;

                  addopcode(bytes, j);
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                  add(bytes, [v]);
                  exit;
                end;
              end;

              if opcodes[j].paramtype3 = par_r32 then
              begin

                if opcodes[j].vex_extra_param = 3 then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                  exit;
                end;
              end;

            end;

            if (opcodes[j].paramtype2 = par_imm32) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if opcodes[j].opcode1 = eo_prd then
                begin
                  addopcode(bytes, j);
                  k := get_reg(parameter1);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;

                  Inc(bytes[length(bytes) - 1], k);
                  if self.REX_W then
                    add_qword(bytes, v)
                  else
                    add_dword(bytes, v);
                  Result := True;
                  exit;
                end;

                if opcodes[j].opcode1 = eo_reg then
                begin
                  if signedvtype = 8 then
                  begin
                    k := startoflist;
                    while (k <= endoflist) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                    begin
                      if (opcodes[k].paramtype1 = par_r32) and
                        (opcodes[k].paramtype2 = par_imm8) then
                      begin
                        addopcode(bytes, k);
                        create_mod_rm(bytes, get_reg(parameter1), parameter1);
                        add(bytes, [byte(v)]);
                        Result := True;
                        exit;
                      end;
                      Inc(k);
                    end;
                  end;

                  if (signedvtype = 64) and rex_w then invalid64_bit_value_for32_bit_field(v);

                  addopcode(bytes, j);
                  create_mod_rm(bytes, get_reg(parameter1), parameter1);
                  add_dword(bytes, v);
                  Result := True;
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if opcodes[j].opcode1 = eo_prd then
              begin
                addopcode(bytes, j);
                create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                add(bytes, [byte(v)]);
                Result := True;
                exit;
              end;

              if opcodes[j].opcode1 = eo_reg then
              begin
                addopcode(bytes, j);
                create_mod_rm(bytes, get_reg(parameter1), parameter1);
                add(bytes, [byte(v)]);
                Result := True;
                exit;
              end;

            end;

          end;

        par_sreg: if (paramtype1 = tt_register_sreg) then
          begin
            if (opcodes[j].paramtype2 = par_rm16) and (isrm16(paramtype2)) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;
          end;

        par_cr: if (paramtype1 = tt_register_cr) then
          begin
            if (opcodes[j].paramtype2 = par_r32) and (paramtype2 = tt_register32_bit) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;
          end;

        par_dr: if (paramtype1 = tt_register_dr) then
          begin
            if (opcodes[j].paramtype2 = par_r32) and (paramtype2 = tt_register32_bit) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;
          end;

        par_rm8: if (isrm8(paramtype1) or (is_memory_location_default(parameter1) and
            opcodes[j].defaulttype)) then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_1) and (paramtype2 = ttValue) and (v = 1) then
            begin
              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_cl) and (parameter2uc = 'CL') then
            begin
              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                add(bytes, [byte(v)]);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_r8) and (paramtype2 = tt_register8_bit) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;
            end;
          end;

        par_rm16: if (isrm16(paramtype1)) then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_1) and (paramtype2 = ttValue) and (v = 1) then
            begin
              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if vtype = 16 then
                begin

                  k := startoflist;
                  while k <= endoflist do
                  begin
                    if opcodes[k].mnemonic <> tokens[mnemonic] then break;
                    if ((opcodes[k].paramtype1 = par_rm16) and (opcodes[k].paramtype2 = par_imm16)) and
                      ((opcodes[k].paramtype3 = par_noparam) and (parameter3 = '')) then
                    begin

                      addopcode(bytes, k);
                      create_mod_rm(bytes, eo_to_reg(opcodes[k].opcode1), parameter1);
                      addword(bytes, word(v));
                      Result := True;
                      exit;
                    end;
                    Inc(k);
                  end;
                end;

                addopcode(bytes, j);
                create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                add(bytes, [byte(v)]);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm16) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if vtype = 8 then
                begin

                  k := startoflist;
                  while k <= endoflist do
                  begin
                    if opcodes[k].mnemonic <> tokens[mnemonic] then break;
                    if ((opcodes[k].paramtype1 = par_rm16) and (opcodes[k].paramtype2 = par_imm8)) and
                      ((opcodes[k].paramtype3 = par_noparam) and (parameter3 = '')) then
                    begin

                      addopcode(bytes, k);
                      create_mod_rm(bytes, eo_to_reg(opcodes[k].opcode1), parameter1);
                      add(bytes, [byte(v)]);
                      Result := True;
                      exit;
                    end;
                    Inc(k);
                  end;
                end;

                addopcode(bytes, j);
                create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                addword(bytes, word(v));
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_r16) and (paramtype2 = tt_register16_bit) then
            begin

              if (opcodes[j].paramtype3 = par_cl) and (parameter3 = 'CL') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                add(bytes, [v]);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_sreg) and (paramtype2 = tt_register_sreg) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_cl) and (parameter2uc = 'CL') then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

          end;

        par_rm32: if (isrm32(paramtype1) or isrm32(old_paramtype1)) then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_1) and (paramtype2 = ttValue) and (v = 1) then
            begin
              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                if (vtype > 8) or (opcodes[j].signed and (signedvtype > 8)) then
                begin

                  k := startoflist;
                  while k <= endoflist do
                  begin
                    if opcodes[k].mnemonic <> tokens[mnemonic] then break;
                    if ((opcodes[k].paramtype1 = par_rm32) and (opcodes[k].paramtype2 = par_imm32)) and
                      ((opcodes[k].paramtype3 = par_noparam) and (parameter3 = '')) then
                    begin

                      if (signedvtype = 64) and rex_w then invalid64_bit_value_for32_bit_field(v);

                      addopcode(bytes, k);
                      create_mod_rm(bytes, eo_to_reg(opcodes[k].opcode1), parameter1);
                      add_dword(bytes, v);
                      Result := True;
                      exit;
                    end;
                    Inc(k);
                  end;
                end;

                addopcode(bytes, j);
                create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                add(bytes, [byte(v)]);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_imm32) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if signedvtype = 8 then
                begin

                  k := startoflist;
                  while k <= endoflist do
                  begin
                    if opcodes[k].mnemonic <> tokens[mnemonic] then break;
                    if ((opcodes[k].paramtype1 = par_rm32) and (opcodes[k].paramtype2 = par_imm8)) and
                      ((opcodes[k].paramtype3 = par_noparam) and (parameter3 = '')) and
                      ((not opcodes[k].signed) or (signedvtype = 8)) then
                    begin

                      addopcode(bytes, k);
                      create_mod_rm(bytes, eo_to_reg(opcodes[k].opcode1), parameter1);
                      add(bytes, [byte(v)]);
                      Result := True;
                      exit;
                    end;
                    Inc(k);
                  end;
                end;

                if (signedvtype = 64) and rex_w then
                begin

                  invalid64_bit_value_for32_bit_field(v);

                end;

                addopcode(bytes, j);
                create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                add_dword(bytes, dword(v));
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_cl) and (parameter2uc = 'CL') then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_r32) and (paramtype2 = tt_register32_bit) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_cl) and (parameter3 = 'CL') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                add(bytes, [v]);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_mm) and (paramtype2 = tt_register_mm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

            end;

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                add(bytes, [v]);
                exit;
              end;

            end;
          end;

        par_mm: if (paramtype1 = tt_register_mm) then
          begin

            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                add(bytes, [v]);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_mm) and (paramtype2 = tt_register_mm) then
            begin
              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_r32_m16) and ((paramtype1 = tt_register32_bit) or
              (paramtype2 = tt_memory_location16) or is_memory_location_default(parameter2)) then
            begin

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_rm32) and (isrm32(paramtype2)) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m32) and (isxmm_m32(paramtype2)) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_mm_m64) and (ismm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if opcodes[j].paramtype3 = par_imm8 then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m64) and (isxmm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m128) and (isxmm_m128(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;
          end;

        par_mm_m64: if (ismm_m64(paramtype1) or ((paramtype1 = tt_memory_location32) and
            (parameter1[1] = '['))) then
          begin
            if (opcodes[j].paramtype2 = par_mm) and (paramtype2 = tt_register_mm) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
              exit;
            end;
          end;

        par_xmm_m32: if (isxmm_m32(paramtype1) or ((paramtype1 = tt_memory_location32) and
            (parameter1[1] = '['))) then
          begin

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
              exit;
            end;
          end;

        par_xmm_m64: if (isxmm_m64(paramtype1) or ((paramtype1 = tt_memory_location32) and
            (parameter1[1] = '['))) then
          begin

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
              exit;
            end;
          end;

        par_xmm_m128: if (isxmm_m128(paramtype1) or
            ((paramtype1 = tt_memory_location32) and (parameter1[1] = '['))) then
          begin

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
              exit;
            end;
          end;

        par_ymm_m256: if (isymm_m256(paramtype1) or
            ((paramtype1 = tt_memory_location32) and (parameter1[1] = '['))) then
          begin

            if (opcodes[j].paramtype2 = par_ymm) and (paramtype2 = tt_register_ymm) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
              exit;
            end;
          end;

        par_ymm: if paramtype1 = tt_register_ymm then
          begin

            if (opcodes[j].paramtype2 = par_xmm_m16) and (isxmm_m16(paramtype2, parameter2)) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m32) and (isxmm_m32(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m64) and (isxmm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m128) and (isxmm_m128(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_ymm) and (paramtype2 = tt_register_ymm) then
            begin

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin

                if opcodes[j].vex_extra_param = 1 then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter1)) and $f;
                  Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter2);
                  Add(bytes, [v]);
                  exit;
                end
                else
                begin
                  addopcode(bytes, j);
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                  Add(bytes, [v]);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_m128) and
                ((paramtype3 = tt_memory_location128) or (is_memory_location_default(parameter3))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin

                  if (opcodes[j].vex_extra_param = 2) then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;
              end;

              if (opcodes[j].paramtype3 = par_m256) and
                ((paramtype3 = tt_memory_location256) or (is_memory_location_default(parameter3))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin

                  if (opcodes[j].vex_extra_param = 2) then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;
              end;

              if (opcodes[j].paramtype3 = par_ymm_m256) and (isymm_m256(paramtype3) or
                ((paramtype3 = tt_memory_location32) and (parameter3[1] = '['))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin
                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;

                if opcodes[j].paramtype4 = par_imm8 then
                begin

                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  add(bytes, [StrToInt(parameter4)]);
                  exit;
                end;

                if (opcodes[j].paramtype4 = par_ymm) and (paramtype4 = tt_register_ymm) then
                begin

                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  add(bytes, [get_reg(parameter4) shl 4]);
                  exit;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_m128) and ((paramtype2 = tt_memory_location128) or
              (is_memory_location_default(parameter2))) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_m256) and ((paramtype2 = tt_memory_location256) or
              (is_memory_location_default(parameter2))) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm32x) and ((paramtype2 = tt_memory_location32) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('YMM')) then
            begin

              if (opcodes[j].paramtype3 = par_ymm) and (paramtype3 = tt_register_ymm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm32y) and ((paramtype2 = tt_memory_location32) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('XMM')) then
            begin

              if (opcodes[j].paramtype3 = par_ymm) and (paramtype3 = tt_register_ymm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm64x) and ((paramtype2 = tt_memory_location64) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('YMM')) then
            begin

              if (opcodes[j].paramtype3 = par_ymm) and (paramtype3 = tt_register_ymm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm64y) and ((paramtype2 = tt_memory_location64) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('XMM')) then
            begin

              if (opcodes[j].paramtype3 = par_ymm) and (paramtype3 = tt_register_ymm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;
          end;

        par_xmm: if (paramtype1 = tt_register_xmm) then
          begin
            if (opcodes[j].paramtype2 = par_imm8) and (paramtype2 = ttValue) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                add(bytes, [v]);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_mm) and (paramtype2 = tt_register_mm) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if opcodes[j].paramtype3 = par_imm8 then
              begin

                if opcodes[j].vex_extra_param = 1 then
                begin
                  ve_xvvvv := (not get_reg(parameter1)) and $f;
                  Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter2);
                  Add(bytes, [v]);
                  exit;
                end
                else
                begin
                  addopcode(bytes, j);
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                  Add(bytes, [v]);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_xmm) and (paramtype3 = tt_register_xmm) then
              begin

                if opcodes[j].vex_extra_param = 2 then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_r32_m8) and ((paramtype3 = tt_register32_bit) or
                (paramtype3 = tt_memory_location8) or (is_memory_location_default(parameter2))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin
                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;

                if opcodes[j].paramtype4 = par_imm8 then
                begin

                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  add(bytes, [StrToInt(parameter4)]);
                  exit;
                end;

              end;

              if (opcodes[j].paramtype3 = par_rm32) and (isrm32(paramtype3) or
                ((paramtype3 = tt_memory_location32) and (parameter3[1] = '['))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin
                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;

                if opcodes[j].paramtype4 = par_imm8 then
                begin

                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);

                  add(bytes, [StrToInt(parameter4)]);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_xmm_m32) and (isxmm_m32(paramtype3) or
                ((paramtype3 = tt_memory_location32) and (parameter3[1] = '['))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin
                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;

                if opcodes[j].paramtype4 = par_imm8 then
                begin

                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);

                  add(bytes, [StrToInt(parameter4)]);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_m64) and ((paramtype3 = tt_memory_location64) or
                (is_memory_location_default(parameter3))) then
              begin

                if (opcodes[j].vex_extra_param = 2) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_m128) and
                ((paramtype3 = tt_memory_location128) or (is_memory_location_default(parameter3))) then
              begin

                if (opcodes[j].vex_extra_param = 2) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter2)) and $f;
                  Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                  exit;
                end;
              end;

              if (opcodes[j].paramtype3 = par_xmm_m64) and (isxmm_m64(paramtype3) or
                ((paramtype3 = tt_memory_location32) and (parameter3[1] = '['))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin
                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;

                if opcodes[j].paramtype4 = par_imm8 then
                begin

                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    add(bytes, [StrToInt(parameter4)]);
                    exit;
                  end;
                end;
              end;

              if (opcodes[j].paramtype3 = par_xmm_m128) and (isxmm_m128(paramtype3) or
                ((paramtype3 = tt_memory_location32) and (parameter3[1] = '['))) then
              begin

                if opcodes[j].paramtype4 = par_noparam then
                begin

                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    exit;
                  end;
                end;

                if (opcodes[j].paramtype4 = par_xmm) and (paramtype4 = tt_register_xmm) then
                begin

                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    add(bytes, [get_reg(parameter4) shl 4]);
                    exit;
                  end;
                end;

                if opcodes[j].paramtype4 = par_imm8 then
                begin

                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter1), parameter3);
                    add(bytes, [StrToInt(parameter4)]);
                    exit;
                  end;
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm32x) and ((paramtype2 = tt_memory_location32) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('YMM')) then
            begin

              if (opcodes[j].paramtype3 = par_xmm) and (paramtype3 = tt_register_xmm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm32y) and ((paramtype2 = tt_memory_location32) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('XMM')) then
            begin

              if (opcodes[j].paramtype3 = par_xmm) and (paramtype3 = tt_register_xmm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm64x) and ((paramtype2 = tt_memory_location64) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('YMM')) then
            begin

              if (opcodes[j].paramtype3 = par_xmm) and (paramtype3 = tt_register_xmm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_vm64y) and ((paramtype2 = tt_memory_location64) or
              is_memory_location_default(parameter2)) and (not parameter2.Contains('XMM')) then
            begin

              if (opcodes[j].paramtype3 = par_xmm) and (paramtype3 = tt_register_xmm) then
              begin

                if (opcodes[j].vex_extra_param = 3) then
                begin
                  addopcode(bytes, j);
                  ve_xvvvv := (not get_reg(parameter3)) and $f;
                  exit(create_mod_rm(bytes, get_reg(parameter1), parameter2));
                end;
              end;
            end;

            if (opcodes[j].paramtype2 = par_ymm_m256) and (isymm_m256(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_m32) and ((paramtype2 = tt_memory_location32) or
              (is_memory_location_default(parameter2))) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_m64) and ((paramtype2 = tt_memory_location64) or
              (is_memory_location_default(parameter2))) then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_m128) and ((paramtype2 = tt_memory_location128) or
              (is_memory_location_default(parameter2))) then
            begin

              if opcodes[j].paramtype3 = par_noparam then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if opcodes[i].paramtype3 = par_imm8 then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                exit;
              end;

            end;

            if (opcodes[j].paramtype2 = par_r32_m8) and ((paramtype2 = tt_register32_bit) or
              (paramtype2 = tt_memory_location8) or (is_memory_location_default(parameter2))) then
            begin

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                addopcode(bytes, j);
                create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_rm32) and (isrm32(paramtype2)) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_mm_m64) and (ismm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m8) and isxmm_m8(paramtype2, parameter2) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m16) and isxmm_m16(paramtype2, parameter2) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m32) and isxmm_m32(paramtype2) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                addopcode(bytes, j);
                create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m64) and (isxmm_m64(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin
                addopcode(bytes, j);
                create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                Result := True;
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm_m128) and (isxmm_m128(paramtype2) or
              ((paramtype2 = tt_memory_location32) and (parameter2[1] = '['))) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter1), parameter2);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_imm8) and (paramtype3 = ttValue) then
              begin

                addopcode(bytes, j);
                create_mod_rm(bytes, get_reg(parameter1), parameter2);
                add(bytes, [v]);
                Result := True;
                exit;
              end;
            end;

          end;

        par_m8: if ((paramtype1 = tt_memory_location8) or is_memory_location_default(parameter1)) then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;
          end;

        par_m16:
        begin
          if ((paramtype1 = tt_memory_location16) or is_memory_location_default(parameter1)) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;
          end;

        end;

        par_m32: if (paramtype1 = tt_memory_location32) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;

            if (opcodes[j].paramtype2 = par_r32) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm) and ((paramtype2 = tt_register_xmm) or
              is_memory_location_default(parameter2)) then
            begin
              if (opcodes[j].paramtype3 = par_noparam) or (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;
            end;
          end;

        par_m64:
          if (paramtype1 = tt_memory_location64) or (paramtype1 = tt_memory_location32) then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              if (gettokentype(parameter1, parameter2) = tt_memory_location64) or
                is_memory_location_default(parameter1) then
              begin

                addopcode(bytes, j);
                Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
                exit;
              end;
            end;

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) or (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;
            end;
          end;

        par_m80: if ((paramtype1 = tt_memory_location80) or
            ((paramtype1 = tt_memory_location32) and (parameter1[1] = '['))) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              addopcode(bytes, j);
              Result := create_mod_rm(bytes, eo_to_reg(opcodes[j].opcode1), parameter1);
              exit;
            end;
          end;

        par_m128: if ((paramtype1 = tt_memory_location128) or
            (is_memory_location_default(parameter1))) then
          begin

            if (opcodes[j].paramtype2 = par_xmm) and (paramtype2 = tt_register_xmm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_xmm) and (paramtype3 = tt_register_xmm) then
              begin

                if (opcodes[j].paramtype4 = par_noparam) and (parameter4 = '') then
                begin
                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter3), parameter1);
                    exit;
                  end;
                end;
              end;
            end;
          end;

        par_m256: if ((paramtype1 = tt_memory_location256) or
            (is_memory_location_default(parameter1))) then
          begin

            if (opcodes[j].paramtype2 = par_ymm) and (paramtype2 = tt_register_ymm) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                addopcode(bytes, j);
                Result := create_mod_rm(bytes, get_reg(parameter2), parameter1);
                exit;
              end;

              if (opcodes[j].paramtype3 = par_ymm) and (paramtype3 = tt_register_ymm) then
              begin

                if (opcodes[j].paramtype4 = par_noparam) and (parameter4 = '') then
                begin
                  if opcodes[j].vex_extra_param = 2 then
                  begin
                    addopcode(bytes, j);
                    ve_xvvvv := (not get_reg(parameter2)) and $f;
                    Result := create_mod_rm(bytes, get_reg(parameter3), parameter1);
                    exit;
                  end;
                end;
              end;

            end;
          end;

        par_rel8: if (paramtype1 = ttValue) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              if (parameter1[1] in ['-', '+']) then
              begin
                if ((not override_short) and (vtype > 8)) or (override_long) then
                begin

                  k := startoflist;
                  while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                  begin
                    if (opcodes[k].paramtype1 = par_rel32) and (opcodes[k].paramtype2 = par_noparam) then
                    begin

                      addopcode(bytes, k);
                      add_dword(bytes, v);
                      Result := True;
                      exit;
                    end;
                    Inc(k);
                  end;

                end;

                addopcode(bytes, j);
                add(bytes, [v]);
                Result := True;
                exit;
              end
              else
              begin

                if (not override_short) and ((override_long) or (value_to_type(
                  (v - address - integer(opcodes[j].bytes + 1))) > 8)) then
                begin

                  k := startoflist;
                  while (k <= opcode_count) and (opcodes[k].mnemonic = tokens[mnemonic]) do
                  begin
                    if (opcodes[k].paramtype1 = par_rel32) and (opcodes[k].paramtype2 = par_noparam) then
                    begin

                      addopcode(bytes, k);
                      add_dword(bytes, dword(v - address - ptruint(opcodes[k].bytes + 4)));
                      Result := True;
                      exit;
                    end;
                    Inc(k);
                  end;
                end
                else
                begin

                  addopcode(bytes, j);

                  b := ptruint(v - address - ptruint((opcodes[j].bytes + 1))) and $ff;

                  add(bytes, [b]);
                  Result := True;
                  exit;
                end;
              end;

            end;
          end;

        par_rel32: if (paramtype1 = ttValue) then
          begin
            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin
              if parameter1[1] in ['-', '+'] then
              begin

                addopcode(bytes, j);
                add_dword(bytes, v);
                Result := True;
                exit;
              end else
              begin

                addopcode(bytes, j);

                add_dword(bytes, dword(v - address - ptruint(opcodes[j].bytes + 4)));
                Result := True;
                exit;
              end;
            end;
          end;

        par_st0: if ((parameter1uc = 'ST(0)') or (parameter1uc = 'ST')) then
          begin

            if (opcodes[j].paramtype2 = par_st) and (paramtype2 = tt_register_st) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if (opcodes[j].opcode1 = eo_pi) then
                begin

                  addopcode(bytes, j);
                  k := get_reg(parameter2);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;
                  Inc(bytes[length(bytes) - 1], k);
                  Result := True;
                  exit;
                end;

              end;
            end;
          end;

        par_st: if (paramtype1 = tt_register_st) then
          begin

            if (opcodes[j].paramtype2 = par_noparam) and (parameter2 = '') then
            begin

              addopcode(bytes, j);
              k := get_reg(parameter1);
              if k > 7 then
              begin
                rex_b := True;
                k := k and 7;
              end;
              Inc(bytes[length(bytes) - 1], k);
              Result := True;
              exit;
            end;

            if (opcodes[j].paramtype2 = par_st0) and ((parameter2uc = 'ST(0)') or (parameter2uc = 'ST')) then
            begin

              if (opcodes[j].paramtype3 = par_noparam) and (parameter3 = '') then
              begin
                if (opcodes[j].opcode1 = eo_pi) then
                begin

                  addopcode(bytes, j);
                  k := get_reg(parameter1);
                  if k > 7 then
                  begin
                    rex_b := True;
                    k := k and 7;
                  end;
                  Inc(bytes[length(bytes) - 1], k);
                  Result := True;
                  exit;
                end;

              end;
            end;
          end;

      end;

      paramtype1 := old_paramtype1;
      paramtype2 := old_paramtype2;

      Inc(j);
    end;

  finally

    if Result then
    begin

      if processhandler.is64bit then
      begin
        if opcodes[j].W0 then
          REX_W := False;

        if opcodes[j].W1 then
          REX_W := True;
      end;

      if opcodes[j].hasvex then
      begin

        bigvex := (opcodes[j].vex_leading_opcode > lo_0f) or REX_B or REX_X or REX_W;

        if not bigvex then
        begin

          setlength(bytes, length(bytes) + 2);
          for i := length(bytes) - 1 downto rex_prefix_location + 2 do
            bytes[i] := bytes[i - 2];

          bytes[rex_prefix_location] := $c5;
          p_vex2_byte(@bytes[rex_prefix_location + 1])^.pp := integer(opcodes[j].vex_opcode_extension);
          p_vex2_byte(@bytes[rex_prefix_location + 1])^.L := opcodes[j].vex_l;
          p_vex2_byte(@bytes[rex_prefix_location + 1])^.vvvv := ve_xvvvv;
          p_vex2_byte(@bytes[rex_prefix_location + 1])^.R := ifthen(REX_R, 0, 1);
          if relative_address_location <> -1 then Inc(relative_address_location, 2);
        end
        else
        begin

          setlength(bytes, length(bytes) + 3);
          for i := length(bytes) - 1 downto rex_prefix_location + 3 do
            bytes[i] := bytes[i - 3];

          bytes[rex_prefix_location] := $c4;
          pvex3_byte(@bytes[rex_prefix_location + 1])^.mmmmm := integer(opcodes[j].vex_leading_opcode);
          pvex3_byte(@bytes[rex_prefix_location + 1])^.B := ifthen(REX_B, 0, 1);
          pvex3_byte(@bytes[rex_prefix_location + 1])^.X := ifthen(REX_X, 0, 1);
          pvex3_byte(@bytes[rex_prefix_location + 1])^.R := ifthen(REX_R, 0, 1);
          pvex3_byte(@bytes[rex_prefix_location + 1])^.pp := integer(opcodes[j].vex_opcode_extension);
          pvex3_byte(@bytes[rex_prefix_location + 1])^.L := opcodes[j].vex_l;
          pvex3_byte(@bytes[rex_prefix_location + 1])^.vvvv := ve_xvvvv;
          pvex3_byte(@bytes[rex_prefix_location + 1])^.W := ifthen(REX_W, 1, 0);

          if relative_address_location <> -1 then Inc(relative_address_location, 3);
        end;

        rex_prefix := 0;
      end;

      if processhandler.is64bit then
      begin
        if rex_prefix <> 0 then
        begin
          if rex_prefix_location = -1 then raise e_assembler_exception.Create(rs_assembler_error);
          rex_prefix := rex_prefix or $40;
          setlength(bytes, length(bytes) + 1);
          for i := length(bytes) - 1 downto rex_prefix_location + 1 do
            bytes[i] := bytes[i - 1];

          bytes[rex_prefix_location] := rex_prefix;

          if relative_address_location <> -1 then Inc(relative_address_location);
        end;

        if relative_address_location <> -1 then
        begin

          if actualdisplacement > (address + length(bytes)) then
            v := actualdisplacement - (address + length(bytes))
          else
            v := (address + length(bytes)) - actualdisplacement;

          if v > $7fffffff then
          begin
            setlength(bytes, 0);

            if not skiprangecheck then
              raise e_assembler_exception_offset_too_big.Create(rs_offset_too_big);
          end
          else
            pdword(@bytes[relative_address_location])^ := actualdisplacement - (address + length(bytes));

        end;

      end;
    end;
  end;

  if not Result then
  begin
    if (errorifnotfound <> '') then
    begin
      if (not skiprangecheck) then
        raise e_assembler_exception_offset_too_big.Create(errorifnotfound)
      else
        exit(True);
    end;
  end;

  if needs_address_switch_prefix then
  begin
    if can_do_address_switch then
    begin

      setlength(bytes, length(bytes) + 1);
      for i := length(bytes) - 1 downto 1 do
        bytes[i] := bytes[i - 1];

      bytes[0] := $67;
    end
    else
      raise e_assembler_exception.Create('Invalid address');
  end;
end;

procedure t_single_line_assembler.invalid64_bit_value_for32_bit_field(v: qword);
var
  newv: qword;
begin
  if ((v shr 32) = 0) and ((v shr 31 and 1) = 1) then
  begin
    newv := qword($ffffffff00000000) or v;
    if (not nagged_the_user_about_wrong_signed_value) and (GetCurrentThreadId = MainThreadID) then
    begin
      nagged_the_user_about_wrong_signed_value_answer :=
        MessageDlg(format(rs_invalid64_bit_value_for32_bit_field, [v, newv]), mtWarning,
        [mbYes, mbNo], 0) = mrYes;
      nagged_the_user_about_wrong_signed_value := True;
    end;

    if nagged_the_user_about_wrong_signed_value and
      (not nagged_the_user_about_wrong_signed_value_answer) then
      raise e_assembler_exception.Create(rs_invalid_value_for32_bit);
  end
  else
    raise e_assembler_exception.Create(rs_invalid_value_for32_bit);
end;

function t_single_line_assembler.handle_too_big_address(opcode: string; address: ptrUint;
  var bytes: t_assembler_bytes; actualdisplacement: integer): boolean;
var
  push1: t_assembler_bytes;
  movrax1: t_assembler_bytes;
  movrax2: t_assembler_bytes;
  movaddressconfig: t_assembler_bytes;
  pop1: t_assembler_bytes;
  modifiedoriginal: t_assembler_bytes;

  toreplace: string;
  i, j: integer;
begin
  i := pos('[', opcode);
  j := pos(']', opcode);
  toreplace := copy(opcode, i + 1, j - i - 1);

  Result := assemble('push rax', address, push1);
  if Result then Result := assemble('mov rax,' + toreplace, address, movrax1);
  if Result then Result := assemble('mov rax,[rax]', address, movrax2);
  if Result then Result := assemble('mov [rsp-8],rax', address, movaddressconfig);
  if Result then Result := assemble('pop rax', address, pop1);

  if Result then
  begin
    opcode := stringreplace(opcode, toreplace, 'rsp-10', []);
    Result := assemble(opcode, address, modifiedoriginal);

    if Result then
    begin

      setlength(bytes, length(push1) + length(movrax1) + length(movrax2) + length(
        movaddressconfig) + length(pop1) + length(modifiedoriginal));
      j := 0;

      for i := 0 to length(push1) do
      begin
        bytes[j] := push1[i];
        Inc(j);
      end;

      for i := 0 to length(movrax1) do
      begin
        bytes[j] := movrax1[i];
        Inc(j);
      end;

      for i := 0 to length(movrax2) do
      begin
        bytes[j] := movrax2[i];
        Inc(j);
      end;

      for i := 0 to length(movaddressconfig) do
      begin
        bytes[j] := movaddressconfig[i];
        Inc(j);
      end;

      for i := 0 to length(pop1) do
      begin
        bytes[j] := pop1[i];
        Inc(j);
      end;

      for i := 0 to length(modifiedoriginal) do
      begin
        bytes[j] := modifiedoriginal[i];
        Inc(j);
      end;

    end;
  end;
end;

var
  i, j, k: integer;
  lastentry: integer = 1;
  lastindex: p_index_array = nil;

  tm: TThreadManager;
  old_release_thread_vars: procedure;

procedure releasesla;
begin
  if sla <> nil then
    FreeAndNil(sla);

  if assigned(old_release_thread_vars) then
    old_release_thread_vars;
end;

procedure add_pseudo_op_list_entry(op: string; handler: t_pseudo_op_handler; optval: integer);
var
  p: p_pseudo_op_data;
begin
  getmem(p, SizeOf(t_pseudo_op_data));
  p^.handler := handler;
  p^.optval := optval;
  pseudooplist.Add(op, p);
end;

var
  pseudoopequations: array [0..31] of
  string = ('EQ', 'LT', 'LE', 'ONORD', 'NEQ', 'NLT', 'NLE', 'ORD',
    'EQ_UQ', 'NGE', 'NGT', 'FALSE',
    'NEQ_OQ', 'GE', 'GT', 'TRUE', 'EQ_OS',
    'LT_OQ', 'LE_OQ', 'UNORD_S', 'NEQ_US', 'NLT_UQ', 'NLE_UQ', 'ORD_S',
    'EQ_US', 'NGE_UQ', 'NGT_UQ',
    'FALSE_OS', 'NEQ_OS', 'GE_OQ', 'GT_OQ', 'TRUE_US');

initialization

  for i := 0 to 25 do
  begin
    assemblerindex[i].startentry := -1;
    assemblerindex[i].NextEntry := -1;
    assemblerindex[i].SubIndex := nil;
    k := 0;
    for j := lastentry to opcode_count do
    begin
      if Ord(opcodes[j].mnemonic[1]) = (Ord('A') + i) then
      begin

        if lastindex <> nil then
          lastindex[0].nextentry := j;

        lastindex := @assemblerindex[i];
        assemblerindex[i].startentry := j;
        assemblerindex[i].SubIndex := nil;
        lastentry := j;
        break;
      end;

      if Ord(opcodes[j].mnemonic[1]) > (Ord('A') + i) then
        break;

    end;

  end;

  if assemblerindex[25].startentry <> -1 then
    assemblerindex[25].NextEntry := opcode_count;

  for i := 0 to 25 do
  begin
    if assemblerindex[i].startentry <> -1 then
    begin

      getmem(assemblerindex[i].SubIndex, 26 * sizeof(tindex));
      for j := 0 to 25 do
      begin
        assemblerindex[i].SubIndex[j].startentry := -1;
        assemblerindex[i].SubIndex[j].NextEntry := -1;
        assemblerindex[i].SubIndex[j].SubIndex := nil;
      end;

      lastindex := nil;
      if (assemblerindex[i].NextEntry = -1) then
        assemblerindex[i].NextEntry := opcode_count + 1;

      for j := 0 to 25 do
      begin
        for k := assemblerindex[i].startentry to assemblerindex[i].NextEntry - 1 do
        begin
          if Ord(opcodes[k].mnemonic[2]) = (Ord('A') + j) then
          begin
            if lastindex <> nil then
              lastindex[0].nextentry := k;

            lastindex := @assemblerindex[i].SubIndex[j];
            assemblerindex[i].SubIndex[j].startentry := k;
            break;
          end;
        end;
      end;

    end;
  end;

  pseudoOplist := TStringHashList.Create(True);

  for i := 0 to 8 do
    add_pseudo_op_list_entry('CMP' + pseudoopequations[i] + 'SD', @pseudo_op_cmpsd, i);

  for i := 0 to 31 do
    add_pseudo_op_list_entry('VCMP' + pseudoopequations[i] + 'SD', @pseudo_op_vcmpsd, i);

  for i := 0 to 8 do
    add_pseudo_op_list_entry('CMP' + pseudoopequations[i] + 'SS', @pseudo_op_cmpss, i);

  for i := 0 to 31 do
    add_pseudo_op_list_entry('VCMP' + pseudoopequations[i] + 'SS', @pseudo_op_vcmpss, i);

  for i := 0 to 8 do
    add_pseudo_op_list_entry('CMP' + pseudoopequations[i] + 'PD', @pseudo_op_cmppd, i);

  for i := 0 to 31 do
    add_pseudo_op_list_entry('VCMP' + pseudoopequations[i] + 'PD', @pseudo_op_vcmppd, i);

  for i := 0 to 8 do
    add_pseudo_op_list_entry('CMP' + pseudoopequations[i] + 'PS', @pseudo_op_cmpps, i);

  for i := 0 to 31 do
    add_pseudo_op_list_entry('VCMP' + pseudoopequations[i] + 'PS', @pseudo_op_vcmpps, i);

  GetThreadManager(tm);
  old_release_thread_vars := tm.ReleaseThreadVars;
  tm.ReleaseThreadVars := @ReleaseSLA;
  SetThreadManager(tm);

  sla := t_single_line_assembler.Create;

finalization

  if sla <> nil then
    FreeAndNil(sla);

end.
