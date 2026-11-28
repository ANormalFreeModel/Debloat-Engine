unit frmgroupscanalgoritmgeneratorunit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, CustomTypeHandler, Math, strutils, cefuncproc, groupscancommandparser,
  vartypestrings, commonTypeDefs, betterControls;

type
  tfrm_group_scan_algoritm_generator = class(TForm)
    btnCancel: TButton;
    btnOK: TButton;
    cb_out_of_order: TCheckBox;
    cb_type_aligned: TCheckBox;
    edt_blockalignment: TEdit;
    edt_blocksize: TEdit;
    lbl_block_alignment: TLabel;
    lbl_blocksize: TLabel;
    lbl_min: TLabel;
    lbl_must_be_dividable: TLabel;
    lbl_wildcard_explanation: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    ScrollBox1: TScrollBox;
    procedure btnOKClick(Sender: TObject);
    procedure cb_out_of_order_change(Sender: TObject);
    procedure cb_type_aligned_change(Sender: TObject);
    procedure edt_blockalignment_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    Varinfolist: TList;
    calculated_width: integer;
    procedure sizechange;
  public

    procedure parseParameters(p: string);
    function getParameters: string;

    procedure add_wildcard(Count: integer);
    procedure AddLine(valuetype: t_variable_type; customtype: t_custom_type;
      Value: string); overload;
    procedure AddLine(valuetype: t_variable_type; Value: string); overload;
  end;

  TVariableInfo = class(TPanel)
  private
    frm: tfrm_group_scan_algoritm_generator;
    cb_var_type: TComboBox;
    edt_container: TPanel;
    edtValue, edt_value2: TEdit;
    cb_picked: TCheckBox;
    cb_range: TCheckBox;
    procedure vartypeselect(Sender: TObject);
    procedure cbrangechange(Sender: TObject);
  public
    function get_parameter_part(skip_picked: boolean = True): string;
    function bytesize: integer;
    procedure setPosition;
    constructor Create(frm: tfrm_group_scan_algoritm_generator); overload;
    destructor Destroy; override;
  end;

var
  frm_group_scan_algoritm_generator: tfrm_group_scan_algoritm_generator;

implementation

uses ProcessHandlerUnit, ceregistry;

resourcestring
  rs_wildcard = 'Skip nr of bytes:';
  rsAdd = 'Add';
  rs_range = 'Range';
  rs_picked_hint =
    'When checked this element will get added to the addresslist. Note: If all checkboxes are disabled, ALL elements will be added';
  rs_gsg_should_be_at_least = 'Should be at least %d';
  rs_gsg_blocksize_must_be_provided = 'blocksize must be provided';
  rs_s_static_d_dynamic_e_executable = 'S=Static D=Dynamic E=Executable';

  {$R *.lfm}

function TVariableInfo.bytesize: integer;
var
  i: integer;
  ct: t_custom_type;
begin
  Result := 0;
  i := cb_var_type.ItemIndex;
  if i <> 0 then
  begin
    ct := t_custom_type(cb_var_type.Items.Objects[i]);
    if ct <> nil then
      Result := ct.bytesize
    else
    begin
      case i of
        1: Result := 1;
        2: Result := 2;
        3: Result := 4;
        4: Result := 8;
        5: Result := 4;
        6: Result := 8;
        7: Result := length(edtvalue.Text);
        8: Result := length(edtvalue.Text) * 2;
        9: Result := processhandler.pointersize;
        10:
        begin
          try
            Result := StrToInt(edtValue.Text);
          except
          end;
        end;

      end;

    end;
  end;
end;

function TVariableInfo.get_parameter_part(skip_picked: boolean = True): string;
var
  ct: t_custom_type;
  p: string;
begin
  Result := '';

  p := '';
  if (not skip_picked) and cb_picked.Checked then
    p := 'p';

  if cb_range.Checked then
    p := p + 'r';

  case cb_var_type.ItemIndex of
    0: exit;
    1: Result := '1' + p + ':';
    2: Result := '2' + p + ':';
    3: Result := '4' + p + ':';
    4: Result := '8' + p + ':';
    5: Result := 'f' + p + ':';
    6: Result := 'd' + p + ':';
    7: Result := 's' + p + ':''';
    8: Result := 'su' + p + ':''';
    9: Result := 'p' + p + ':';
    10: Result := 'w' + p + ':';
    else
    begin

      ct := t_custom_type(cb_var_type.Items.Objects[cb_var_type.ItemIndex]);
      if ct <> nil then
        Result := 'c(' + ct.Name + ')' + p + ':'
      else
        exit;
    end;
  end;

  Result := Result + edtValue.Text;

  if cb_range.Checked then
    Result := Result + '-' + edt_value2.Text;

  if cb_var_type.ItemIndex in [7, 8] then
    Result := Result + '''';

end;

procedure TVariableInfo.cbrangechange(Sender: TObject);
begin
  edt_value2.Visible := cb_range.Checked;
end;

procedure TVariableInfo.vartypeselect(Sender: TObject);
begin

  if cb_var_type.ItemIndex <> 0 then
  begin

    if frm.Varinfolist.IndexOf(self) = frm.Varinfolist.Count - 1 then
      TVariableInfo.Create(frm);
  end;

  if cb_var_type.ItemIndex = 9 then
    edtValue.TextHint := rs_s_static_d_dynamic_e_executable
  else
    edtValue.TextHint := '';

  edtValue.Visible := cb_var_type.ItemIndex <> 0;
  cb_picked.Visible := edtValue.Visible;

  cb_range.Visible := edtValue.Visible;
  if edt_value2 <> nil then
    edt_value2.Visible := cb_range.Checked;

  cb_range.Enabled := not (cb_var_type.ItemIndex in [7, 8, 10]);
  if not cb_range.Enabled then
    cb_range.Checked := False;

  frm.sizechange;

end;

procedure TVariableInfo.setPosition;
var
  p: integer;
  previous: TVariableInfo;
begin
  p := frm.Varinfolist.IndexOf(self);
  if p = 0 then
  begin

    AnchorSideTop.Control := parent;
    AnchorSideTop.Side := asrTop;
  end
  else
  begin

    previous := frm.Varinfolist[p - 1];
    if previous <> nil then
    begin
      AnchorSideTop.Control := previous;
      AnchorSideTop.Side := asrBottom;

      BorderSpacing.Top := 1;
    end;
  end;
end;

constructor TVariableInfo.Create(frm: tfrm_group_scan_algoritm_generator);
var
  i: integer;
  maxwidth: integer;

  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
begin
  inherited Create(frm);
  AutoSize := False;

  i := frm.Varinfolist.add(self);
  self.frm := frm;

  parent := frm.ScrollBox1;

  bevelouter := bvNone;
  BorderStyle := bsNone;
  left := 0;

  Width := 10;

  autosize := True;

  AnchorSideRight.Control := frm.ScrollBox1;
  AnchorSideRight.Side := asrRight;

  AnchorSideLeft.Control := parent;
  AnchorSideLeft.side := asrLeft;

  Anchors := [akTop, akLeft, akRight];

  edt_container := TPanel.Create(self);
  edt_container.BevelOuter := bvnone;
  edt_container.ChildSizing.ControlsPerLine := 2;
  edt_container.ChildSizing.EnlargeHorizontal := crsHomogenousChildResize;
  edt_container.ChildSizing.Layout := cclLeftToRightThenTopToBottom;
  edt_container.ChildSizing.HorizontalSpacing := trunc(2.5 * (96 / screen.PixelsPerInch));
  edt_container.autosize := True;

  edtValue := TEdit.Create(self);
  edt_value2 := TEdit.Create(self);
  cb_var_type := TComboBox.Create(self);

  cb_var_type.Items.Add('');

  cb_var_type.Items.Add(rs_vt_byte);
  cb_var_type.Items.Add(rs_vt_word);
  cb_var_type.Items.Add(rs_vt_dword);
  cb_var_type.Items.Add(rs_vt_qword);
  cb_var_type.Items.Add(rs_vt_single);
  cb_var_type.Items.Add(rs_vt_double);
  cb_var_type.Items.Add(rs_vt_string);
  cb_var_type.Items.Add(rs_vt_unicode_string);
  cb_var_type.Items.Add(rs_vt_pointer);
  cb_var_type.Items.Add(rs_wildcard);

  for i := 0 to custom_types.Count - 1 do
    cb_var_type.items.AddObject(t_custom_type(custom_types[i]).Name, custom_types[i]);

  maxwidth := 0;
  for i := 0 to cb_var_type.items.Count - 1 do
    maxwidth := max(frm.Canvas.TextWidth(cb_var_type.items[i]), maxwidth);

  cb_var_type.Style := csDropDownList;
  cb_var_type.DropDownCount := min(16, cb_var_type.items.Count);

  cb_range := TCheckBox.Create(self);
  cb_range.Caption := rs_range;
  cb_range.Checked := False;
  cb_range.Visible := False;

  cb_picked := TCheckBox.Create(self);
  cb_picked.Caption := rsAdd;
  cb_picked.Checked := True;
  cb_picked.Visible := False;
  cb_picked.parent := self;
  cb_picked.hint := rs_picked_hint;
  cb_picked.ParentShowHint := False;
  cb_picked.ShowHint := True;

  cb_var_type.AnchorSideLeft.Control := self;
  cb_var_type.AnchorSideLeft.Side := asrLeft;
  cb_var_type.BorderSpacing.left := 2;

  cb_range.AnchorSideRight.Control := cb_picked;
  cb_range.AnchorSideRight.Side := asrLeft;
  cb_range.AnchorSideTop.Control := edt_container;
  cb_range.AnchorSideTop.Side := asrCenter;

  cb_picked.AnchorSideRight.Control := self;
  cb_picked.AnchorSideRight.Side := asrRight;
  cb_picked.AnchorSideTop.Control := edt_container;
  cb_picked.AnchorSideTop.side := asrCenter;
  cb_picked.BorderSpacing.Right := 2;

  edt_container.AnchorSideLeft.control := cb_var_type;
  edt_container.AnchorSideLeft.side := asrRight;
  edt_container.AnchorSideRight.control := cb_range;
  edt_container.AnchorSideRight.Side := asrLeft;

  edt_container.BorderSpacing.Left := 6;
  edt_container.BorderSpacing.Right := 6;
  edt_container.BorderSpacing.Top := 1;

  edt_container.Anchors := [akTop, akLeft, akRight];
  cb_var_type.anchors := [akTop, akLeft];
  cb_picked.anchors := [akTop, akRight];
  cb_range.anchors := [akTop, akRight];

  edtValue.parent := edt_container;
  edt_value2.parent := edt_container;

  cb_range.parent := self;
  cb_var_type.parent := self;
  cb_picked.parent := self;

  edt_container.parent := self;

  cb_var_type.ItemIndex := 0;
  cb_var_type.OnChange := vartypeselect;

  cb_range.OnChange := cbrangechange;

  edtValue.Visible := False;
  edt_value2.Visible := False;

  {$ifdef windows}
  cbi.cbSize:=sizeof(cbi);
  if GetComboBoxInfo(cb_var_type.Handle, @cbi) then
  begin
    i:=maxwidth-(cbi.rcItem.Right-cbi.rcItem.Left)+4;

    cb_var_type.width:=cb_var_type.width+i;
  end;
  {$endif}

  edtValue.Constraints.MinWidth := frm.Canvas.TextWidth('XXXXXXXXXXX');

  setPosition;
end;

destructor TVariableInfo.Destroy;
var
  i: integer;
  p: integer;
begin
  p := frm.Varinfolist.IndexOf(self);
  frm.Varinfolist.remove(self);

  if p <> -1 then
  begin
    for i := p to frm.Varinfolist.Count - 1 do
      TVariableInfo(frm.varinfolist[i]).setPosition;
  end;

  if cb_var_type <> nil then
    FreeAndNil(cb_var_type);

  if edtValue <> nil then
    FreeAndNil(edtValue);

  inherited Destroy;
end;

procedure tfrm_group_scan_algoritm_generator.FormCreate(Sender: TObject);
begin
  Varinfolist := TList.Create;

  TVariableInfo.Create(self);
end;

procedure tfrm_group_scan_algoritm_generator.cb_out_of_order_change(Sender: TObject);
begin
  lbl_min.Visible := cb_out_of_order.Checked;
  cb_type_aligned.Enabled := cb_out_of_order.Checked;
  edt_blocksize.Enabled := cb_out_of_order.Checked;

  lbl_must_be_dividable.Visible := cb_out_of_order.Checked and cb_type_aligned.Checked;

  sizechange;
end;

procedure tfrm_group_scan_algoritm_generator.cb_type_aligned_change(Sender: TObject);
begin

end;

procedure tfrm_group_scan_algoritm_generator.edt_blockalignment_change(Sender: TObject);
var
  i: integer;
  correct: boolean;
begin
  correct := TryStrToInt(edt_blockalignment.Text, i);
  if correct and ((i mod 4) = 0) then
  begin
    lbl_must_be_dividable.font.color := clWindowText;
  end
  else
    lbl_must_be_dividable.font.color := clRed;
end;

procedure tfrm_group_scan_algoritm_generator.btnOKClick(Sender: TObject);
begin
  getparameters;

  modalresult := mrOk;
end;

procedure tfrm_group_scan_algoritm_generator.FormDestroy(Sender: TObject);
var
  i: integer;
begin
  if Varinfolist <> nil then
  begin
    while varinfolist.Count > 0 do
      TVariableInfo(varinfolist[0]).Free;

    FreeAndNil(Varinfolist);
  end;

  if Width <> calculated_width then
    cereg.writeInteger('GroupScanAlgoritmGenerator Width', Width);
end;

procedure tfrm_group_scan_algoritm_generator.FormShow(Sender: TObject);
var
  i, j: integer;
begin

  autosize := False;

  btnok.autosize := False;
  btncancel.autosize := False;

  i := max(btnok.Width, btncancel.Width);
  btnok.Width := i;
  btncancel.Width := i;

  i := (TVariableInfo(varinfolist[0]).cb_var_type.Height * 3 + 5) - scrollbox1.ClientHeight;
  if i > 0 then
    Height := Height + i + 15;

  if Varinfolist.Count > 0 then
  begin
    i := trunc(TVariableInfo(Varinfolist[0]).cb_var_type.Width * 3.5);
    j := cereg.readInteger('GroupScanAlgoritmGenerator Width', i);

    if j > i then
      i := j;

    Width := i;

    calculated_width := i;

  end;

  position := poDesigned;
  position := poScreenCenter;

end;

procedure tfrm_group_scan_algoritm_generator.sizechange;
var
  i: integer;
  s: integer;
begin
  s := 0;
  for i := 0 to varinfolist.Count - 1 do
    s := s + TVariableInfo(varinfolist[i]).bytesize;

  if not cb_out_of_order.Checked then
  begin

    edt_blocksize.Text := IntToStr(s);
  end
  else
  begin
    lbl_min.Caption := format(rs_gsg_should_be_at_least, [s]);
  end;
end;

procedure tfrm_group_scan_algoritm_generator.add_wildcard(Count: integer);
var
  x: TVariableInfo;
begin
  x := TVariableInfo(Varinfolist[Varinfolist.Count - 1]);
  x.cb_var_type.ItemIndex := 10;
  x.vartypeselect(x.cb_var_type);
  x.edtValue.Text := IntToStr(Count);
end;

procedure tfrm_group_scan_algoritm_generator.AddLine(valuetype: t_variable_type;
  customtype: t_custom_type; Value: string);
var
  x: TVariableInfo;
begin
  x := TVariableInfo(Varinfolist[Varinfolist.Count - 1]);

  case valuetype of
    vt_byte: x.cb_var_type.ItemIndex := 1;
    vt_word: x.cb_var_type.ItemIndex := 2;
    vt_dword: x.cb_var_type.ItemIndex := 3;
    vtQword: x.cb_var_type.ItemIndex := 4;
    vt_single: x.cb_var_type.ItemIndex := 5;
    vt_double: x.cb_var_type.ItemIndex := 6;
    vtString: x.cb_var_type.ItemIndex := 7;
    vtUnicodeString: x.cb_var_type.ItemIndex := 8;
    vtPointer: x.cb_var_type.ItemIndex := 9;
    vt_custom: x.cb_var_type.ItemIndex := x.cb_var_type.Items.IndexOf(customtype.Name);
  end;

  x.vartypeselect(x.cb_var_type);
  x.edtValue.Text := Value;
end;

procedure tfrm_group_scan_algoritm_generator.AddLine(valuetype: t_variable_type; Value: string);
begin
  addline(valuetype, nil, Value);
end;

procedure tfrm_group_scan_algoritm_generator.parseParameters(p: string);
var
  i, j: integer;
  command, Value: string;
  x: TVariableInfo;

  ctn: string;
  c: t_custom_type;

  gcp: t_groupscan_command_parser;
begin
  gcp := t_groupscan_command_parser.Create(p);
  for i := 0 to length(gcp.elements) - 1 do
  begin
    x := TVariableInfo(Varinfolist[Varinfolist.Count - 1]);
    case gcp.elements[i].vartype of
      vt_byte: x.cb_var_type.ItemIndex := 1;
      vt_word: x.cb_var_type.ItemIndex := 2;
      vt_dword: x.cb_var_type.ItemIndex := 3;
      vtQword: x.cb_var_type.ItemIndex := 4;
      vt_single: x.cb_var_type.ItemIndex := 5;
      vt_double: x.cb_var_type.ItemIndex := 6;
      vtString:
      begin
        if gcp.elements[i].wildcard then
        begin
          x.cb_var_type.ItemIndex := 10;
          gcp.elements[i].uservalue := IntToStr(gcp.elements[i].bytesize);
        end
        else
          x.cb_var_type.ItemIndex := 7;

      end;
      vtUnicodeString: x.cb_var_type.ItemIndex := 8;
      vtPointer: x.cb_var_type.ItemIndex := 9;
      vt_custom: x.cb_var_type.ItemIndex :=
          x.cb_var_type.Items.IndexOf(gcp.elements[i].customtype.Name);
    end;

    x.vartypeselect(x.cb_var_type);
    x.edtValue.Text := gcp.elements[i].uservalue;
    x.edt_value2.Text := gcp.elements[i].uservalue2;

    x.cb_picked.Checked := gcp.elements[i].picked;
    x.cb_range.Checked := gcp.elements[i].range;

  end;

  edt_blocksize.Text := IntToStr(gcp.blocksize);
  edt_blockalignment.Text := IntToStr(gcp.blockalignment);
  cb_out_of_order.Checked := gcp.out_of_order;
  cb_type_aligned.Checked := gcp.type_aligned;

  gcp.Free;

end;

function tfrm_group_scan_algoritm_generator.getParameters: string;
var
  bs: integer;
  i: integer;
  vi: TVariableInfo;
  s: string;
  ba: integer;

  allpicked: boolean;
begin
  Result := '';
  try

    ba := StrToInt(edt_blockalignment.Text);
    if ba <> 4 then
      Result := Result + 'BA:' + IntToStr(ba) + ' ';

    if cb_out_of_order.Checked then
    begin
      bs := StrToInt(edt_blocksize.Text);
      Result := Result + 'BS:' + IntToStr(bs) + ' ';

      Result := Result + 'OOO:';
      if cb_type_aligned.Checked then
        Result := Result + 'A '
      else
        Result := Result + 'U ';
    end;

    allpicked := True;
    for i := 0 to varinfolist.Count - 1 do
    begin
      vi := TVariableInfo(varinfolist[i]);

      if (not ((vi.cb_var_type.ItemIndex = 0) or (vi.cb_var_type.ItemIndex = -1))) and
        (not vi.cb_picked.Checked) then
        allpicked := False;

    end;

    for i := 0 to Varinfolist.Count - 1 do
    begin
      vi := TVariableInfo(varinfolist[i]);
      s := vi.get_parameter_part(allpicked);
      if s <> '' then
        Result := Result + s + ' ';
    end;

  except
    raise Exception.Create(rs_gsg_blocksize_must_be_provided);
  end;

end;

end.
