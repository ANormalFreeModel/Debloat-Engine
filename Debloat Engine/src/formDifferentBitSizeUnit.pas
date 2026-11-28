unit formDifferentBitSizeUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLType,
  {$endif}
  {$ifdef windows}
  Windows,
  {$endif}
  LCLIntf, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CEFuncProc, Menus, LResources, betterControls;

type
  tform_different_bit_size = class(TForm)
    Labelold: TLabel;
    label_new: TLabel;
    Button1: TButton;
    Label1: TLabel;
    Edit1: TEdit;
    PopupMenu1: TPopupMenu;
    ohno_youfoundme1: TMenuItem;
    procedure FormShow(Sender: TObject);
    procedure Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure Edit1KeyPress(Sender: TObject; var Key: char);
    procedure ohno_youfoundme1_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private

  public
    newbit: string;
    oldbit: string;
    delta: integer;
    change: boolean;
  end;

var
  form_different_bit_size: tform_different_bit_size;

implementation

uses globals;

resourcestring
  rs_the_last_time_you_scanned_the_number_of_bits_was_and_now_it_is_p =
    'The last time you scanned the number of bits was %s and now it is %s. Please tell me how and how much i must change the '
    + 'bit offset to scan successfully. (Left+right arrow keys move the bits)';
  rs_well_done_you_found_a_easter_egg = 'Well done, you found a easter egg!';

procedure tform_different_bit_size.FormShow(Sender: TObject);
var
  i: integer;
begin

  oldbit := '';
  for i := length(bitscan) - 1 downto 0 do
    oldbit := oldbit + IntToStr(bitscan[i]);

  delta := 0;

  labelold.Caption := oldbit;
  label_new.Caption := newbit;

  label_new.left := labelold.left + labelold.Width - label_new.Width;

  label1.Caption := Format(rs_the_last_time_you_scanned_the_number_of_bits_was_and_now_it_is_p,
    [IntToStr(length(oldbit)), IntToStr(length(newbit))]);

  setlength(bitscan, 0);

  i := GetFontData(font.reference.Handle).Height;
  Labelold.Font.Height := i;
  label_new.Font.Height := i;
end;

procedure tform_different_bit_size.Edit1KeyDown(Sender: TObject; var Key: word;
  Shift: TShiftState);
begin
  case key of
    vk_left: begin
      label_new.Left := label_new.left - label_new.Canvas.TextWidth('D');
      Inc(delta);
    end;

    vk_right: begin
      label_new.Left := label_new.left + label_new.Canvas.TextWidth('B');
      Dec(delta);
    end;
  end;
  key := 0;
end;

procedure tform_different_bit_size.Edit1KeyPress(Sender: TObject; var Key: char);
begin
  key := chr(0);
end;

procedure tform_different_bit_size.ohno_youfoundme1_click(Sender: TObject);
begin
  ShowMessage(rs_well_done_you_found_a_easter_egg);
end;

procedure tform_different_bit_size.Button1Click(Sender: TObject);
begin

  Close;
end;

procedure tform_different_bit_size.FormCreate(Sender: TObject);
begin
  change := False;
end;

initialization
  {$i formDifferentBitSizeUnit.lrs}

end.
