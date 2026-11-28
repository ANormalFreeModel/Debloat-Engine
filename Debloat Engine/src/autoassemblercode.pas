
unit autoassemblercode;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SymbolListHandler, tcclib;

type
  t_auto_assembler_code_pass2_data = record

    cdata: record
      cscript: TStringList;
      address: ptruint;
      bytesize: integer;
      usesxmm: boolean;
      references: array of record
        Name: string;
        address: ptruint;
        end;

      symbols: array of record
        Name: string;
        altname: string;
        address: ptruint;
        end;

      linklist: array of record
        Name: string;
        fromname: string;
        end;

      targetself: boolean;

      symbol_prefix: string;
      no_debug: boolean;
      source_code_info: t_source_code_info;
      {$ifdef windows}
      kernelAlloc: boolean;
{$endif}
      end;
  end;

procedure auto_assembler_code_pass1(script: TStrings;
  out data_for_pass2: t_auto_assembler_code_pass2_data; syntaxcheckonly: boolean;
  targetself: boolean);
procedure auto_assembler_code_pass2(var data_for_pass2: t_auto_assembler_code_pass2_data;
  symbollist: t_symbol_list_handler);

implementation

uses {$ifdef windows}windows,{$endif}{$ifdef darwin}macport,macportdefines,math,{$endif}
  ProcessHandlerUnit, symbolhandler, luahandler, lua, lauxlib, lualib, StrUtils,
  Clipbrd, Dialogs, lua_server, Assemblerunit, NewKernelHandler, DBK32functions,
  StringHashList, globals, networkInterfaceApi, DebuggerInterfaceAPIWrapper,
  GDBServerDebuggerInterface;

type
  taa_code_type = (ct_lua, ctC);

  t_lua_code_parameter = record
    varname: string;
    contextitem: integer;

  end;

  t_lua_code_params = array of t_lua_code_parameter;

var
  tcclibimportlist: TStringHashList;

procedure parse_lua_code_parameters(s: string; var output: t_lua_code_params);
var
  i: integer;
  r, r2, r3: TStringArray;

  varname, regname: string;
  so: TStringSplitOptions;
  o: t_lua_code_parameter;
  xmmnr: integer;
  subnr: integer;
  st: string;
begin
  setlength(output, 0);

  r := s.Split(' ');
  for i := 0 to length(r) - 1 do
  begin
    FillByte(o, sizeof(o), 0);

    r2 := r[i].Split('=');

    if length(r2) <> 2 then
      continue;

    varname := r2[0];
    regname := uppercase(r2[1]);

    o.varname := varname;

    case regname of
      'EAX', 'RAX': o.contextitem := 0;
      'EBX', 'RBX': o.contextitem := 1;
      'ECX', 'RCX': o.contextitem := 2;
      'EDX', 'RDX': o.contextitem := 3;
      'ESI', 'RSI': o.contextitem := 4;
      'EDI', 'RDI': o.contextitem := 5;
      'ESP', 'RSP': o.contextitem := 6;
      'EBP', 'RBP': o.contextitem := 7;
      'R8': o.contextItem := 8;
      'R9': o.contextItem := 9;
      'R10': o.contextItem := 10;
      'R11': o.contextItem := 11;
      'R12': o.contextItem := 12;
      'R13': o.contextItem := 13;
      'R14': o.contextItem := 14;
      'R15': o.contextItem := 15;

      'EAXF', 'RAXF': o.contextitem := 16;
      'EBXF', 'RBXF': o.contextitem := 17;
      'ECXF', 'RCXF': o.contextitem := 18;
      'EDXF', 'RDXF': o.contextitem := 19;
      'ESIF', 'RSIF': o.contextitem := 20;
      'EDIF', 'RDIF': o.contextitem := 21;
      'EBPF', 'RBPF': o.contextitem := 22;
      'ESPF', 'RSPF': o.contextitem := 23;
      'R8F': o.contextItem := 24;
      'R9F': o.contextItem := 25;
      'R10F': o.contextItem := 26;
      'R11F': o.contextItem := 27;
      'R12F': o.contextItem := 28;
      'R13F': o.contextItem := 29;
      'R14F': o.contextItem := 30;
      'R15F': o.contextItem := 31;
      else
      begin

        if (length(regname) >= 4) and regname.StartsWith('XMM') then
        begin
          if not regname.Contains('.') then
          begin
            if regname[4] = '-' then
              xmmnr := StrToInt(regname.Substring(4))
            else
              xmmnr := StrToInt(regname.Substring(3));
            o.contextItem := 32 + xmmnr;
          end
          else
          begin
            r3 := regname.Split('.');
            if length(r3) <> 2 then
              raise Exception.Create('Invalid xmm register format (Invalid dot usage)');

            if regname[4] = '-' then
              xmmnr := StrToInt(r3[0].Substring(4))
            else
              xmmnr := StrToInt(r3[0].Substring(3));

            if (length(r3[1]) > 2) or (length(r3[1]) = 0) then
              raise Exception.Create('Invalid xmm register format');

            if (length(r3[1]) = 2) and (not (uppercase(r3[1])[2] in ['D', 'F'])) then
              Exception.Create('Invalid xmm register format (Not F or D)');

            subnr := StrToInt(r3[1][1]);

            if (length(r3[1]) = 2) and (uppercase(r3[1][2]) = 'D') then
              o.contextItem := 112 + xmmnr * 2 + subnr
            else
              o.contextItem := 48 + xmmnr * 4 + subnr;
          end;
        end;
      end;

    end;

    setlength(output, length(output) + 1);
    output[length(output) - 1] := o;
  end;
end;

function add_safe_call_stub(script: TStrings; functionname: string; targetself: boolean): string;
begin
  if functionname[1] = '[' then
    Result := 'ceinternal_autofree_safecallstub_for_' + copy(functionname, 2, length(functionname) - 2)
  else
    Result := 'ceinternal_autofree_safecallstub_for_' + functionname;

  script.add('');
  script.insert(0, 'alloc(' + Result + ',512)');

  script.add(Result + ':');
  if processhandler.is64Bit
  {$ifdef cpu64}
 or targetself
  {$endif}
  then
  begin
    script.add('pushfq //save flags');
    script.add('push rax');
    script.add('mov rax,rsp');
    script.add('and rsp,fffffffffffffff0   //align stack');

    script.add(
      'sub rsp,2a0 //allocate local space for scratchspace, the registers, and sse registers. And keep alignment');

    script.add('//store state');
    script.add('fxsave qword [rsp+20]');
    script.add('mov [rsp+220],rbx');
    script.add('mov [rsp+228],rcx');
    script.add('mov [rsp+230],rdx');
    script.add('mov [rsp+238],rsi');
    script.add('mov [rsp+240],rdi');
    script.add('mov [rsp+248],rax //rsp');
    script.add('mov [rsp+250],rbp');
    script.add('mov [rsp+258],r8');
    script.add('mov [rsp+260],r9');
    script.add('mov [rsp+268],r10');
    script.add('mov [rsp+270],r11');
    script.add('mov [rsp+278],r12');
    script.add('mov [rsp+280],r13');
    script.add('mov [rsp+288],r14');
    script.add('mov [rsp+290],r15');

    script.add('//[rsp+248]+0=original rax');
    script.add('//[rsp+248]+8=original flags');

    script.add('//call lua function');
    script.add('lea rcx,[rsp+20]  //pointer to the saved state  ([rcx+248-20]+0=rax   [rcx+248-20]+0=flags)');
    script.add('call ' + functionname);

    script.add('//restore registers (could have been changed by the function on purpose)');
    script.add('mov r15,[rsp+290]');
    script.add('mov r14,[rsp+288]');
    script.add('mov r13,[rsp+280]');
    script.add('mov r12,[rsp+278]');
    script.add('mov r11,[rsp+270]');
    script.add('mov r10,[rsp+268]');
    script.add('mov r9,[rsp+260]');
    script.add('mov r8,[rsp+258]');
    script.add('mov rbp,[rsp+250]');
    script.add('mov rdi,[rsp+240]');
    script.add('mov rsi,[rsp+238]');
    script.add('mov rdx,[rsp+230]');
    script.add('mov rcx,[rsp+228]');
    script.add('mov rbx,[rsp+220]');

    script.add('fxrstor qword [rsp+20]');

    script.add('mov rsp,[rsp+248] //restore rsp');
    script.add('pop rax');
    script.add('popfq');
    script.add('ret');

  end
  else
  begin
    script.add('pushfd //save flags');
    script.add('push eax');
    script.add('mov eax,esp');
    script.add('and esp,fffffff0   //align stack');
    script.add(
      'sub esp,220 //allocate local space for scratchspace, the registers, and sse registers. And keep alignment');

    script.add('//store state');
    script.add('fxsave [esp]');
    script.add('mov [esp+200],ebx');
    script.add('mov [esp+204],ecx');
    script.add('mov [esp+208],edx');
    script.add('mov [esp+20c],esi');
    script.add('mov [esp+210],edi');
    script.add('mov [esp+214],eax //rsp');
    script.add('mov [esp+218],ebp');

    script.add('//[esp+214]+0=original eax');
    script.add('//[esp+214]+4=original eflags');

    script.add('//call lua function');
    script.add('mov eax,esp');
    script.add('push eax');
    script.add('call ' + functionname);
    script.add('add esp,4');

    script.add('//restore registers (could have been changed by the function on purpose)');
    script.add('mov ebp,[esp+218]');
    script.add('mov edi,[rsp+210]');
    script.add('mov esi,[rsp+20c]');
    script.add('mov edx,[rsp+208]');
    script.add('mov ecx,[rsp+204]');
    script.add('mov ebx,[rsp+200]');

    script.add('fxrstor [rsp]');

    script.add('mov esp,[rsp+214] //restore rsp');
    script.add('pop eax');
    script.add('popfd');
    script.add('ret');
  end;
end;

procedure auto_assembler_c_code_pass2(var data_for_pass2: t_auto_assembler_code_pass2_data;
  symbollist: t_symbol_list_handler);
var
  secondarylist, errorlog: TStringList;
  i, j, k: integer;
  bytes: tmemorystream;

  jmpbytes, nopfiller: array of byte;

  a, newAddress: ptruint;
  syminfo, nextsyminfo: pce_symbol_info;
  bw: size_t;
  psize: integer;

  phandle: THandle;

  _tcc: TTCC;
  s, s2: string;

  tempsymbollist: TStringList;

  oldprotection: dword;
  tccregions: ttcc_region_list;

  writesuccess: boolean;
  writesuccess2: boolean;
  temps: string;
begin
  secondarylist := TStringList.Create;
  bytes := tmemorystream.Create;

  tempsymbollist := TStringList.Create;

  errorlog := TStringList.Create;
  tccregions := ttcc_region_list.Create;

  data_for_pass2.cdata.address := align(data_for_pass2.cdata.address, 16);

  try
    if data_for_pass2.cdata.targetself then
    begin
      _tcc := tccself;
      phandle := GetCurrentProcess;
      {$ifdef cpu64}
      psize:=8;
{$else}
      psize := 4;
      {$endif}
    end
    else
    begin
      phandle := processhandle;
      {$ifdef windows}
      if getConnection<>nil then
        _tcc:=tcc_linux
      else
{$endif}
      _tcc := tcc;

      psize := processhandler.pointersize;
    end;

    for i := 0 to length(data_for_pass2.cdata.references) - 1 do
      secondarylist.AddObject(data_for_pass2.cdata.references[i].Name,
        TObject(data_for_pass2.cdata.references[i].address));

    if not data_for_pass2.cdata.no_debug then
      data_for_pass2.cdata.source_code_info := t_source_code_info.Create;

    if _tcc.compileScript(data_for_pass2.cdata.cscript.Text, data_for_pass2.cdata.address,
      bytes, tempsymbollist, tccregions, data_for_pass2.cdata.source_code_info,
      errorlog, secondarylist, data_for_pass2.cdata.targetself) then
    begin
      if bytes.Size > data_for_pass2.cdata.bytesize then
      begin
        tccregions.Clear;

        {$ifdef windows}
        if data_for_pass2.cdata.kernelAlloc then
          newAddress:=ptruint(KernelAlloc(4*bytes.size))
        else
{$endif}
        begin
          if system_supports_writable_executable_memory then
            newAddress := ptruint(VirtualAllocEx(phandle, nil, 4 * bytes.size, mem_reserve or
              mem_commit, PAGE_EXECUTE_READWRITE))
          else
            newAddress := ptruint(VirtualAllocEx(phandle, nil, bytes.size, mem_reserve or
              mem_commit, PAGE_READWRITE));

        end;

        if newAddress <> 0 then
        begin
          data_for_pass2.cdata.address := newAddress;
          data_for_pass2.cdata.bytesize := 4 * bytes.size;

          tempsymbollist.Clear;
          bytes.Clear;
          secondarylist.Clear;
          errorlog.Clear;
          if not _tcc.compileScript(data_for_pass2.cdata.cscript.Text,
            data_for_pass2.cdata.address, bytes, tempsymbollist, tccregions,
            data_for_pass2.cdata.source_code_info, errorlog, secondarylist,
            data_for_pass2.cdata.targetself) then
          begin
            {$ifdef windows}
            if data_for_pass2.cdata.kernelAlloc then
              KernelFree(newAddress)
            else
{$endif}
            VirtualFreeEx(phandle, pointer(newAddress), 0, MEM_FREE);
            raise Exception.Create('3rd time failure of c-code');
          end;

          if bytes.Size > data_for_pass2.cdata.bytesize then
          begin
            {$ifdef windows}
            if data_for_pass2.cdata.kernelAlloc then
              KernelFree(newAddress)
            else
{$endif}
            VirtualFreeEx(phandle, pointer(newAddress), 0, MEM_FREE);

            raise Exception.Create('(Unexplained and unmitigated code growth)');
          end;
        end
        else
          raise Exception.Create('Failure allocating memory for the C-code');
      end;

      if not system_supports_writable_executable_memory then
        virtualprotectex(processhandle, pointer(data_for_pass2.cdata.address),
          bytes.size, PAGE_READWRITE, oldprotection);

      OutputDebugString('Writing c-code to ' + data_for_pass2.cdata.address.ToHexString +
        ' ( ' + bytes.size.ToString + ' bytes)');

      if (current_debugger_interface is tgdb_server_debugger_interface) and
        gdb_write_process_memory_code_only then
        writesuccess := tgdb_server_debugger_interface(current_debugger_interface).writeBytes(
          data_for_pass2.cdata.address, bytes.memory, bytes.size)
      else
        writesuccess := writeProcessMemory(phandle,
          pointer(data_for_pass2.cdata.address), bytes.memory, bytes.size, bw);

      {$ifdef darwin}
      if (writesuccess) then
      begin
        outputdebugstring('success. Wrote:');
        s:='';
        for i:=0 to bytes.size-1 do
        begin
          s:=s+pbyte(bytes.memory)[i].ToHexString(2)+' ';
        end;

        outputdebugstring(s);
      end;
{$endif}

      for i := 0 to length(data_for_pass2.cdata.linklist) - 1 do
      begin
        j := secondarylist.IndexOf(data_for_pass2.cdata.linklist[i].Name);
        if j = -1 then
        begin
          raise Exception.Create('Failure to link ' + data_for_pass2.cdata.linklist[i].fromname +
            ' due to missing reference');
        end;

        k := tempsymbollist.IndexOf(data_for_pass2.cdata.linklist[i].fromname);
        if k = -1 then
        begin
          raise Exception.Create('Failure to link ' + data_for_pass2.cdata.linklist[i].fromname +
            ' due to it missing in the c-code');
        end;

        a := ptruint(tempsymbollist.Objects[k]);
        if (current_debugger_interface is tgdb_server_debugger_interface) and
          gdb_write_process_memory_code_only then
          writesuccess2 := tgdb_server_debugger_interface(current_debugger_interface).writeBytes(
            data_for_pass2.cdata.references[j].address, @a, psize)
        else
          writesuccess2 := writeProcessMemory(phandle,
            pointer(data_for_pass2.cdata.references[j].address), @a, psize, bw);
      end;

      if not processhandler.is64Bit then
      begin
        for i := 0 to tempsymbollist.Count - 1 do
        begin
          if tempsymbollist[i].StartsWith('_') and
            (tempsymbollist[i][length(tempsymbollist[i])] in ['0'..'9']) and
            tempsymbollist[i].Contains('@') then
          begin
            j := tempsymbollist[i].IndexOf('@');
            temps := tempsymbollist[i].Substring(j + 1);
            if TryStrToInt(temps, k) then
            begin
              temps := tempsymbollist[i].Substring(1, j - 1);
              tempsymbollist.AddObject(temps, tempsymbollist.Objects[i]);
            end;
          end;
        end;
      end;

      for i := 0 to length(data_for_pass2.cdata.symbols) - 1 do
      begin
        j := tempsymbollist.IndexOf(data_for_pass2.cdata.symbols[i].Name);
        if j <> -1 then
          data_for_pass2.cdata.symbols[i].address := ptruint(tempsymbollist.Objects[j])
        else
        begin
          if data_for_pass2.cdata.symbol_prefix <> '' then
          begin
            s := data_for_pass2.cdata.symbols[i].Name;
            if s.StartsWith(data_for_pass2.cdata.symbol_prefix + '.') then
            begin
              s := copy(s, length(data_for_pass2.cdata.symbol_prefix) + 2);
              j := tempsymbollist.IndexOf(s);
              if j <> -1 then
                data_for_pass2.cdata.symbols[i].address := ptruint(tempsymbollist.Objects[j]);
            end;
          end;
        end;
      end;

      if symbollist <> nil then
      begin
        for i := 0 to tempsymbollist.Count - 1 do
        begin
          s := tempsymbollist[i];
          if s.StartsWith('ceinternal_autofree_cfunction') then continue;

          if data_for_pass2.cdata.symbol_prefix <> '' then
          begin
            symbollist.AddSymbol('', data_for_pass2.cdata.symbol_prefix + '.' + tempsymbollist[i],
              ptruint(tempsymbollist.Objects[i]), 1);
            symbollist.AddSymbol('', tempsymbollist[i], ptruint(tempsymbollist.Objects[i]), 1, True);
          end
          else
            symbollist.AddSymbol('', tempsymbollist[i], ptruint(tempsymbollist.Objects[i]), 1);
        end;
      end;

      if not system_supports_writable_executable_memory then
      begin
        for i := 0 to tccregions.Count - 1 do
          virtualprotectex(processhandle, pointer(tccregions[i].address),
            tccregions[i].size, tccregions[i].protection, oldprotection);
      end;

      if not writesuccess then
        raise Exception.Create('Failure writing the generated c-code to memory');

      if not writesuccess2 then
        raise Exception.Create('Failure writing referenced addresses');
    end
    else
    begin
      raise Exception.Create('ccode section compilation failed:' + errorlog.Text);
    end;

  finally
    FreeAndNil(errorlog);

    FreeAndNil(bytes);
    FreeAndNil(secondarylist);

    FreeAndNil(data_for_pass2.cdata.cscript);

    FreeAndNil(tempsymbollist);
    FreeAndNil(tccregions);
  end;
end;

procedure parse_c_block_specific_parameters(s: string;
  var data_for_pass2: t_auto_assembler_code_pass2_data);
var
  i, j: integer;
  params: array of string;
  us: string;
begin
  params := s.Split([' ', ',']);
  for i := 0 to length(params) - 1 do
  begin
    us := uppercase(params[i]);
    {$ifdef windows}
    if (us='KALLOC') or (us='KERNELMODE') or (us='KERNEL') then
      data_for_pass2.cdata.kernelAlloc:=true;
{$endif}

    if (us = 'NODEBUG') then
      data_for_pass2.cdata.no_debug := True;

    if copy(us, 1, 7) = 'PREFIX=' then
      data_for_pass2.cdata.symbol_prefix := copy(params[i], 8);
  end;

end;

procedure auto_assembler_c_block_pass1(Script: TStrings; var i: integer;
  var data_for_pass2: t_auto_assembler_code_pass2_data);
var
  s: string;
begin
  if data_for_pass2.cdata.cscript = nil then
    data_for_pass2.cdata.cscript := TStringList.Create;

  data_for_pass2.cdata.cscript.add('//{$C} block at line ' + ptruint(script.Objects[i]).ToString);
  ;

  s := trim(script[i]);
  s := copy(s, 5, length(s) - 5);
  parse_c_block_specific_parameters(s, data_for_pass2);

  script.Delete(i);
  while i < script.Count - 1 do
  begin
    if uppercase(script[i]) = '{$ASM}' then
    begin
      script.Delete(i);
      data_for_pass2.cdata.cscript.add('');
      exit;
    end;

    data_for_pass2.cdata.cscript.AddObject(script[i], script.Objects[i]);
    script.Delete(i);
  end;
end;

procedure auto_assembler_c_code_pass1(script: TStrings; parameters: t_lua_code_params;
  var i: integer; var data_for_pass2: t_auto_assembler_code_pass2_data;
  syntaxcheckonly: boolean; targetself: boolean);
var
  j, k: integer;
  tst: ptruint;
  s: string;
  endpos, scriptstart, scriptend: integer;
  scriptstartlinenr: integer;

  stubcounter: integer = 0;

  cscript, imports, errorlog: TStringList;
  functionname: string;

  refnr: integer;

  uses_xmm_type: boolean = False;

  ms: TMemorystream;
  bytesizeneeded: integer;
begin

  s := trim(script[i]);
  s := copy(s, 9, length(s) - 9);
  parse_c_block_specific_parameters(s, data_for_pass2);

  if data_for_pass2.cdata.cscript = nil then
    data_for_pass2.cdata.cscript := TStringList.Create;

  scriptstartlinenr := ptruint(script.Objects[i]);

  scriptstart := i;
  j := i + 1;
  while j < script.Count - 1 do
  begin
    if uppercase(script[j]) = '{$ASM}' then
      break;

    Inc(j);
  end;
  scriptend := j;

  cscript := data_for_pass2.cdata.cscript;
  functionname := 'ceinternal_autofree_cfunction_at_line' + IntToStr(
    ptruint(script.objects[scriptstart]));
  cscript.add('void ' + functionname + '(void *parameters)');
  cscript.add('{');
  cscript.add('  //get the values from the parameter pointer');

  if processhandler.is64Bit
  {$ifdef cpu64}
or targetself
  {$endif}
  then
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      case parameters[j].contextitem of
        0: s := 'unsigned long long ' + parameters[j].varname +
            '=*(unsigned long long *)*(unsigned long long *)((unsigned long long)parameters+0x228);';
        1..5, 7..15: s := 'unsigned long long ' + parameters[j].varname +
            '=*(unsigned long long*)((unsigned long long)parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 8, 1) + ');';
        6: s := 'unsigned long long ' + parameters[j].varname +
            '=*(unsigned long long*)((unsigned long long)parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 8, 1) + ')+24;';
        16: s := 'float ' + parameters[j].varname + '=*(float *)((unsigned long long)parameters+0x228);';
        17..31: s := 'float ' + parameters[j].varname + '=*(float *)((unsigned long long)parameters+0x' +
            inttohex($200 + (parameters[j].contextitem - 1 - 16) * 8, 1) + ');';
        32..47:
        begin
          uses_xmm_type := True;
          s := 'xmmreg ' + parameters[j].varname + '=*(pxmmreg)((unsigned long long)parameters+0x' +
            inttohex($a0 + (parameters[j].contextitem - 32) * 16, 1) + ');';
        end;
        48..111: s := 'float ' + parameters[j].varname + '=*(float *)((unsigned long long)parameters+0x' +
            inttohex($a0 + (parameters[j].contextitem - 48) * 4, 1) + ');';
        112..143: s := 'double ' + parameters[j].varname +
            '=*(double *)((unsigned long long)parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 112) * 8, 1) + ');';
      end;
      cscript.add('  ' + s);
    end;
  end
  else
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      case parameters[j].contextitem of
        0: s := 'unsigned long ' + parameters[j].varname +
            '=*(unsigned long *)*(unsigned long *)((unsigned long)parameters+0x214);';
        1..5, 7: s := 'unsigned long ' + parameters[j].varname +
            '=*(unsigned long*)((unsigned long)parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 4, 1) + ');';
        6: s := 'unsigned long ' + parameters[j].varname +
            '=*(unsigned long*)((unsigned long)parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 4, 1) + ')+12;';
        16: s := 'float ' + parameters[j].varname + '=*(float *)((unsigned long)parameters+0x214);';
        17..23: s := 'float ' + parameters[j].varname + '=*(float *)((unsigned long)parameters+0x' +
            inttohex($200 + (parameters[j].contextitem - 1 - 16) * 4, 1) + ');';
        32..39:
        begin
          uses_xmm_type := True;
          s := 'xmmreg ' + parameters[j].varname + '=*(pxmmreg)((unsigned long)parameters+0x' +
            inttohex($a0 + (parameters[j].contextitem - 32) * 16, 1) + ');';
        end;
        48..79: s := 'float ' + parameters[j].varname + '=*(float *)((unsigned long)parameters+0x' +
            inttohex($a0 + (parameters[j].contextitem - 48) * 4, 1) + ');';
        112..127: s := 'double ' + parameters[j].varname + '=*(double *)((unsigned long)parameters+0x' +
            inttohex($a0 + (parameters[j].contextitem - 112) * 8, 1) + ');';
      end;
      cscript.add('  ' + s);
    end;
  end;

  cscript.add('  //start of user script');
  for j := scriptstart + 1 to scriptend - 1 do
  begin
    tst := ptruint(script.objects[j]);
    cscript.AddObject(script[j], TObject(tst));
  end;
  cscript.add(';  //end of user script');

  cscript.add('  //Write back values');

  if processhandler.is64Bit
  {$ifdef cpu64}
or targetself
  {$endif}
  then
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      s := '';

      case parameters[j].contextitem of
        0: s := '*(unsigned long long *)*(unsigned long long *)((unsigned long long)parameters+0x228)='
            +
            parameters[j].varname + ';';
        1..5, 7..15: s := '*(unsigned long long*)((unsigned long long)parameters+0x' +
            inttohex($200 + (parameters[j].contextitem - 1) * 8, 1) + ')=' + parameters[j].varname + ';';
        6: s := '';
        16: s := '*(float *)((unsigned long long)parameters+0x228)=' + parameters[j].varname + ';';
        17..31: s := '*(float *)((unsigned long long)parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1 - 16) * 8, 1) + ')=' + parameters[j].varname + ';';
        32..47:
        begin
          uses_xmm_type := True;
          s := '*(pxmmreg)((unsigned long long)parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 32) * 16, 1) + ')=' + parameters[j].varname + ';';
        end;
        48..111: s := '*(float *)((unsigned long long)parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 48) * 4, 1) + ')=' + parameters[j].varname + ';';
        112..143: s := '*(double *)((unsigned long long)parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 112) * 8, 1) + ')=' + parameters[j].varname + ';';
      end;
      if s <> '' then
        cscript.add('  ' + s);

    end;
  end
  else
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      s := '';

      case parameters[j].contextitem of
        0: s := '*(unsigned long *)*(unsigned long *)((unsigned long)parameters+0x214)=' +
            parameters[j].varname + ';';
        1..5, 7: s := '*(unsigned long*)((unsigned long)parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 4, 1) + ')=' + parameters[j].varname + ';';
        6: s := '';
        16: s := '*(float *)((unsigned long)parameters+0x214)=' + parameters[j].varname + ';';
        17..23: s := '*(float *)((unsigned long)parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1 - 16) * 4, 1) + ')=' + parameters[j].varname + ';';
        32..39:
        begin
          uses_xmm_type := True;
          s := '*(pxmmreg)((unsigned long)parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 32) * 16, 1) + ')=' + parameters[j].varname + ';';
        end;
        48..79: s := '*(float *)((unsigned long)parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 48) * 4, 1) + ')=' + parameters[j].varname + ';';
        112..127: s := '*(double *)((unsigned long)parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 112) * 8, 1) + ')=' + parameters[j].varname + ';';
      end;
      if s <> '' then
        cscript.add('  ' + s);

    end;
  end;

  cscript.add('}');

  if processhandler.is64Bit
  {$ifdef cpu64}
 or targetself
  {$endif}
  then
    script.insert(0,
      {$ifdef windows}
ifthen(data_for_pass2.cdata.kernelAlloc,'k','')+
      {$endif}
      'alloc(' + functionname + '_address,8)')
  else
    script.insert(0,
      {$ifdef windows}
ifthen(data_for_pass2.cdata.kernelAlloc,'k','')+
      {$endif}
      'alloc(' + functionname + '_address,4)');

  Inc(scriptstart, 1);
  Inc(scriptend, 1);

  s := add_safe_call_stub(script, '[' + functionname + '_address]', targetself);
  Inc(scriptstart, 1);
  Inc(scriptend, 1);

  for j := scriptend downto scriptstart + 1 do
    script.Delete(j);

  script[scriptstart] := 'call ' + s;

  j := length(data_for_pass2.cdata.linklist);
  setlength(data_for_pass2.cdata.linklist, j + 1);
  data_for_pass2.cdata.linklist[j].Name := functionname + '_address';
  data_for_pass2.cdata.linklist[j].fromname := functionname;
  data_for_pass2.cdata.usesxmm := uses_xmm_type;
end;

procedure auto_assembler_lua_code_pass(script: TStrings; parameters: t_lua_code_params;
  var i: integer; syntaxcheckonly: boolean);
var
  j, k: integer;
  s: string;
  endpos, scriptstart, scriptend: integer;
  luascript: TStringList;

  linenr: integer;
  refnr: integer;

  has_added_lua_server_code: boolean = False;
  has_added_asm_statement: boolean = False;
begin
  linenr := ptruint(script.Objects[i]);
  scriptstart := i;

  j := i + 1;
  while j < script.Count do
  begin
    if uppercase(script[j]) = '{$ASM}' then
      break;

    Inc(j);
  end;

  scriptend := j;

  luascript := TStringList.Create;
  for j := i + 1 to scriptend - 1 do
    luascript.add(script[j]);

  if luaL_loadstring(lua_vm, PChar(luascript.Text)) = 0 then
    lua_pop(lua_vm, 1)
  else
  begin
    s := lua_tostring(lua_vm, -1);
    lua_pop(lua_vm, 1);

    raise Exception.Create('Invalid lua code in {$LUACODE} block at line ' +
      IntToStr(linenr) + ' :' + s);
  end;

  luascript.insert(0, 'return createRef(function(parameters)');

  if processhandler.is64bit then
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      s := 'local ' + parameters[j].varname + '=';

      case parameters[j].contextitem of
        0: s := s + 'readPointer(readPointer(parameters+0x228))';
        1..5, 7..15: s := s + 'readPointer(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 8, 1) + ')';
        6: s := s + 'readPointer(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 8, 1) + '+24)';
        16: s := s + 'readFloat(readPointer(parameters+0x228))';
        17..31: s := s + 'readFloat(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 17) * 8, 1) + ')';
        32..47: s := s + 'readBytes(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 32) * 16, 1) + ',16,true)';
        48..111: s := s + 'readFloat(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 48) * 4, 1) + ')';
        112..143: s := s + 'readDouble(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 112) * 8, 1) + ')';
      end;

      luascript.insert(j + 1, s);
    end;

  end
  else
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      s := 'local ' + parameters[j].varname + '=';
      case parameters[j].contextitem of
        0: s := s + 'readPointer(readPointer(parameters+0x214))';
        1..5, 7: s := s + 'readPointer(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 4, 1) + ')';
        6: s := s + 'readPointer(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 8, 1) + '+12)';
        16: s := s + 'readFloat(readPointer(parameters+0x214))';
        17..23: s := s + 'readFloat(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 17) * 4, 1) + ')';
        32..39: s := s + 'readBytes(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 32) * 16, 1) + ',16,true)';
        48..79: s := s + 'readFloat(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 48) * 4, 1) + ')';
        112..127: s := s + 'readDouble(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 112) * 8, 1) + ')';
      end;
      luascript.insert(j + 1, s);
    end;

  end;

  if processhandler.is64bit then
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      case parameters[j].contextitem of
        0: s := 'writePointer(readPointer(parameters+0x228),' + parameters[j].varname + ')';
        1..5, 7..15: s := 'writePointer(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 8, 1) + ',' + parameters[j].varname + ')';
        6: s := '';
        16: s := 'writeFloat(readPointer(parameters+0x228),' + parameters[j].varname + ')';
        17..31: s := 'writeFloat(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 17) * 8, 1) + ',' + parameters[j].varname + ')';
        32..47: s := 'writeBytes(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 32) * 16, 1) + ',' + parameters[j].varname + ')';
        48..111: s := 'writeFloat(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 48) * 4, 1) + ',' + parameters[j].varname + ')';
        112..143: s := 'writeDouble(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 112) * 8, 1) + ',' + parameters[j].varname + ')';
        else
          s := '';
      end;

      luascript.add(s);

    end;

  end
  else
  begin
    for j := 0 to length(parameters) - 1 do
    begin
      case parameters[j].contextitem of
        0: s := 'writePointer(readPointer(parameters+0x214),' + parameters[j].varname + ')';
        1..5, 7: s := 'writePointer(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 1) * 4, 1) + ',' + parameters[j].varname + ')';
        6: s := '';
        16: s := 'writeFloat(readPointer(parameters+0x214),' + parameters[j].varname + ')';
        17..23: s := 'writeFloat(parameters+0x' + inttohex($200 +
            (parameters[j].contextitem - 17) * 4, 1) + ',' + parameters[j].varname + ')';
        32..39: s := 'writeBytes(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 32) * 16, 1) + ',' + parameters[j].varname + ')';
        48..79: s := 'writeFloat(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 48) * 4, 1) + ',' + parameters[j].varname + ')';
        112..127: s := 'writeDouble(parameters+0x' + inttohex($a0 +
            (parameters[j].contextitem - 112) * 8, 1) + ',' + parameters[j].varname + ')';
      end;

      luascript.add(s);

    end;
  end;

  luascript.add('return end)');

  if lua_dostring(lua_vm, PChar(luascript.Text)) = 0 then
  begin
    refnr := lua_tointeger(lua_vm, -1);
    lua_pop(lua_vm, 1);

    if syntaxcheckonly then
      lua_unref(lua_vm, refnr);
  end
  else
  begin
    s := lua_tostring(lua_vm, -1);
    lua_pop(lua_vm, 1);
    raise Exception.Create('Invalid lua code in internal {$LUACODE} block at line ' +
      IntToStr(linenr) + ' :' + s);
  end;

  script.insert(0, 'alloc(ceinternal_autofree_luacallstub_at' + IntToStr(linenr) + ',64)');

  Inc(scriptstart, 1);
  Inc(scriptend, 1);

  script.add('ceinternal_autofree_luacallstub_at' + IntToStr(linenr) + ':');

  if processhandler.is64Bit then
  begin
    script.add('sub rsp,28');
    script.add('mov [rsp+20],rcx');

    script.add('mov ecx,' + inttohex(refnr, 1));
    script.add('mov edx,1');
    script.add('lea r8,[rsp+20]');
    script.add('mov r9,1');
    script.add('call CELUA_ExecuteFunctionByReference');
    script.add('add rsp,28');
    script.add('ret');
  end
  else
  begin
    script.add('lea eax,[esp+4]');
    script.add('push 1');
    script.add('push eax');
    script.add('push 1');
    script.add('push ' + inttohex(refnr, 1));
    script.add('call CELUA_ExecuteFunctionByReference');
    script.add('ret');
  end;

  s := add_safe_call_stub(script, 'ceinternal_autofree_luacallstub_at' + IntToStr(linenr), False);
  Inc(scriptstart, 1);
  Inc(scriptend, 1);

  for j := scriptend downto scriptstart + 1 do
  begin
    script.Delete(j);
  end;

  script[scriptstart] := 'call ' + s;

end;

procedure auto_assembler_code_pass2(var data_for_pass2: t_auto_assembler_code_pass2_data;
  symbollist: t_symbol_list_handler);
begin
  auto_assembler_c_code_pass2(data_for_pass2, symbollist);

end;

procedure auto_assembler_code_pass1(script: TStrings;
  out data_for_pass2: t_auto_assembler_code_pass2_data; syntaxcheckonly: boolean;
  targetself: boolean);
var
  i, j, k, r: integer;
  endpos: integer;
  uppercaseline: string;
  s, linenrstring: string;
  parameterstring: string;
  linenr: integer;
  lnstart: integer;
  parameters: t_lua_code_params;
  has_added_lua_server_code: boolean = False;
  _tcc: TTCC;

  symbols, imports, errorlog: TStringList;
  ms: TMemorystream;
  bytesizeneeded: integer;
  symbolerror: boolean;

  temps: string;
begin
  if tcclibimportlist = nil then
  begin
    tcclibimportlist := TStringHashList.Create(True);
    tcclibimportlist.Add('__divdi3');
    tcclibimportlist.Add('__moddi3');
    tcclibimportlist.Add('__udivdi3');
    tcclibimportlist.Add('__umoddi3');
    tcclibimportlist.Add('__ashrdi3');
    tcclibimportlist.Add('__lshrdi3');
    tcclibimportlist.Add('__ashldi3');
    tcclibimportlist.Add('__floatundisf');
    tcclibimportlist.Add('__floatundidf');
    tcclibimportlist.Add('__floatundixf');
    tcclibimportlist.Add('__fixunssfdi');
    tcclibimportlist.Add('__fixsfdi');
    tcclibimportlist.Add('__fixunsdfdi');
    tcclibimportlist.Add('__fixdfdi');
    tcclibimportlist.Add('__fixunsxfdi');
    tcclibimportlist.Add('__fixxfdi');
  end;

  data_for_pass2.cdata.cscript := nil;
  data_for_pass2.cdata.address := 0;
  data_for_pass2.cdata.bytesize := 0;
  data_for_pass2.cdata.usesxmm := False;
  data_for_pass2.cdata.symbols := [];
  data_for_pass2.cdata.linklist := [];
  data_for_pass2.cdata.references := [];
  data_for_pass2.cdata.targetself := False;
  data_for_pass2.cdata.symbol_prefix := '';
  data_for_pass2.cdata.no_debug := False;
  data_for_pass2.cdata.source_code_info := nil;
  {$ifdef windows}
  data_for_pass2.cdata.kernelAlloc:=false;
{$endif}

  try
    i := 0;
    while i < script.Count do
    begin
      s := script[i];
      if (length(s) >= 4) and (s[1] = '{') and (s[2] = '$') and (s[3] in ['l', 'L', 'c', 'C']) then
      begin
        if (s[4] in ['u', 'U', 'c', 'C', '}', ' ']) then
        begin
          endpos := pos('}', s);
          if endpos = -1 then
            raise Exception.Create('Invalid command line at ' + IntToStr(
              ptrUint(script.Objects[i])) + ' (' + script[i] + ')');

          uppercaseline := uppercase(s);

          {$ifdef windows}
          if copy(uppercaseline,1,9)='{$LUACODE' then
          begin
            if targetself or (processid=GetCurrentProcessId) then
              raise exception.create('{$LUACODE} blocks can not be used inside CE');

            parameterstring:=copy(s,11,endpos-11);
            setlength(parameters,0);
            parse_lua_code_parameters(parameterstring, parameters);

            if not luaserver_exists('CELUASERVER'+inttostr(getcurrentprocessid)) then
              t_lua_server.create('CELUASERVER'+inttostr(getcurrentprocessid));

            symhandler.get_address_from_name('CELUA_ServerName',false,symbolerror);

            if symbolerror then
            begin
              if processhandler.is64Bit then
                script.insert(0,'loadlibrary(luaclient-x86_64.dll)')
              else
                script.insert(0,'loadlibrary(luaclient-i386.dll)');

              inc(i,1);
            end;

            script.insert(1,'CELUA_ServerName:');
            script.insert(2,'db ''CELUASERVER'+inttostr(getcurrentprocessid)+''',0');
            inc(i,2);

            has_added_lua_server_code:=true;

            auto_assembler_lua_code_pass(script, parameters, i, syntaxcheckonly)
          end
          else
{$endif}
          if copy(uppercaseline, 1, 3) = '{$C' then
          begin
            if uppercaseline[4] in ['}', ' '] then
            begin
              auto_assembler_c_block_pass1(script, i, data_for_pass2);
            end
            else
            if copy(uppercaseline, 1, 7) = '{$CCODE' then
            begin
              parameterstring := copy(s, 9, endpos - 9);
              setlength(parameters, 0);
              parse_lua_code_parameters(parameterstring, parameters);
              auto_assembler_c_code_pass1(script, parameters, i, data_for_pass2,
                syntaxcheckonly, targetself);
            end;
          end;
        end;
      end;

      Inc(i);
    end;

    if data_for_pass2.cdata.cscript <> nil then
    begin
      if data_for_pass2.cdata.usesxmm then
      begin
        data_for_pass2.cdata.cscript.insert(0, 'typedef struct {');
        data_for_pass2.cdata.cscript.insert(1, '  union{');
        data_for_pass2.cdata.cscript.insert(2, '    struct{');
        data_for_pass2.cdata.cscript.insert(3, '        float f0;');
        data_for_pass2.cdata.cscript.insert(4, '        float f1;');
        data_for_pass2.cdata.cscript.insert(5, '        float f2;');
        data_for_pass2.cdata.cscript.insert(6, '        float f3;');
        data_for_pass2.cdata.cscript.insert(7, '    };');
        data_for_pass2.cdata.cscript.insert(8, '    struct{');
        data_for_pass2.cdata.cscript.insert(9, '        double d0;');
        data_for_pass2.cdata.cscript.insert(10, '        double d1;');
        data_for_pass2.cdata.cscript.insert(11, '    };');
        data_for_pass2.cdata.cscript.insert(12, '    float fa[4];');
        data_for_pass2.cdata.cscript.insert(13, '    double da[2];');
        data_for_pass2.cdata.cscript.insert(14, '  };');
        data_for_pass2.cdata.cscript.insert(15, '} xmmreg, *pxmmreg;');
      end;

      if targetself then
        _tcc := tccself
      else
      begin
        {$ifdef windows}
        if getConnection<>nil then
          _tcc:=tcc_linux
        else
{$endif}
        _tcc := tcc;
      end;

      ms := TMemoryStream.Create;
      errorlog := TStringList.Create;
      imports := TStringList.Create;
      symbols := TStringList.Create;

      try
        bytesizeneeded := 0;
        if not _tcc.testcompile_script(data_for_pass2.cdata.cscript.Text,
          bytesizeneeded, imports, symbols, nil, errorlog) then
        begin
          for i := 0 to errorlog.Count - 1 do
          begin
            s := errorlog[i];
            if s.StartsWith('<string') then
            begin

              linenrstring := '';
              lnstart := pos('>:', s) + 2;

              for j := lnstart to length(s) do
              begin
                if not (s[j] in ['0'..'9']) then
                begin
                  if j > lnstart then
                  begin
                    linenrstring := copy(s, lnstart, j - lnstart);
                    linenr := StrToInt(linenrstring);
                    if (linenr >= 0) and (linenr < data_for_pass2.cdata.cscript.Count) then
                    begin
                      linenr := integer(ptruint(data_for_pass2.cdata.cscript.objects[linenr - 1]));
                      s := 'Error at line ' + linenr.ToString + ' ' + Copy(s, j);
                    end;

                    errorlog[i] := s;
                  end;
                  break;
                end;
              end;
            end;
          end;

          raise Exception.Create('C Error :' + errorlog.Text);
        end;

        data_for_pass2.cdata.bytesize := max(32, align(ptruint(bytesizeneeded * 2), 16));
        data_for_pass2.cdata.targetself := targetself;
        setlength(data_for_pass2.cdata.references, imports.Count + length(
          data_for_pass2.cdata.linklist));

        for i := 0 to imports.Count - 1 do
        begin
          if (length(imports[i]) = 9) and (imports[i][1] = '_') and
            ((imports[i] = '__mzerosf') or (imports[i] = '__mzerodf')) then
          begin
            if imports[i][8] = 's' then
              data_for_pass2.cdata.cscript.Insert(0, 'float __mzerosf=-0.0f; //Autogenerated');
            if imports[i][8] = 'd' then
              data_for_pass2.cdata.cscript.Insert(0, 'double __mzerodf=-0.0f; //Autogenerated');

          end
          else
          begin
            if tcclibimportlist.Find(imports[i]) <> -1 then
            begin
              symhandler.get_address_from_name('__floatundidf', False, symbolerror);
              if symbolerror then
              begin
                j := lua_gettop(lua_vm);
                lua_getglobal(lua_vm, 'compileTCCLib');
                r := lua_pcall(lua_vm, 0, 0, 0);
                lua_settop(lua_vm, j);

                symhandler.get_address_from_name('__floatundidf', False, symbolerror);
                if symbolerror then
                  raise Exception.Create(
                    'This code requires the TCC Library, but it failed to compile');
              end;
            end;
          end;

          data_for_pass2.cdata.references[i].Name := imports[i];
        end;

        for i := imports.Count to imports.Count + length(data_for_pass2.cdata.linklist) - 1 do
          data_for_pass2.cdata.references[i].Name :=
            data_for_pass2.cdata.linklist[i - imports.Count].Name;

        if not processhandler.is64Bit then
        begin
          for i := 0 to symbols.Count - 1 do
          begin
            if symbols[i].StartsWith('_') and
              (symbols[i][length(symbols[i])] in ['0'..'9']) and
              symbols[i].Contains('@') then
            begin
              j := symbols[i].IndexOf('@');
              temps := symbols[i].Substring(j + 1);
              if TryStrToInt(temps, k) then
              begin
                temps := symbols[i].Substring(1, j - 1);
                symbols.Add(temps);
              end;
            end;
          end;
        end;

        if data_for_pass2.cdata.symbol_prefix <> '' then
        begin
          setlength(data_for_pass2.cdata.symbols, symbols.Count * 2);
          for i := 0 to symbols.Count - 1 do
          begin
            data_for_pass2.cdata.symbols[i * 2].Name := symbols[i shr 1];
            data_for_pass2.cdata.symbols[i * 2].address := 0;
            data_for_pass2.cdata.symbols[i * 2 + 1].Name :=
              data_for_pass2.cdata.symbol_prefix + '.' + symbols[i];
            data_for_pass2.cdata.symbols[i * 2 + 1].address := 0;
          end;
        end
        else
        begin
          setlength(data_for_pass2.cdata.symbols, symbols.Count);
          for i := 0 to symbols.Count - 1 do
          begin
            data_for_pass2.cdata.symbols[i].Name := symbols[i];
            data_for_pass2.cdata.symbols[i].address := 0;
          end;
        end;

      finally
        ms.Free;
        imports.Free;
        errorlog.Free;
        symbols.Free;
      end;

      script.insert(0, 'alloc(ceinternal_autofree_ccode,' +
        data_for_pass2.cdata.bytesize.ToString + ')');
    end;

  except
    if data_for_pass2.cdata.cscript <> nil then
      FreeAndNil(data_for_pass2.cdata.cscript);

    raise;
  end;
end;

end.
