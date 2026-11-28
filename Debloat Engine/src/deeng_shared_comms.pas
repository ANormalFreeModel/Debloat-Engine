unit deeng_shared_comms;

{$MODE Delphi}

interface

{$ifdef windows}

uses
  Classes, SysUtils, Windows;

const
  DEENG_SHARED_MAGIC = $45454E47;
  DEENG_SHARED_PROTOCOL_VERSION = 1;
  DEENG_SHARED_SECTION_SIZE = $1000;
  DEENG_SHARED_DATA_SIZE = DEENG_SHARED_SECTION_SIZE - 48;

  DEENG_SHARED_HANDLE_SENTINEL: THandle = THandle($FFEE0001);

type

  p_deeng_shared_request = ^t_deeng_shared_request;
  t_deeng_shared_request = packed record
    magic:            ULONG;
    protocol_version: ULONG;
    request_seq:      Int64;
    response_seq:     Int64;
    ioctl_code:       ULONG;
    in_size:          ULONG;
    out_size_cap:     ULONG;
    out_size_actual:  ULONG;
    status:           Integer;
    reserved:         ULONG;
    data:             array[0..DEENG_SHARED_DATA_SIZE - 1] of Byte;
  end;

function  deeng_shared_available: Boolean;

function  deeng_shared_open: Boolean;

procedure deeng_shared_close;

function  deeng_shared_submit(ioctl_code: DWORD;
                              in_buf: Pointer; in_size: DWORD;
                              out_buf: Pointer; out_cap: DWORD;
                              var out_actual: DWORD): Boolean;

{$endif}

implementation

{$ifdef windows}

const

  SHARED_SECTION_NAME: WideString = 'Global\Global.D3DCompile.StateCache.v1';

  OBJ_CASE_INSENSITIVE = $00000040;

  SECTION_MAP_READ = $0004;
  SECTION_MAP_WRITE = $0002;
  SECTION_QUERY = $0001;
  SECTION_RW = SECTION_MAP_READ or SECTION_MAP_WRITE or SECTION_QUERY;

type
  NTSTATUS = LongInt;

  TUnicodeString = packed record
    Length:        Word;
    MaximumLength: Word;
    Buffer:        PWideChar;
  end;
  PUnicodeString = ^TUnicodeString;

  TObjectAttributes = packed record
    Length:                     ULONG;
    RootDirectory:              THandle;
    ObjectName:                 PUnicodeString;
    Attributes:                 ULONG;
    SecurityDescriptor:         Pointer;
    SecurityQualityOfService:   Pointer;
  end;
  PObjectAttributes = ^TObjectAttributes;

  t_section_inherit = (ViewShare = 1, ViewUnmap = 2);

  PSIZE_T = ^SIZE_T;

function NtOpenSection(SectionHandle: PHandle; DesiredAccess: ULONG;
                       ObjectAttributes: PObjectAttributes): NTSTATUS; stdcall;
                       external 'ntdll.dll' name 'NtOpenSection';

function NtMapViewOfSection(SectionHandle: THandle; ProcessHandle: THandle;
                            BaseAddress: PPointer; ZeroBits: ULONG_PTR;
                            CommitSize: SIZE_T; SectionOffset: Pointer;
                            ViewSize: PSIZE_T; InheritDisposition: t_section_inherit;
                            AllocationType: ULONG; win32_protect: ULONG): NTSTATUS;
                            stdcall; external 'ntdll.dll' name 'NtMapViewOfSection';

function NtUnmapViewOfSection(ProcessHandle: THandle;
                              BaseAddress: Pointer): NTSTATUS;
                              stdcall; external 'ntdll.dll' name 'NtUnmapViewOfSection';

function NtClose(Handle: THandle): NTSTATUS; stdcall;
                 external 'ntdll.dll' name 'NtClose';

var
  g_section_handle: THandle = 0;
  g_mapped_view:   Pointer = nil;
  g_shared:        p_deeng_shared_request = nil;
  g_available:     Boolean = False;

function deeng_shared_available: Boolean;
begin
  Result := g_available and (g_shared <> nil);
end;

function deeng_shared_open: Boolean;
var
  oa:   TObjectAttributes;
  us:   TUnicodeString;
  st:   NTSTATUS;
  view_base: Pointer;
  view_sz:   SIZE_T;
  name_w:    WideString;
begin
  if g_available and (g_shared <> nil) then
  begin
    Result := True;
    Exit;
  end;

  Result := False;

  name_w := SHARED_SECTION_NAME;
  us.Length := Length(name_w) * SizeOf(WideChar);
  us.MaximumLength := us.Length + SizeOf(WideChar);
  us.Buffer := PWideChar(name_w);

  FillChar(oa, SizeOf(oa), 0);
  oa.Length := SizeOf(oa);
  oa.ObjectName := @us;
  oa.Attributes := OBJ_CASE_INSENSITIVE;

  st := NtOpenSection(@g_section_handle, SECTION_RW, @oa);
  if st < 0 then
  begin
    g_section_handle := 0;
    Exit;
  end;

  view_base := nil;
  view_sz := DEENG_SHARED_SECTION_SIZE;
  st := NtMapViewOfSection(g_section_handle, GetCurrentProcess, @view_base,
         0, 0, nil, @view_sz, ViewShare, 0, PAGE_READWRITE);
  if st < 0 then
  begin
    NtClose(g_section_handle);
    g_section_handle := 0;
    Exit;
  end;

  g_mapped_view := view_base;
  g_shared := p_deeng_shared_request(view_base);

  if (g_shared^.magic <> DEENG_SHARED_MAGIC) or
     (g_shared^.protocol_version <> DEENG_SHARED_PROTOCOL_VERSION) then
  begin
    deeng_shared_close;
    Exit;
  end;

  g_available := True;
  Result := True;
end;

procedure deeng_shared_close;
begin
  g_available := False;
  g_shared := nil;
  if g_mapped_view <> nil then
  begin
    NtUnmapViewOfSection(GetCurrentProcess, g_mapped_view);
    g_mapped_view := nil;
  end;
  if g_section_handle <> 0 then
  begin
    NtClose(g_section_handle);
    g_section_handle := 0;
  end;
end;

function deeng_shared_submit(ioctl_code: DWORD;
                             in_buf: Pointer; in_size: DWORD;
                             out_buf: Pointer; out_cap: DWORD;
                             var out_actual: DWORD): Boolean;
var
  submit_seq: Int64;
  deadline_ms: QWORD;
  wrote: DWORD;
begin
  Result := False;
  out_actual := 0;

  if not g_available or (g_shared = nil) then Exit;
  if in_size > DEENG_SHARED_DATA_SIZE then Exit;
  if out_cap > DEENG_SHARED_DATA_SIZE then Exit;

  if (in_buf <> nil) and (in_size > 0) then
    Move(in_buf^, g_shared^.data[0], in_size);

  g_shared^.ioctl_code := ioctl_code;
  g_shared^.in_size := in_size;
  g_shared^.out_size_cap := out_cap;
  g_shared^.out_size_actual := 0;
  g_shared^.status := 0;

  submit_seq := g_shared^.request_seq + 1;
  g_shared^.request_seq := submit_seq;

  deadline_ms := GetTickCount64 + 2000;
  while g_shared^.response_seq < submit_seq do
  begin
    if GetTickCount64 > deadline_ms then Exit;
    Sleep(0);
  end;

  wrote := g_shared^.out_size_actual;
  if wrote > out_cap then wrote := out_cap;
  if (out_buf <> nil) and (wrote > 0) then
    Move(g_shared^.data[0], out_buf^, wrote);

  out_actual := wrote;

  Result := g_shared^.status >= 0;
end;

initialization

finalization
  deeng_shared_close;

{$else}

implementation

{$endif}

end.
