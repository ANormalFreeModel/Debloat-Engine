unit newColorBox;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, StdCtrls, Controls, Messages, lmessages,
  Win32Extra, LCLClasses, LCLProc, colorbox;

type
  t_new_color_box = class(TColorBox)
  private
    creating_brush: boolean;
  protected
    procedure CreateBrush; override;
  public
  end;

implementation

uses Graphics, Menus, Win32WSMenus, betterControls, newComboBox;

procedure t_new_color_box.CreateBrush;
var
  cbi: TComboBoxINFO;
begin
  if should_apps_use_dark_mode() then
  begin
    if creating_brush then
    begin
      inherited createbrush;
      exit;
    end;

    creating_brush := True;
    cbi.cbSize := sizeof(cbi);
    if GetComboBoxInfo(handle, @cbi) then
    begin

      allow_dark_mode_for_window(cbi.hwndCombo, 1);
      allow_dark_mode_for_window(cbi.hwndItem, 1);
      allow_dark_mode_for_window(cbi.hwndList, 1);

      SetWindowTheme(cbi.hwndCombo, 'cfd', nil);
      SetWindowTheme(cbi.hwndItem, 'cfd', nil);
      SetWindowTheme(cbi.hwndList, 'explorer', nil);

      if original_combobox_list_handler = 0 then
        original_combobox_list_handler :=
          SetWindowLongPtr(cbi.hwndCombo, GWLP_WNDPROC, UINT_PTR(@combobox_list_sub_class))
      else
        SetWindowLongPtr(cbi.hwndCombo, GWLP_WNDPROC, UINT_PTR(@combobox_list_sub_class));

    end;

    inherited CreateBrush;

    brush.color := ColorSet.edit_background;
    font.color := colorset.FontColor;

    if combo_boxdefault_brush = nil then
    begin
      combo_boxdefault_brush := TBrush.Create;
      combo_boxdefault_brush.Assign(brush);
    end;

    creating_brush := False;
  end
  else
    inherited createbrush;
end;

end.
