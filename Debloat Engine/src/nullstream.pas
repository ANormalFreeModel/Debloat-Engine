unit NullStream;

{$mode delphi}

interface

uses
  Classes, SysUtils;

type
  TNullStream = class(TStream)
  private
  public
    function Write(const Buffer; Count: longint): longint; override;
  end;

implementation

function TNullStream.Write(const Buffer; Count: longint): longint;
begin
  Result := Count;
end;

end.
