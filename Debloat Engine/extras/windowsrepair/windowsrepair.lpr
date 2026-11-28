program windowsrepair;

{$R *.res}

uses
  Windows,
  registry,
  Classes;

  procedure deleteKey(k: string);
  var
    l: TStringList;
    r: tregistry;
    i: integer;
  begin

    r := tregistry.Create;
    try
      r.RootKey := HKEY_LOCAL_MACHINE;
      if r.openkey(k, False) then
      begin
        l := TStringList.Create;
        r.GetKeyNames(l);
        for i := 0 to l.Count - 1 do
          deletekey(k + '\' + l[i]);

        l.Clear;

        r.GetValueNames(l);
        for i := 0 to l.Count - 1 do
          r.DeleteValue(l[i]);
        l.Free;
      end;

    finally
      r.Free;
    end;

  end;

var
  reg: TRegistry;

begin
  deleteKey('\Software\Wow6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\Debloat Engine.exe');
  deleteKey('\Software\Wow6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\debloatengine-i386.exe');
  deleteKey('\Software\Wow6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\debloatengine-x86_64.exe');

  deleteKey('\Software\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\Debloat Engine.exe');
  deleteKey('\Software\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\debloatengine-i386.exe');
  deleteKey('\Software\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\debloatengine-x86_64.exe');

  reg := Tregistry.Create;
  try
    reg.RootKey := HKEY_LOCAL_MACHINE;
    if reg.OpenKey(
      '\Software\Wow6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options',
      False) then
    begin
      reg.deletekey('Debloat Engine.exe');
      reg.deletekey('debloatengine-i386.exe');
      reg.deletekey('debloatengine-x86_64.exe');
    end;

    if reg.OpenKey('\Software\Microsoft\Windows NT\CurrentVersion\Image File Execution Options',
      False) then
    begin
      reg.deletekey('Debloat Engine.exe');
      reg.deletekey('debloatengine-i386.exe');
      reg.deletekey('debloatengine-x86_64.exe');
    end;
  finally
    reg.Free;
  end;

  if (ParamCount = 0) or (ParamStr(1) <> '/s') then
    messagebox(0, 'Your windows install should be repaired. Try running Debloat Engine now',
      'Windows Repair (CE)', 0);
end.
