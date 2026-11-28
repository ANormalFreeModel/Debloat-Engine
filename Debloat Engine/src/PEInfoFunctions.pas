unit PEInfoFunctions;

{$MODE Delphi}

{$warn 4056 off}

interface

uses
  {$ifdef windows}
  jwawindows, windows,
{$endif}
  LCLIntf, SysUtils, Classes, CEFuncProc, NewKernelHandler, FileMapping, commonTypeDefs;

const
  IMAGE_DOS_SIGNATURE = $5A4D;
  IMAGE_OS2_SIGNATURE = $454E;
  IMAGE_OS2_SIGNATURE_LE = $454C;
  IMAGE_VXD_SIGNATURE = $454C;
  IMAGE_NT_SIGNATURE = $00004550;

const
  IMAGE_SIZEOF_FILE_HEADER = 20;

  IMAGE_FILE_RELOCS_STRIPPED = $0001;
  IMAGE_FILE_EXECUTABLE_IMAGE = $0002;
  IMAGE_FILE_LINE_NUMS_STRIPPED = $0004;
  IMAGE_FILE_LOCAL_SYMS_STRIPPED = $0008;
  IMAGE_FILE_AGGRESIVE_WS_TRIM = $0010;
  IMAGE_FILE_BYTES_REVERSED_LO = $0080;
  IMAGE_FILE_32BIT_MACHINE = $0100;
  IMAGE_FILE_DEBUG_STRIPPED = $0200;
  IMAGE_FILE_REMOVABLE_RUN_FROM_SWAP = $0400;
  IMAGE_FILE_NET_RUN_FROM_SWAP = $0800;
  IMAGE_FILE_SYSTEM = $1000;
  IMAGE_FILE_DLL = $2000;
  IMAGE_FILE_UP_SYSTEM_ONLY = $4000;
  IMAGE_FILE_BYTES_REVERSED_HI = $8000;

  IMAGE_FILE_MACHINE_UNKNOWN = 0;
  IMAGE_FILE_MACHINE_I386 = $14c;
  IMAGE_FILE_MACHINE_R3000 = $162;
  IMAGE_FILE_MACHINE_R4000 = $166;
  IMAGE_FILE_MACHINE_R10000 = $168;
  IMAGE_FILE_MACHINE_ALPHA = $184;
  IMAGE_FILE_MACHINE_POWERPC = $1F0;

  IMAGE_SIZEOF_SECTION_HEADER = 40;
  {$EXTERNALSYM IMAGE_SIZEOF_SECTION_HEADER}

  IMAGE_SCN_TYPE_NO_PAD = $00000008;
  IMAGE_SCN_CNT_CODE = $00000020;
  IMAGE_SCN_CNT_INITIALIZED_DATA = $00000040;
  IMAGE_SCN_CNT_UNINITIALIZED_DATA = $00000080;

  IMAGE_SCN_LNK_OTHER = $00000100;
  IMAGE_SCN_LNK_INFO = $00000200;
  IMAGE_SCN_LNK_REMOVE = $00000800;
  IMAGE_SCN_LNK_COMDAT = $00001000;
  IMAGE_SCN_MEM_FARDATA = $00008000;
  IMAGE_SCN_MEM_PURGEABLE = $00020000;
  IMAGE_SCN_MEM_16BIT = $00020000;
  IMAGE_SCN_MEM_LOCKED = $00040000;
  IMAGE_SCN_MEM_PRELOAD = $00080000;

  IMAGE_SCN_ALIGN_1BYTES = $00100000;
  IMAGE_SCN_ALIGN_2BYTES = $00200000;
  IMAGE_SCN_ALIGN_4BYTES = $00300000;
  IMAGE_SCN_ALIGN_8BYTES = $00400000;
  IMAGE_SCN_ALIGN_16BYTES = $00500000;
  IMAGE_SCN_ALIGN_32BYTES = $00600000;
  IMAGE_SCN_ALIGN_64BYTES = $00700000;

  IMAGE_SCN_LNK_NRELOC_OVFL = $01000000;
  IMAGE_SCN_MEM_DISCARDABLE = $02000000;
  IMAGE_SCN_MEM_NOT_CACHED = $04000000;
  IMAGE_SCN_MEM_NOT_PAGED = $08000000;
  IMAGE_SCN_MEM_SHARED = $10000000;
  IMAGE_SCN_MEM_EXECUTE = $20000000;
  IMAGE_SCN_MEM_READ = $40000000;
  IMAGE_SCN_MEM_WRITE = DWORD($80000000);

type
  t_section_info = class
    Name: string;
    virtualAddress: ptruint;
    file_address: dword;
    size: dword;
  end;

  {$ifdef windows}
type
  _IMAGE_OPTIONAL_HEADER64 = packed record
    Magic: Word;
    MajorLinkerVersion: Byte;
    MinorLinkerVersion: Byte;
    SizeOfCode: DWORD;
    SizeOfInitializedData: DWORD;
    SizeOfUninitializedData: DWORD;
    AddressOfEntryPoint: DWORD;
    BaseOfCode: DWORD;
    ImageBase: UINT64;
    SectionAlignment: DWORD;
    FileAlignment: DWORD;
    MajorOperatingSystemVersion: Word;
    MinorOperatingSystemVersion: Word;
    MajorImageVersion: Word;
    MinorImageVersion: Word;
    MajorSubsystemVersion: Word;
    MinorSubsystemVersion: Word;
    Win32VersionValue: DWORD;
    SizeOfImage: DWORD;
    SizeOfHeaders: DWORD;
    CheckSum: DWORD;
    Subsystem: Word;
    DllCharacteristics: Word;
    SizeOfStackReserve: UINT64;
    SizeOfStackCommit: UINT64;
    SizeOfHeapReserve: UINT64;
    SizeOfHeapCommit: UINT64;
    LoaderFlags: DWORD;
    NumberOfRvaAndSizes: DWORD;
    DataDirectory: packed array[0..IMAGE_NUMBEROF_DIRECTORY_ENTRIES-1] of TImageDataDirectory;
  end;
  TImageOptionalHeader64 = _IMAGE_OPTIONAL_HEADER64;
  IMAGE_OPTIONAL_HEADER64 = _IMAGE_OPTIONAL_HEADER64;
  PImageOptionalHeader64 = ^TImageOptionalHeader64;

type PUINT64=^UINT64;
type tuint64_array=array[0..0] of UINT64;
type puint64_array=^TDwordArray;

type t_import_entry=packed record
  xxx: word;
  name: pchar;
end;
type p_inport_entry=^t_import_entry;

type t_image_import_directory=record
  characteristics_or_first_thunk: dword;
  TimeDateStamp: dword;
  ForwarderChain: dword;
  Name: dword;
  FirstThunk: dword;
end;
type p_image_import_directory=^t_image_import_directory;

PImageExportDirectory = ^TImageExportDirectory;
_IMAGE_EXPORT_DIRECTORY = packed record
    Characteristics: DWord;
    TimeDateStamp: DWord;
    MajorVersion: Word;
    MinorVersion: Word;
    Name: DWord;
    Base: DWord;
    NumberOfFunctions: DWord;
    NumberOfNames: DWord;
    AddressOfFunctions: DWORD;
    AddressOfNames: DWORD;
    AddressOfNameOrdinals: DWORD;
end;
TImageExportDirectory = _IMAGE_EXPORT_DIRECTORY;
IMAGE_EXPORT_DIRECTORY = _IMAGE_EXPORT_DIRECTORY;

PImageNtHeaders = ^TImageNtHeaders;
_IMAGE_NT_HEADERS = packed record
  Signature: DWORD;
  FileHeader: TImageFileHeader;
  OptionalHeader: TImageOptionalHeader32;
end;
TImageNtHeaders = _IMAGE_NT_HEADERS;
IMAGE_NT_HEADERS = _IMAGE_NT_HEADERS;

type TIMAGE_BASE_RELOCATION=record
  virtualaddress: dword;
  SizeOfBlock: dword;
  rel: TWordArray;
end;
type PIMAGE_BASE_RELOCATION=^TIMAGE_BASE_RELOCATION;

TISHMisc = packed record
  case Integer of
    0: (PhysicalAddress: DWORD);
    1: (VirtualSize: DWORD);
end;

PImageSectionHeader = ^TImageSectionHeader;
_IMAGE_SECTION_HEADER = packed record
  Name: packed array[0..IMAGE_SIZEOF_SHORT_NAME-1] of Byte;
  Misc: TISHMisc;
  VirtualAddress: DWORD;
  SizeOfRawData: DWORD;
  PointerToRawData: DWORD;
  PointerToRelocations: DWORD;
  PointerToLinenumbers: DWORD;
  NumberOfRelocations: Word;
  NumberOfLinenumbers: Word;
  Characteristics: DWORD;
end;
TImageSectionHeader = _IMAGE_SECTION_HEADER;
IMAGE_SECTION_HEADER = _IMAGE_SECTION_HEADER;

PImageDosHeader = ^TImageDosHeader;
_IMAGE_DOS_HEADER = packed record
    e_magic: Word;
    e_cblp: Word;
    e_cp: Word;
    e_crlc: Word;
    e_cparhdr: Word;
    e_minalloc: Word;
    e_maxalloc: Word;
    e_ss: Word;
    e_sp: Word;
    e_csum: Word;
    e_ip: Word;
    e_cs: Word;
    e_lfarlc: Word;
    e_ovno: Word;
    e_res: array [0..3] of Word;
    e_oemid: Word;
    e_oeminfo: Word;
    e_res2: array [0..9] of Word;
    _lfanew: LongInt;
end;
TImageDosHeader = _IMAGE_DOS_HEADER;
IMAGE_DOS_HEADER = _IMAGE_DOS_HEADER;

t_image_clr_runtime_directory=record
  cb: DWORD;
  MajorRuntimeVersion: WORD;
  MinorRuntimeVersion: WORD;
  MetaData: IMAGE_DATA_DIRECTORY;
  Flags: DWORD;
  entry_point_token_or_rva: DWORD;
  Resources: IMAGE_DATA_DIRECTORY;
  StrongNameSignature: IMAGE_DATA_DIRECTORY;
  CodeManagerTable: IMAGE_DATA_DIRECTORY;
  VTableFixups: IMAGE_DATA_DIRECTORY;
  ExportAddressTableJumps: IMAGE_DATA_DIRECTORY;
  ManagedNativeHeader: IMAGE_DATA_DIRECTORY;
end;

p_image_clr_runtime_directory=^t_image_clr_runtime_directory;

type
  t_run_time_entry=packed record
    start: dword;
    stop: dword;
    unwind: dword;
  end;
  p_runtime_entry=^t_run_time_entry;

  t_run_time_list=array [0..10000] of t_run_time_entry;
  p_runtime_list=^t_run_time_list;

  t_exception_list=class
  private
    fmodulebase: ptruint;
    exceptionAddress: ptruint;
    size: integer;

    list: p_runtime_list;
    function getEntry(index: integer): t_run_time_entry;
    function getCount: integer;
  public
    function get_run_time_entry(address: ptruint): p_runtime_entry;
    constructor create(modulebase: ptruint; ela: ptruint; els: integer);
    destructor destroy; override;
    property ModuleBase: ptruint read fModuleBase;
    property Count: integer read getCount;
    property Entry[index: integer]: t_run_time_entry read getEntry; default;
  end;

function peinfo_get_section_list(modulebase: ptruint; sectionList: Tstrings): boolean;
function peinfo_get_image_nt_headers(headerbase: pointer; maxsize: dword):PImageNtHeaders;
function peinfo_getExportList(filename: string; dll_list: Tstrings): boolean; overload;
function peinfo_getExportList(modulebase: ptruint; dll_list: Tstrings): boolean; overload;
function peinfo_is64bitfile(filename: string; var is64bit: boolean): boolean;
function peinfo_isdotnetfile(filename: string; var isdotnet: boolean): boolean;
function peinfo_getimagesizefromfile(filename: string; var size: dword): boolean;

function peinfo_get_exception_list(modulebase: ptruint): t_exception_list;

function peinfo_get_image_section_header(headerbase: pointer; maxsize: dword): PImageSectionHeader;

{$endif}

implementation

{$ifdef windows}
uses ProcessHandlerUnit, PEInfounit;

function peinfo_get_image_dos_header(headerbase: pointer):PImageDosHeader;
begin
  if PImageDosHeader(headerbase)^.e_magic<>IMAGE_DOS_SIGNATURE then
    result:=nil
  else
    result:=headerbase;
end;

function peinfo_get_image_nt_headers(headerbase: pointer; maxsize: dword):PImageNtHeaders;
var DH: PImageDosHeader;
    NTH: PImageNtHeaders;
begin
  result:=nil;
  DH:=peinfo_get_image_dos_header(headerbase);
  if dh=nil then exit;

  if DH^._lfanew>maxsize then exit;

  NTH:=PImageNtHeaders(ptrUint(headerbase)+DH^._lfanew);
  if NTH^.Signature<>IMAGE_NT_SIGNATURE then exit;

  result:=NTH;
end;

function peinfo_get_optional_headers(headerbase: pointer; maxsize: dword): pointer;
var NTH: PImageNtHeaders;
begin
  result:=nil;
  NTH:=peinfo_get_image_nt_headers(headerbase,maxsize);
  if NTH=nil then exit;

  result:=@NTH^.OptionalHeader;
end;

function peinfo_get_image_section_header(headerbase: pointer; maxsize: dword): PImageSectionHeader;
var NTH: PImageNtHeaders;
    ISH: PImageSectionHeader;
begin
  result:=nil;
  NTH:=peinfo_get_image_nt_headers(headerbase,maxsize);
  if NTH=nil then exit;

  ISH:=PImageSectionHeader(ptrUint(@NTH^.OptionalHeader)+NTH^.FileHeader.SizeOfOptionalHeader);

  if (ptrUint(ISH)-ptrUint(headerbase))>maxsize then exit;
  result:=ISH;
end;

function peinfo_virtual_address_to_file_address(header: pointer; maxsize: dword; VirtualAddress: dword): pointer;
var i: integer;
    ImageNTHeader: PImageNtHeaders;
    ImageSectionHeader: PImageSectionHeader;
begin
  result:=nil;
  ImageNTHeader:=peinfo_get_image_nt_headers(header,maxsize);
  if ImageNTHeader=nil then exit;

  ImageSectionHeader:=peinfo_get_image_section_header(header,maxsize);
  for i:=0 to ImageNTHeader^.FileHeader.NumberOfSections-1 do
  begin
    if (VirtualAddress>=ImageSectionHeader.VirtualAddress) and (VirtualAddress<(ImageSectionHeader.VirtualAddress+ImageSectionHeader.SizeOfRawData)) then
    begin
      if ImageSectionHeader.PointerToRawData+(VirtualAddress-ImageSectionHeader.VirtualAddress)>maxsize then exit;

      result:=pointer(ptrUint(header)+ImageSectionHeader.PointerToRawData+(VirtualAddress-ImageSectionHeader.VirtualAddress));
      exit;
    end;
    inc(ImageSectionHeader);
  end;
end;

resourcestring
  str_invalid_file='Invalid file';
  rs_peif_no_exports = 'No exports';

function t_exception_list.get_run_time_entry(address: ptruint): p_runtime_entry;
var
  i, count: integer;
begin
  result:=nil;
  count:=size div 12;

  address:=address-ModuleBase;

  for i:=0 to count-1 do
  begin
    if in_range_q(address, list^[i].start, list^[i].stop-1) then
      exit(@list^[i]);
  end;
end;

function t_exception_list.getEntry(index: integer): t_run_time_entry;
begin
  if index<count then
    result:=list[index]
  else
    raise exception.create('Invalid index');
end;

function t_exception_list.getCount: integer;
begin
  result:=size div 12;
end;

constructor t_exception_list.create(modulebase: ptruint; ela: ptruint; els: integer);
var br: ptruint;
begin
  fmodulebase:=modulebase;
  exceptionAddress:=ela;
  size:=els;

  getmem(list,size);

  readprocessmemory(processhandle, pointer(modulebase+exceptionAddress), list, size,br);

  size:=br;
end;

destructor t_exception_list.destroy;
begin
  freemem(list);
  inherited destroy;
end;

function peinfo_get_exception_list(modulebase: ptruint): t_exception_list;
var
  ar: ptruint;
  header: pointer;
  ImageNtHeader: PImageNtHeaders;
  OptionalHeader: PImageOptionalHeader;
  optional_header64: PImageOptionalHeader64 absolute OptionalHeader;
  is64bit: boolean;
begin
  result:=nil;
  getmem(header, 8192);
  try
    if not readProcessMemory(processhandle, pointer(modulebase),header, 8192, ar) then exit;
    ImageNtHeader:=peinfo_get_image_nt_headers(header, 8192);
    if ImageNTHeader=nil then exit;
    is64bit:=ImageNTHeader^.FileHeader.Machine=$8664;

    if not is64bit then exit;

    OptionalHeader:=peinfo_get_optional_headers(header, 8192);
    if OptionalHeader=nil then exit;

    if optional_header64^.DataDirectory[3].VirtualAddress<>0 then
      result:=t_exception_list.Create(modulebase, optional_header64^.DataDirectory[3].VirtualAddress, optional_header64^.DataDirectory[3].Size);

  finally
    freemem(header);
  end;
end;

function peinfo_get_section_list(modulebase: ptruint; sectionList: Tstrings): boolean;
var
  ar: ptruint;
  header: pointer;
  headersize: integer;
  ImageNtHeader: PImageNtHeaders;
  Sectionheader: PImageSectionHeader;
  i: integer;

  si: t_section_info;
  s: string;
begin
  result:=false;
  getmem(header, 8192);
  try
    if not readProcessMemory(processhandle, pointer(modulebase),header, 8192, ar) then exit;
    headersize:=peinfo_getheadersize(header);

    if (headersize>0) and (headersize<512*1024) then
    begin
      freemem(header);
      getmem(header,headersize);
      ar:=0;
      readProcessMemory(processhandle, pointer(modulebase),header, headersize, ar);
      headersize:=ar;
    end else exit(false);

    ImageNtHeader:=peinfo_get_image_nt_headers(header,headersize);
    if ImageNtHeader<>nil then
    begin

      Sectionheader:=peinfo_get_image_section_header(header, headersize);

      if sectionheader<>nil then
      begin
        for i:=0 to ImageNtHeader.FileHeader.NumberOfSections-1 do
        begin
          if ptruint(sectionheader)>ptruint(header)+headersize then break;

          s:=pchar(@sectionheader^.Name[0]);
          if s<>'' then
          begin
            si:=t_section_info.Create;
            si.name:=s;
            si.virtualAddress:=modulebase+sectionheader^.VirtualAddress;
            si.file_address:=sectionheader^.PointerToRawData;
            si.size:=sectionheader^.SizeOfRawData;

            sectionlist.AddObject(si.name, si);
            sectionheader:=PImageSectionHeader(ptruint(sectionheader)+sizeof(TImageSectionHeader));
          end;
        end;
        result:=true;
      end;

    end;

  finally
    freemem(header);
  end;
end;

function peinfo_getExportList(modulebase: ptruint; dll_list: Tstrings): boolean;
var
  header: pointer;
  ImageNtHeader: PImageNtHeaders;
  OptionalHeader: PImageOptionalHeader;
  optional_header64: PImageOptionalHeader64 absolute OptionalHeader;
  ImageExportDirectory: PImageExportDirectory;
  is64bit: boolean;

  addresslist: PDwordArray;
  exportlist: PDwordArray;
  functionname: pchar;
  i: integer;
  ar:ptruint;

  imagesize: dword;

  ordcount: integer;
begin
  result:=false;

  getmem(header, 4096);
  try
    if not readProcessMemory(processhandle, pointer(modulebase),header, 4096, ar) then raise exception.create('Invalid memory address');

    ImageNtHeader:=peinfo_get_image_nt_headers(header, 4096);
    if ImageNTHeader=nil then raise exception.create(str_invalid_file);
    is64bit:=ImageNTHeader^.FileHeader.Machine=$8664;

    OptionalHeader:=peinfo_get_optional_headers(header, 4096);
    if OptionalHeader=nil then raise exception.create(str_invalid_file);

    imagesize:=OptionalHeader.SizeOfImage;
    freemem(header);
    getmem(header,imagesize);
    ar:=0;
    if not readProcessMemory(processhandle, pointer(modulebase),header, imagesize, ar) then
    begin
      imagesize:=ar;
      if imagesize=0 then raise exception.create('Invalid header');
    end;

    ImageNtHeader:=peinfo_get_image_nt_headers(header, imagesize);
    OptionalHeader:=peinfo_get_optional_headers(header, imagesize);

    if ImageNTHeader=nil then raise exception.Create(str_invalid_file);
    if OptionalHeader=nil then raise exception.Create(str_invalid_file);

    if is64bit then
      ImageExportDirectory:=PImageExportDirectory(ptruint(header)+optional_header64^.DataDirectory[0].VirtualAddress)
    else
      ImageExportDirectory:=PImageExportDirectory(ptruint(header)+OptionalHeader^.DataDirectory[0].VirtualAddress);

    if (ptruint(ImageExportDirectory)<=ptruint(header)) or (ptruint(ImageExportDirectory)>=(ptruint(header)+imagesize)) then
      raise exception.create(rs_peif_no_exports);

    exportlist:=PDWordArray(ptruint(header)+dword(ImageExportDirectory^.AddressOfNames));
    addresslist:=PDWordArray(ptruint(header)+dword(ImageExportDirectory^.AddressOfFunctions));

    if (ptruint(exportlist)<=ptruint(header)) or (ptruint(exportlist)>=(ptruint(header)+imagesize)) then
      raise exception.create(rs_peif_no_exports);

    if (ptruint(addresslist)<=ptruint(header)) or (ptruint(addresslist)>=(ptruint(header)+imagesize)) then
      raise exception.create(rs_peif_no_exports);

    ordcount:=ImageExportDirectory.NumberOfFunctions-ImageExportDirectory.NumberOfNames;

    for i:=0 to ImageExportDirectory.NumberOfNames-1 do
    begin
      functionname:=pchar(ptruint(header)+exportlist[i]);

      if functionname<>nil then
        dll_list.AddObject(functionname, pointer(ptruint(modulebase+addresslist[i+ordcount])));
    end;
    result:=true;
  finally
    if header<>nil then
      freemem(header);
  end;
end;

function peinfo_getExportList(filename: string; dll_list: Tstrings): boolean;
var fmap: t_file_mapping;
    header: pointer;
    ImageNtHeader: PImageNtHeaders;
    OptionalHeader: PImageOptionalHeader;
    optional_header64: PImageOptionalHeader64 absolute OptionalHeader;
    ImageExportDirectory: PImageExportDirectory;
    is64bit: boolean;

    addresslist: PDwordArray;
    exportlist: PDwordArray;
    functionname: pchar;
    i: integer;

    ordinaloffset: integer;

begin
  result:=false;

  fmap:=t_file_mapping.create(filename);
  if fmap<>nil then
  begin
    try
      header:=fmap.fileContent;

      ImageNtHeader:=peinfo_get_image_nt_headers(header,fmap.filesize);

      if ImageNTHeader=nil then raise exception.Create(str_invalid_file);
      if ImageNTHeader^.FileHeader.Machine=$8664 then
        is64bit:=true
      else
        is64bit:=false;

      OptionalHeader:=peinfo_get_optional_headers(header,fmap.filesize);
      if OptionalHeader=nil then raise exception.Create(str_invalid_file);

      if is64bit then
        ImageExportDirectory:=peinfo_virtual_address_to_file_address(header, fmap.filesize, optional_header64^.DataDirectory[0].VirtualAddress)
      else
        ImageExportDirectory:=peinfo_virtual_address_to_file_address(header, fmap.filesize, OptionalHeader^.DataDirectory[0].VirtualAddress);

      if ImageExportDirectory=nil then raise exception.Create(rs_peif_no_exports);

      exportlist:=peinfo_virtual_address_to_file_address(header,fmap.filesize, dword(ImageExportDirectory.AddressOfNames));
      addresslist:=peinfo_virtual_address_to_file_address(header,fmap.filesize, dword(ImageExportDirectory.AddressOfFunctions));

      if exportlist=nil then raise exception.Create(rs_peif_no_exports);

      if ImageExportDirectory.NumberOfFunctions>ImageExportDirectory.NumberOfNames then
      begin
        ordinaloffset:=ImageExportDirectory.NumberOfFunctions-ImageExportDirectory.NumberOfNames;
        for i:=0 to ordinaloffset-1 do
          dll_list.AddObject('Ordinal'+inttostr(ImageExportDirectory.Base+i), pointer(ptruint(addresslist[i])));
      end
      else
        ordinaloffset:=0;

      for i:=0 to ImageExportDirectory.NumberOfNames-1 do
      begin
        functionname:=peinfo_virtual_address_to_file_address(header,fmap.filesize, exportlist[i]);

        if functionname<>nil then
          dll_list.AddObject(functionname, pointer(ptruint(addresslist[ordinaloffset+i])));
      end;
      result:=true;

    finally
      fmap.free;
    end;

  end;
end;

function peinfo_getimagesizefromfile(filename: string; var size: dword): boolean;
var
  fmap: t_file_mapping;
  header: pointer;
  ImageNtHeader: PImageNtHeaders;
  OptionalHeader: PImageOptionalHeader;
  optional_header64: PImageOptionalHeader64 absolute OptionalHeader;
begin
  result:=false;

  try
    fmap:=t_file_mapping.create(filename);
    if fmap<>nil then
    begin
      try
        header:=fmap.fileContent;
        ImageNtHeader:=peinfo_get_image_nt_headers(header,fmap.filesize);
        OptionalHeader:=peinfo_get_optional_headers(header,fmap.filesize);
        if ImageNTHeader=nil then raise exception.Create(str_invalid_file);
        if ImageNTHeader^.FileHeader.Machine=$8664 then
          size:=optional_header64.SizeOfImage
        else
          size:=OptionalHeader.SizeOfImage;

        result:=true;
      finally
        fmap.free;
      end;

    end;
  except

  end;
end;

function peinfo_isdotnetfile(filename: string; var isdotnet: boolean): boolean;
var fmap: t_file_mapping;
    header: pointer;
    OptionalHeader: PImageOptionalHeader;
    optional_header64: PImageOptionalHeader64 absolute OptionalHeader;
    is64bit: boolean;
    ImageNtHeader: PImageNtHeaders;
    netdata: dword;
begin
  result:=false;

  try
    fmap:=t_file_mapping.create(filename);
    if fmap<>nil then
    begin
      try
        header:=fmap.fileContent;
        ImageNtHeader:=peinfo_get_image_nt_headers(header,fmap.filesize);
        if ImageNTHeader=nil then raise exception.Create(str_invalid_file);
        if ImageNTHeader^.FileHeader.Machine=$8664 then
          is64bit:=true
        else
          is64bit:=false;

        OptionalHeader:=peinfo_get_optional_headers(header,fmap.filesize);
        if OptionalHeader<>nil then
        begin
          if is64bit then
            netdata:=optional_header64.DataDirectory[14].Size
          else
            netdata:=OptionalHeader.DataDirectory[14].Size;

          isdotnet:=netdata<>0;
          result:=true;
        end;
      finally
        fmap.free;
      end;

    end;
  except

  end;
end;

function peinfo_is64bitfile(filename: string; var is64bit: boolean): boolean;
var fmap: t_file_mapping;
    header: pointer;
    ImageNtHeader: PImageNtHeaders;
begin

  result:=false;

  try

    fmap:=t_file_mapping.create(filename);
    if fmap<>nil then
    begin
      try
        header:=fmap.fileContent;
        ImageNtHeader:=peinfo_get_image_nt_headers(header,fmap.filesize);
        if ImageNTHeader=nil then raise exception.Create(str_invalid_file);
        if ImageNTHeader^.FileHeader.Machine=$8664 then
          is64bit:=true
        else
          is64bit:=false;

        result:=true;

      finally
        fmap.free;
      end;

    end;
  except

  end;
end;

{$endif}

end.
