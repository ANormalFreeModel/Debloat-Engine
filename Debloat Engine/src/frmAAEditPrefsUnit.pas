unit frmAAEditPrefsUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, SynEdit, synedittypes, betterControls;

type

  tfrm_aa_edit_prefs = class(TForm)
    cb_font_quality: TComboBox;
    cb_show_gutter: TCheckBox;
    cb_show_line_numbers: TCheckBox;
    cb_smart_tab: TCheckBox;
    cb_tabs_to_space: TCheckBox;
    edt_tab_width: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Panel2: TPanel;
    Button1: TButton;
    Button2: TButton;
    Panel1: TPanel;
    font_dialog1: TFontDialog;
    btn_font: TButton;
    Panel3: TPanel;
    Panel4: TPanel;
    procedure btn_font_click(Sender: TObject);
    procedure cb_font_quality_select(Sender: TObject);
    procedure edt_tab_width_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure cb_show_line_numbers_click(Sender: TObject);
    procedure cb_show_gutter_click(Sender: TObject);
    procedure cb_smart_tab_click(Sender: TObject);
    procedure cb_tabs_to_space_click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure panel1_click(Sender: TObject);
  private
    fSynEdit: TCustomSynEdit;
    oldsettings: record
      font: tfont;
      showlinenumbers: boolean;
      showgutter: boolean;
      options: TSynEditorOptions;
      tabwidth: integer;
      end;

  public
    function Execute(synedit: TCustomSynEdit): boolean;
  end;

var
  frm_aa_edit_prefs: tfrm_aa_edit_prefs;

implementation

function tfrm_aa_edit_prefs.Execute(synedit: TCustomSynEdit): boolean;
begin
  fSynEdit := synedit;
  font_dialog1.Font.Assign(fSynEdit.Font);

  cb_font_quality.ItemIndex := integer(fSynEdit.Font.Quality);

  oldsettings.font.Assign(fSynEdit.Font);
  oldsettings.showlinenumbers := fSynEdit.Gutter.LineNumberPart.Visible;
  oldsettings.showgutter := fSynEdit.Gutter.Visible;
  oldsettings.options := fSynEdit.options;
  oldsettings.tabwidth := fSynEdit.TabWidth;

  cb_show_line_numbers.Checked := fSynEdit.Gutter.linenumberpart.Visible;
  cb_show_gutter.Checked := fSynEdit.Gutter.Visible;
  cb_smart_tab.Checked := eoSmartTabs in fSynEdit.Options;
  cb_tabs_to_space.Checked := eoTabsToSpaces in fSynEdit.Options;
  edt_tab_width.Text := IntToStr(fSynEdit.TabWidth);
  btn_font.Caption := font_dialog1.Font.Name + ' ' + IntToStr(font_dialog1.Font.Size);

  Result := showmodal = mrOk;

  if not Result then
  begin
    fsynedit.font.Assign(oldsettings.font);
    fsynedit.Gutter.linenumberpart.Visible := oldsettings.showlinenumbers;
    fsynedit.Gutter.Visible := oldsettings.showgutter;
    fsynedit.Options := oldsettings.options;
    fSynEdit.TabWidth := oldsettings.tabwidth;
  end;

end;

procedure tfrm_aa_edit_prefs.btn_font_click(Sender: TObject);
begin
  if font_dialog1.Execute then
  begin
    fsynedit.font.Name := font_dialog1.Font.Name;
    fsynedit.font.size := font_dialog1.Font.size;
    btn_font.Caption := font_dialog1.Font.Name + ' ' + IntToStr(font_dialog1.Font.Size);
  end;
end;

procedure tfrm_aa_edit_prefs.cb_font_quality_select(Sender: TObject);
begin
  if cb_font_quality.ItemIndex <> -1 then
    fsynedit.font.Quality := TFontQuality(cb_font_quality.ItemIndex);
end;

procedure tfrm_aa_edit_prefs.edt_tab_width_change(Sender: TObject);
var
  i: integer;
begin
  if TryStrToInt(edt_tab_width.Text, i) then
    fSynEdit.TabWidth := i;
end;

procedure tfrm_aa_edit_prefs.FormCreate(Sender: TObject);
begin
  oldsettings.font := tfont.Create;
end;

procedure tfrm_aa_edit_prefs.FormDestroy(Sender: TObject);
begin
  if oldsettings.font <> nil then oldsettings.font.Free;
end;

procedure tfrm_aa_edit_prefs.cb_show_line_numbers_click(Sender: TObject);
begin
  fSynEdit.Gutter.linenumberpart.Visible := cb_show_line_numbers.Checked;
end;

procedure tfrm_aa_edit_prefs.cb_show_gutter_click(Sender: TObject);
begin
  fSynEdit.Gutter.Visible := cb_show_gutter.Checked;
end;

procedure tfrm_aa_edit_prefs.cb_smart_tab_click(Sender: TObject);
begin
  if cb_smart_tab.Checked then
    fSynEdit.Options := fSynEdit.Options + [eoSmartTabs, eoSmartTabDelete]
  else
    fSynEdit.Options := fSynEdit.Options - [eoSmartTabs, eoSmartTabDelete];
end;

procedure tfrm_aa_edit_prefs.cb_tabs_to_space_click(Sender: TObject);
begin
  if cb_tabs_to_space.Checked then
    fSynEdit.Options := fSynEdit.Options + [eoTabsToSpaces]
  else
    fSynEdit.Options := fSynEdit.Options - [eoTabsToSpaces];

end;

procedure tfrm_aa_edit_prefs.FormShow(Sender: TObject);
begin
  button1.AutoSize := False;
  button2.autosize := False;
  if button1.Width < button2.Width then button1.Width := button2.Width
  else
    button2.Width := button1.Width;
end;

procedure tfrm_aa_edit_prefs.panel1_click(Sender: TObject);
begin

end;

initialization
  {$i frmAAEditPrefsUnit.lrs}

end.
