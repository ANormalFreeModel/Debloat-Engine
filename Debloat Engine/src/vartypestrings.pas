unit vartypestrings;

{$mode delphi}

interface

uses
  Classes, SysUtils;

resourcestring
  rs_vt_all = 'All';
  rs_vt_binary = 'Binary';
  rs_vt_byte_array = 'Array of byte';
  rs_vt_byte = 'Byte';
  rs_vt_word = '2 Bytes';
  rs_vt_dword = '4 Bytes';
  rs_vt_qword = '8 Bytes';
  rs_vt_single = 'Float';
  rs_vt_double = 'Double';
  rs_vt_string = 'String';
  rs_vt_widestring = 'Widestring';
  rs_vt_unicode_string = 'Unicode String';
  rs_vt_code_page_string = 'CodePage String';
  rs_vt_pointer = 'Pointer';
  {$ifdef NESTEDSTRUCTURES}
  rs_vt_pointer_or_nested='Pointer or Nested Structure';
  {$endif}
  rs_vt_auto_assembler = 'Auto Assembler Script';
  rs_vt_custom = 'Custom';
  rs_vt_grouped = 'Grouped';

const
  eng_vt_all = 'All';
  eng_vt_binary = 'Binary';
  eng_vt_byte_array = 'Array of byte';
  eng_vt_byte = 'Byte';
  eng_vt_word = '2 Bytes';
  eng_vt_dword = '4 Bytes';
  eng_vt_qword = '8 Bytes';
  eng_vt_single = 'Float';
  eng_vt_double = 'Double';
  eng_vt_string = 'String';
  eng_vt_unicode_string = 'Unicode String';
  eng_vt_code_page_string = 'CodePage String';
  eng_vt_pointer = 'Pointer';
  {$ifdef NESTEDSTRUCTURES}
  end_vt_pointer_or_nested='Pointer or Nested Structure';
  {$endif}
  eng_vt_auto_assembler = 'Auto Assembler Script';
  eng_vt_custom = 'Custom';
  eng_vt_grouped = 'Grouped';

function convert_translated_vartype_to_english(t: string): string;

implementation

function convert_translated_vartype_to_english(t: string): string;
begin

  Result := t;

  t := lowercase(trim(t));
  if t = lowercase(rs_vt_all) then
    Result := eng_vt_all
  else
  if t = lowercase(rs_vt_binary) then
    Result := eng_vt_binary
  else
  if t = lowercase(rs_vt_byte_array) then
    Result := eng_vt_byte_array
  else
  if t = lowercase(rs_vt_byte) then
    Result := eng_vt_byte
  else
  if t = lowercase(rs_vt_word) then
    Result := eng_vt_word
  else
  if t = lowercase(rs_vt_dword) then
    Result := eng_vt_dword
  else
  if t = lowercase(rs_vt_qword) then
    Result := eng_vt_qword
  else
  if t = lowercase(rs_vt_single) then
    Result := eng_vt_single
  else
  if t = lowercase(rs_vt_double) then
    Result := eng_vt_double
  else
  if t = lowercase(rs_vt_string) then
    Result := eng_vt_string
  else
  if t = lowercase(rs_vt_unicode_string) then
    Result := eng_vt_unicode_string
  else
  if t = lowercase(rs_vt_code_page_string) then
    Result := eng_vt_code_page_string
  else
  if t = lowercase(rs_vt_pointer) then
    Result := eng_vt_pointer
  else
  if t = lowercase(rs_vt_auto_assembler) then
    Result := eng_vt_auto_assembler
  else
  if t = lowercase(rs_vt_custom) then
    Result := eng_vt_custom;

end;

end.
