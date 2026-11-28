unit frmSyntaxHighlighterEditor;

{$mode delphi}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ColorBox, ExtCtrls, ComCtrls, SynEditHighlighter, Types, betterControls;

type

  tfrm_highlighter_editor = class(TForm)
    Button1: TButton;
    Button2: TButton;
    cb_bold: TCheckBox;
    cb_italic: TCheckBox;
    cb_strikeout: TCheckBox;
    cb_underline: TCheckBox;
    cb_background_color: TColorBox;
    cb_foreground_color: TColorBox;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    pnl_attribs: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    procedure Button1Click(Sender: TObject);
    procedure cb_background_color_select(Sender: TObject);
    procedure cb_bold_change(Sender: TObject);
    procedure cb_foreground_color_select(Sender: TObject);
    procedure cb_italic_change(Sender: TObject);
    procedure cb_strikeout_change(Sender: TObject);
    procedure cb_underline_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    last_selected_attrib: TLabel;
    fHighlighter: TSynCustomHighlighter;
    procedure attribclick(Sender: TObject);
    procedure setHighlighter(hl: TSynCustomHighlighter);
  public
    property highlighter: TSynCustomHighlighter read fHighlighter write setHighlighter;
  end;

implementation

uses Math, CEFuncProc;

procedure tfrm_highlighter_editor.attribclick(Sender: TObject);
begin
  if last_selected_attrib <> nil then
    last_selected_attrib.Caption := TSynHighlighterAttributes(last_selected_attrib.tag).StoredName;

  last_selected_attrib := tlabel(Sender);
  cb_foreground_color.Selected := TSynHighlighterAttributes(last_selected_attrib.tag).Foreground;
  cb_background_color.Selected := TSynHighlighterAttributes(last_selected_attrib.tag).Background;

  cb_bold.Checked := fsBold in TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  cb_italic.Checked := fsItalic in TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  cb_underline.Checked := fsUnderline in TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  cb_strikeout.Checked := fsStrikeOut in TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  last_selected_attrib.Caption := '*' + TSynHighlighterAttributes(
    last_selected_attrib.tag).StoredName + '*';
end;

procedure tfrm_highlighter_editor.setHighlighter(hl: TSynCustomHighlighter);
var
  i: integer;
  a: TSynHighlighterAttributes;
  li: TListItem;

  l: TLabel;
begin
  fHighlighter := hl;

  for i := 0 to hl.AttrCount - 1 do
  begin
    a := TSynHighlighterAttributes.Create(hl.Attribute[i].StoredName);
    a.Assign(hl.Attribute[i]);

    l := tlabel.Create(pnl_attribs);
    l.Caption := hl.Attribute[i].StoredName;
    l.OnClick := attribclick;
    l.Tag := ptrint(a);
    l.parent := pnl_attribs;
    l.Cursor := crHandPoint;

    if a.Foreground <> clnone then
      l.font.color := a.foreground
    else
      l.font.color := pnl_attribs.font.color;

    if a.Background <> clNone then
      l.color := a.Background;

    l.font.style := a.Style;

    if i = 0 then attribclick(l);
  end;
end;

procedure tfrm_highlighter_editor.FormShow(Sender: TObject);
var
  i, l: integer;
begin
  cb_background_color.Width := canvas.TextWidth('    XXXXXXXXXXXXXXXXXX');

  cb_background_color.ItemHeight :=
    max(cb_background_color.canvas.TextHeight('QqJjWwSs') + 3, canvas.TextHeight('QqJjWwSs') + 3);
  cb_foreground_color.ItemHeight := cb_background_color.ItemHeight;

  cb_bold.parentfont := False;
  cb_bold.font.Assign(font);
  cb_bold.font.style := [fsbold];

  cb_italic.parentfont := False;
  cb_italic.font.Assign(font);
  cb_italic.font.style := [fsItalic];

  cb_underline.parentfont := False;
  cb_underline.font.Assign(font);
  cb_underline.font.style := [fsUnderline];

  cb_strikeout.parentfont := False;
  cb_strikeout.font.Assign(font);
  cb_strikeout.font.style := [fsStrikeOut];

  if last_selected_attrib = nil then modalresult := mrCancel;

  l := 0;
  for i := 0 to highlighter.AttrCount - 1 do
    l := max(l, pnl_attribs.Canvas.GetTextWidth('  *' + highlighter.Attribute[i].StoredName + '*  '));

  pnl_attribs.Width := max(pnl_attribs.Width, l);

end;

procedure tfrm_highlighter_editor.Button1Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to pnl_attribs.ComponentCount - 1 do
  begin
    highlighter.Attribute[i].Assign(TSynHighlighterAttributes(pnl_attribs.Components[i].Tag));
    highlighter.Attribute[i].StyleMask := highlighter.Attribute[i].Style;
  end;

  modalresult := mrOk;
end;

procedure tfrm_highlighter_editor.cb_foreground_color_select(Sender: TObject);
begin
  TSynHighlighterAttributes(last_selected_attrib.tag).Foreground := cb_foreground_color.Selected;
  if cb_foreground_color.Selected <> clnone then
    last_selected_attrib.font.color := cb_foreground_color.Selected
  else
    last_selected_attrib.font.color := pnl_attribs.Font.Color;
end;

procedure tfrm_highlighter_editor.cb_background_color_select(Sender: TObject);
begin
  TSynHighlighterAttributes(last_selected_attrib.tag).Background := cb_background_color.Selected;
  if cb_background_color.selected <> clnone then
    last_selected_attrib.color := cb_background_color.Selected
  else
    last_selected_attrib.ParentColor := True;
end;

procedure tfrm_highlighter_editor.cb_bold_change(Sender: TObject);
begin
  if cb_bold.Checked then
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style + [fsbold]
  else
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style - [fsbold];

  TSynHighlighterAttributes(last_selected_attrib.tag).StyleMask :=
    TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  last_selected_attrib.font.style := TSynHighlighterAttributes(last_selected_attrib.tag).Style;
end;

procedure tfrm_highlighter_editor.cb_italic_change(Sender: TObject);
begin
  if cb_italic.Checked then
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style + [fsItalic]
  else
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style - [fsItalic];

  TSynHighlighterAttributes(last_selected_attrib.tag).StyleMask :=
    TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  last_selected_attrib.font.style := TSynHighlighterAttributes(last_selected_attrib.tag).Style;

end;

procedure tfrm_highlighter_editor.cb_underline_change(Sender: TObject);
begin
  if cb_underline.Checked then
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style + [fsUnderLine]
  else
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style - [fsUnderLine];

  TSynHighlighterAttributes(last_selected_attrib.tag).StyleMask :=
    TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  last_selected_attrib.font.style := TSynHighlighterAttributes(last_selected_attrib.tag).Style;

end;

procedure tfrm_highlighter_editor.FormCreate(Sender: TObject);
begin
  load_form_position(self);
  pnl_attribs.color := clWindow;
end;

procedure tfrm_highlighter_editor.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_highlighter_editor.cb_strikeout_change(Sender: TObject);
begin
  if cb_strikeout.Checked then
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style + [fsStrikeOut]
  else
    TSynHighlighterAttributes(last_selected_attrib.tag).Style :=
      TSynHighlighterAttributes(last_selected_attrib.tag).Style - [fsStrikeOut];

  TSynHighlighterAttributes(last_selected_attrib.tag).StyleMask :=
    TSynHighlighterAttributes(last_selected_attrib.tag).Style;
  last_selected_attrib.font.style := TSynHighlighterAttributes(last_selected_attrib.tag).Style;
end;

initialization
  {$I frmSyntaxHighlighterEditor.lrs}

end.
