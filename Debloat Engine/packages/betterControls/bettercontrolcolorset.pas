unit bettercontrolColorSet;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics;

type
  t_better_control_color_set = record
    button_face_color_default: TColor;
    button_face_color_hover: TColor;
    button_face_color_down: TColor;
    button_face_color_disabled: TColor;
    button_border_color: TColor;
    button_border_color_hover: TColor;
    button_inactive_border_color: TColor;
    FontColor: TColor;
    TextBackground: TColor;
    edit_background: TColor;
    inactive_font_color: TColor;
    checkbox_fill_color: TColor;
    inactive_checkbox_fill_color: TColor;
    checkbox_check_mark_color: TColor;
    inactive_checkbox_check_mark_color: TColor;

  end;

implementation

end.
