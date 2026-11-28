unit newTreeView;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Controls, StdCtrls, ComCtrls, CommCtrl;

type
  t_new_tree_view = class(TTreeView)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses betterControls, Graphics;

procedure t_new_tree_view.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;

  if should_apps_use_dark_mode and (parent <> nil) then
  begin
    ToolTips := False;
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(Handle, 'explorer', nil);

    font.color := ColorSet.FontColor;
    color := ColorSet.TextBackground;

    TreeLineColor := colorset.button_border_color;

    options := options - [tvoThemedDraw];

  end;
end;

end.
