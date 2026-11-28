unit frmSaveSnapshotsUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Math, LuaCanvas, FPImage, FPCanvas, FPImgCanv, FPReadPNG, FPWritePNG
  , LazFileUtils
  , betterControls;

resourcestring
  rs_ss_are_you_sure_you_wish_to_throw_away_these_snapshots =
    'Are you sure you wish to throw away these snapshots?';

type

  tfrm_save_snapshots = class(TForm)
    btnSave: TButton;
    btn_done: TButton;
    btn_combined_select: TButton;
    Label1: TLabel;
    lbl_deselect_all: TLabel;
    lbl_select_all: TLabel;
    PaintBox1: TPaintBox;
    Panel1: TPanel;
    Panel2: TPanel;
    SaveDialog1: TSaveDialog;
    scroll_bar1: TScrollBar;
    procedure btn_cancel_click(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
    procedure btn_done_click(Sender: TObject);
    procedure btn_combined_select_click(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lbl_deselect_all_click(Sender: TObject);
    procedure lbl_select_all_click(Sender: TObject);
    procedure PaintBox1MouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure PaintBox1Paint(Sender: TObject);
    procedure paint_box1_resize(Sender: TObject);
    procedure panel2_resize(Sender: TObject);
    procedure scroll_bar1_change(Sender: TObject);
  private
    snapshots: array of record
      filename: string;
      pic: TBitmap;
      selected: boolean;
      xpos: integer;
      Width: integer;
      end;
    fsaved: TStringList;

    loaded: integer;
    procedure combinedselect(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure load_snapshot(index: integer);
  public
    procedure Initialize(path: string; max: integer);
    property saved: TStringList read fsaved;
  end;

var
  frm_save_snapshots: tfrm_save_snapshots;

implementation

{$R *.lfm}

procedure tfrm_save_snapshots.load_snapshot(index: integer);
var
  s: Tfilestream;
  picturesize: integer;
  error: string;
  i: integer;
  fpi: TFPMemoryImage;
  fpr: TFPReaderPNG;
  fpw: TFPWriterPNG;

  c: TFPCustomCanvas;

  format: integer;
begin
  try

    if loaded > 64 then
    begin
      for i := index - 16 downto 0 do
        if snapshots[i].pic <> nil then
        begin
          FreeAndNil(snapshots[i].pic);
          Dec(loaded);
        end;

      for i := index + 48 to length(snapshots) - 1 do
        if snapshots[i].pic <> nil then
        begin
          FreeAndNil(snapshots[i].pic);
          Dec(loaded);
        end;

    end;

    if snapshots[index].pic = nil then
    begin
      s := tfilestream.Create(snapshots[index].filename, fmOpenRead);
      try
        s.position := 4;
        s.readbuffer(format, sizeof(format));
        s.ReadBuffer(picturesize, sizeof(picturesize));

        if format = 0 then
        begin

          snapshots[index].pic := tbitmap.Create;
          snapshots[index].pic.LoadFromStream(s, picturesize);
        end
        else
        if format = 3 then
        begin

          fpi := TFPMemoryImage.Create(0, 0);
          fpr := TFPReaderPNG.Create;
          fpi.LoadFromStream(s, fpr);

          c := TFPImageCanvas.Create(fpi);

          snapshots[index].pic := tbitmap.Create;
          snapshots[index].pic.Width := fpi.Width;
          snapshots[index].pic.Height := fpi.Height;
          TFPCustomCanvas(snapshots[index].pic.Canvas).CopyRect(0, 0, c,
            rect(0, 0, fpi.Width, fpi.Height));

          c.Free;
          fpr.Free;
          fpi.Free;
        end;

      finally
        s.Free;
      end;

      Inc(loaded);
    end;

  except

  end;
end;

procedure tfrm_save_snapshots.Initialize(path: string; max: integer);
var
  i: integer;
begin
  try
    scroll_bar1.position := 0;
    scroll_bar1.Max := max - 1;
    setlength(snapshots, max);

    for i := 0 to max - 1 do
    begin
      snapshots[i].filename := path + 'snapshot' + IntToStr(i + 1) + '.ce3dsnapshot';
      snapshots[i].pic := nil;
      snapshots[i].selected := False;
    end;
  except
    setlength(snapshots, 0);
  end;
end;

procedure tfrm_save_snapshots.panel2_resize(Sender: TObject);
begin
  btnsave.left := panel2.Width div 2 - btnsave.Width div 2;
  btn_done.left := panel2.Width div 2 - btn_done.Width div 2;
end;

procedure tfrm_save_snapshots.scroll_bar1_change(Sender: TObject);
begin
  PaintBox1.Repaint;
end;

procedure tfrm_save_snapshots.FormCreate(Sender: TObject);
begin
  DoubleBuffered := True;
  Panel1.DoubleBuffered := True;
  fsaved := TStringList.Create;
end;

procedure tfrm_save_snapshots.FormDestroy(Sender: TObject);
var
  i: integer;
begin
  if fsaved <> nil then
    FreeAndNil(fsaved);

  for i := 0 to length(snapshots) - 1 do
  begin
    if snapshots[i].pic <> nil then
      FreeAndNil(snapshots[i].pic);
  end;
end;

procedure tfrm_save_snapshots.FormShow(Sender: TObject);
begin
  lbl_select_all.Font.Height := GetFontData(font.handle).Height;
  lbl_deselect_all.Font.Height := GetFontData(font.handle).Height;
end;

procedure tfrm_save_snapshots.lbl_deselect_all_click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to length(snapshots) - 1 do
    snapshots[i].selected := False;

  paintbox1.Repaint;
end;

procedure tfrm_save_snapshots.btn_cancel_click(Sender: TObject);
begin

end;

procedure tfrm_save_snapshots.btnSaveClick(Sender: TObject);
var
  i: integer;
  v: string;
  j: integer;

  ext: string;
  f: string;

  fn: string;
begin

  if savedialog1.Execute then
  begin

    ext := ExtractFileExt(savedialog1.filename);
    f := ExtractFileNameWithoutExt(savedialog1.filename);

    j := 1;
    for i := 0 to length(snapshots) - 1 do
      if snapshots[i].selected then
      begin
        if j = 1 then
          fn := f + ext
        else
          fn := f + IntToStr(j) + ext;

        CopyFile(snapshots[i].filename, fn, True);
        fsaved.Add(fn);
        Inc(j);

      end;

    lbl_deselect_all.OnClick(lbl_select_all);

  end;

end;

procedure tfrm_save_snapshots.btn_done_click(Sender: TObject);
var
  i, j: integer;
begin
  j := 0;
  for i := 0 to length(snapshots) - 1 do
    if snapshots[i].selected then
      Inc(j);

  if j > 0 then
    btnSave.click;

  Close;
end;

procedure tfrm_save_snapshots.combinedselect(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  img: timage;
  sx, sy: integer;
  i: integer;
begin
  img := TImage(Sender);
  sx := trunc((img.Picture.Width / img.Width) * x);
  sy := trunc((img.Picture.Height / img.Height) * y);

  for i := 0 to length(snapshots) - 1 do
  begin
    load_snapshot(i);

    if snapshots[i].pic.canvas.Pixels[sx, sy] <> $ff00ff then
      snapshots[i].selected := True;
  end;

  TCustomForm(img.Parent).Close;

  PaintBox1.repaint;
end;

procedure tfrm_save_snapshots.btn_combined_select_click(Sender: TObject);
var
  i: integer;
  b: TBitmap;

  b2: tbitmap;
  f: TCustomForm;

  img: timage;
begin

  load_snapshot(0);

  b := tbitmap.Create;
  b.Width := snapshots[0].pic.Width;
  b.Height := snapshots[0].pic.Height;

  for i := 0 to length(snapshots) - 1 do
  begin
    load_snapshot(i);

    b2 := tbitmap.Create;
    b2.Width := snapshots[i].pic.Width;
    b2.Height := snapshots[i].pic.Height;

    b2.Canvas.Draw(0, 0, snapshots[i].pic);

    b2.TransparentColor := $ff00ff;
    b2.Transparent := True;

    b.Canvas.Draw(0, 0, b2);

    b2.Free;
  end;

  f := TCustomForm.Create(self);
  img := TImage.Create(f);
  img.Picture.Bitmap := b;
  img.parent := f;
  img.align := alClient;
  img.Stretch := True;
  img.OnMouseDown := combinedselect;

  f.ClientWidth := b.Width;
  f.ClientHeight := b.Height;
  f.BorderIcons := [biSystemMenu];
  f.position := poScreenCenter;
  f.showmodal;

  img.Free;
  f.Free;
  b.Free;

end;

procedure tfrm_save_snapshots.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  if (saved.Count > 0) or (MessageDlg(rs_ss_are_you_sure_you_wish_to_throw_away_these_snapshots,
    mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    CanClose := True
  else
    canclose := False;
end;

procedure tfrm_save_snapshots.lbl_select_all_click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to length(snapshots) - 1 do
    snapshots[i].selected := True;

  paintbox1.Repaint;
end;

procedure tfrm_save_snapshots.PaintBox1MouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  i: integer;
begin
  for i := scroll_bar1.Position to length(snapshots) - 1 do
    if InRange(x, snapshots[i].xpos, snapshots[i].xpos + snapshots[i].Width) then
    begin
      snapshots[i].selected := not snapshots[i].selected;
      break;
    end;

  PaintBox1.repaint;
end;

procedure tfrm_save_snapshots.PaintBox1Paint(Sender: TObject);
var
  i, j: integer;
  startpos: integer;
  xpos: integer;

  aspectratio: single;
  currentw: integer;

  h: integer;
begin

  paintbox1.Canvas.Clear;

  startpos := scroll_bar1.Position;

  if startpos >= length(snapshots) then
    exit;

  xpos := 0;

  if snapshots[startpos].pic = nil then
    load_snapshot(startpos);

  h := paintbox1.Height;

  for i := startpos to length(snapshots) - 1 do
  begin
    if snapshots[i].pic = nil then
      load_snapshot(i);

    if snapshots[i].pic = nil then continue;

    aspectratio := snapshots[i].pic.Width / snapshots[i].pic.Height;

    currentw := ceil(h * aspectratio);

    paintbox1.Canvas.CopyRect(rect(xpos, 0, xpos + currentw, h), snapshots[i].pic.Canvas,
      rect(0, 0, snapshots[i].pic.Width, snapshots[i].pic.Height));

    snapshots[i].xpos := xpos;
    snapshots[i].Width := currentw;

    if snapshots[i].selected then
    begin
      paintbox1.Canvas.Pen.Width := 3;
      paintbox1.canvas.pen.Color := clAqua;
      paintbox1.canvas.Brush.Style := bsClear;
      paintbox1.Canvas.Rectangle(rect(xpos, 0, xpos + currentw, h));
      paintbox1.canvas.Brush.Style := bsSolid;

    end;

    Inc(xpos, currentw + 1);
    if xpos > paintbox1.Width then
      exit;
  end;

end;

procedure tfrm_save_snapshots.paint_box1_resize(Sender: TObject);
begin

end;

end.
