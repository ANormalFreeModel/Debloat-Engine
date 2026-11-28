unit addressedit;

{$mode delphi}

interface

uses
  Classes, SysUtils, StdCtrls, Graphics, betterControls;

type
  t_address_edit = class(TEdit)
  private
    finvalid_address: boolean;
    finvalidcolor: Tcolor;
    f_valid_color: TColor;
    function getAddress: ptruint;
  protected
    procedure Change; override;
  public
    property invalid_address: boolean read finvalid_address;
    property address: ptruint read getAddress;
    constructor Create(AOwner: TComponent); override;
  published
    property invalid_color: Tcolor read fInvalidColor write fInvalidColor;
    property valid_color: TColor read f_valid_color write f_valid_color;
  end;

implementation

uses symbolhandler, newkernelhandler, ProcessHandlerUnit{$ifdef darwin},macport{$endif};

function t_address_edit.getAddress: ptruint;
var
  a: ptruint;
  b: byte;
  br: ptruint;
begin
  a := symhandler.get_address_from_name(Text, False, finvalid_address);
  if not finvalid_address then
  begin
    Result := a;
    finvalid_address := not readprocessmemory(processhandle, pointer(a), @b, 1, br);
  end
  else
    Result := 0;

  if finvalid_address then
    Font.Color := invalid_color
  else
    Font.Color := f_valid_color;

end;

procedure t_address_edit.change;
begin

  getAddress;

  inherited change;
end;

constructor t_address_edit.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  fInvalidColor := clRed;
  f_valid_color := clWindowtext;
end;

end.
