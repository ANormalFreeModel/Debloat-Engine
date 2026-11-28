program cepack;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  Classes,
  SysUtils,
  libcepack;

begin
  writeln('CE File Packer v 1.0');
  try
    if ParamCount >= 3 then
    begin
      if ParamStr(1) = '-c' then
        cepackfile(ParamStr(2), ParamStr(3))
      else
      if ParamStr(1) = '-x' then
        ceunpackfile(ParamStr(2), ParamStr(3), False)
      else
      begin
        writeln('Parameter 1 is has to be -c (compress) or -x (extract)');
        exit;
      end;

    end;
    WriteLn('done');

  except
    on e: Exception do
      writeln(e.message);
  end;

end.
