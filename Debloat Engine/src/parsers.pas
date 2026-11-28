
unit Parsers;

{$mode delphi}

interface

uses
  Classes, SysUtils, strutils, commonTypeDefs, Math;

procedure convert_string_to_bytes(scanvalue: string; hex: boolean;
  var bytes: TBytes; can_handle_nibble_wildcards: boolean = False);
function bin_to_int(s: string): int64;
function IntToBin(i: qword): string;
function str_to_float_ex(s: string): double;
function str_to_q_word_ex(s: string): qword;
function getbit(bitnr: integer; bt: qword): integer; inline;
procedure setbit(bitnr: integer; var bt: byte; state: integer); overload;
procedure setbit(bitnr: integer; var bt: dword; state: integer); overload;
procedure setbit(bitnr: integer; var bt: qword; state: integer); overload;

function get_bit_count(Value: qword): integer;

function convert_hex_str_to_real_str(const s: string): string;
function hex_str_to_int(const S: string): integer;
function hex_str_to_int64(const S: string): int64;

function int_to_hex_signed(v: int64; digits: integer): string;
function int_to_hex_signed_with_plus(v: int64; digits: integer): string;

procedure get_register_list_from_params(params: string; register_list: TStrings);

implementation

uses
  {$ifdef darwin}
  macport,
{$endif}
  {$ifdef windows}
  windows,
{$endif}
  symbolhandler, assemblerunit;

resourcestring
  rs_invalid_integer = 'Invalid integer';

procedure get_register_list_from_params(params: string; register_list: TStrings);
var
  tokens: TTokens;
  i: integer;
  isrnumber: boolean;
  seplist: TSysCharSet;
begin
  params := uppercase(params);

  seplist := [' ', ',', '[', ']', '+', '-'];
  setlength(tokens, WordCount(params, seplist));
  for i := 0 to length(tokens) - 1 do
    tokens[i] := ExtractWord(i + 1, params, seplist);

  begin
    for i := 0 to length(tokens) - 1 do
    begin
      if length(tokens[i]) >= 2 then
        case tokens[i][1] of
          'E', 'R':
          begin
            if length(tokens[i]) >= 3 then
            begin
              isrnumber := True;
              case tokens[i][2] of
                '1':
                  case tokens[i][3] of
                    '0': register_list.add('R10');
                    '1': register_list.add('R11');
                    '2': register_list.add('R12');
                    '3': register_list.add('R13');
                    '4': register_list.add('R14');
                    '5': register_list.add('R15');
                    else
                      isrnumber := False;
                  end;
                else
                  isrnumber := False;
              end;

              if isrnumber then continue;
            end;

            case length(tokens[i]) of
              2:
              begin
                case tokens[i][2] of
                  '8': register_list.add('R8');
                  '9': register_list.add('R9');
                end;
              end;
              3:
              begin
                case tokens[i][3] of
                  'X':
                    case tokens[i][2] of
                      'A': register_list.add('RAX');
                      'B': register_list.add('RBX');
                      'C': register_list.add('RCX');
                      'D': register_list.add('RDX');
                    end;

                  'I':
                    case tokens[i][2] of
                      'D': register_list.add('RDI');
                      'S': register_list.add('RSI');
                    end;

                  'P':
                    case tokens[i][2] of
                      'B': register_list.add('RBP');
                      'S': register_list.add('RSP');
                      'I': register_list.add('RIP');
                    end;
                end;
              end;
            end;
          end;

          'A':
          begin
            case tokens[i][2] of
              'X', 'H', 'L': register_list.add('RAX');
            end;
          end;

          'B':
          begin
            case tokens[i][2] of
              'X', 'H', 'L': register_list.add('RBX');
              'P': register_list.add('RBP');
            end;
          end;

          'C':
          begin
            case tokens[i][2] of
              'X', 'H', 'L': register_list.add('RCX');
            end;
          end;

          'D':
          begin
            case tokens[i][2] of
              'X', 'H', 'L': register_list.add('RDX');
              'I': register_list.add('RDI');
            end;
          end;

          'S':
          begin
            case tokens[i][2] of
              'I': register_list.add('RSI');
              'P': register_list.add('RSP');
            end;
          end;

        end;

    end;
  end;
end;

function get_bit_count(Value: qword): integer;
begin
  Result := 0;
  while Value > 0 do
  begin
    if (Value mod 2) = 1 then Inc(Result);
    Value := Value shr 1;
  end;
end;

function getbit(bitnr: integer; bt: qword): integer; inline;
begin
  Result := (bt shr bitnr) and 1;
end;

procedure setbit(bitnr: integer; var bt: qword; state: integer); overload;
begin
  bt := bt and (not (1 shl bitnr));
  bt := bt or (state shl bitnr);
end;

procedure setbit(bitnr: integer; var bt: dword; state: integer); overload;
begin
  bt := bt and (not (1 shl bitnr));
  bt := bt or (state shl bitnr);
end;

procedure setbit(bitnr: integer; var bt: byte; state: integer); overload;
var
  d: dword;
begin
  d := bt;
  setbit(bitnr, d, state);
  bt := d;
end;

function str_to_float_ex(s: string): double;
var
  fs: TFormatSettings;
begin
  try
    fs := DefaultFormatSettings;
    Result := StrToFloat(s, fs);
  except
    if fs.DecimalSeparator = '.' then
      fs.DecimalSeparator := ','
    else
      fs.DecimalSeparator := '.';

    Result := StrToFloat(s, fs);
  end;
end;

function str_to_q_word_ex(s: string): qword;
begin
  s := trim(s);
  if length(s) = 0 then
    raise EParserError.Create(rs_invalid_integer)
  else
  begin
    try
      if s[1] = '-' then
        Result := StrToInt64(s)
      else
        Result := StrToQWord(s);
    except
      Result := trunc(str_to_float_ex(s));
    end;
  end;
end;

function bin_to_int(s: string): int64;
var
  i: integer;
begin
  Result := 0;
  for i := length(s) downto 1 do
    if s[i] = '1' then Result := Result + trunc(power(2, length(s) - i));
end;

function IntToBin(i: qword): string;
var
  temp, temp2: string;
  j: integer;
begin
  temp := '';
  while i > 0 do
  begin
    if (i mod 2) > 0 then temp := temp + '1'
    else
      temp := temp + '0';
    i := i div 2;
  end;

  temp2 := '';
  for j := length(temp) downto 1 do
    temp2 := temp2 + temp[j];
  Result := temp2;
end;

procedure convert_string_to_bytes(scanvalue: string; hex: boolean;
  var bytes: TBytes; can_handle_nibble_wildcards: boolean = False);
var
  i, j, k: integer;
  helpstr, helpstr2: string;
  delims: TSysCharSet;
begin
  setlength(bytes, 0);
  if length(scanvalue) = 0 then exit;

  delims := [' ', ',', '-'];

  scanvalue := trim(scanvalue);

  for i := 1 to WordCount(scanvalue, delims) do
  begin
    helpstr := ExtractWord(i, scanvalue, delims);

    if helpstr <> '' then
    begin
      if not hex then
      begin
        setlength(bytes, length(bytes) + 1);
        try
          bytes[length(bytes) - 1] := StrToInt(helpstr);
        except
          bytes[length(bytes) - 1] := -1;
        end;
      end
      else
      begin
        j := 1;
        while j <= length(helpstr) do
        begin
          helpstr2 := copy(helpstr, j, 2);
          setlength(bytes, length(bytes) + 1);
          try
            bytes[length(bytes) - 1] := StrToInt('$' + helpstr2);
          except
            bytes[length(bytes) - 1] := -1;

            if can_handle_nibble_wildcards and (length(helpstr2) = 2) then
            begin

              try
                k := StrToInt('$' + helpstr2[1]);
                bytes[length(bytes) - 1] := dword($80000000) or ($0000f000) or (k shl 4);
              except
                try
                  k := StrToInt('$' + helpstr2[2]);
                  bytes[length(bytes) - 1] := dword($80000000) or ($00000f00) or k;
                except
                end;
              end;

            end;

          end;

          Inc(j, 2);
        end;
      end;

    end;
  end;
end;

function convert_hex_str_to_real_str(const s: string): string;
var
  ishex: string;
  start: integer;
  i, j, k: integer;

  bytes: string;
  t: string;
  q: qword;
  f: single;
  d: double;
  err: boolean;

  su: string;
begin
  if s = '' then exit('');

  start := 1;

  ishex := '$';
  for i := start to length(s) do
    case s[i] of

      '''', '"':
      begin
        if (i + 2) <= length(s) then
        begin
          bytes := '';
          for j := i + 2 to length(s) do
            if s[j] in ['''', '"'] then
            begin
              bytes := copy(s, i + 1, j - (i + 1));

              err := False;
              Result := '$' + inttohex(symhandler.get_address_from_pointer(bytes, err), 8);
              if err then
              begin
                Result := '$';
                for k := length(bytes) downto 1 do
                  Result := Result + inttohex(byte(bytes[k]), 2);
              end;

              exit;

            end;

        end;
      end;

      '#':
      begin
        ishex := '';
        start := 2;
        break;
      end;

      '(':
      begin
        su := uppercase(s);
        if copy(su, 1, 5) = '(INT)' then
        begin
          t := copy(su, 6);
          try
            q := str_to_q_word_ex(t);
            Result := '$' + inttohex(q, 8);
            exit;
          except
          end;
        end;

        if copy(su, 1, 8) = '(DOUBLE)' then
        begin
          t := copy(su, 9);
          val(t, d, j);
          if j = 0 then
          begin
            Result := '$' + inttohex(PINT64(@d)^, 8);

            if su[1] = '-' then
              Result := '-' + Result;

            if su[1] = '+' then
              Result := '+' + Result;

            exit;
          end;
        end;

        if copy(su, 1, 11) = '(DOUBLE32L)' then
        begin
          t := copy(su, 12);
          val(t, d, j);
          if j = 0 then
          begin
            q := PINT64(@d)^ and $ffffffff;
            Result := '$' + inttohex(q, 8);
            exit;
          end;
        end;

        if copy(su, 1, 11) = '(DOUBLE32H)' then
        begin
          t := copy(su, 12);
          val(t, d, j);
          if j = 0 then
          begin
            q := PINT64(@d)^ shr 32;
            Result := '$' + inttohex(q, 8);
            exit;
          end;
        end;

        if copy(su, 1, 7) = '(FLOAT)' then
        begin
          t := copy(su, 8);
          val(t, f, j);
          if j = 0 then
          begin
            Result := '$' + inttohex(pdword(@f)^, 8);

            if su[1] = '-' then
              Result := '-' + Result;

            if su[1] = '+' then
              Result := '+' + Result;

            exit;
          end;
        end;
      end;

      '0'..'9', 'a'..'f', 'A'..'F', '-', '+':
      begin
      end
      else
        exit('');
    end;

  if s[1] = '-' then
  begin
    Result := '-' + ishex + copy(s, start + 1);
  end
  else
  if s[1] = '+' then
  begin
    Result := '+' + ishex + copy(s, start + 1);
  end
  else
  begin
    Result := ishex + copy(s, start);
  end;
end;

function int_to_hex_signed(v: int64; digits: integer): string;
begin
  if v >= 0 then
    Result := inttohex(v, digits)
  else
    Result := '-' + inttohex(-v, digits);
end;

function int_to_hex_signed_with_plus(v: int64; digits: integer): string;
begin
  if v >= 0 then
    Result := '+' + inttohex(v, digits)
  else
    Result := '-' + inttohex(-v, digits);
end;

function hex_str_to_int(const S: string): integer;
begin
  Result := StrToInt(convert_hex_str_to_real_str(s));
end;

function hex_str_to_int64(const S: string): int64;
begin
  Result := str_to_q_word_ex(convert_hex_str_to_real_str(s));
end;

end.
