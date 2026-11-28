unit addressparser;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}macport,{$endif}
  LCLIntf, SysUtils, Dialogs, symbolhandler, NewKernelHandler;

resourcestring
  rs_ap_this_is_not_a_valid_address = 'This is not a valid address';

type
  t_seperator = (plus, minus, multiply);

  t_address_parser = class
  private
    STR: string;
    blurb: string;
    ch: integer;
    address: ptruint;
    increase: boolean;
    total: array of byte;
    values: array of int64;
    seperators: array of t_seperator;

    special_context: PContext;

    procedure seperator;
    procedure Value;

    procedure x86register;
    procedure e;
    procedure arm_F;

    procedure armregister;
    procedure arm64register;

    function simplify3: boolean;
    function simplify2: boolean;
    function simplify1: boolean;
  public
    procedure set_special_context(c: PContext);
    function getaddress(S: string; skipsymhandler: boolean = False): ptrUint;
    function get_base_address(s: string): ptruint;
  end;

var
  mainthread_address_parser: t_address_parser;

function getaddress(S: string): ptrUint;

implementation

uses memorybrowserformunit, StrUtils, ProcessHandlerUnit;

procedure t_address_parser.seperator;
begin

  setlength(total, length(total) + 1);
  total[length(total) - 1] := 0;

  setlength(seperators, length(seperators) + 1);
  case str[ch] of
    '+': seperators[length(seperators) - 1] := plus;
    '-': seperators[length(seperators) - 1] := minus;
    '*': seperators[length(seperators) - 1] := multiply;
  end;
  Inc(ch);
end;

procedure t_address_parser.Value;
var
  tmp: ptruint;
  strp: pchar;
  Count: integer;
begin

  strp := @str[ch];
  val('$' + string(strp), tmp, Count);

  setlength(total, length(total) + 1);
  total[length(total) - 1] := 1;

  setlength(values, length(values) + 1);
  values[length(values) - 1] := tmp;

  Inc(ch, Count - 2);
  if Count = 0 then ch := length(str) + 1;
end;

procedure t_address_parser.armregister;
var
  tmp: ptruint;
  tmps: string;
  c: PARMCONTEXT;

  regnr: integer;
  regnrstr: string;
begin
  if special_context <> nil then
    c := PARMCONTEXT(special_context)
  else
    c := memory_browser.context;

  regnr := -1;
  if str[ch] = 'R' then
  begin
    regnrstr := '';
    Inc(ch);
    while str[ch] in ['0'..'9'] do
    begin
      regnrstr := regnrstr + str[ch];
      Inc(ch);
    end;
    regnr := regnrstr.ToInteger;
  end
  else
  if (str[ch] = 'F') and (str[ch + 1] = 'P') then begin
    regnr := 11;
    Inc(ch, 2);
  end else
  if (str[ch] = 'I') and (str[ch + 1] = 'P') then begin
    regnr := 12;
    Inc(ch, 2);
  end else
  if (str[ch] = 'S') and (str[ch + 1] = 'P') then begin
    regnr := 13;
    Inc(ch, 2);
  end else
  if (str[ch] = 'L') and (str[ch + 1] = 'R') then begin
    regnr := 14;
    Inc(ch, 2);
  end else
  if (str[ch] = 'P') and (str[ch + 1] = 'C') then begin
    regnr := 15;
    Inc(ch, 2);
  end;

  if regnr <> -1 then
  begin
    setlength(total, length(total) + 1);
    total[length(total) - 1] := 1;

    setlength(values, length(values) + 1);
    values[length(values) - 1] := ptruint(@c^.R0) + sizeof(dword) * regnr;
  end;
end;

procedure t_address_parser.arm64register;
var
  tmp: ptruint;
  tmps: string;
  c: PARMCONTEXT;

  regnr: integer;
  regnrstr: string;
begin
  if special_context <> nil then
    c := PARMCONTEXT(special_context)
  else
    c := memory_browser.context;

  regnr := -1;
  if str[ch] = 'X' then
  begin
    regnrstr := '';
    Inc(ch);
    while str[ch] in ['0'..'9'] do
    begin
      regnrstr := regnrstr + str[ch];
      Inc(ch);
    end;
    regnr := regnrstr.ToInteger;
  end
  else
  if (str[ch] = 'S') and (str[ch + 1] = 'P') then begin
    regnr := 31;
    Inc(ch, 2);
  end;

  if regnr <> -1 then
  begin
    setlength(total, length(total) + 1);
    total[length(total) - 1] := 1;

    setlength(values, length(values) + 1);
    values[length(values) - 1] := ptruint(@c^.R0) + sizeof(dword) * regnr;
  end;
end;

procedure t_address_parser.x86register;
var
  tmp: ptruint;
  tmps: string;
  c: Pcontext;
  xregnrstr: string;
  xregnr: integer;
begin

  tmp := 0;
  tmps := copy(str, ch, 3);
  if special_context <> nil then
    c := special_context
  else
    c := memory_browser.context;

  if c = nil then raise Exception.Create(rs_ap_this_is_not_a_valid_address);

  if tmps[1] in ['X', 'Y'] then
  begin
    if tmps.Substring(1, 2) = 'MM' then
    begin
      Inc(ch, 3);
      xregnrstr := '';
      while str[ch] in ['0'..'9'] do
      begin
        xregnrstr := xregnrstr + str[ch];
        Inc(ch);
      end;

      xregnr := xregnrstr.ToInteger;

      setlength(total, length(total) + 1);
      total[length(total) - 1] := 1;

      setlength(values, length(values) + 1);
      values[length(values) - 1] := pptruint(@c^.
        {$ifdef cpu64}
FltSave.XmmRegisters[xregnr]
        {$else}
        ext.XMMRegisters[xregnr]
        {$endif}
        )^;

      exit;
    end
    else
      raise Exception.Create(rs_ap_this_is_not_a_valid_address);

  end
  else
  begin

    if tmps = 'EAX' then tmp := c^.
    {$ifdef cpu64}
rax
        {$else}
        eax
    {$endif}
    else
    if tmps = 'EBX' then tmp := c^.
    {$ifdef cpu64}
rbx
        {$else}
        ebx
    {$endif}
    else
    if tmps = 'ECX' then tmp := c^.
    {$ifdef cpu64}
rcx
        {$else}
        ecx
    {$endif}
    else
    if tmps = 'EDX' then tmp := c^.
    {$ifdef cpu64}
rdx
        {$else}
        edx
    {$endif}
    else
    if tmps = 'ESI' then tmp := c^.
    {$ifdef cpu64}
rsi
        {$else}
        esi
    {$endif}
    else
    if tmps = 'EDI' then tmp := c^.
    {$ifdef cpu64}
rdi
        {$else}
        edi
    {$endif}
    else
    if tmps = 'EBP' then tmp := c^.
    {$ifdef cpu64}
rbp
        {$else}
        ebp
    {$endif}
    else
    if tmps = 'ESP' then tmp := c^.
    {$ifdef cpu64}
rsp
        {$else}
        esp
    {$endif}
    else
    if tmps = 'EIP' then tmp := c^.
    {$ifdef cpu64}
rip
        {$else}
        eip
    {$endif}
    {$ifdef cpu64}
    else
    if tmps='RAX' then tmp:=c^.rax else
    if tmps='RBX' then tmp:=c^.rbx else
    if tmps='RCX' then tmp:=c^.rcx else
    if tmps='RDX' then tmp:=c^.rdx else
    if tmps='RSI' then tmp:=c^.rsi else
    if tmps='RDI' then tmp:=c^.rdi else
    if tmps='RBP' then tmp:=c^.rbp else
    if tmps='RSP' then tmp:=c^.rsp else
    if tmps='RIP' then tmp:=c^.rip else
    if tmps='R10' then tmp:=c^.r10 else
    if tmps='R11' then tmp:=c^.r11 else
    if tmps='R12' then tmp:=c^.r12 else
    if tmps='R13' then tmp:=c^.r13 else
    if tmps='R14' then tmp:=c^.r14 else
    if tmps='R15' then tmp:=c^.r15 else
    begin
      tmps:=copy(str,ch,2);
      if tmps='R8' then tmp:=c^.r8 else
      if tmps='R9' then tmp:=c^.r9;
    end
    {$endif}
    ;
  end;
  setlength(total, length(total) + 1);
  total[length(total) - 1] := 1;

  setlength(values, length(values) + 1);
  values[length(values) - 1] := tmp;

  Inc(ch, length(tmps));
end;

procedure t_address_parser.arm_F;
begin
  if (ch + 1 <= length(str)) then
  begin
    case str[ch + 1] of
      'P': armregister;
      else
        Value;
    end;
  end
  else
    Value;
end;

procedure t_address_parser.E;
begin
  if (ch + 2 <= length(str)) then
  begin
    case str[ch + 2] of
      'X', 'I', 'P': x86register;
      else
        Value;
    end;
  end
  else
    Value;
end;

function t_address_parser.simplify3: boolean;
var
  scount, vcount: integer;
  i, j: integer;
begin

  Result := False;
  scount := 0;
  vcount := 0;
  for i := 0 to length(total) - 1 do
  begin
    if total[i] = 0 then
    begin
      if seperators[scount] = multiply then
      begin
        for j := scount to length(seperators) - 2 do
          seperators[j] := seperators[j + 1];
        setlength(seperators, length(seperators) - 1);

        values[vcount - 1] := values[vcount - 1] * values[vcount];
        for j := vcount to length(values) - 2 do
          values[j] := values[j + 1];
        setlength(values, length(values) - 1);

        for j := i to length(total) - 4 do
        begin
          total[j] := total[j + 2];
          total[j + 1] := total[j + 3];
        end;

        setlength(total, length(total) - 2);

        Result := True;
        exit;
      end;
      Inc(scount);
    end else
      Inc(vcount);

  end;
end;

function t_address_parser.simplify2: boolean;
var
  scount: integer;
  i, j: integer;
begin

  scount := 0;
  Result := False;
  for i := 0 to length(total) - 2 do
  begin
    if total[i] = 0 then
    begin
      if total[i + 1] = 0 then
      begin
        if seperators[scount] = plus then
        begin
          for j := scount to length(seperators) - 2 do
            seperators[j] := seperators[j + 1];
          setlength(seperators, length(seperators) - 1);

          for j := i to length(total) - 2 do
            total[j] := total[j + 1];
          setlength(total, length(total) - 1);
          Result := True;
          exit;
        end else
        begin
          for j := scount + 1 to length(seperators) - 2 do
            seperators[j] := seperators[j + 1];
          setlength(seperators, length(seperators) - 1);

          for j := i + 1 to length(total) - 2 do
            total[j] := total[j + 1];
          setlength(total, length(total) - 1);
          Result := True;
          exit;
        end;
      end;
      Inc(scount);
    end;
  end;
end;

function t_address_parser.simplify1: boolean;
var
  scount, vcount: integer;
  i, j: integer;
begin

  scount := 0;
  vcount := 0;
  for i := 0 to length(total) - 1 do
  begin
    if total[i] = 0 then
    begin
      if seperators[scount] = minus then
      begin
        values[vcount] := -values[vcount];
        seperators[scount] := plus;
        Result := True;
        exit;
      end;
      Inc(scount);
    end else
      Inc(vcount);
  end;
  Result := False;
end;

function t_address_parser.getaddress(s: string; skipsymhandler: boolean = False): ptrUint;
var
  i, j: integer;
  scount, vcount: integer;
  tempstr: string;
  haserror: boolean;

  c: Pcontext;
begin
  if not skipsymhandler then
  begin
    if special_context <> nil then
      c := special_context
    else
      c := memory_browser.context;

    Result := symhandler.get_address_from_name(s, False, haserror, c);
    if (Result <> 0) and (not haserror) then exit;
  end;

  if s = '' then s := '0';
  setlength(total, 2);
  setlength(values, 1);
  setlength(seperators, 1);
  values[0] := 0;
  seperators[0] := plus;
  total[0] := 1;
  total[1] := 0;

  ch := 1;
  address := 0;
  increase := True;
  str := uppercase(s);

  if processhandler.system_architecture = arch_x86 then
  begin
    while ch <= length(s) do
    begin
      case str[ch] of
        '$': begin
          Inc(ch);
          Value;
        end;
        '0'..'9': Value;
        'A'..'D': Value;
        'E': E;
        'F': Value;
        'R', 'X', 'Y': x86register;

        '+', '-', '*': seperator;
        else
          raise Exception.Create(rs_ap_this_is_not_a_valid_address);

      end;
    end;
  end
  else
  begin

    if processhandler.is64Bit then
    begin

      while ch <= length(s) do
      begin
        case str[ch] of
          '$': begin
            Inc(ch);
            Value;
          end;
          '0'..'9': Value;
          'A'..'F': Value;
          'X', 'S': arm64register;
          '+', '-', '*': seperator;
          else
            raise Exception.Create(rs_ap_this_is_not_a_valid_address);

        end;
      end;
    end
    else
    begin

      while ch <= length(s) do
      begin
        case str[ch] of
          '$': begin
            Inc(ch);
            Value;
          end;
          '0'..'9': Value;
          'A'..'E': Value;
          'F': arm_F;
          'R', 'S', 'L', 'P': armregister;
          '+', '-', '*': seperator;
          else
            raise Exception.Create(rs_ap_this_is_not_a_valid_address);

        end;
      end;
    end;
  end;

  while simplify1 do ;
  while simplify2 do ;
  while simplify3 do ;

  for i := 0 to length(values) - 1 do Inc(address, values[i]);
  Result := address;

end;

function t_address_parser.get_base_address(s: string): ptruint;
var
  MaxValue: ptruint;
  i: integer;
  part: string;
begin

  i := RPos('+', s);
  if i > 0 then
  begin
    part := copy(s, i + 1);
    try
      StrToInt('$' + part);

      s := copy(s, 1, i - 1);
      exit(getAddress(s, True));
    except

    end;
  end;

  getaddress(s, True);
  MaxValue := 0;
  for i := 0 to length(values) - 1 do
  begin
    if values[i] > 0 then
    begin
      if MaxValue < ptruint(values[i]) then
        MaxValue := ptruint(values[i]);
    end;
  end;

  Result := MaxValue;
end;

procedure t_address_parser.set_special_context(c: PContext);
begin
  special_context := c;
end;

function getaddress(S: string): ptrUint;
begin
  Result := mainthread_address_parser.getaddress(s);
end;

initialization
  mainthread_address_parser := t_address_parser.Create;

finalization
  mainthread_address_parser.Free;

end.
