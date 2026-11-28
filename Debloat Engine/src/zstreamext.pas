unit zstreamext;

{$mode delphi}

interface

uses
  Classes, SysUtils, zstream;

type
  t_compressionstream_with_position_support = class(Tcompressionstream)
  private
  public
    function Seek(const Offset: int64; Origin: TSeekOrigin): int64; override;
  end;

implementation

resourcestring
  rs_a_seek_was_done_for_another_purpose =
    'A seek was done for another purpose than getting the position';

function t_compressionstream_with_position_support.Seek(const Offset: int64;
  Origin: TSeekOrigin): int64;
begin
  if (origin = soCurrent) and (offset = 0) then
    Result := raw_written
  else
    raise Exception.Create(rs_a_seek_was_done_for_another_purpose);
end;

end.
