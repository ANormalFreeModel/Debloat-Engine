unit main;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils, zstream;

procedure launch;

implementation

function delete_folder(dir: string): boolean;
var
  DirInfo: TSearchRec;
  r: integer;
begin
  ZeroMemory(@DirInfo, sizeof(TSearchRec));
  Result := True;

  while dir[length(dir)] = pathdelim do
    dir := copy(dir, 1, length(dir) - 1);

  r := FindFirst(dir + pathdelim + '*.*', FaAnyfile, DirInfo);
  while (r = 0) do
  begin
    if (DirInfo.Attr and FaVolumeId <> FaVolumeID) then
    begin
      if ((DirInfo.Attr and FaDirectory) <> FaDirectory) then
        Result := DeleteFile(dir + pathdelim + DirInfo.Name)
      else
      begin
        if (DirInfo.Name <> '.') and (DirInfo.Name <> '..') then
          delete_folder(dir + pathdelim + DirInfo.Name);
      end;
    end;
    r := FindNext(DirInfo);
  end;
  FindClose(DirInfo);

  if Result then
    Result := RemoveDir(dir);
end;

procedure launch;
var
  launchdir: string;
  archivename: string;

  s: TFileStream;

  z: Tdecompressionstream;
  size: dword;

  temp: pchar;
  outfile: Tfilestream;

  filelist: TStringList;

  ceexe: string;

  startupinfo: TSTARTUPINFO;
  ProcessInformation: TPROCESSINFORMATION;
  filename, folder: string;
  selfpath: string;

  secondaryparams: string;
  i: integer;

  filenumber: integer;
  filecount: integer;
begin
  selfpath := ExtractFilePath(GetModuleName(0));
  size := 0;
  filecount := 0;
  filenumber := 0;

  launchdir := selfpath + 'extracted\';
  CreateDir(launchdir);
  archivename := selfpath + 'CET_Archive.dat';

  filelist := TStringList.Create;

  if FileExists(archivename) then
  begin
    if Paramcount = 0 then
      secondaryparams := ''
    else
    begin
      secondaryparams := ' ';
      for i := 1 to Paramcount do
        secondaryparams := secondaryparams + '"' + ParamStr(i) + '"';

    end;

    s := TFileStream.Create(archivename, fmOpenRead);
    s.ReadBuffer(filecount, sizeof(filecount));

    z := Tdecompressionstream.Create(s, True);

    while filenumber < filecount do
    begin

      z.Read(size, sizeof(size));
      getmem(temp, size + 1);
      z.Read(temp^, size);
      temp[size] := #0;

      filename := temp;
      freemem(temp);

      z.Read(size, sizeof(size));
      getmem(temp, size + 1);
      z.Read(temp^, size);
      temp[size] := #0;

      folder := temp;
      freemem(temp);

      if folder <> '' then
      begin
        ForceDirectories(launchdir + folder);
        if folder[length(folder)] <> pathdelim then
          folder := folder + pathdelim;
      end;

      if filename = 'debloatengine-i386.exe' then
        filename := ExtractFileName(GetModuleName(0));

      if filename = 'debloatengine-x86_64.exe' then
        filename := ExtractFileName(GetModuleName(0));

      if filename = 'debloatengine-i386.exe.sig' then
        filename := ExtractFileName(GetModuleName(0)) + '.sig';

      if filename = 'debloatengine-x86_64.exe.sig' then
        filename := ExtractFileName(GetModuleName(0)) + '.sig';

      filelist.add(launchdir + filename);
      {$ifndef release}
      deletefile(launchdir + filename);
      {$endif}
      outfile := tfilestream.Create(launchdir + folder + filename, fmCreate);

      size := 0;
      z.Read(size, sizeof(size));

      outfile.CopyFrom(z, size);
      outfile.Free;

      Inc(filenumber);
    end;

    z.Free;
    s.Free;

    ceexe := launchdir + ExtractFileName(GetModuleName(0));

    if FileExists(launchdir + 'CET_TRAINER.CETRAINER') then
    begin
      ZeroMemory(@StartupInfo, sizeof(StartupInfo));
      ZeroMemory(@ProcessInformation, sizeof(ProcessInformation));
      StartupInfo.cb := sizeof(StartupInfo);

      if (CreateProcess(nil, PChar(ceexe + ' "' + launchdir + 'CET_TRAINER.CETRAINER"' + secondaryparams),
        nil, nil, False, 0, nil, PChar(launchdir), StartupInfo, ProcessInformation)) then
      begin
        WaitForSingleObject(ProcessInformation.hProcess, INFINITE);
        sleep(2000);
      end;
    end;

  end;

  while not delete_folder(launchdir) do
    sleep(10000);
end;

end.
