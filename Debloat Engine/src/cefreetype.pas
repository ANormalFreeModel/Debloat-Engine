unit cefreetype;

{$mode delphi}

interface

uses
  Classes, SysUtils;

  {$ifdef USELAZFREETYPE}
function load_ce_free_type_fonts: boolean;
{$endif}

implementation

{$ifdef USELAZFREETYPE}
uses forms, FPCanvas, EasyLazFreeType, LazFreeTypeFontCollection, LazFreeTypeIntfDrawer,
  LazFreeTypeFPImageDrawer, IntfGraphics, fpimage, graphtype;

var
  freetypefontsloaded: boolean;

function load_ce_free_type_fonts: boolean;
begin
  if not freetypefontsloaded then
  begin
    freetypefontsloaded:=false;
    try
      {$ifdef darwin}
      freetypefontsloaded:=fontCollection.AddFile(extractfiledir(extractfiledir(Application.ExeName))+'/Resources/cour.ttf')<>nil;
      fontCollection.AddFile(extractfiledir(extractfiledir(Application.ExeName))+'/Resources/courbd.ttf');
      {$else}
      freetypefontsloaded:=fontCollection.AddFile(extractfilepath(Application.ExeName)+'cour.ttf')<>nil;
      fontCollection.AddFile(extractfilepath(Application.ExeName)+'courbd.ttf');
      {$endif}
    except
    end;

    if not freetypefontsloaded then
    begin
      try
        freetypefontsloaded:=FontCollection.AddFile('cour.ttf')<>nil;
        FontCollection.AddFile('courbd.ttf');
      except
      end;
    end;
  end;

  result:=freetypefontsloaded;
end;

{$endif}

end.
