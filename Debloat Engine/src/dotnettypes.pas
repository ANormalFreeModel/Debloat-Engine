unit DotNetTypes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

resourcestring
  rs_dnt_end = 'END';
  rs_dnt_void = 'void';
  rs_dnt_bool = 'bool';
  rs_dnt_char = 'char';
  rs_dnt_byte_signed = 'Byte (Signed)';
  rs_dnt_byte = 'Byte';
  rs_dnt2_byte_signed = '2 Byte (Signed)';
  rs_dnt2_byte = '2 Byte';
  rs_dnt4_byte_signed = '4 Byte (Signed)';
  rs_dnt4_byte = '4 Byte';
  rs_dnt8_byte_signed = '8 Byte (Signed)';
  rs_dnt8_byte = '8 Byte';
  rs_dnt_float = 'Float';
  rs_dnt_double = 'Double';
  rs_dnt_string = 'String';
  rs_dnt_pointer = 'Pointer';
  rs_dnt_reference = 'Reference';
  rs_dnt_value_type = 'ValueType';
  rs_dnt_class = 'Class';
  rs_dnt_var = 'Var';
  rs_dnt_array = 'Array';
  rs_dnt_generic_inst = 'GenericInst';
  rs_dnt_typed_by_ref = 'Typed By Ref';
  rs_dnt_signed = 'Signed';
  rs_dnt_unsigned = 'Unsigned';
  rs_dnt_function_pointer = 'Function Pointer';
  rs_dnt_object = 'Object';
  rs_dntsz_array = 'SZ Array';
  rs_dntm_var = 'MVar';
  rs_dntcmod_reqd = 'CMOD_REQD';
  rs_dntcmod_opt = 'CMOD_OPT';
  rs_dnt_internal = 'Internal';
  rs_dntmax = 'MAX';
  rs_dnt_modifier = 'Modifier';
  rs_dnt_sentinel = 'Sentinel';
  rs_dnt_pinned = 'Pinned';

const
  ELEMENT_TYPE_END = $00;
  ELEMENT_TYPE_VOID = $01;
  ELEMENT_TYPE_BOOLEAN = $02;
  ELEMENT_TYPE_CHAR = $03;
  ELEMENT_TYPE_I1 = $04;
  ELEMENT_TYPE_U1 = $05;
  ELEMENT_TYPE_I2 = $06;
  ELEMENT_TYPE_U2 = $07;
  ELEMENT_TYPE_I4 = $08;
  ELEMENT_TYPE_U4 = $09;
  ELEMENT_TYPE_I8 = $0a;
  ELEMENT_TYPE_U8 = $0b;
  ELEMENT_TYPE_R4 = $0c;
  ELEMENT_TYPE_R8 = $0d;
  ELEMENT_TYPE_STRING = $0e;

  ELEMENT_TYPE_PTR = $0f;
  ELEMENT_TYPE_BYREF = $10;

  ELEMENT_TYPE_VALUETYPE = $11;
  ELEMENT_TYPE_CLASS = $12;
  ELEMENT_TYPE_VAR = $13;
  ELEMENT_TYPE_ARRAY = $14;
  ELEMENT_TYPE_GENERICINST = $15;
  ELEMENT_TYPE_TYPEDBYREF = $16;

  ELEMENT_TYPE_I = $18;
  ELEMENT_TYPE_U = $19;
  ELEMENT_TYPE_FNPTR = $1b;
  ELEMENT_TYPE_OBJECT = $1c;
  ELEMENT_TYPE_SZARRAY = $1d;

  ELEMENT_TYPE_MVAR = $1e;

  ELEMENT_TYPE_CMOD_REQD = $1f;
  ELEMENT_TYPE_CMOD_OPT = $20;

  ELEMENT_TYPE_INTERNAL = $21;

  ELEMENT_TYPE_MAX = $22;

  ELEMENT_TYPE_MODIFIER = $40;
  ELEMENT_TYPE_SENTINEL = $41;
  ELEMENT_TYPE_PINNED = $45;

  fd_field_access_mask = $0007;
  fd_private_scope = $0000;
  fd_private = $0001;
  fd_fam_and_assem = $0002;
  fd_assembly = $0003;
  fd_family = $0004;
  fd_fam_or_assem = $0005;
  fd_public = $0006;

  fd_static = $0010;
  fd_init_only = $0020;
  fd_literal = $0040;
  fd_not_serialized = $0080;

  fd_special_name = $0200;

  fd_pinvoke_impl = $2000;

  fd_reserved_mask = $9500;
  fd_rt_special_name = $0400;
  fd_has_field_marshal = $1000;
  fd_has_default = $8000;
  fd_has_field_rva = $0100;

function dot_net_type_to_string(dntype: dword): string;

implementation

function dot_net_type_to_string(dntype: dword): string;
begin
  Result := rs_dnt_pointer;
  case dntype of
    ELEMENT_TYPE_END: Result := rs_dnt_end;
    ELEMENT_TYPE_VOID: Result := rs_dnt_void;
    ELEMENT_TYPE_BOOLEAN: Result := rs_dnt_bool;
    ELEMENT_TYPE_CHAR: Result := rs_dnt_char;
    ELEMENT_TYPE_I1: Result := rs_dnt_byte_signed;
    ELEMENT_TYPE_U1: Result := rs_dnt_byte;
    ELEMENT_TYPE_I2: Result := rs_dnt2_byte_signed;
    ELEMENT_TYPE_U2: Result := rs_dnt2_byte;
    ELEMENT_TYPE_I4: Result := rs_dnt4_byte_signed;
    ELEMENT_TYPE_U4: Result := rs_dnt4_byte;
    ELEMENT_TYPE_I8: Result := rs_dnt8_byte_signed;
    ELEMENT_TYPE_U8: Result := rs_dnt8_byte;
    ELEMENT_TYPE_R4: Result := rs_dnt_float;
    ELEMENT_TYPE_R8: Result := rs_dnt_double;
    ELEMENT_TYPE_STRING: Result := rs_dnt_string;
    ELEMENT_TYPE_PTR: Result := rs_dnt_pointer;
    ELEMENT_TYPE_BYREF: Result := rs_dnt_reference;
    ELEMENT_TYPE_VALUETYPE: Result := rs_dnt_value_type;
    ELEMENT_TYPE_CLASS: Result := rs_dnt_class;
    ELEMENT_TYPE_VAR: Result := rs_dnt_var;
    ELEMENT_TYPE_ARRAY: Result := rs_dnt_array;
    ELEMENT_TYPE_GENERICINST: Result := rs_dnt_generic_inst;
    ELEMENT_TYPE_TYPEDBYREF: Result := rs_dnt_typed_by_ref;
    ELEMENT_TYPE_I: Result := rs_dnt_signed;
    ELEMENT_TYPE_U: Result := rs_dnt_unsigned;
    ELEMENT_TYPE_FNPTR: Result := rs_dnt_function_pointer;
    ELEMENT_TYPE_OBJECT: Result := rs_dnt_object;
    ELEMENT_TYPE_SZARRAY: Result := rs_dntsz_array;
    ELEMENT_TYPE_MVAR: Result := rs_dntm_var;
    ELEMENT_TYPE_CMOD_REQD: Result := rs_dntcmod_reqd;
    ELEMENT_TYPE_CMOD_OPT: Result := rs_dntcmod_opt;
    ELEMENT_TYPE_INTERNAL: Result := rs_dnt_internal;
    ELEMENT_TYPE_MAX: Result := rs_dntmax;
    ELEMENT_TYPE_MODIFIER: Result := rs_dnt_modifier;
    ELEMENT_TYPE_SENTINEL: Result := rs_dnt_sentinel;
    ELEMENT_TYPE_PINNED: Result := rs_dnt_pinned;

  end;
end;

end.
