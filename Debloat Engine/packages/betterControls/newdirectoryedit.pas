unit newDirectoryEdit;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, EditBtn;

type
  t_new_directory_edit = class(TDirectoryEdit)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses betterControls;

procedure t_new_directory_edit.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode and (Parent <> nil) then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(handle, 'CFD', nil);

    color := ColorSet.TextBackground;
  end;
end;

end.
