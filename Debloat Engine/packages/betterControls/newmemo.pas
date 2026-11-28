unit newMemo;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, StdCtrls, Controls, Messages, lmessages,
  Win32Extra, LCLClasses, LCLProc;

type
  t_new_memo = class(TMemo)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses Graphics, Menus, Win32WSMenus, betterControls;

procedure t_new_memo.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;

  if should_apps_use_dark_mode and (parent <> nil) then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(Handle, 'explorer', nil);

    if should_apps_use_dark_mode() then
    begin

      Color := colorset.TextBackground;
    end;

  end;
end;

end.
