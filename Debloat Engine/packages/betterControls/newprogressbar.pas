unit newProgressBar;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, ComCtrls, CommCtrl, Controls, Messages, lmessages,
  Win32Extra, LCLClasses, LCLProc;

type
  t_new_progress_bar = class(TProgressBar)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses Graphics, Menus, Win32WSMenus, betterControls;

procedure t_new_progress_bar.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;

  if should_apps_use_dark_mode() then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(Handle, '', '');
    SendMessage(Handle, PBM_SETBARCOLOR, 0, $383838);
    SendMessage(Handle, PBM_SETBKCOLOR, 0, $999999);
  end;
end;

end.
