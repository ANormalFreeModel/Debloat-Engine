unit newScrollBox;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, Forms;

type
  t_new_scroll_box = class(TScrollBox)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses betterControls;

procedure t_new_scroll_box.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode and (Parent <> nil) then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(handle, 'Explorer', nil);
  end;
end;

end.
