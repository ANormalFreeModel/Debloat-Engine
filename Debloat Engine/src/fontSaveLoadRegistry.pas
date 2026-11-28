unit fontSaveLoadRegistry;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, registry, Graphics, LazUTF8;

procedure save_font_to_registry(f: TFont; reg: TRegistry);
procedure load_font_from_registry(f: TFont; reg: TRegistry);

implementation

procedure save_font_to_registry(f: TFont; reg: TRegistry);
var
  fd: TFontData;
begin
  fd := GetFontData(f.handle);
  reg.WriteInteger('Height', fd.Height);
  reg.WriteInteger('Pitch', integer(fd.Pitch));
  reg.WriteInteger('Style', integer(fd.Style));
  reg.WriteInteger('CharSet', integer(fd.CharSet));
  reg.WriteInteger('Quality', integer(f.Quality));
  reg.WriteString('Name', UTF8ToWinCP(fd.Name));
  reg.WriteInteger('Orientation', fd.Orientation);
  reg.WriteInteger('Color', f.Color);
end;

procedure load_font_from_registry(f: TFont; reg: TRegistry);
var
  fd: TFontData;
  s: string;
  i: integer;
begin
  try
    f.Height := reg.ReadInteger('Height');
    s := WinCPToUTF8(reg.ReadString('Name'));
    f.Name := s;
    f.Color := reg.ReadInteger('Color');
    i := reg.ReadInteger('Pitch');
    fd.Pitch := TFontPitch(i);

    i := reg.ReadInteger('Style');
    fd.Style := TFontStylesBase(i);

    i := reg.ReadInteger('Quality');
    fd.Quality := TFontQuality(i);

    f.Pitch := fd.Pitch;
    f.style := fd.style;
    f.Quality := fd.Quality;

    f.CharSet := reg.ReadInteger('CharSet');
    f.Orientation := reg.ReadInteger('Orientation');
  except
  end;
end;

end.
