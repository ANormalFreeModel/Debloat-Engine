unit newCheckGroup;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, ExtCtrls;

type
  t_new_check_group = class(TCheckGroup)
  private
  protected
    procedure ChildHandlesCreated; override;
  public
  end;

implementation

uses Windows, betterControls, newGroupBox;

procedure t_new_check_group.ChildHandlesCreated;
begin
  inherited ChildHandlesCreated;
  if should_apps_use_dark_mode() then
  begin

    if original_group_box_handler = 0 then
      original_group_box_handler :=
        SetWindowLongPtr(handle, GWLP_WNDPROC, UINT_PTR(@group_box_sub_class))
    else
      SetWindowLongPtr(handle, GWLP_WNDPROC, UINT_PTR(@group_box_sub_class));
  end;

end;

end.
