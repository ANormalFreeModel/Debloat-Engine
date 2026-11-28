unit byteinterpreter;

{$MODE Delphi}
{$WARN 4105 off : Implicit string type conversion with potential data loss from "$1" to "$2"}
{$WARN 4104 off : Implicit string type conversion from "$1" to "$2"}
interface

{$ifdef jni}
uses unixporthelper, sysutils, symbolhandler, ProcessHandlerUnit, NewKernelHandler, math,
  CustomTypeHandler, commonTypeDefs;
{$else}

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}LCLIntf, SysUtils, symbolhandler, CEFuncProc, NewKernelHandler, Math,
  CustomTypeHandler, ProcessHandlerUnit, commonTypeDefs, LazUTF8;
  {$endif}

resourcestring
  rs_bi_byte = '(byte)';
  rs_bi_word = '(word)';
  rs_bi_dword = '(dword)';
  rs_bi_qword = '(qword)';
  rs_bi_float = '(float)';
  rs_bi_double = '(double)';

type
  t_auto_guess_event = function(address: ptruint;
    original_variable_type: t_variable_type): t_variable_type of object;

type
  t_find_type_option = (bi_no_string, bi_no_double);
  t_find_type_options = set of t_find_type_option;

function is_human_readable_integer(v: integer): boolean;

function find_type_of_data(address: ptrUint; buf: pbytearray; size: integer;
  CustomType: p_custom_type = nil; find_option: t_find_type_options = []): t_variable_type;
function DataToString(buf: PByteArray; size: integer; vartype: t_variable_type;
  clean: boolean = False): string;
function read_and_parse_pointer(address: ptruint; buf: pbytearray;
  variableType: t_variable_type; customtype: t_custom_type = nil;
  show_as_hexadecimal: boolean = False; show_as_signed: boolean = False; bytesize: integer = 1): string;
function read_and_parse_address(address: ptrUint; variableType: t_variable_type;
  customtype: t_custom_type = nil; show_as_hexadecimal: boolean = False;
  show_as_signed: boolean = False; bytesize: integer = 1): string;
procedure parse_string_and_write_to_address(Value: string; address: ptruint;
  variabletype: t_variable_type; hexadecimal: boolean = False; customtype: t_custom_type = nil);

var
  on_auto_guess_routine: t_auto_guess_event;

implementation

uses parsers;

{$ifdef unix}
function isreadable(address: ptruint): boolean;
var x: ptruint;
    t: byte;
begin
  result:=ReadProcessMemory(processhandle, pointer(address), @t, 1, x);
end;

{$endif}

procedure parse_string_and_write_to_address(Value: string; address: ptruint;
  variabletype: t_variable_type; hexadecimal: boolean = False; customtype: t_custom_type = nil);
var
  v: qword;
  s: single;
  d: double;
  x: PTRUINT;

  i, j: integer;
  ba: PByteArray;

  b: tbytes;
  us: widestring;

  gs: array of string;

  vs: string;
  offsetstring: string;
  offset: integer;
begin
  if variabletype = vt_grouped then
  begin

    gs := Value.Split([' ']);

    for i := 0 to length(gs) - 1 do
    begin
      j := pos(']', gs[i]);
      if j <= 0 then exit;
      if j >= length(gs[i]) then exit;
      if gs[i][j + 1] <> ':' then exit;

      if (length(gs[i]) >= 6) and (gs[i][2] = '[') then
      begin
        case gs[i][1] of
          '1': variabletype := vt_byte;
          '2': variabletype := vt_word;
          '4': variabletype := vt_dword;
          '8': variabletype := vtQword;
          's': variabletype := vt_single;
          'd': variabletype := vt_double;
          else
            exit;
        end;

        offsetstring := copy(gs[i], 3, j - 3);
        offset := hex_str_to_int64(offsetstring);
        Value := copy(gs[i], j + 2);

        parse_string_and_write_to_address(Value, address + offset, variabletype);
      end
      else
        exit;
    end;

    exit;
  end;

  if hexadecimal and (variabletype in [vt_single, vt_double]) then
  begin
    if variabletype = vt_single then
      variabletype := vt_dword
    else
      variabletype := vtQword;
  end;

  if variabletype = vt_byte_array then
  begin
    setlength(b, 0);
    convert_string_to_bytes(Value, hexadecimal, b);
    getmem(ba, length(b));
    try
      for i := 0 to length(b) - 1 do
      begin
        if (b[i] >= 0) then
          WriteProcessMemory(processhandle, pointer(address + i), @b[i], 1, x);
      end;
    finally
      freememandnil(ba);

    end;

    setlength(b, 0);
  end
  else
  begin
    if variabletype in [vt_single, vt_double] then
    begin
      d := StrToFloat(Value);
      s := d;
    end
    else
    begin
      if not (variabletype in [vtString, vtUnicodeString]) then
      begin
        if hexadecimal then
          Value := '$' + Value;

        v := str_to_q_word_ex(Value);

        if (variabletype = vt_custom) and (customtype <> nil) and customtype.script_uses_float then
          s := StrToFloat(Value);
      end;
    end;

    case variabletype of
      vt_byte: WriteProcessMemory(processhandle, pointer(address), @v, 1, x);
      vt_word: WriteProcessMemory(processhandle, pointer(address), @v, 2, x);
      vt_dword: WriteProcessMemory(processhandle, pointer(address), @v, 4, x);
      vtQWord: WriteProcessMemory(processhandle, pointer(address), @v, 8, x);
      vt_single: WriteProcessMemory(processhandle, pointer(address), @s, 4, x);
      vt_double: WriteProcessMemory(processhandle, pointer(address), @d, 8, x);

      vtString: WriteProcessMemory(processhandle, pointer(address), @Value[1], length(Value), x);
      vtUnicodeString:
      begin
        us := Value;
        WriteProcessMemory(processhandle, pointer(address), @us[1], length(us) * 2, x);
      end;

      vt_custom:
      begin
        if customtype <> nil then
        begin

          getmem(ba, customtype.bytesize);
          try
            if ReadProcessMemory(processhandle, pointer(address), ba, customtype.bytesize, x) then
            begin
              if customtype.script_uses_string then
                customtype.convert_string_to_data(PChar(Value), ba, address)
              else
              if customtype.script_uses_float then
                customtype.convert_float_to_data(s, ba, address)
              else
                customtype.convert_integer_to_data(v, ba, address);

              WriteProcessMemory(processhandle, pointer(address), ba, customtype.bytesize, x);
            end;
          finally
            freememandnil(ba);

          end;

        end;
      end;
    end;

  end;

end;

function read_and_parse_pointer(address: ptruint; buf: pbytearray;
  variableType: t_variable_type; customtype: t_custom_type = nil;
  show_as_hexadecimal: boolean = False; show_as_signed: boolean = False; bytesize: integer = 1): string;
var
  s: pchar;
  ws: pwidechar;
  i: integer;
begin
  Result := '???';
  case variableType of
    vt_byte:
    begin
      if show_as_hexadecimal then
        Result := inttohex(buf[0], 2)
      else
      begin
        if show_as_signed then
          Result := IntToStr(shortint(buf[0]))
        else
          Result := IntToStr(buf[0]);
      end;
    end;

    vt_word:
    begin
      if show_as_hexadecimal then
        Result := inttohex(pword(@buf[0])^, 4)
      else
      begin
        if show_as_signed then
          Result := IntToStr(pSmallInt(@buf[0])^)
        else
          Result := IntToStr(pword(@buf[0])^);
      end;
    end;

    vt_dword:
    begin
      if show_as_hexadecimal then
        Result := inttohex(pdword(@buf[0])^, 8)
      else
      begin
        if show_as_signed then
          Result := IntToStr(pinteger(@buf[0])^)
        else
          Result := IntToStr(pdword(@buf[0])^);
      end;
    end;

    vtQword:
    begin
      if show_as_hexadecimal then
        Result := inttohex(PQWord(@buf[0])^, 8)
      else
      begin
        if show_as_signed then
          Result := IntToStr(PInt64(@buf[0])^)
        else
          Result := IntToStr(pqword(@buf[0])^);
      end;
    end;

    vtPointer:
    begin
      if processhandler.is64Bit then
        Result := symhandler.get_name_from_address(PQWord(@buf[0])^)
      else
        Result := symhandler.get_name_from_address(PDWord(@buf[0])^);
    end;

    vt_single:
    begin
      if show_as_hexadecimal then
        Result := inttohex(pdword(@buf[0])^, 8)
      else
        Result := floattostr(psingle(@buf[0])^);
    end;

    vt_double:
    begin
      if show_as_hexadecimal then
        Result := inttohex(pqword(@buf[0])^, 16)
      else
        Result := floattostr(pdouble(@buf[0])^);
    end;

    vtString, vt_code_page_string:
    begin
      getmem(s, bytesize + 1);
      CopyMemory(s, buf, bytesize);
      s[bytesize] := #0;

      {$ifdef darwin}

      for i:=0 to bytesize-1 do
      begin
        if not inrange(ord(s[i]),32,127) then
          s[i]:='.';
      end;
      {$endif}

      if variableType = vt_code_page_string then
        Result := WinCPToUTF8(s)
      else
        Result := s;
    end;

    vtUnicodeString:
    begin
      getmem(ws, bytesize + 2);
      copymemory(ws, buf, bytesize);

      {$ifdef darwin}

      for i:=0 to bytesize-1 do
      begin
        if i mod 2=0 then
        begin
          if not inrange(pbytearray(ws)[i],32,127) then
            pbytearray(ws)[i]:=ord('.');
        end
        else
          pbytearray(ws)[i]:=0;
      end;
      {$endif}

      try
        pbytearray(ws)[bytesize + 1] := 0;
        pbytearray(ws)[bytesize] := 0;
        Result := utf16toutf8(ws);
      finally
        freememandnil(ws);

      end;
    end;

    vt_byte_array:
    begin
      Result := '';
      if show_as_hexadecimal then
      begin
        for i := 0 to bytesize - 1 do
          Result := Result + inttohex(buf[i], 2) + ' ';
      end
      else
      begin
        for i := 0 to bytesize - 1 do
        begin
          if show_as_signed then
            Result := Result + IntToStr(shortint(buf[i])) + ' '
          else
            Result := Result + IntToStr(byte(buf[i])) + ' ';
        end;
      end;
    end;

    vt_custom:
    begin
      if customtype <> nil then
      begin
        if customtype.script_uses_string then
        begin
          Result := customtype.convert_data_to_string(buf, address);
        end
        else
        begin
          if show_as_hexadecimal and (not customtype.script_uses_float) then
            Result := inttohex(customtype.convert_data_to_integer(buf, address), 8)
          else
          begin
            if customtype.script_uses_float then
              Result := FloatToStr(customtype.convert_data_to_float(buf, address))
            else
              Result := IntToStr(customtype.convert_data_to_integer(buf, address));
          end;
        end;
      end;
    end;
  end;
end;

function read_and_parse_address(address: ptrUint; variableType: t_variable_type;
  customtype: t_custom_type = nil; show_as_hexadecimal: boolean = False;
  show_as_signed: boolean = False; bytesize: integer = 1): string;
var
  buf: array [0..7] of byte;
  buf2: pbytearray;
  x: ptruint;
begin
  Result := '???';
  case variableType of
    vt_byte:
    begin
      if ReadProcessMemory(processhandle, pointer(address), @buf[0], 1, x) then
        Result := read_and_parse_pointer(address, @buf[0], variabletype, customtype,
          show_as_hexadecimal, show_as_signed, bytesize);

    end;

    vt_word:
    begin
      if ReadProcessMemory(processhandle, pointer(address), @buf[0], 2, x) then
        Result := read_and_parse_pointer(address, @buf[0], variabletype, customtype,
          show_as_hexadecimal, show_as_signed, bytesize);
    end;

    vt_dword:
    begin
      if ReadProcessMemory(processhandle, pointer(address), @buf[0], 4, x) then
        Result := read_and_parse_pointer(address, @buf[0], variabletype, customtype,
          show_as_hexadecimal, show_as_signed, bytesize);
    end;

    vtQword:
    begin
      if ReadProcessMemory(processhandle, pointer(address), @buf[0], 8, x) then
        Result := read_and_parse_pointer(address, @buf[0], variabletype, customtype,
          show_as_hexadecimal, show_as_signed, bytesize);
    end;

    vtPointer:
    begin
      if ReadProcessMemory(processhandle, pointer(address), @buf[0],
        processhandler.pointersize, x) then
        Result := read_and_parse_pointer(address, @buf[0], variabletype, customtype,
          show_as_hexadecimal, show_as_signed, bytesize);
    end;

    vt_single:
    begin
      if ReadProcessMemory(processhandle, pointer(address), @buf[0], 4, x) then
        Result := read_and_parse_pointer(address, @buf[0], variabletype, customtype,
          show_as_hexadecimal, show_as_signed, bytesize);
    end;

    vt_double:
    begin
      if ReadProcessMemory(processhandle, pointer(address), @buf[0], 8, x) then
        Result := read_and_parse_pointer(address, @buf[0], variabletype, customtype,
          show_as_hexadecimal, show_as_signed, bytesize);
    end;

    vtString, vt_code_page_string:
    begin
      getmem(buf2, bytesize + 1);
      try
        if ReadProcessMemory(processhandle, pointer(address), buf2, bytesize, x) then
          Result := read_and_parse_pointer(address, buf2, variabletype, customtype,
            show_as_hexadecimal, show_as_signed, bytesize);
      finally
        freememandnil(buf2);

      end;
    end;

    vtUnicodeString:
    begin
      getmem(buf2, bytesize + 2);
      try

        if ReadProcessMemory(processhandle, pointer(address), buf2, bytesize, x) then
          Result := read_and_parse_pointer(address, buf2, variabletype, customtype,
            show_as_hexadecimal, show_as_signed, bytesize);

      finally
        freememandnil(buf2);

      end;
    end;

    vt_byte_array:
    begin
      getmem(buf2, bytesize);
      try
        if ReadProcessMemory(processhandle, pointer(address), buf2, bytesize, x) then
          Result := read_and_parse_pointer(address, buf2, variabletype, customtype,
            show_as_hexadecimal, show_as_signed, bytesize);
      finally
        freememandnil(buf2);

      end;
    end;

    vt_custom:
    begin
      if customtype <> nil then
      begin
        getmem(buf2, customtype.bytesize);
        try
          if ReadProcessMemory(processhandle, pointer(address), buf2, customtype.bytesize, x) then
            Result := read_and_parse_pointer(address, buf2, variabletype, customtype,
              show_as_hexadecimal, show_as_signed, bytesize);

        finally
          freememandnil(buf2);

        end;
      end;
    end;
  end;

  {$ifdef darwin}
  if result='' then
    result:=' ';
  {$endif}
end;

function DataToString(buf: PByteArray; size: integer; vartype: t_variable_type;
  clean: boolean = False): string;
var
  tr: widestring;
  i: integer;
  a: ptruint;

  tempbuf: pbytearray;
begin
  case vartype of
    vt_byte: if clean then Result := inttohex(buf[0], 2)
      else
        Result := rs_bi_byte + inttohex(buf[0], 2) + '(' + IntToStr(buf[0]) + ')';
    vt_word: if clean then Result := inttohex(pword(buf)^, 4)
      else
        Result := rs_bi_word + inttohex(pword(buf)^, 4) + '(' + IntToStr(pword(buf)^) + ')';
    vt_dword: if clean then Result := inttohex(pdword(buf)^, 8)
      else
        Result := rs_bi_dword + inttohex(pdword(buf)^, 8) + '(' + IntToStr(pdword(buf)^) + ')';
    vtQword: if clean then Result := inttohex(pqword(buf)^, 16)
      else
        Result := rs_bi_qword + inttohex(pqword(buf)^, 16) + '(' + IntToStr(pqword(buf)^) + ')';
    vt_single: if clean then Result := format('%.2f', [psingle(buf)^])
      else
        Result := rs_bi_float + format('%.2f', [psingle(buf)^]);
    vt_double: if clean then Result := format('%.2f', [pdouble(buf)^])
      else
        Result := rs_bi_double + format('%.2f', [pdouble(buf)^]);
    vtString:
    begin
      getmem(tempbuf, size + 1);
      copymemory(tempbuf, buf, size);

      try
        tempbuf[size] := 0;
        Result := PChar(tempbuf);
      finally
        freememandnil(tempbuf);

      end;
    end;

    vtUnicodeString:
    begin
      getmem(tempbuf, size + 2);
      copymemory(tempbuf, buf, size);

      try
        tempbuf[size] := 0;
        tempbuf[size + 1] := 0;
        tr := pwidechar(tempbuf);
        Result := tr;

      finally
        freememandnil(tempbuf);

      end;
    end;

    vtPointer:
    begin
      if processhandler.is64bit then
        a := ptruint(pqword(buf)^)
      else
        a := ptruint(pdword(buf)^);

      if clean then Result := ''
      else
        Result := '(pointer)';

      Result := Result + symhandler.get_name_from_address(a, True, True, False);

    end;

    else
    begin
      Result := '(...)';
      for i := 0 to min(size, 8) - 1 do
        Result := Result + inttohex(buf[i], 2) + ' ';

    end;
  end;
end;

function is_human_readable_integer(v: integer): boolean;
begin

  Result := inrange(v, -10000, 10000) or ((v mod 100) = 0);
end;

function find_type_of_data(address: ptrUint; buf: pbytearray; size: integer;
  CustomType: p_custom_type = nil; find_option: t_find_type_options = []): t_variable_type;
var
  x: string;
  i: integer;
  isstring: boolean;
  e: integer;
  v: qword;
  f: single;

  floathasseperator: boolean;
  couldbestringcounter: boolean;
begin
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow,
    exUnderflow, exPrecision]);

  Result := vt_dword;

  try

    floathasseperator := False;

    if (bi_no_string in find_option) = False then
    begin
      isstring := True;
      couldbestringcounter := True;
      i := 0;
      while i < 4 do
      begin

        if i < size then
        begin
          if (buf[i] < 32) or (buf[i] > 127) then
          begin
            isstring := False;
            if i > 0 then
              couldbestringcounter := False;

            if not couldbestringcounter then break;
          end;
        end
        else
        begin
          isstring := False;
          couldbestringcounter := False;
        end;

        Inc(i);
      end;

      if isstring then
      begin
        Result := vtString;
        exit;
      end;

      if couldbestringcounter and (size > 4) and ((buf[4] >= 32) or (buf[4] <= 127)) then
      begin

        Result := vt_byte;
        exit;
      end;

      isstring := True;
      i := 0;
      if size >= 8 then
      begin
        while i < 8 do
        begin

          if (buf[i] < 32) or (buf[i] > 127) then
          begin
            isstring := False;
            break;
          end;
          Inc(i);
          if buf[i] <> 0 then
          begin
            isstring := False;
            break;
          end;
          Inc(i);
        end;
      end else
        isstring := False;

      if isstring then
      begin
        Result := vtUnicodeString;
        exit;
      end;

    end;

    i := address mod 4;
    if size in [4, 8] then i := 0;

    case i of
      1:
      begin
        Result := vt_byte;
        exit;
      end;

      2, 3:
      begin
        if (pword(@buf[0])^ < 255) or ((pword(@buf[0])^ mod 10) > 0) then
          Result := vt_byte
        else
          Result := vt_word;
        exit;
      end;
    end;

    if size >= processhandler.pointersize then
    begin

      if processhandler.is64bit then
      begin
        if (address mod 8) = 0 then
          val('$' + symhandler.get_name_from_address(pqword(@buf[0])^, True, True, False,
            nil, nil, 8, False), v, e)
        else
          e := 0;
      end
      else
      begin
        val('$' + symhandler.get_name_from_address(pdword(@buf[0])^, True, True, False,
          nil, nil, 8, False), v, e);
      end;

      if e > 0 then
      begin
        Result := vtPointer;
        exit;
      end;

    end;

    if (size >= 2) and (size < 4) then
    begin
      Result := vt_word;
      exit;
    end
    else
    if (size = 1) then
    begin
      Result := vt_byte;
      exit;
    end
    else
    if psingle(@buf[0])^ <> 0 then
    begin
      x := floattostr(psingle(@buf[0])^);
      if (pos('E', x) = 0) then
      begin

        if InRange(psingle(@buf[0])^, -100000.0, 100000.0) then
        begin

          if pos(DefaultFormatSettings.DecimalSeparator, x) > 0 then
            floathasseperator := True;

          Result := vt_single;

          if (length(x) <= 4) or (not floathasseperator) then exit;
        end;
      end;
    end;

    if (bi_no_double in find_option) = False then
    begin
      if (size >= 8) then
      begin
        if pdouble(@buf[0])^ <> 0 then
        begin
          x := floattostr(pdouble(@buf[0])^);
          if (pos('E', x) = 0) then
          begin

            if (pdouble(@buf[0])^ < 100000) and (pdouble(@buf[0])^ > -100000) then
            begin

              if Result = vt_single then
              begin
                if pdouble(@buf[0])^ > psingle(@buf[0])^ then exit;
              end;

              Result := vt_double;

              if Pdword(@buf[0])^ <> 0 then
              begin
                x := floattostr(PSingle(@buf[0])^);
                if (pos('E', x) = 0) then
                begin

                  if find_type_of_data(address + 4, @buf[4], size - 4) = vt_single then
                    Result := vt_single;
                end;
              end;

              exit;
            end;
          end;
        end;
      end;
    end;

    if processhandler.is64Bit then
    begin

      if (address mod 8 = 0) and isreadable(pqword(@buf[0])^) then
      begin
        Result := vtPointer;
        exit;
      end;
    end
    else
    begin
      if isreadable(pdword(@buf[0])^) then
      begin
        Result := vtPointer;

        exit;
      end;
    end;

    if (customtype <> nil) and (Result = vt_dword) and
      (not is_human_readable_integer(pdword(@buf[0])^)) then
    begin

      for i := 0 to custom_types.Count - 1 do
      begin
        if t_custom_type(custom_types[i]).script_uses_string then continue
        else
        if t_custom_type(custom_types[i]).script_uses_float then
        begin

          f := t_custom_type(custom_types[i]).convert_data_to_float(@buf[0], address);
          x := floattostr(f);

          if (pos('E', x) = 0) and (f <> 0) and InRange(f, -100000.0, 100000.0) then
          begin
            Result := vt_custom;
            CustomType^ := custom_types[i];

            if (pos(DefaultFormatSettings.DecimalSeparator, x) = 0) then
              break;

          end;
        end
        else
        begin

          if is_human_readable_integer(t_custom_type(custom_types[i]).convert_data_to_integer(@buf[0], address)) then
          begin
            Result := vt_custom;
            CustomType^ := custom_types[i];
            break;
          end;
        end;
      end;
    end;

  finally
    if assigned(on_auto_guess_routine) then
      Result := on_auto_guess_routine(address, Result);

  end;
end;

end.
