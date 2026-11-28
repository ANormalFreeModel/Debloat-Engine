program debloatengine;

{$mode DELPHI}

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Classes,
  Windows,
  LazUTF8,
  SysUtils,
  ShellApi;

  {$ifdef cpu64}
{$ERROR You MUST compile this code as 32-bit!}
  {$endif}

  {$R *.res}

type
  TIsWow64Process = function(processhandle: THandle; var isWow: BOOL): BOOL; stdcall;
var
  IsWow64Process: TIsWow64Process;
  WindowsKernel: THandle;

  launch32bit: boolean;
  isWow: BOOL;

  self: thandle;
  selfname: pwidechar;
  selfpath: widestring;

  param: string;
  i: integer;

  cpuid7ebx: dword;
  basename: widestring;
  exename: widestring;

  s: string;
begin
  {$ifdef cpu64}
  MessageBox(0,'A fucking retard thought that removing an earlier $ERROR line would be enough to run this','',0);
  exit;
  {$endif}

  {$ifndef altname}
  basename := 'debloatengine';
  {$else}
  basename:='rt-mod';
  {$endif}

  WindowsKernel := LoadLibrary('Kernel32.dll');
  IsWow64Process := GetProcAddress(WindowsKernel, 'IsWow64Process');

  launch32bit := True;
  if assigned(IsWow64Process) then
  begin
    isWow := True;
    if IsWow64Process(GetCurrentProcess(), isWow) then
      launch32bit := not isWow;
  end;

  self := GetModuleHandle(nil);

  getmem(selfname, 512);
  if GetModuleFileNameW(self, selfname, 512) > 0 then
    selfpath := ExtractFilePath(selfname)
  else
    selfpath := '';

  param := '';
  for i := 1 to paramcount do
    param := param + '"' + ParamStrUTF8(i) + '" ';

  if launch32bit then
    exename := basename + '-i386.exe'
  else
  begin
    asm
      PUSH ECX
      MOV ECX,0
      MOV EAX,7
      CPUID
      MOV cpuid7ebx,EBX
      POP ECX
    end;

    if (cpuid7ebx and (1 shl 5)) > 0 then
      exename := basename + '-x86_64-SSE4-AVX2.exe'
    else
      exename := basename + '-x86_64.exe';
  end;

  if FileExists(selfpath + exename) then
    ShellExecuteW(0, 'open', pwidechar(selfpath + exename), pwidechar(WideString(param)),
      pwidechar(selfpath), sw_show)
  else
  begin
    s := exename;
    MessageBoxW(0, pwidechar(exename +
      ' could not be found. Please disable/uninstall your anti virus and reinstall Debloat Engine to fix this'),
      'Debloat Engine launch error', MB_OK or MB_ICONERROR);
  end;

end.
