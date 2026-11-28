unit LastDisassembleData;

{$mode delphi}

interface

uses
  Classes, SysUtils, commonTypeDefs;

type
  t_dis_assembler_value_type = (dvt_none = 0, dvt_address = 1, dvt_value = 2);

  t_disassembler_class = (dc_x86, dc_arm, dc_arm64, dc_thumb);

  t_last_disassemble_data = record
    address: PtrUint;
    prefix: string;
    prefixsize: integer;
    opcode: string;
    parameters: string;
    description: string;
    commentsoverride: string;
    Bytes: array of byte;
    seperator_count: integer;
    Seperators: array [0..5] of integer;
    modrm_value_type: t_dis_assembler_value_type;
    modrm_value: ptrUint;
    parameter_value_type: t_dis_assembler_value_type;
    parameterValue: ptrUint;

    datasize: integer;
    isfloat: boolean;
    isfloat64: boolean;
    iscloaked: boolean;

    has_sib: boolean;
    sib_index: integer;
    sib_scaler: integer;

    isjump: boolean;
    iscall: boolean;
    isret: boolean;
    isrep: boolean;
    isconditionaljump: boolean;
    will_jump_according_to_context: boolean;

    riprelative: integer;

    Disassembler: t_disassembler_class;

  end;

  p_last_disassemble_data = ^t_last_disassemble_data;

implementation

end.
