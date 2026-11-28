unit First;

{$mode objfpc}{$H+}

interface

{$ifdef windows}
uses
  betterDLLSearchPath, Classes, SysUtils;
{$endif}

implementation

{$ifdef windows}
uses windows, registry, Win32Int;

procedure set_dpi_aware;
type
  PROCESS_DPI_AWARENESS=(PROCESS_DPI_UNAWARE=0, PROCESS_SYSTEM_DPI_AWARE=1, PROCESS_PER_MONITOR_DPI_AWARE=2);

var
  set_process_dpi_awareness:function(value: PROCESS_DPI_AWARENESS):HRESULT; stdcall;
  set_process_dpi_aware:function: BOOL; stdcall;
  l: HModule;
begin

  l:=LoadLibrary('Shcore.dll');
  if l<>0 then
  begin
    farproc(set_process_dpi_awareness):=GetProcAddress(l,'SetProcessDpiAwareness');

    if assigned(set_process_dpi_awareness) then
    begin

      set_process_dpi_awareness(PROCESS_SYSTEM_DPI_AWARE);
      exit;
    end;
  end;

  l:=LoadLibrary('user32.dll');
  if l<>0 then
  begin

    farproc(set_process_dpi_aware):=GetProcAddress(l,'SetProcessDPIAware');
    if assigned(set_process_dpi_aware) then
      set_process_dpi_aware;
  end;

  OutputDebugString('p3');
end;

var
  i: integer;

  r: TRegistry;
  hassetdpiaware: boolean;
initialization

  hassetdpiaware:=false;

  for i:=1 to Paramcount do
  begin
    if ParamStr(i)='DPIAWARE' then
    begin
      set_dpi_aware;
      hassetdpiaware:=true;
    end;

  end;

  if not hassetdpiaware then
  begin

    r := TRegistry.Create;
    r.RootKey := HKEY_CURRENT_USER;

    if r.OpenKey('\Software\'+{$ifdef altname}'Runtime Modifier'{$else}'Debloat Engine'{$endif},false) then
    begin
      if (not r.ValueExists('DPI Aware')) or r.ReadBool('DPI Aware') then
        set_dpi_aware;
    end
    else
    begin

      if r.OpenKey('\Software\'+{$ifdef altname}'Runtime Modifier'{$else}'Debloat Engine'{$endif},true) then
      begin

        set_dpi_aware;
        r.WriteBool('DPI Aware', true);
      end;
    end;

    r.free;
    r:=nil;
  end;
{$endif}

end.
