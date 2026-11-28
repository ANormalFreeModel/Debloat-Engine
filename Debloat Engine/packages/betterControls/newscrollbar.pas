unit newScrollBar;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls;

type
  t_new_scroll_bar = class(TScrollBar)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses betterControls;

procedure t_new_scroll_bar.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode and (Parent <> nil) then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(handle, 'Explorer', nil);
  end;
end;

end.
