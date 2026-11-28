unit unixporthelper;

{$mode delphi}

interface

uses
  Classes, SysUtils{$ifdef android},log{$endif}, BaseUnix;

type
  TColor = DWord;

  PByteArray = ^TByteArray;
  TByteArray = array[0..{$ifdef CPU16}32766{$else}32767{$endif}] of byte;

  PWordarray = ^TWordArray;
  TWordArray = array[0..{$ifdef CPU16}16382{$else}16383{$endif}] of word;

  TLargeInteger = QWORD;
  PUINT64 = ^uint64;
  ULONG_PTR = ptruint;
  ULONG64 = qword;
  ULONG32 = dword;
  LONG = integer;
  ULONG = DWORD;

  pint = ^integer;

  dword64 = uint64;
  PDWORD64 = ^dword64;
  LONG64 = uint64;

  PVOID = pointer;
  LPBYTE = ^byte;
  LPVOID = pointer;
  SIZE_T = integer;
  LPLPVOID = ^pointer;
  WINBOOL = boolean;
  BOOL = boolean;
  PBOOL = ^BOOL;
  PSTR = pchar;
  LPSTR = pchar;
  LPTSTR = pwidechar;
  TCHAR = WCHAR;
  PWCHAR = ^WCHAR;
  HANDLE = integer;
  HDC = HANDLE;
  HWND = HANDLE;
  HICON = HANDLE;
  HMODULE = HANDLE;
  PHMODULE = ^HMODULE;

  UINT = uint32;
  PSYSTEM_LOGICAL_PROCESSOR_INFORMATION = pointer;
  TFNThreadStartRoutine = pointer;
  TThreadEntry32 = record
  end;
  THeapList32 = record
  end;
  TDebugEvent = record
  end;
  TFloatingSaveArea = record
  end;

  TMemoryBasicInformation = record
    BaseAddress: PVOID;
    AllocationBase: PVOID;
    AllocationProtect: ULONG;
    RegionSize: ULONG;
    State: ULONG;
    Protect: ULONG;
    _Type: ULONG;
  end;
  PMemoryBasicInformation = ^TMemoryBasicInformation;
  _MEMORYSTATUS = record
  end;

  TCustomProgressBar = class(TObject)
  private
  public
    position: integer;
  end;

  t_list_view_item = class(TObject)
  private
  public
    index: integer;
    procedure MakeVisible(s: boolean);
  end;

  t_list_view_items = class(TStrings)
  public
    Count: integer;
    function getItem(index: integer): t_list_view_item;
  published
    property item[index: integer]: t_list_view_item read getItem; default;
  end;

  TListView = class(TObject)
  private
  public
    ItemIndex: integer;
    items: t_list_view_items;
    topitem: t_list_view_item;
    VisibleRowCount: integer;
    ownerdata: boolean;
    procedure Refresh;
    procedure Clear;
    constructor Create(aowner: TObject);
    destructor Destroy; override;
  published
  end;

const
  MAX_PATH = 256;
  MAX_MODULE_NAME32 = 256;
  CONTEXT_i386 = $10000;
  PAGE_READONLY = 2;
  PAGE_READWRITE = 4;
  PAGE_WRITECOPY = 8;
  PAGE_EXECUTE = 16;
  PAGE_EXECUTE_READ = 32;
  PAGE_EXECUTE_READWRITE = 64;
  PAGE_EXECUTE_WRITECOPY = 128;
  PAGE_GUARD = 256;
  PAGE_NOACCESS = 1;
  PAGE_NOCACHE = 512;
  MEM_COMMIT = 4096;
  MEM_FREE = 65536;
  MEM_RESERVE = 8192;
  MEM_IMAGE = 16777216;
  MEM_MAPPED = 262144;
  MEM_PRIVATE = 131072;
  MEM_DECOMMIT = 16384;
  MEM_RELEASE = 32768;
  MEM_TOP_DOWN = 1048576;
  MEM_RESET = $80000;
  MEM_WRITE_WATCH = $200000;
  MEM_PHYSICAL = $400000;
  MEM_LARGE_PAGES = $20000000;
  MEM_4MB_PAGES = dword($80000000);

  INVALID_SOCKET = THandle(not (0));
  INVALID_HANDLE_VALUE = -1;

  TH32CS_SNAPHEAPLIST = $00000001;
  TH32CS_SNAPPROCESS = $00000002;
  TH32CS_SNAPTHREAD = $00000004;
  TH32CS_SNAPMODULE = $00000008;
  TH32CS_SNAPMODULE32 = 0;
  TH32CS_SNAPALL = TH32CS_SNAPHEAPLIST or TH32CS_SNAPPROCESS or
    TH32CS_SNAPTHREAD or TH32CS_SNAPMODULE;
  TH32CS_GETALLMODS = $80000000;

  PROCESS_ALL_ACCESS = $1f0fff;

  clWindowText = 0;

{$ifdef ANDROID}
function GetTempDir: string;
var tempdir_override: string;
{$endif}

function VirtualAlloc(lpAddress: LPVOID; dwSize: PTRUINT; flAllocationType: DWORD;
  flProtect: DWORD): LPVOID;
function VirtualFree(lpAddress: LPVOID; dwSize: PTRUINT; dwFreeType: DWORD): WINBOOL;

function CopyFile(Source: string; destination: string;
  failifdestination_exists: boolean = False): boolean;
function DirectoryExistsUTF8(const Directory: rawbytestring): boolean;
function CreateDirUTF8(const NewDir: unicodestring): boolean;

function GetCurrentProcessID: SizeUInt;
procedure ZeroMemory(destination: pointer; size: integer);
procedure CopyMemory(destination: pointer; Origin: pointer; size: integer);
procedure MoveMemory(destination: pointer; Origin: pointer; size: integer);
function QueryPerformanceFrequency(var tps: TLargeInteger): boolean;
function QueryPerformanceCounter(var currenttick: TLargeInteger): boolean;

procedure log(l: string);

function WinCPToUTF8(s: string): string;
function UTF8ToUTF16(s: string): widestring;
function UTF16ToUTF8(s: widestring): string;

{$ifndef cefuncproc}

function InRangeX(const AValue, AMin, AMax: ptrUint): boolean; inline;
function in_range_q(const AValue, AMin, AMax: QWord): boolean; inline;

{$endif}

implementation

function UTF16ToUTF8(s: widestring): string;
begin
  Result := s;
end;

function UTF8ToUTF16(s: string): widestring;
begin
  Result := s;
end;

function WinCPToUTF8(s: string): string;
begin
  Result := AnsiToUtf8(s);
end;

function t_list_view_items.getItem(index: integer): t_list_view_item;
begin
  Result := nil;
end;

procedure t_list_view_item.MakeVisible(s: boolean);
begin

end;

procedure TListView.Refresh;
begin

end;

procedure TListView.Clear;
begin

end;

constructor TListView.Create(aowner: TObject);
begin
  items := t_list_view_items.Create;
  inherited Create;
end;

destructor TListView.Destroy;
begin
  if items <> nil then
    FreeAndNil(items);

  inherited Destroy;
end;

{$ifdef ANDROID}
function GetTempDir: string;
begin
  result:=tempdir_override;
end;

{$endif}

function CreateDirUTF8(const NewDir: unicodestring): boolean;
begin
  Result := False;
end;

function DirectoryExistsUTF8(const Directory: rawbytestring): boolean;
begin
  Result := False;
end;

function CopyFile(Source: string; destination: string;
  failifdestination_exists: boolean = False): boolean;
var
  src, dst: TFileStream;
begin
  Log('CopyFile. source=' + Source + ' destination=' + destination + 'Fail if exists' +
    BoolToStr(failifdestination_exists, 'yes', 'no'));

  Result := False;
  try
    src := nil;
    dst := nil;

    if not fileexists('"' + Source + '"') = False then
    begin
      log('source does not exist');
      exit;
    end;

    if failifdestination_exists and fileexists(destination) then
    begin
      log('failifdestinationExists is true and the destination exists');
      exit;
    end;

    try
      src := tfilestream.Create(Source, fmOpenRead);
      dst := tfilestream.Create(destination, fmCreate);
      dst.CopyFrom(src, 0);

      Result := True;
      log('Copy successful')
    finally
      if src <> nil then
        FreeAndNil(src);

      if dst <> nil then
        FreeAndNil(dst);
    end;

    ;
  except
    on e: Exception do
      log('Error during copy:' + e.message);
  end;
end;

function VirtualFree(lpAddress: LPVOID; dwSize: PTRUINT; dwFreeType: DWORD): WINBOOL;
begin
  Fpmunmap(lpAddress, dwSize);
end;

function VirtualAlloc(lpAddress: LPVOID; dwSize: PTRUINT; flAllocationType: DWORD;
  flProtect: DWORD): LPVOID;
var
  r: pointer;
begin
  log('Calling VirtualAlloc');
  Result := Fpmmap(lpAddress, dwsize, PROT_READ or PROT_WRITE or PROT_EXEC,
    MAP_PRIVATE or MAP_ANONYMOUS, 0, 0);

  log('After calling VirtualAlloc. Result=' + inttohex(ptruint(Result), 8));

end;

function InRangeX(const AValue, AMin, AMax: ptrUint): boolean; inline;
begin
  Result := (AValue >= AMin) and (AValue <= AMax);
end;

function in_range_q(const AValue, AMin, AMax: QWord): boolean; inline;
begin
  Result := (AValue >= AMin) and (AValue <= AMax);
end;

function QueryPerformanceFrequency(var tps: TLargeInteger): boolean;
begin
  tps := 1000;
  Result := True;
end;

function QueryPerformanceCounter(var currenttick: TLargeInteger): boolean;
begin
  currenttick := GetTickCount64;
  Result := True;
end;

procedure ZeroMemory(destination: pointer; size: integer);
begin

  FillByte(destination^, size, 0);

end;

procedure MoveMemory(destination: pointer; Origin: pointer; size: integer);
begin
  Move(Origin^, Destination^, size);
end;

procedure CopyMemory(destination: pointer; Origin: pointer; size: integer);
begin
  MoveMemory(destination, origin, size);
end;

function GetCurrentProcessID: SizeUInt;
begin
  Result := GetProcessID;
end;

procedure log(l: string);
begin
  {$ifdef android}
  __android_log_write(ANDROID_LOG_ERROR, 'CECORE',pchar(l));
  {$endif}

  {$ifdef windows}
  Outputdebugstring(pchar(l));
  {$endif}

end;

end.
