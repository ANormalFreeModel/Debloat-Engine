unit tracerIgnore;

{$mode delphi}

interface

uses
  Classes, SysUtils, symbolhandler, symbolhandlerstructs, cefuncproc, globals;

type
  t_tracer_ignore = class
  private
    ignoredtracerregions: array of record
      start: ptruint;
      stop: ptruint;
      end;
  public
    function in_ignored_module_range(address: ptruint): boolean;
    procedure load_ignored_modules;
  end;

var
  ignored_module_list_handler: t_tracer_ignore;

implementation

procedure t_tracer_ignore.load_ignored_modules;
var
  s: string;
  i, j: integer;
  donottrace: TStringList;
  mi: tmoduleinfo;
begin

  setlength(ignoredtracerregions, 0);

  s := debloat_engine_dir + 'donottrace.txt';
  if FileExists(s) then
  begin
    donottrace := TStringList.Create;

    try
      donottrace.LoadFromFile(s
        {$if FPC_FULLVERSION>=030200}
        , True
        {$endif}
        );

      i := 0;
      while i < donottrace.Count do
      begin
        j := pos('#', donottrace[i]);
        if j > 0 then
          donottrace[i] := trim(copy(donottrace[i], 1, j - 1));

        donottrace[i] := lowercase(donottrace[i]);

        if donottrace[i] = '' then
          donottrace.Delete(i)
        else
        begin
          if symhandler.getmodulebyname(donottrace[i], mi) then
          begin

            setlength(ignoredtracerregions, length(ignoredtracerregions) + 1);
            ignoredtracerregions[length(ignoredtracerregions) - 1].start := mi.baseaddress;
            ignoredtracerregions[length(ignoredtracerregions) - 1].stop := mi.baseaddress + mi.basesize;
          end;
          Inc(i);
        end;
      end;
    except

    end;
  end;

end;

function t_tracer_ignore.in_ignored_module_range(address: ptruint): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to length(ignoredtracerregions) - 1 do
    if InRangeX(address, ignoredtracerregions[i].start, ignoredtracerregions[i].stop) then
      exit(True);
end;

initialization
  ignored_module_list_handler := t_tracer_ignore.Create;

end.
