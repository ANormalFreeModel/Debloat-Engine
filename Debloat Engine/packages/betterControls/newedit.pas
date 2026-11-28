unit newEdit;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls;

type
  t_new_edit = class(TEdit)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses betterControls;

procedure t_new_edit.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;

  if should_apps_use_dark_mode then
  begin
    if Parent <> nil then
    begin
      allow_dark_mode_for_window(handle, 1);
      SetWindowTheme(handle, 'CFD', nil);

      color := ColorSet.TextBackground;
    end;

  end;
end;

end.
