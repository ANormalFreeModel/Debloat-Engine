unit formhotkeyunit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, ExtCtrls, LCLType, betterControls;

type

  t_form_hotkey = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Edit1: TEdit;
    Label1: TLabel;
    Panel1: TPanel;
    procedure Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure Button1Click(Sender: TObject);
  private
    lastkey: word;
    laststate: TShiftstate;
  public
    hotkeystring: string;
    modifier: dword;
    key: word;
  end;

var
  form_hotkey: t_form_hotkey;

implementation

resourcestring
  rs_ctrl = 'Ctrl';
  rs_alt = 'Alt';
  rs_shift = 'Shift';
  rs_backspace = 'Backspace';
  rs_tab = 'Tab';
  rs_clear = 'Clear';
  rs_enter = 'Enter';
  rs_pause = 'Pause';
  rs_caps_lock = 'Caps Lock';
  rs_esc = 'Esc';
  rs_space_bar = 'Space bar';
  rs_page_up = 'Page Up';
  rs_page_down = 'Page Down';
  rs_end = 'End';
  rs_home = 'Home';
  rs_left_arrow = 'Left Arrow';
  rs_up_arrow = 'Up Arrow';
  rs_right_arrow = 'Right Arrow';
  rs_down_arrow = 'Down Arrow';
  rs_select = 'Select';
  rs_print = 'Print';
  rs_execute = 'Execute';
  rs_print_screen = 'Print Screen';
  rs_insert = 'Insert';
  rsDelete = 'Delete';
  rsHelp = 'Help';
  rs_left_windows_key = 'Left Windows key';
  rs_right_windows_key = 'Right Windows key';
  rs_applications_key = 'Applications key';
  rs_numeric = 'numeric';
  rs_separator = 'Separator';
  rs_num_lock = 'Num Lock';
  rs_scroll_lock = 'Scroll Lock';

procedure t_form_hotkey.Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
var
  newstr: string;
begin
  lastkey := Key;
  laststate := Shift;

  newstr := '';
  if ssCtrl in Shift then newstr := rs_ctrl;
  if ssAlt in shift then if newstr = '' then newstr := rs_alt
    else
      newstr := newstr + '+' + rs_alt;
  if ssShift in Shift then if newstr = '' then newstr := rs_shift
    else
      newstr := newstr + '+' + rs_shift;

  if newstr <> '' then
    newstr := newstr + '+';

  case key of
    VK_OEM_PLUS: newstr := '=';
    VK_OEM_MINUS: newstr := '-';
    VK_OEM_PERIOD: newstr := '.';
    VK_OEM_COMMA: newstr := ',';
    VK_OEM_1: newstr := ';';
    VK_OEM_2: newstr := '/';
    VK_OEM_3: newstr := '`';
    VK_OEM_4: newstr := '[';
    VK_OEM_5: newstr := '\';
    VK_OEM_6: newstr := ']';
    VK_OEM_7: newstr := '''';
    VK_BACK: newstr := newstr + rs_backspace;
    VK_TAB: newstr := newstr + rs_tab;
    VK_CLEAR: newstr := newstr + rs_clear;
    VK_RETURN: newstr := newstr + rs_enter;
    VK_PAUSE: newstr := newstr + rs_pause;
    VK_CAPITAL: newstr := newstr + rs_caps_lock;
    VK_ESCAPE: newstr := newstr + rs_esc;
    VK_SPACE: newstr := newstr + rs_space_bar;
    VK_PRIOR: newstr := newstr + rs_page_up;
    VK_NEXT: newstr := newstr + rs_page_down;
    VK_END: newstr := newstr + rs_end;
    VK_HOME: newstr := newstr + rs_home;
    VK_LEFT: newstr := newstr + rs_left_arrow;
    VK_UP: newstr := newstr + rs_up_arrow;
    VK_RIGHT: newstr := newstr + rs_right_arrow;
    VK_DOWN: newstr := newstr + rs_down_arrow;
    VK_SELECT: newstr := newstr + rs_select;
    VK_PRINT: newstr := newstr + rs_print;
    VK_EXECUTE: newstr := newstr + rs_execute;
    VK_SNAPSHOT: newstr := newstr + rs_print_screen;
    VK_INSERT: newstr := newstr + rs_insert;
    VK_DELETE: newstr := newstr + rsDelete;
    VK_HELP: newstr := newstr + rsHelp;
    VK_LWIN: newstr := newstr + rs_left_windows_key;
    VK_RWIN: newstr := newstr + rs_right_windows_key;
    VK_APPS: newstr := newstr + rs_applications_key;
    VK_NUMPAD0: newstr := newstr + rs_numeric + ' 0';
    VK_NUMPAD1: newstr := newstr + rs_numeric + ' 1';
    VK_NUMPAD2: newstr := newstr + rs_numeric + ' 2';
    VK_NUMPAD3: newstr := newstr + rs_numeric + ' 3';
    VK_NUMPAD4: newstr := newstr + rs_numeric + ' 4';
    VK_NUMPAD5: newstr := newstr + rs_numeric + ' 5';
    VK_NUMPAD6: newstr := newstr + rs_numeric + ' 6';
    VK_NUMPAD7: newstr := newstr + rs_numeric + ' 7';
    VK_NUMPAD8: newstr := newstr + rs_numeric + ' 8';
    VK_NUMPAD9: newstr := newstr + rs_numeric + ' 9';
    VK_MULTIPLY: newstr := newstr + rs_numeric + ' *';
    VK_ADD: newstr := newstr + rs_numeric + ' +';
    VK_SEPARATOR: newstr := newstr + rs_numeric + ' ' + rs_separator;
    VK_SUBTRACT: newstr := newstr + rs_numeric + ' -';
    VK_DECIMAL: newstr := newstr + rs_numeric + ' .';
    VK_DIVIDE: newstr := newstr + rs_numeric + ' /';
    VK_F1: newstr := newstr + 'F1';
    VK_F2: newstr := newstr + 'F2';
    VK_F3: newstr := newstr + 'F3';
    VK_F4: newstr := newstr + 'F4';
    VK_F5: newstr := newstr + 'F5';
    VK_F6: newstr := newstr + 'F6';
    VK_F7: newstr := newstr + 'F7';
    VK_F8: newstr := newstr + 'F8';
    VK_F9: newstr := newstr + 'F9';
    VK_F10: newstr := newstr + 'F10';
    VK_F11: newstr := newstr + 'F11';
    VK_F12: newstr := newstr + 'F12';
    VK_F13: newstr := newstr + 'F13';
    VK_F14: newstr := newstr + 'F14';
    VK_F15: newstr := newstr + 'F15';
    VK_F16: newstr := newstr + 'F16';
    VK_F17: newstr := newstr + 'F17';
    VK_F18: newstr := newstr + 'F18';
    VK_F19: newstr := newstr + 'F19';
    VK_F20: newstr := newstr + 'F20';
    VK_F21: newstr := newstr + 'F21';
    VK_F22: newstr := newstr + 'F22';
    VK_F23: newstr := newstr + 'F23';
    VK_F24: newstr := newstr + 'F24';
    VK_NUMLOCK: newstr := newstr + rs_num_lock;
    VK_SCROLL: newstr := newstr + rs_scroll_lock;
    48..57: newstr := newstr + chr(key);
    65..90: newstr := newstr + chr(key);
    else
      newstr := newstr + '#' + IntToStr(key);
  end;

  edit1.Text := newstr;
end;

procedure t_form_hotkey.Button1Click(Sender: TObject);
begin
  key := lastkey;
  modifier := 0;
  if ssctrl in laststate then modifier := modifier or MOD_CONTROL;
  if ssAlt in LastState then modifier := modifier or MOD_ALT;
  if ssShift in LastState then modifier := modifier or MOD_Shift;

  hotkeystring := edit1.Text;
  modalresult := mrOk;
end;

initialization
  {$i formhotkeyunit.lrs}

end.
