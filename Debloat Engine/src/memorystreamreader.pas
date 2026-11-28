unit MemoryStreamReader;

{$mode delphi}

interface

uses
  Classes, SysUtils;

type
  t_memory_stream_reader = class(TCustomMemoryStream)
  private
  protected
  public
    constructor Create(ms: TCustomMemoryStream);
  end;

implementation

constructor t_memory_stream_reader.Create(ms: TCustomMemoryStream);
begin
  inherited Create;
  SetPointer(ms.Memory, ms.size);
end;

end.
