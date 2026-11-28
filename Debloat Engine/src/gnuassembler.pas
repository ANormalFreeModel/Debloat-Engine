unit GnuAssembler;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, NewKernelHandler, ProcessHandlerUnit, strutils,
  Dialogs, commonTypeDefs;

procedure gnuassemble(originalscript: TStrings);

implementation

uses simpleaobscanner, symbolhandler, binutils, elftypes, elfconsts, MemoryQuery,
  globals, UnexpectedExceptionsHelper;

resourcestring
  rs_invalid_elf_file = 'Invalid ELF file';
  rs_doesnt_seem_to_be_a_valid_elf_file = ' doesn''t seem to be a valid ELF file';
  rs_configure_a_valid_binutils_setup_first = 'Configure a valid binutils setup first';
  rs_the_aob_for = 'The AOB for ';
  rs_could_not_be_found = ' could not be found';
  rs_the_proper_format_of_asection_is =
    'The proper format of .asection is : .asection <name> <preferedaddress>';
  rs_the_proper_format_of_msection_is =
    'The proper format of .msection is : .msection <name> <address> <optional expected size>';
  rs_no_binutils_installed = 'No binutils installed';
  rs_took = ' took ';
  rs_bytes_while = ' bytes while ';
  rs_where_expected = ' where expected';
  rs_gnu_assembler_error = 'GNU Assembler error';

type

  p_elf32_hdr = ^TElf32Hdr;
  p_elf64_hdr = ^TElf64Hdr;
  p_elf_ident = ^TElfIdent;
  p_elf32_sect_hdr = ^TElf32SectHdr;

procedure get_sections_from_elf32(mem: pbyte; size: integer; var sections: t_section_array);
var
  Header: p_elf32_hdr;
  section_headers: p_elf32_sect_hdr;
  i: integer;

  stringsection: integer;
  sectionstrings: pchar;

  sectionname: string;
begin
  Header := @mem[16];

  if Header^.SectHdrOffset > size then raise Exception.Create(rs_invalid_elf_file);
  section_headers := @mem[Header^.SectHdrOffset];

  if ptruint(@section_headers[Header^.SectHdrNum - 1]) - ptruint(mem) > size then
    raise Exception.Create(rs_invalid_elf_file);

  stringsection := Header^.NameTableIndex;
  if stringsection > Header^.SectHdrNum then raise Exception.Create(rs_invalid_elf_file);

  sectionstrings := @mem[section_headers[stringsection].Offset];

  for i := 0 to Header^.SectHdrNum - 1 do
  begin
    sectionname := PChar(@sectionstrings[section_headers[i].NameIdx]);

    if (section_headers[i].Size > 0) and ((section_headers[i].Flags and SHF_ALLOC) = SHF_ALLOC) then
    begin
      setlength(sections, length(sections) + 1);
      sections[length(sections) - 1].Name := sectionname;
      sections[length(sections) - 1].size := section_headers[i].Size;
    end;
  end;
end;

procedure get_sections_from_elf64(mem: pbyte; size: integer; var sections: t_section_array);
var
  Header: p_elf64_hdr;
  section_headers: PElf64SectHdr;
  i: integer;

  stringsection: integer;
  sectionstrings: pchar;

  sectionname: string;
begin
  Header := @mem[16];

  if Header^.SectHdrOffset > size then raise Exception.Create(rs_invalid_elf_file);
  section_headers := @mem[Header^.SectHdrOffset];

  if ptruint(@section_headers[Header^.SectHdrNum - 1]) - ptruint(mem) > size then
    raise Exception.Create(rs_invalid_elf_file);

  stringsection := Header^.NameTableIndex;
  if stringsection > Header^.SectHdrNum then raise Exception.Create(rs_invalid_elf_file);

  sectionstrings := @mem[section_headers[stringsection].Offset];

  for i := 0 to Header^.SectHdrNum - 1 do
  begin
    sectionname := PChar(@sectionstrings[section_headers[i].NameIdx]);

    if (section_headers[i].Size > 0) and ((section_headers[i].Flags and SHF_ALLOC) = SHF_ALLOC) then
    begin
      setlength(sections, length(sections) + 1);
      sections[length(sections) - 1].Name := sectionname;
      sections[length(sections) - 1].size := section_headers[i].Size;
    end;
  end;
end;

procedure get_sections_from_elf(elffile: string; var sections: t_section_array);
var
  ms: TMemorystream;
  buf: p_elf_ident;
begin
  ms := tmemorystream.Create;
  try
    ms.LoadFromFile(elffile);
    buf := p_elf_ident(ms.Memory);

    if buf^.Magic <> ELFMAGIC then
      raise Exception.Create(elffile + rs_doesnt_seem_to_be_a_valid_elf_file);

    if buf^.ElfClass = ELFCLASS32 then get_sections_from_elf32(pbyte(buf), ms.size, sections)
    else
    if buf^.ElfClass = ELFCLASS64 then get_sections_from_elf64(pbyte(buf), ms.size, sections);
  finally
    ms.Free;
  end;
end;

function gnuassemble2(originalscript: TStrings; targetself: boolean;
  var ce_alloc_array: tce_alloc_array): boolean;
var
  nmdisabled: boolean;
  i, j, k, l: integer;
  line: string;

  p1, p2, p3: string;

  a: ptruint;

  sections: array of record
    Name: string;
    allocate: boolean;
    address: ptruint;
    expectedsize: dword;
    actualsize: dword;
    end;

  binarysections: t_binary_sections;

  imports: t_import_list;

  elfsections: t_section_array;

  script: TStringList;
  o: string;
  found: boolean;

  lnkfile: TStringList;
  lnkfilename: string;

  defined, undefinedimports: TStringList;
  x: ptruint;
  op: dword;

  extraparams_as, extraparams_ld: string;

  bu: t_bin_utils;
  vpe: boolean;
begin
  Result := False;
  if (binutilslist.Count = 0) then
    raise Exception.Create(rs_configure_a_valid_binutils_setup_first);

  bu := nil;

  script := TStringList.Create;
  script.Assign(originalscript);
  nmdisabled := False;

  setlength(imports, 0);
  setlength(sections, 0);

  try
    try

      i := 0;

      while i < script.Count do
      begin
        line := lowercase(trim(script[i]));
        if (length(line) > 1) then
        begin
          if (line[1] = '.') then
          begin
            case line[2] of
              'a':
              begin
                if copy(line, 1, 9) = '.aobscan ' then
                begin
                  if wordcount(line, [' ']) >= 3 then
                  begin
                    p1 := ExtractWord(2, line, [' ']);
                    j := WordPosition(3, line, [' ']);
                    p2 := copy(line, j, length(line));
                  end;
                  a := findaob(p2);

                  if a = 0 then raise Exception.Create(rs_the_aob_for + p1 + rs_could_not_be_found);

                  script[i] := '.msection ' + p1 + ' 0x' + inttohex(a, 8);
                  continue;
                end
                else
                if copy(line, 1, 10) = '.asection ' then
                begin
                  j := wordcount(line, [' ']);
                  if (j <= 1) or (j > 3) then
                    raise Exception.Create(rs_the_proper_format_of_asection_is);

                  p1 := extractword(2, line, [' ']);

                  if j = 3 then
                    p2 := extractword(3, line, [' '])
                  else
                    p2 := '';

                  j := length(sections);
                  setlength(sections, j + 1);
                  sections[j].Name := '_' + p1;

                  if p2 <> '' then
                  begin
                    try
                      sections[j].address := StrToQWord(p2)
                    except
                      sections[j].address := symhandler.get_address_from_name(p2);
                    end;
                  end
                  else
                    sections[j].address := 0;

                  sections[j].allocate := True;
                  sections[j].expectedsize := 0;

                  script[i] := '.section _' + p1 + ',"xa"';
                  script.Insert(i + 1, p1 + ':');
                end;
              end;

              'b':
              begin
                if copy(line, 1, 10) = '.binutils ' then
                begin
                  p1 := trim(copy(line, 11, length(line) - 1));

                  for i := 0 to binutilslist.Count - 1 do
                  begin
                    if t_bin_utils(binutilslist[i]).Name = p1 then
                    begin
                      bu := t_bin_utils(binutilslist[i]);
                      break;
                    end;
                  end;

                end;
              end;

              'e':
              begin
                if copy(line, 1, 13) = '.extraparams_' then
                begin
                  if length(line) > 15 then
                  begin
                    if copy(line, 14, 3) = 'as ' then
                      extraparams_as := copy(line, 17, length(line))
                    else
                    if copy(line, 14, 3) = 'ld ' then
                      extraparams_ld := copy(line, 17, length(line));
                  end;
                end;
              end;

              'i':
              begin
                if copy(line, 1, 8) = '.import ' then
                begin

                  j := WordCount(line, [' ', ',']);
                  for k := 2 to j do
                  begin
                    l := length(imports);
                    setlength(imports, l + 1);
                    imports[l].Name := ExtractWord(k, line, [' ', ',']);
                    imports[l].address := symhandler.get_address_from_name(imports[l].Name);
                  end;

                  setlength(imports, j + 1);
                end;
              end;

              'm':
              begin
                if copy(line, 1, 10) = '.msection ' then
                begin
                  j := wordcount(line, [' ']);
                  if (j <= 1) or (j > 4) then
                    raise Exception.Create(rs_the_proper_format_of_msection_is);

                  p1 := extractword(2, line, [' ']);
                  p2 := extractword(3, line, [' ']);

                  if j = 4 then
                    p3 := extractword(4, line, [' '])
                  else
                    p3 := '';

                  j := length(sections);
                  setlength(sections, j + 1);
                  sections[j].Name := '_' + p1;

                  try
                    sections[j].address := StrToQWord(p2)
                  except
                    sections[j].address := symhandler.get_address_from_name(p2);
                  end;

                  sections[j].allocate := False;
                  if p3 <> '' then
                    sections[j].expectedsize := StrToInt(p3)
                  else
                    sections[j].expectedsize := 0;

                  script[i] := '.section _' + p1 + ',"xa"';
                  script.Insert(i + 1, p1 + ':');
                end;

              end;

              'n': if line = '.nonm' then nmdisabled := True;

            end;
          end;
        end;

        Inc(i);
      end;

      if (bu = nil) then
        bu := default_binutils;

      if (bu = nil) and (binutilslist.Count > 0) then
        bu := t_bin_utils(binutilslist[0]);

      if bu = nil then
        raise Exception.Create(rs_no_binutils_installed);

      bu.assemble(script, extraparams_as, o);

      setlength(elfsections, 0);

      try
        get_sections_from_elf(o, elfsections);
      except

        bu.GetSections(o, elfsections);
      end;

      for i := 0 to length(elfsections) - 1 do
      begin
        found := False;
        for j := 0 to length(sections) - 1 do
        begin
          if sections[j].Name = elfsections[i].Name then
          begin
            sections[j].actualsize := elfsections[i].size;
            found := True;
            break;
          end;
        end;

        if not found then
        begin

          j := length(sections);
          setlength(sections, j + 1);
          sections[j].Name := elfsections[i].Name;
          sections[j].actualsize := elfsections[i].size;
          sections[j].allocate := True;
          sections[j].expectedsize := 0;
          sections[j].address := 0;
        end;
      end;

      for i := 0 to length(sections) - 1 do
      begin
        if sections[i].allocate then
        begin
          if sections[i].address = 0 then
            sections[i].address :=
              ptrUint(virtualallocex(processhandle, nil, sections[i].actualsize + 1024,
              MEM_RESERVE or MEM_COMMIT, page_execute_readwrite))
          else
            sections[i].address :=
              ptrUint(virtualallocex(processhandle, find_free_block_for_region(
              sections[i].address, sections[i].actualsize + 1024), sections[i].actualsize + 1024,
              MEM_RESERVE or MEM_COMMIT, page_execute_readwrite));

          if allocs_add_to_unexpected_exception_list then
            add_unexpected_exception_region(sections[i].address, sections[i].actualsize + 1024);
        end;
      end;

      lnkfile := TStringList.Create;
      lnkfile.add('SECTIONS');
      lnkfile.add('{');
      for i := 0 to length(sections) - 1 do
        lnkfile.add(sections[i].Name + ' 0x' + inttohex(sections[i].address, 8) + ' : { *. }');

      lnkfile.add('}');

      lnkfilename := GetTempFileName;
      lnkfile.SaveToFile(lnkfilename);
      lnkfile.Free;

      if not nmdisabled then
      begin

        undefinedimports := TStringList.Create;
        defined := TStringList.Create;
        bu.nm(o, defined, undefinedimports);

        for i := 0 to undefinedimports.Count - 1 do
        begin
          found := False;
          for j := 0 to length(imports) - 1 do
          begin
            if imports[j].Name = undefinedimports[i] then
              found := True;
          end;

          if not found then
          begin
            j := length(imports);
            setlength(imports, j + 1);
            imports[j].Name := undefinedimports[i];
            imports[j].address := symhandler.get_address_from_name(imports[j].Name);
          end;
        end;
        undefinedimports.Free;
        defined.Free;

      end;

      setlength(binarysections, length(sections));
      for i := 0 to length(sections) - 1 do
        binarysections[i].sectionname := sections[i].Name;

      bu.ld_and_extract(o, lnkfilename, extraparams_ld, imports, binarysections);

      for i := 0 to length(sections) - 1 do
      begin
        if (sections[i].expectedsize > 0) then
        begin
          for j := 0 to length(binarysections) - 1 do
          begin
            if sections[i].Name = binarysections[j].sectionname then
            begin

              if (sections[i].expectedsize > 0) and
                (sections[i].expectedsize < length(binarysections[j].Data)) then
                raise Exception.Create(sections[i].Name + rs_took + IntToStr(
                  length(binarysections[j].Data)) + rs_bytes_while + IntToStr(sections[i].expectedsize) +
                  rs_where_expected);
              break;
            end;

          end;
        end;
      end;

      for i := 0 to length(sections) - 1 do
      begin
        for j := 0 to length(binarysections) - 1 do
        begin
          if sections[i].Name = binarysections[j].sectionname then
          begin
            vpe := (not skip_virtual_protect_ex) and virtualprotectex(processhandle,
              pointer(sections[i].address), length(binarysections[j].Data), PAGE_EXECUTE_READWRITE, op);
            WriteProcessMemory(processhandle, pointer(sections[i].address),
              @binarysections[j].Data[0], length(binarysections[j].Data), x);
            if vpe then virtualprotectex(processhandle, pointer(sections[i].address),
                length(binarysections[j].Data), op, op);
          end;
        end;
      end;

      deletefile(lnkfilename);
      deletefile(o);

      Result := True;
    finally
      script.Free;
    end;

  except
    on e: Exception do
    begin
      MessageDlg(rs_gnu_assembler_error, e.message, mtError, [mbOK], 0);
    end;
  end;

end;

procedure gnuassemble(originalscript: TStrings);
var
  a: tce_alloc_array;
begin

  gnuassemble2(originalscript, False, a);
end;

end.
