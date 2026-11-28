unit assemblerArm;

{$mode objfpc}{$H+}
{$warn 2005 off}

interface

{$ifdef jni}
uses classes, SysUtils, StrUtils, assemblerunit, symbolhandler;
{$else}

uses
  Classes, SysUtils, strutils{$ifndef ARMDEV}, assemblerunit{$endif}, Dialogs,
  symbolhandler;
  {$endif}

  {$ifdef ARMDEV}
type t_assembler_bytes=array of byte;
{$endif}

type
  e_need_rewrite = class(Exception)
  public
    useinstead: TStringList;
    constructor Create(const msg: string);
    destructor Destroy; override;
  end;

function branch_parser(address: int32; instruction: string): int32;
function branch_exchange_parser(address: int32; instruction: string): int32;
function cmp_parser(address: int32; instruction: string): int32;
function cdpp_arser(address: int32; instruction: string): int32;
function single_data_parser(address: int32; instruction: string): int32;
function data_processing_parser(address: int32; instruction: string): int32;
function multi_data_parser(address: int32; instruction: string): int32;
function mrs_parser(address: int32; instruction: string): int32;
function msr_parser(address: int32; instruction: string): int32;
function mul_parser(address: int32; instruction: string): int32;
function swp_parser(address: int32; instruction: string): int32;
function swi_parser(address: int32; instruction: string): int32;

function define_dword_parser(address: int32; instruction: string): int32;

function getParam(instruction: string; var parserpos: integer): string;
function get_reg_number(regstring: string): integer;

function arm_assemble(address: ptruint; instruction: string;
  var bytes: t_assembler_bytes): boolean;

implementation

uses DisassemblerArm, ProcessHandlerUnit, DisassemblerARM32, DisAssemblerARM64,
  disassemblerArm32Thumb;

resourcestring
  rs_the_value = 'The value ';
  rs_can_not_be_encoded = ' can not be encoded using 8 bits and double rotate';
  rs_invalid_shift_parameters = 'invalid shift parameters';
  rs_this_instruction_class_does_not_allow =
    'This instruction class does not allow a register based shift';
  rs_invalid_shift_register = 'Invalid shift register';
  rs_the_destination_address_must_be_dividable_by4 =
    'The destination address must be dividable by 4';
  rs_distance_is_too_big = 'Distance is too big';
  rs_todo_change_this_to_a12_byte_instruction =
    'Todo: Change this to a 12 byte instruction: LDR/STR [PC,#16] - B PC - DD offset';
  rs_invalid_register = 'Invalid register';
  rs_invalid_shift = 'Invalid shift';
  rs_the_distance_is_too_big = 'The distance is too big';
  rs_invalid_parameter1 = 'Invalid parameter 1';
  rs_invalid_parameters = 'invalid parameters';
  rs_invalid_opcode = 'Invalid opcode';
  rs_invalid_destination_register = 'Invalid destination register';
  rs_invalid_first_operand_register = 'Invalid first operand register';
  rs_invalid_register_list = 'Invalid register list';
  rs_invalid_register_in_register_list = 'Invalid register in register list:';
  rs_invalid_parameter2 = 'Invalid parameter 2';
  rs_invalid_parameter3 = 'Invalid parameter 3';
  rs_invalid_parameter4 = 'Invalid parameter 4';

type
  Tparser = function(address: int32; instruction: string): int32;

type
  t_opcode_data = record
    opcode: string;
    parser: TParser;
  end;

const
  opcode_count = 30;

const
  opcode_list: array [0..opcode_count - 1] of t_opcode_data = (
    (opcode: 'ADC'; parser: @data_processing_parser),
    (opcode: 'ADD'; parser: @data_processing_parser),
    (opcode: 'AND'; parser: @data_processing_parser),
    (opcode: 'B'; parser: @branch_parser),
    (opcode: 'BIC'; parser: @data_processing_parser),
    (opcode: 'BL'; parser: @branch_parser),
    (opcode: 'BX'; parser: @branch_exchange_parser),

    (opcode: 'CDP'; parser: @cdpp_arser),
    (opcode: 'CMP'; parser: @data_processing_parser),
    (opcode: 'CMN'; parser: @data_processing_parser),
    (opcode: 'DD'; parser: @define_dword_parser),

    (opcode: 'EOR'; parser: @data_processing_parser),
    (opcode: 'LDR'; parser: @single_data_parser),
    (opcode: 'LDM'; parser: @multi_data_parser),
    (opcode: 'MOV'; parser: @data_processing_parser),
    (opcode: 'MVN'; parser: @data_processing_parser),
    (opcode: 'MRS'; parser: @mrs_parser),
    (opcode: 'MSR'; parser: @msr_parser),
    (opcode: 'MLA'; parser: @mul_parser),
    (opcode: 'MUL'; parser: @mul_parser),
    (opcode: 'ORR'; parser: @data_processing_parser),

    (opcode: 'RSB'; parser: @data_processing_parser),
    (opcode: 'RSC'; parser: @data_processing_parser),
    (opcode: 'SUB'; parser: @data_processing_parser),
    (opcode: 'SBC'; parser: @data_processing_parser),
    (opcode: 'STR'; parser: @single_data_parser),
    (opcode: 'STM'; parser: @multi_data_parser),
    (opcode: 'SWP'; parser: @swp_parser),
    (opcode: 'SWI'; parser: @swi_parser),

    (opcode: 'TST'; parser: @data_processing_parser));

var
  lookupindex: array ['A'..'Z'] of integer;

constructor e_need_rewrite.Create(const msg: string);
begin
  useinstead := TStringList.Create;

  inherited Create(msg);
end;

destructor e_need_rewrite.Destroy;
begin
  useinstead.Free;
  inherited Destroy;
end;

procedure generate_rotate_and_imm(Value: integer; var rotate: integer; var imm: integer);
var
  tempv: uint32;
  smallest: record
    rolcount: integer;
    Value: uint32;
    end;
  i: integer;
begin
  if Value <= 255 then
  begin
    imm := Value;
    rotate := 0;
  end
  else
  begin
    smallest.rolcount := 0;
    smallest.Value := Value;

    for i := 0 to 15 do
    begin
      tempv := RolDWord(Value, i * 2);
      if tempv < smallest.Value then
      begin
        smallest.Value := tempv;
        smallest.rolcount := i;
      end;
    end;

    if smallest.Value > 255 then raise e_need_rewrite.Create(
        rs_the_value + inttohex(Value, 1) + rs_can_not_be_encoded);

    rotate := smallest.rolcount;
    imm := smallest.Value;
  end;
end;

function shift_type_to_number(shift_type: string): integer;
begin
  if shift_type = 'LSL' then
    Result := 0
  else
  if shift_type = 'LSR' then
    Result := 1
  else
  if shift_type = 'ASR' then
    Result := 2
  else
  if shift_type = 'ROR' then
    Result := 3
  else
    Result := -1;
end;

function parse_shift(instruction: string; var parserpos: integer; var _result: int32;
  noregisterbasedshift: boolean = False): boolean;
var
  shiftnumber: integer;
  _param: string;
  _Rs: string;

  rs: integer;
  shiftamount: integer;

  oldparserpos: integer;
begin
  Result := True;
  oldparserpos := parserpos;

  _param := GetParam(instruction, parserpos);
  if _param <> '' then
  begin
    shiftnumber := shift_type_to_number(_param);
    if shiftnumber = -1 then
    begin
      parserpos := oldparserpos;
      Result := False;
      exit;
    end;

    _result := _result or (shiftnumber shl 5);

    _param := GetParam(instruction, parserpos);
    if _param = '' then raise Exception.Create(rs_invalid_shift_parameters);

    if _param[1] = 'R' then
    begin
      if noregisterbasedshift then
        raise Exception.Create(rs_this_instruction_class_does_not_allow);

      _result := _result or (1 shl 4);
      _Rs := _param;
      Rs := get_reg_number(_rs);
      if (rs = -1) then
        raise Exception.Create(rs_invalid_shift_register);

      _result := _result or (rs shl 8);

    end
    else
    begin
      shiftamount := StrToInt('$' + _param) and $ff;
      _result := _result or (shiftamount shl 7);
    end;

  end;

end;

function get_reg_number(regstring: string): integer;
var
  i: integer;
begin
  Result := -1;
  for i := 0 to 15 do
  begin
    if (regstring = arm_registers[i]) or (regstring = arm_registers_no_name[i]) then
    begin
      Result := i;
      break;
    end;
  end;
end;

function getParam(instruction: string; var parserpos: integer): string;
var
  i: integer;
  startpos: integer;

  insideblock: boolean;
begin
  Result := '';
  startpos := 0;
  for i := parserpos to length(instruction) do
  begin
    if not (instruction[i] in [' ', ',', '[', ']', '{', '}', '!', '^']) then
    begin
      startpos := i;
      break;
    end;
  end;

  if startpos <> 0 then
  begin
    insideblock := False;
    for i := startpos to length(instruction) do
    begin
      if not (instruction[i] in [' ', ',', '[', ']', '{', '}', '!', '^']) then
        Result := Result + instruction[i]
      else
      begin
        parserpos := i;
        exit;
      end;

    end;

    parserpos := length(instruction) + 1;
  end;

end;

function getCondition(instruction: string; var parserpos: integer): integer;
var
  i: integer;
  s: string;
begin
  Result := 14;

  s := copy(instruction, parserpos, 2);
  for i := 0 to 15 do
  begin
    if s = arm_conditions[i] then
    begin
      Inc(parserpos, length(s));
      Result := i;
      exit;
    end;
  end;
end;

function define_dword_parser(address: int32; instruction: string): int32;
var
  _param: string;
  parserpos: integer;
begin
  Result := 0;
  parserpos := 3;

  _param := getParam(instruction, parserpos);

  Result := symhandler.get_address_from_name(_param);
end;

function branch_exchange_parser(address: int32; instruction: string): int32;
var
  _param: string;
  rn: integer;
  parserpos: integer;
begin
  Result := $12FFF10;
  if length(instruction) < 3 then exit;

  parserpos := 3;
  Result := Result or (getCondition(instruction, parserpos) shl 28);

  _param := getParam(instruction, parserpos);
  rn := get_reg_number(_param);

  if rn = -1 then
    raise Exception.Create(rs_invalid_register);

  Result := Result or rn;

end;

function branch_parser(address: int32; instruction: string): int32;
var
  _param: string;
  parserpos: integer;
  destinationaddress: uint32;
  offset: int32;

  e: e_need_rewrite;

  islink: boolean;
  condition: integer;

  _cond: string;
begin
  Result := 5 shl 25;
  if length(instruction) < 3 then exit;

  parserpos := 2;
  if instruction[2] = 'L' then
  begin
    islink := True;

    if instruction[3] <> 'T' then
    begin
      parserpos := 3;
      Result := Result or (1 shl 24);
    end;
  end
  else
    islink := False;

  condition := getCondition(instruction, parserpos);
  Result := Result or (condition shl 28);

  _param := getParam(instruction, parserpos);

  destinationaddress := symhandler.get_address_from_name(_param);

  if destinationaddress mod 4 <> 0 then
    raise Exception.Create(rs_the_destination_address_must_be_dividable_by4);

  offset := destinationaddress - (address + 8);
  offset := offset shr 2;

  offset := signextend(offset, 29);

  if abs(offset) > 16777215 then
  begin
    e := e_need_rewrite.Create(rs_distance_is_too_big);

    if condition <> 14 then
    begin

      if islink then
        e.useinstead.add('ADD' + arm_conditions[condition] + ' LR, PC, 8');

      e.useinstead.add('LDR' + arm_conditions[condition] + ' PC, [PC, -4]');
      e.useinstead.add('B ' + inttohex(address + 12, 8));
      e.useinstead.add('DD ' + inttohex(destinationaddress, 8));
    end
    else
    begin
      if islink then
        e.useinstead.add('ADD LR, PC, 4');

      e.useinstead.add('LDR PC, [PC, -4]');
      e.useinstead.add('DD ' + inttohex(destinationaddress, 8));
    end;
    raise e;

  end;

  Result := Result or (offset and $ffffff);

end;

function cmp_parser(address: int32; instruction: string): int32;
begin
  Result := int32($ffffffff);
end;

function cdpp_arser(address: int32; instruction: string): int32;
begin
  Result := 0;
end;

procedure single_data_parser_address_register(address: int32; instruction: string;
  var parserpos: integer; var Result: int32);
var
  _Rn, _Rm: string;

  Rn, Rm: integer;
  _param: string;

  offset_, offset: int32;
  e: e_need_rewrite;

  oldparserpos: integer;
begin
  if instruction[length(instruction)] = '!' then
    Result := Result or (1 shl 21);

  oldparserpos := parserpos;
  Inc(parserpos);

  _Rn := getParam(instruction, parserpos);

  rn := get_reg_number(_rn);
  if rn = -1 then
  begin

    offset_ := symhandler.get_address_from_name(_rn);
    offset := offset_ - (address + 8);

    if abs(offset) > $fff then
    begin
      e := e_need_rewrite.Create(rs_todo_change_this_to_a12_byte_instruction);
      e.useinstead.add(copy(instruction, 1, oldparserpos) + 'PC,4]');

      if instruction[length(instruction)] = '!' then
        e.useinstead.add(copy(instruction, 1, oldparserpos) + 'R' + IntToStr(
          (Result shr 12) and $f) + ',0]!')
      else
        e.useinstead.add(copy(instruction, 1, oldparserpos) + 'R' + IntToStr(
          (Result shr 12) and $f) + ',0]');

      e.useinstead.add('B ' + inttohex(address + 16, 8));
      e.useinstead.add('DD ' + inttohex(offset_, 8));
      raise e;
    end;

    instruction := StringReplace(instruction, '[' + _rn + ']', '[PC,' + inttohex(offset, 1) + ']',
      [rfIgnoreCase]);
    Dec(parserpos, length(_rn));
    Inc(parserpos, 2);

    rn := 15;
  end;

  Result := Result or (rn shl 16);

  if not ((instruction[parserpos] = ']') and (length(instruction) <> parserpos)) then
  begin
    Result := Result or (1 shl 24);
  end;

  _param := getParam(instruction, parserpos);
  if _param <> '' then
  begin
    if (length(_param) >= 2) and ((_param[1] = 'R') or (_param[2] = 'R')) then
    begin
      Result := Result or (1 shl 25);

      if _param[1] <> '-' then
      begin
        Result := Result or (1 shl 23);

        if _param[1] = '+' then
          _param := copy(_param, 2, length(_param) - 1);
      end;

      _rm := _param;
      rm := get_reg_number(_rm);
      if rm = -1 then
        raise Exception.Create(rs_invalid_register);

      if not parse_shift(instruction, parserpos, Result) then
        raise Exception.Create(rs_invalid_shift);

    end
    else
    begin

      if _param = '' then offset := 0
      else
      begin
        if _param[1] = '-' then
          offset := -StrToInt('$' + copy(_param, 2, length(_param) - 1))
        else
          offset := StrToInt('$' + _param);
      end;

      if offset > 0 then
        Result := Result or (1 << 23)
      else
        offset := abs(offset);

      Result := Result or (offset and $fff);
    end;

  end;

end;

procedure single_data_parser_address_expression(address: int32; instruction: string;
  var parserpos: integer; var Result: int32);
var
  _destination: string;
  destination: uint32;
  offset: int32;
begin

  _destination := getParam(instruction, parserpos);
  destination := symhandler.get_address_from_name(_destination);

  offset := destination - (address + 8);

  if abs(offset) > $fff then raise e_need_rewrite.Create(rs_the_distance_is_too_big);

  Result := Result or $fff;
end;

function single_data_parser(address: int32; instruction: string): int32;
var
  parserpos: integer;
  T: boolean;

  rd: integer;
  i: integer;
begin
  Result := 1 shl 26;
  if instruction[1] = 'L' then
    Result := Result or (1 shl 20);

  parserpos := 4;
  Result := Result or (getCondition(instruction, parserpos) shl 28);

  if instruction[parserpos] = 'B' then
  begin
    Result := Result + (1 shl 22);
    Inc(parserpos);
  end;

  if instruction[parserpos] = 'T' then
  begin
    T := True;
    Inc(parserpos);
  end
  else
    T := False;

  rd := get_reg_number(getParam(instruction, parserpos));
  if rd = -1 then
    raise Exception.Create(rs_invalid_parameter1);

  Result := Result or (rd shl 12);

  while parserpos < length(instruction) do
  begin
    if not (instruction[parserpos] in [',', ' ']) then
    begin
      if instruction[parserpos] = '[' then
        single_data_parser_address_register(address, instruction, parserpos, Result)
      else
        single_data_parser_address_expression(address, instruction, parserpos, Result);

      exit;
    end;

    Inc(parserpos);
  end;

end;

procedure data_processing_parser_op2(address: int32; instruction: string;
  var parserpos: integer; var Result: int32);
var
  _param: string;
  _rm: string;
  rm: integer;
  immediate_operand: integer;
  v: integer;

  imm, rotate: integer;
begin
  _param := GetParam(instruction, parserpos);
  if _param = '' then raise Exception.Create(rs_invalid_parameters);

  rm := get_reg_number(_param);
  if rm <> -1 then
  begin
    Result := Result or rm;

    if not parse_shift(instruction, parserpos, Result) then
      raise Exception.Create(rs_invalid_shift);

  end
  else
  begin
    immediate_operand := 1;
    Result := Result or (immediate_operand shl 25);

    v := symhandler.get_address_from_name(_param);
    generate_rotate_and_imm(v, Rotate, Imm);

    Result := Result or (imm and $ff);
    Result := Result or (rotate shl 8);
  end;
end;

function data_processing_parser(address: int32; instruction: string): int32;
var
  _opcode: string;
  opcode: integer;
  condition: integer;
  parserpos: integer;

  S: integer;
  Rd: integer;
  Rs: integer;
  Rm: integer;
  Rn: integer;
  _Rd: string;
  _Rm: string;
  _Rs: string;
  _Rn: string;

  _shift_op: string;

  _param: string;
  i: integer;

  token: integer;
begin
  Result := 0;
  _opcode := copy(instruction, 1, 3);

  opcode := -1;
  for i := 0 to 15 do
    if _opcode = data_processing_opcodes[i] then
    begin
      opcode := i;
      break;
    end;

  if opcode = -1 then raise Exception.Create(rs_invalid_opcode);

  Result := Result or (opcode shl 21);

  parserpos := 4;
  condition := getCondition(instruction, parserpos);
  Result := Result or (condition shl 28);

  S := 0;

  if (_opcode = 'MOV') or (_opcode = 'MVN') then
  begin

    if instruction[parserpos] = 'S' then
    begin
      S := 1;
      Inc(parserpos);
      Result := Result or (s shl 20);
    end;

    _Rd := GetParam(instruction, parserpos);
    rd := get_reg_number(_Rd);
    if rd = -1 then
      raise Exception.Create(rs_invalid_destination_register);

    Result := Result or (rd shl 12);

    data_processing_parser_op2(address, instruction, parserpos, Result);
  end
  else
  if (_opcode = 'CMP') or (_opcode = 'CMN') or (_opcode = 'TEQ') or (_opcode = 'TST') then
  begin
    S := 1;
    Result := Result or (s shl 20);

    _Rn := GetParam(instruction, parserpos);
    rn := get_reg_number(_Rn);
    if rn = -1 then
      raise Exception.Create(rs_invalid_first_operand_register);

    Result := Result or (rn shl 16);
    data_processing_parser_op2(address, instruction, parserpos, Result);

  end
  else
  begin
    if instruction[parserpos] = 'S' then
    begin
      S := 1;
      Inc(parserpos);
      Result := Result or (s shl 20);
    end;
    _Rd := GetParam(instruction, parserpos);
    rd := get_reg_number(_Rd);
    if rd = -1 then
      raise Exception.Create(rs_invalid_destination_register);

    Result := Result or (rd shl 12);

    _Rn := GetParam(instruction, parserpos);
    rn := get_reg_number(_Rn);
    if rn = -1 then
      raise Exception.Create(rs_invalid_first_operand_register);

    Result := Result or (rn shl 16);

    data_processing_parser_op2(address, instruction, parserpos, Result);

  end;
end;

function multi_data_parser(address: int32; instruction: string): int32;
const
  bP = 1 shl 24;
  bU = 1 shl 23;
var
  LDM: boolean;
  _modename: string;
  parserpos: integer;

  rn: integer;
  _param: string;

  reg, reg2: integer;
  i: integer;
begin
  Result := 4 shl 25;

  if instruction[1] = 'L' then
  begin
    ldm := True;
    Result := Result or (1 shl 20);
  end;

  parserpos := 4;

  Result := Result or (getCondition(instruction, parserpos) shl 28);

  _modename := copy(instruction, parserpos, 2);
  Inc(parserpos, 2);

  case _modename[1] of
    'D':
      case _modename[2] of
        'A': ;
        'B': Result := Result or bP;
        else
          raise Exception.Create(rs_invalid_opcode);
      end;

    'E':
      case _modename[2] of
        'A':
        begin
          if instruction[1] = 'S' then
            Result := Result or bU
          else
            Result := Result or bP;
        end;

        'D':
        begin
          if instruction[1] = 'L' then
          begin
            Result := Result or bU;
            Result := Result or bP;
          end;
        end

        else
          raise Exception.Create(rs_invalid_opcode);
      end;

    'F':
      case _modename[2] of
        'A':
        begin
          if instruction[1] = 'S' then
          begin
            Result := Result or bU;
            Result := Result or bP;
          end;
        end;
        'D':
        begin
          if instruction[1] = 'L' then
            Result := Result or bU
          else
            Result := Result or bP;
        end;

        else
          raise Exception.Create(rs_invalid_opcode);
      end;

    'I':
      case _modename[2] of
        'A': Result := Result or bU;
        'B': Result := Result or bU or bP;
        else
          raise Exception.Create(rs_invalid_opcode);
      end;

    else
      raise Exception.Create(rs_invalid_opcode);
  end;

  rn := get_reg_number(getParam(instruction, parserpos));
  if rn = -1 then
    raise Exception.Create(rs_invalid_register);

  Result := Result or (rn shl 16);

  if instruction[parserpos] = '!' then
  begin
    Result := Result or (1 shl 21);
    Inc(parserpos);
  end;

  _param := getParam(instruction, parserpos);
  reg := -1;
  while (_param <> '') do
  begin
    if _param = '^' then
    begin
      Result := Result or (1 shl 22);
    end
    else
    begin
      i := pos('-', _param);

      if i > 0 then
      begin

        reg := get_reg_number(trim(copy(_param, 1, i - 1)));
        reg2 := get_reg_number(trim(copy(_param, i + 1, length(_param))));

        if (reg = -1) or (reg2 = -1) then raise Exception.Create(rs_invalid_register_list);

        for i := reg to reg2 do
          Result := Result or (1 shl i);

        reg := -1;

      end
      else
      begin
        reg := get_reg_number(_param);
        if reg = -1 then
          raise Exception.Create(rs_invalid_register_in_register_list + _param);

        Result := Result or (1 shl reg);
      end;
    end;
    _param := getParam(instruction, parserpos);
  end;

end;

function mrs_parser(address: int32; instruction: string): int32;
var
  parserpos: integer;

  _psr: string;
begin
  Result := ($f shl 16) or (2 shl 23);

  parserpos := 4;
  Result := Result or (getCondition(instruction, parserpos) shl 28);

  Result := Result or (get_reg_number(getParam(instruction, parserpos)) shl 12);

  _psr := getParam(instruction, parserpos);

  if _psr = 'CPSR' then
    exit;

  if copy(_psr, 1, 4) = 'SPSR' then
    Result := Result or (1 shl 22);
end;

function msr_parser(address: int32; instruction: string): int32;
var
  p1, p2: string;
  parserpos: integer;
  rm: integer;

  v: integer;
  rotate: integer;
  imm: integer;
begin
  Result := (2 shl 23);

  parserpos := 4;
  Result := Result or (getCondition(instruction, parserpos) shl 28);

  p1 := uppercase(getParam(instruction, parserpos));
  p2 := getParam(instruction, parserpos);

  if copy(p1, 1, 4) = 'SPSR' then
    Result := Result or (1 shl 22);

  if copy(p1, 5, 4) = '_FLG' then
    Result := Result or ($28F shl 12)
  else
    Result := Result or ($29F shl 12);

  rm := get_reg_number(p2);

  if (rm <> -1) then
  begin
    Result := Result or Rm;
  end
  else
  begin
    Result := Result or (1 shl 25);

    v := symhandler.get_address_from_name(p2);
    generate_rotate_and_imm(v, rotate, imm);

    Result := (Result or (rotate shl 8)) or imm;
  end;

end;

function mul_parser(address: int32; instruction: string): int32;
var
  _opcode: string;
  parserpos: integer;
  Rd, Rm, Rs, Rn: integer;
begin
  Result := 9 shl 4;
  _opcode := copy(instruction, 1, 3);

  parserpos := 4;
  Result := Result or (getCondition(instruction, parserpos) shl 28);

  if instruction[parserpos] = 'S' then
  begin
    Result := Result or (1 shl 21);
    Inc(parserpos);
  end;

  rd := get_reg_number(getParam(instruction, parserpos));
  if rd = -1 then
    raise Exception.Create(rs_invalid_parameter1);

  Result := Result or (rd shl 16);

  rm := get_reg_number(getParam(instruction, parserpos));
  if rm = -1 then
    raise Exception.Create(rs_invalid_parameter2);

  Result := Result or rm;

  rs := get_reg_number(getParam(instruction, parserpos));
  if rs = -1 then
    raise Exception.Create(rs_invalid_parameter3);

  Result := Result or (rs shl 8);

  if _opcode = 'MLA' then
  begin
    Result := Result or (1 shl 21);

    rn := get_reg_number(getParam(instruction, parserpos));
    if rn = -1 then
      raise Exception.Create(rs_invalid_parameter4);

    Result := Result or (rn shl 12);

  end;

end;

function swp_parser(address: int32; instruction: string): int32;
var
  rd, rm, rn: integer;
  parserpos: integer;
begin
  Result := $1000090;

  parserpos := 4;
  Result := Result or (getCondition(instruction, parserpos) shl 28);

  if instruction[parserpos] = 'B' then
  begin
    Result := Result or (1 shl 22);
    Inc(parserpos);
  end;

  rd := get_reg_number(getParam(instruction, parserpos));
  rm := get_reg_number(getParam(instruction, parserpos));
  rn := get_reg_number(getParam(instruction, parserpos));

  if (rd = -1) or (rm = -1) or (rn = -1) then
    raise Exception.Create(rs_invalid_register);

  Result := Result or (rd shl 12);
  Result := Result or rm;
  Result := Result or (rn shl 16);
end;

function swi_parser(address: int32; instruction: string): int32;
var
  parserpos: integer;
  v: integer;
begin
  Result := $f shl 24;
  parserpos := 4;
  Result := Result or (getCondition(instruction, parserpos) shl 28);

  v := symhandler.get_address_from_name(getParam(instruction, parserpos));
  Result := Result or (v and $FFFFFF);

end;

function arm_assemble(address: ptruint; instruction: string;
  var bytes: t_assembler_bytes): boolean;
var
  opcode: string;
  i, j: integer;
  searchstart, searchstop: integer;

  r: uint32;
  b: t_assembler_bytes;

  oldlength: integer;
  d32: t_arm32_instructionset;
  d64: t_arm64_instructionset;
  d_thumb: t_thumb_instructionset;
  len: integer;
begin
  Result := False;

  if processhandler.is64Bit then
  begin
    try
      r := d64.assemble(address, instruction);
      setlength(bytes, 4);
      pdword(@bytes[0])^ := r;
      exit(True);
    except
      exit(False);
    end;

  end
  else
  begin
    if (address and 1) = 1 then
    begin
      try
        d_thumb.assemble(address, instruction);

        bytes := d_thumb.LastDisassembleData.Bytes;

        exit(True);

      except
      end;
    end
    else
    begin
      try
        r := d32.assemble(address, instruction);
        setlength(bytes, 4);
        pdword(@bytes[0])^ := r;
        exit(True);
      except
      end;
    end;
  end;

  if (address and 1) = 1 then exit(False);

  r := $ffffffff;
  setlength(bytes, 0);

  instruction := uppercase(trim(instruction));
  if instruction = '' then exit;

  if instruction = 'NOP' then
    instruction := 'MOV R0,R0';

  try
    if instruction[1] = 'B' then
    begin
      if copy(instruction, 1, 3) = 'BIC' then
        r := data_processing_parser(address, instruction)
      else
      if copy(instruction, 1, 2) = 'BX' then
        r := branch_exchange_parser(address, instruction)
      else
        r := branch_parser(address, instruction);
    end
    else
    if instruction[1] = 'D' then
    begin
      if copy(instruction, 1, 2) = 'DD' then
        r := define_dword_parser(address, instruction);
    end
    else
    begin
      opcode := copy(instruction, 1, 3);

      if length(opcode) < 3 then exit;

      searchstart := lookupindex[instruction[1]];
      if searchstart = -1 then
        exit;

      for i := searchstart to opcode_count - 1 do
      begin
        if opcode_list[i].opcode[1] > opcode[1] then exit;

        if opcode_list[i].opcode = opcode then
        begin
          r := opcode_list[i].parser(address, instruction);
          break;
        end;
      end;

    end;

  except
    on e: e_need_rewrite do
    begin

      if e.useinstead.Count > 0 then
      begin
        for i := 0 to e.useinstead.Count - 1 do
        begin
          setlength(b, 0);
          if arm_assemble(address + i * 4, e.useinstead[i], b) then
          begin
            oldlength := length(bytes);
            setlength(bytes, oldlength + length(b));
            for j := oldlength to oldlength + length(b) - 1 do
              bytes[j] := b[j - oldlength];
          end
          else
            raise e_need_rewrite.Create(e.message);

        end;

        Result := True;
        exit;
      end
      else
        raise Exception.Create(e.Message);

    end;
  end;

  if r = $ffffffff then exit;

  setlength(bytes, 4);
  pdword(@bytes[0])^ := r;
  Result := True;
end;

procedure init_lookup_index;
var
  i: char;
  j: integer;

  currentpos: integer;
begin
  currentpos := 0;
  for i := 'A' to 'Z' do
  begin
    lookupindex[i] := -1;

    for j := currentpos to opcode_count - 1 do
    begin
      if opcode_list[j].opcode[1] = i then
      begin
        lookupindex[i] := j;
        currentpos := j + 1;
        break;
      end;

      if opcode_list[j].opcode[1] > i then
      begin
        currentpos := j;
        break;
      end;
    end;

  end;

end;

initialization
  init_lookup_index;

end.
