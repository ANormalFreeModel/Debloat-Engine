unit frmHotkeyExUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, cefuncproc, commonTypeDefs, betterControls;

type

  tfrm_hotkey_ex = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    edt_hotkey: TEdit;
    Label1: TLabel;
    Panel1: TPanel;
    procedure Button3Click(Sender: TObject);
    procedure edt_hotkey_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
  private
  public
    newhotkey: t_key_combo;
  end;

implementation

{$R *.lfm}

procedure tfrm_hotkey_ex.edt_hotkey_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  if newhotkey[4] = 0 then
  begin
    for i := 0 to 4 do
      if newhotkey[i] = 0 then
      begin
        newhotkey[i] := key;
        break;
      end else
      if newhotkey[i] = key then break;
  end;

  edt_hotkey.Text := convert_key_combo_to_string(newhotkey);
end;

procedure tfrm_hotkey_ex.Button3Click(Sender: TObject);
begin
  ZeroMemory(@newhotkey, sizeof(newhotkey));
  edt_hotkey.Text := convert_key_combo_to_string(newhotkey);
end;

end.
