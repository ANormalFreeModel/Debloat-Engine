unit ceregistry;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macPort,
  {$endif}
  Classes, SysUtils, registry;

type
  tce_reg = class
  private
    reg: TRegistry;
    openedregistry: boolean;
    needsforce: boolean;
    triedforce: boolean;
    lastforce: qword;
    function getRegistry(force: boolean): boolean;
  public
    procedure writeBool(registry_value_name: string; Value: boolean);
    function readBool(registry_value_name: string; def: boolean = False): boolean;
    procedure writeInteger(registry_value_name: string; Value: integer);
    function readInteger(registry_value_name: string; def: integer = 0): integer;
    procedure writeString(registry_value_name: string; Value: string);
    function readString(registry_value_name: string; def: string = ''): string;
    procedure writeStrings(registry_value_name: string; sl: TStrings);
    procedure readStrings(registry_value_name: string; sl: TStrings);

  end;

var
  cereg: tce_reg;

implementation

uses mainunit2;

function tce_reg.getRegistry(force: boolean): boolean;
begin
  {$ifdef darwin}

  if reg<>nil then
    reg.OpenKey('\Software\'+strDebloatEngine+'\', false);

  {$endif}

  if not openedregistry then
  begin
    if triedforce and (gettickcount64 < lastforce + 2000) then exit(False);
    if needsforce and (not force) then exit(False);

    if reg = nil then
      reg := tregistry.Create;

    openedregistry := reg.OpenKey('\Software\' + strDebloatEngine + '\', force);

    if (not openedregistry) then
    begin
      if force then
      begin
        triedforce := True;
        lastforce := gettickcount64;
      end
      else
        needsforce := True;
    end;

    {$ifdef darwin}
    macPortFixRegPath;
    {$endif}
  end;

  Result := openedregistry;
end;

procedure tce_reg.writeStrings(registry_value_name: string; sl: TStrings);
begin
  if getregistry(True) then
  begin
    try
      reg.WriteStringList(registry_value_name, sl);
    except
    end;
  end;
end;

procedure tce_reg.readStrings(registry_value_name: string; sl: TStrings);
begin
  sl.Clear;

  if getregistry(False) and (reg.ValueExists(registry_value_name)) then
  begin
    try
      reg.ReadStringList(registry_value_name, sl);
    except
    end;
  end;
end;

function tce_reg.readBool(registry_value_name: string; def: boolean = False): boolean;
begin
  Result := def;
  if getregistry(False) and (reg.ValueExists(registry_value_name)) then
  begin
    try
      Result := reg.ReadBool(registry_value_name);
    except
    end;
  end;
end;

procedure tce_reg.writeBool(registry_value_name: string; Value: boolean);
begin
  if getregistry(True) then
  begin
    try
      reg.WriteBool(registry_value_name, Value);
    except
    end;
  end;
end;

function tce_reg.readInteger(registry_value_name: string; def: integer = 0): integer;
begin
  Result := def;
  if getregistry(False) and (reg.ValueExists(registry_value_name)) then
    Result := reg.ReadInteger(registry_value_name);
end;

procedure tce_reg.writeInteger(registry_value_name: string; Value: integer);
begin
  if getregistry(True) then
    reg.WriteInteger(registry_value_name, Value);
end;

function tce_reg.readString(registry_value_name: string; def: string = ''): string;
begin
  Result := def;
  if getregistry(False) and (reg.ValueExists(registry_value_name)) then
    Result := reg.ReadString(registry_value_name);
end;

procedure tce_reg.writeString(registry_value_name: string; Value: string);
begin
  if getregistry(True) then
    reg.WriteString(registry_value_name, Value);
end;

initialization
  cereg := tce_reg.Create;

end.
