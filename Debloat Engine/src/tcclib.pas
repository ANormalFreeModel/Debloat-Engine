unit tcclib;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef windows}windows,{$endif}
  {$ifdef darwin}macport, dl,macportdefines, {$endif}
  Classes, SysUtils, syncobjs, maps, Math, Generics.Collections;

type
  ttcc_target = (x86_64, i386{$ifdef windows}, x86_64_sysv, i386_sysv{$endif} {$ifdef darwin},aarch64{$endif});
  ptcc_state = pointer;
  {$ifdef standalonetest}
  t_symbol_list_handler=pointer;
  {$endif}

  ttcc_region_info = record
    address: ptruint;
    size: integer;
    protection: dword;
  end;

  ttcc_region_list = specialize TList<ttcc_region_info>;

  ttcc_memorystream = class(TMemoryStream)
  private
    protections: array of ttcc_region_info;

    base: ptruint;
  protected
    function Realloc(var NewCapacity: PtrInt): Pointer; override;
  public
  end;

  tcc_stab_entry = packed record
    n_strx: integer;
    n_type: byte;
    n_other: byte;
    n_desc: word;
    n_value: dword;
  end;
  pcc_stab_entry = ^tcc_stab_entry;

  t_line_number_info = record
    address: ptruint;
    functionaddress: ptruint;
    linenr: integer;
    sourcecode: pchar;
    sourcefile: TStrings;
  end;
  p_line_number_info = ^t_line_number_info;

  t_local_variable_info = record
    Name: string;
    offset: integer;
    vartype: integer;
    is_pointer: boolean;
  end;

  t_source_code_info = class(TObject)
  private
    fprocessid: dword;
    address_to_line_number_info: tmap;
    sources: TStringList;
    minaddress: ptruint;
    maxaddress: ptruint;

    stabdata: pointer;
    stabsize: integer;
    stabstrsize: integer;

    stab: pcc_stab_entry;
    stabstr: pchar;

    fully_parsed: boolean;

    parsedsource: array of record
      sourcefile: string;
      minaddress: ptruint;
      maxaddress: ptruint;

      functions: array of record
        functionname: string;
        functionaddress: ptruint;
        functionstop: ptruint;

        lexblocks: array of record
          startaddress: ptruint;
          stop_address: ptruint;
          level: integer;
          end;

        stackvars: array of record
          varstr: string;
          varname: string;
          offset: integer;
          lexblock: integer;
          is_pointer: boolean;

          typenr: integer;
          end;

        parameters: array of record
          varstr: string;
          varname: string;
          offset: integer;

          typenr: integer;
          is_pointer: boolean;
          end;
        end;
      end;

    procedure AddSource(sourcefilename: string; sourcecode: TStrings);
    function GetSource(sourcefilename: string): TStrings;

    procedure parse_line_numbers(symbols: TStrings; stringsources: TStrings);
    procedure add_line_info(functionaddress, address: ptruint; linenr: integer;
      sourceline: string; sourcefile: TStrings);
  public
    procedure output_debug_info(o: TStrings);
    procedure parse_full_stab_data;

    function getLineInfo(address: ptruint): p_line_number_info;
    function getVariableInfo(varname: string; currentaddress: ptruint;
      out varinfo: t_local_variable_info): boolean;

    procedure getRange(out start: ptruint; out stop: ptruint);

    procedure Register;
    procedure unregister;

    property processID: dword read fProcessID;

    constructor Create;
    destructor Destroy; override;
  end;

  TOpenFileCallback = function(filename: pchar; openflag: integer): integer; stdcall;
  TReadFileCallback = function(fileHandle: integer; destination: pointer;
    max_char_count: integer): integer; stdcall;
  TCloseFileCallback = function(fileHandle: integer): integer; stdcall;

  TTCC = class(TObject)
  private
    cs: TCriticalSection; static;
    working: boolean;
    notworkingreason: string;

    new: function(): ptcc_state; cdecl;
    parse_args: function(s: ptcc_state; pargc: pinteger; pargv: pchar;
      optind: integer): integer; cdecl;
    set_options: procedure(s: ptcc_state; str: pchar); cdecl;
    set_lib_path: procedure(s: ptcc_state; path: pchar); cdecl;
    add_include_path: procedure(s: ptcc_state; path: pchar); cdecl;
    set_error_func: procedure(s: ptcc_state; error_opaque: pointer;
      function_to_call: pointer); cdecl;
    set_symbol_lookup_func: procedure(s: ptcc_state; userdata: pointer;
      function_to_call: pointer); cdecl;
    set_binary_writer_func: procedure(s: ptcc_state; userdata: pointer;
      function_to_call: pointer); cdecl;

    set_output_type: function(s: ptcc_state; output_type: integer): integer; cdecl;
    compile_string: function(s: ptcc_state; buf: pchar): integer; cdecl;

    get_symbol: function(s: ptcc_state; Name: pchar): pointer; cdecl;
    get_symbols: function(s: ptcc_state; userdata: pointer;
      function_to_call: pointer): pointer; cdecl;

    get_stab: function(s: ptcc_state; output: pointer; out outputlength: integer): integer; cdecl;

    Delete: procedure(s: ptcc_state); cdecl;
    add_file: function(s: ptcc_state; filename: pchar): integer; cdecl;
    output_file: function(s: ptcc_state; filename: pchar): integer; cdecl;

    relocate: function(s: ptcc_state; address: ptruint): integer; cdecl;

    add_symbol: function(s: ptcc_state; Name: pchar; val: pointer): integer; cdecl;
    install_filehook: procedure(open_file_call_back: TOpenFileCallback;
      read_file_callback: TReadFileCallback; close_file_callback: TCloseFileCallback); cdecl;

    procedure setup_compile_environment(s: ptcc_state; textlog: TStrings;
      targetself: boolean = False; no_debug: boolean = False);
    procedure parse_stab_data(s: ptcc_state; symbols: TStrings;
      source_code_info: t_source_code_info; stringsources: TStrings = nil);
  public
    function testcompile_script(script: string; var bytesize: integer;
      referenced_symbols: TStrings; symbols: TStrings; source_code_info: t_source_code_info = nil;
      textlog: TStrings = nil): boolean;
    function compileScript(script: string; address: ptruint; output: tstream;
      SymbolList: TStrings; region_list: ttcc_region_list = nil; source_code_info: t_source_code_info = nil;
      textlog: TStrings = nil; secondary_lookup_list: TStrings = nil; targetself: boolean = False): boolean;
    function compile_scripts(scripts: TStrings; address: ptruint; output: tstream;
      SymbolList: TStrings; region_list: ttcc_region_list = nil; source_code_info: t_source_code_info = nil;
      textlog: TStrings = nil; targetself: boolean = False): boolean;
    function compile_project(files: TStrings; address: ptruint; output: tstream;
      SymbolList: TStrings; region_list: ttcc_region_list = nil; source_code_info: t_source_code_info = nil;
      textlog: TStrings = nil; targetself: boolean = False): boolean;
    constructor Create(target: ttcc_target);
  end;

function tcc: TTCC;
{$ifdef windows}
  function tcc_linux: TTCC;
{$endif}
function tccself: TTCC;

procedure tcc_add_c_include_path(path: string);
procedure tcc_remove_c_include_path(path: string);

{$ifdef darwin}
  var
    tccrosetta: TTCC;
{$endif}

implementation

uses Forms, Dialogs, StrUtils, Contnrs {$ifndef standalonetest}, symbolhandler,
  ProcessHandlerUnit, newkernelhandler, CEFuncProc, sourcecodehandler, MainUnit,
  globals{$endif};

const
  TCC_RELOCATE_AUTO = pointer(1);
  TCC_OUTPUT_MEMORY = 1;
  TCC_OUTPUT_EXE = 2;
  TCC_OUTPUT_DLL = 3;
  TCC_OUTPUT_OBJ = 4;
  TCC_OUTPUT_PREPROCESS = 5;

var
  initDone: boolean;
  tcc32: TTCC;
  {$ifdef cpu64}
  tcc64: TTCC;
  {$endif}

  {$ifdef windows}
  tcc32_linux: TTCC;
  {$ifdef cpu64}
  tcc64_linux: TTCC;
  {$endif}
  {$endif}

  additonal_include_paths: TStringList;

procedure UpdateMinMax(address: ptruint; var minaddress: ptruint; var maxaddress: ptruint);
begin
  if minaddress = 0 then
    minaddress := address
  else
  if address < minaddress then
    minaddress := address;

  if maxaddress = 0 then
    maxaddress := address
  else
  if address > maxaddress then
    maxaddress := address;
end;

procedure tcc_add_c_include_path(path: string);
begin
  if additonal_include_paths = nil then
    additonal_include_paths := TStringList.Create;

  additonal_include_paths.add(path);
end;

procedure tcc_remove_c_include_path(path: string);
var
  i: integer;
begin
  if additonal_include_paths <> nil then
  begin
    i := additonal_include_paths.IndexOf(path);
    if i <> -1 then
      additonal_include_paths.Delete(i);

    if additonal_include_paths.Count = 0 then
      FreeAndNil(additonal_include_paths);
  end;
end;

{$ifdef windows}
function tcc_linux: TTCC;
begin
  {$ifdef cpu64}
  if processhandler.is64bit then
  begin
    if tcc64_linux=nil then
      tcc64_linux:=ttcc.create(x86_64_sysv);

    result:=tcc64_linux
  end
  else
  {$endif}
  begin
    if tcc32_linux=nil then
      tcc32_linux:=ttcc.create(i386_sysv);

    result:=tcc32_linux;
  end;

end;
{$endif}

function tcc: TTCC;
begin
  {$ifndef standalonetest}
  {$ifdef darwin}
    if isProcessTranslated(processid) then
      result:=tccrosetta
    else
      result:=tcc64;

    exit;
  {$else}
  {$ifdef windows}
    if processhandler.OSABI=abi_system_v then
      exit(tcc_linux);
  {$endif}

  {$ifdef cpu64}
    if processhandler.is64bit then
      result:=tcc64
    else
  {$endif}
  Result := tcc32;
  {$endif}
  {$else}
    result:=tcc64;
  {$endif}

end;

function tccself: TTCC;
begin
  {$ifdef cpu64}
  result:=tcc64;
  {$else}
  Result := tcc32;
  {$endif}
end;

function ttcc_memorystream.Realloc(var NewCapacity: PtrInt): Pointer;
var
  oldcapacity: PtrInt;
  p: pbytearray;
begin
  oldCapacity := Capacity;
  Result := inherited ReAlloc(NewCapacity);

  if newCapacity > oldcapacity then
  begin
    p := Memory;
    zeromemory(@p^[oldcapacity], newCapacity - oldcapacity);
  end;
end;

procedure t_source_code_info.output_debug_info(o: TStrings);
var
  mi: TMapIterator;
  e: t_line_number_info;
  i, j, k: integer;
  s: string;
begin
  o.addtext('Linenumbers');
  mi := TMapIterator.Create(address_to_line_number_info);
  mi.First;
  while not mi.EOM do
  begin
    mi.GetData(e);
    o.AddText(inttohex(e.address, 8) + ':' + IntToStr(e.linenr) + ' - ' + e.sourcecode);
    mi.Next;
  end;

  mi.Free;

  if fully_parsed then
  begin

    for i := 0 to length(parsedsource) - 1 do
      with parsedsource[i] do
      begin
        s := format('Sourcefile:%s (%.8x-%.8x)', [sourcefile, minaddress, maxaddress]);
        o.add(s);
        for j := 0 to length(functions) - 1 do
          with functions[j] do
          begin
            o.add(format('  Function: %s (%.8x-%.8x)', [functionname, functionaddress, functionstop]));

            for k := 0 to length(parameters) - 1 do
              with parameters[k] do
              begin
                if is_pointer then
                  o.add('  Parameter: %s:*%d (%s) %.2x', [varname, typenr, varstr, offset])
                else
                  o.add('  Parameter: %s:%d (%s) %.2x', [varname, typenr, varstr, offset]);
              end;

            for k := 0 to length(lexblocks) - 1 do
              with lexblocks[k] do
                o.add(format('  LexBlock: %.8x-%.8x %d', [startaddress, stop_address, level]));

            for k := 0 to length(stackvars) - 1 do
              with stackvars[k] do
              begin
                if is_pointer then
                  o.add(format('  StackVar: %s:*%d (%s) %.2x  (%.8x-%.8x)', [varname,
                    typenr, varstr, offset, lexblocks[lexblock].startaddress, lexblocks[lexblock].stop_address]))
                else
                  o.add(format('  StackVar: %s:%d (%s) %.2x  (%.8x-%.8x)', [varname,
                    typenr, varstr, offset, lexblocks[lexblock].startaddress, lexblocks[lexblock].stop_address]));
              end;

          end;

      end;

  end;

end;

procedure t_source_code_info.parse_full_stab_data;
var
  i, j: integer;
  p: integer;
  Count: integer;

  currentlevel: integer;

  parsed_source_index: integer;
  parsed_function_index: integer;

  current_function_address: ptruint;
  current_source_file: string;

  str, varname: string;

  found: boolean;
  sa: TStringArray;

  is_pointer: boolean;
begin
  current_function_address := 0;
  is_pointer := False;

  if not fully_parsed then
  begin
    fully_parsed := True;
    Count := stabsize div (sizeof(tcc_stab_entry));

    parsed_source_index := -1;
    parsed_function_index := -1;
    currentlevel := 0;

    for i := 0 to Count - 1 do
    begin
      case stab[i].n_type of
        $24:
        begin
          parsed_function_index := -1;

          if parsed_source_index = -1 then continue;
          if stab[i].n_strx >= stabstrsize then
            continue;

          str := PChar(@stabstr[stab[i].n_strx]);
          if str = '' then continue;

          if pos(':', str) > 0 then
            str := str.Split(':')[0]
          else
            str := '';

          for j := 0 to length(parsedsource[parsed_source_index].functions) - 1 do
            if parsedSource[parsed_source_index].functions[j].functionname = str then
            begin
              current_function_address :=
                parsedSource[parsed_source_index].functions[j].functionaddress;
              parsedSource[parsed_source_index].functions[j].stackvars := [];
              parsed_function_index := j;
              break;
            end;
        end;

        $80:
        begin

          if stab[i].n_strx >= stabstrsize then
            continue;

          str := PChar(@stabstr[stab[i].n_strx]);

          if stab[i].n_value = 0 then
          begin

          end
          else
          begin

            if (parsed_source_index = -1) or (parsed_function_index = -1) then continue;

            sa := str.Split(':');
            varname := sa[0];
            if varname = '' then continue;

            with parsedSource[parsed_source_index].functions[parsed_function_index] do
            begin
              j := length(stackvars);
              setlength(stackvars, j + 1);
              stackvars[j].varstr := str;
              stackvars[j].varname := varname;
              stackvars[j].offset := stab[i].n_value;
              stackvars[j].lexblock := length(lexblocks);
              stackvars[j].is_pointer := False;

              is_pointer := False;

              p := 1;
              while (sa[1][p] in ['0'..'9'] = False) and (p <= length(sa[1])) do Inc(p);

              if p <= length(sa[1]) then
              begin
                str := '';
                while (p <= length(sa[1])) and (sa[1][p] in ['0'..'9']) do
                begin
                  str := str + sa[1][p];
                  Inc(p);
                end;

                stackvars[j].typenr := StrToInt(str);
              end;

              p := RPos('=', sa[1]);
              if p <> -1 then
              begin
                Inc(p);
                if sa[1][p] = '*' then
                begin
                  is_pointer := True;
                  Inc(p);
                end;

                if sa[1][p] in ['0'..'9'] then
                begin

                  str := '';
                  while (p <= length(sa[1])) and (sa[1][p] in ['0'..'9']) do
                  begin
                    str := str + sa[1][p];
                    Inc(p);
                  end;
                  stackvars[j].typenr := StrToInt(str);
                  stackvars[j].is_pointer := is_pointer;
                end;
              end;
            end;
          end;
        end;

        $84:
        begin
          parsed_function_index := -1;
          parsed_source_index := -1;

          current_source_file := PChar(@stabstr[stab[i].n_strx]);
          if trim(current_source_file) = '' then continue;

          for j := 0 to length(parsedsource) - 1 do
            if parsedsource[j].sourcefile = current_source_file then
            begin
              parsed_source_index := j;
              break;
            end;

          if parsed_source_index = -1 then
          begin
            parsed_source_index := length(parsedsource);
            setlength(parsedsource, parsed_source_index + 1);

            parsedsource[parsed_source_index].sourcefile := current_source_file;
            parsedsource[parsed_source_index].functions := [];
          end;

        end;

        $a0:
        begin
          if (parsed_source_index = -1) or (parsed_function_index = -1) then continue;
          if stab[i].n_strx >= stabstrsize then
            continue;

          str := PChar(@stabstr[stab[i].n_strx]);
          if pos(':', str) = 0 then continue;

          sa := str.Split(':');
          varname := sa[0];
          if varname = '' then continue;

          with parsedSource[parsed_source_index].functions[parsed_function_index] do
          begin
            j := length(parameters);
            setlength(parameters, j + 1);
            parameters[j].offset := stab[i].n_value;
            parameters[j].varstr := str;
            parameters[j].varname := varname;
            parameters[j].is_pointer := False;

            p := 1;
            while (sa[1][p] in ['0'..'9'] = False) and (p <= length(sa[1])) do Inc(p);

            if p <= length(sa[1]) then
            begin
              str := '';
              while (p <= length(sa[1])) and (sa[1][p] in ['0'..'9']) do
              begin
                str := str + sa[1][p];
                Inc(p);
              end;

              parameters[j].typenr := StrToInt(str);
            end;

            p := RPos('=', sa[1]);
            if p <> -1 then
            begin
              Inc(p);
              if sa[1][p] = '*' then
              begin
                is_pointer := True;
                Inc(p);
              end;

              if sa[1][p] in ['0'..'9'] then
              begin

                str := '';
                while (p <= length(sa[1])) and (sa[1][p] in ['0'..'9']) do
                begin
                  str := str + sa[1][p];
                  Inc(p);
                end;
                parameters[j].typenr := StrToInt(str);
                parameters[j].is_pointer := is_pointer;
              end;
            end;

          end;
        end;

        $c0:
        begin
          if (parsed_source_index = -1) or (parsed_function_index = -1) then continue;

          with parsedSource[parsed_source_index].functions[parsed_function_index] do
          begin
            j := length(lexblocks);
            setlength(lexblocks, j + 1);
            lexblocks[j].startaddress := current_function_address + stab[i].n_value;
            lexblocks[j].level := currentlevel;
            lexblocks[j].stop_address := 0;
          end;

          Inc(currentlevel);
        end;

        $e0:
        begin
          if (parsed_source_index = -1) or (parsed_function_index = -1) then continue;

          Dec(currentlevel);

          with parsedSource[parsed_source_index].functions[parsed_function_index] do
          begin
            for j := length(lexblocks) - 1 downto 0 do
            begin
              if (lexblocks[j].stop_address = 0) and (lexblocks[j].level = currentlevel) then
              begin
                lexblocks[j].stop_address := current_function_address + stab[i].n_value;
                ;
                break;
              end;
            end;
          end;

        end;

      end;

    end;

  end;

end;

procedure t_source_code_info.parse_line_numbers(symbols: TStrings; stringsources: TStrings);
var
  Count: integer;
  i, j, ln, si: integer;

  address: ptruint;

  current_source_file: string;
  current_function: record
    valid: boolean;
    Name: string;
    address: ptruint;
    end;

  str: string;

  sl: TStringList;
  Source: TStrings;

  parsed_source_index: integer;
  parsed_function_index: integer;
begin
  parsed_source_index := -1;
  parsed_function_index := -1;

  Source := nil;
  current_source_file := '';

  Count := stabsize div (sizeof(tcc_stab_entry));

  parsedsource := [];

  for i := 0 to Count - 1 do
  begin
    case stab[i].n_type of
      $24:
      begin
        if parsed_source_index = -1 then continue;

        parsed_function_index := -1;

        if stab[i].n_strx >= stabstrsize then
          continue;

        str := PChar(@stabstr[stab[i].n_strx]);
        if pos(':', str) > 0 then
          str := str.Split(':')[0];

        si := symbols.IndexOf(str);
        if si <> -1 then
        begin
          current_function.valid := True;
          current_function.Name := str;
          current_function.address := ptruint(symbols.Objects[si]);
        end;

        updateMinMax(current_function.address, minaddress, maxaddress);
        updateMinMax(current_function.address, parsedSource[parsed_source_index].minaddress,
          parsedSource[parsed_source_index].maxaddress);

        if current_function.valid then
        begin
          parsed_function_index := length(parsedsource[parsed_source_index].functions);
          setlength(parsedsource[parsed_source_index].functions, parsed_function_index + 1);

          parsedSource[parsed_source_index].functions[parsed_function_index].functionname :=
            current_function.Name;
          parsedSource[parsed_source_index].functions[parsed_function_index].functionaddress :=
            current_function.address;
          parsedSource[parsed_source_index].functions[parsed_function_index].functionstop := 0;
          parsedSource[parsed_source_index].functions[parsed_function_index].lexblocks := [];
          parsedSource[parsed_source_index].functions[parsed_function_index].stackvars := [];
        end;
      end;

      $44:
      begin
        if (parsed_source_index = -1) or (parsed_function_index = -1) then continue;

        if current_function.valid then
        begin
          ln := stab[i].n_desc;
          if ln > 0 then
          begin

            address := current_function.address + stab[i].n_value;

            if (Source <> nil) and (ln <= Source.Count) then
            begin
              sl := TStringList.Create;

              sl.add(Source[ln - 1]);
              Source.Objects[ln - 1] := TObject(address);

              if (ln < Source.Count) and (Source[ln] = '}') then
              begin
                sl.add(Source[ln]);
                Source.Objects[ln] := TObject(address);
              end;

              if (ln > 1) and (trim(Source[ln - 1]) = '{') then
              begin
                sl.Insert(0, Source[ln - 2]);
                Source.Objects[ln - 2] := TObject(address);
              end;

              sl.insert(0, format('%s:%2d', [extractfilename(current_source_file), ln]));

              add_line_info(current_function.address, address, ln, sl.Text, Source);

              updateMinMax(address, minaddress, maxaddress);
              updateMinMax(address, parsedSource[parsed_source_index].minaddress,
                parsedSource[parsed_source_index].maxaddress);
            end;
          end;

        end;
      end;

      $84:
      begin
        parsed_function_index := -1;
        parsed_source_index := -1;

        current_function.valid := False;
        if stab[i].n_strx >= stabstrsize then
        begin
          Source := nil;
          current_source_file := '';
          continue;
        end;

        current_source_file := PChar(@stabstr[stab[i].n_strx]);
        if trim(current_source_file) = '' then continue;

        for j := 0 to length(parsedsource) - 1 do
          if parsedsource[j].sourcefile = current_source_file then
          begin
            parsed_source_index := j;
            break;
          end;

        if parsed_source_index = -1 then
        begin
          parsed_source_index := length(parsedsource);
          setlength(parsedsource, parsed_source_index + 1);

          parsedsource[parsed_source_index].sourcefile := current_source_file;
          parsedsource[parsed_source_index].functions := [];
          parsedsource[parsed_source_index].minaddress := 0;
          parsedsource[parsed_source_index].maxaddress := 0;
        end;

        if trim(current_source_file) = '' then continue;

        Source := GetSource(current_source_file);
        if Source = nil then
        begin
          Source := TStringList.Create;
          if (stringsources <> nil) and (current_source_file.StartsWith('<string')) then
          begin
            str := '';
            for j := length(current_source_file) - 1 downto 1 do
            begin
              if current_source_file[j] in ['0'..'9'] then
                str := current_source_file[j] + str
              else
                break;
            end;

            j := StrToInt(str);
            if j < stringsources.Count then
              Source.Text := stringsources[j];
          end
          else
          begin
            try
              Source.LoadFromFile(current_source_file);
            except
              FreeAndNil(Source);
              current_source_file := '';
              continue;
            end;
          end;

          AddSource(current_source_file, Source);
        end;
      end;

      $e0:
      begin
        if current_function.valid then
        begin
          address := current_function.address + stab[i].n_value;
          UpdateMinMax(address, minaddress, maxaddress);
          if parsed_source_index <> -1 then
          begin
            UpdateMinMax(address, parsedSource[parsed_source_index].minaddress,
              parsedSource[parsed_source_index].maxaddress);
            if parsed_function_index <> -1 then
              UpdateMinMax(address, address,
                parsedSource[parsed_source_index].functions[parsed_function_index].functionstop);
          end;
        end;

      end;

    end;
  end;
end;

procedure t_source_code_info.add_line_info(functionaddress, address: ptruint;
  linenr: integer; sourceline: string; sourcefile: TStrings);
var
  e: t_line_number_info;
begin
  e.functionAddress := functionaddress;
  e.address := address;
  e.linenr := linenr;
  e.sourcecode := strnew(PChar(sourceline));
  e.sourcefile := sourcefile;
  address_to_line_number_info.Add(address, e);

end;

function t_source_code_info.getLineInfo(address: ptruint): p_line_number_info;
begin
  Result := address_to_line_number_info.GetDataPtr(address);
end;

function t_source_code_info.getVariableInfo(varname: string; currentaddress: ptruint;
  out varinfo: t_local_variable_info): boolean;
var
  i, j, k: integer;
begin
  Result := False;

  for i := 0 to length(parsedsource) - 1 do
    if (currentaddress >= parsedsource[i].minaddress) and
      (currentaddress <= parsedsource[i].maxaddress) then
    begin

      with parsedsource[i] do
      begin
        for j := 0 to length(functions) - 1 do
        begin
          if (currentaddress >= functions[j].functionaddress) and
            (currentaddress <= functions[j].functionstop) then
          begin
            with functions[j] do
            begin
              for k := 0 to length(stackvars) - 1 do
              begin
                if (currentaddress >= lexblocks[stackvars[k].lexblock].startaddress) and
                  (currentaddress <= lexblocks[stackvars[k].lexblock].stop_address) and
                  (stackvars[k].varname = varname) then
                begin
                  varinfo.Name := stackvars[k].varname;
                  varinfo.offset := stackvars[k].offset;
                  varinfo.vartype := stackvars[k].typenr;
                  varinfo.is_pointer := stackvars[k].is_pointer;
                  exit(True);
                end;
              end;

              for k := 0 to length(parameters) - 1 do
              begin
                if (parameters[k].varname = varname) then
                begin
                  varinfo.Name := parameters[k].varname;
                  varinfo.offset := parameters[k].offset;
                  varinfo.vartype := parameters[k].typenr;
                  varinfo.is_pointer := parameters[k].is_pointer;
                  exit(True);
                end;
              end;
            end;

            break;
          end;
        end;
      end;
      break;
    end;
end;

procedure t_source_code_info.AddSource(sourcefilename: string; sourcecode: TStrings);
begin
  sources.AddObject(sourcefilename, sourcecode);
end;

function t_source_code_info.GetSource(sourcefilename: string): TStrings;
var
  i: integer;
begin
  i := sources.IndexOf(sourcefilename);
  if i <> -1 then
    Result := TStrings(sources.Objects[i])
  else
    Result := nil;
end;

procedure t_source_code_info.getRange(out start: ptruint; out stop: ptruint);
begin
  start := minaddress;
  stop := maxaddress;
end;

procedure t_source_code_info.Register;
begin
  {$ifndef standalonetest}
  if source_code_info_collection = nil then
    source_code_info_collection := t_source_code_info_collection.Create;

  source_code_info_collection.add_source_code_info(self);
  {$endif}
end;

procedure t_source_code_info.unregister;
begin
  {$ifndef standalonetest}
  if source_code_info_collection <> nil then
    source_code_info_collection.remove_source_code_info(self);
  {$endif}
end;

constructor t_source_code_info.Create;
begin
  address_to_line_number_info := TMap.Create(ituPtrSize, sizeof(t_line_number_info));
  sources := TStringList.Create;
  {$ifndef standalonetest}
  fprocessid := processhandler.processid;
  {$endif}
end;

destructor t_source_code_info.Destroy;
var
  mi: TMapIterator;
  i: integer;
begin
  unregister;

  mi := TMapIterator.Create(address_to_line_number_info);
  mi.First;
  while not mi.EOM do
  begin
    StrDispose(p_line_number_info(mi.DataPtr)^.sourcecode);
    p_line_number_info(mi.DataPtr)^.sourcecode := nil;
    mi.Next;
  end;

  mi.Free;

  address_to_line_number_info.Free;
  address_to_line_number_info := nil;

  for i := 0 to sources.Count - 1 do
    sources.Objects[i].Free;

  sources.Free;

  if stabdata <> nil then
    freemem(stabdata);
  inherited Destroy;
end;

type
  ttc_open_file_info = record
    s: TMemoryStream;
  end;

var
  tcc_open_files: Classes.TList;

function tcc_open_file_callback(filename: pchar; openflag: integer): integer; stdcall;
var
  i, j: integer;
  temp: TMemoryStream;

  index: integer;
begin

  for i := 0 to mainform.lua_files.Count - 1 do
    if mainform.lua_files[i].Name = filename then
    begin

      temp := TMemoryStream.Create;
      temp.CopyFrom(mainform.lua_files[i].stream, 0);
      temp.position := 0;

      index := 0;
      for j := 0 to tcc_open_files.Count - 1 do
        if tcc_open_files[i] = nil then
        begin
          tcc_open_files[i] := temp;
          exit($7ce00000 + j);
        end;

      exit($7ce00000 + tcc_open_files.Add(temp));
    end;

  Result := -1;
end;

function tcc_read_file_callback(fileHandle: integer; destination: pointer;
  max_char_count: integer): integer; stdcall;
var
  s: tmemorystream;
  i: integer;
begin
  i := filehandle - $7ce00000;
  if (i >= 0) and (i < tcc_open_files.Count) then
  begin
    s := tmemorystream(tcc_open_files[i]);
    i := s.Read(destination^, min(max_char_count, s.Size - s.Position));
    exit(i);
  end;
  Result := -1;
end;

function tcc_close_file_callback(fileHandle: integer): integer; stdcall;
var
  s: tmemorystream;
  i: integer;
begin
  i := filehandle - $7ce00000;
  if (i >= 0) and (i < tcc_open_files.Count) then
  begin
    s := tmemorystream(tcc_open_files[i]);
    s.Free;
    tcc_open_files[i] := nil;
    exit(0);
  end;
  Result := -1;
end;

constructor TTCC.Create(target: ttcc_target);
var
  module: HModule;
  p: string;
begin
  if initDone
  {$ifdef windows}
and (target in [x86_64, i386])
  {$endif}
  then raise Exception.Create('Do not create more compilers after init');
  if cs = nil then
    cs := TCriticalSection.Create;

  notworkingreason := '';

  {$ifdef windows}

  {$ifdef cpu32}
  module:=LoadLibrary({$ifdef standalonetest}'D:\git\debloat-engine\Debloat Engine\bin\'+{$endif}'tcc32-32.dll');
  if module=0 then
    notworkingreason:='tcc32-32.dll can not be found';

  {$else}
  module:=0;
  case target of
    i386: p:={$ifdef standalonetest}'D:\git\debloat-engine\Debloat Engine\bin\'+{$endif}'tcc64-32.dll';
    x86_64:  p:={$ifdef standalonetest}'D:\git\debloat-engine\Debloat Engine\bin\'+{$endif}'tcc64-64.dll';
    i386_sysv: p:={$ifdef standalonetest}'D:\git\debloat-engine\Debloat Engine\bin\'+{$endif}'tcc64-32-linux.dll';
    x86_64_sysv: p:={$ifdef standalonetest}'D:\git\debloat-engine\Debloat Engine\bin\'+{$endif}'tcc64-64-linux.dll';
    else
      p:='';
  end;
  if p<>'' then
    module:=loadlibrary(pchar(p));

  if module=0 then
    notworkingreason:=p+' could not be found';
  {$endif}
  {$else}
  if target = aarch64 then
  begin
    p :=
      {$ifdef standalonetest}
'/Users/ericheijnen/Documents/GitHub/debloat-engine/Debloat Engine/bin/tcc/Release/'+
      {$endif}
      'libtcc_arm64.dylib';
    module := loadlibrary(p);

    if module = 0 then
    begin
      p := ExtractFilePath(application.ExeName) + 'libtcc_arm64.dylib';
      module := loadlibrary(p);
    end;

    if module = 0 then
      notworkingreason := 'libtcc_arm64.dylib could not be loaded';
  end
  else
  begin
    p := 'libtcc_x86_64.dylib';
    module := loadlibrary(p);

    if module = 0 then
    begin
      p := ExtractFilePath(application.ExeName) + 'libtcc_x86_64.dylib';
      module := loadlibrary(p);
    end;

    if module = 0 then
      notworkingreason := 'libtcc_x86_64.dylib could not be loaded';
  end;

  {$endif}

  working := False;

  if module <> 0 then
  begin
    pointer(new) := GetProcAddress(module, 'tcc_new');
    pointer(parse_args) := GetProcAddress(module, 'tcc_parse_args');
    pointer(set_options) := GetProcAddress(module, 'tcc_set_options');
    pointer(set_lib_path) := GetProcAddress(module, 'tcc_set_lib_path');
    pointer(add_include_path) := GetProcAddress(module, 'tcc_add_include_path');
    pointer(set_error_func) := GetProcAddress(module, 'tcc_set_error_func');

    pointer(set_output_type) := GetProcAddress(module, 'tcc_set_output_type');
    pointer(set_symbol_lookup_func) := GetProcAddress(module, 'tcc_set_symbol_lookup_func');
    pointer(set_binary_writer_func) := GetProcAddress(module, 'tcc_set_binary_writer_func');
    pointer(compile_string) := GetProcAddress(module, 'tcc_compile_string');

    pointer(add_symbol) := GetProcAddress(module, 'tcc_add_symbol');
    pointer(add_file) := GetProcAddress(module, 'tcc_add_file');
    pointer(output_file) := GetProcAddress(module, 'tcc_output_file');
    pointer(relocate) := GetProcAddress(module, 'tcc_relocate');
    pointer(get_symbol) := GetProcAddress(module, 'tcc_get_symbol');
    pointer(get_symbols) := GetProcAddress(module, 'tcc_get_symbols');
    pointer(Delete) := GetProcAddress(module, 'tcc_delete');

    pointer(get_stab) := GetProcAddress(module, 'tcc_get_stab');

    pointer(install_filehook) := GetProcAddress(module, 'tcc_install_filehook');

    working := assigned(new) and assigned(set_options) and
      assigned(add_include_path) and assigned(compile_string) and
      assigned(output_file) and assigned(Delete) and
      assigned(get_stab) and assigned(install_filehook);

    if working then
    begin
      install_filehook(@tcc_open_file_callback, @tcc_read_file_callback, @tcc_close_file_callback);
    end
    else
      notworkingreason := p + ' is missing one or more exports';

  end;
end;

procedure error_logger(opaque: pointer; msg: pchar); cdecl;
begin
  {$ifdef standalonetest}
  showmessage(msg);
  {$endif}
  TStrings(opaque).Add(msg);
end;

function symbol_lookup_function_test_compile(log: TStrings; Name: pchar): pointer; cdecl;
begin
  Result := pointer($00400000);

  if log <> nil then
    log.add(Name);
end;

function symbol_lookup_function(secondary_lookup: TStrings; Name: pchar): pointer; cdecl;
var
  error: boolean;
  i: integer;
begin
  {$ifdef standalonetest}
  result:=pointer($1234);
  {$else}

  if secondary_lookup <> nil then
  begin
    i := secondary_lookup.IndexOf(Name);
    if i <> -1 then
      exit(secondary_lookup.Objects[i]);
  end;

  Result := pointer(symhandler.get_address_from_name(Name, True, error));
  {$endif}
end;

{$ifndef standalonetest}
function symbol_lookup_function_self(secondary_lookup: TStrings; Name: pchar): pointer; cdecl;
var
  error: boolean;
  i: integer;
begin

  if secondary_lookup <> nil then
  begin
    i := secondary_lookup.IndexOf(Name);
    if i <> -1 then
      exit(secondary_lookup.Objects[i]);
  end;

  Result := pointer(selfsymhandler.get_address_from_name(Name, True, error));

end;
{$endif}

procedure null_writer(userdata: TObject; address: ptruint; Data: pointer;
  size: integer; protection: integer); cdecl;
begin
  OutputDebugString(format('Binary writer 0: %p -> %p : %d', [pointer(address),
    pointer(address + size), protection]));
end;

procedure tcc_memorystream_writer(m: ttcc_memorystream; address: ptruint;
  Data: pointer; size: integer; protection: integer); cdecl;
var
  i: integer;
begin
  OutputDebugString(format('Binary writer 2: %p -> %p : %d', [pointer(address),
    pointer(address + size), protection]));
  m.position := address - m.base;
  m.WriteBuffer(Data^, size);

  i := length(m.protections);
  if (i > 0) and ((protection = 0) or ((protection = 1) and
    (m.protections[i - 1].protection = PAGE_EXECUTE_READ)) or ((protection = 2) and
    (m.protections[i - 1].protection = PAGE_READWRITE))) then
  begin
    m.protections[i - 1].size := (address + size) - m.protections[i - 1].address;
  end
  else
  begin
    setlength(m.protections, i + 1);
    m.protections[i].address := address;
    m.protections[i].size := size;
    if protection = 1 then m.protections[i].protection := PAGE_EXECUTE_READ
    else
      m.protections[i].protection := PAGE_READWRITE;
  end;
end;

{$ifndef standalonetest}
procedure memory_writer(userdata: TObject; address: ptruint; Data: pointer;
  size: integer; protection: integer); cdecl;
var
  bw: size_t;
begin
  WriteProcessMemory(processhandle, pointer(address), Data, size, bw);
end;
{$endif}

procedure symbol_callback(sl: TStrings; address: qword; Name: pchar); cdecl;
var
  s: string;
begin
  if trim(Name) = '' then exit;

  if (length(Name) >= 4) then
  begin
    case Name[0] of
      '.': if Name = '.uw_base' then exit;
      '_':
      begin

        case Name[1] of
          'e': if (Name = '_etext') or (Name = '_edata') or (Name = '_end') then exit;
          '_':
          begin
            s := Name;
            if s.EndsWith('array_start') or s.EndsWith('array_end') or
              (s.StartsWith('__mzero') and s.EndsWith('f')) then exit;
          end;
        end;
      end;
    end;
  end;

  if sl <> nil then
    sl.AddObject(Name, TObject(ptruint(address)));

end;

procedure ttcc.setup_compile_environment(s: ptcc_state; textlog: TStrings;
  targetself: boolean = False; no_debug: boolean = False);
var
  params: string;
  i: integer;
begin
  add_include_path(s,
    {$ifdef standalonetest}
'/Users/ericheijnen/Documents/GitHub/debloat-engine/Debloat Engine/bin/debloatengine-x86_64.app/Contents/MacOS/'+
    {$endif}
    'include');
  {$ifdef windows}
  add_include_path(s,{$ifdef standalonetest}'D:\git\debloat-engine\Debloat Engine\bin\'+{$endif}'include\winapi');
  {$endif}
  add_include_path(s,
    {$ifdef standalonetest}
'/Users/ericheijnen/Documents/GitHub/debloat-engine/Debloat Engine/bin/debloatengine-x86_64.app/Contents/MacOS/'+
    {$endif}
    'include\sys');
  add_include_path(s, PChar(ExtractFilePath(application.exename) + 'include'));
  {$ifdef windows}
  add_include_path(s,pchar(ExtractFilePath(application.exename)+'include\winapi'));
  {$endif}
  add_include_path(s, PChar(ExtractFilePath(application.exename) + 'include\sys'));

  if additonal_include_paths <> nil then
    for i := 0 to additonal_include_paths.Count - 1 do
      add_include_path(s, PChar(additonal_include_paths[i]));

  if textlog <> nil then set_error_func(s, textlog, @error_logger);

  if system_supports_writable_executable_memory then
    params := '-nostdlib'
  else
    params := '-nostdlib -Wl,-section-alignment='
  {$ifdef windows}
+'1000'
      {$else}
      + inttohex(getPageSize, 1)
  {$endif}
  ;

  if not no_debug then
    params := '-g ' + params;

  if processhandler.is_android then
    params := '-D ANDROID ' + params
  else
  begin
    {$ifdef darwin}
    params:='-D __APPLE__ '+params;
    {$endif}
  end;

  set_options(s, PChar(params));
  set_output_type(s, TCC_OUTPUT_MEMORY);

  {$ifndef standalonetest}
  if targetself then
    set_symbol_lookup_func(s, nil, @symbol_lookup_function_self)
  else
  {$endif}
    set_symbol_lookup_func(s, nil, @symbol_lookup_function);
end;

procedure ttcc.parse_stab_data(s: ptcc_state; symbols: TStrings;
  source_code_info: t_source_code_info; stringsources: TStrings = nil);
var
  stabdatasize: integer;
  stabdata: pointer;
  stabsize: integer;
  stabstrsize: integer;

  stab: pcc_stab_entry;
  stabstr: pchar;
begin
  stabdatasize := 0;
  if get_stab(s, nil, stabdatasize) = -2 then
  begin
    getmem(stabdata, stabdatasize * 2);

    try
      stabdatasize := stabdatasize * 2;
      if get_stab(s, stabdata, stabdatasize) = 0 then
      begin

        stabsize := pdword(stabdata)^;
        stab := pointer(ptruint(stabdata) + 4);
        stabstr := pointer(ptruint(stabdata) + 4 + stabsize);
        stabstrsize := stabdatasize - 4 - stabsize;

        source_code_info.stabdata := stabdata;
        source_code_info.stab := stab;
        source_code_info.stabstr := stabstr;
        source_code_info.stabsize := stabsize;
        source_code_info.stabstrsize := stabstrsize;

        source_code_info.parse_line_numbers(symbols, stringsources);

      end;
    finally
      if source_code_info.stabdata <> stabdata then
        freemem(stabdata);
    end;
  end;
end;

function ttcc.testcompile_script(script: string; var bytesize: integer;
  referenced_symbols: TStrings; symbols: TStrings; source_code_info: t_source_code_info;
  textlog: TStrings = nil): boolean;
var
  s: ptcc_state;
  r: pointer;
  ms: Tmemorystream;
begin
  Result := False;
  if not working then
  begin
    if textlog <> nil then textlog.add('Incorrect tcc library');
    exit(False);
  end;

  cs.enter;
  s := new();
  ms := tmemorystream.Create;
  try
    setup_compile_environment(s, textlog, False, source_code_info = nil);

    set_binary_writer_func(s, nil, @null_writer);
    set_symbol_lookup_func(s, referenced_symbols, @symbol_lookup_function_test_compile);

    if compile_string(s, PChar(script)) = -1 then exit(False);
    bytesize := relocate(s, 0);
    if bytesize <= 0 then exit(False);

    relocate(s, $00400000);

    if symbols <> nil then
      get_symbols(s, symbols, @symbol_callback);

    Result := True;
  finally
    Delete(s);
    cs.leave;

    if ms <> nil then
      FreeAndNil(ms);
  end;
end;

function ttcc.compileScript(script: string; address: ptruint; output: tstream;
  SymbolList: TStrings; region_list: ttcc_region_list = nil; source_code_info: t_source_code_info = nil;
  textlog: TStrings = nil; secondary_lookup_list: TStrings = nil; targetself: boolean = False): boolean;
var
  s: ptcc_state;
  r: pointer;

  size: integer;
  tms: ttcc_memorystream = nil;

  sources: TStringList;
  i: integer;
begin
  if not working then
  begin
    if textlog <> nil then textlog.add('Incorrect tcc library:' + notworkingreason);
    exit(False);
  end;

  if address = 0 then
  begin
    if textlog <> nil then textlog.add('Can not compile at address 0');
    exit(False);
  end;

  cs.enter;
  s := new();
  try
    setup_compile_environment(s, textlog, targetself, source_code_info = nil);

    if output is ttcc_memorystream then
      tms := ttcc_memorystream(output)
    else
      tms := ttcc_memorystream.Create;

    tms.base := address;

    set_binary_writer_func(s, tms, @tcc_memorystream_writer);

    if secondary_lookup_list <> nil then
      set_symbol_lookup_func(s, secondary_lookup_list, @symbol_lookup_function);

    if compile_string(s, PChar(script)) = -1 then exit(False);

    if relocate(s, 0) = -1 then exit(False);
    if relocate(s, address) = -1 then exit(False);

    if SymbolList <> nil then
      get_symbols(s, SymbolList, @symbol_callback);

    if (output is ttcc_memorystream) = False then
    begin
      tms.position := 0;
      tms.SaveToStream(output);
    end;

    if region_list <> nil then
    begin
      for i := 0 to length(tms.protections) - 1 do
        region_list.Add(tms.protections[i]);
      ;
    end;

    if (SymbolList <> nil) and (source_code_info <> nil) then
    begin
      sources := TStringList.Create;
      sources.Add(script);
      parse_stab_data(s, SymbolList, source_code_info, sources);
      sources.Free;
    end;

    Result := True;
  finally
    Delete(s);
    cs.leave;

    if (tms <> nil) and ((output is ttcc_memorystream) = False) then
      tms.Free;
  end;
end;

function ttcc.compile_scripts(scripts: TStrings; address: ptruint; output: tstream;
  SymbolList: TStrings; region_list: ttcc_region_list = nil; source_code_info: t_source_code_info = nil;
  textlog: TStrings = nil; targetself: boolean = False): boolean;
var
  s: ptcc_state;
  i: integer;
  tms: ttcc_memorystream = nil;
begin
  Result := False;
  if not working then
  begin
    if textlog <> nil then textlog.add('Incorrect tcc library');
    exit(False);
  end;

  if address = 0 then
  begin
    if textlog <> nil then textlog.add('Can not compile at address 0');
    exit(False);
  end;

  cs.enter;
  s := new();
  try
    setup_compile_environment(s, textlog, targetself, source_code_info = nil);

    if output is ttcc_memorystream then
      tms := ttcc_memorystream(output)
    else
      tms := ttcc_memorystream.Create;

    tms.base := address;

    set_binary_writer_func(s, tms, @tcc_memorystream_writer);

    for i := 0 to scripts.Count - 1 do
      if compile_string(s, PChar(scripts[i])) = -1 then exit(False);

    if relocate(s, 0) = -1 then exit(False);
    if relocate(s, address) = -1 then exit(False);

    if SymbolList <> nil then
      get_symbols(s, SymbolList, @symbol_callback);

    if (output is ttcc_memorystream) = False then
    begin
      tms.position := 0;
      tms.SaveToStream(output);
    end;

    if region_list <> nil then
    begin
      for i := 0 to length(tms.protections) - 1 do
        region_list.Add(tms.protections[i]);
      ;
    end;

    if (SymbolList <> nil) and (source_code_info <> nil) then
      parse_stab_data(s, SymbolList, source_code_info, scripts);

    Result := True;
  finally
    Delete(s);
    cs.leave;

    if (tms <> nil) and ((output is ttcc_memorystream) = False) then
      tms.Free;
  end;

end;

function ttcc.compile_project(files: TStrings; address: ptruint; output: tstream;
  SymbolList: TStrings; region_list: ttcc_region_list = nil; source_code_info: t_source_code_info = nil;
  textlog: TStrings = nil; targetself: boolean = False): boolean;
var
  s: ptcc_state;
  i: integer;
  tms: ttcc_memorystream = nil;
begin
  Result := False;
  if not working then
  begin
    if textlog <> nil then textlog.add('Incorrect tcc library');
    exit(False);
  end;

  if address = 0 then
  begin
    if textlog <> nil then textlog.add('Can not compile at address 0');
    exit(False);
  end;

  cs.enter;
  s := new();
  try
    setup_compile_environment(s, textlog, targetself, source_code_info = nil);

    if output is ttcc_memorystream then
      tms := ttcc_memorystream(output)
    else
      tms := ttcc_memorystream.Create;

    tms.base := address;

    set_binary_writer_func(s, tms, @tcc_memorystream_writer);

    for i := 0 to files.Count - 1 do
      if add_file(s, PChar(files[i])) = -1 then exit(False);

    if relocate(s, 0) = -1 then exit(False);
    if relocate(s, address) = -1 then exit(False);

    if SymbolList <> nil then
      get_symbols(s, SymbolList, @symbol_callback);

    if (output is ttcc_memorystream) = False then
    begin
      tms.position := 0;
      tms.SaveToStream(output);
    end;

    if region_list <> nil then
    begin
      for i := 0 to length(tms.protections) - 1 do
        region_list.Add(tms.protections[i]);
      ;
    end;

    if (SymbolList <> nil) and (source_code_info <> nil) then
      parse_stab_data(s, SymbolList, source_code_info);

    Result := True;
  finally
    Delete(s);
    cs.leave;

    if (tms <> nil) and ((output is ttcc_memorystream) = False) then
      tms.Free;
  end;

end;

function init_tcc_lib: boolean;
begin
  tcc_open_files := Classes.TList.Create;
  {$ifdef windows}
  {$ifndef standalonetest}
  tcc32:=ttcc.create(i386);
 {$endif}

  {$ifdef cpu64}
  tcc64:=ttcc.create(x86_64);
  {$endif}
  {$else}
  if MacIsArm64 then
  begin
    tcc32 := ttcc.Create(aarch64);
    tcc64 := ttcc.Create(aarch64);

    tccrosetta := ttcc.Create(x86_64);
  end
  else
  begin
    tcc32 := ttcc.Create(x86_64);
    tcc64 := ttcc.Create(x86_64);
  end;
  {$endif}

  initDone := True;
  Result := initdone;
end;

initialization
  init_tcc_lib;

end.
