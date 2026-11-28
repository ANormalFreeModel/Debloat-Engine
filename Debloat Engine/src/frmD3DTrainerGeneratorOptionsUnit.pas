unit frmD3DTrainerGeneratorOptionsUnit;

{$mode delphi}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, ExtCtrls, ExtDlgs, cefuncproc, commonTypeDefs, betterControls;

type

  tfrm_d3d_trainer_generator_options = class(TForm)
    btnClear: TButton;
    Button2: TButton;
    Button3: TButton;
    Button4: TButton;
    cb_allow_drag: TCheckBox;
    cb_has_checkbox: TCheckBox;
    cb_show_hotkeys: TCheckBox;
    cb_stretch: TCheckBox;
    cb_use_d3d_keys: TCheckBox;
    ColorDialog1: TColorDialog;
    edtd3dkeys: TEdit;
    edt_distance_between_lines: TEdit;
    edt_distance_from_border: TEdit;
    edt_distance_from_top: TEdit;
    font_dialog1: TFontDialog;
    img_checked: TImage;
    img_preview: TImage;
    img_unchecked: TImage;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    lbl_text_color: TLabel;
    open_picture_dialog1: TOpenPictureDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    pnl_position: TPanel;
    rb_bottom_left: TRadioButton;
    rb_bottom_right: TRadioButton;
    rb_center: TRadioButton;
    rb_top_left: TRadioButton;
    rb_top_right: TRadioButton;
    text_overlay_image: TImage;
    track_bar1: TTrackBar;
    procedure btnClearClick(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure Button4Click(Sender: TObject);
    procedure cb_stretch_change(Sender: TObject);
    procedure cb_use_d3d_keys_change(Sender: TObject);
    procedure edtd3dkeys_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    procedure updatefontexample;
  public
    d3dkeys: t_key_combo;

  end;

var
  frm_d3d_trainer_generator_options: tfrm_d3d_trainer_generator_options;

implementation

{$R *.lfm}

procedure tfrm_d3d_trainer_generator_options.FormCreate(Sender: TObject);
begin
  img_preview.Picture.Bitmap.Canvas.Brush.color := clWhite;
  img_preview.Picture.Bitmap.Width := img_preview.Width;
  img_preview.Picture.Bitmap.Height := img_preview.Height;
  img_preview.Picture.Bitmap.Canvas.Pixels[0, 0] := img_preview.Picture.Bitmap.Canvas.Pixels[0, 0];

  updatefontexample;
end;

procedure tfrm_d3d_trainer_generator_options.FormShow(Sender: TObject);
begin
  lbl_text_color.Font.Height := GetFontData(font.handle).Height;

  {$ifdef darwin}
  close
  {$endif}
end;

procedure tfrm_d3d_trainer_generator_options.Button4Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_d3d_trainer_generator_options.cb_stretch_change(Sender: TObject);
begin
  img_preview.stretch := cb_stretch.Checked;
end;

procedure tfrm_d3d_trainer_generator_options.cb_use_d3d_keys_change(Sender: TObject);
begin
  edtd3dkeys.Enabled := cb_use_d3d_keys.Checked;
  btnClear.Enabled := cb_use_d3d_keys.Checked;

end;

procedure tfrm_d3d_trainer_generator_options.edtd3dkeys_key_down(Sender: TObject;
  var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  if d3dkeys[4] = 0 then
  begin
    for i := 0 to 4 do
      if d3dkeys[i] = 0 then
      begin
        d3dkeys[i] := key;
        break;
      end else
      if d3dkeys[i] = key then break;
  end;

  edtd3dkeys.Text := convert_key_combo_to_string(d3dkeys);

  key := 0;
end;

procedure tfrm_d3d_trainer_generator_options.btnClearClick(Sender: TObject);
begin

  {$IFDEF windows}
  zeromemory(@d3dkeys,sizeof(t_key_combo));
  edtd3dkeys.Text:=convert_key_combo_to_string(d3dkeys);
  edtd3dkeys.SetFocus;
  {$ENDIF}
end;

procedure tfrm_d3d_trainer_generator_options.button2_click(Sender: TObject);
begin
  if open_picture_dialog1.Execute then
    img_preview.Picture.LoadFromFile(open_picture_dialog1.FileName);
end;

procedure tfrm_d3d_trainer_generator_options.updatefontexample;
begin
  text_overlay_image.Picture.Bitmap.Width := 0;
  text_overlay_image.Picture.Bitmap.Height := 0;

  text_overlay_image.Picture.Bitmap.TransparentColor := $010101;
  text_overlay_image.Picture.Bitmap.Transparent := True;
  text_overlay_image.Picture.Bitmap.Canvas.Brush.Color :=
    text_overlay_image.Picture.Bitmap.TransparentColor;
  text_overlay_image.Picture.Bitmap.Width := text_overlay_image.Width;
  text_overlay_image.Picture.Bitmap.Height := text_overlay_image.Height;
  text_overlay_image.Picture.Bitmap.Canvas.FillRect(0, 0, text_overlay_image.Picture.Bitmap.Width,
    text_overlay_image.Picture.Bitmap.Height);
  text_overlay_image.Picture.Bitmap.Canvas.font := lbl_text_color.font;
  text_overlay_image.Picture.Bitmap.Canvas.font.Quality := fqNonAntialiased;

  text_overlay_image.picture.Bitmap.Canvas.TextOut(0, 0, 'Example text');
end;

procedure tfrm_d3d_trainer_generator_options.Button3Click(Sender: TObject);
begin
  font_dialog1.font.Assign(lbl_text_color.Font);
  if font_dialog1.Execute then
  begin
    lbl_text_color.font.Assign(font_dialog1.font);
    lbl_text_color.font.Quality := fqNonAntialiased;
  end;

  updatefontexample;

end;

end.
