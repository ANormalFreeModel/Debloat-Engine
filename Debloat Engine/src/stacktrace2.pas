unit stacktrace2;

{$MODE Delphi}

interface

uses LCLIntf, SysUtils, Classes, symbolhandler, CEFuncProc, NewKernelHandler,
  byteinterpreter, commonTypeDefs;

procedure seperatestacktraceline(s: string; var address: string; var bytes: string;
  var details: string);
procedure ce_stacktrace(esp: ptrUint; ebp: ptrUint; eip: ptrUint; stack: Pbytearray;
  sizeinbytes: integer; trace: TStrings; force4byteblocks: boolean = True;
  showmodulesonly: boolean = False; nosystemmodules: boolean = False; maxdepth: integer = 0;
  referenceaddress: ptruint = 0; referencename: string = '');

implementation

uses StrUtils, ProcessHandlerUnit;

procedure seperatestacktraceline(s: string; var address: string; var bytes: string;
  var details: string);
var
  i, j: integer;
begin

  i := pos(' - ', s);
  address := copy(s, 1, i - 1);

  j := posex(' - ', s, i + 3);
  bytes := copy(s, i + 3, j - (i + 3));

  details := copy(s, j + 3, length(s));
end;

procedure ce_stacktrace(esp: ptrUint; ebp: ptrUint; eip: ptrUint; stack: Pbytearray;
  sizeinbytes: integer; trace: TStrings; force4byteblocks: boolean = True;
  showmodulesonly: boolean = False; nosystemmodules: boolean = False; maxdepth: integer = 0;
  referenceaddress: ptruint = 0; referencename: string = '');
var
  alignedstack: pbytearray;
  alignedstack32: PDwordArray absolute alignedstack;
  alignedstack64: puint64_array absolute alignedstack;
  i: integer;
  Entries: integer;

  current_stackpos: ptruint;
  current_stack_value: ptruint;

  address: string;
  Value: string;
  secondary: string;
  v: t_variable_type;
  oldi: integer;

  originalesp: ptruint;
  offset: ptrint;
  offsetstring: string;
  pref: char;
begin
  if processhandler.system_architecture = arch_x86 then
  begin
    if processhandler.is64bit then
      pref := 'r'
    else
      pref := 'e';

    originalesp := esp;
    i := esp mod processhandler.pointersize;
    if i > 0 then
    begin

      alignedstack := stack + (processhandler.pointersize - i);
      Dec(sizeinbytes, processhandler.pointersize - i);
      Inc(esp, i);
    end
    else
      alignedstack := stack;

    Dec(sizeinbytes, sizeinbytes mod processhandler.pointersize);

    Entries := sizeinbytes div processhandler.pointersize;

    i := 0;
    while i < entries do
    begin
      oldi := i;

      if referenceaddress = 0 then
        offsetstring := '(' + pref + 'sp+' + inttohex(esp - originalesp, 1) + ')'
      else
      begin
        offset := esp - referenceaddress;
        if offset < 0 then
          offsetstring := '(' + referencename + '-' + inttohex(-offset, 1) + ')'
        else
          offsetstring := '(' + referencename + '+' + inttohex(offset, 1) + ')';
      end;

      address := inttohex(esp, 8) + ' ' + offsetstring;

      if processhandler.is64bit then
      begin
        current_stackpos := ptruint(@alignedstack64[i]);
        Value := inttohex(alignedstack64[i], 16);
        current_stack_value := ptruint(alignedstack64[i]);
      end
      else
      begin
        current_stackpos := ptruint(@alignedstack32[i]);
        Value := inttohex(alignedstack32[i], 8);
        current_stack_value := ptruint(alignedstack32[i]);
      end;

      v := vt_dword;

      if showmodulesonly then
      begin
        if symhandler.in_module(current_stack_value) and
          ((not nosystemmodules) or (not symhandler.in_system_module(current_stack_value))) then
          v := vtPointer
        else
        begin
          Inc(i);
          Inc(esp, (i - oldi) * processhandler.pointersize);
          continue;
        end;
      end
      else
        v := find_type_of_data(esp, pointer(current_stackpos), sizeinbytes -
          (i * processhandler.pointersize));

      if v in [vt_byte..vtQword] then
      begin

        if processhandler.is64bit then
          v := vtQword
        else
          v := vt_dword;
      end;

      secondary := DataToString(@current_stack_value, processhandler.pointersize, v);

      Inc(i);

      trace.AddObject(address + ' - ' + Value + ' - ' + secondary, pointer(esp));
      if (maxdepth > 0) and (trace.Count >= maxdepth) then exit;

      Inc(esp, (i - oldi) * processhandler.pointersize);

    end;
  end;
end;

end.
