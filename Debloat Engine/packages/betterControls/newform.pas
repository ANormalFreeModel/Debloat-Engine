unit newForm;

{$mode objfpc}{$H+}

interface

uses
  jwawindows, Windows, Classes, SysUtils, Forms, Controls, Messages, lmessages,
  Win32Extra, LCLClasses, LCLProc;

type
  t_new_form = class(TForm)
  private
  protected

  public
    constructor Create(TheOwner: TComponent); override;
    constructor CreateNew(AOwner: TComponent; Num: integer = 0); override;
  published
  end;

implementation

uses Graphics, Menus, Win32WSMenus, betterControls, DwmApi;

constructor t_new_form.Create(TheOwner: TComponent);
var
  ldark: dword;
begin
  inherited Create(TheOwner);

  if should_apps_use_dark_mode() then
  begin
    allow_dark_mode_for_window(handle, 1);

    color := $242424;
    if font.color = clDefault then
      font.color := colorset.FontColor;

    if InitDwmLibrary then
    begin
      ldark := 1;
      DwmSetWindowAttribute(handle, 19, @Ldark, sizeof(Ldark));
    end;
  end;
end;

constructor t_new_form.CreateNew(AOwner: TComponent; Num: integer = 0);
var
  ldark: dword;
begin
  inherited CreateNew(AOwner, num);
  if should_apps_use_dark_mode() then
  begin
    allow_dark_mode_for_window(handle, 1);

    color := $242424;
    font.color := colorset.FontColor;
    if InitDwmLibrary then
    begin
      ldark := 1;

      DwmSetWindowAttribute(handle, 20, @Ldark, sizeof(Ldark));
    end;
  end;
end;

end.
