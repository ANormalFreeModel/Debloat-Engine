unit extcont;

{$mode delphi}

interface

uses
  Classes, SysUtils, jwawindows, Windows;

const
  CONTEXT_EXTENDED = $20;

type
  t_jcl_mm_content_type = (mt8_bytes, mt4_words, mt2d_words, mt1q_word, mt2_singles, mt1_double);

  t_jcl_mm_register = packed record
    case t_jcl_mm_content_type of
      mt8_bytes: (Bytes: array [0..7] of byte;);
      mt4_words: (Words: array [0..3] of word;);
      mt2d_words: (DWords: array [0..1] of cardinal;);
      mt1q_word: (QWords: int64;);
      mt2_singles: (Singles: array [0..1] of single;);
      mt1_double: (Doubles: double;);
  end;

  t_jcl_fpu_content_type = (ftExtended, ft_mm);

  t_jcl_fpu_data = packed record
    case t_jcl_fpu_content_type of
      ftExtended: (FloatValue: extended;);
      ft_mm: (mm_register: t_jcl_mm_register;
        Reserved: word;);
  end;

  t_jcl_fpu_register = packed record
    Data: t_jcl_fpu_data;
    Reserved: array [0..5] of byte;
  end;

  t_jcl_fpu_registers = array [0..7] of t_jcl_fpu_register;

  t_jcl_xmm_content_type = (xt16_bytes, xt8_words, xt4d_words, xt2q_words,
    xt4_singles, xt2_doubles);

  t_jcl_xmm_register = packed record
    case t_jcl_xmm_content_type of
      xt16_bytes: (Bytes: array [0..15] of byte;);
      xt8_words: (Words: array [0..7] of word;);
      xt4d_words: (DWords: array [0..3] of cardinal;);
      xt2q_words: (QWords: array [0..1] of int64;);
      xt4_singles: (Singles: array [0..3] of single;);
      xt2_doubles: (Doubles: array [0..1] of double;);
  end;

  t_jcl_processor_size = (ps32_bits, ps64_bits);

  t_jcl_xmm_registers = packed record
    case t_jcl_processor_size of
      ps32_bits: (legacy_xmm: array [0..7] of t_jcl_xmm_register;
        legacy_reserved: array [0..127] of byte;);
      ps64_bits: (long_xmm: array [0..15] of t_jcl_xmm_register;);
  end;

  textended_registers = packed record

    FCW: word;
    FSW: word;
    FTW: byte;
    Reserved1: byte;
    FOP: word;
    FpuIp: cardinal;
    CS: word;
    Reserved2: word;
    FpuDp: cardinal;
    DS: word;
    Reserved3: word;
    MXCSR: cardinal;
    MXCSRMask: cardinal;
    fpu_registers: t_jcl_fpu_registers;
    XMMRegisters: t_jcl_xmm_registers;
    Reserved4: array [416..511] of byte;
  end;

type
  _ECONTEXT = packed record
    ContextFlags: DWORD;
    Dr0: DWORD;
    Dr1: DWORD;
    Dr2: DWORD;
    Dr3: DWORD;
    Dr6: DWORD;
    Dr7: DWORD;

    FloatSave: TFloatingSaveArea;

    SegGs: DWORD;
    SegFs: DWORD;
    SegEs: DWORD;
    SegDs: DWORD;

    Edi: DWORD;
    Esi: DWORD;
    Ebx: DWORD;
    Edx: DWORD;
    Ecx: DWORD;
    Eax: DWORD;

    Ebp: DWORD;
    Eip: DWORD;
    SegCs: DWORD;
    EFlags: DWORD;
    Esp: DWORD;
    SegSs: DWORD;

    ext: textended_registers;
  end;
  ECONTEXT = _ECONTEXT;
  te_context = ECONTEXT;
  pe_context = ^te_context;

implementation

end.
