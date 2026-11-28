unit RegionEx;
{$mode DELPHI}

interface

uses
  LCLIntf, StdCtrls, Classes, Controls, SysUtils, Dialogs, Graphics, LCLType;

type
  t_region_ex = class(TRegion)
  private
  public
    procedure AddPolygon(polygon: array of TPoint);
  published
  end;

implementation

procedure t_region_ex.AddPolygon(polygon: array of TPoint);
var
  lRGN: HRGN;
begin
  lRGN := CreatePolygonRgn(@polygon[0], length(polygon), WINDING);
  CombineRgn(Handle, Handle, lRGN, RGN_OR);
  DeleteObject(lRGN);
end;

end.
