unit memrecDataStructures;

{$mode delphi}

interface

uses
  Classes, SysUtils, autoassembler;

type
  t_memrec_string_data = record
    unicode: boolean;
    codepage: boolean;
    length: integer;
    zero_terminate: boolean;
  end;

  t_mem_rec_bit_data = record
    Bit: byte;
    bitlength: integer;
    showasbinary: boolean;
  end;

  t_mem_rec_byte_data = record
    bytelength: integer;
  end;

  t_mem_rec_auto_assembler_data = record
    script: TStringList;
    disableinfo: t_disable_info;
    last_execution_failed: boolean;
    last_execution_failed_reason: string;
  end;

  t_mem_rec_extra_data = record
    case integer of
      1: (stringData: t_memrec_string_data);
      2: (bit_data: t_mem_rec_bit_data);
      3: (byteData: t_mem_rec_byte_data);
  end;

implementation

end.
