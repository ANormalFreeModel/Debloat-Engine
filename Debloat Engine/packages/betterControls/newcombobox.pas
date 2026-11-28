unit newComboBox;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, StdCtrls, Controls, Messages, lmessages,
  Win32Extra, LCLClasses, LCLProc, Graphics;

type
  t_new_combo_box = class(TComboBox)
  private
    creating_brush: boolean;
  protected
    procedure SetStyle(Val: TComboBoxStyle); override;
    procedure CreateBrush; override;
  public
  end;

var
  original_combobox_list_handler: ptruint;
  combo_boxdefault_brush: TBrush;

function combobox_list_sub_class(wnd: HWND; msg: UINT; _wparam: WPARAM;
  _lparam: LPARAM): LRESULT; stdcall;

implementation

uses Menus, Win32WSMenus, betterControls;

function combobox_list_sub_class(wnd: HWND; msg: UINT; _wparam: WPARAM;
  _lparam: LPARAM): LRESULT; stdcall;
begin
  if msg = WM_CTLCOLORLISTBOX then
  begin
    SetTextColor(_wparam, ColorSet.FontColor);
    exit(combo_boxdefault_brush.handle);
  end;

  Result := CallWindowProc(WNDPROC(original_combobox_list_handler), wnd, msg, _wparam, _lparam);
end;

procedure t_new_combo_box.SetStyle(Val: TComboBoxStyle);
var
  cbi: TCOMBOBOXINFO;
begin
  inherited SetStyle(val);

  if should_apps_use_dark_mode then
  begin
    if BrushCreated then
    begin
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
    end;
  end;
end;

procedure t_new_combo_box.CreateBrush;
var
  cbi: TCOMBOBOXINFO;
begin
  if should_apps_use_dark_mode then
  begin
    if creating_brush then
      exit;

    inherited CreateBrush;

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
