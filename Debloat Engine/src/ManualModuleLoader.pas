unit ManualModuleLoader;

{$MODE Delphi}

interface

{$ifdef windows}

uses windows, LCLIntf, classes, sysutils, imagehlp, dialogs, PEInfoFunctions,CEFuncProc,
     NewKernelHandler, symbolhandler, dbk32functions, vmxfunctions, commonTypeDefs,
     SymbolListHandler, symbolhandlerstructs, StringHashList;

resourcestring
  rs_mml_not_a_valid_file = 'not a valid file';
  rs_mml_not_a_valid_header = 'Not a valid header';
  rs_mml_tried_loading_a64_bit_module_on_a32_bit_system = 'Tried loading a 64-bit module on a 32-bit system';
  rs_mml_allocation_error = 'Allocation error';
  rs_mml_failed_finding_address_of = 'failed finding address of ';

type TModuleLoader=class
  private
    filename: string;
    FLoaded: boolean;
    FEntrypoint: ptruint;
    fSymbolList: t_symbol_list_handler;

    destination_base: ptruint;
    modulesize: integer;
    is64bit: boolean;
    isdriver: boolean;

    pid: dword;

    importlist: TStringHashList;
    procedure cleanup_export_list;
    function find_kernel_module_export(modulename: string; exportname: string): ptruint;
    procedure create_from_memory_stream(memstream: tmemorystream);
  public
    Exporttable: TStringlist;
    procedure create_symbol_list_handler;
    constructor create(filename: string);
    constructor create(memstream: tmemorystream; filename: string='<memstream>.dll');
  published
    property BaseAddress: ptruint read destination_base;
    property Loaded: boolean read FLoaded;
    property EntryPoint: ptruint read FEntryPoint;
    property SymbolList: t_symbol_list_handler read fSymbolList;
end;

{$endif}

implementation

{$ifdef windows}
uses ProcessHandlerUnit;

procedure TModuleLoader.create_symbol_list_handler;
var
  i: integer;
  a: ptruint;
  module: string;
  s: string;
  size: integer;
begin
  module:=ExtractFileName(filename);
  fSymbolList:=t_symbol_list_handler.create;
  fSymbolList.name:=filename;

  fSymbolList.AddModule(module,filename,destination_base,modulesize,is64bit);

  module:=ChangeFileExt(module,'');
  for i:=0 to Exporttable.Count-1 do
  begin
    s:=exporttable[i];
    a:=ptruint(exporttable.Objects[i]);
    s:=copy(s,pos('-',s)+2,length(s));
    fSymbolList.AddSymbol(module, Module+'.'+s, a, 4,false, nil);
    fSymbolList.AddSymbol(module,s,a,4,true);
  end;

  fSymbolList.PID:=pid;

  symhandler.add_symbol_list(fSymbolList);
end;

procedure TModuleLoader.cleanup_export_list;
begin
  if importlist<>nil then
  begin
    freeandnil(importlist);
  end;

end;

function TModuleLoader.find_kernel_module_export(modulename: string; exportname: string): ptruint;
begin

  if importlist=nil then
    importlist:=TStringHashList.Create(true);

  result:=0;
end;

constructor TModuleLoader.create(memstream: tmemorystream; filename: string='<memstream>.dll');
begin
  inherited create;

  self.filename:=filename;
  create_from_memory_stream(memstream);
end;

constructor TModuleLoader.create(filename: string);
var m: TMemoryStream;
begin
  inherited create;

  self.filename:=filename;

  m:=tmemorystream.create;
  try
    m.LoadFromFile(filename);
    create_from_memory_stream(m);
  finally
    m.free;
  end;
end;

procedure TModuleLoader.create_from_memory_stream(memstream: tmemorystream);
var
  i,j,k: integer;
  filemap: TMemorystream;
  tempmap: tmemorystream;
  ImageNTHeader: PImageNtHeaders;
  ImageBaseRelocation: PIMAGE_BASE_RELOCATION;
  ImageSectionHeader: PImageSectionHeader;
  ImageExportDirectory: PImageExportDirectory;
  image_import_directory: p_image_import_directory;
  importmodulename: string;
  importaddress: ptruint;
  importfunctionname: string;
  importfunctionnamews: widestring;

  numberofrva: integer;
  maxaddress: ptrUint;

  basedifference: dword;
  basedifference64: uint64;
  x: PtrUInt;
  funcaddress: uint64;
  haserror: boolean;

  processhandle: thandle;
  mi: TModuleInfo;
begin
  exporttable:=tstringlist.create;

  pid:=processid;

  if pid=0 then
    pid:=GetCurrentProcessId;

  processhandle:=dbk32functions.OP(ifthen<dword>(GetSystemType<=6,$1f0fff, process_all_access), true, pid);

  filemap:=memstream;
  filemap.Position:=0;
  try
    if PImageDosHeader(filemap.Memory)^.e_magic<>IMAGE_DOS_SIGNATURE then
      raise exception.create(rs_mml_not_a_valid_file);

    tempmap:=tmemorystream.Create;
    try
      ImageNtHeader:=peinfo_get_image_nt_headers(filemap.Memory, filemap.Size);
      if ImageNtHeader=nil then
        raise exception.create(rs_mml_not_a_valid_header);

      if ImageNTHeader^.FileHeader.Machine=$8664 then
      begin
        is64bit:=true;
        if not Is64bitOS then
          raise exception.create(rs_mml_tried_loading_a64_bit_module_on_a32_bit_system);

        numberofrva:=PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.NumberOfRvaAndSizes;
      end else
      begin
        is64bit:=false;
        numberofrva:=ImageNTHeader^.OptionalHeader.NumberOfRvaAndSizes;
      end;

      ImageSectionHeader:=PImageSectionHeader(ptrUint(@ImageNTHeader^.OptionalHeader)+ImageNTHeader^.FileHeader.SizeOfOptionalHeader);

      maxaddress:=0;
      for i:=0 to ImageNTHeader^.FileHeader.NumberOfSections-1 do
      begin
        if maxaddress<(ImageSectionHeader.VirtualAddress+ImageSectionHeader.SizeOfRawData) then
          maxaddress:=ImageSectionHeader.VirtualAddress+ImageSectionHeader.SizeOfRawData;

        inc(ImageSectionHeader);
      end;

      ImageSectionHeader:=PImageSectionHeader(ptrUint(@ImageNTHeader^.OptionalHeader)+ImageNTHeader^.FileHeader.SizeOfOptionalHeader);

      tempmap.Size:=maxaddress;
      ZeroMemory(tempmap.memory, tempmap.size);

      modulesize:=tempmap.size;

      for i:=0 to ImageNTHeader^.FileHeader.NumberOfSections-1 do
      begin
        CopyMemory(@pbytearray(tempmap.memory)[ImageSectionHeader.VirtualAddress], @pbytearray(filemap.memory)[ImageSectionHeader.PointerToRawData], ImageSectionHeader.SizeOfRawData);
        inc(ImageSectionHeader);
      end;

      if uppercase(ExtractFileExt(filename))='.SYS' then
      begin

        isdriver:=true;

        destination_base:=KernelAlloc64(maxaddress);

      end
      else
      begin

        isdriver:=false;
        destination_base:=ptrUint(VirtualAllocEx(processhandle, nil,maxaddress, MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE));

      end;

      if destination_base=0 then raise exception.create(rs_mml_allocation_error);

      FEntryPoint:=destination_base+ImageNTHeader^.OptionalHeader.AddressOfEntryPoint;

      if is64bit then
      begin
        CopyMemory(tempmap.memory, filemap.memory, PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.SizeOfHeaders);

        basedifference:=dword(destination_base)-PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.ImageBase;
        basedifference64:=destination_base-PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.ImageBase;
      end
      else
      begin
        CopyMemory(tempmap.memory, filemap.memory, ImageNTHeader^.OptionalHeader.SizeOfHeaders);
        basedifference:=dword(destination_base)-ImageNTHeader^.OptionalHeader.ImageBase;
        basedifference64:=0;
      end;

      for i:=0 to numberofrva-1 do
      begin
        if (is64bit and (PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress=0)) or
           ((not is64bit) and (ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress=0)) then
          continue;

        case i of
          0:
          begin

            if is64bit then
              ImageExportDirectory:=PImageExportDirectory(ptrUint(tempmap.memory)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress)
            else
              ImageExportDirectory:=PImageExportDirectory(ptrUint(tempmap.memory)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);

            if ImageExportDirectory.NumberOfFunctions=ImageExportDirectory.NumberOfNames then
            begin
              for j:=0 to ImageExportDirectory.NumberOfFunctions-1 do
              begin
                k:=pwordarray(ptrUint(tempmap.memory)+ImageExportDirectory.AddressOfNameOrdinals)[j];
                exporttable.AddObject(format('%s - %s',[inttohex(destination_base+pdwordarray(ptrUint(tempmap.memory)+ImageExportDirectory.AddressOfFunctions)[k],1), pchar(ptrUint(tempmap.memory)+pdwordarray(ptrUint(tempmap.memory)+ImageExportDirectory.AddressOfNames)[j])]), pointer(destination_base+pdwordarray(ptrUint(tempmap.memory)+ImageExportDirectory.AddressOfFunctions)[k]));
              end;
            end;
          end;

          1:
          begin
            j:=0;
            if is64bit then
              image_import_directory:=p_image_import_directory(ptrUint(tempmap.memory)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress)
            else
              image_import_directory:=p_image_import_directory(ptrUint(tempmap.memory)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);

            while (j<45) do
            begin
              if image_import_directory.name=0 then break;

              if image_import_directory.ForwarderChain<>$ffffffff then
              begin
                importmodulename:=pchar(ptrUint(tempmap.memory)+image_import_directory.name);
                if not isdriver then
                begin
                  if not symhandler.getmodulebyname(importmodulename, mi) then
                    inject_dll(importmodulename);
                end;

                importmodulename:=ChangeFileExt(importmodulename, '');

                k:=0;
                if is64bit then
                begin
                  while PUINT64(ptrUint(tempmap.memory)+image_import_directory.FirstThunk+8*k)^<>0 do
                  begin
                    importaddress:=ptrUint(tempmap.memory)+image_import_directory.FirstThunk+8*k;
                    importfunctionname:=pchar(ptrUint(tempmap.memory)+pdword(importaddress)^+2);

                    if isDriver then
                    begin
                      importfunctionnamews:=importfunctionname;
                      funcaddress:=GetKProcAddress64(@importfunctionnamews[1]);
                      if funcaddress=0 then
                      begin
                        funcaddress:=find_kernel_module_export(importmodulename, importfunctionname);
                        if funcaddress=0 then
                          raise exception.create(rs_mml_failed_finding_address_of+pwidechar(@importfunctionnamews[1]));
                      end;
                    end
                    else
                    begin
                      funcaddress:=symhandler.get_address_from_name(importmodulename+'!'+importfunctionname, true, haserror);
                      if haserror then
                      begin

                        funcaddress:=symhandler.get_address_from_name(importfunctionname, true, haserror);
                        if haserror then
                          raise exception.create(rs_mml_failed_finding_address_of+importmodulename+'!'+importfunctionname);
                      end;
                    end;

                    PQWORD(importaddress)^:=funcaddress;

                    inc(k);
                  end;
                end
                else
                begin
                  while PDWORD(ptrUint(tempmap.memory)+image_import_directory.FirstThunk+4*k)^<>0 do
                  begin
                    importaddress:=ptrUint(@pdwordarray(ptrUint(tempmap.memory)+image_import_directory.FirstThunk)[k]);
                    importfunctionname:=pchar(ptrUint(tempmap.memory)+pdwordarray(ptrUint(tempmap.memory)+image_import_directory.FirstThunk)[k]+2);

                    if isDriver then
                    begin
                      importfunctionnamews:=importfunctionname;
                      funcaddress:=GetKProcAddress64(@importfunctionnamews[1]);
                      if funcaddress=0 then
                        raise exception.create(rs_mml_failed_finding_address_of+pwidechar(@importfunctionnamews[1]));
                    end
                    else
                    begin
                      funcaddress:=symhandler.get_address_from_name(importmodulename+'!'+importfunctionname, true, haserror);
                      if haserror then
                      begin
                        funcaddress:=symhandler.get_address_from_name(importfunctionname, true, haserror);
                        if haserror then
                          raise exception.create(rs_mml_failed_finding_address_of+importmodulename+'!'+importfunctionname);
                      end;

                    end;

                    pdword(importaddress)^:=funcaddress;
                    inc(k);
                  end;
                end;

              end;

              inc(j);
              image_import_directory:=p_image_import_directory(ptrUint(image_import_directory)+sizeof(t_image_import_directory));
            end;

          end;

          5:
          begin
            if is64bit then
            begin
              ImageBaseRelocation:=PIMAGE_BASE_RELOCATION(ptrUint(tempmap.memory)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress);
              maxaddress:=ptrUint(tempmap.memory)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].Size;
            end
            else
            begin
              ImageBaseRelocation:=PIMAGE_BASE_RELOCATION(ptrUint(tempmap.memory)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);
              maxaddress:=ptrUint(tempmap.memory)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress+ImageNTHeader^.OptionalHeader.DataDirectory[i].Size;
            end;

            while ptrUint(ImageBaseRelocation)<maxaddress do
            begin
              if ImageBaseRelocation.SizeOfBlock=0 then break;

              for j:=0 to ((ImageBaseRelocation.SizeOfBlock-8) div 2)-1 do
              begin
                if (ImageBaseRelocation.rel[j] shr 12)=3 then
                  pdword(ptrUint(tempmap.memory)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^:=pdword(ptrUint(tempmap.memory)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^+basedifference;

                if (ImageBaseRelocation.rel[j] shr 12)=10 then
                  PUINT64(ptrUint(tempmap.memory)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^:=PUINT64(ptrUint(tempmap.memory)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^+basedifference64;
              end;

              ImageBaseRelocation:=PIMAGE_BASE_RELOCATION(ptrUint(ImageBaseRelocation)+ImageBaseRelocation.SizeOfBlock);
            end;
          end;

        end;

      end;

      WriteProcessMemory64(processhandle, destination_base, tempmap.memory, tempmap.size, x);
      floaded:=true;

    finally
      tempmap.free;
    end;
  finally
    cleanup_export_list;
  end;
end;

{$endif}

end.
