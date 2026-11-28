unit newCheckListBox;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, CheckLst, Controls, Messages, lmessages,
  Win32Extra, LCLClasses, LCLProc;

type
  t_new_check_list_box = class(TCheckListbox)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses Graphics, Menus, Win32WSMenus, betterControls;

procedure t_new_check_list_box.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;

  if should_apps_use_dark_mode() then
  begin
    allow_dark_mode_for_window(handle, 1);
    SetWindowTheme(Handle, 'explorer', nil);

    Color := colorset.TextBackground;
  end;
end;

end.
