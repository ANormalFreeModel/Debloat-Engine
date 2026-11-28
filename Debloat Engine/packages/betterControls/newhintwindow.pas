unit newhintwindow;

{$mode delphi}

interface

uses
  Classes, SysUtils, Forms;

type
  t_new_hintwindow = class(THintWindow)
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

uses bettercontrols;

constructor t_new_hintwindow.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Color := clWindow;
  font.color := clWindowtext;
end;

end.
