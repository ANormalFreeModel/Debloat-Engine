unit frmsnapshothandlerUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, Menus, Math, NewKernelHandler, FPImage, FPCanvas, FPImgCanv,
  FPReadPNG, FPWritePNG, betterControls;

resourcestring
  rs_sh_view = 'View';
  rs_sh_dissect_memory_of_selected_snapshot = 'Dissect memory of selected snapshot';
  rs_sh_dissect_and_compare_memory_of_selected_snapshots =
    'Dissect and compare memory of selected snapshots';
  rs_sh_compare = 'Compare';
  rs_sh_functions = ' Function(s): ';
  rs_sh_the_structures_list_is_broken = 'The structures list is broken';
  rs_sh_new_window = '<New window>';
  rs_sh_lock_and_add_to_structure_dissect = 'Lock and add to structure dissect';
  rs_sh_select_the_structure_dissect_window_you_wish_to_add_this_region_to =
    'Select the structure dissect window you wish to add this region to';

type

  TSnapshot = class(TObject)
  private
  public
    filename: string;

    dxversion: integer;
    picturesize: integer;
    pic: TBitmap;

    stackbase: qword;
    stacksize: integer;
    stack: PByteArray;

    constantbuffersize: integer;
    constantbuffer: PByteArray;

    functionnamesize: integer;
    functionname: pchar;

    selected: boolean;

    xpos: integer;
    Width: integer;

    destructor Destroy; override;
  end;

  TSnapshotList = TList;

  tfrm_snapshot_handler = class(TForm)
    btn_compare: TButton;
    sh_image_list: TImageList;
    lbl_compare: TLabel;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    mi_config: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem8: TMenuItem;
    OpenDialog1: TOpenDialog;
    PaintBox1: TPaintBox;
    Panel1: TPanel;
    Panel2: TPanel;
    rb_stack: TRadioButton;
    rb_cb: TRadioButton;
    scroll_bar1: TScrollBar;
    procedure btn_compare_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure menu_item8_click(Sender: TObject);
    procedure mi_config_click(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);
    procedure PaintBox1MouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure PaintBox1Paint(Sender: TObject);
    procedure panel1_click(Sender: TObject);
    procedure scroll_bar1_change(Sender: TObject);
  private
    snapshots: TSnapshotList;
  public
    procedure loadsnapshots(list: TStrings);
    procedure clearlist;
  end;

var
  frm_snapshot_handler: tfrm_snapshot_handler;

implementation

{$R *.lfm}

uses mainunit, frmSaveSnapshotsUnit, d3dhookUnit, frmD3DHookSnapshotConfigUnit,
  StructuresFrm2, frmSelectionlistunit, frmStackViewUnit;

destructor TSnapshot.Destroy;
begin
  if pic <> nil then
    FreeAndNil(pic);

  if constantbuffer <> nil then
    FreeMemAndNil(constantbuffer);

  if stack <> nil then
    FreeMemAndNil(stack);

  if functionname <> nil then
    FreeMemAndNil(functionname);

  inherited Destroy;
end;

procedure tfrm_snapshot_handler.clearlist;
var
  i: integer;
begin
  for i := 0 to snapshots.Count - 1 do
    TSnapshot(snapshots[i]).Free;

  snapshots.Clear;

  paintbox1.Repaint;

end;

procedure tfrm_snapshot_handler.loadsnapshots(list: TStrings);
var
  s: TSnapshot;
  i: integer;

  f: TFileStream;
  pos_afterpicture: integer;
  fpi: TFPMemoryImage;
  fpr: TFPReaderPNG;
  fpw: TFPWriterPNG;

  c: TFPCustomCanvas;
  picture_format: integer;
begin
  for i := 0 to list.Count - 1 do
  begin
    s := TSnapshot.Create;
    s.filename := list[i];

    f := tfilestream.Create(s.filename, fmOpenRead);
    try
      f.readbuffer(s.dxversion, sizeof(s.dxversion));
      f.readbuffer(picture_format, sizeof(picture_format));
      f.ReadBuffer(s.picturesize, sizeof(s.picturesize));
      pos_afterpicture := f.position + s.picturesize;

      s.pic := tbitmap.Create;

      if picture_format = 0 then
      begin
        s.pic.LoadFromStream(f, s.picturesize);
      end
      else
      if picture_format = 3 then
      begin
        fpi := TFPMemoryImage.Create(0, 0);
        fpr := TFPReaderPNG.Create;
        fpi.LoadFromStream(f, fpr);

        c := TFPImageCanvas.Create(fpi);

        s.pic.Width := fpi.Width;
        s.pic.Height := fpi.Height;
        TFPCustomCanvas(s.pic.Canvas).CopyRect(0, 0, c, rect(0, 0, fpi.Width, fpi.Height));

        c.Free;
        fpr.Free;
        fpi.Free;

      end;

      f.position := pos_afterpicture;

      f.readbuffer(s.stackbase, sizeof(s.stackbase));
      f.readbuffer(s.stacksize, sizeof(s.stacksize));

      if s.stacksize > 0 then
      begin
        getmem(s.stack, s.stacksize);
        f.readbuffer(s.stack^, s.stacksize);
      end
      else
        s.stack := nil;

      f.readbuffer(s.constantbuffersize, sizeof(s.constantbuffersize));
      if s.constantbuffersize > 0 then
      begin
        getmem(s.constantbuffer, s.constantbuffersize);
        f.ReadBuffer(s.constantbuffer^, s.constantbuffersize);
      end
      else
        s.constantbuffer := nil;

      f.readbuffer(s.functionnamesize, sizeof(s.functionnamesize));
      if s.functionnamesize > 0 then
      begin
        getmem(s.functionname, s.functionnamesize + 1);
        f.ReadBuffer(s.functionname^, s.functionnamesize);
        s.functionname[s.functionnamesize] := #0;
      end
      else
        s.functionname := nil;

    finally
      f.Free;
    end;

    snapshots.add(s);
  end;

  scroll_bar1.Max := snapshots.Count;

  paintbox1.Repaint;

end;

procedure tfrm_snapshot_handler.scroll_bar1_change(Sender: TObject);
begin

end;

procedure tfrm_snapshot_handler.MenuItem4Click(Sender: TObject);
begin
  if opendialog1.Execute then
    loadsnapshots(opendialog1.Files);
end;

procedure tfrm_snapshot_handler.PaintBox1MouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  i: integer;
  selcount: integer;
  functionnames: TStringList;
  fn: string;
begin
  selcount := 0;

  functionnames := TStringList.Create;
  functionnames.Duplicates := dupIgnore;

  for i := scroll_bar1.Position to snapshots.Count - 1 do
    if InRange(x, TSnapshot(snapshots[i]).xpos, TSnapshot(snapshots[i]).xpos +
      TSnapshot(snapshots[i]).Width) then
      TSnapshot(snapshots[i]).selected := not TSnapshot(snapshots[i]).selected;

  for i := 0 to snapshots.Count - 1 do
  begin
    if TSnapshot(snapshots[i]).selected then
    begin
      if TSnapshot(snapshots[i]).functionname <> nil then
      begin
        if functionnames.IndexOf(TSnapshot(snapshots[i]).functionname) = -1 then
          functionnames.Add(TSnapshot(snapshots[i]).functionname);
      end;

      Inc(selcount);
    end;
  end;

  PaintBox1.repaint;

  lbl_compare.Enabled := selcount > 0;
  rb_stack.Enabled := selcount > 0;
  rb_cb.Enabled := selcount > 0;
  btn_compare.Enabled := selcount > 0;

  if selcount = 0 then
  begin
    lbl_compare.Caption := '';
    btn_compare.Caption := rs_sh_view;
  end
  else
  if selcount = 1 then
  begin
    lbl_compare.Caption := rs_sh_dissect_memory_of_selected_snapshot;
    btn_compare.Caption := rs_sh_view;
  end
  else
  if selcount > 1 then
  begin
    lbl_compare.Caption := rs_sh_dissect_and_compare_memory_of_selected_snapshots;
    btn_compare.Caption := rs_sh_compare;

  end;

  fn := '';
  for i := 0 to functionnames.Count - 1 do
    fn := fn + functionnames[i] + ' ';

  lbl_compare.Caption := lbl_compare.Caption + rs_sh_functions + fn;

  functionnames.Free;
end;

procedure tfrm_snapshot_handler.PaintBox1Paint(Sender: TObject);
var
  i: integer;
  xpos: integer;
  aspectratio: single;
  currentw: integer;
  h: integer;
begin
  paintbox1.canvas.Clear;
  xpos := 0;

  h := paintbox1.Height;

  for i := 0 to snapshots.Count - 1 do
  begin
    aspectratio := TSnapshot(snapshots[i]).pic.Width / TSnapshot(snapshots[i]).pic.Height;

    currentw := ceil(h * aspectratio);
    paintbox1.Canvas.CopyRect(rect(xpos, 0, xpos + currentw, h),
      TSnapshot(snapshots[i]).pic.Canvas, rect(0, 0, TSnapshot(snapshots[i]).pic.Width,
      TSnapshot(snapshots[i]).pic.Height));

    TSnapshot(snapshots[i]).xpos := xpos;
    TSnapshot(snapshots[i]).Width := currentw;

    if TSnapshot(snapshots[i]).selected then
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

procedure tfrm_snapshot_handler.panel1_click(Sender: TObject);
begin

end;

procedure tfrm_snapshot_handler.FormCreate(Sender: TObject);
begin
  snapshots := TSnapshotList.Create;
  panel2.DoubleBuffered := True;
  DoubleBuffered := True;
end;

procedure tfrm_snapshot_handler.menu_item8_click(Sender: TObject);
begin
  clearList;
end;

procedure tfrm_snapshot_handler.btn_compare_click(Sender: TObject);
var
  i: integer;
  s: TStringList;
  f: tfrm_selection_list;

  structurefrm: tfrm_structures2;
  new: boolean;
  size: integer;
  hasselection: boolean;
begin
  hasselection := False;
  for i := 0 to snapshots.Count - 1 do
    if TSnapshot(snapshots[i]).selected then
    begin
      hasSelection := True;
      break;
    end;

  if hasselection then
  begin

    s := TStringList.Create;

    if frm_structures2 = nil then
      raise Exception.Create(rs_sh_the_structures_list_is_broken);

    for i := 0 to frm_structures2.Count - 1 do
      s.add(tfrm_structures2(frm_structures2[i]).Caption);

    s.add(rs_sh_new_window);

    f := tfrm_selection_list.Create(self, s);

    f.Caption := rs_sh_lock_and_add_to_structure_dissect;
    f.label1.Caption := rs_sh_select_the_structure_dissect_window_you_wish_to_add_this_region_to;

    if f.showmodal = mrOk then
    begin
      if f.ItemIndex = -1 then f.ItemIndex := 0;

      if f.ItemIndex >= frm_structures2.Count then
      begin
        structurefrm := tfrm_structures2.Create(application);
        structurefrm.Show;
      end
      else
        structurefrm := tfrm_structures2(frm_structures2[f.ItemIndex]);

      size := 0;

      for i := 0 to snapshots.Count - 1 do
        if TSnapshot(snapshots[i]).selected then
        begin

          if rb_stack.Checked then
          begin
            structurefrm.add_locked_address(TSnapshot(snapshots[i]).stackbase,
              TSnapshot(snapshots[i]).stack, TSnapshot(snapshots[i]).stacksize);
            size := max(TSnapshot(snapshots[i]).stacksize, size);
          end
          else
          begin
            structurefrm.add_locked_address(0, TSnapshot(snapshots[i]).constantbuffer,
              TSnapshot(snapshots[i]).constantbuffersize);
            size := max(TSnapshot(snapshots[i]).constantbuffersize, size);
          end;

        end;

      structurefrm.Show;

      if structurefrm.main_struct = nil then
        structurefrm.define_new_structure(size);

    end;

  end;
end;

procedure tfrm_snapshot_handler.mi_config_click(Sender: TObject);
var
  frm_d3d_hook_snapshot_config: tfrm_d3d_hook_snapshot_config;
  pf: integer;
begin
  {$IFDEF windows}
  frm_d3d_hook_snapshot_config:=tfrm_d3d_hook_snapshot_config.create(self);
  try
    if frm_d3d_hook_snapshot_config.showmodal=mrok then
    begin

      safed3dhook;
      mainform.updated3dgui;

      if frm_d3d_hook_snapshot_config.rb_format_png.Checked then
        pf:=3
      else
        pf:=0;

      if d3d_hook<>nil then
        d3d_hook.set_snapshot_options(frm_d3d_hook_snapshot_config.dir_snapshot.Text, frm_d3d_hook_snapshot_config.fullsnapshotkey, frm_d3d_hook_snapshot_config.small_snapshot_key, frm_d3d_hook_snapshot_config.cb_progressive.checked, frm_d3d_hook_snapshot_config.cb_clear_depth.checked, frm_d3d_hook_snapshot_config.cb_also_output_png.checked, pf);

    end;

  finally
    frm_d3d_hook_snapshot_config.free;
  end;
  {$ENDIF}
end;

end.
