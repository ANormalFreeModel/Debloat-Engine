unit libcepack;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils;

procedure cepackfile(Source, destination: string);
procedure ceunpackfile(Source, destination: string; askpermission: boolean);

implementation

uses zstream, Dialogs{$ifndef cepackexe}, Controls{$endif};

{$ifndef cepackexe}
resourcestring
  askpermission = 'Extract %s to %s?';

function ask_permission_to_unpack(Source, destination: string): boolean;
begin
  Result := False;
  if MainThreadID = MainThreadID then
    Result := MessageDlg(format(askpermission, [ExtractFileName(Source),
      ExtractFileName(destination)]), mtWarning, [mbYes, mbNo], 0) = mrYes;
end;
{$endif}

procedure cepackfile(Source, destination: string);
var
  m: tmemorystream = nil;
  s: string;
  o: tmemorystream = nil;
  oz: Tcompressionstream = nil;
begin
  m := TMemoryStream.Create;
  m.LoadFromFile(Source);
  try
    o := tmemorystream.Create;
    s := 'CEPACK';
    o.WriteBuffer(s[1], length(s));
    o.WriteDWord(m.size);
    oz := Tcompressionstream.Create(clmax, o, True);
    oz.CopyFrom(m, 0);
    oz.flush;

    o.SaveToFile(destination);
  finally
    if oz <> nil then
      FreeAndNil(oz);

    if o <> nil then
      FreeAndNil(o);

    if m <> nil then
      FreeAndNil(m);
  end;
end;

procedure ceunpackfile(Source, destination: string; askpermission: boolean);
var
  i: tmemorystream = nil;
  iz: Tdecompressionstream = nil;

  o: tmemorystream = nil;
  header: pchar = nil;
  size: dword;
begin
  {$ifndef cepackexe}
  if askpermission then
  begin
    if not ask_permission_to_unpack(Source, destination) then
      raise Exception.Create('Permission denied');
  end;
  {$endif}

  i := TMemoryStream.Create;
  try
    i.LoadFromFile(Source);

    header := nil;
    getmem(header, 7);
    i.position := 0;
    i.ReadBuffer(header^, 6);
    header[6] := #0;
    if header = 'CEPACK' then
    begin
      size := i.ReadDWord;
      iz := Tdecompressionstream.Create(i, True);

      o := tmemorystream.Create;
      o.CopyFrom(iz, size);
      o.SaveToFile(destination);
      FreeAndNil(o);
    end
    else
      raise Exception.Create('invalid inputfile (wrong header)');

  finally
    if iz <> nil then
      FreeAndNil(iz);

    if header <> nil then
      freememandnil(header);

    if o <> nil then
      FreeAndNil(o);

    if i <> nil then
      FreeAndNil(i);
  end;
end;

end.
