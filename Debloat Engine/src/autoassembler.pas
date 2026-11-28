
unit autoassembler;

{$MODE Delphi}

interface

{$ifdef jni}
uses unixporthelper, Assemblerunit, classes, symbolhandler, sysutils,
     NewKernelHandler, ProcessHandlerUnit, commonTypeDefs;
{$else}

uses
   {$ifdef darwin}
   macport, math,
   {$endif}
   {$ifdef windows}
   jwawindows, windows,
   {$endif}
   Assemblerunit, classes, LCLIntf, symbolhandler, symbolhandlerstructs,
   sysutils, dialogs, controls, CEFuncProc, NewKernelHandler , plugin,
   ProcessHandlerUnit, lua, lualib, lauxlib, LuaClass, commonTypeDefs, OpenSave,
   SymbolListHandler, tcclib,
   betterControls;

{$endif}

type
  t_disable_info = class
  private
  public
    allocs: tce_alloc_array;
    exceptions:tce_exception_list_array;
    registeredsymbols: tstringlist;
    ccodesymbols: t_symbol_list_handler;
    source_code_info: t_source_code_info;
    donotfreeccodedata: boolean;

    allsymbols: tstringlist;

    constructor create;
    destructor destroy; override;
  end;

  t_memory_record = pointer;

function getenableanddisablepos(code:tstrings;var enablepos, disablepos: integer): boolean;
procedure get_enable_or_disable_script(code: TStrings; newscript: tstrings; enablescript: boolean);
function auto_assemble(code: tstrings;popupmessages: boolean):boolean; overload;
function auto_assemble(code: Tstrings; popupmessages, enable, syntaxcheckonly, targetself: boolean; disableinfo: t_disable_info = nil; memrec: t_memory_record = nil): boolean; overload;

type t_auto_assembler_prologue = procedure(code: TStrings; syntaxcheckonly: boolean) of object;
type t_auto_assembler_callback = function(parameters: string; syntaxcheckonly: boolean): string of object;
type t_registered_auto_assembler_command = class
  command: string;
  callback: t_auto_assembler_callback;
end;

type e_auto_assembler = class(exception);

procedure register_auto_assembler_command(command: string; callback: t_auto_assembler_callback);
procedure unregister_auto_assembler_command(command: string);
function register_auto_assembler_prologue(m: t_auto_assembler_prologue; post_aobscan: boolean = false): integer;
procedure unregister_auto_assembler_prologue(id: integer);

var oldaamessage: boolean;

function autoassemble2(code: tstrings;popupmessages: boolean;syntaxcheckonly:boolean; targetself: boolean; disableinfo: t_disable_info = nil; memrec: t_memory_record = nil):boolean;

implementation

{$ifdef jni}
uses strutils, memscan, disassembler, networkInterface, networkInterfaceApi,
     Parsers, Globals, memoryQuery, types;
{$else}

uses simpleaobscanner, StrUtils, LuaHandler, memscan, disassembler, networkInterface,
     networkInterfaceApi, LuaCaller, SynHighlighterAA, Parsers, Globals, memoryQuery,
     MemoryBrowserFormUnit, MemoryRecordUnit{$ifdef windows}, vmxfunctions{$endif}, autoassemblerexeptionhandler,
     UnexpectedExceptionsHelper, types, autoassemblercode, System.UITypes,
     frmautoinjectunit, DebuggerInterfaceAPIWrapper, GDBServerDebuggerInterface;
{$endif}

resourcestring
  rs_forward_jump_with_no_label_defined = 'Forward jump with no label defined';
  rs_there_is_code_defined_without_specifying_the_address_it_bel = 'There is code defined without specifying the address it belongs to';
  rs_is_not_a_valid_bytestring = '%s is not a valid bytestring';
  rs_the_bytes_at_are_not_what_was_expected = 'The bytes at %s are not what was expected';
  rs_the_memory_at_can_not_be_read = 'The memory at +%s can not be read';
  rs_wrong_syntax_assert_address1122335566 = 'Wrong syntax. ASSERT(address,11 22 33 ** 55 66)';
  rs_is_not_a_valid_size = '%s is not a valid size';
  rs_wrong_syntax_globalalloc_name_size = 'Wrong syntax. GLOBALALLOC(name,size)';
  rs_could_not_be_found = '%s could not be found';
  rs_wrong_syntax_include_filename_cea = 'Wrong syntax. Include(filename.cea)';
  rs_wrong_syntax_create_thread_address = 'Wrong syntax. CreateThread(address)';
  rs_could_not_be_injected = '%s could not be injected';
  rs_wrong_syntax_load_library_filename = 'Wrong syntax. LoadLibrary(filename)';
  rs_wrong_syntax_lua_call = 'Wrong Syntax. LuaCall(luacommand)';
  rs_invalid_address_for_read_mem = 'Invalid address for ReadMem';
  rs_invalid_size_for_read_mem = 'Invalid size for ReadMem';
  rs_the_memory_at_could_not_be_fully_read = 'The memory at %s could not be fully read';
  rs_wrong_syntax_read_mem_address_size = 'Wrong syntax. ReadMem(address,size)';
  rs_the_file_does_not_exist = 'The file %s does not exist';
  rs_wrong_syntax_load_binary_address_filename = 'Wrong syntax. LoadBinary(address,filename)';
  rs_wrong_syntax_re_assemble = 'Wrong syntax. Reassemble(address)';
  rs_syntax_error = 'Syntax error';
  rs_the_array_of_byte_could_not_be_found = 'The array of byte ''%s'' could not be found';
  rs_wrong_syntax_aobscan_name11223355 = 'Wrong syntax. AOBSCAN(name,11 22 33 ** 55)';
  rs_wrong_syntax_aobscanmodule_name11223355 = 'Wrong syntax. AOBSCANMODULE(name, module, 11 22 33 ** 55)';
  rs_wrong_syntax_aobscanregion = 'Wrong syntax. AOBSCANREGION(name, startaddress, stopaddress, 11 22 33 ** 55)';

  rs_define_already_defined = 'Define %s already defined';
  rs_wrong_syntax_define_name_whatever = 'Wrong syntax. DEFINE(name,whatever)';
  rs_syntax_error_full_access_address_size = 'Syntax error. FullAccess(address,size)';
  rs_is_not_a_valid_identifier = '%s is not a valid identifier';
  rs_is_being_redeclared = '%s is being redeclared';
  rs_label_is_being_defined_more_than_once = 'label %s is being defined more than once';
  rs_label_is_not_defined_in_the_script = 'label %s is not defined in the script';
  rs_the_identifier_has_already_been_declared = 'The identifier %s has already been declared';
  rs_wrong_syntax_alloc_identifier_sizeinbytes = 'Wrong syntax. ALLOC(identifier,sizeinbytes)';
  rs_need_to_use_kernelmode_read_writeprocessmemory = 'You need to use kernelmode read/writeprocessmemory if you want to use KALLOC';
  rs_sorry_but_without_the_driver_kalloc_will_not_function = 'Sorry, but without the driver KALLOC will not function';
  rs_wrong_syntax_kalloc_identifier_sizeinbytes = 'Wrong syntax. kalloc(identifier,sizeinbytes)';
  rs_this_address_specifier_is_not_valid = 'This address specifier is not valid';
  rs_this_instruction_can_t_be_compiled = 'This instruction can''t be compiled';
  rs_error_in_line = 'Error in line %s (%s) :%s';
  rs_was_supposed_to_be_added_to_the_symbollist_but_it_isn_t_declar = '%s was supposed to be added to the symbollist, but it isn''t declared';
  rs_the_address_in_createthread_is_not_valid = 'The address in createthread(%s) is not valid';
  rs_the_address_in_createthread_and_wait_is_not_valid = 'The address in createthreadandwait(%s) is not valid';
  rs_the_address_in_loadbinary_is_not_valid = 'The address in loadbinary(%s,%s) is not valid';
  rs_this_code_can_be_injected_are_you_sure = 'This code can be injected. Are you sure?';
  rs_failure_to_allocate_memory = 'Failure to allocate memory';
  rs_not_all_instructions_could_be_injected = 'Not all instructions could be injected';
  rs_the_following_kernel_addresses_where_allocated = 'The following kernel addresses where allocated';
  rs_the_code_injection_was_successfull = 'The code injection was successfull';
  rs_you_can_only_have_one_enable_section = 'You can only have one enable section';
  rs_you_can_only_have_one_disable_section = 'You can only have one disable section';
  rs_you_havn_t_specified_a_enable_section = 'You havn''t specified a enable section';
  rs_you_havn_t_specified_a_disable_section = 'You havn''t specified a disable section';
  rs_wrong_syntax_sharedalloc_name_size = 'Wrong syntax. SHAREDALLOC(name,size)';
  rs_aa_error_in_the_structure_definition_of = 'Error in the structure definition of %s at line %d';
  rs_aa_is_a_reserved_word = '%s is a reserved word';
  rs_aa_no_idea_what_xis = 'No idea what %s is';
  rs_aa_no_end_found = 'No end found';
  rs_aa_the_array_of_byte_named = 'The array of byte named %s could not be found';
  rs_x_could_not_be_found = '%s could not be found';
  rs_aa_error_while_sacnning_for_aobs = 'Error while scanning for AOB''s : ';
  rs_aa_error = 'Error: ';
  rs_aa_module_not_found = 'module not found:';
  rs_aa_lua_error_in_the_script_at_line = 'Lua error in the script at line ';
  rs_go_to = 'Go to ';
  rs_missing_except = 'The {$TRY} at line %d has no matching {$EXCEPT}';
  rs_no_prefered_range_alloc_warning = 'None of the ALLOC statements specify a '
    +'prefered address.  Did you take into account that the JMP instruction is'
    +' going to be 14 bytes long?';
  rs_failure_alloc = 'Failure allocating memory near %.8x for variable named %s';
  rs_failure_getting_original_instruction = 'Failure getting the instruction at %x';
  rs_nearby_allocation_error = 'Nearby allocation error';
  rs_nearby_allocation_error_message_question = 'This script uses nearby allocation'
    +' but it is impossible to allocate nearby %x. Please rewrite the script '
    +'to function without nearby allocation.  Try executing the script anyhow '
    +'and allocate on a region outside reach of 2GB? (The target will crash if'
    +' the script was not designed with this failure in mind)';
  rs_failure_assembling = 'Failure assembling %s at %.8x';

type
  t_auto_assembler_prologues = array of t_auto_assembler_prologue;
  p_auto_assembler_prologues = ^t_auto_assembler_prologues;
var
  registered_auto_assembler_commands: TList;

  auto_assembler_prologues: t_auto_assembler_prologues;
  auto_assembler_prologues_post_aobscan: t_auto_assembler_prologues;

type
  t_alloc_warn = class
  public
    preferedaddress: ptruint;
    procedure alloc_failed_question;
    procedure warn;
  end;

procedure t_alloc_warn.alloc_failed_question;
var r:TModalResult;
begin
  r := MessageDlg(rs_nearby_allocation_error, Format(
    rs_nearby_allocation_error_message_question, [preferedaddress]),
    mtError, [mbyes, mbno, mbYesToAll, mbNoToAll], 0);
  nearby_allocation_failure_fatal := r in [mrNo, mrNoToAll];

  if r in [mrYesToAll, mrNoToAll] then
    warn_on_nearby_allocation_failure := false;
end;

procedure t_alloc_warn.warn;
begin
  if MainThreadID = GetCurrentThreadId then
    alloc_failed_question
  else
    tthread.Synchronize(nil, alloc_failed_question);
end;

function register_auto_assembler_prologue(m: t_auto_assembler_prologue; post_aobscan: boolean = false): integer;
var i: integer;
    prologues: p_auto_assembler_prologues;
begin
  if post_aobscan then prologues := @auto_assembler_prologues_post_aobscan
                 else prologues := @auto_assembler_prologues;
  for i := 0 to length(prologues^)-1 do
  begin
    if not assigned(prologues^[i]) then
    begin
      prologues^[i] := m;
      result := i+1;

      if post_aobscan then
        result := -result;

      exit;
    end
  end;

  result := length(prologues^)+1;
  setlength(prologues^, result);
  prologues^[result-1] := m;

  if post_aobscan then
    result := -result;
end;

procedure unregister_auto_assembler_prologue(id: integer);
var
  prologues: p_auto_assembler_prologues;
begin
  if id = 0 then exit;

  if id<0 then
  begin
    prologues := @auto_assembler_prologues_post_aobscan;
    id := -id;
  end
  else
    prologues := @auto_assembler_prologues;

  if id <= length(prologues^) then
  begin
    {$ifndef jni}
    cleanup_lua_call(TMethod(prologues^[id-1]));
    {$endif}
    prologues^[id-1] := nil;
  end;
end;

procedure register_auto_assembler_command(command: string; callback: t_auto_assembler_callback);
var i: integer;
    c:t_registered_auto_assembler_command;
begin
  {$ifndef jni}
  if registered_auto_assembler_commands = nil then
    registered_auto_assembler_commands := TList.Create;

  unregister_auto_assembler_command(command);

  command := uppercase(command);
  c := t_registered_auto_assembler_command.create;
  c.command := command;
  c.callback := callback;
  registered_auto_assembler_commands.Add(c);

  aa_add_extra_command(pchar(command));
  {$endif}
end;

procedure unregister_auto_assembler_command(command: string);
var i, j: integer;
    c:t_registered_auto_assembler_command;
begin
{$ifndef jni}
  command := uppercase(command);
  i := 0;
  while i<registered_auto_assembler_commands.count do
  begin
    if t_registered_auto_assembler_command(registered_auto_assembler_commands[i]).command = command then
    begin
      c := registered_auto_assembler_commands[i];
      cleanup_lua_call(tmethod(c.callback));
      registered_auto_assembler_commands.Delete(i);

      c.free;
    end
    else
      inc(i);
  end;

  aa_remove_extra_command(pchar(command));
{$endif jni}
end;

destructor t_disable_info.destroy;
begin
  setlength(Allocs, 0);
  setlength(exceptions, 0);
  freeandnil(registeredsymbols);
  if (ccodesymbols <> nil) and (not donotfreeccodedata) then
    freeandnil(ccodesymbols);

  if (source_code_info <> nil) and (not donotfreeccodedata) then
    freeandnil(source_code_info);
end;

constructor t_disable_info.create;
begin
  setlength(Allocs, 0);
  setlength(exceptions, 0);

  registeredsymbols := tstringlist.create;
  registeredsymbols.CaseSensitive := false;
  registeredsymbols.Duplicates := dupIgnore;

  ccodesymbols := t_symbol_list_handler.create;
  ccodesymbols.PID := processid;

  allsymbols := TStringList.create;
  allsymbols.CaseSensitive := false;
  allsymbols.Duplicates := dupIgnore;
end;

function last_chance_alloc_prefered(prefered: ptruint; size: integer; protection:dword): ptruint;
var
  starttime: ptruint;
  distance: qword;
  address: ptruint;
  count: integer;
begin
  if not system_supports_writable_executable_memory then
    protection := PAGE_READWRITE;

  starttime := gettickcount64;

  address := 0;
  distance := 0;
  count := 0;
  if prefered mod systeminfo.dwAllocationGranularity>0 then
    prefered := prefered-(prefered mod systeminfo.dwAllocationGranularity);

  while (address = 0) and ((count<10) or (gettickcount64<starttime+10000)) and (distance<$80000000) do
  begin
    address := ptrUint(virtualallocex(processhandle, pointer(prefered+distance), size, MEM_RESERVE or MEM_COMMIT, protection));
    if (address = 0) and (distance>0) then
      address := ptrUint(virtualallocex(processhandle, pointer(prefered-distance), size, MEM_RESERVE or MEM_COMMIT, protection));

    if address = 0 then
      inc(distance, systeminfo.dwAllocationGranularity);

    inc(count);
  end;

  result := address;
end;

procedure tokenize(input: string; tokens: tstringlist);
var i: integer;
    a: integer;
    inquote: boolean = false;
    inquote2: boolean = false;
begin

  tokens.clear;
  a := -1;
  for i := 1 to length(input) do
  begin
    if inquote and (input[i] <> '''') then continue;
    if inquote2 and (input[i] <> '"') then continue;

    case input[i] of
      'a'..'z', 'A'..'Z', '0'..'9', '.', '_', '#', '@', #128..#255: if a = -1 then a := i;
      else
      begin
        if (input[i] = '''') then
        begin
          if inquote then
          begin
            if a <> -1 then
              tokens.AddObject(copy(input, a, i-a), tobject(a));

            a := -1;
            inquote := false;
          end
          else
          begin
            inquote := true;
            a := i;
          end;

          continue;
        end;

        if (input[i] = '"') then
        begin
          if inquote2 then
          begin
            if a <> -1 then
              tokens.AddObject(copy(input, a, i-a), tobject(a));

            a := -1;
            inquote2 := false;
          end
          else
          begin
            inquote2 := true;
            a := i;
          end;

          continue;
        end;

        if a <> -1 then
          tokens.AddObject(copy(input, a, i-a), tobject(a));
        a := -1;
      end;
    end;
  end;

  if a <> -1 then
    tokens.AddObject(copy(input, a, length(input)), tobject(a));
end;

function tokencheck(input, token:string):boolean;
var tokens: tstringlist;
    i: integer;
begin
  tokens := tstringlist.Create;
  try
    tokenize(input, tokens);
    result := false;

    for i := 0 to tokens.Count-1 do
      if tokens[i] = token then
      begin
        result := true;
        break;
      end;
  finally
    tokens.free;
  end;
end;

function replacetoken(input: string;token:string;replacewith:string):string;
var tokens: tstringlist;
    i, j: integer;
begin
  result := input;
  tokens := tstringlist.Create;
  try
    tokenize(result, tokens);
    for i := tokens.Count-1 downto 0 do
      if tokens[i] = token then
      begin
        j := integer(tokens.Objects[i]);
        result := copy(result, 1, j-1)+replacewith+copy(result, j+length(token), length(result));
      end;

  finally
    tokens.free;
  end;
end;

procedure tokenize_struct(input: string; tokens: tstringlist);
var delims: TSysCharSet;
    i: integer;
begin
  delims := [' '];

  tokens.clear;
  for i := 1 to WordCount(input, delims) do
    tokens.add(ExtractWord(i, input, delims));

end;

procedure replace_struct_with_defines(code: Tstrings; linenr: integer);

var
  currentOffset: integer;
  struct_name: string;
  elementname: string;
  i, j, k: integer;
  tokens: Tstringlist;

  elements: tstringlist;
  starttoken: integer;

  bytesize: integer;
  endfound: boolean;
  lastlinenr: integer;
  procedure struct_error(reason: string = '');
  var error: string;
  begin
    error := format(rs_aa_error_in_the_structure_definition_of, [struct_name, lastlinenr+1]);
    if reason <> '' then
      error := error+' :'+reason
    else
      error := error+'.';

    raise exception.create(error);
  end;

begin
  lastlinenr := linenr;
  endfound := false;
  struct_name := trim(copy(code[linenr], 7, length(code[linenr])));

  currentOffset := 0;
  tokens := tstringlist.create;
  elements := tstringlist.create;

  for i := linenr+1 to code.count-1 do
  begin
    lastlinenr := i;
    tokenize_struct(code[i], tokens);

    j := 0;

    if tokens.count>0 then
    begin
      if tokens[0][length(tokens[0])] = ':' then
      begin
        elementname := copy(tokens[0], 1, Length(tokens[0])-1);
        if get_opcodes_index(elementname) <> -1 then
          struct_error(format(rs_aa_is_a_reserved_word, [elementname]));

        elements.AddObject(elementname, tobject(currentOffset));

        j := 1;
      end;

      if (uppercase(tokens[0]) = 'ENDSTRUCT') or (uppercase(tokens[0]) = 'ENDS') then
      begin
        endfound := true;
        break;
      end;
    end;

    while j < tokens.count do
    begin
      tokens[j] := uppercase(tokens[j]);

      case tokens[j][1] of
        'R':
        begin
          if (length(tokens[j]) = 4) and (copy(tokens[j], 1, 3) = 'RES') then
          begin
            case tokens[j][4] of
              'B': bytesize := 1;
              'W': bytesize := 2;
              'D': bytesize := 4;
              'Q': bytesize := 8;
              else
                struct_error;
            end;
            inc(j);
            if j >= tokens.count then
              struct_error;

            try
              inc(currentOffset, bytesize*StrToInt(tokens[j]));
            except
              struct_error;
            end;
          end else struct_error;
        end;

        'D':
        begin
          if length(tokens[j]) = 2 then
          begin
            case tokens[j][2] of
              'B': bytesize := 1;
              'W': bytesize := 2;
              'D': bytesize := 4;
              'Q': bytesize := 8;
              else
                struct_error;
            end;

            inc(j);
            if j >= tokens.count then
              struct_error;

            inc(currentOffset, bytesize);

            while j<tokens.count-1 do
            begin
              if tokens[j+1] = '?' then
              begin
                inc(currentOffset, bytesize);
                inc(j);
              end
              else
                break;
            end;

          end else struct_error;
        end;

        else
          struct_error(format(rs_aa_no_idea_what_xis, [tokens[j]]));
      end;

      inc(j);
    end;

  end;

  if not endfound then
    struct_error(rs_aa_no_end_found);

  for i := lastlinenr downto linenr do
    code.Delete(i);

  for i := 0 to elements.count-1 do
  begin
    code.Insert(linenr, 'define('+elements[i]+','+inttohex(ptruint(elements.objects[i]), 1)+')');
    code.Insert(linenr, 'define('+struct_name+'.'+elements[i]+','+inttohex(ptruint(elements.objects[i]), 1)+')');
  end;

  code.insert(linenr, 'define('+struct_name+'_size,'+inttohex(currentOffset, 1)+')');

  tokens.Free;
  elements.free;

end;

procedure get_potential_labels(code: Tstrings; labels: TStrings);

var
  i: integer;
  currentline: string;
  a: int64;
begin
  for i := 0 to code.count-1 do
  begin
    currentline := trim(code[i]);
    if (currentline <> '') and (currentline[length(currentline)] = ':') then
    begin
      if (pos('+', currentline) = 0) and (pos('.', currentline) = 0) then
      begin
        currentline := copy(currentline, 1, length(currentline)-1);
        if not trystrtoint64('$'+currentline, a) then
          labels.add(currentline);
      end;
    end;
  end;
end;

procedure removecomments(code: tstrings);
var i, j: integer;
    currentline: string;
    instring: boolean;
    incomment: boolean;
    bracecomment: boolean;
begin

  instring := false;
  incomment := false;
  bracecomment := false;
  for i := 0 to code.count-1 do
  begin
    currentline := code[i];
    instring := false;

    for j := 1 to length(currentline) do
    begin
      if incomment then
      begin

        if (bracecomment and ((currentline[j] = '}') and (processhandler.system_architecture <> arch_arm))) or
           ((not bracecomment) and (currentline[j] = '*') and (j<length(currentline)) and (currentline[j+1] = '/')) then
        begin
          incomment := false;

          if (not bracecomment) then
            currentline[j+1] := ' ';
        end;

        currentline[j] := ' ';
      end
      else
      begin
        if (currentline[j] = '''') then instring := not instring;
        if currentline[j] = #9 then currentline[j] := ' ';

        if not instring then
        begin
          if (currentline[j] = '/') and (j<length(currentline)) and (currentline[j+1] = '/') then
          begin
            currentline := copy(currentline, 1, j-1);
            break;
          end;

          if ((currentline[j] = '{') and (processhandler.system_architecture <> arch_arm)) or
             ((currentline[j] = '/') and (j<length(currentline)) and (currentline[j+1] = '*')) then
          begin
            incomment := true;
            bracecomment := currentline[j] = '{';

            currentline[j] := ' ';
          end;
        end;
      end;
    end;

    code[i] := trim(currentline);
  end;

end;

procedure unlabeledlabels(code: tstrings);
var i, j: integer;
    lastseenlabel: integer;
    labels: array of string;
    currentline: string;

begin

  setlength(labels, 0);
  i := 0;
  while i<code.count do
  begin
    currentline := code[i];

    if length(currentline)>1 then
    begin
      if currentline = '@@:' then
      begin
        currentline := 'RandomLabel'+chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 chr(ord('A')+random(26))+
                 ':';
        code[i] := currentline;

        code.Insert(0, 'label('+copy(currentline, 1, length(currentline)-1)+')');
        inc(i);

        setlength(labels, length(labels)+1);
        labels[length(labels)-1] := copy(currentline, 1, length(currentline)-1);
      end else
      if currentline[length(currentline)] = ':' then
      begin
        setlength(labels, length(labels)+1);
        labels[length(labels)-1] := copy(currentline, 1, length(currentline)-1);
      end;
    end;

    inc(i);
  end;

  lastseenlabel := -1;
  for i := 0 to code.Count-1 do
  begin
    currentline := code[i];
    if length(currentline)>1 then
    begin
      if currentline[length(currentline)] = ':' then
      begin
        currentline := copy(currentline, 1, length(currentline)-1);
        for j := (lastseenlabel+1) to length(labels)-1 do
        begin
          if uppercase(currentline) = uppercase(labels[j]) then
          begin
            lastseenlabel := j;
            break;
          end;
        end;
        currentline := currentline+':';
      end else
      if pos('@f', lowercase(currentline))>0 then
      begin
        if lastseenlabel+1 >= length(labels) then
          raise exception.Create(rs_forward_jump_with_no_label_defined);

        currentline := replacetoken(currentline, '@f', labels[lastseenlabel+1]);
        currentline := replacetoken(currentline, '@F', labels[lastseenlabel+1]);
      end else
      if pos('@b', lowercase(currentline))>0 then
      begin
        if lastseenlabel = -1 then
          raise exception.Create(rs_there_is_code_defined_without_specifying_the_address_it_bel);

        currentline := replacetoken(currentline, '@b', labels[lastseenlabel]);
        currentline := replacetoken(currentline, '@B', labels[lastseenlabel]);
      end;
    end;
    code[i] := currentline;

  end;
end;

function aobscans(code: tstrings; syntaxcheckonly: boolean): boolean;
type
  taob_entry = record
    name: string;
    aob_string: string;
    linenumber: integer;
  end;

  paob_entry = ^taob_entry;

var i, j, k, m: integer;

    aobscanmodules: array of record
      name: string;
      entries: array of taob_entry;
      minaddress, maxaddress: ptruint;
      protection: string;
      memscan: t_mem_scan;
    end;

    a, b, c, d, e: integer;
    currentline: string;
    s1, s2, s3, s4: string;
    test_ptr: ptruint;

    cpucount: integer;
    threads: integer;
    mi: TModuleInfo;
    aobstrings: string;

    error: boolean;
    errorstring: string;

    aob1, aob2: dword;

    startaddress, stop_address: ptruint;

  procedure finished(f: integer);
  var i, j: integer;
      results: t_addresses;
      aoblist: string;
  begin
    setlength(results, 0);
    if length(aobscanmodules[f].entries) = 1 then
    begin
      if aobscanmodules[f].memscan.get_only_one_result(test_ptr) then
      begin
        setlength(results, 1);
        results[0] := test_ptr;

        if not InRangeX(results[0], aobscanmodules[f].minaddress, aobscanmodules[f].maxaddress) then
        begin
          raise e_auto_assembler.Create('Invalid result for aob region scan');
        end;
      end;
    end
    else
      aobscanmodules[f].memscan.get_only_one_results(results);

    if length(results) = length(aobscanmodules[f].entries) then
    begin
      for i := 0 to length(aobscanmodules[f].entries)-1 do
      begin
        if results[i] = 0 then
        begin
          error := true;
          errorstring := format(rs_aa_the_array_of_byte_named, [aobscanmodules[f].entries[i].name]);
        end
        else
          code[aobscanmodules[f].entries[i].linenumber] := 'DEFINE('+aobscanmodules[f].entries[i].name+', '+inttohex(results[i], 8)+')';
      end;
    end
    else
    begin
      error := true;
      aoblist := '';
      for i := 0 to length(aobscanmodules[f].entries)-1 do
        aoblist := aoblist+aobscanmodules[f].entries[i].name+' ';

      if aobscanmodules[f].memscan.get_error_string <> '' then
        errorstring := rs_aa_error_while_sacnning_for_aobs+aoblist+#13#10#13#10+rs_aa_error+aobscanmodules[f].memscan.get_error_string
      else
        errorstring := rs_aa_error_while_sacnning_for_aobs+aoblist+#13#10#13#10+rs_aa_error+'Not all results found';

    end;

    aobscanmodules[f].memscan.Free;
    aobscanmodules[f].memscan := nil;

    dec(threads);
  end;

begin
  result := false;
  error := false;
  setlength(aobscanmodules, 0);

  cpucount := GetCPUCount;
  threads := 0;

  for i := 0 to code.Count-1 do
  begin
    currentline := code[i];

    if uppercase(copy(currentline, 1, 10)) = 'AOBSCANEX(' then
    begin
      a := pos('(', currentline);
      b := pos(',', currentline);
      c := pos(')', currentline);

      if (a>0) and (b>0) and (c>0) then
      begin
        s1 := trim(copy(currentline, a+1, b-a-1));
        s2 := trim(copy(currentline, b+1, c-b-1));

        test_ptr := 0;
        if (not syntaxcheckonly) then
        begin

          m := -1;
          for j := 0 to length(aobscanmodules)-1 do
            if aobscanmodules[j].name = ' ' then
            begin
              m := j;
              break;
            end;

          if m = -1 then
          begin
            setlength(aobscanmodules, length(aobscanmodules)+1);
            m := length(aobscanmodules)-1;

            aobscanmodules[m].name := ' ';
            aobscanmodules[m].minaddress := 0;
            aobscanmodules[m].protection := '*C*W+X';

            {$ifdef cpu64}
            if processhandler.is64Bit then
              aobscanmodules[m].maxaddress := qword($7fffffffffffffff)
            else
            {$endif}
            begin
              if Is64bitOS then
                aobscanmodules[m].maxaddress := $ffffffff
              else
                aobscanmodules[m].maxaddress := $7fffffff;
            end;

            aobscanmodules[m].maxaddress := qword($ffffffffffffffff);
            setlength(aobscanmodules[m].entries, 0);
          end;

          j := length(aobscanmodules[m].entries);
          setlength(aobscanmodules[m].entries, j+1);
          aobscanmodules[m].entries[j].name := s1;
          aobscanmodules[m].entries[j].aob_string := s2;
          aobscanmodules[m].entries[j].linenumber := i;
        end
        else
          code[i] := 'DEFINE('+s1+', 00000000)';

      end else raise exception.Create(rs_wrong_syntax_aobscan_name11223355);
    end;

    if uppercase(copy(currentline, 1, 8)) = 'AOBSCAN(' then
    begin
      a := pos('(', currentline);
      b := pos(',', currentline);
      c := pos(')', currentline);

      if (a>0) and (b>0) and (c>0) then
      begin
        s1 := trim(copy(currentline, a+1, b-a-1));
        s2 := trim(copy(currentline, b+1, c-b-1));

        test_ptr := 0;
        if (not syntaxcheckonly) then
        begin

          m := -1;
          for j := 0 to length(aobscanmodules)-1 do
            if aobscanmodules[j].name = '' then
            begin
              m := j;
              break;
            end;

          if m = -1 then
          begin
            setlength(aobscanmodules, length(aobscanmodules)+1);
            m := length(aobscanmodules)-1;

            aobscanmodules[m].name := '';
            aobscanmodules[m].minaddress := 0;

            {$ifdef cpu64}
            if processhandler.is64Bit then
              aobscanmodules[m].maxaddress := qword($7fffffffffffffff)
            else
            {$endif}
            begin
              if Is64bitOS then
                aobscanmodules[m].maxaddress := $ffffffff
              else
                aobscanmodules[m].maxaddress := $7fffffff;
            end;

            aobscanmodules[m].maxaddress := qword($ffffffffffffffff);
            setlength(aobscanmodules[m].entries, 0);
          end;

          j := length(aobscanmodules[m].entries);
          setlength(aobscanmodules[m].entries, j+1);
          aobscanmodules[m].entries[j].name := s1;
          aobscanmodules[m].entries[j].aob_string := s2;
          aobscanmodules[m].entries[j].linenumber := i;
        end
        else
          code[i] := 'DEFINE('+s1+', 00000000)';

      end else raise exception.Create(rs_wrong_syntax_aobscan_name11223355);
    end;

    if uppercase(copy(currentline, 1, 14)) = 'AOBSCANMODULE(' then
    begin
      a := pos('(', currentline);
      b := pos(',', currentline);
      c := PosEx(',', currentline, b+1);
      d := pos(')', currentline);

      if d <= a then raise exception.create(rs_wrong_syntax_aobscanmodule_name11223355);

      if (a>0) and (b>0) and (c>0) then
      begin
        s1 := trim(copy(currentline, a+1, b-a-1));
        s2 := trim(copy(currentline, b+1, c-b-1));
        s3 := trim(copy(currentline, c+1, d-c-1));

        test_ptr := 0;
        if (not syntaxcheckonly) then
        begin
          m := -1;
          for j := 0 to length(aobscanmodules)-1 do
            if aobscanmodules[j].name = uppercase(s2) then
            begin
              m := j;
              break;
            end;

          if m = -1 then
          begin
            setlength(aobscanmodules, length(aobscanmodules)+1);
            m := length(aobscanmodules)-1;

            aobscanmodules[m].name := uppercase(s2);
            if symhandler.getmodulebyname(s2, mi) then
            begin
              aobscanmodules[m].minaddress := mi.baseaddress;
              aobscanmodules[m].maxaddress := mi.baseaddress+mi.basesize;
            end
            else
            begin
              try
                test_ptr := symhandler.get_address_from_name(s2);
                if symhandler.get_module_by_address(test_ptr, mi) then
                begin
                  aobscanmodules[m].minaddress := mi.baseaddress;
                  aobscanmodules[m].maxaddress := mi.baseaddress+mi.basesize;
                end;
              except
                raise  exception.create(rs_aa_module_not_found+s2);
              end;
            end;

            setlength(aobscanmodules[m].entries, 0);
          end;

          j := length(aobscanmodules[m].entries);
          setlength(aobscanmodules[m].entries, j+1);
          aobscanmodules[m].entries[j].name := s1;
          aobscanmodules[m].entries[j].aob_string := s3;
          aobscanmodules[m].entries[j].linenumber := i;
        end
        else
          code[i] := 'DEFINE('+s1+', 00000000)';

      end else raise exception.Create(rs_wrong_syntax_aobscanmodule_name11223355);
    end;

    if uppercase(copy(currentline, 1, 14)) = 'AOBSCANREGION(' then
    begin
      a := pos('(', currentline);
      b := pos(',', currentline);
      c := PosEx(',', currentline, b+1);
      d := PosEx(',', currentline, c+1);
      e := pos(')', currentline);

      if (d <= a) or (b <= a) or (c <= a) or (d <= a) or (e <= a) then raise exception.create(rs_wrong_syntax_aobscanregion);

      s1 := trim(copy(currentline, a+1, b-a-1));
      s2 := trim(copy(currentline, b+1, c-b-1));
      s3 := trim(copy(currentline, c+1, d-c-1));
      s4 := trim(copy(currentline, d+1, e-d-1));

      if (not syntaxcheckonly) then
      begin
        startaddress := symhandler.get_address_from_name(s2);
        stop_address := symhandler.get_address_from_name(s3);

        m := -1;
        for j := 0 to length(aobscanmodules)-1 do
        begin
          if (startaddress = aobscanmodules[j].minaddress) and (stop_address = aobscanmodules[j].maxaddress) then
          begin
            m := j;
            break;
          end;
        end;

        if m = -1 then
        begin
          setlength(aobscanmodules, length(aobscanmodules)+1);
          m := length(aobscanmodules)-1;
          aobscanmodules[m].name := '<REGION>';
          aobscanmodules[m].minaddress := startaddress;
          aobscanmodules[m].maxaddress := stop_address;
          setlength(aobscanmodules[m].entries, 0);
        end;

        j := length(aobscanmodules[m].entries);
        setlength(aobscanmodules[m].entries, j+1);
        aobscanmodules[m].entries[j].name := s1;
        aobscanmodules[m].entries[j].aob_string := s4;
        aobscanmodules[m].entries[j].linenumber := i;
      end
      else
        code[i] := 'DEFINE('+s1+', 00000000)';

    end;
  end;

  if length(aobscanmodules)>0 then
    result := true;

  for i := 0 to length(aobscanmodules)-1 do
  begin

    j := 0;
    while threads >= cpucount do
    begin
      if (aobscanmodules[j].memscan <> nil) and (aobscanmodules[j].memscan.wait_till_done(50)) then
      begin
        finished(j);
        break;
      end;

      j := (j+1) mod i;
    end;

    inc(threads);
    aobscanmodules[i].memscan := t_mem_scan.create(nil);
    aobscanmodules[i].memscan.OnlyOne := true;

    aobstrings := '';
    for j := 0 to length(aobscanmodules[i].entries)-1 do
      aobstrings := aobstrings+'('+aobscanmodules[i].entries[j].aob_string+')';

    if length(aobscanmodules[i].entries) = 1 then
      aobscanmodules[i].memscan.first_scan(so_exact_value, vt_byte_array, rt_rounded, aobscanmodules[i].entries[0].aob_string, aobscanmodules[i].protection, aobscanmodules[i].minaddress, aobscanmodules[i].maxaddress, true, false, false, false, fsm_not_aligned)
    else
      aobscanmodules[i].memscan.first_scan(so_exact_value, vt_byte_arrays, rt_rounded, aobstrings, aobscanmodules[i].protection, aobscanmodules[i].minaddress, aobscanmodules[i].maxaddress, true, false, false, false, fsm_not_aligned);
  end;

  for i := 0 to length(aobscanmodules)-1 do
    if aobscanmodules[i].memscan <> nil then
    begin
      aobscanmodules[i].memscan.wait_till_done;
      finished(i);
    end;

  if error then raise e_auto_assembler.create(errorstring);

end;

procedure parse_try_except(code: tstrings; var exceptionlist: taa_exception_info_list);
var
  i, j: integer;
  trynr: integer;
  trylist: array of record
    linenr: integer;
    trynr: integer;
    hasexcept: boolean;
    trylabel, exceptlabel: string;
  end;

  found: boolean;
begin
  trynr := 0;
  setlength(trylist, 0);

  for i := 0 to code.Count-1 do
  begin
    if uppercase(code[i]) = '{$TRY}' then
    begin
      inc(trynr);

      j := length(trylist);
      setlength(trylist, j+1);
      trylist[j].trynr := trynr;
      trylist[j].hasexcept := false;
      trylist[j].linenr := integer(code.Objects[i]);
      trylist[j].trylabel := 'tryoperation_'+inttostr(trynr);
      code[i] := trylist[j].trylabel+':';
    end;

    if uppercase(code[i]) = '{$EXCEPT}' then
    begin
      found := false;
      for j := length(trylist)-1 downto 0 do
      begin
        if not trylist[j].hasexcept then
        begin
          trylist[j].hasexcept := true;
          trylist[j].exceptlabel := 'tryoperation'+inttostr(trylist[j].trynr)+'_except';
          code[i] := trylist[j].exceptlabel+':';
          found := true;
          break;
        end;
      end;

      if not found then
        raise exception.create(format('Found an {$EXCEPT} at line %d with no matching {$TRY}', [integer(code.Objects[i])]));
    end;
  end;

  setlength(exceptionlist, length(trylist));

  for i := 0 to length(trylist)-1 do
  begin
    code.Insert(0, 'label('+trylist[i].trylabel+')');
    code.Insert(0, 'label('+trylist[i].exceptlabel+')');
    exceptionlist[i].trylabel := trylist[i].trylabel;
    exceptionlist[i].exceptlabel := trylist[i].exceptlabel;

    if not trylist[i].hasexcept then raise exception.create(format(rs_missing_except, [trylist[i].linenr]));
  end;
end;

procedure luacode(code: TStrings; syntaxcheckonly: boolean; memrec: t_memory_record = nil);

var
  i, j, k: integer;
  s: tstringlist;
  stack: integer;
  str: string;
  error: boolean;
  L: Plua_State;
begin
  i := 0;

  while i<code.Count do
  begin

    str := uppercase(TrimRight(code[i]));
    if str = '{$LUA}' then
    begin
      j := i+1;
      while j <= code.count do
      begin

        if (j = code.count) or (uppercase(TrimRight(code[j])) = '{$ASM}') then
        begin
          s := TStringList.create;

          s.add('local syntaxcheck,memrec=...');

          code[i] := '';
          for k := i+1 to j-1 do
          begin
            s.Add(code[k]);
            code[k] := '';
          end;

          if j <> code.count then
            code[j] := '';

{$ifndef NOLUA}
          L := get_lua_state;

          try
            stack := lua_Gettop(L);

            error := false;

            luaL_loadstring(L, pchar(s.text));
            if lua_isfunction(L, -1) then
            begin
              lua_pushboolean(L, syntaxcheckonly);
              luaclass_new_class(L, memrec);

              if lua.lua_pcall(L, 2, 1, 0) = 0 then
              begin
                if lua_isstring(L, -1) then
                begin
                  str := Lua_ToString(L, -1);
                  s := tstringlist.create;
                  s.text := str;

                  for k := 0 to s.count-1 do
                    code.Insert(i+k, s[k]);

                  s.free;

                end;
              end
              else
                error := true;
            end
            else
              error := true;

            if error then
            begin
              if lua_isstring(L, -1) then
                raise exception.create(rs_aa_lua_error_in_the_script_at_line+inttostr(integer(code.Objects[i]))+':'+lua_tostring(L, -1))
              else
                raise exception.create(rs_aa_lua_error_in_the_script_at_line+inttostr(integer(code.Objects[i])));

            end;

          finally
            lua_settop(L, stack);
          end;
{$endif}
          break;

        end;
        inc(j);
      end;

    end
    else
      inc(i);
  end;

end;

var nextaaid: longint;

function autoassemble2(code: tstrings;popupmessages: boolean;syntaxcheckonly:boolean; targetself: boolean; disableinfo: t_disable_info = nil; memrec: t_memory_record = nil):boolean;

type tassembled = record
  address: ptrUint;
  bytes: t_assembler_bytes;
  createthreadandwait: integer;
end;

type tlabel = record
  defined: boolean;
  afterccode: boolean;
  inside_allocated_memory: boolean;
  address:ptrUint;
  labelname: string;
  assemblerline: integer;
  references: array of integer;
  references2: array of integer;
end;
type tfullaccess = record
  address: ptrUint;
  size: dword;
end;
type tdefine = record
  name: string;
  whatever: string;
end;
var i: integer = 0;
    j: integer = 0;
    k: integer = 0;
    l: integer = 0;
    e: integer = 0;
    currentline: string = '';
    currentline2: string = '';
    currentlinenr: integer = 0;
    currentlinep: pchar = nil;

    currentaddress: ptrUint = 0;
    assembled: array of tassembled = [];
    x: ptruint = 0;
    y:dword = 0;
    op: dword = 0;
    op2:dword = 0;
    ok1:boolean = false;
    ok2:boolean = false;
    loadbinary: array of record
      address: string;
      filename: string;
    end = [];

    readmems: array of record
      bytelength: integer;
      bytes: PByteArray;
    end = [];

    globalallocs: array of tce_alloc = [];
    allocs:       array of tce_alloc = [];
    kallocs:      array of tce_alloc = [];
    sallocs:      array of tce_alloc = [];

    tempalloc: tce_alloc;
    labels: array of tlabel = [];
    defines: array of tdefine = [];
    full_access: array of tfullaccess = [];
    dealloc: array of PtrUInt = [];
    add_symbol_list: array of string = [];
    deletesymbollist: array of string = [];
    createthread: array of string = [];

    createthreadandwait: array of record
      name: string;
      position: integer;
      timeout: integer;
    end;

    a, b, c, d: integer;
    s1, s2, s3: string;

    slist: TStringDynArray = [];
    sli: integer = 0;

    diff: ptruint = 0;

    assemblerlines: array of record
      linenr: integer;
      line: string;
    end = [];

    exceptionlist: taa_exception_info_list = [];
    {$ifdef onebytejumps}
    onebytejumps: taa_exception_rip_change_info_list = [];
    {$endif}

    varsize: integer = 0;
    tokens: tstringlist = nil;
    baseaddress: ptrUint = 0;

    multilineinjection: tstringlist = nil;
    include: tstringlist = nil;
    testdword, bw: dword;
    test_ptr: ptrUint = 0;
    binaryfile: tmemorystream = nil;

    incomment: boolean = false;

    bytebuf: PByteArray = nil;

    processhandle: THandle = 0;
    ProcessID: DWORD = 0;

    bytes: tbytes = [];
    oldprefered: ptrUint = 0;
    prefered: ptrUint = 0;
    protection: dword = 0;

    oldprocessid: dword;
    oldhandle: thandle = 0;
    oldsymhandler: t_sym_handler = nil;

    disassembler: t_disassembler = nil;

    threadhandle: THandle = 0;

    potentiallabels: TStringlist = nil;

    connection: tce_connection = nil;

    mi: TModuleInfo;
    aaid: longint = 0;
    strictmode: boolean = false;
    hastryexcept: boolean = false;
    createthreadandwaitid: integer = 0;

    vpe: boolean = false;

    nops: t_assembler_bytes = [];
    mustbefar: boolean = false;
    usesaobscan: boolean = false;

    data_for_aa_code_pass2: t_auto_assembler_code_pass2_data;

    debug_get_address_from_script: boolean = false;

    function get_address_from_script(name: string; alternate: boolean = false): ptruint;
    var
      found: boolean;
      j, k: integer;
      temps: string;
      oldname: string;
    begin
      if name = '' then
      begin
        OutputDebugString('getAddressFromScript with an empty name');
        exit(0);
      end;

      result := 0;
      found := false;

      if debug_get_address_from_script then OutputDebugString('getAddressFromScript');

      oldname := name;
      name := uppercase(name);

      if debug_get_address_from_script then OutputDebugString('looking for '+name);

      if debug_get_address_from_script then OutputDebugString('allocs...');
      for j := 0 to length(allocs)-1 do
        if uppercase(allocs[j].varname) = name then
          exit(allocs[j].address);

      if debug_get_address_from_script then OutputDebugString('kallocs...');
      for j := 0 to length(kallocs)-1 do
         if uppercase(kallocs[j].varname) = name then
           exit(kallocs[j].address);

      if debug_get_address_from_script then OutputDebugString('labels...');
      for j := 0 to length(labels)-1 do
        if uppercase(labels[j].labelname) = name then
        begin
          if labels[j].defined then
            exit(labels[j].address);
        end;

      if debug_get_address_from_script then OutputDebugString('defines...');
      for j := 0 to length(defines)-1 do
        if uppercase(defines[j].name) = name then
        begin
          try
            result := symhandler.get_address_from_name(defines[j].whatever);
            exit;
          except
          end;
        end;

      if debug_get_address_from_script then OutputDebugString('symbols original case...');
      try
        if targetself then
          result := selfsymhandler.get_address_from_name(oldname)
        else
          result := symhandler.get_address_from_name(oldname);

        if result <> 0 then exit;

        if debug_get_address_from_script then OutputDebugString('result=0 and no exception....');
      except
      end;

      if debug_get_address_from_script then OutputDebugString('symbols uppercase...');
      try
        if targetself then
          result := selfsymhandler.get_address_from_name(name)
        else
          result := symhandler.get_address_from_name(name);

        if result <> 0 then exit;

        if debug_get_address_from_script then OutputDebugString('result=0 and no exception....');
      except
      end;

      if debug_get_address_from_script then OutputDebugString('not a registered symbol');

      if (not alternate) and
         (not processhandler.is64Bit) and
         (name[1] = '_') and
         (name[length(name)] in ['0'..'9']) and
         name.Contains('@')
 then
      begin
        j := name.IndexOf('@');
        temps := name.Substring(j+1);
        if TryStrToInt(temps, k) then
        begin
          temps := name.Substring(1, j-1);
          exit(get_address_from_script(temps, true));
        end;
      end;

      if debug_get_address_from_script then OutputDebugString('not found');
    end;

    procedure handle_create_thread_and_wait(ctawi: integer);
    begin
      test_ptr := get_address_from_script(createthreadandwait[ctawi].name);

      threadhandle := createremotethread(processhandle, nil, 0, pointer(test_ptr), nil, 0, bw);
      ok2 := threadhandle>0;

      if ok2 then
      begin
        {$ifdef windows}
        try
          k := createthreadandwait[ctawi].timeout;
          if k <= 0 then y := INFINITE else y := k;

          if WaitForSingleObject(threadhandle, y) <> WAIT_OBJECT_0 then
            raise e_assembler_exception.create('createthreadandwait did not execute properly');
        finally
          closehandle(threadhandle);
        end;
        {$else}
        sleep(5000);
        {$endif}

      end;

      createthreadandwait[ctawi].position := -1;
    end;

begin
  setlength(readmems, 0);
  setlength(allocs, 0);
  setlength(kallocs, 0);
  setlength(globalallocs, 0);
  setlength(sallocs, 0);
  setlength(createthread, 0);
  setlength(createthreadandwait, 0);
  setlength(defines, 0);
  setlength(labels, 0);

  FillChar(data_for_aa_code_pass2, sizeof(data_for_aa_code_pass2), 0);

  connection := nil;
  i := 0;
  j := 0;
  k := 0;
  l := 0;
  e := 0;

  currentaddress := 0;

  if disableinfo <> nil then
  begin
    setlength(labels, disableinfo.allsymbols.count);
    for i := 0 to disableinfo.allsymbols.count-1 do
    begin
      FillMemory(@labels[length(labels)-1], sizeof(labels[0]), 0);

      labels[i].defined := true;
      labels[i].address := ptruint(disableinfo.allsymbols.Objects[i]);
      labels[i].labelname := disableinfo.allsymbols[i];
      labels[i].assemblerline := -2;
    end;
  end;

  {$ifndef jni}

  if targetself then
  begin
    oldhandle := processhandlerunit.ProcessHandle;
    oldprocessid := processid;
    processid := getcurrentprocessid;
    processhandle := getcurrentprocess;
    oldsymhandler := symhandler;
    symhandler := selfsymhandler;
    processhandler.processid := getcurrentprocessid;
    processhandler.processhandle := processhandle;
  end
  else
  {$endif}
  begin
    processid := processhandlerunit.ProcessID;
    processhandle := processhandlerunit.ProcessHandle;
  end;

  {$ifndef darwin}

  symhandler.waitforsymbolsloaded(true);
  {$endif}

{$ifndef jni}
  if pluginhandler = nil then exit;

  aaid := InterLockedIncrement(nextaaid);
  pluginhandler.handle_auto_assembler_plugin(@currentlinep, 0, aaid);
{$endif}

  potentiallabels := tstringlist.create;
  potentiallabels.CaseSensitive := false;

  try

    setlength(assembled, 1);
    setlength(kallocs, 0);
    setlength(allocs, 0);
    setlength(dealloc, 0);
    setlength(assemblerlines, 0);
    setlength(full_access, 0);
    setlength(add_symbol_list, 0);
    setlength(deletesymbollist, 0);

    setlength(loadbinary, 0);
    setlength(exceptionlist, 0);

    tokens := tstringlist.Create;

    incomment := false;

    if not targetself then
      for i := 0 to length(auto_assembler_prologues)-1 do
        if assigned(auto_assembler_prologues[i]) then
          auto_assembler_prologues[i](code, syntaxcheckonly);

    luacode(code, syntaxcheckonly, memrec);
    auto_assembler_code_pass1(code, data_for_aa_code_pass2, syntaxcheckonly, targetself);

    for i := 0 to length(data_for_aa_code_pass2.cdata.symbols)-1 do
    begin
      j := length(labels);
      setlength(labels, j+1);
      ZeroMemory(@labels[j], sizeof(labels[j]));

      labels[j].labelname := data_for_aa_code_pass2.cdata.symbols[i].name;
      labels[j].defined := false;
      labels[j].afterccode := true;
      labels[j].assemblerline := -1;
      setlength(labels[j].references, 0);
      setlength(labels[j].references2, 0);
    end;

    for i := 0 to code.count-1 do
      if uppercase(TrimRight(code[i])) = '{$ASM}' then
        code[i] := '';

    strictmode := false;
    hastryexcept := false;
    for i := 0 to code.count-1 do
    begin
      currentline := uppercase(TrimRight(code[i]));
      if currentline = '{$STRICT}' then
        strictmode := true;

      if currentline = '{$TRY}' then
        hastryexcept := true;

    end;

    if hastryexcept then
      parse_try_except(code, exceptionlist);

    removecomments(code);
    unlabeledlabels(code);

    if not strictmode then
      get_potential_labels(code, potentiallabels);

    usesaobscan := aobscans(code, syntaxcheckonly);

    if not targetself then
      for i := 0 to length(auto_assembler_prologues_post_aobscan)-1 do
        if assigned(auto_assembler_prologues_post_aobscan[i]) then
          auto_assembler_prologues_post_aobscan[i](code, syntaxcheckonly);

    i := 0;
    while i<code.Count do
    begin
      try
        try
          currentline := code[i];
          currentlinenr := ptrUint(code.Objects[i]);

          if length(currentline) = 0 then continue;
          if copy(currentline, 1, 2) = '//' then continue;

          if uppercase(copy(currentline, 1, 15)) = 'REGISTERSYMBOL(' then
          begin
            a := pos('(', currentline);
            b := pos(')', currentline);

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));
              slist := s1.Split([',', ' ']);

              for sli := 0 to length(slist)-1 do
              begin
                s1 := slist[sli];

                setlength(add_symbol_list, length(add_symbol_list)+1);
                add_symbol_list[length(add_symbol_list)-1] := s1;

                if disableinfo <> nil then
                  disableinfo.registeredsymbols.Add(s1);
              end;
            end
            else raise exception.Create(rs_syntax_error);

            continue;
          end;

          if uppercase(copy(currentline, 1, 7)) = 'DEFINE(' then
          begin

            a := pos('(', currentline);
            b := pos(',', currentline);
            c := rpos(')', currentline);
            if (a>0) and (b>0) and (c>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));
              s2 := copy(currentline, b+1, c-b-1);

              for j := 0 to length(defines)-1 do
                 s2 := replacetoken(s2, defines[j].name, defines[j].whatever);

              ok1 := true;
              for j := 0 to length(defines)-1 do
                if uppercase(defines[j].name) = uppercase(s1) then
                begin
                  ok1 := false;
                  defines[length(defines)-1].whatever := s2
                end;

              if ok1 then
              begin
                setlength(defines, length(defines)+1);
                defines[length(defines)-1].name := s1;
                defines[length(defines)-1].whatever := s2;
              end;

              continue;
            end else raise exception.Create(rs_wrong_syntax_define_name_whatever+' Got '+currentline);
          end;

          for j := 0 to length(defines)-1 do
             currentline := replacetoken(currentline, defines[j].name, defines[j].whatever);

          setlength(assemblerlines, length(assemblerlines)+1);
          assemblerlines[length(assemblerlines)-1].linenr := currentlinenr;
          assemblerlines[length(assemblerlines)-1].line := currentline;

          currentlinep := @currentline[1];
          {$ifndef jni}
          pluginhandler.handle_auto_assembler_plugin(@currentlinep, 1, aaid);
          {$endif}
          currentline := currentlinep;

          if registered_auto_assembler_commands <> nil then
          begin
            j := pos('(', currentline);
            if j>0 then
            begin
              s1 := uppercase(copy(currentline, 1, j-1));
              for j := 0 to registered_auto_assembler_commands.count-1 do
              begin
                if t_registered_auto_assembler_command(registered_auto_assembler_commands[j]).command = s1 then
                begin
                  a := pos('(', currentline);
                  b := RPos(')', currentline);
                  s1 := copy(currentline, a+1, b-a-1);

                  currentline := t_registered_auto_assembler_command(registered_auto_assembler_commands[j]).callback(s1, syntaxcheckonly);

                  multilineinjection := TStringList.create;
                  try
                    multilineinjection.Text := currentline;

                    for k := 0 to multilineinjection.Count-1 do
                      code.InsertObject(i+1+k, multilineinjection[k], pointer(ptruint(currentlinenr)));
                  finally
                    multilineinjection.Free;
                  end;

                  currentline := '';
                  break;
                end;
              end;
            end;
          end;

          if length(currentline) = 0 then
          begin
            setlength(assemblerlines, length(assemblerlines)-1);
            continue;
          end;

          if uppercase(copy(currentline, 1, 7)) = 'ASSERT(' then
          begin
            if not syntaxcheckonly then
            begin
              a := pos('(', currentline);
              b := pos(',', currentline);
              c := pos(')', currentline);
              if (a>0) and (b>0) and (c>0) then
              begin
                s1 := trim(copy(currentline, a+1, b-a-1));
                s2 := trim(copy(currentline, b+1, c-b-1));

                test_ptr := symhandler.get_address_from_name(s1, false);

                setlength(bytes, 0);
                try
                  convert_string_to_bytes(s2, true, bytes);
                except
                  raise exception.create(Format(rs_is_not_a_valid_bytestring, [s2]));
                end;

                if length(bytes)>0 then
                begin
                  getmem(bytebuf, length(bytes));
                  try
                    if ReadProcessMemory(processhandle, pointer(test_ptr), bytebuf, length(bytes), x) then
                    begin

                        for j := 0 to length(bytes)-1 do
                        begin
                          if bytes[j] >= 0 then
                            if byte(bytes[j]) <> bytebuf[j] then
                              raise exception.Create(Format(rs_the_bytes_at_are_not_what_was_expected, [s1]));
                        end;
                    end else raise exception.Create(Format(rs_the_memory_at_can_not_be_read, [s1]));
                  finally
                    freememandnil(bytebuf);

                  end;

                end
                else raise exception.Create(Format(rs_is_not_a_valid_bytestring, [s2]));

              end
              else
                raise exception.Create(rs_wrong_syntax_assert_address1122335566);
            end;

            setlength(assemblerlines, length(assemblerlines)-1);
            continue;
          end;

          if uppercase(copy(currentline, 1, 12)) = 'GLOBALALLOC(' then
          begin
            a := pos('(', currentline);
            b := pos(',', currentline);
            c := PosEx(',', currentline, b+1);
            d := pos(')', currentline);

            if (a>0) and (b>0) and (d>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              if c>0 then
              begin
                s2 := trim(copy(currentline, b+1, c-b-1));
                s3 := trim(copy(currentline, c+1, d-c-1));
              end
              else
              begin
                s2 := trim(copy(currentline, b+1, d-b-1));
                s3 := '';
              end;

              try
                x := strtoint(s2);
              except
                raise exception.Create(Format(rs_is_not_a_valid_size, [s2]));
              end;

              if s3 <> '' then
                symhandler.set_userdefined_symbol_alloc_size(s1, x, symhandler.get_address_from_name(s3))
              else
                symhandler.set_userdefined_symbol_alloc_size(s1, x);

              setlength(globalallocs, length(globalallocs)+1);
              globalallocs[length(globalallocs)-1].address := symhandler.get_userdefined_symbol_by_name(s1);
              globalallocs[length(globalallocs)-1].varname := s1;
              globalallocs[length(globalallocs)-1].size := x;

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;

            end
            else raise exception.Create(rs_wrong_syntax_globalalloc_name_size);
          end;

          if uppercase(copy(currentline, 1, 8)) = 'INCLUDE(' then
          begin
            a := pos('(', currentline);
            b := pos(')', currentline);

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              if ExtractFileExt(uppercase(s1)) = '.' then
                s1 := s1+'CEA';

              if ExtractFileExt(uppercase(s1)) = '' then
                s1 := s1+'.CEA';

              if not fileexists(s1) then
              begin
                s2 := debloat_engine_dir+'includes'+pathdelim+'s1';
                if fileexists(s2) then s1 := s2 else
                begin
                  s2 := debloat_engine_dir+s1;
                  if fileexists(s2) then s1 := s2
                  else
                  begin
                    s2 := tables_dir+s1;
                    if fileexists(s2) then s1 := s2;
                  end;
                end;

                if not fileexists(s1) then
                  raise exception.Create(Format(rs_could_not_be_found, [s1]));
              end;

              include := tstringlist.Create;
              try
                include.LoadFromFile(s1{$if FPC_FULLVERSION >= 030200}, true{$endif});
                removecomments(include);
                unlabeledlabels(include);

                for j := i+1 to (i+1)+(include.Count-1) do
                  code.Insert(j, include[j-(i+1)]);
              finally
                include.Free;
              end;

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;
            end
            else raise exception.Create(rs_wrong_syntax_include_filename_cea);
          end;

          if uppercase(copy(currentline, 1, 12)) = 'CREATETHREAD' then
          begin
            if currentline[13] = '(' then
            begin
              a := pos('(', currentline);
              b := pos(')', currentline);
              if (a>0) and (b>0) then
              begin
                s1 := trim(copy(currentline, a+1, b-a-1));
                setlength(createthread, length(createthread)+1);
                createthread[length(createthread)-1] := s1;

                setlength(assemblerlines, length(assemblerlines)-1);
                continue;
              end else raise exception.Create(rs_wrong_syntax_create_thread_address);
            end
            else
            begin
              if uppercase(copy(currentline, 13, 8)) = 'ANDWAIT(' then
              begin
                a := pos('(', currentline);
                b := pos(')', currentline);
                if (a>0) and (b>0) then
                begin
                  s1 := trim(copy(currentline, a+1, b-a-1));

                  slist := s1.Split([',']);
                  if length(slist) = 2 then
                  begin
                    try
                      j := strtoint(trim(slist[1]));
                    except
                      raise exception.Create('Invalid timeout for createthreadandwait');
                    end;
                  end
                  else
                  begin
                    if (last_loaded_table_version>0) and (last_loaded_table_version <= 30) then
                      j := 5000
                    else
                      j := 0;
                  end;

                  setlength(createthreadandwait, length(createthreadandwait)+1);
                  createthreadandwait[length(createthreadandwait)-1].name := slist[0];
                  createthreadandwait[length(createthreadandwait)-1].position := length(assemblerlines)-1;
                  createthreadandwait[length(createthreadandwait)-1].timeout := j;

                  setlength(assemblerlines, length(assemblerlines)-1);
                  continue;
                end else raise exception.Create(rs_wrong_syntax_create_thread_address);
              end;
            end;
          end;

          {$ifndef jni}

          {$ifdef ONEBYTEJUMPS}
          if uppercase(copy(currentline, 1, 5)) = 'JMP1 ' then
          begin
            s1 := copy(currentline, 6);
            assemblerlines[length(assemblerlines)-1].linenr := currentlinenr;
            assemblerlines[length(assemblerlines)-1].line := '<JMP1 '+s1+'>';
            continue;
          end;
          {$endif}

          if uppercase(copy(currentline, 1, 12)) = 'LOADLIBRARY(' then
          begin
            a := pos('(', currentline);
            b := pos(')', currentline);

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              if (length(s1)>1) and ((s1[1] = '''') or (s1[1] = '"')) then
                s1 := AnsiDequotedStr(s1, s1[1]);

              if pos(':', s1) = 0 then
              begin
                s2 := extractfilename(s1);

                {$ifdef windows}
                if getConnection = nil then
                begin
                {$endif}
                  if fileexists(debloat_engine_dir+s2) then s1 := debloat_engine_dir+s2 else
                    if fileexists(getcurrentdir+ PathDelim+s2) then s1 := getcurrentdir+PathDelim+s2 else
                      if fileexists(debloat_engine_dir+s1) then s1 := debloat_engine_dir+s1;
                {$ifdef windows}
                end;
                {$endif}

              end;

              try
                if not symhandler.getmodulebyname(extractfilename(s1), mi) then
                begin
                  inject_dll(s1, '');
                  symhandler.reinitialize;
                end;
                symhandler.waitforsymbolsloaded;
                symhandler.wait_for_exports;
              except
                raise exception.create(Format(rs_could_not_be_injected, [s1]));
              end;

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;
            end else raise exception.Create(rs_wrong_syntax_load_library_filename);
          end;

          if uppercase(copy(currentline, 1, 8)) = 'LUACALL(' then
          begin
            a := pos('(', currentline);
            b := length(currentline);

            if currentline[b] <> ')' then b := -1;

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              lua_do_script(s1);

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;
            end else raise exception.Create(rs_wrong_syntax_lua_call);
          end;
          {$endif}

          if uppercase(copy(currentline, 1, 8)) = 'READMEM(' then
          begin
            a := pos('(', currentline);
            b := pos(',', currentline);
            c := pos(')', currentline);
            if (a>0) and (b>0) and (c>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));
              s2 := trim(copy(currentline, b+1, c-b-1));

              try
                test_ptr := symhandler.get_address_from_name(s1);
              except
                if not syntaxcheckonly then
                  raise exception.Create(rs_invalid_address_for_read_mem)
                else
                  test_ptr := 0;
              end;

              try
                a := strtoint(s2);
              except
                raise exception.Create(rs_invalid_size_for_read_mem);
              end;

              if a = 0 then
                raise exception.Create(rs_invalid_size_for_read_mem);

              getmem(bytebuf, a);
              try
                if not syntaxcheckonly then
                begin
                  if (not ReadProcessMemory(processhandle, pointer(test_ptr), bytebuf, a, x)) or (x<a) then
                    raise exception.Create(Format(rs_the_memory_at_could_not_be_fully_read, [s1]));
                end;
              except
                on e:exception do
                begin
                  if bytebuf <> nil then
                  begin
                    freememandnil(bytebuf);

                  end;

                  raise exception.create(e.message);
                end;
              end;

              assemblerlines[length(assemblerlines)-1].linenr := currentlinenr;
              assemblerlines[length(assemblerlines)-1].line := '<READMEM'+IntToStr(length(readmems))+'>';
              setlength(readmems, length(readmems)+1);
              readmems[length(readmems)-1].bytelength := a;
              readmems[length(readmems)-1].bytes := bytebuf;
              bytebuf := nil;

              continue;

            end else raise exception.Create(rs_wrong_syntax_read_mem_address_size);

            continue;
          end;

          if uppercase(copy(currentline, 1, 11)) = 'REASSEMBLE(' then
          begin
            a := pos('(', currentline);
            b := pos(')', currentline);

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              try
                test_ptr := get_address_from_script(s1);
              except
                raise exception.Create(format(rs_x_could_not_be_found, [s1]));
              end;

              if test_ptr = 0 then
                raise exception.Create(format(rs_x_could_not_be_found, [s1]));

              multilineinjection := TStringList.create;
              get_original_instruction(test_ptr, multilineinjection, processhandler.is64Bit, true);

              if multilineinjection.count = 0 then
                raise exception.create(format(rs_failure_getting_original_instruction, [test_ptr]));

              if trim(multilineinjection[0]).StartsWith('//') then
                setlength(assemblerlines, length(assemblerlines)-1)
              else
              begin
                assemblerlines[length(assemblerlines)-1].linenr := currentlinenr;
                assemblerlines[length(assemblerlines)-1].line := multilineinjection[0];
              end;

              for j := 1 to multilineinjection.Count-1 do
              begin
                setlength(assemblerlines, length(assemblerlines)+1);
                assemblerlines[length(assemblerlines)-1].linenr := currentlinenr;
                assemblerlines[length(assemblerlines)-1].line := multilineinjection[j];
              end;

              freeandnil(multilineinjection);
              continue;

            end else raise exception.Create(rs_wrong_syntax_re_assemble);

          end;

          if uppercase(copy(currentline, 1, 11)) = 'LOADBINARY(' then
          begin
            a := pos('(', currentline);
            b := pos(',', currentline);
            c := pos(')', currentline);
            if (a>0) and (b>0) and (c>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));
              s2 := trim(copy(currentline, b+1, c-b-1));

              if not fileexists(s2) then raise exception.Create(Format(rs_the_file_does_not_exist, [s2]));

              setlength(loadbinary, length(loadbinary)+1);
              loadbinary[length(loadbinary)-1].address := s1;
              loadbinary[length(loadbinary)-1].filename := s2;

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;
            end else raise exception.Create(rs_wrong_syntax_load_binary_address_filename);
          end;

          if uppercase(copy(currentline, 1, 17)) = 'UNREGISTERSYMBOL(' then
          begin
            a := pos('(', currentline);
            b := pos(')', currentline);

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              if (disableinfo <> nil) and (s1 = '*') then
              begin
                j := length(deletesymbollist);
                setlength(deletesymbollist, j+ disableinfo.registeredsymbols.Count);

                for k := 0 to disableinfo.registeredsymbols.Count-1 do
                  deletesymbollist[j+k] := disableinfo.registeredsymbols[k];
              end
              else
              begin
                slist := s1.Split([',', ' ']);
                for sli := 0 to length(slist)-1 do
                begin
                  s1 := slist[sli];
                  setlength(deletesymbollist, length(deletesymbollist)+1);
                  deletesymbollist[length(deletesymbollist)-1] := s1;
                end;
              end;
            end
            else raise exception.Create(rs_syntax_error);

            setlength(assemblerlines, length(assemblerlines)-1);
            continue;
          end;

          if uppercase(copy(currentline, 1, 7)) = 'STRUCT ' then
          begin
            replace_struct_with_defines(code, i);
            setlength(assemblerlines, length(assemblerlines)-1);
            dec(i);
            continue;
          end;

          if uppercase(copy(currentline, 1, 11)) = 'FULLACCESS(' then
          begin
            a := pos('(', currentline);
            b := pos(',', currentline);
            c := pos(')', currentline);

            if (a>0) and (b>0) and (c>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));
              s2 := trim(copy(currentline, b+1, c-b-1));

              setlength(full_access, length(full_access)+1);
              full_access[length(full_access)-1].address := symhandler.get_address_from_name(s1);
              full_access[length(full_access)-1].size := strtoint(s2);
            end else raise exception.Create(rs_syntax_error_full_access_address_size);

            setlength(assemblerlines, length(assemblerlines)-1);
            continue;
          end;

          if uppercase(copy(currentline, 1, 6)) = 'LABEL(' then
          begin
            a := pos('(', currentline);
            b := pos(')', currentline);

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              slist := s1.Split([',', ' ']);

              for sli := 0 to length(slist)-1 do
              begin
                s1 := slist[sli];
                val('$'+s1, j, a);
                if a = 0 then raise exception.Create(Format(rs_is_not_a_valid_identifier, [s1]));

                varsize := length(s1);

                j := 0;
                while (j<length(labels)) and (length(labels[j].labelname) >= varsize) do
                begin
                  inc(j);
                end;

                j := length(labels);
                l := j;

                ok1 := false;
                for j := 0 to code.Count-1 do
                  if trim(code[j]) = s1+':' then
                  begin
                    if ok1 then raise exception.Create(Format(rs_label_is_being_defined_more_than_once, [s1]));
                    ok1 := true;
                  end;

                if not ok1 then raise exception.Create(Format(rs_label_is_not_defined_in_the_script, [s1]));

                setlength(labels, length(labels)+1);
                for k := length(labels)-1 downto j+1 do
                  labels[k] := labels[k-1];

                ZeroMemory(@labels[l], sizeof(labels[l]));
                labels[l].labelname := s1;
                labels[l].defined := false;

                setlength(labels[l].references, 0);
                setlength(labels[l].references2, 0);
              end;

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;
            end else raise exception.Create(rs_syntax_error);
          end;

          if (uppercase(copy(currentline, 1, 8)) = 'DEALLOC(') then
          begin
            a := pos('(', currentline);
            b := pos(')', currentline);

            if (a>0) and (b>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              if (s1 = '*') then
              begin
                if (disableinfo <> nil) then
                begin
                  setlength(dealloc, length(disableinfo.allocs));
                  for j := 0 to length(disableinfo.allocs)-1 do
                    dealloc[j] := disableinfo.allocs[j].address;
                end;
              end
              else
              begin
                slist := s1.Split([',', ' ']);

                for sli := 0 to length(slist)-1 do
                begin
                  s1 := slist[sli];

                  for j := 0 to length(disableinfo.allocs)-1 do
                  begin
                    if uppercase(disableinfo.allocs[j].varname) = uppercase(s1) then
                    begin
                      setlength(dealloc, length(dealloc)+1);
                      dealloc[length(dealloc)-1] := disableinfo.allocs[j].address;
                    end;
                  end;
                end;
              end;
            end;

            setlength(assemblerlines, length(assemblerlines)-1);
            continue;
          end;

          if (uppercase(copy(currentline, 1, 5)) = 'ALLOC') and
             (
               (uppercase(copy(currentline, 1, 6)) = 'ALLOC(') or
               (uppercase(copy(currentline, 1, 8)) = 'ALLOCNX(') or
               (uppercase(copy(currentline, 1, 8)) = 'ALLOCXO(')
)
 then
          begin
            a := pos('(', currentline);
            b := pos(',', currentline);
            c := PosEx(',', currentline, b+1);
            d := pos(')', currentline);

            if (a>0) and (b>0) and (d>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));

              if c>0 then
              begin
                s2 := trim(copy(currentline, b+1, c-b-1));
                s3 := trim(copy(currentline, c+1, d-c-1));
              end
              else
              begin
                s2 := trim(copy(currentline, b+1, d-b-1));
                s3 := '';
              end;

              val('$'+s1, j, a);
              if a = 0 then raise exception.Create(Format(rs_is_not_a_valid_identifier, [s1]));

              varsize := length(s1);

              j := 0;
              while (j<length(allocs)) and (length(allocs[j].varname)>varsize) do
              begin
                if allocs[j].varname = s1 then
                  raise exception.Create(Format(rs_the_identifier_has_already_been_declared, [s1]));

                inc(j);
              end;

              j := length(allocs);

              setlength(allocs, length(allocs)+1);

              for k := length(allocs)-1 downto j+1 do
                allocs[k] := allocs[k-1];

              allocs[j].varname := s1;
              allocs[j].size := StrToInt(s2);
              if s3 <> '' then
                allocs[j].prefered := symhandler.get_address_from_name(s3)
              else
                allocs[j].prefered := 0;

              if system_supports_writable_executable_memory then
                allocs[j].protection := PAGE_EXECUTE_READWRITE
              else
                allocs[j].protection := PAGE_EXECUTE_READ;

              if uppercase(copy(currentline, 1, 8)) = 'ALLOCNX(' then
                allocs[j].protection := PAGE_READWRITE
              else
              if uppercase(copy(currentline, 1, 8)) = 'ALLOCXO(' then
                allocs[j].protection := PAGE_EXECUTE_READ;

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;
            end else raise exception.Create(rs_wrong_syntax_alloc_identifier_sizeinbytes);
          end;

          if processhandler.is64bit then
          begin
            for j := 0 to length(allocs)-1 do
              currentline := replacetoken(currentline, allocs[j].varname, 'ffffffffffffffff');
          end
          else
          begin
            for j := 0 to length(allocs)-1 do
              currentline := replacetoken(currentline, allocs[j].varname, '00000000');
          end;

          {$ifndef net}

          {$ifdef windows}
          if uppercase(copy(currentline, 1, 7)) = 'KALLOC(' then
          begin
            if not dbk_read_write then raise exception.Create(rs_need_to_use_kernelmode_read_writeprocessmemory);

            if not dbk_loaded then
              raise exception.Create(rs_sorry_but_without_the_driver_kalloc_will_not_function);

            a := pos('(', currentline);
            b := pos(',', currentline);
            c := pos(')', currentline);

            if (a>0) and (b>0) and (c>0) then
            begin
              s1 := trim(copy(currentline, a+1, b-a-1));
              s2 := trim(copy(currentline, b+1, c-b-1));

              val('$'+s1, j, a);
              if a = 0 then raise exception.Create(Format(rs_is_not_a_valid_identifier, [s1]));

              varsize := length(s1);

              j := 0;
              while (j<length(kallocs)) and (length(kallocs[j].varname)>varsize) do
              begin
                if kallocs[j].varname = s1 then
                  raise exception.Create(Format(rs_the_identifier_has_already_been_declared, [s1]));

                inc(j);
              end;

              j := length(kallocs);

              setlength(kallocs, length(kallocs)+1);

              for k := length(kallocs)-1 downto j+1 do
                kallocs[k] := kallocs[k-1];

              kallocs[j].varname := s1;
              kallocs[j].size := StrToInt(s2);

              setlength(assemblerlines, length(assemblerlines)-1);
              continue;
            end else raise exception.Create(rs_wrong_syntax_kalloc_identifier_sizeinbytes);
          end;
          {$endif}

          {$endif}

          {$ifdef windows}
          if processhandler.is64bit then
          begin
            for j := 0 to length(kallocs)-1 do
              currentline := replacetoken(currentline, kallocs[j].varname, 'ffffffffffffffff');
          end
          else
          begin
            for j := 0 to length(kallocs)-1 do
              currentline := replacetoken(currentline, kallocs[j].varname, '00000000');
          end;
          {$endif}

          if currentline[length(currentline)] = ':' then
          begin
            try
              ok1 := false;
              for j := 0 to length(labels)-1 do
                if currentline = labels[j].labelname+':' then
                begin
                  labels[j].assemblerline := length(assemblerlines)-1;
                  ok1 := true;
                  continue;
                end;

              if ok1 then continue;

              if syntaxcheckonly and (disableinfo <> nil) then
              begin
                for j := 0 to disableinfo.registeredsymbols.count-1 do
                  currentline := replacetoken(currentline, disableinfo.registeredsymbols[j], '00000000');
              end;

              try
                s1 := copy(currentline, 1, length(currentline)-1);

                if s1 <> '' then
                  test_ptr := symhandler.get_address_from_name(s1);

              except
                currentline := inttohex(symhandler.get_address_from_name(copy(currentline, 1, length(currentline)-1)), 8)+':';
                assemblerlines[length(assemblerlines)-1].linenr := currentlinenr;
                assemblerlines[length(assemblerlines)-1].line := currentline;
              end;

            except
              if potentiallabels.IndexOf(copy(currentline, 1, length(currentline)-1)) = -1 then
                raise symexception.Create(rs_this_address_specifier_is_not_valid);

              j := length(labels);
              setlength(labels, j+1);
              ZeroMemory(@labels[j], sizeof(labels[j]));

              labels[j].labelname := copy(currentline, 1, length(currentline)-1);
              labels[j].assemblerline := length(assemblerlines)-1;
              labels[j].defined := false;

              setlength(labels[j].references, 0);
              setlength(labels[j].references2, 0);

            end;

            continue;
          end;

          if processhandler.is64bit then
          begin
            for j := 0 to length(labels)-1 do
              currentline := replacetoken(currentline, labels[j].labelname, 'ffffffffffffffff');
          end
          else
          begin
            for j := 0 to length(labels)-1 do
              currentline := replacetoken(currentline, labels[j].labelname, '00000000');
          end;

          try
            ok1 := false;
            try
              ok1 := assemble(currentline, currentaddress, assembled[0].bytes, apNone, true);
            except
            end;

            if not ok1 then
            begin
              ok1 := false;

              for j := 0 to potentiallabels.count-1 do
              begin
                if processhandler.is64bit then
                  currentline := replacetoken(currentline, potentiallabels[j], 'ffffffffffffffff')
                else
                  currentline := replacetoken(currentline, potentiallabels[j], '00000000');

                try
                  ok1 := assemble(currentline, currentaddress, assembled[0].bytes, apNone, true);
                  if ok1 then
                  begin
                    k := length(labels);
                    setlength(labels, k+1);
                    ZeroMemory(@labels[k], sizeof(labels[k]));
                    labels[k].labelname := potentiallabels[j];
                    labels[k].defined := false;
                    labels[k].afterccode := false;
                    setlength(labels[k].references, 0);
                    setlength(labels[k].references2, 0);

                    break;
                  end;
                except
                  on e: exception do
                  begin
                    OutputDebugString('Potential labeling error:'+e.message);
                  end
                end;
              end;

            end;

            if not ok1 then
              raise e_auto_assembler.Create('bla');
          except
            raise e_auto_assembler.Create(rs_this_instruction_can_t_be_compiled);
          end;

        finally
          inc(i);
        end;

      except
        on E:exception do
          raise e_auto_assembler.Create(Format(rs_error_in_line, [IntToStr(currentlinenr), currentline, e.message]));

      end;
    end;

    if length(add_symbol_list)>0 then
    begin
      for i := 0 to length(add_symbol_list)-1 do
      begin
        ok1 := false;
        for j := 0 to length(allocs)-1 do
          if uppercase(add_symbol_list[i]) = uppercase(allocs[j].varname) then
          begin
            ok1 := true;
            break;
          end;

        if not ok1 then
          for j := 0 to length(labels)-1 do
            if uppercase(add_symbol_list[i]) = uppercase(labels[j].labelname) then
            begin
              ok1 := true;
              break;
            end;

        if not ok1 then
          for j := 0 to length(defines)-1 do
            if uppercase(add_symbol_list[i]) = uppercase(defines[j].name) then
            begin
              ok1 := true;
              break;
            end;

        if not ok1 then raise e_assembler_exception.create(Format(rs_was_supposed_to_be_added_to_the_symbollist_but_it_isn_t_declar, [add_symbol_list[i]]));
      end;
    end;

    if length(createthread)>0 then
      for i := 0 to length(createthread)-1 do
      begin
        ok1 := true;
        try
          test_ptr := symhandler.get_address_from_name(createthread[i]);
        except
          ok1 := false;
        end;

        if not ok1 then
          for j := 0 to length(labels)-1 do
            if uppercase(labels[j].labelname) = uppercase(createthread[i]) then
            begin
              ok1 := true;
              break;
            end;

        if not ok1 then
          for j := 0 to length(allocs)-1 do
            if uppercase(allocs[j].varname) = uppercase(createthread[i]) then
            begin
              ok1 := true;
              break;
            end;

        {$ifndef net}
        if not ok1 then
          for j := 0 to length(kallocs)-1 do
            if uppercase(kallocs[j].varname) = uppercase(createthread[i]) then
            begin
              ok1 := true;
              break;
            end;
        {$endif}

        if not ok1 then
          for j := 0 to length(defines)-1 do
            if uppercase(defines[j].name) = uppercase(createthread[i]) then
            begin
              try
                test_ptr := symhandler.get_address_from_name(defines[j].whatever);
                ok1 := true;
              except
              end;
              break;
            end;

        if not ok1 then raise e_assembler_exception.create(Format(rs_the_address_in_createthread_is_not_valid, [createthread[i]]));

      end;

    if length(createthreadandwait)>0 then
      for i := 0 to length(createthreadandwait)-1 do
      begin
        ok1 := true;

        try
          test_ptr := symhandler.get_address_from_name(createthreadandwait[i].name);
        except
          ok1 := false;
        end;

        if not ok1 then
          for j := 0 to length(labels)-1 do
            if uppercase(labels[j].labelname) = uppercase(createthreadandwait[i].name) then
            begin
              ok1 := true;
              break;
            end;

        if not ok1 then
          for j := 0 to length(allocs)-1 do
            if uppercase(allocs[j].varname) = uppercase(createthreadandwait[i].name) then
            begin
              ok1 := true;
              break;
            end;

        {$ifndef net}
        if not ok1 then
          for j := 0 to length(kallocs)-1 do
            if uppercase(kallocs[j].varname) = uppercase(createthreadandwait[i].name) then
            begin
              ok1 := true;
              break;
            end;
        {$endif}

        if not ok1 then
          for j := 0 to length(defines)-1 do
            if uppercase(defines[j].name) = uppercase(createthreadandwait[i].name) then
            begin
              try
                test_ptr := symhandler.get_address_from_name(defines[j].whatever);
                ok1 := true;
              except
              end;
              break;
            end;

        if not ok1 then
        begin
          raise e_assembler_exception.create(Format(rs_the_address_in_createthread_and_wait_is_not_valid, [createthreadandwait[i].name]));
        end;

      end;

    if length(loadbinary)>0 then
      for i := 0 to length(loadbinary)-1 do
      begin
        ok1 := true;

        try
          test_ptr := symhandler.get_address_from_name(loadbinary[i].address);
        except
          ok1 := false;
        end;

        if not ok1 then
          for j := 0 to length(labels)-1 do
            if uppercase(labels[j].labelname) = uppercase(loadbinary[i].address) then
            begin
              ok1 := true;
              break;
            end;

        if not ok1 then
          for j := 0 to length(allocs)-1 do
            if uppercase(allocs[j].varname) = uppercase(loadbinary[i].address) then
            begin
              ok1 := true;
              break;
            end;

        {$ifndef net}
        if not ok1 then
          for j := 0 to length(kallocs)-1 do
            if uppercase(kallocs[j].varname) = uppercase(loadbinary[i].address) then
            begin
              ok1 := true;
              break;
            end;
        {$endif}

        if not ok1 then
          for j := 0 to length(defines)-1 do
            if uppercase(defines[j].name) = uppercase(loadbinary[i].address) then
            begin
              try
                test_ptr := symhandler.get_address_from_name(defines[j].whatever);
                ok1 := true;
              except
              end;
              break;
            end;

        if not ok1 then raise e_assembler_exception.create(Format(rs_the_address_in_loadbinary_is_not_valid, [loadbinary[i].address, loadbinary[i].filename]));

      end;

    if syntaxcheckonly then
      exit(true);

    {$ifndef jni}
    if popupmessages and (messagedlg(rs_this_code_can_be_injected_are_you_sure, mtConfirmation, [mbyes, mbno], 0) <> mryes) then exit;
    {$endif}

    if length(allocs)>0 then
    begin
      k := length(allocs);

      i := 0;
      while i<k do
      begin
        if allocs[i].varname.StartsWith('ceinternal_autofree') then
        begin
          tempalloc := allocs[i];
          for j := i to length(allocs)-2 do
            allocs[j] := allocs[j+1];

          allocs[length(allocs)-1] := tempalloc;
          dec(k);
        end
        else inc(i);
      end;

      j := 0;
      prefered := allocs[0].prefered;
      protection := allocs[0].protection;
      x := allocs[0].size;

      for i := 1 to length(allocs)-1 do
      begin

        if allocs[i].protection <> protection then
        begin
          {$ifdef windows}
          if (x and $fff>0) then
          begin
            y := $1000- (x and $fff);
            inc(x, y);
            inc(allocs[i-1].size, y);
          end;
          {$else}
          if (x and (getPageSize-1)>0) then
          begin
            y := getPageSize- (x and (getPageSize-1));
            inc(x, y);
            inc(allocs[i-1].size, y);
          end;
          {$endif}

          protection := allocs[i].protection;
        end;

        if (allocs[i].prefered <> 0) then
        begin
          if prefered = 0 then
            prefered := allocs[i].prefered;

          if (prefered <> allocs[i].prefered) then
          begin

            if x>0 then
            begin
              k := 10;
              allocs[j].address := 0;
              while (k>0) and (allocs[j].address = 0) do
              begin

                if (prefered = 0) and (j>0) then
                  prefered := allocs[j-1].address;

                oldprefered := prefered;
                prefered := ptrUint(find_free_block_for_region(prefered, x));

                if (prefered = 0) and (oldprefered <> 0) then
                  prefered := oldprefered;

                if system_supports_writable_executable_memory then
                  allocs[j].address := ptrUint(virtualallocex(processhandle, pointer(prefered), x, MEM_RESERVE or MEM_COMMIT, PAGE_EXECUTE_READWRITE))
                else
                  allocs[j].address := ptrUint(virtualallocex(processhandle, pointer(prefered), x, MEM_RESERVE or MEM_COMMIT, PAGE_READWRITE));
                if allocs[j].address = 0 then
                begin
                  OutputDebugString(rs_failure_to_allocate_memory+' 1');
                  inc(prefered, 65536);
                end;

                dec(k);
              end;

              if allocs[j].address = 0 then
                allocs[j].address := last_chance_alloc_prefered(prefered, x, protection);

              if allocs[j].address = 0 then
              begin
                if warn_on_nearby_allocation_failure then
                begin
                  with t_alloc_warn.create do
                  begin
                    if allocs[j].prefered <> 0 then
                      preferedaddress := allocs[j].prefered
                    else
                      preferedaddress := prefered;

                    warn;
                    free;
                  end;
                end;

                if nearby_allocation_failure_fatal then
                  raise e_assembler_exception.create(format(rs_failure_alloc, [prefered, allocs[j].varname]))
                else
                begin
                  if system_supports_writable_executable_memory then
                    allocs[j].address := ptrUint(virtualallocex(processhandle, nil, x, MEM_RESERVE or MEM_COMMIT, PAGE_EXECUTE_READWRITE))
                  else
                    allocs[j].address := ptrUint(virtualallocex(processhandle, nil, x, MEM_RESERVE or MEM_COMMIT, PAGE_READWRITE));
                end;
              end;

              if allocs[j].address = 0 then raise e_assembler_exception.create(rs_failure_to_allocate_memory);

              for k := j+1 to i-1 do
                allocs[k].address := allocs[k-1].address+allocs[k-1].size;
              x := 0;
            end;

            j := i;
            prefered := allocs[i].prefered;
            protection := allocs[i].protection;
          end;

        end;

        inc(x, allocs[i].size);
      end;

      if x>0 then
      begin
        k := 10;
        allocs[j].address := 0;

        while (k>0) and (allocs[j].address = 0) do
        begin
          i := 0;

          if (prefered = 0) and (j>0) then
            prefered := allocs[j-1].address;

          oldprefered := prefered;
          prefered := ptrUint(find_free_block_for_region(prefered, x));

          if (prefered = 0) and (oldprefered <> 0) then
            prefered := oldprefered;

          if system_supports_writable_executable_memory then
            allocs[j].address := ptrUint(virtualallocex(processhandle, pointer(prefered), x, MEM_RESERVE or MEM_COMMIT, PAGE_EXECUTE_READWRITE))
          else
            allocs[j].address := ptrUint(virtualallocex(processhandle, pointer(prefered), x, MEM_RESERVE or MEM_COMMIT, PAGE_READWRITE));

          if allocs[j].address = 0 then
          begin
            OutputDebugString(rs_failure_to_allocate_memory+' 3 (prefered='+inttohex(prefered, 8)+')');
            inc(prefered, 65536);
          end;
          dec(k);
        end;

        if allocs[j].address = 0 then
          allocs[j].address := last_chance_alloc_prefered(prefered, x, protection);

        if allocs[j].address = 0 then
        begin
          if warn_on_nearby_allocation_failure then
          begin
            with t_alloc_warn.create do
            begin
              if allocs[j].prefered <> 0 then
                preferedaddress := allocs[j].prefered
              else
                preferedaddress := prefered;
              warn;
              free;
            end;
          end;

          if nearby_allocation_failure_fatal then
            raise e_assembler_exception.create(format(rs_failure_alloc, [prefered, allocs[j].varname]))
          else
          begin
            if system_supports_writable_executable_memory then
              allocs[j].address := ptrUint(virtualallocex(processhandle, nil, x, MEM_RESERVE or MEM_COMMIT, PAGE_EXECUTE_READWRITE))
            else
              allocs[j].address := ptrUint(virtualallocex(processhandle, nil, x, MEM_RESERVE or MEM_COMMIT, PAGE_READWRITE));
          end;
        end;

        if allocs[j].address = 0 then raise e_assembler_exception.create(rs_failure_to_allocate_memory);

        for i := j+1 to length(allocs)-1 do
          allocs[i].address := allocs[i-1].address+allocs[i-1].size;

      end;

      for i := 0 to length(allocs)-1 do
      begin
        if (not system_supports_writable_executable_memory) or (allocs[i].protection <> PAGE_EXECUTE_READWRITE) then
          VirtualProtectEx(processhandle, pointer(allocs[i].address), allocs[i].size, allocs[i].protection, protection);
      end;
    end;

    {$ifdef windows}
    {$ifndef net}
    if length(kallocs)>0 then
    begin
      x := 0;
      for i := 0 to length(kallocs)-1 do
       inc(x, kallocs[i].size);

      kallocs[0].address := ptrUint(KernelAlloc(x));

      for i := 1 to length(kallocs)-1 do
        kallocs[i].address := kallocs[i-1].address+kallocs[i-1].size;
    end;
    {$endif}
    {$endif}

    setlength(assembled, 0);
    currentlinenr := 0;
    try
      for i := 0 to length(assemblerlines)-1 do
      begin
        currentline := assemblerlines[i].line;
        currentlinenr := assemblerlines[i].linenr;

        createthreadandwaitid := -1;
        for j := 0 to length(createthreadandwait)-1 do
        begin
          if (i>createthreadandwait[j].position) or (i = length(Assemblerlines)-1) then
            createthreadandwaitid := j;
        end;

        {$ifndef jni}
        if length(currentline)>0 then
        begin
          currentlinep := @currentline[1];
          pluginhandler.handle_auto_assembler_plugin(@currentlinep, 2, aaid);
          currentline := currentlinep;
        end;
        {$endif}

        tokenize(currentline, tokens);
        for j := 0 to length(allocs)-1 do
          currentline := replacetoken(currentline, allocs[j].varname, IntToHex(allocs[j].address, 8));

        for j := 0 to length(kallocs)-1 do
          currentline := replacetoken(currentline, kallocs[j].varname, IntToHex(kallocs[j].address, 8));

        for j := 0 to length(defines)-1 do
          currentline := replacetoken(currentline, defines[j].name, defines[j].whatever);

        ok1 := false;
        if currentline[length(currentline)] <> ':' then
        begin
          for j := 0 to length(labels)-1 do
          begin
            if (tokencheck(currentline, labels[j].labelname)) then
            begin
              if not labels[j].defined then
              begin

                s1 := replacetoken(currentline, labels[j].labelname, IntToHex(currentaddress, 8));

                if processhandler.system_architecture = arch_arm then
                begin
                  currentline := replacetoken(currentline, labels[j].labelname, IntToHex(currentaddress+$4FFFFF8, 8));
                end
                else
                begin
                  if (processhandler.is64Bit) then
                  begin

                    mustbefar := false;
                    for l := i+1 to length(assemblerlines)-1 do
                    begin
                      currentline2 := assemblerlines[l].line;
                      if currentline2 = labels[j].labelname+':' then break;

                      if currentline2[length(currentline2)] = ':' then
                      begin
                        for k := 0 to length(defines)-1 do
                          currentline2 := replacetoken(currentline2, defines[k].name, defines[k].whatever);

                        s2 := copy(currentline2, 1, length(currentline2)-1);
                        for k := 0 to length(allocs)-1 do
                        begin
                          if allocs[k].varname = s2 then
                          begin
                            if currentaddress>allocs[k].address then
                              diff := currentaddress-allocs[k].address
                            else
                              diff := allocs[k].address-currentaddress;

                            if diff >= $80000000 then
                            begin
                              mustbefar := true;
                              break;
                            end;
                          end;
                        end;

                        if mustbefar then break;

                        for k := 0 to length(kallocs)-1 do
                        begin
                          if kallocs[k].varname = s2 then
                          begin
                            if currentaddress>kallocs[k].address then
                              diff := currentaddress-kallocs[k].address
                            else
                              diff := kallocs[k].address-currentaddress;

                            if diff >= $80000000 then
                            begin
                              mustbefar := true;
                              break;
                            end;
                          end;
                        end;

                        if mustbefar then break;

                        ok1 := false;
                        for k := 0 to length(labels)-1 do
                        begin
                          if labels[k].labelname = s2 then
                          begin
                            ok1 := true;
                            break;
                          end;
                        end;

                        if ok1 then continue;

                        try
                          test_ptr := get_address_from_script(s2);
                          if test_ptr = 0 then
                            test_ptr := symhandler.get_address_from_name(s2);

                          if currentaddress>test_ptr then
                            diff := currentaddress-test_ptr
                          else
                            diff := test_ptr-currentaddress;

                          if diff >= $80000000 then
                          begin
                            mustbefar := true;
                            break;
                          end;

                        except
                          mustbefar := true;
                        end;

                        if mustbefar then break;
                      end;
                    end;

                    if not mustbefar then
                    begin
                      if data_for_aa_code_pass2.cdata.cscript <> nil then
                      begin
                        for k := 0 to length(data_for_aa_code_pass2.cdata.symbols)-1 do
                        begin
                          if lowercase(labels[j].labelname) = lowercase(data_for_aa_code_pass2.cdata.symbols[k].name) then
                          begin
                            test_ptr := get_address_from_script('ceinternal_autofree_ccode');
                            if currentaddress>test_ptr then
                              diff := currentaddress-test_ptr
                            else
                              diff := test_ptr-currentaddress;

                            if diff >= $80000000 then
                              mustbefar := true;

                            break;
                          end;
                        end;
                      end;
                    end;

                    if mustbefar then
                      currentline := replacetoken(currentline, labels[j].labelname, IntToHex(currentaddress+$2000FFFFF, 8))
                    else
                      currentline := replacetoken(currentline, labels[j].labelname, IntToHex(currentaddress+$FFFFF, 8));
                  end
                  else
                    currentline := replacetoken(currentline, labels[j].labelname, IntToHex(currentaddress+$FFFFF, 8));
                end;

                setlength(assembled, length(assembled)+1);
                assembled[length(assembled)-1].createthreadandwait := createthreadandwaitid;
                assembled[length(assembled)-1].address := currentaddress;
                ok1 := assemble(currentline, currentaddress, assembled[length(assembled)-1].bytes, apnone, true);
                a := length(assembled[length(assembled)-1].bytes);
                ok2 := assemble(s1, currentaddress, assembled[length(assembled)-1].bytes, apnone, true);
                b := length(assembled[length(assembled)-1].bytes);

                if not (ok1 or ok2) then
                  raise exception.create(assemblerlines[l].line+' can not be assembled');

                if a>b then
                  assemble(currentline, currentaddress, assembled[length(assembled)-1].bytes);

                setlength(labels[j].references, length(labels[j].references)+1);
                labels[j].references[length(labels[j].references)-1] := length(assembled)-1;

                setlength(labels[j].references2, length(labels[j].references2)+1);
                labels[j].references2[length(labels[j].references2)-1] := i;

                inc(currentaddress, length(assembled[length(assembled)-1].bytes));
                ok1 := true;
              end else currentline := replacetoken(currentline, labels[j].labelname, IntToHex(labels[j].address, 8));

            end;
          end;
        end;

        if ok1 then continue;

        if currentline[length(currentline)] = ':' then
        begin
          ok1 := false;
          for j := 0 to length(labels)-1 do
          begin
            if i = labels[j].assemblerline then
            begin
              if labels[j].defined then
              begin
                currentaddress := labels[j].address
              end
              else
              begin
                labels[j].address := currentaddress;
                labels[j].defined := true;
              end;
              ok1 := true;

              for k := 0 to length(labels[j].references)-1 do
              begin
                a := length(assembled[labels[j].references[k]].bytes);
                s1 := replacetoken(assemblerlines[labels[j].references2[k]].line, labels[j].labelname, IntToHex(labels[j].address, 8));
                {$ifdef cpu64}
                if processhandler.is64Bit then
                  ok1 := assemble(s1, assembled[labels[j].references[k]].address, assembled[labels[j].references[k]].bytes)
                else
                {$endif}
                  ok1 := assemble(s1, assembled[labels[j].references[k]].address, assembled[labels[j].references[k]].bytes, ap_long);

                if not ok1 then raise exception.create(format(rs_failure_assembling, [s1, assembled[labels[j].references[k]].address]));

                b := length(assembled[labels[j].references[k]].bytes);
                setlength(assembled[labels[j].references[k]].bytes, a);

                if b>a then
                begin
                  raise exception.create('Assembler error. The generated instruction referencing a label ended up bigger than expected. Try using the far indicator');
                end;

                if (b<a) and (a<12) then
                begin
                  assemble(s1, assembled[labels[j].references[k]].address, nops, ap_long);
                  if length(nops) = a then
                  begin
                    copymemory(@assembled[labels[j].references[k]].bytes[0], @nops[0], a);
                    b := a;
                  end;

                end;

                if processhandler.system_architecture = arch_arm then
                begin
                  for l := 0 to ((a-b+3) div 4)-1 do
                    pdword(@assembled[labels[j].references[k]].bytes[b+l*4])^ := $e1a00000;
                end
                else
                begin
                  assemble('nop '+inttohex(a-b, 1), 0, nops);

                  for l := b to a-1 do
                    assembled[labels[j].references[k]].bytes[l] := nops[l-b];

                end;
              end;

              break;
            end;
          end;
          if ok1 then continue;

          try
            currentaddress := symhandler.get_address_from_name(copy(currentline, 1, length(currentline)-1));
            continue;
          except
            raise e_assembler_exception.create(rs_this_address_specifier_is_not_valid);
          end;
        end;

        setlength(assembled, length(assembled)+1);
        assembled[length(assembled)-1].address := currentaddress;
        assembled[length(assembled)-1].createthreadandwait := createthreadandwaitid;

        if (currentline <> '') and (currentline[1] = '<') then
        begin

          if copy(currentline, 1, 8) = '<READMEM' then
          begin
            sscanf(currentline, '<READMEM%d>', [@l]);
            setlength(assembled[length(assembled)-1].bytes, readmems[l].bytelength);
            CopyMemory(@assembled[length(assembled)-1].bytes[0], readmems[l].bytes, readmems[l].bytelength);
          end
          {$ifdef onebytejumps}
          else
          if copy(currentline, 1, 6) = '<JMP1 ' then
          begin
            s1 := copy(currentline, 7);
            s1 := copy(s1, 1, length(s1)-1);

            setlength(onebytejumps, length(onebytejumps)+1);
            onebytejumps[length(onebytejumps)-1].destinationlabel := s1;
            onebytejumps[length(onebytejumps)-1].originaddress := currentaddress;

            setlength(assembled[length(assembled)-1].bytes, 1);
            assembled[length(assembled)-1].bytes[0] := $cc;
          end
          {$endif}
          else
          begin
            assemble(currentline, currentaddress, assembled[length(assembled)-1].bytes);
          end;
        end
        else
        begin
          if not assemble(currentline, currentaddress, assembled[length(assembled)-1].bytes) then
            raise exception.create(Format(rs_failure_assembling, [currentline, currentaddress]));
        end;

        inc(currentaddress, length(assembled[length(assembled)-1].bytes));
      end;

    except
      on e:exception do
        raise e_assembler_exception.create(inttostr(currentlinenr)+':'+e.message);
    end;

    ok2 := true;

    if system_supports_writable_executable_memory then
    begin
      for i := 0 to length(full_access)-1 do
      begin
        virtualprotectex(processhandle, pointer(full_access[i].address), full_access[i].size, PAGE_EXECUTE_READWRITE, op);

        {$ifdef windows}
        if (full_access[i].address>$80000000) and (dbk_loaded) then
          MakeWritable(full_access[i].address, (full_access[i].size div 4096)*4096, false);
        {$endif}
      end;
    end;

    if length(loadbinary)>0 then
    begin
      for i := 0 to length(loadbinary)-1 do
      begin
        test_ptr := get_address_from_script(loadbinary[i].address);

        if test_ptr <> 0 then
        begin
          binaryfile := tmemorystream.Create;
          try
            binaryfile.LoadFromFile(loadbinary[i].filename);
            if (current_debugger_interface is tgdb_server_debugger_interface) and gdb_write_process_memory_code_only then
              ok2 := tgdb_server_debugger_interface(current_debugger_interface).writeBytes(test_ptr, binaryfile.Memory, binaryfile.size)
            else
              ok2 := writeprocessmemory(processhandle, pointer(test_ptr), binaryfile.Memory, binaryfile.Size, x);
          finally
            binaryfile.free;
          end;
        end
        else
          raise exception.create('Failure ');
      end;
    end;

    if data_for_aa_code_pass2.cdata.cscript <> nil then
    begin
      data_for_aa_code_pass2.cdata.address := get_address_from_script('ceinternal_autofree_ccode');
      for i := 0 to length(data_for_aa_code_pass2.cdata.references)-1 do
      begin
        data_for_aa_code_pass2.cdata.references[i].address := get_address_from_script(data_for_aa_code_pass2.cdata.references[i].name);
        if data_for_aa_code_pass2.cdata.references[i].address = 0 then
        begin
          OutputDebugString('Failure getting reference for '+data_for_aa_code_pass2.cdata.references[i].name);
        end;
      end;

      if disableinfo <> nil then
        auto_assembler_code_pass2(data_for_aa_code_pass2, disableinfo.ccodesymbols)
      else
        auto_assembler_code_pass2(data_for_aa_code_pass2, nil);

      if disableinfo <> nil then
      begin
        if targetself then
          selfsymhandler.add_symbol_list(disableinfo.ccodesymbols)
        else
          symhandler.add_symbol_list(disableinfo.ccodesymbols);

        disableinfo.source_code_info := data_for_aa_code_pass2.cdata.source_code_info;

        if disableinfo.source_code_info <> nil then
          disableinfo.source_code_info.register;
      end
      else
      begin
        freeandnil(data_for_aa_code_pass2.cdata.source_code_info);
      end;

      for j := 0 to length(labels)-1 do
      begin
        if labels[j].afterccode then
        begin
          ok1 := false;
          for k := 0 to length(data_for_aa_code_pass2.cdata.symbols)-1 do
          begin
            if labels[j].labelname = data_for_aa_code_pass2.cdata.symbols[k].name then
            begin
              labels[j].address := data_for_aa_code_pass2.cdata.symbols[k].address;
              labels[j].defined := true;
              ok1 := labels[j].address <> 0;
              break;
            end;
          end;
          if not ok1 then raise exception.create('Failure getting the address for c-symbol '+labels[j].labelname);

          for k := 0 to length(labels[j].references)-1 do
          begin
            a := length(assembled[labels[j].references[k]].bytes);
            s1 := replacetoken(assemblerlines[labels[j].references2[k]].line, labels[j].labelname, IntToHex(labels[j].address, 8));
            {$ifdef cpu64}
            if processhandler.is64Bit then
              assemble(s1, assembled[labels[j].references[k]].address, assembled[labels[j].references[k]].bytes)
            else
            {$endif}
            assemble(s1, assembled[labels[j].references[k]].address, assembled[labels[j].references[k]].bytes, ap_long);

            b := length(assembled[labels[j].references[k]].bytes);
            setlength(assembled[labels[j].references[k]].bytes, a);

            if (b<a) and (a<12) then
            begin
              assemble(s1, assembled[labels[j].references[k]].address, nops, ap_long);
              if length(nops) = a then
              begin
                copymemory(@assembled[labels[j].references[k]].bytes[0], @nops[0], a);
                b := a;
              end;
            end;

            if processhandler.system_architecture = arch_arm then
            begin
              for l := 0 to ((a-b+3) div 4)-1 do
                pdword(@assembled[labels[j].references[k]].bytes[b+l*4])^ := $e1a00000;
            end
            else
            begin
              assemble('nop '+inttohex(a-b, 1), 0, nops);

              for l := b to a-1 do
                assembled[labels[j].references[k]].bytes[l] := nops[l-b];
            end;
          end;
        end;
      end;
    end;

    if (length(exceptionlist)>0) {$ifdef onebytejumps}or (length(onebytejumps)>0){$endif} then
      initialize_auto_assembler_exception_handler;

    if length(exceptionlist)>0 then
      for i := length(exceptionlist)-1 downto 0 do
        auto_assembler_exception_handler_add_exception_range(get_address_from_script(exceptionlist[i].trylabel), get_address_from_script(exceptionlist[i].exceptlabel));

    {$ifdef onebytejumps}
    if length(onebytejumps)>0 then
      for i := 0 to length(onebytejumps)-1 do
        auto_assembler_exception_handler_add_change_rip_entry(onebytejumps[i].originaddress, get_address_from_script(onebytejumps[i].destinationlabel));
    {$endif}

    if (length(exceptionlist)>0) {$ifdef onebytejumps}or (length(onebytejumps)>0){$endif} then
      auto_assembler_exception_handler_apply_changes;

    {$ifdef windows}

    connection := getconnection;
    if connection <> nil then
      connection.begin_write_process_memory;
    {$endif}

    j := 0;
    for i := 1 to length(assembled)-1 do
    begin
      if assembled[i].address = assembled[j].address+length(assembled[j].bytes) then
      begin
        k := length(assembled[j].bytes);
        setlength(assembled[j].bytes, k+length(assembled[i].bytes));
        copymemory(@assembled[j].bytes[k], @assembled[i].bytes[0], length(assembled[i].bytes));

        assembled[j].createthreadandwait := max(assembled[j].createthreadandwait, assembled[i].createthreadandwait);

        setlength(assembled[i].bytes, 0);
        assembled[i].address := 0;
        assembled[i].createthreadandwait := -1;
      end
      else
      begin
        j := i;
      end;
    end;

    if (not system_supports_writable_executable_memory) and (not skip_virtual_protect_ex) and (ProcessID <> GetCurrentProcessId) then
    begin
      if (current_debugger_interface is tgdb_server_debugger_interface) then
        tgdb_server_debugger_interface(current_debugger_interface).suspend_process
      else
        ntsuspendProcess(processhandle);
    end;

    for i := 0 to length(assembled)-1 do
    begin
      if length(assembled[i].bytes) = 0 then continue;

      test_ptr := assembled[i].address;

      op := 0;
      if system_supports_writable_executable_memory or skip_virtual_protect_ex then
        vpe := (not skip_virtual_protect_ex) and virtualprotectex(processhandle, pointer(test_ptr), length(assembled[i].bytes), PAGE_EXECUTE_READWRITE, op)
      else
        vpe := (not skip_virtual_protect_ex) and virtualprotectex(processhandle, pointer(test_ptr), length(assembled[i].bytes), PAGE_READWRITE, op);

      if vpe then
        outputdebugstring('autoassemble: original protection was '+op.ToString);

      if (current_debugger_interface is tgdb_server_debugger_interface) and gdb_write_process_memory_code_only then
        ok1 := tgdb_server_debugger_interface(current_debugger_interface).writeBytes(test_ptr, @assembled[i].bytes[0], length(assembled[i].bytes))
      else
        ok1 := {$ifdef windows}WriteProcessMemoryWithCloakSupport{$else}WriteProcessMemory{$endif}(processhandle, pointer(test_ptr), @assembled[i].bytes[0], length(assembled[i].bytes), x);

      if vpe then
        virtualprotectex(processhandle, pointer(test_ptr), length(assembled[i].bytes), op, op2);

      if not ok1 then ok2 := false;

      if ok2 and (assembled[i].createthreadandwait <> -1) then
      begin
        for j := 0 to assembled[i].createthreadandwait do
        begin
          if createthreadandwait[j].position <> -1 then
            handle_create_thread_and_wait(j);
        end;
      end;
    end;

    if (not system_supports_writable_executable_memory) and (not skip_virtual_protect_ex) and (ProcessID <> GetCurrentProcessId) then
    begin
      if (current_debugger_interface is tgdb_server_debugger_interface) then
        tgdb_server_debugger_interface(current_debugger_interface).resume_process
      else
        ntresumeProcess(processhandle);
    end;

    {$ifdef windows}
    if connection <> nil then
    begin
      if not connection.end_write_process_memory then
        ok2 := false;
    end;
    {$endif}

    for i := 0 to length(createthreadandwait)-1 do
    begin
      if createthreadandwait[i].position <> -1 then
        handle_create_thread_and_wait(i);
    end;

    if not ok2 then
    begin
      {$ifndef jni}
      if popupmessages then showmessage(rs_not_all_instructions_could_be_injected)
      else
      begin
        if memrec <> nil then
          raise exception.create(rs_not_all_instructions_could_be_injected);
      end;
      {$endif}

    end
    else
    begin
      if disableinfo <> nil then
      begin
        for i := 0 to length(disableinfo.allocs)-1 do
        begin
          if disableinfo.allocs[i].varname.StartsWith('ceinternal_autofree') then
          begin
            ok1 := false;
            for j := 0 to length(dealloc)-1 do
            begin
              if dealloc[j] = disableinfo.allocs[i].address then
              begin
                ok1 := true;
                break;
              end;
            end;

            if not ok1 then
            begin
              j := length(dealloc);
              setlength(dealloc, j+1);
              dealloc[j] := disableinfo.allocs[i].address;
            end;
          end;
        end;

        if (length(dealloc)>0) and (length(dealloc) = length(disableinfo.allocs)) then
        begin
          {$ifdef cpu64}
          baseaddress := ptrUint($FFFFFFFFFFFFFFFF);
          {$else}
          baseaddress := $FFFFFFFF;
          {$endif}

          for i := 0 to length(disableinfo.allocs)-1 do
          begin
            virtualfreeex(processhandle, pointer(dealloc[i]), 0, MEM_RELEASE);
            if (not targetself) and allocs_add_to_unexpected_exception_list then
              remove_unexpected_exception_region(dealloc[i], 0);
          end;

          disableinfo.ccodesymbols.clear;
          disableinfo.ccodesymbols.unregister_list;

          freeandnil(disableinfo.source_code_info);
        end;

        setlength(disableinfo.allocs, length(allocs));
        for i := 0 to length(allocs)-1 do
          disableinfo.allocs[i] := allocs[i];

        if (length(disableinfo.exceptions)>0) and (auto_assembler_exception_handler_has_entries) then
        begin
          for i := 0 to length(disableinfo.exceptions)-1 do
            auto_assembler_exception_handler_remove_exception_range(disableinfo.exceptions[i]);

          auto_assembler_exception_handler_apply_changes;
        end;

        setlength(disableinfo.exceptions, length(exceptionlist));
        for i := 0 to length(disableinfo.exceptions)-1 do
          disableinfo.exceptions[i] := get_address_from_script(exceptionlist[i].trylabel);
      end;

      for i := 0 to length(deletesymbollist)-1 do
        symhandler.delete_userdefined_symbol(deletesymbollist[i]);

      for i := 0 to length(add_symbol_list)-1 do
      begin
        ok1 := false;
        for j := 0 to length(allocs)-1 do
          if uppercase(add_symbol_list[i]) = uppercase(allocs[j].varname) then
          begin
            try
              symhandler.delete_userdefined_symbol(add_symbol_list[i]);
              symhandler.add_userdefined_symbol(inttohex(allocs[j].address, 8), add_symbol_list[i], true);
              ok1 := true;
            except
            end;

            break;
          end;

        if not ok1 then
          for j := 0 to length(labels)-1 do
            if uppercase(add_symbol_list[i]) = uppercase(labels[j].labelname) then
            begin
              try
                symhandler.delete_userdefined_symbol(add_symbol_list[i]);
                symhandler.add_userdefined_symbol(inttohex(labels[j].address, 8), add_symbol_list[i], true);
                ok1 := true;
              except
              end;

            end;

        if not ok1 then
          for j := 0 to length(defines)-1 do
            if uppercase(add_symbol_list[i]) = uppercase(defines[j].name) then
            begin
              try
                symhandler.delete_userdefined_symbol(add_symbol_list[i]);
                symhandler.add_userdefined_symbol(defines[j].whatever, add_symbol_list[i], true);
                ok1 := true;
              except
              end;
            end;
      end;

      if length(createthread)>0 then
      begin
        for i := 0 to length(createthread)-1 do
        begin
          test_ptr := get_address_from_script(createthread[i]);
          ok1 := test_ptr <> 0;

          if ok1 then
          begin
            try
              threadhandle := createremotethread(processhandle, nil, 0, pointer(test_ptr), nil, 0, bw);
              ok2 := threadhandle>0;

              if ok2 then
                closehandle(threadhandle);
            finally
            end;
          end;
        end;
      end;

      if disableinfo <> nil then
      begin
        for i := 0 to length(labels)-1 do
          disableinfo.allsymbols.AddObject(labels[i].labelname, tobject(labels[i].address));

        for i := 0 to length(allocs)-1 do
          disableinfo.allsymbols.AddObject(allocs[i].varname, tobject(allocs[i].address));

        for i := 0 to length(kallocs)-1 do
          disableinfo.allsymbols.AddObject(kallocs[i].varname, tobject(kallocs[i].address));

        for i := 0 to length(defines)-1 do
        begin
          test_ptr := symhandler.get_address_from_name(defines[i].whatever, false, ok1);
          if not ok1 then
            disableinfo.allsymbols.AddObject(defines[i].name, tobject(test_ptr));
        end;
      end;

      {$IFNDEF jni}
      if popupmessages then
      begin
        test_ptr := 0;

        s1 := '';
        for i := 0 to length(globalallocs)-1 do
        begin
          if test_ptr = 0 then test_ptr := globalallocs[i].address;

          s1 := s1+#13#10+globalallocs[i].varname+'='+IntToHex(globalallocs[i].address, 8);
        end;

        for i := 0 to length(allocs)-1 do
        begin
          if allocs[i].varname.StartsWith('ceinternal_') then continue;

          if test_ptr = 0 then test_ptr := allocs[i].address;
          s1 := s1+#13#10+allocs[i].varname+'='+IntToHex(allocs[i].address, 8);
        end;

        if length(kallocs)>0 then
        begin
          if test_ptr = 0 then test_ptr := kallocs[i].address;

          s1 := #13#10+rs_the_following_kernel_addresses_where_allocated+':';
          for i := 0 to length(kallocs)-1 do
            s1 := s1+#13#10+kallocs[i].varname+'='+IntToHex(kallocs[i].address, 8);
        end;

        if (test_ptr = 0) or (oldaamessage) then
          showmessage(rs_the_code_injection_was_successfull+s1)
        else
        begin
          if MessageDlg(rs_the_code_injection_was_successfull+s1+#13#10+rs_go_to+inttohex(test_ptr, 8)+'?', mtInformation, [mbYes, mbNo], 0, mbno) = mrYes then
          begin
            memory_browser.disassemblerview.selected_address := test_ptr;
            memory_browser.show;
          end;
        end;
      end;
      {$ENDIF}
    end;

    result := ok2;

    if result and allocs_add_to_unexpected_exception_list and (not targetself) then
    begin
      for i := 0 to length(allocs)-1 do
        add_unexpected_exception_region(allocs[i].address, allocs[i].size);
    end;

  finally
    if data_for_aa_code_pass2.cdata.cscript <> nil then
      freeandnil(data_for_aa_code_pass2.cdata.cscript);

    for i := 0 to length(assembled)-1 do
      setlength(assembled[i].bytes, 0);

    setlength(assembled, 0);

    for i := 0 to length(readmems)-1 do
      if readmems[i].bytes <> nil then
      begin
        freememandnil(readmems[i].bytes);

      end;

    setlength(readmems, 0);

    if tokens <> nil then
      freeandnil(tokens);

    {$IFNDEF jni}
    if pluginhandler <> nil then
      pluginhandler.handle_auto_assembler_plugin(@currentlinep, 3, aaid);

    if targetself then
    begin
      processhandler.processid := oldprocessid;
      processhandler.processhandle := oldhandle;
      symhandler := oldsymhandler;
    end;
    {$ENDIF}

    if potentiallabels <> nil then
      freeandnil(potentiallabels);
  end;
end;

function getenableanddisablepos(code:tstrings;var enablepos, disablepos: integer): boolean;
var i, j: integer;
    currentline: string;
begin
  result := false;
  enablepos := -1;
  disablepos := -1;

  for i := 0 to code.Count-1 do
  begin
    currentline := code[i];
    j := pos('//', currentline);
    if j>0 then
      currentline := copy(currentline, 1, j-1);

    while (length(currentline)>0) and (currentline[1] = ' ') do currentline := copy(currentline, 2, length(currentline)-1);
    while (length(currentline)>0) and (currentline[length(currentline)] = ' ') do currentline := copy(currentline, 1, length(currentline)-1);

    if length(currentline) = 0 then continue;
    if copy(currentline, 1, 2) = '//' then continue;

    if (uppercase(currentline)) = '[ENABLE]' then
    begin
      result := true;
      if enablepos <> -1 then
      begin
        enablepos := -2;
        exit;
      end;

      enablepos := i;
    end;

    if (uppercase(currentline)) = '[DISABLE]' then
    begin
      if disablepos <> -1 then
      begin
        disablepos := -2;
        exit;
      end;

      disablepos := i;
    end;

  end;
end;

procedure get_enable_or_disable_script(code: TStrings; newscript: tstrings; enablescript: boolean);
var
  i: integer;
  insideenable: boolean;
  insidedisable: boolean;
begin
  insideenable := false;
  insidedisable := false;

  for i := 0 to code.Count-1 do
  begin
    if (uppercase(trim(code[i]))) = '[ENABLE]' then
    begin
      insideenable := true;
      insidedisable := false;
      continue;
    end;

    if (uppercase(trim(code[i]))) = '[DISABLE]' then
    begin
      insideenable := false;
      insidedisable := true;
      continue;
    end;

    if ((not insideenable) and (not insidedisable)) or
       (insideenable and enablescript) or
       (insidedisable and not enablescript) then newscript.AddObject(code[i], code.Objects[i]);

  end;

end;

procedure strip_cp_uspecific_code(code: tstrings; strip32bit: boolean);
var i: integer;
  s: string;
  inexcludedbitblock: boolean;

begin
  inexcludedbitblock := false;
  for i := 0 to code.Count-1 do
  begin
    s := uppercase(Trim(code[i]));

    if s = '[32-BIT]' then
    begin
      if strip32bit then
        inexcludedbitblock := true;

      code[i] := ' ';
    end;

    if s = '[/32-BIT]' then
    begin
      if strip32bit then
        inexcludedbitblock := false;

      code[i] := ' ';
    end;

    if s = '[64-BIT]' then
    begin
      if not strip32bit then
        inexcludedbitblock := true;

      code[i] := ' ';
    end;

    if s = '[/64-BIT]' then
    begin
      if not strip32bit then
        inexcludedbitblock := false;
      code[i] := ' ';
    end;

    if inexcludedbitblock then
      code[i] := ' ';

  end;
end;

function auto_assemble(code: Tstrings; popupmessages, enable, syntaxcheckonly, targetself: boolean; disableinfo: t_disable_info = nil; memrec: t_memory_record = nil): boolean; overload;
var tempstrings: tstringlist;
    i, j: integer;
    currentline: string;
    enablepos, disablepos: integer;

    strip32bitcode: boolean;
begin
  for i := 0 to code.Count-1 do
    code.Objects[i] := pointer(i+1);

  getenableanddisablepos(code, enablepos, disablepos);

  result := false;

  if enablepos = -2 then
  begin
    raise e_assembler_exception.create(rs_you_can_only_have_one_enable_section);
  end;

  if disablepos = -2 then
  begin
    raise e_assembler_exception.create(rs_you_can_only_have_one_disable_section);
  end;

  tempstrings := tstringlist.create;
  try
    if (enablepos = -1) and (disablepos = -1) then
    begin
      tempstrings.AddStrings(code);
    end
    else
    begin
      if (enablepos = -1) then
      begin
        if not popupmessages then exit;
        raise e_assembler_exception.create(rs_you_havn_t_specified_a_enable_section);

      end;

      if (disablepos = -1) then
      begin
        if not popupmessages then exit;
        raise e_assembler_exception.create(rs_you_havn_t_specified_a_disable_section);

      end;

      if enable then
      begin
        get_enable_or_disable_script(code, tempstrings, true);
      end
      else
      begin
        get_enable_or_disable_script(code, tempstrings, false);
      end;
    end;

    strip32bitcode := processhandler.is64Bit;
    if targetself then
      strip32bitcode := {$ifdef cpu64}true{$else}false{$endif};

    strip_cp_uspecific_code(tempstrings, strip32bitcode);

    result := autoassemble2(tempstrings, popupmessages, syntaxcheckonly, targetself, disableinfo, memrec);
  finally
    tempstrings.Free;
  end;
end;

function auto_assemble(code: tstrings;popupmessages: boolean):boolean; overload;
begin
  result := auto_assemble(code, popupmessages, true, false, false);
end;

end.
