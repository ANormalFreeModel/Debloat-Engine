unit circularBuffer;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}macport,{$endif}
  {$ifdef windows}windows,{$endif}
  LCLIntf, syncobjs, Classes, SysUtils;

type
  t_circular_object_buffer = class
  private
    buffer: array of TObject;
    ReadIndex: integer;
    write_index: integer;
    max_timeout: integer;
    hasData: Tevent;
    has_space: TEvent;
    function getCount: integer;
  public
    function Write(o: TObject): boolean;
    function Read: TObject;
    constructor Create(InitialSize, max_timeout: integer);
    destructor Destroy; override;
    property Count: integer read getCount;
  end;

implementation

constructor t_circular_object_buffer.Create(InitialSize, max_timeout: integer);
begin
  setlength(buffer, initialsize);
  ReadIndex := 0;
  write_index := 0;
  HasData := Tevent.Create(nil, False, False, '');
  has_space := Tevent.Create(nil, False, True, '');
  self.max_timeout := max_timeout;
end;

destructor t_circular_object_buffer.Destroy;
begin
  setlength(buffer, 0);
  if HasData <> nil then
    HasData.Free;

  if has_space <> nil then
    has_space.Free;
end;

function t_circular_object_buffer.getCount: integer;
begin
  if ReadIndex = write_index then
    Result := 0
  else
  if ReadIndex < write_index then
    Result := write_index - ReadIndex
  else
    Result := (length(buffer) - ReadIndex) + write_index;
end;

function t_circular_object_buffer.Write(o: TObject): boolean;
var
  nextwriteindex: integer;
begin
  Result := False;
  nextwriteindex := (write_index + 1) mod length(buffer);
  if (nextwriteindex = ReadIndex) then
  begin

    sleep(5000);
    if (has_space.WaitFor(max_timeout) <> wrsignaled) then exit;
  end;

  buffer[write_index] := o;
  write_index := nextwriteindex;
  HasData.SetEvent;

  Result := True;
end;

function t_circular_object_buffer.Read: TObject;
begin
  Result := nil;
  if (readindex = write_index) and (hasdata.WaitFor(max_timeout) <> wrSignaled) then exit;

  Result := Buffer[ReadIndex];
  ReadIndex := (readindex + 1) mod length(buffer);

  has_space.SetEvent;
end;

end.
