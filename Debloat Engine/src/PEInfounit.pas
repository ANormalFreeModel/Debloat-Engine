unit PEInfounit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, math,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, CEFuncProc, NewKernelHandler, Buttons, StdCtrls, ExtCtrls,
  ComCtrls, LResources, Menus, symbolhandler, PEInfoFunctions, commonTypeDefs,
  Clipbrd, betterControls;

type

  tfrm_pe_info = class(TForm)
    GroupBox2: TGroupBox;
    pei_image_list: TImageList;
    mi_copy_tab: TMenuItem;
    mi_copy_everything: TMenuItem;
    Panel1: TPanel;
    GroupBox1: TGroupBox;
    edt_address: TEdit;
    ModuleList: TListBox;
    LoadButton: TSpeedButton;
    Label1: TLabel;
    OpenDialog1: TOpenDialog;
    Label2: TLabel;
    PageControl1: TPageControl;
    pmInfo: TPopupMenu;
    TabSheet1: TTabSheet;
    TabSheet2: TTabSheet;
    TabSheet3: TTabSheet;
    TabSheet4: TTabSheet;
    pe_itv: TTreeView;
    lb_imports: TListBox;
    lb_exports: TListBox;
    lb_base_reloc: TListBox;
    Button1: TButton;
    RadioButton1: TRadioButton;
    RadioButton2: TRadioButton;
    procedure load_button_click(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure mi_copy_everything_click(Sender: TObject);
    procedure mi_copy_tab_click(Sender: TObject);
    procedure modulelist_click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    memorycopy: pbytearray;
    memorycopysize: dword;
    modulebase: dword;

    loadedmodule: pbytearray;

    procedure parse_file(loaded: boolean);
  public

  end;

function peinfo_getcodesize(header: pointer; headersize: integer = 0): dword;
function peinfo_get_entry_point(header: pointer; headersize: integer = 0): ptrUint;
function peinfo_getcodebase(header: pointer; headersize: integer = 0): ptrUint;
function peinfo_getdatabase(header: pointer; headersize: integer = 0): ptrUint;
function peinfo_getheadersize(header: pointer): dword;

implementation

uses processhandlerunit, parsers, DPIHelper;

resourcestring
  rs_this_is_not_a_valid_image = 'This is not a valid image';
  rs_pe_not_all_memory_could_be_read_working_witha_partial_copy_here =
    'Not all memory could be read, working with a partial copy here';
  rs_pe_pe_header = 'PE header';
  rs_pe_mz_header = 'MZ header';
  rs_pe_this_is_nota_vakid_pe_file = 'This is not a valid PE file';
  rs_pe_the_header_of_the_modele_could_nob_be_read = 'The header of the module could not be read';
  rs_pe_failure_reading_memory = 'Failure reading memory';
  rs_pe_peinfo_image_size = 'PEInfo: Image size';
  rs_pe_the_imagesize_is_more_than256 =
    'The imagesize is more than 256 MB, is this the correct ammount? If not, edit here';
  rs_pe_lfanew = 'lfanew=';
  rs_pe_dos_entrypoint = 'dos entrypoint = %.4x:%.4x';
  rs_pe_dos_stack = 'dos stack = %.4x:%.4x';
  rs_pe_machine64 = 'Machine=%.2x (64 bit)';
  rs_pe_machine = 'Machine=%.2x';
  rs_pe_numberof_sections = 'Number of sections=%d';
  rs_pe_time_date = 'Time/Date =%d';
  rs_pe_symbol_table_at = 'SymbolTable at %x';
  rs_pe_symbol_count = 'Symbolcount = %x';
  rs_pe_optional_header = 'OptionalHeader size = %x';
  rs_pe_executable = 'Executable, ';
  rs_pe_no_relocations = 'No relocations, ';
  rs_pe_no_line_numbers = 'No line numbers, ';
  rs_pe_no_local_symbols = 'No local symbols, ';
  rs_pe_agressive_trim = 'Agressive trim, ';
  rs_pe_reversed_bytes_lo = 'Reversed bytes LO, ';
  rs_pe32_bit = '32-bit, ';
  rs_pe_no_dbg_info = 'No DBG info, ';
  rs_pe_removable_run_from_swap = 'Removable: Run from swap, ';
  rs_pe_net_run_from_swap = 'Net: Run from swap, ';
  rs_pe_system_file = 'System file, ';
  rs_pe_dll = 'DLL, ';
  rs_pe_up_system_only = 'UP system only, ';
  rs_pe_reversed_bytes_hi = 'Reversed bytes HI, ';
  rs_pe_unknown = 'Unknown';
  rs_pe_characteristics = 'Characteristics = %x (%s)';
  rs_pe_optional = '-----optional-----';
  rs_pe_optional_magic_number = 'Optional magic number = %x ';
  rs_pe_major_linker_version = 'Major linker version = %d ';
  rs_pe_minor_linler_version = 'Minor linker version = %d ';
  rs_pe_size_of_code = 'Size of code = %x (%d) ';
  rs_pe_size_of_initialized_data = 'Size of initialized data = %x (%d)';
  rs_pe_size_of_uninitialized_data = 'Size of uninitialized data = %x (%d) ';
  rs_pe_entry_point = 'Entry point = %.8x ';
  rs_pe_base_of_code = 'Base of code = %.8x ';
  rs_pe_base_of_data = 'Base of data = %.8x ';
  rs_pe_prefered_imagebase = 'Prefered imagebase = %.8x ';
  rs_pe_prefered_imagebase2 = 'Prefered imagebase = %.16x ';
  rs_pe_section_allignment = 'Section allignment = %x ';
  rs_pe_file_alignment = 'File Alignment = %x ';
  rs_pe_major_operating_system_version = 'Major Operating System Version = %d ';
  rs_pe_major_image_version = 'Major Image Version = %d ';
  rs_pe_minor_image_version = 'Minor Image Version = %d ';
  rs_pe_major_subsystem_version = 'Major Subsystem Version = %d ';
  rs_pe_minor_subsystem_version = 'Minor Subsystem Version = %d ';
  rs_pe_win32_version_value = 'Win32 Version Value = %x ';
  rs_pe_size_of_image = 'Size Of Image = %x ';
  rs_pe_size_of_header = 'Size Of Headers = %x ';
  rs_pe_check_sum = 'CheckSum = %x ';
  rs_pe_subsystem = 'Subsystem = %x ';
  rs_pe_dll_characteristics = 'Dll Characteristics = %x ';
  rs_pe_size_of_stack_reserve = 'Size Of Stack Reserve = %x ';
  rs_pe_size_of_stack_commit = 'Size Of Stack Commit = %x ';
  rs_pe_size_of_heap_reserve = 'Size Of Heap Reserve = %x ';
  rs_pe_size_of_heap_commit = 'Size Of Heap Commit = %x ';
  rs_pe_loader_flags = 'Loader Flags = %x ';
  rs_pe_number_of_rva_and_size = 'Number Of Rva And Sizes = %d ';
  rs_pe_sections = '-----sections-----';
  rs_pe_virtual_size = 'Virtual Size=%x';
  rs_pe_virtual_address = 'Virtual Address=%x';
  rs_pe_size_of_raw_data = 'size of raw data=%x';
  rs_pe_pointer_to_raw_data = 'Pointer to raw data=%x';
  rs_pe_pointer_to_relocations = 'Pointer to relocations=%x';
  rs_pe_pointer_to_line_numbers = 'Pointer to line numbers=%x';
  rs_pe_number_of_relocations = 'number of relocations=%x';
  rs_pe_number_of_line_numbers = 'number of line numbers=%x';
  rs_pe_executable_code = 'Executable code, ';
  rs_pe_initialized_data = 'Initialized data, ';
  rs_pe_uninitialized_data = 'Uninitialized data, ';
  rs_pe_removed = 'removed, ';
  rs_pe_discardable = 'discardable, ';
  rs_pe_not_cached = 'not cached, ';
  rs_pe_not_paged = 'not paged, ';
  rs_pe_shared_memory = 'shared memory, ';
  rs_pe_executable_memory = 'executable memory, ';
  rs_pe_readable_memory = 'readable memory, ';
  rs_pe_writable_memory = 'writable memory, ';
  rs_pe_characterisitics = 'characterisitics=%x (%s)';
  rs_pe_failure_at_allocation_memory = 'Failure at allocating memory';
  rs_pe_export_table = 'Export table';
  rs_pe_import_table = 'Import table';
  rs_pe_resource_table = 'Resource table';
  rs_pe_exception_table = 'Exception table';
  rs_pe_certificate_tabel = 'Certificate table';
  rs_pe_base_relocation_table = 'Base-Relocation table';
  rs_pe_debugging_info_table = 'Debugging info table';
  rs_pe_architecture_specific_table = 'Architecture-Specific table';
  rs_pe_global_pointer_table = 'Global pointer table';
  rs_petls_table = 'TLS table';
  rs_pe_load_config_table = 'Load config table';
  rs_pe_bound_import_table = 'Bound import table';
  rs_pe_import_address_table = 'import address table';
  rs_pe_delay_import_description_table = 'Delay import descriptor table';
  rs_peclr_runtime_table = 'CLR Runtime table';
  rs_pe_reserved = 'reserved';
  rs_pe_characteristics2 = 'Characteristics=%x (should be 0)';
  rs_pe_time_datastamp = 'Time datastamp=%x';
  rs_pe_major_version = 'Major version=%d';
  rs_pe_minor_version = 'Minor version=%d';
  rs_pe_name = 'Name = %x (%s)';
  rs_pe_base = 'Base = %x';
  rs_pe_number_of_functions = 'NumberOfFunctions = %d';
  rs_pe_number_of_names = 'NumberOfNames = %d';
  rs_pe_address_of_functions = 'AddressOfFunctions = %x';
  rs_p_einconsistent = ' (inconsistent)';
  rs_pe_address_of_names = 'AddressOfNames = %x';
  rs_pe_address_of_name_ordinals = 'AddressOfNameOrdinals = %x';
  rs_pe_import = 'Import %d : %s';
  rs_pe_characteristics_original_first_thunk = 'Characteristics/OriginalFirstThunk=%x';
  rs_pe_time_date_stamp = 'TimeDateStamp=%x (0=not bound -1=bound, and timestamp)';
  rs_pe_forwarder_chain = 'Forwarder Chain=%x (-1 if no forwarders)';
  rs_pe_name2 = 'Name=%x : %s';
  rs_pe_first_thunk = 'FirstThunk=%x';
  rs_pe_imports = 'imports:';
  rs_pe_static_addresses = 'Static addresses';
  rs_pe_virtual_address_base = 'Virtual address base: %.8x (size=%x (%d))';
  rs_pe_type = 'Type = %d';
  rs_pe_address_of_raw_data = 'Address of raw data = %x';
  rs_pe_codeview = 'Codeview';
  rs_pe_signature = 'Signature=%x (%s)';
  rs_pe_debugfile = 'Debugfile =%s';

function peinfo_getcodesize(header: pointer; headersize: integer = 0): dword;
  {$ifdef windows}
var
    ImageNTHeader: PImageNtHeaders;
  {$endif}
begin
  {$ifdef windows}
  result:=0;

  if (headersize=0) or (PImageDosHeader(header)^._lfanew<=headersize-sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader:=PImageNtHeaders(ptrUint(header)+PImageDosHeader(header)^._lfanew);
    result:=ImageNTHeader.OptionalHeader.SizeOfCode;
  end;
  {$endif}
end;

function peinfo_getdatabase(header: pointer; headersize: integer = 0): ptrUint;
  {$ifdef windows}
var
  ImageNTHeader: PImageNtHeaders;
  Sectionheader: PImageSectionHeader;
  i: integer;
  {$endif}
begin
  Result := 0;
  {$ifdef windows}
  if (headersize=0) or (PImageDosHeader(header)^._lfanew<=headersize-sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader:=PImageNtHeaders(ptrUint(header)+PImageDosHeader(header)^._lfanew);
    if ImageNTHeader.FileHeader.Machine=$8664 then
      exit;

    result:=ImageNTHeader.OptionalHeader.BaseOfData;
  end;
  {$endif}
end;

function peinfo_getcodebase(header: pointer; headersize: integer = 0): ptrUint;
  {$ifdef windows}
var
    ImageNTHeader: PImageNtHeaders;
  {$endif}
begin
  {$ifdef windows}
  result:=0;
  if (headersize=0) or (PImageDosHeader(header)^._lfanew<=headersize-sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader:=PImageNtHeaders(ptrUint(header)+PImageDosHeader(header)^._lfanew);
    result:=ImageNTHeader.OptionalHeader.BaseOfCode;
  end;
  {$endif}
end;

function peinfo_get_entry_point(header: pointer; headersize: integer = 0): ptrUint;
  {$ifdef windows}
var
    ImageNTHeader: PImageNtHeaders;
  {$endif}
begin
  {$ifdef windows}
  result:=0;
  if (headersize=0) or (PImageDosHeader(header)^._lfanew<=headersize-sizeof(TImageNtHeaders)) then
  begin
    ImageNTHeader:=PImageNtHeaders(ptrUint(header)+PImageDosHeader(header)^._lfanew);
    result:=ImageNTHeader.OptionalHeader.AddressOfEntryPoint;
  end;
  {$endif}

end;

function peinfo_getheadersize(header: pointer): dword;
  {$IFDEF windows}
var
    ImageNTHeader: PImageNtHeaders;
  {$ENDIF}
begin
  {$IFDEF windows}
  result:=0;
  if PImageDosHeader(header)^.e_magic<>IMAGE_DOS_SIGNATURE then exit;

  ImageNTHeader:=PImageNtHeaders(ptrUint(header)+PImageDosHeader(header)^._lfanew);
  if ptrUint(ImageNTHeader)-ptrUint(header)>$1000 then exit;
  if ImageNTHeader.Signature<>IMAGE_NT_SIGNATURE then exit;

  result:=ImageNTHeader.OptionalHeader.SizeOfHeaders;
  {$ENDIF}
end;

function peinfo_getimagesize(header: pointer): dword;
  {$IFDEF windows}
var
    ImageNTHeader: PImageNtHeaders;
  {$ENDIF}
begin
  {$IFDEF windows}
  ImageNTHeader:=PImageNtHeaders(ptrUint(header)+PImageDosHeader(header)^._lfanew);
  result:=ImageNTHeader.OptionalHeader.SizeOfImage;
  {$ENDIF}
end;

procedure tfrm_pe_info.parse_file(loaded: boolean);

{$IFDEF windows}
var m_zheader: ttreenode;
    PEheader: ttreenode;
    datadir: ttreenode;
    section: Ttreenode;
    va: ttreenode;

    tempnode,tempnode2,tempnode3: ttreenode;

    ImageNTHeader: PImageNtHeaders;
    ImageSectionHeader: PImageSectionHeader;
    ImageBaseRelocation: PIMAGE_BASE_RELOCATION;
    ImageExportDirectory: PImageExportDirectory;
    image_import_directory: p_image_import_directory;

    ImageDebugDirectory: PImageDebugDirectory;
    image_clr_runtime_directory: p_image_clr_runtime_directory;

    s_file_type,s_characteristics, sType: string;
    i, j, k: integer;
    maxaddress: ptrUint;

    importaddress: PtrUInt;
    importfunctionname: string;
    importmodulename: string;

    basedifference: ptrUint;
    basedifference64: INT64;

    modhandle: thandle;
    funcaddress: ptrUint;

    numberofrva: integer;
    is64bit: boolean;

    tempaddress,tempaddress2: ptrUint;

    tempstring: pchar;

    s: string;
{$ENDIF}
begin

  {$IFDEF windows}
  pe_itv.Items.BeginUpdate;
  lb_imports.Items.BeginUpdate;
  lb_exports.Items.BeginUpdate;
  lb_base_reloc.Items.beginUpdate;
  try
    is64bit:=false;
    pe_itv.Items.Clear;
    lb_imports.Clear;
    lb_exports.clear;
    lb_base_reloc.clear;

    if PImageDosHeader(memorycopy)^.e_magic<>IMAGE_DOS_SIGNATURE then
      raise exception.Create(rs_this_is_not_a_valid_image);

    m_zheader:=pe_itv.Items.Add(nil,rs_pe_mz_header);
    pe_itv.Items.AddChild(m_zheader, rs_pe_lfanew+inttohex(PImageDosHeader(memorycopy)^._lfanew,2));
    pe_itv.Items.AddChild(m_zheader, format(rs_pe_dos_entrypoint,[PImageDosHeader(memorycopy)^.e_cs, PImageDosHeader(memorycopy)^.e_ip]));
    pe_itv.Items.AddChild(m_zheader, format(rs_pe_dos_stack,[PImageDosHeader(memorycopy)^.e_ss, PImageDosHeader(memorycopy)^.e_sp]));

    ImageNtHeader:=peinfo_get_image_nt_headers(memorycopy, memorycopysize);
    if ImageNtHeader=nil then exit;

    PEheader:=pe_itv.Items.Add(nil,rs_pe_pe_header);

    if ImageNTHeader^.FileHeader.Machine=$8664 then
    begin
      pe_itv.Items.addchild(PEHeader,format(rs_pe_machine64 ,[ImageNTHeader^.FileHeader.Machine]));
      is64bit:=true;
    end
    else
      pe_itv.Items.addchild(PEHeader,format(rs_pe_machine ,[ImageNTHeader^.FileHeader.Machine]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_numberof_sections ,[ImageNTHeader^.FileHeader.NumberOfSections]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_time_date ,[ImageNTHeader^.FileHeader.TimeDateStamp]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_symbol_table_at ,[ImageNTHeader^.FileHeader.PointerToSymbolTable]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_symbol_count ,[ImageNTHeader^.FileHeader.NumberOfSymbols]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_optional_header ,[ImageNTHeader^.FileHeader.SizeOfOptionalHeader]));

    s_file_type:='';
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_EXECUTABLE_IMAGE = IMAGE_FILE_EXECUTABLE_IMAGE then s_file_type:=s_file_type+rs_pe_executable;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_RELOCS_STRIPPED = IMAGE_FILE_RELOCS_STRIPPED then s_file_type:=s_file_type+rs_pe_no_relocations;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_LINE_NUMS_STRIPPED = IMAGE_FILE_LINE_NUMS_STRIPPED then s_file_type:=s_file_type+rs_pe_no_line_numbers;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_LOCAL_SYMS_STRIPPED = IMAGE_FILE_LOCAL_SYMS_STRIPPED then s_file_type:=s_file_type+rs_pe_no_local_symbols;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_AGGRESIVE_WS_TRIM = IMAGE_FILE_AGGRESIVE_WS_TRIM then s_file_type:=s_file_type+rs_pe_agressive_trim;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_BYTES_REVERSED_LO = IMAGE_FILE_BYTES_REVERSED_LO then s_file_type:=s_file_type+rs_pe_reversed_bytes_lo;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_32BIT_MACHINE = IMAGE_FILE_32BIT_MACHINE then s_file_type:=s_file_type+rs_pe32_bit;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_DEBUG_STRIPPED = IMAGE_FILE_DEBUG_STRIPPED then s_file_type:=s_file_type+rs_pe_no_dbg_info;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_REMOVABLE_RUN_FROM_SWAP = IMAGE_FILE_REMOVABLE_RUN_FROM_SWAP then s_file_type:=s_file_type+rs_pe_removable_run_from_swap;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_NET_RUN_FROM_SWAP = IMAGE_FILE_NET_RUN_FROM_SWAP then s_file_type:=s_file_type+rs_pe_net_run_from_swap;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_SYSTEM = IMAGE_FILE_SYSTEM then s_file_type:=s_file_type+rs_pe_system_file;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_DLL = IMAGE_FILE_DLL then s_file_type:=s_file_type+rs_pe_dll;
    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_UP_SYSTEM_ONLY = IMAGE_FILE_UP_SYSTEM_ONLY then s_file_type:=s_file_type+rs_pe_up_system_only;

    if ImageNTHeader^.FileHeader.Characteristics and IMAGE_FILE_BYTES_REVERSED_HI = IMAGE_FILE_BYTES_REVERSED_HI then s_file_type:=s_file_type+rs_pe_reversed_bytes_hi;

    s_file_type:=copy(s_file_type,1,length(s_file_type)-2);
    if s_file_type='' then
      s_file_type:=rs_pe_unknown;

    pe_itv.Items.addchild(PEHeader,format(rs_pe_characteristics ,[ImageNTHeader^.FileHeader.Characteristics, s_file_type]));
    pe_itv.Items.addchild(PEHeader,rs_pe_optional);
    pe_itv.Items.addchild(PEHeader,format(rs_pe_optional_magic_number ,[ImageNTHeader^.OptionalHeader.Magic]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_major_linker_version ,[ImageNTHeader^.OptionalHeader.MajorLinkerVersion]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_minor_linler_version ,[ImageNTHeader^.OptionalHeader.MinorLinkerVersion]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_code ,[ImageNTHeader^.OptionalHeader.SizeOfCode, ImageNTHeader^.OptionalHeader.SizeOfCode]));

    pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_initialized_data ,[ImageNTHeader^.OptionalHeader.SizeOfInitializedData, ImageNTHeader^.OptionalHeader.SizeOfInitializedData]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_uninitialized_data ,[ImageNTHeader^.OptionalHeader.SizeOfUninitializedData, ImageNTHeader^.OptionalHeader.SizeOfUninitializedData]));

    pe_itv.Items.addchild(PEHeader,format(rs_pe_entry_point ,[ImageNTHeader^.OptionalHeader.AddressOfEntryPoint]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_base_of_code ,[ImageNTHeader^.OptionalHeader.BaseOfCode]));
    if (not is64bit) then
    begin
      pe_itv.Items.addchild(PEHeader,format(rs_pe_base_of_data ,[ImageNTHeader^.OptionalHeader.BaseOfData]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_prefered_imagebase ,[ImageNTHeader^.OptionalHeader.ImageBase]));
    end
    else
      pe_itv.Items.addchild(PEHeader,format(rs_pe_prefered_imagebase2 ,[PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.ImageBase]));

    pe_itv.Items.addchild(PEHeader,format(rs_pe_section_allignment ,[ImageNTHeader^.OptionalHeader.SectionAlignment]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_file_alignment ,[ImageNTHeader^.OptionalHeader.FileAlignment]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_major_operating_system_version ,[ImageNTHeader^.OptionalHeader.MajorOperatingSystemVersion]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_major_image_version ,[ImageNTHeader^.OptionalHeader.MajorImageVersion]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_minor_image_version ,[ImageNTHeader^.OptionalHeader.MinorImageVersion]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_major_subsystem_version ,[ImageNTHeader^.OptionalHeader.MajorSubsystemVersion]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_minor_subsystem_version ,[ImageNTHeader^.OptionalHeader.MinorSubsystemVersion]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_win32_version_value ,[ImageNTHeader^.OptionalHeader.Win32VersionValue]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_image ,[ImageNTHeader^.OptionalHeader.SizeOfImage]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_header ,[ImageNTHeader^.OptionalHeader.SizeOfHeaders]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_check_sum ,[ImageNTHeader^.OptionalHeader.CheckSum]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_subsystem ,[ImageNTHeader^.OptionalHeader.Subsystem]));
    pe_itv.Items.addchild(PEHeader,format(rs_pe_dll_characteristics ,[ImageNTHeader^.OptionalHeader.DllCharacteristics]));
    if is64bit then
    begin
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_stack_reserve ,[PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.SizeOfStackReserve]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_stack_commit ,[PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.SizeOfStackCommit]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_heap_reserve ,[PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.SizeOfHeapReserve]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_heap_commit ,[PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.SizeOfHeapCommit]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_loader_flags ,[PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.LoaderFlags]));
      numberofrva:=PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.NumberOfRvaAndSizes;
    end
    else
    begin
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_stack_reserve ,[ImageNTHeader^.OptionalHeader.SizeOfStackReserve]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_stack_commit,[ImageNTHeader^.OptionalHeader.SizeOfStackCommit]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_heap_reserve ,[ImageNTHeader^.OptionalHeader.SizeOfHeapReserve]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_size_of_heap_commit ,[ImageNTHeader^.OptionalHeader.SizeOfHeapCommit]));
      pe_itv.Items.addchild(PEHeader,format(rs_pe_loader_flags ,[ImageNTHeader^.OptionalHeader.LoaderFlags]));
      numberofrva:=ImageNTHeader^.OptionalHeader.NumberOfRvaAndSizes;
    end;

    datadir:=pe_itv.Items.addchild(PEHeader,format(rs_pe_number_of_rva_and_size ,[numberofrva]));

    ImageSectionHeader:=PImageSectionHeader(ptrUint(@ImageNTHeader^.OptionalHeader)+ImageNTHeader^.FileHeader.SizeOfOptionalHeader);
    pe_itv.Items.addchild(PEHeader,rs_pe_sections);

    maxaddress:=0;

    for i:=0 to ImageNTHeader^.FileHeader.NumberOfSections-1 do
    begin
      section:=pe_itv.Items.addchild(PEHeader, copy(pchar(@ImageSectionHeader.Name[0]), 1, 8));

      pe_itv.Items.addchild(section,format(rs_pe_virtual_size,[ImageSectionHeader.Misc.VirtualSize]));
      pe_itv.Items.addchild(section,format(rs_pe_virtual_address,[ImageSectionHeader.VirtualAddress]));
      pe_itv.Items.addchild(section,format(rs_pe_size_of_raw_data,[ImageSectionHeader.SizeOfRawData]));
      pe_itv.Items.addchild(section,format(rs_pe_pointer_to_raw_data,[ImageSectionHeader.PointerToRawData]));
      pe_itv.Items.addchild(section,format(rs_pe_pointer_to_relocations,[ImageSectionHeader.PointerToRelocations]));
      pe_itv.Items.addchild(section,format(rs_pe_pointer_to_line_numbers,[ImageSectionHeader.PointerToLinenumbers]));
      pe_itv.Items.addchild(section,format(rs_pe_number_of_relocations,[ImageSectionHeader.NumberOfRelocations]));
      pe_itv.Items.addchild(section,format(rs_pe_number_of_line_numbers,[ImageSectionHeader.NumberOfLinenumbers]));

      s_characteristics:='';
      if ImageSectionHeader.Characteristics and IMAGE_SCN_CNT_CODE = IMAGE_SCN_CNT_CODE then s_characteristics:=rs_pe_executable_code;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_CNT_INITIALIZED_DATA = IMAGE_SCN_CNT_INITIALIZED_DATA then s_characteristics:=s_characteristics+rs_pe_initialized_data;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_CNT_UNINITIALIZED_DATA = IMAGE_SCN_CNT_UNINITIALIZED_DATA then s_characteristics:=s_characteristics+rs_pe_uninitialized_data;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_LNK_REMOVE = IMAGE_SCN_LNK_REMOVE then s_characteristics:=s_characteristics+rs_pe_removed;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_MEM_DISCARDABLE = IMAGE_SCN_MEM_DISCARDABLE then s_characteristics:=s_characteristics+rs_pe_discardable;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_MEM_NOT_CACHED = IMAGE_SCN_MEM_NOT_CACHED then s_characteristics:=s_characteristics+rs_pe_not_cached;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_MEM_NOT_PAGED = IMAGE_SCN_MEM_NOT_PAGED then s_characteristics:=s_characteristics+rs_pe_not_paged;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_MEM_SHARED = IMAGE_SCN_MEM_SHARED then s_characteristics:=s_characteristics+rs_pe_shared_memory;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_MEM_EXECUTE = IMAGE_SCN_MEM_EXECUTE then s_characteristics:=s_characteristics+rs_pe_executable_memory;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_MEM_READ = IMAGE_SCN_MEM_READ then s_characteristics:=s_characteristics+rs_pe_readable_memory;
      if ImageSectionHeader.Characteristics and IMAGE_SCN_MEM_WRITE = IMAGE_SCN_MEM_WRITE then s_characteristics:=s_characteristics+rs_pe_writable_memory;

      s_characteristics:=copy(s_characteristics,1,length(s_characteristics)-2);

      if s_characteristics='' then s_characteristics:=rs_pe_unknown;
      pe_itv.Items.addchild(section,format(rs_pe_characterisitics,[ImageSectionHeader.Characteristics, s_characteristics]));

      if maxaddress<(ImageSectionHeader.VirtualAddress+ImageSectionHeader.SizeOfRawData) then
        maxaddress:=ImageSectionHeader.VirtualAddress+ImageSectionHeader.SizeOfRawData;

      inc(ImageSectionHeader);
    end;

    ImageSectionHeader:=PImageSectionHeader(ptrUint(@ImageNTHeader^.OptionalHeader)+ImageNTHeader^.FileHeader.SizeOfOptionalHeader);

    if loaded then
    begin

      loadedmodule:=memorycopy;

      if is64bit then
      begin

        basedifference:=ptrUint(loadedmodule)-PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.ImageBase;
        basedifference64:=UINT64(ptrUint(loadedmodule))-PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.ImageBase;
      end
      else
      begin
        basedifference:=ptrUint(loadedmodule)-ImageNTHeader^.OptionalHeader.ImageBase;
      end;

    end
    else
    begin

      loadedmodule:=virtualalloc(nil,maxaddress, MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE);
      if loadedmodule=nil then raise exception.create(rs_pe_failure_at_allocation_memory);
      ZeroMemory(loadedmodule,maxaddress);

      label2.caption:=inttohex(ptrUint(loadedmodule),8);
      for i:=0 to ImageNTHeader^.FileHeader.NumberOfSections-1 do
      begin
        CopyMemory(@loadedmodule[ImageSectionHeader.VirtualAddress], @memorycopy[ImageSectionHeader.PointerToRawData], ImageSectionHeader.SizeOfRawData);

        inc(ImageSectionHeader);
      end;

      if is64bit then
      begin
        CopyMemory(@loadedmodule[0], @memorycopy[0], PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.SizeOfHeaders);

        basedifference:=ptrUint(loadedmodule)-PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.ImageBase;
        basedifference64:=UINT64(ptrUint(loadedmodule))-PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.ImageBase;
      end
      else
      begin
        CopyMemory(@loadedmodule[0], @memorycopy[0], ImageNTHeader^.OptionalHeader.SizeOfHeaders);
        basedifference:=ptrUint(loadedmodule)-ImageNTHeader^.OptionalHeader.ImageBase;

      end;

    end;

    for i:=0 to numberofrva-1 do
    begin
      case i of
        0: sType:=rs_pe_export_table;
        1: sType:=rs_pe_import_table;
        2: sType:=rs_pe_resource_table;
        3: sType:=rs_pe_exception_table;
        4: sType:=rs_pe_certificate_tabel;
        5: sType:=rs_pe_base_relocation_table;
        6: sType:=rs_pe_debugging_info_table;
        7: sType:=rs_pe_architecture_specific_table;
        8: sType:=rs_pe_global_pointer_table;
        9: sType:=rs_petls_table;
       10: sType:=rs_pe_load_config_table;
       11: sType:=rs_pe_bound_import_table;
       12: sType:=rs_pe_import_address_table;
       13: sType:=rs_pe_delay_import_description_table;
       14: sType:=rs_peclr_runtime_table;
       else sType:=rs_pe_reserved;
      end;

      if is64bit then
        tempaddress:=ptrUint(loadedmodule)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress
      else
        tempaddress:=ptrUint(loadedmodule)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress;

      if is64bit then
        tempnode:=pe_itv.Items.addchild(datadir,format('%.8x - %.8x - %x (%s)' ,[tempaddress, PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress, PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].Size, sType]))
      else
        tempnode:=pe_itv.Items.addchild(datadir,format('%.8x - %.8x - %x (%s)' ,[tempaddress, ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress, ImageNTHeader^.OptionalHeader.DataDirectory[i].Size, sType]));

      if (is64bit and (PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress=0)) or
         ((not is64bit) and (ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress=0)) then
        continue;

      if i=0 then
      begin

        if is64bit then
          ImageExportDirectory:=PImageExportDirectory(ptrUint(loadedmodule)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress)
        else
          ImageExportDirectory:=PImageExportDirectory(ptrUint(loadedmodule)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);

        lb_exports.Items.Add(pchar(ptrUint(loadedmodule)+ImageExportDirectory.Name)+':');

        pe_itv.Items.addchild(tempnode, format(rs_pe_characteristics2, [ImageExportDirectory.Characteristics]));
        pe_itv.Items.addchild(tempnode, format(rs_pe_time_datastamp, [ImageExportDirectory.TimeDateStamp]));
        pe_itv.Items.addchild(tempnode, format(rs_pe_major_version, [ImageExportDirectory.MajorVersion]));
        pe_itv.Items.addchild(tempnode, format(rs_pe_minor_version, [ImageExportDirectory.MinorVersion]));
        pe_itv.Items.addchild(tempnode, format(rs_pe_name, [ImageExportDirectory.Name, pchar(ptrUint(loadedmodule)+ImageExportDirectory.Name)]));
        pe_itv.Items.addchild(tempnode, format(rs_pe_base, [ImageExportDirectory.Base]));
        pe_itv.Items.addchild(tempnode, format(rs_pe_number_of_functions, [ImageExportDirectory.NumberOfFunctions]));
        pe_itv.Items.addchild(tempnode, format(rs_pe_number_of_names, [ImageExportDirectory.NumberOfNames]));
        tempnode2:=pe_itv.Items.addchild(tempnode, format(rs_pe_address_of_functions, [ptrUint(ImageExportDirectory.AddressOfFunctions)]));

        if ImageExportDirectory.NumberOfFunctions<>ImageExportDirectory.NumberOfNames then
          tempnode2.Text:=tempnode2.Text+rs_p_einconsistent
        else
        begin
          for j:=0 to ImageExportDirectory.NumberOfFunctions-1 do
          begin

            k:=pwordarray(ptrUint(loadedmodule)+ptrUint(ImageExportDirectory.AddressOfNameOrdinals))[j];

            lb_exports.Items.Add(format('%x - %s',[pdwordarray(ptrUint(loadedmodule)+ptrUint(ImageExportDirectory.AddressOfFunctions))[k], pchar(ptrUint(loadedmodule)+pdwordarray(ptrUint(loadedmodule)+ptrUint(ImageExportDirectory.AddressOfNames))[j])]));
          end;

        end;

        for j:=0 to ImageExportDirectory.NumberOfFunctions-1 do
          pe_itv.Items.addchild(tempnode2, format('%x',[pdwordarray(ptrUint(loadedmodule)+ptrUint(ImageExportDirectory.AddressOfFunctions))[j]]));

        tempnode2:=pe_itv.Items.addchild(tempnode, format(rs_pe_address_of_names, [ptrUint(ImageExportDirectory.AddressOfNames)]));
        for j:=0 to ImageExportDirectory.NumberOfNames-1 do
          pe_itv.Items.addchild(tempnode2, format('%s',[pchar(ptrUint(loadedmodule)+pdwordarray(ptrUint(loadedmodule)+ptrUint(ImageExportDirectory.AddressOfNames))[j])]));

        pe_itv.Items.addchild(tempnode, format(rs_pe_address_of_name_ordinals, [ptrUint(ImageExportDirectory.AddressOfNameOrdinals)]));
      end
      else
      if i=1 then
      begin

        j:=0;
        if is64bit then
          image_import_directory:=p_image_import_directory(ptrUint(loadedmodule)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress)
        else
          image_import_directory:=p_image_import_directory(ptrUint(loadedmodule)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);

        while (j<45) do
        begin
          if image_import_directory.name=0 then break;

          if j>0 then
            lb_imports.Items.Add('');

          s:=pchar(ptrUint(loadedmodule)+image_import_directory.name);

          lb_imports.Items.Add(format('%s', [s]));

          tempnode2:=pe_itv.Items.addchild(tempnode,format(rs_pe_import,[j, pchar(ptrUint(loadedmodule)+image_import_directory.name)]));
          pe_itv.Items.addchild(tempnode2, format(rs_pe_characteristics_original_first_thunk, [image_import_directory.characteristics_or_first_thunk]));
          pe_itv.Items.addchild(tempnode2, format(rs_pe_time_date_stamp, [image_import_directory.TimeDateStamp]));
          pe_itv.Items.addchild(tempnode2, format(rs_pe_forwarder_chain, [image_import_directory.ForwarderChain]));
          pe_itv.Items.addchild(tempnode2, format(rs_pe_name2, [image_import_directory.name, pchar(ptrUint(loadedmodule)+image_import_directory.name)]));
          pe_itv.Items.addchild(tempnode2, format(rs_pe_first_thunk, [image_import_directory.FirstThunk]));

          tempnode3:=pe_itv.Items.addchild(tempnode2, format(rs_pe_imports,[]));

          if image_import_directory.ForwarderChain<>$ffffffff then
          begin
            importmodulename:=pchar(ptrUint(loadedmodule)+image_import_directory.name);

            if not loaded then
              modhandle:=loadlibrary(pchar(importmodulename));

            k:=0;
            if is64bit then
            begin
              while PUINT64(ptrUint(loadedmodule)+image_import_directory.FirstThunk+8*k)^<>0 do
              begin
                importaddress:=ptrUint(loadedmodule)+image_import_directory.FirstThunk+8*k;

                if InRangeX(importaddress, ptrUint(loadedmodule), ptrUint(loadedmodule)+maxaddress) then
                begin

                  if loaded then
                  begin

                    tempaddress2:=pqwordarray(ptrUint(loadedmodule)+image_import_directory.FirstThunk)[k];
                    importfunctionname:=symhandler.get_name_from_address(tempaddress2);

                    if uppercase(inttohex(tempaddress2,8))=uppercase(importfunctionname) then
                    begin

                      inc(k);
                      continue;
                    end;
                  end
                  else
                  begin

                    tempaddress:=ptrUint(loadedmodule)+pqwordarray(ptrUint(loadedmodule)+image_import_directory.characteristics_or_first_thunk)[k]+2;

                    if InRangeX(tempaddress, ptruint(loadedmodule), ptruint(loadedmodule)+maxaddress-100) then
                    begin
                      setlength(importfunctionname, 100);
                      CopyMemory(@importfunctionname[1], pointer(tempaddress), 99);
                      importfunctionname[99]:=#0;
                      s:=pchar(@importfunctionname[1]);
                      importfunctionname:=s;
                    end
                    else
                      importfunctionname:='err';
                  end;

                  pe_itv.Items.addchild(tempnode3, format('%x (%x) - %s',[PUINT64(ptrUint(loadedmodule)+image_import_directory.FirstThunk+8*k)^, importaddress, importfunctionname]));
                  lb_imports.Items.Add( format('%x (%x) - %s',[PUINT64(ptrUint(loadedmodule)+image_import_directory.FirstThunk+8*k)^, importaddress, importfunctionname]));

                  if not loaded then
                  begin
                    funcaddress:=ptrUint(getprocaddress(modhandle, pchar(importfunctionname)));
                    PUINT64(importaddress)^:=funcaddress;
                  end;

                end;

                inc(k);
              end;
            end
            else
            begin
              while PDWORD(ptrUint(loadedmodule)+image_import_directory.FirstThunk+4*k)^<>0 do
              begin
                importaddress:=ptrUint(@pdwordarray(ptrUint(loadedmodule)+image_import_directory.FirstThunk)[k]);

                tempaddress:=ptrUint(loadedmodule)+pdwordarray(ptrUint(loadedmodule)+image_import_directory.FirstThunk)[k]+2;
                if loaded then
                begin

                  tempaddress2:=pdwordarray(ptrUint(loadedmodule)+image_import_directory.FirstThunk)[k];
                  importfunctionname:=symhandler.get_name_from_address(tempaddress2);

                  if uppercase(inttohex(tempaddress2,8))=uppercase(importfunctionname) then
                  begin

                    inc(k);
                    continue;
                  end;
                end
                else
                begin

                  if InRangeX(tempaddress, ptruint(loadedmodule), ptruint(loadedmodule)+memorycopysize-100) then
                  begin
                    setlength(importfunctionname, 100);
                    CopyMemory(@importfunctionname[1], pointer(tempaddress), 99);
                    importfunctionname[99]:=#0;
                  end
                  else
                    importfunctionname:='err';
                end;

                pe_itv.Items.addchild(tempnode3, format('%x (%x) - %s',[pdwordarray(ptrUint(loadedmodule)+image_import_directory.FirstThunk)[k], importaddress, importfunctionname]));
                lb_imports.Items.Add( format('%x (%x) - %s',[pdwordarray(ptrUint(loadedmodule)+image_import_directory.FirstThunk)[k], importaddress-ptrUint(loadedmodule), importfunctionname]));

                if not loaded then
                begin
                  funcaddress:=ptrUint(getprocaddress(modhandle, pchar(importfunctionname)));
                  pdword(importaddress)^:=funcaddress;
                end;

                inc(k);
              end;
            end;
          end
          else
          begin
            pe_itv.Items.addchild(tempnode3,rs_pe_static_addresses);
          end;

          inc(j);
          image_import_directory:=p_image_import_directory(ptrUint(image_import_directory)+sizeof(t_image_import_directory));
        end;

      end
      else
      if i=5 then
      begin

        if is64bit then
        begin
          ImageBaseRelocation:=PIMAGE_BASE_RELOCATION(ptrUint(loadedmodule)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress);
          maxaddress:=ptrUint(loadedmodule)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].Size;
        end
        else
        begin
          ImageBaseRelocation:=PIMAGE_BASE_RELOCATION(ptrUint(loadedmodule)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);
          maxaddress:=ptrUint(loadedmodule)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress+ImageNTHeader^.OptionalHeader.DataDirectory[i].Size;
        end;

        while ptrUint(ImageBaseRelocation)<maxaddress do
        begin
          if ImageBaseRelocation.SizeOfBlock=0 then break;

          VA:=pe_itv.Items.addchild(tempnode,format(rs_pe_virtual_address_base, [ImageBaseRelocation.virtualaddress, ImageBaseRelocation.SizeOfBlock, ImageBaseRelocation.SizeOfBlock]));

          for j:=0 to ((ImageBaseRelocation.SizeOfBlock-8) div 2)-1 do
          begin
            pe_itv.Items.addchild(va, format('%.3x : %d',[(ImageBaseRelocation.rel[j] and $fff), (ImageBaseRelocation.rel[j] shr 12) ]));
            lb_base_reloc.Items.Add(format('%.3x : %d',[ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff), (ImageBaseRelocation.rel[j] shr 12) ]));

            if not loaded then
            begin
              if (ImageBaseRelocation.rel[j] shr 12)=3 then
                pdword(ptrUint(loadedmodule)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^:=pdword(ptrUint(loadedmodule)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^+basedifference;

              if (ImageBaseRelocation.rel[j] shr 12)=10 then
                PUINT64(ptrUint(loadedmodule)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^:=PUINT64(ptrUint(loadedmodule)+ImageBaseRelocation.virtualaddress+(ImageBaseRelocation.rel[j] and $fff))^+basedifference64;
            end;
          end;

          ImageBaseRelocation:=PIMAGE_BASE_RELOCATION(ptrUint(ImageBaseRelocation)+ImageBaseRelocation.SizeOfBlock);
        end;
      end
      else
      if i=6 then
      begin

        if is64bit then
          ImageDebugDirectory:=PImageDebugDirectory(ptrUint(loadedmodule)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress)
        else
          ImageDebugDirectory:=PImageDebugDirectory(ptrUint(loadedmodule)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);

        if InRangeX(ptruint(ImageDebugDirectory), ptrUint(loadedmodule),  ptruint(loadedmodule)+memorycopysize-sizeof(TImageDebugDirectory)) then
        begin
          pe_itv.Items.addchild(tempnode, format(rs_pe_type, [ImageDebugDirectory.Type_]));

          if loaded then
          begin
            pe_itv.Items.addchild(tempnode, format(rs_pe_address_of_raw_data, [ptrUint(loadedmodule)+ImageDebugDirectory.AddressOfRawData]));

          end
          else
            pe_itv.Items.addchild(tempnode, format(rs_pe_address_of_raw_data, [ImageDebugDirectory.AddressOfRawData]));

          if ImageDebugDirectory.Type_=IMAGE_DEBUG_TYPE_CODEVIEW then
          begin
            tempnode2:=pe_itv.Items.addchild(tempnode, rs_pe_codeview);

            getmem(tempstring, 5);
            CopyMemory(tempstring, pointer(ptrUint(loadedmodule)+ImageDebugDirectory.AddressOfRawData),4);
            tempstring[4]:=#0;
            pe_itv.Items.addchild(tempnode2, format(rs_pe_signature,[PDWORD(ptrUint(loadedmodule)+ImageDebugDirectory.AddressOfRawData)^, tempstring]));

            if PDWORD(ptrUint(loadedmodule)+ImageDebugDirectory.AddressOfRawData)^=$53445352 then
            begin
              pe_itv.Items.addchild(tempnode2, format(rs_pe_debugfile,[pchar(ptrUint(loadedmodule)+ImageDebugDirectory.AddressOfRawData+$18)]));

            end;

            freememandnil(tempstring);
          end;
        end;

      end
      else
      if i=14 then
      begin

        if is64bit then
          image_clr_runtime_directory:=p_image_clr_runtime_directory(ptrUint(loadedmodule)+PImageOptionalHeader64(@ImageNTHeader^.OptionalHeader)^.DataDirectory[i].VirtualAddress)
        else
          image_clr_runtime_directory:=p_image_clr_runtime_directory(ptrUint(loadedmodule)+ImageNTHeader^.OptionalHeader.DataDirectory[i].VirtualAddress);

        pe_itv.Items.addchild(tempnode, format('x: %x', [ptruint(image_clr_runtime_directory)]));

        pe_itv.Items.addchild(tempnode, format('cb: %d', [image_clr_runtime_directory^.cb]));
        pe_itv.Items.addchild(tempnode, format('MajorRuntimeVersion: %d', [image_clr_runtime_directory^.MajorRuntimeVersion]));
        pe_itv.Items.addchild(tempnode, format('MinorRuntimeVersion: %d', [image_clr_runtime_directory^.MinorRuntimeVersion]));
        pe_itv.Items.addchild(tempnode, format('Flags: 0x%x', [image_clr_runtime_directory^.Flags]));
        pe_itv.Items.addchild(tempnode, format('MetaData: 0x%x (%d)', [image_clr_runtime_directory^.MetaData.VirtualAddress, image_clr_runtime_directory^.MetaData.Size]));
        pe_itv.Items.addchild(tempnode, format('Resources: 0x%x (%d)', [image_clr_runtime_directory^.Resources.VirtualAddress, image_clr_runtime_directory^.Resources.Size]));
        pe_itv.Items.addchild(tempnode, format('StrongNameSignature: 0x%x (%d)', [image_clr_runtime_directory^.StrongNameSignature.VirtualAddress, image_clr_runtime_directory^.StrongNameSignature.Size]));
        pe_itv.Items.addchild(tempnode, format('CodeManagerTable: 0x%x (%d)', [image_clr_runtime_directory^.CodeManagerTable.VirtualAddress, image_clr_runtime_directory^.CodeManagerTable.Size]));
        pe_itv.Items.addchild(tempnode, format('VTableFixups: 0x%x (%d)', [image_clr_runtime_directory^.VTableFixups.VirtualAddress, image_clr_runtime_directory^.VTableFixups.Size]));
        pe_itv.Items.addchild(tempnode, format('ExportAddressTableJumps: 0x%x (%d)', [image_clr_runtime_directory^.ExportAddressTableJumps.VirtualAddress, image_clr_runtime_directory^.ExportAddressTableJumps.Size]));
        pe_itv.Items.addchild(tempnode, format('ManagedNativeHeader: 0x%x (%d)', [image_clr_runtime_directory^.ManagedNativeHeader.VirtualAddress, image_clr_runtime_directory^.ManagedNativeHeader.Size]));
      end;

    end;

  finally
    pe_itv.Items.EndUpdate;
    lb_imports.Items.EndUpdate;
    lb_exports.Items.EndUpdate;
    lb_base_reloc.Items.EndUpdate;
  end;

  if loaded then
  begin
    loadedmodule:=nil;
  end
  else
  begin
    if (loadedmodule<>nil) then
    begin
      virtualfree(loadedmodule,0,MEM_RELEASE);
      loadedmodule:=nil;
    end;
  end;
  {$ENDIF}
end;

procedure tfrm_pe_info.load_button_click(Sender: TObject);
var
  f: tfilestream;
begin
  radiobutton1.Checked := True;
  if opendialog1.Execute then
  begin
    label1.Caption := extractfilename(opendialog1.filename);

    f := tfilestream.Create(opendialog1.filename, fmOpenRead or fmShareDenyNone);
    try
      if memorycopy <> nil then
        freememandnil(memorycopy);

      if loadedmodule <> nil then
      begin
        virtualfree(loadedmodule, 0, MEM_RELEASE);
        loadedmodule := nil;
      end;

      getmem(memorycopy, f.Size);
      f.ReadBuffer(memorycopy^, f.Size);
      memorycopysize := f.size;

    finally
      f.Free;
    end;

    parse_file(False);
  end;
end;

procedure tfrm_pe_info.FormDestroy(Sender: TObject);
begin
  if memorycopy <> nil then
    freememandnil(memorycopy);

  if loadedmodule <> nil then
  begin
    VirtualFree(loadedmodule, 0, MEM_RELEASE);
    loadedmodule := nil;
  end;

  SaveFormPosition(self);
end;

procedure tfrm_pe_info.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_pe_info.mi_copy_everything_click(Sender: TObject);
var
  ss: TStringStream;
  i: integer;
begin
  ss := TStringStream.Create(
    {$if FPC_FULLVERSION<030200}
    ''
    {$endif}
    );
  try
    pe_itv.SaveToStream(ss);

    ss.WriteString(#13#10#13#10);
    ss.WriteString('---Imports---' + #13#10);
    ss.WriteString(lb_imports.Items.Text);
    ss.WriteString(#13#10#13#10);
    ss.WriteString('---Exports---' + #13#10);
    ss.WriteString(lb_exports.Items.Text);
    ss.WriteString(#13#10#13#10);
    ss.WriteString('---Relocs---' + #13#10);
    ss.WriteString(lb_base_reloc.Items.Text);

    ss.Position := 0;
    while ss.Position < ss.Size do
    begin
      if ss.ReadByte = 0 then
      begin
        ss.position := ss.position - 1;
        ss.WriteByte(Ord('.'));
      end;
    end;

    clipboard.AsText := ss.DataString;

  finally
    ss.Free;
  end;
end;

procedure tfrm_pe_info.mi_copy_tab_click(Sender: TObject);
var
  ss: TStringStream;
begin
  case PageControl1.TabIndex of
    0:
    begin
      ss := TStringStream.Create(''
        {$if FPC_FULLVERSION>=030200}
        , TEncoding.Default, False
        {$endif}
        );
      pe_itv.SaveToStream(ss);
      Clipboard.AsText := ss.DataString;

      ss.Position := 0;
      while ss.Position < ss.Size do
      begin
        if ss.ReadByte = 0 then
        begin
          ss.position := ss.position - 1;
          ss.WriteByte(Ord('.'));
        end;
      end;

      ss.Free;
    end;

    1: Clipboard.AsText := lb_imports.Items.Text;
    2: Clipboard.AsText := lb_exports.Items.Text;
    3: Clipboard.AsText := lb_base_reloc.Items.Text;
  end;

end;

procedure tfrm_pe_info.modulelist_click(Sender: TObject);
begin
  if ModuleList.ItemIndex <> -1 then
    edt_address.Text := inttohex(ptrUint(ModuleList.Items.Objects[ModuleList.ItemIndex]), 8);
end;

procedure tfrm_pe_info.FormShow(Sender: TObject);
var
  w: integer;
begin

  ModuleList.Clear;
  symhandler.get_module_list(ModuleList.Items);
  if ModuleList.Count > 0 then
  begin
    ModuleList.ItemIndex := 0;
    ModuleList.OnClick(ModuleList);
  end;

  DPIHelper.adjust_speed_button_size(LoadButton);
  ModuleList.Height := canvas.TextHeight('Qj') * 10;

  if autosize then
  begin
    autosize := False;

    edt_address.Width := canvas.TextWidth('DDDDDDDDDDDDD');

    clientheight := label2.top + label2.Height * 2;

    w := groupbox2.left + PageControl1.TabRect(3).Right + 16;
    clientwidth := max(clientwidth, w);

  end;
end;

procedure tfrm_pe_info.Button1Click(Sender: TObject);
var
  address: ptrUint;
  actualread: ptruint;
  headersize: dword;
  imagesize: dword;
  imagesizes: string;
  check: boolean;
begin
  try
    address := str_to_q_word_ex('$' + edt_address.Text);
  except
    beep;
    exit;
  end;

  if loadedmodule <> nil then
  begin
    virtualfree(loadedmodule, 0, MEM_RELEASE);
    loadedmodule := nil;
  end;

  if memorycopy <> nil then
    freememandnil(memorycopy);

  getmem(memorycopy, 4096);
  try
    if (not readprocessmemory(processhandle, pointer(address), memorycopy, 4096, actualread)) or
      (actualread <> 4096) then
      raise Exception.Create(rs_pe_the_header_of_the_modele_could_nob_be_read);

    headersize := peinfo_getheadersize(memorycopy);
    if headersize = 0 then
      raise Exception.Create(rs_pe_this_is_nota_vakid_pe_file);

    imagesize := peinfo_getimagesize(memorycopy);

  finally
    freememandnil(memorycopy);

  end;

  if imagesize > 256 * 1024 * 1024 then
  begin
    imagesizes := IntToStr(imagesize);
    if inputquery(rs_pe_peinfo_image_size, rs_pe_the_imagesize_is_more_than256, imagesizes) then
    begin
      try
        imagesize := StrToInt(imagesizes);
      except
        exit;
      end;
    end
    else
      exit;
  end;
  getmem(memorycopy, imagesize);

  actualread := 0;
  check := readprocessmemory(processhandle, pointer(address), memorycopy, imagesize, actualread);
  if actualread > 0 then
  begin
    if not check then
      messagedlg(rs_pe_not_all_memory_could_be_read_working_witha_partial_copy_here,
        mtWarning, [mbOK], 0);

    memorycopysize := actualread;
  end else
    raise Exception.Create(rs_pe_failure_reading_memory);

  modulebase := address;
  parse_file(True);
end;

procedure tfrm_pe_info.FormCreate(Sender: TObject);
begin
  pagecontrol1.TabIndex := 0;

  load_form_position(self);
end;

initialization
  {$i PEInfounit.lrs}

end.
