unit CustomBase85;

{$mode delphi}

interface

uses
  Classes;

procedure bin_to_base85(BinValue, output_string_base85: pchar; BinBufSize: integer);

function base85_to_bin(input_string_base85, BinValue: pchar): integer;

implementation

const
  customBase85 = '0123456789' + 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' +
    'abcdefghijklmnopqrstuvwxyz' + '!#$%()*+,-./:;=?@[]^_{}';

procedure bin_to_base85(BinValue, output_string_base85: pchar; BinBufSize: integer);
var
  i: integer;
  a: dword;
begin

  i := 0;
  while i < binbufsize do
  begin

    a := pbyte(BinValue + i)^ shl 24;
    Inc(i);

    if i < binbufsize then
    begin

      a := a or pbyte(BinValue + i)^ shl 16;
      Inc(i);
    end;

    if i < binbufsize then
    begin

      a := a or pbyte(BinValue + i)^ shl 8;
      Inc(i);
    end;

    if i < binbufsize then
    begin

      a := a or pbyte(BinValue + i)^;
      Inc(i);
    end;

    output_string_base85[4] := customBase85[a mod 85 + 1];
    a := a div 85;
    output_string_base85[3] := customBase85[a mod 85 + 1];
    a := a div 85;
    output_string_base85[2] := customBase85[a mod 85 + 1];
    a := a div 85;
    output_string_base85[1] := customBase85[a mod 85 + 1];
    a := a div 85;
    output_string_base85[0] := customBase85[a mod 85 + 1];
    Inc(output_string_base85, 5);

  end;

  a := (4 - (BinBufSize mod 4)) mod 4;
  Dec(output_string_base85, a);
  output_string_base85[0] := #0;
end;

function base85_to_bin(input_string_base85, BinValue: pchar): integer;
var
  i, j: integer;
  size: integer;
  a: dword;
begin

  size := length(input_string_base85);

  i := 0;
  j := 0;
  while i < size do
  begin
    a := (pos((input_string_base85 + i)^, customBase85) - 1) * 85 * 85 * 85 * 85;
    Inc(i);

    if i < size then
    begin
      a := a + (pos((input_string_base85 + i)^, customBase85) - 1) * 85 * 85 * 85;
      Inc(i);
    end;

    if i < size then
    begin
      a := a + (pos((input_string_base85 + i)^, customBase85) - 1) * 85 * 85;
      Inc(i);
    end;

    if i < size then
    begin
      a := a + (pos((input_string_base85 + i)^, customBase85) - 1) * 85;
      Inc(i);
    end;

    if i < size then
    begin
      a := a + (pos((input_string_base85 + i)^, customBase85) - 1);
      Inc(i);

      binvalue[j + 0] := char((a shr 24) and $ff);
      binvalue[j + 1] := char((a shr 16) and $ff);
      binvalue[j + 2] := char((a shr 8) and $ff);
      binvalue[j + 3] := char(a and $ff);
      Inc(j, 4);
    end;
  end;

  case (size mod 5) of
    2: begin
      a := a + 84 * 85 * 85 + 84 * 85 + 84;
      binvalue[j + 0] := char((a shr 24) and $ff);
      Inc(j);
    end;

    3: begin
      a := a + 84 * 85 + 84;
      binvalue[j + 0] := char((a shr 24) and $ff);
      binvalue[j + 1] := char((a shr 16) and $ff);
      Inc(j, 2);
    end;

    4: begin
      a := a + 84;
      binvalue[j + 0] := char((a shr 24) and $ff);
      binvalue[j + 1] := char((a shr 16) and $ff);
      binvalue[j + 2] := char((a shr 8) and $ff);
      Inc(j, 3);
    end;
  end;

  Result := j;

end;

end.
