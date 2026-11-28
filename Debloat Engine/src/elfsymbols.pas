unit elfsymbols;

{$mode OBJFPC}

interface

uses
  {$ifdef JNI}
  Classes, SysUtils, elftypes, elfconsts, networkInterface, unixporthelper, newkernelhandler, processhandlerunit;
  {$else}
  {$ifdef darwin}
  macport,
  {$endif}
  Classes, SysUtils, elftypes, elfconsts, networkInterface, cefuncproc,
  newkernelhandler, processhandlerunit;
  {$endif}

function enum_elf_symbols(modulename: string; modulebase: ptruint;
  callback: t_network_enum_sym_callback): boolean;

implementation

type
  p_elf64_hdr = ^TElf64Hdr;
  p_elf32_sect_hdr = ^TElf32SectHdr;
  p_elf32_symbol = ^TElf32Symbol;

procedure load_string_table32(modulebase: ptruint; section_headers: p_elf32_sect_hdr;
  stringTable: ppchar; index: integer);
var
  br: ptruint;
begin
  if (stringtable[index] = nil) and (section_headers[index]._Type = SHT_STRTAB) then
  begin
    stringtable[index] := getmem(section_headers[index].Size);
    if not readProcessMemory(processhandle, pointer(modulebase + section_headers[index].Offset),
      stringTable[index], section_headers[index].Size, br) then
      FreeMemAndNil(stringtable[index]);
  end;
end;

function enum_elf_symbols32(modulename: string; modulebase: ptruint;
  callback: t_network_enum_sym_callback): boolean;
var
  ELFHeader: TElf32Hdr;
  section_headers: p_elf32_sect_hdr;

  i, j: integer;
  maxindex: integer;

  symboltable: p_elf32_symbol;

  Name: pchar;

  address: ptruint;
  br: PTRUINT;

  stringtable: ppchar;
begin
  Result := False;
  if readprocessmemory(processhandle, pointer(modulebase + sizeof(TElfIdent)),
    @ELFHeader, sizeof(ELFHeader), br) then
  begin
    if ELFHeader.SectHdrOffset = 0 then exit;
    if ELFHeader.SectHdrEntrySize <> sizeof(TElf32SectHdr) then exit;

    getmem(section_headers, ELFHeader.SectHdrEntrySize * ELFHeader.SectHdrNum);
    getmem(stringtable, ELFHeader.SectHdrNum * sizeof(PChar));
    FillByte(stringtable^, ELFHeader.SectHdrNum * sizeof(PChar), 0);

    try
      if not ReadProcessMemory(processhandle, pointer(modulebase + ELFHeader.SectHdrOffset),
        section_headers, ELFHeader.SectHdrEntrySize * ELFHeader.SectHdrNum, br) then exit;

      load_string_table32(modulebase, section_headers, stringtable, ELFHeader.NameTableIndex);

      for i := 0 to ELFHeader.SectHdrNum - 1 do
      begin
        if ((section_headers[i]._Type = SHT_SYMTAB) or (section_headers[i]._Type = SHT_DYNSYM)) and
          (section_headers[i].Size > 0) then
        begin
          if section_headers[i].EntSize <> sizeof(TElf32Symbol) then continue;
          if section_headers[i].Link >= ELFHeader.SectHdrNum then continue;

          getmem(symboltable, section_headers[i].size);
          try
            if not readProcessMemory(processhandle, pointer(modulebase + section_headers[i].Offset),
              symboltable, section_headers[i].Size, br) then continue;

            if section_headers[section_headers[i].Link]._Type = SHT_STRTAB then
              load_string_table32(modulebase, section_headers, stringtable,
                section_headers[i].Link);

            if stringtable[section_headers[i].Link] = nil then continue;

            maxindex := section_headers[i].Size div section_headers[i].EntSize;
            for j := 0 to maxindex - 1 do
            begin
              if symbolTable[j].Value = 0 then continue;

              Name := @(stringTable[section_headers[i].Link][symbolTable[j].Name]);
              address := modulebase + symboltable[j].Value;

              if Name <> '' then
                callback(modulename, Name, address, symboltable[j].Size, False);
            end;
          finally
            freemem(symboltable);
          end;
        end;
      end;
    finally
      freemem(section_headers);
      for i := 0 to ELFHeader.SectHdrNum - 1 do
      begin
        if stringtable[i] <> nil then
          FreeMemAndNil(stringtable[i]);
      end;
      FreeMemAndNil(stringtable);
    end;
  end;
end;

procedure load_string_table64(modulebase: ptruint; section_headers: PElf64SectHdr;
  stringTable: ppchar; index: integer);
var
  br: ptruint;
begin
  if (stringtable[index] = nil) and (section_headers[index]._Type = SHT_STRTAB) then
  begin
    stringtable[index] := getmem(section_headers[index].Size);
    if not readProcessMemory(processhandle, pointer(modulebase + section_headers[index].Offset),
      stringTable[index], section_headers[index].Size, br) then
      FreeMemAndNil(stringtable[index]);
  end;
end;

function enum_elf_symbols64(modulename: string; modulebase: ptruint;
  callback: t_network_enum_sym_callback): boolean;
var
  ELFHeader: TElf64Hdr;
  section_headers: PElf64SectHdr;

  i, j: integer;
  maxindex: integer;

  symboltable: PElf64Symbol;

  Name: pchar;

  address: ptruint;
  br: PTRUINT;

  stringtable: ppchar;
begin
  Result := False;
  if readprocessmemory(processhandle, pointer(modulebase + sizeof(TElfIdent)),
    @ELFHeader, sizeof(ELFHeader), br) then
  begin
    if ELFHeader.SectHdrOffset = 0 then exit;
    if ELFHeader.SectHdrEntrySize <> sizeof(TElf64SectHdr) then exit;

    getmem(section_headers, ELFHeader.SectHdrEntrySize * ELFHeader.SectHdrNum);
    getmem(stringtable, ELFHeader.SectHdrNum * sizeof(PChar));
    FillByte(stringtable^, ELFHeader.SectHdrNum * sizeof(PChar), 0);

    try
      if not ReadProcessMemory(processhandle, pointer(modulebase + ELFHeader.SectHdrOffset),
        section_headers, ELFHeader.SectHdrEntrySize * ELFHeader.SectHdrNum, br) then exit;

      load_string_table64(modulebase, section_headers, stringtable, ELFHeader.NameTableIndex);

      for i := 0 to ELFHeader.SectHdrNum - 1 do
      begin
        if ((section_headers[i]._Type = SHT_SYMTAB) or (section_headers[i]._Type = SHT_DYNSYM)) and
          (section_headers[i].Size > 0) then
        begin
          if section_headers[i].EntSize <> sizeof(TElf64Symbol) then continue;
          if section_headers[i].Link >= ELFHeader.SectHdrNum then continue;

          getmem(symboltable, section_headers[i].size);
          try
            if not readProcessMemory(processhandle, pointer(modulebase + section_headers[i].Offset),
              symboltable, section_headers[i].Size, br) then continue;

            if section_headers[section_headers[i].Link]._Type = SHT_STRTAB then
              load_string_table64(modulebase, section_headers, stringtable,
                section_headers[i].Link);

            if stringtable[section_headers[i].Link] = nil then continue;

            maxindex := section_headers[i].Size div section_headers[i].EntSize;
            for j := 0 to maxindex - 1 do
            begin
              if symbolTable[j].Value = 0 then continue;

              Name := @(stringTable[section_headers[i].Link][symbolTable[j].Name]);
              address := modulebase + symboltable[j].Value;

              if Name <> '' then
                callback(modulename, Name, address, symboltable[j].Size, False);
            end;
          finally
            freemem(symboltable);
          end;
        end;
      end;
    finally
      freemem(section_headers);
      for i := 0 to ELFHeader.SectHdrNum - 1 do
      begin
        if stringtable[i] <> nil then
          FreeMemAndNil(stringtable[i]);
      end;
      FreeMemAndNil(stringtable);
    end;
  end;
end;

function enum_elf_symbols(modulename: string; modulebase: ptruint;
  callback: t_network_enum_sym_callback): boolean;
var
  ElfIdent: TElfIdent;
  magic: string;
  br: ptruint;
begin
  Result := False;
  if ReadProcessMemory(processhandle, pointer(modulebase), @ElfIdent, sizeof(ElfIdent), br) then
  begin
    if ElfIdent.Magic = ELFMAGIC then
    begin
      if ElfIdent.ElfClass = ELFCLASS32 then
        Result := enum_elf_symbols32(modulename, modulebase, callback)
      else
        Result := enum_elf_symbols64(modulename, modulebase, callback);
    end;
  end;
end;

end.
