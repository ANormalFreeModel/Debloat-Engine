unit changelist;

{$mode delphi}

interface

uses
  {$IFNDEF STANDALONEHV}
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  {$ENDIF}
  Classes, SysUtils;

type
  TChangeList = class
  private
    last_address: ptrUint;
    list: array of record
      Value: string;
      last_change: dword;
      end;
    procedure SetValue(i: integer; Value: string);
    function GetValue(i: integer): string;
    function getLastChange(i: integer): dword;
  public
    procedure clear_last_change;
    procedure Clear;
    procedure Initialize(address: ptrUint; size: integer);
    property Values[index: integer]: string read getValue write setValue;
    property last_change[index: integer]: dword read getLastChange;
  end;

implementation

function TChangeList.getLastChange(i: integer): dword;
begin
  Result := list[i].last_change;
end;

procedure TChangeList.SetValue(i: integer; Value: string);
begin
  if (list[i].Value <> '') and (list[i].Value <> Value) then
    list[i].last_change := Gettickcount;

  list[i].Value := Value;
end;

function TChangeList.GetValue(i: integer): string;
begin
  Result := list[i].Value;
end;

procedure TChangeList.clear_last_change;
var
  i: integer;
begin
  for i := 0 to length(list) - 1 do
    list[i].last_change := 0;
end;

procedure TChangeList.Clear;
var
  i: integer;
begin
  for i := 0 to length(list) - 1 do
  begin
    list[i].Value := '';
    list[i].last_change := 0;
  end;
end;

procedure TChangeList.Initialize(address: ptrUint; size: integer);
var
  i: integer;
begin
  if size > 0 then
  begin
    if (address <> last_address) or (length(list) <> size) then
    begin
      last_address := address;
      setlength(list, size);
      Clear;
    end;
  end;

end;

end.
