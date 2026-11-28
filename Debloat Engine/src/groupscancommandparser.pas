unit groupscancommandparser;

{$mode delphi}

interface

{$ifdef jni}
uses Classes, SysUtils, strutils, CustomTypeHandler, commonTypeDefs;
{$else}

uses Classes, SysUtils, cefuncproc, CustomTypeHandler, strutils, commonTypeDefs;
{$endif}

resourcestring
  rs_gscp_custom_type_not_recognized = 'Custom type not recognized: ';
  rs_gscp_invalid_groupscan_command = 'Invalid groupscan command';
  rs_gscp_wildcards_empty_are_not_allowed_for_out_of_order_scans =
    'Wildcards/Empty are not allowed for Out of Order scans';
  rs_a_range_type_needs_a_range_for_value = 'A range type needs a range for value';
  rs_a_range_cant_be_a_wildcard = 'A range can''t be a wildcard';

type
  t_groupscan_command_parser = class
  private
    calculated_blocksize: integer;
    function parseFloat(const s: string): double;
    function split_range(const s: string): TStringArray;
    procedure parseToken(s: string);
  public
    float_settings: TFormatSettings;

    elements: array of record
      wildcard: boolean;
      offset: integer;
      vartype: t_variable_type;
      uservalue, uservalue2: string;
      valueint, valueint2: qword;
      valuefloat, valuefloat2: double;
      customtype: t_custom_type;
      bytesize: integer;
      command: string;
      picked: boolean;
      range: boolean;
      signed: boolean;
      pointertypes: t_pointer_types;
      end;

    blocksize: integer;
    blockalignment: integer;
    out_of_order: boolean;
    type_aligned: boolean;

    procedure parse(command: string);
    constructor Create(command: string = '');
  end;

implementation

uses Parsers, ProcessHandlerUnit;

function t_groupscan_command_parser.parseFloat(const s: string): double;
begin
  try
    Result := StrToFloat(s, float_settings);
  except
    if float_settings.DecimalSeparator = '.' then
      float_settings.DecimalSeparator := ','
    else
      float_settings.DecimalSeparator := '.';

    Result := StrToFloat(s, float_settings);
  end;
end;

function t_groupscan_command_parser.split_range(const s: string): TStringArray;
var
  i: integer;
  sa: TStringArray;
  temps: string;
begin
  sa := s.Split('-');
  temps := '';
  Result := [];
  for i := 0 to length(sa) - 1 do
  begin
    sa[i] := trim(sa[i]);
    if sa[i] = '' then
      temps := temps + '-'
    else
    begin
      temps := temps + sa[i];
      setlength(Result, length(Result) + 1);
      Result[length(Result) - 1] := temps;
      temps := '';
    end;
  end;
end;

procedure t_groupscan_command_parser.parseToken(s: string);
var
  i, j, k: integer;
  command, Value: string;
  values: array of string;
  ctn: string;
  bracketcount: integer;
  nextchar: integer;
  tempq: dword;
  tempd: double;
begin

  bracketcount := 0;
  j := 0;
  for i := 1 to length(s) do
  begin
    case s[i] of
      ':': if bracketcount = 0 then
        begin
          j := i;
          break;
        end;
      '(': Inc(bracketcount);
      ')': Dec(bracketcount);
    end;
  end;

  if j = 0 then exit;

  command := uppercase(copy(s, 1, j - 1));
  Value := copy(s, j + 1, length(s));

  if command = 'BA' then
    blockalignment := StrToInt(Value)
  else
  if command = 'BS' then
    blocksize := StrToInt(Value)
  else
  if command = 'OOO' then
  begin
    out_of_order := True;
    type_aligned := Value = 'A';
  end;

  if (length(command) >= 1) and (command[1] in ['1', '2', '4', '8', 'F', 'D', 'C', 'S', 'W', 'P']) then
  begin
    j := length(elements);
    setlength(elements, j + 1);

    elements[j].wildcard := False;
    elements[j].vartype := vt_byte;
    elements[j].uservalue := '';
    elements[j].uservalue2 := '';
    elements[j].valueint := 0;
    elements[j].valueint2 := 0;
    elements[j].valuefloat := 0;
    elements[j].valuefloat2 := 0;
    elements[j].customtype := nil;
    elements[j].bytesize := 1;
    elements[j].pointertypes := [ptStatic, ptDynamic];
    elements[j].offset := calculated_blocksize;
    elements[j].command := command;

    elements[j].picked := False;
    elements[j].range := False;
    elements[j].signed := False;

    nextchar := 2;

    case command[1] of
      '1':
      begin
        elements[j].vartype := vt_byte;
        elements[j].bytesize := 1;
      end;

      '2':
      begin
        elements[j].vartype := vt_word;
        elements[j].bytesize := 2;
      end;

      '4':
      begin
        elements[j].vartype := vt_dword;
        elements[j].bytesize := 4;
      end;

      '8':
      begin
        elements[j].vartype := vtQword;
        elements[j].bytesize := 8;
      end;

      'P':
      begin
        elements[j].vartype := vtPointer;
        elements[j].bytesize := processhandler.pointersize;
      end;

      'F':
      begin
        elements[j].vartype := vt_single;
        elements[j].bytesize := 4;
      end;

      'D':
      begin
        elements[j].vartype := vt_double;
        elements[j].bytesize := 8;
      end;

      'C':
      begin

        elements[j].vartype := vt_custom;
        i := pos('(', command);

        for k := length(command) downto i do
        begin
          if command[k] = ')' then break;
        end;

        ctn := copy(command, i + 1, k - i - 1);
        elements[j].customtype := get_custom_type_from_name(ctn);
        if elements[j].customtype <> nil then
          elements[j].bytesize := elements[j].customtype.bytesize
        else
          raise Exception.Create(rs_gscp_custom_type_not_recognized + ctn);

        nextchar := k + 1;
      end;

      'S':
      begin

        if (Value <> '') and (Value[1] = '''') and (Value[length(Value)] = '''') then
          Value := copy(Value, 2, length(Value) - 2);

        if (length(command) >= 2) and (command[2] = 'U') then
        begin
          elements[j].vartype := vtUnicodeString;
          elements[j].bytesize := length(Value) * 2;
          nextchar := 3;
        end
        else
        begin
          elements[j].vartype := vtString;
          elements[j].bytesize := length(Value);
        end;

      end;

      'W':
      begin
        elements[j].vartype := vtString;
        elements[j].bytesize := StrToInt(Value);
        Value := '';
      end;

      else
        raise Exception.Create(rs_gscp_invalid_groupscan_command);
    end;

    elements[j].uservalue := Value;

    while length(command) >= nextchar do
    begin
      case command[nextchar] of
        'P': elements[j].picked := True;
        'R':
        begin
          if elements[j].wildcard then raise Exception.Create(rs_a_range_cant_be_a_wildcard + '');
          elements[j].range := True;
          values := split_range(Value);
          if length(values) <> 2 then
            raise Exception.Create(rs_a_range_type_needs_a_range_for_value);

          if (values[0][1] = '-') or (values[1][1] = '-') then elements[j].signed := True;

          elements[j].uservalue := values[0];
          elements[j].uservalue2 := values[1];
        end
        else
          raise Exception.Create(rs_gscp_invalid_groupscan_command);
      end;

      Inc(nextchar);
    end;

    Inc(calculated_blocksize, elements[j].bytesize);

    elements[j].wildcard := (Value = '') or
      ((not (elements[j].vartype in [vtString, vtUnicodeString])) and (Value = '*'));

    if not elements[j].wildcard then
    begin
      case elements[j].vartype of
        vt_byte..vtQword, vt_custom:
        begin
          if elements[j].range then
          begin
            elements[j].valueint := str_to_q_word_ex(values[0]);
            elements[j].valueint2 := str_to_q_word_ex(values[1]);

            if (elements[j].signed and (int64(elements[j].valueint2) < int64(
              elements[j].valueint))) or (not elements[j].signed and
              (elements[j].valueint2 < elements[j].valueint)) then
            begin
              tempq := elements[j].valueint;
              elements[j].valueint := elements[j].valueint2;
              elements[j].valueint2 := tempq;
            end;
          end
          else
            elements[j].valueint := str_to_q_word_ex(Value);
        end;

        vtPointer:
        begin
          if Value = 'S' then
          begin
            elements[j].pointertypes := [ptStatic];
            elements[j].wildcard := True;
          end
          else if Value = 'D' then
          begin
            elements[j].pointertypes := [ptDynamic];
            elements[j].wildcard := True;
          end
          else if Value = 'E' then
          begin
            elements[j].pointertypes := [pt_executable];
            elements[j].wildcard := True;
          end
          else
          begin

            if processhandler.is64Bit then
              elements[j].vartype := vtQword
            else
              elements[j].vartype := vt_dword;

            elements[j].valueint := str_to_q_word_ex(Value);
          end;
        end;

        vt_single, vt_double:
        begin
          if elements[j].range then
          begin
            elements[j].valuefloat := parsefloat(values[0]);
            elements[j].valuefloat2 := parsefloat(values[1]);

            if (elements[j].valuefloat2 < elements[j].valuefloat) then
            begin
              tempd := elements[j].valuefloat;
              elements[j].valuefloat := elements[j].valuefloat2;
              elements[j].valuefloat2 := tempd;
            end;

          end
          else
            elements[j].valuefloat := parseFloat(Value);
        end;
      end;
    end;

  end;
end;

procedure t_groupscan_command_parser.parse(command: string);
var
  start, i: integer;
  s: string;
  inquote: boolean;
  inbraces: boolean;
  haspick: boolean;
begin

  blockalignment := 4;
  blocksize := -1;

  calculated_blocksize := 0;
  setlength(elements, 0);

  float_settings := DefaultFormatSettings;

  start := 1;
  inquote := False;
  inbraces := False;

  for i := 1 to length(command) do
    if (command[i] in [' ', '''', '(', ')']) or (i = length(command)) then
    begin
      if command[i] = '''' then
      begin
        inquote := not inquote;

        if i < length(command) then
          continue;
      end;

      if inquote then continue;

      if command[i] = '(' then
      begin
        inbraces := True;
        continue;
      end
      else
      if command[i] = ')' then
      begin
        inbraces := False;
        continue;
      end;

      if inbraces then continue;

      s := trim(copy(command, start, i + 1 - start));

      start := i;

      parseToken(s);
    end;

  if blocksize = -1 then
    blocksize := calculated_blocksize;

  if out_of_order then
    for i := 0 to length(elements) - 1 do
      if elements[i].wildcard then
        raise Exception.Create(rs_gscp_wildcards_empty_are_not_allowed_for_out_of_order_scans);

  haspick := False;
  for i := 0 to length(elements) - 1 do
    if elements[i].picked then
    begin
      haspick := True;
      break;
    end;

  if not haspick then
  begin

    for i := 0 to length(elements) - 1 do
      elements[i].picked := True;
  end;
end;

constructor t_groupscan_command_parser.Create(command: string = '');
begin
  parse(command);
end;

end.
