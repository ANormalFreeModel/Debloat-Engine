unit newToggleBox;

{$mode objfpc}{$H+}

interface

uses
  Windows, UxTheme, Classes, SysUtils, StdCtrls;

type
  t_new_toggle_box = class(StdCtrls.TToggleBox)
  protected
    procedure ChildHandlesCreated; override;
  end;

implementation

uses betterControls;

procedure t_new_toggle_box.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode and (Parent <> nil) then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(handle, 'EXPLORER', nil);
  end;
end;

end.
