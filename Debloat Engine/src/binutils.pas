unit binutils;

{$mode objfpc}{$H+}
{$warn 2005 off}

interface

uses
  {$ifdef darwin}macport,{$endif}
  {$ifdef windows}windows, {$endif}
  newkernelhandler, Forms, Classes, SysUtils, process, LastDisassembleData, strutils, maps;

type
  TSection = record
    Name: string;
    size: dword;
  end;
  t_section_array = array of TSection;

  t_import_list_entry = record
    Name: string;
    address: ptruint;
  end;

  t_import_list = array of t_import_list_entry;

  t_binary_section = record
    sectionname: string;
    Data: array of byte;
  end;
  t_binary_sections = array of t_binary_section;

type
  t_bin_utils = class
  private
    disassemblercache: TMap;
    fpath: string;
    procedure setPath(path: string);
    procedure clean_entry(_entry: Pointer);
  public
    Name: string;
    description: string;
    prefix: string;
    lasterror: string;
    arch: string;
    on_disassemble: integer;

    as_param: string;
    ld_param: string;
    objdump_param: string;
    disassembler_comment_char: string;

    constructor Create;
    destructor Destroy; override;

    procedure clear_disassembler_cache;
    procedure clear_long_range_disassembler_cache(address: ptruint);

    function compile(script: TStringList): boolean;
    function compile_project(filelist: TStringList): boolean;

    procedure link_object_files(objectfiles: TStringList; const imports: t_import_list;
      targetfilename: string; targetaddress: ptruint = 0);
    procedure object_to_binary(objectfile: string; binfile: string);
    procedure strip_section(objectfile: string; section: string);

    function assemble(script: TStringList; extraparams: string; out filename: string): boolean;
    procedure nm(filename: string; defined: TStringList; undefined: TStringList;
      registersymbols: boolean = False);
    procedure GetSections(filename: string; var sections: t_section_array);
    procedure ld_and_extract(objectfile, linkfilename, extraparams: string;
      imports: t_import_list; var sections: t_binary_sections);
    procedure ld_and_inject(objectfiles: TStringList);
    procedure disassemble(var ldd: t_last_disassemble_data);
  published
    property path: string read fpath write setPath;
  end;

var
  binutilslist: TList;
  default_binutils: t_bin_utils;

implementation

uses Dialogs, lua, LuaHandler, ProcessHandlerUnit, symbolhandler;

type
  t_disassembler_cache_entry = record
    bytes: pbyte;
    bytesize: integer;
    instruction: pchar;
    parameter: pchar;
    extra: pchar;
  end;

  p_disassembler_cache_entry = ^t_disassembler_cache_entry;

constructor t_bin_utils.Create;
begin
  disassemblercache := TMap.Create(ituPtrSize, sizeof(t_disassembler_cache_entry));

end;

destructor t_bin_utils.Destroy;
begin
  clear_disassembler_cache;
  disassemblercache.Free;
  inherited Destroy;
end;

procedure t_bin_utils.clean_entry(_entry: pointer);
var
  entry: p_disassembler_cache_entry;
begin
  if _entry = nil then exit;

  entry := _entry;
  if entry^.bytes <> nil then
  begin
    FreeMemAndNil(entry^.bytes);

  end;

  if entry^.instruction <> nil then
  begin
    strdispose(entry^.instruction);
    entry^.instruction := nil;
  end;

  if entry^.parameter <> nil then
  begin
    strdispose(entry^.parameter);
    entry^.parameter := nil;
  end;

  if entry^.extra <> nil then
  begin
    strdispose(entry^.extra);
    entry^.extra := nil;
  end;
end;

procedure t_bin_utils.clear_long_range_disassembler_cache(address: ptruint);
var
  it: TMapIterator;
  entry: p_disassembler_cache_entry;

  id: ptruint;

  mina: ptruint;
  maxa: ptruint;
begin
  if address > 25000 then
    mina := address - 25000;

  if mina > address then
    mina := 0;

  maxa := address + 25000;
  if maxa < address then
    maxa :=
  {$ifdef cpu32}
qword($ffffffff)
      {$else}
      qword($ffffffffffffffff)
  {$endif}
  ;

  it := TMapIterator.Create(disassemblercache);
  try
    it.First;
    while not it.eom do
    begin
      entry := it.DataPtr;
      it.GetID(id);

      if (id < mina) or (id > maxa) then
      begin
        clean_entry(entry);
        disassemblercache.Delete(id);
      end;

      it.Next;
    end;
  finally
    it.Free;
  end;
end;

procedure t_bin_utils.clear_disassembler_cache;
var
  it: TMapIterator;
  entry: p_disassembler_cache_entry;
begin
  it := TMapIterator.Create(disassemblercache);
  try
    it.First;
    while not it.EOM do
    begin
      entry := it.DataPtr;
      clean_entry(entry);
      it.Next;
    end;

  finally
    it.Free;
  end;

  disassemblercache.Clear;
end;

procedure t_bin_utils.setPath(path: string);
begin
  fpath := path;
  if length(fpath) > 0 then
  begin
    if fpath[length(fpath)] <> DirectorySeparator then
      fpath := fpath + DirectorySeparator;
  end;
end;

procedure t_bin_utils.disassemble(var ldd: t_last_disassemble_data);
var
  entry: t_disassembler_cache_entry;
  p: TProcess;

  i, j: integer;

  output: TStringStream;
  r: TStringList;
  t: integer;

  s: string;

  buffer: pbyte;
  br: ptruint;

  f: string;
  fs: tfilestream;

  line1, line2: string;

  a1, a2: string;
  address1, address2: int64;
  instr: string;
  param: string;
  comment: string;
  found: boolean;

  lua_vm: PLua_state;

  os: string;
  params: array of string;
begin
  lua_vm := get_lua_state;

  getmem(buffer, 512);
  try
    FillByte(buffer^, 512, 0);
    br := 0;

    ReadProcessMemory(processhandle, pointer(ldd.address), buffer, 512, br);

    if br = 0 then
    begin
      ldd.opcode := '??';
      ldd.parameters := '';
      setlength(ldd.bytes, 0);
      exit;
    end;

    if disassemblercache.GetData(ldd.address, entry) then
    begin
      if (entry.bytesize < 512) and CompareMem(buffer, entry.bytes, entry.bytesize) then
      begin
        ldd.opcode := entry.instruction;
        setlength(ldd.Bytes, entry.bytesize);
        for i := 0 to entry.bytesize - 1 do
          ldd.bytes[i] := entry.bytes[i];

        ldd.parameters := entry.parameter;

        exit;
      end;
    end;

    if disassemblercache.Count > 100000 then
      clear_long_range_disassembler_cache(ldd.address);

    f := GetTempFileName;
    fs := tfilestream.Create(f, fmCreate);
    fs.WriteBuffer(buffer[0], 512);
    fs.Free;

    p := TProcess.Create(Application);
    output := nil;

    try
      p.CurrentDirectory := fpath;
      p.executable := '"' + fpath + prefix + 'objdump' + '"';
      p.Options := [poUsePipes, poNoConsole];

      p.parameters.add(objdump_param);
      p.parameters.add('--adjust-vma=0x' + inttohex(ldd.address, 8));
      p.parameters.Add('--stop-address=0x' + inttohex(ldd.address + 512, 8));
      p.Parameters.add('--prefix-addresses');

      p.Parameters.add('-z');
      p.Parameters.add('-bbinary');
      p.Parameters.add('-D');
      p.Parameters.add('-m' + arch);
      p.parameters.add('"' + f + '"');

      if on_disassemble <> 0 then
      begin
        t := lua_gettop(lua_vm);
        try
          lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, on_disassemble);
          lua_pushinteger(lua_vm, ldd.address);
          if lua_pcall(lua_vm, 1, 1, 0) = 0 then
          begin
            s := Lua_ToString(lua_vm, -1);

            for i := 1 to WordCount(s, [' ']) do
              p.parameters.Add(ExtractWord(i, s, [' ']));
          end;
        finally
          lua_settop(lua_vm, t);
        end;
      end;

      setlength(params, p.parameters.Count);
      for i := 0 to p.parameters.Count - 1 do
        params[i] := p.Parameters[i];

      if RunCommand(p.Executable, params, os, [poNoConsole]) then
      begin
        output := TStringStream.Create('');
        output.WriteString(os);
      end
      else
      begin
        ldd.opcode := 'Invalid';
        ldd.parameters := 'binutils';
        setlength(ldd.bytes, 0);
        exit;
      end;

      r := TStringList.Create;
      try
        output.position := 0;
        r.loadfromstream(output);

        found := False;
        for i := 0 to r.Count - 2 do
        begin
          line1 := r[i];
          line2 := r[i + 1];

          if (copy(line1, 1, 2) = '0x') and (copy(line1, 1, 2) = '0x') then
          begin
            a1 := ExtractWord(1, line1, [' ', #8, #9]);
            a2 := ExtractWord(1, line2, [' ', #8, #9]);

            if TryStrToInt64(a1, address1) and TryStrToInt64(a2, address2) then
            begin
              instr := ExtractWord(2, line1, [' ', #8, #9]);
              param := '';
              comment := '';
              j := WordPosition(3, line1, [' ', #8, #9]);
              if j > 0 then
                param := copy(line1, j, length(line1));

              if disassembler_comment_char <> '' then
              begin
                j := pos(disassembler_comment_char, param);
                if j > 0 then
                begin
                  comment := copy(param, j, length(param));
                  param := copy(param, 1, j - 1);
                end;
              end;

              if disassemblercache.GetData(address1, entry) then
              begin
                clean_entry(@entry);
                disassemblercache.Delete(address1);
              end;

              FillByte(entry, sizeof(entry), 0);

              entry.bytesize := address2 - address1;
              if (entry.bytesize > 64) or (entry.bytesize <= 0) then
                break;

              getmem(entry.bytes, entry.bytesize);

              if entry.bytes = nil then
                break;

              for j := 0 to entry.bytesize - 1 do
                entry.bytes[j] := buffer[address1 - ldd.address + j];

              entry.instruction := strnew(PChar(instr));
              entry.parameter := strnew(PChar(param));
              entry.extra := strnew(PChar(comment));

              disassemblercache.Add(address1, entry);

              if not found then
              begin
                ldd.opcode := instr;
                setlength(ldd.Bytes, entry.bytesize);
                for j := 0 to entry.bytesize - 1 do
                  ldd.bytes[j] := $90;

                ldd.parameters := param;
                found := True;
              end;
            end;
          end;
        end;

        if not found then
        begin
          ldd.opcode := '??';
          ldd.parameters := '';
          setlength(ldd.bytes, 0);
        end;

      finally
        r.Free;
      end;

    finally
      deletefile(f);
      if output <> nil then
        output.Free;

      p.Free;
    end;

  finally
    if buffer <> nil then
      FreeMemAndNil(buffer);
  end;

end;

procedure t_bin_utils.object_to_binary(objectfile: string; binfile: string);
var
  objcopyprocess: tprocess;
begin
  objcopyprocess := TProcess.Create(nil);
  objcopyprocess.CurrentDirectory := fpath;
  objcopyprocess.executable := '"' + fpath + prefix + 'objcopy' + '"';
  objcopyprocess.Options := [poUsePipes, poNoConsole];

  objcopyprocess.Parameters.Add('-Obinary');
  objcopyprocess.Parameters.Add(objectfile);
  objcopyprocess.Parameters.Add(binfile);

  objcopyprocess.Execute;
  if objcopyprocess.WaitOnExit then
  begin
    if objcopyprocess.ExitCode <> 0 then
    begin
      setlength(lasterror, objcopyprocess.Stderr.NumBytesAvailable + 1);
      objcopyprocess.Stderr.ReadBuffer(lasterror[1], length(lasterror) - 1);
      lasterror[length(lasterror)] := #0;

      raise Exception.Create('ObjectToBinary: objcopy:' + lasterror);
    end;
  end
  else
    raise Exception.Create('ObjectToBinary: Wait error on objcopy');
end;

procedure t_bin_utils.link_object_files(objectfiles: TStringList;
  const imports: t_import_list; targetfilename: string; targetaddress: ptruint = 0);
var
  p: tprocess;
  i: integer;
begin
  if targetaddress = $00400000 then targetaddress := $00400010;
  p := TProcess.Create(nil);
  p.CurrentDirectory := fpath;
  p.executable := '"' + fpath + prefix + 'ld' + '"';
  p.Options := [poUsePipes, poNoConsole];
  p.Parameters.Add('-static');
  p.parameters.add(ld_param);
  p.Parameters.Add('-T NUL');
  if targetaddress <> 0 then
    p.parameters.add('-Ttext 0x' + inttohex(targetaddress, 1));

  for i := 0 to objectfiles.Count - 1 do
    p.Parameters.Add(objectfiles[i]);

  for i := 0 to length(imports) - 1 do
    p.Parameters.Add('--defsym=' + imports[i].Name + '=0x' + inttohex(imports[i].address, 8));

  p.Parameters.Add('-o "' + targetfilename + '"');

  p.Execute;
  if p.WaitOnExit then
  begin
    if p.ExitCode <> 0 then
    begin
      setlength(lasterror, p.Stderr.NumBytesAvailable + 1);
      p.Stderr.ReadBuffer(lasterror[1], length(lasterror) - 1);
      lasterror[length(lasterror)] := #0;
      raise Exception.Create(lasterror);
    end;
  end;

end;

procedure t_bin_utils.ld_and_inject(objectfiles: TStringList);
var
  p: tprocess;

  m: tmemorystream;
  z: tfilestream;
  size, size2: integer;
  i, j: integer;
  tempfile: string = '';
  imports: t_import_list;

  defined, undefined: TStringList;
  found: boolean;
  mem: pointer = nil;
  x: ptruint;
begin
  defined := TStringList.Create;
  undefined := TStringList.Create;
  try
    for i := 0 to objectfiles.Count - 1 do
      nm(objectfiles[i], defined, undefined);

    setlength(imports, 0);
    for i := 0 to undefined.Count - 1 do
    begin
      found := False;
      for j := 0 to length(imports) - 1 do
      begin
        if imports[j].Name = undefined[i] then
        begin
          found := True;
          break;
        end;
      end;

      if not found then
      begin
        j := length(imports);
        setlength(imports, j + 1);
        imports[j].Name := undefined[i];
        imports[j].address := symhandler.get_address_from_name(undefined[i]);
      end;
    end;
  finally
    defined.Free;
    undefined.Free;
  end;

  tempfile := GetTempFileName;
  link_object_files(objectfiles, imports, tempfile);

  object_to_binary(tempfile, tempfile + '.bin');
  z := tfilestream.Create(tempfile + '.bin', fmOpenRead);
  size := z.Size + 4096;
  z.Free;

  if size = 0 then raise Exception.Create('Failure getting filesize');

  repeat
    size2 := size;
    if mem <> nil then VirtualFreeEx(processhandle, mem, 0, MEM_RELEASE);
    mem := VirtualAllocEx(processhandle, nil, size, mem_reserve or mem_commit, PAGE_EXECUTE_READWRITE);
    if mem = nil then raise Exception.Create('Failure allocating memory');
    link_object_files(objectfiles, imports, tempfile, ptruint(mem));
    object_to_binary(tempfile, tempfile + '.bin');

    z := tfilestream.Create(tempfile + '.bin', fmOpenRead);
    size := z.Size + 4096;
    z.Free;
  until size <= size2;

  m := tmemorystream.Create;
  m.loadfromfile(tempfile + '.bin');
  WriteProcessMemory(processhandle, mem, m.memory, m.size, x);
  m.Free;

  defined.Clear;
  undefined.Clear;
  nm(tempfile, defined, undefined, True);
end;

procedure t_bin_utils.ld_and_extract(objectfile, linkfilename, extraparams: string;
  imports: t_import_list; var sections: t_binary_sections);
var
  p: TProcess;
  i: integer;

  linkedfilename: string;
  bindata: TMemoryStream;
begin
  p := TProcess.Create(nil);
  try
    p.CurrentDirectory := fpath;
    p.executable := '"' + fpath + prefix + 'ld' + '"';
    p.Options := [poUsePipes, poNoConsole];
    p.Parameters.add(extraparams);
    p.parameters.add(ld_param);
    p.Parameters.Add('-T "' + linkfilename + '"');
    p.Parameters.Add('"' + objectfile + '"');

    for i := 0 to length(imports) - 1 do
      p.Parameters.Add('--defsym=' + imports[i].Name + '=0x' + inttohex(imports[i].address, 8));

    linkedfilename := GetTempFileName;

    p.parameters.add('-o "' + linkedfilename + '"');

    p.Execute;
    p.WaitOnExit;

    if p.ExitCode <> 0 then
    begin
      setlength(lasterror, p.Stderr.NumBytesAvailable + 1);
      p.Stderr.ReadBuffer(lasterror[1], length(lasterror) - 1);
      lasterror[length(lasterror)] := #0;

      raise Exception.Create(lasterror);
    end;

  finally
    p.Free;
  end;

  for i := 0 to length(sections) - 1 do
  begin
    p := TProcess.Create(nil);
    try
      p.CurrentDirectory := fpath;
      p.executable := '"' + fpath + prefix + 'objcopy' + '"';
      p.Options := [poUsePipes, poNoConsole];

      p.Parameters.Add('-Obinary');
      p.Parameters.Add('-j' + sections[i].sectionname);
      p.Parameters.Add(linkedfilename);
      p.Parameters.Add(linkedfilename + '.bin');

      p.Execute;
      p.WaitOnExit;

      if p.ExitCode <> 0 then
      begin
        setlength(lasterror, p.Stderr.NumBytesAvailable + 1);
        p.Stderr.ReadBuffer(lasterror[1], length(lasterror) - 1);
        lasterror[length(lasterror)] := #0;

        raise Exception.Create(lasterror);
      end;

      bindata := TMemoryStream.Create;
      try
        bindata.LoadFromFile(linkedfilename + '.bin');
        setlength(sections[i].Data, bindata.Size);
        bindata.Position := 0;
        bindata.ReadBuffer(sections[i].Data[0], bindata.Size);
      finally
        bindata.Free;
      end;
    finally
      p.Free;
    end;
  end;
end;

procedure t_bin_utils.GetSections(filename: string; var sections: t_section_array);
var
  output: TStringStream;
  p: TProcess;
  ec: integer;

  i, j: integer;

  r: TStringList;

  idx, _name, size: string;

  s: string;
begin
  p := TProcess.Create(nil);
  output := nil;
  r := nil;

  try
    p.CurrentDirectory := fpath;
    p.Executable := '"' + fpath + prefix + 'objdump' + '"';
    p.Options := [poUsePipes, poNoConsole];

    p.Parameters.Add('-h');
    p.Parameters.Add('"' + filename + '"');

    p.Execute;

    output := TStringStream.Create('');

    repeat
      if p.Output.NumBytesAvailable > 0 then
        output.CopyFrom(p.Output, p.Output.NumBytesAvailable)
      else
        sleep(1);
    until not p.Running;

    p.WaitOnExit;

    if p.Output.NumBytesAvailable > 0 then
      output.CopyFrom(p.Output, p.Output.NumBytesAvailable);

    if p.ExitCode <> 0 then
    begin
      setlength(lasterror, p.Stderr.NumBytesAvailable + 1);
      p.Stderr.ReadBuffer(lasterror[1], length(lasterror) - 1);
      lasterror[length(lasterror)] := #0;

      raise Exception.Create(lasterror);
    end;

    r := TStringList.Create;
    output.position := 0;
    r.LoadFromStream(output);

    for i := 0 to r.Count - 1 do
    begin
      s := trim(r[i]);

      if WordCount(r[i], [' ', #8]) > 3 then
      begin
        idx := ExtractWord(1, s, [' ', #8]);

        if TryStrToInt(idx, j) then
        begin
          _name := ExtractWord(2, s, [' ', #8]);
          size := ExtractWord(3, s, [' ', #8]);

          if TryStrToInt('0x' + size, j) then
          begin
            if (j > 0) then
            begin
              setlength(sections, length(sections) + 1);
              sections[length(sections) - 1].Name := _name;
              sections[length(sections) - 1].size := j;
            end;
          end;

        end;
      end;

    end;

  finally
    if r <> nil then
      r.Free;

    if output <> nil then
      output.Free;

    if p <> nil then
      p.Free;
  end;

end;

procedure t_bin_utils.nm(filename: string; defined: TStringList; undefined: TStringList;
  registersymbols: boolean = False);
var
  p: TProcess;
  ec: integer;

  output: TStringStream;
  s: TStringList;
  i, j: integer;
  line: string;

  str: string;
  a: ptruint;
  e: integer;
begin
  output := TStringStream.Create('');
  p := TProcess.Create(nil);
  try
    p.CurrentDirectory := fpath;
    p.Executable := '"' + fpath + prefix + 'nm' + '"';
    p.Options := [poUsePipes, poNoConsole];
    p.Parameters.Add('"' + filename + '"');

    p.Execute;

    repeat
      if p.Output.NumBytesAvailable > 0 then
        output.CopyFrom(p.Output, p.Output.NumBytesAvailable)
      else
        sleep(1);
    until not p.Running;

    p.WaitOnExit;

    if p.Output.NumBytesAvailable > 0 then
      output.CopyFrom(p.Output, p.Output.NumBytesAvailable);

    ec := p.ExitCode;
    if ec = 0 then
    begin
      s := TStringList.Create;
      output.Position := 0;
      s.LoadFromStream(output);
      for i := 0 to s.Count - 1 do
      begin
        line := trim(s[i]);
        if (length(line) > 2) then
        begin
          if (line[1] = 'U') then
          begin
            str := copy(line, 3, length(line));

            if (defined.IndexOf(str) <> -1) or (undefined.IndexOf(str) <> -1) then continue;
            undefined.add(str);
          end
          else
          begin
            str := copy(line, RPos(' ', line) + 1, length(line));
            j := undefined.IndexOf(str);
            if j <> -1 then undefined.Delete(j);

            defined.add(str);

          end;
        end;
      end;
      s.Free;
    end
    else
    begin
      setlength(lasterror, p.Stderr.NumBytesAvailable + 1);
      p.Stderr.ReadBuffer(lasterror[1], length(lasterror) - 1);
      lasterror[length(lasterror)] := #0;

      raise Exception.Create(lasterror);
    end;
  finally
    p.Free;
    output.Free;
  end;
end;

procedure t_bin_utils.strip_section(objectfile: string; section: string);
var
  p: TProcess;
begin
  p := tprocess.Create(nil);
  p.CurrentDirectory := fpath;
  p.Executable := '"' + fpath + prefix + 'objcopy' + '"';
  p.Options := [poUsePipes, poWaitOnExit, poNoConsole];
  p.parameters.add('--remove-section ' + section);
  p.Execute;
  p.WaitOnExit;

  p.Free;
end;

function t_bin_utils.compile(script: TStringList): boolean;
var
  p: TProcess;
  inputfile: string = '';
  outputfile: string = '';

  i, j: integer;
  found: boolean;
  outputfilelist: TStringList;
begin
  Result := False;
  p := tprocess.Create(nil);
  inputfile := GetTempFileName;
  DeleteFile(inputfile + '.c');
  DeleteFile(outputfile + '.o');
  if renamefile(inputfile, inputfile + '.c') then
  begin
    outputfile := inputfile + '.o';
    inputfile := inputfile + '.c';

    try
      script.SaveToFile(inputfile);
      p.CurrentDirectory := fpath;
      p.Executable := '"' + fpath + prefix + 'gcc' + '"';
      p.Options := [poUsePipes, poWaitOnExit, poNoConsole];
      p.parameters.add('-c "' + inputfile + '"');
      p.parameters.add('-o "' + outputfile + '"');
      p.parameters.add(outputfile);

      p.Execute;
      if p.WaitOnExit then
      begin
        if p.exitcode = 0 then
        begin
          strip_section(outputfile, '.pdata');

          outputfilelist := TStringList.Create;
          outputfilelist.add(outputfile);
          ld_and_inject(outputfilelist);
          outputfilelist.Free;
        end;
      end;
    finally
      if inputfile <> '' then
        deletefile(inputfile);

      if outputfile <> '' then
        deletefile(outputfile);
    end;

  end;
end;

function t_bin_utils.compile_project(filelist: TStringList): boolean;
begin
  Result := False;
end;

function t_bin_utils.assemble(script: TStringList; extraparams: string;
  out filename: string): boolean;
var
  p: TProcess;
  origfile: string;
  ec: integer;
begin
  p := TProcess.Create(nil);
  origfile := GetTempFileName;
  script.SaveToFile(origfile);

  filename := GetTempFileName;

  try
    p.CurrentDirectory := fpath;
    p.Executable := '"' + fpath + prefix + 'as' + '"';
    p.Options := [poUsePipes, poWaitOnExit, poNoConsole];

    p.Parameters.add(extraparams);
    p.parameters.add(as_param);
    p.Parameters.Add('"' + origfile + '"');
    p.Parameters.Add('-o "' + filename + '"');

    p.Execute;
    p.WaitOnExit;

    ec := p.ExitCode;

    Result := ec = 0;

    if not Result then
    begin
      setlength(lasterror, p.Stderr.NumBytesAvailable + 1);
      p.Stderr.ReadBuffer(lasterror[1], length(lasterror) - 1);
      lasterror[length(lasterror)] := #0;

      raise Exception.Create(lasterror);
    end;

  finally
    p.Free;
    deletefile(origfile);
  end;
end;

initialization
  binutilslist := TList.Create;

finalization
  if binutilslist <> nil then
    binutilslist.Free;

end.
