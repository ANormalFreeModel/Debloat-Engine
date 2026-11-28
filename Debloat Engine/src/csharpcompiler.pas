
unit CSharpCompiler;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef windows}
  jwawindows, windows, Classes, SysUtils, dotnethost{$ifndef standalonetest}, newkernelhandler{$endif};
{$else}
  Classes, SysUtils;
  {$endif}

type
  tc_sharp_compiler_error = class(Exception);

  tc_sharp_compiler = class(TObject)
  private
    d_compile_code: function(script: pchar; path: string; userdata: pointer;
      errorcallback: pointer): boolean; stdcall;
    d_add_reference: procedure(path: pchar); stdcall;
    d_set_core_assembly: procedure(core_assembly: pchar); stdcall;
    d_release: procedure(); stdcall;
  public
    procedure add_assembly_reference(path: string);
    procedure set_core_assembly(path: string);
    function compile(script: string; path: string; errorlog: TStrings): boolean;

    constructor Create;
    destructor Destroy; override;
  end;

function compilecsharp(script: string; references: TStringList; core_assembly: string = ''): string;

implementation

{$ifndef standalonetest}
uses cefuncproc, globals, mainunit2;
{$endif}

var
  counter: integer;

{$ifdef standalonetest}
type
PPROCESSENTRY32 = ^PROCESSENTRY32;
{$EXTERNALSYM PPROCESSENTRY32}
tagPROCESSENTRY32 = record
  dwSize: DWORD;
  cntUsage: DWORD;
  th32ProcessID: DWORD;
  th32DefaultHeapID: ULONG_PTR;
  th32ModuleID: DWORD;
  cntThreads: DWORD;
  th32ParentProcessID: DWORD;
  pcPriClassBase: LONG;
  dwFlags: DWORD;
  szExeFile: array [0..MAX_PATH - 1] of Char;
end;
{$EXTERNALSYM tagPROCESSENTRY32}
PROCESSENTRY32 = tagPROCESSENTRY32;
{$EXTERNALSYM PROCESSENTRY32}
LPPROCESSENTRY32 = ^PROCESSENTRY32;
{$EXTERNALSYM LPPROCESSENTRY32}
TProcessEntry32 = PROCESSENTRY32;

{$endif}

{$ifdef windows}
procedure cleanupcecsfiles;
var
DirInfo: TSearchRec;
{$ifdef standalonetest}
  x: PROCESSENTRY32;
  pe32: jwawindows.PROCESSENTRY32 absolute x;
{$else}
  pe32: PROCESSENTRY32;
{$endif}
  r : Integer;
  usedtempdir: string;
  i: integer;

  sa: array of string;

  pidlist: tstringlist;
  snap_handle: THandle;
begin
  {$ifdef standalonetest}
  usedtempdir:=GetTempDir;
  {$else}
  if (length(trim(tempdiralternative))>2) and dontusetempdir then
    usedtempdir:=trim(tempdiralternative)
  else
    usedtempdir:=GetTempDir;
  {$endif}

  usedtempdir:=IncludeTrailingPathDelimiter(usedtempdir)+strDebloatEngine+pathdelim;

  for i:=counter-1 downto 0 do
    DeleteFile(usedtempdir+'ce-cscode-'+inttostr(getcurrentprocessid)+'-'+inttostr(i)+'.dll');

  snap_handle:=CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0);
  zeromemory(@pe32, sizeof({$ifdef standalonetest}x{$else}pe32{$endif}));
  pe32.dwSize:=sizeof({$ifdef standalonetest}x{$else}pe32{$endif});
  pidlist:=tstringlist.create;
  pidlist.sorted:=true;
  if (snap_handle<>0) and (snap_handle<>INVALID_HANDLE_VALUE) then
  begin
    if Process32First(snap_handle, pe32) then
    repeat
      pidlist.Add(inttostr(pe32.th32ProcessID));
    until not Process32Next(snap_handle, pe32);

    closehandle(snap_handle);
  end;

  ZeroMemory(@DirInfo,sizeof(DirInfo));
  DirInfo.Size:=sizeof(DirInfo);

  r := FindFirst(usedtempdir+'ce-cscode-*.dll', FaAnyfile, DirInfo);
  while (r = 0) do
  begin
    if ((DirInfo.Attr and FaVolumeId) <> FaVolumeID) and
       ((DirInfo.Attr and FaDirectory) <> FaDirectory) then
    begin
      sa:=string(dirinfo.name).Split('-');
      if length(sa)=4 then
      begin
        try
          if pidlist.indexof(sa[2])=-1 then
            DeleteFile(usedtempdir + DirInfo.Name);
        except
        end;
      end;
    end;
    r := FindNext(DirInfo);
  end;
  FindClose(DirInfo);

  pidlist.free;
end;

{$endif}

function compilecsharp(script: string; references: TStringList; core_assembly: string = ''): string;
  {$ifdef windows}
var
  c: tc_sharp_compiler;
  errorlog: Tstringlist;
  i: integer;
  usedtempdir: string;
  filename: string;
{$endif}
begin
  {$ifdef windows}
  {$ifdef standalonetest}
  usedtempdir:=GetTempDir;
  {$else}
  if (length(trim(tempdiralternative))>2) and dontusetempdir then
    usedtempdir:=trim(tempdiralternative)
  else
    usedtempdir:=GetTempDir;
  {$endif}

  usedtempdir:=IncludeTrailingPathDelimiter(usedtempdir)+strDebloatEngine+pathdelim;

  inc(counter);
  filename:=usedtempdir+'ce-cscode-'+inttostr(getcurrentprocessid)+'-'+inttostr(counter)+'.dll';

  c:=tc_sharp_compiler.create;
  errorlog:=tstringlist.create;
  try
    for i:=0 to references.count-1 do
      c.add_assembly_reference(references[i]);

    if core_assembly<>'' then
      c.set_core_assembly(core_assembly);

    if not c.compile(script, filename, errorlog) then
      raise tc_sharp_compiler_error.create(errorlog.text);

    result:=filename;
  finally
    errorlog.free;
    c.free;
  end;
{$endif}
end;

procedure on_error_callback(errorlog: TStrings; s: pchar);
begin
  if errorlog <> nil then
    errorlog.add(s);
end;

procedure tc_sharp_compiler.add_assembly_reference(path: string);
begin
  if assigned(d_add_reference) then
    d_add_reference(PChar(path));
end;

procedure tc_sharp_compiler.set_core_assembly(path: string);
begin
  if assigned(d_set_core_assembly) then
    d_set_core_assembly(PChar(path));
end;

function tc_sharp_compiler.compile(script: string; path: string; errorlog: TStrings): boolean;
begin
  Result := d_compile_code(PChar(script), PChar(path), errorlog, @on_error_callback);
end;

constructor tc_sharp_compiler.Create;
var
  delegates: record
    compile_code: pointer;
    AddReference: pointer;
    set_core_assembly: pointer;
    Release: pointer;
    end;
  r: integer;
begin
  {$ifdef windows}

  r:=dot_net_execute_class_method({$ifdef standalonetest}'D:\git\debloat-engine\Debloat Engine\bin\CSCompiler.dll'{$else}debloat_engine_dir+'CSCompiler.dll'{$endif},'CSCompiler','Compiler','NewCompiler',inttostr(ptruint(@delegates)));

  if r<>1 then raise exception.create('C-Sharp compiler creation failed');

  pointer(d_compile_code):=delegates.compile_code;
  pointer(d_add_reference):=delegates.AddReference;
  pointer(d_set_core_assembly):=delegates.set_core_assembly;
  pointer(d_release):=delegates.Release;
{$else}
  raise Exception.Create('C# compiler not implemented yet');
  {$endif}
end;

destructor tc_sharp_compiler.Destroy;
begin
  if assigned(d_release) then
    d_release();

  inherited Destroy;
end;

finalization
  {$ifdef windows}
  cleanupcecsfiles;
{$endif}

end.
