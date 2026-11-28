unit frmStructuresConfigUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  ComCtrls, StdCtrls, ExtCtrls, registry, fontSaveLoadRegistry, betterControls;

type

  tfrm_structures_config = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    cb_auto_create: TCheckBox;
    cb_auto_destroy_local: TCheckBox;
    cb_auto_fill_gaps: TCheckBox;
    cb_position_addresses_over_columns: TCheckBox;
    cb_default_hex: TCheckBox;
    cb_do_not_save_local: TCheckBox;
    cb_auto_guess_custom_types: TCheckBox;
    ColorDialog1: TColorDialog;
    combo_background: TComboBox;
    edt_max_auto_expand_level: TEdit;
    edt_autostructsize: TEdit;
    font_dialog1: TFontDialog;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    GroupBox3: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label7: TLabel;
    Label9: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    procedure Button1Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure color_click_old(Sender: TObject);
    procedure combo_background_change(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure color_click(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
      X, Y: integer);
    procedure FormDestroy(Sender: TObject);
    procedure color2_click(Sender: TObject);
  private
    fbackgroundcolor: TColor;
    fequal_text: TColor;
    fdefaultText: TColor;
    fdifferent_text: TColor;
    fgroupequal_text: TColor;
    fgroupdifferent_text: TColor;

    f_selected_background_color: TColor;
    fselected_default_text: TColor;
    fselected_equal_text: TColor;
    fselected_different_text: TColor;
    fselected_group_equal_text: TColor;
    fselected_group_different_text: TColor;

    fcustomfont: boolean;

    procedure setdefaultText(x: TColor);
    procedure setequal_text(x: TColor);
    procedure setdifferent_text(x: TColor);
    procedure setgroupequal_text(x: TColor);
    procedure setgroupdifferent_text(x: TColor);

    procedure setselected_default_text(x: TColor);
    procedure setselected_equal_text(x: TColor);
    procedure setselected_different_text(x: TColor);
    procedure setselected_group_equal_text(x: TColor);
    procedure setselected_group_different_text(x: TColor);

    function Get_Color(tag: integer): TColor;
    procedure Set_Color(tag: integer; color: TColor);
  public
    maxautoexpandlevel: integer;

    property defaultText: TColor read fdefaultText write setdefaultText;
    property equal_text: TColor read fequal_text write setequal_text;
    property different_text: TColor read fdifferent_text write setdifferent_text;
    property groupequal_text: TColor read fgroupequal_text write setgroupequal_text;
    property group_different_text: TColor read fgroupdifferent_text write setgroupdifferent_text;

    property selected_default_text: TColor read fselected_default_text
      write setselected_default_text;
    property selected_equal_text: TColor read fselected_equal_text write setselected_equal_text;
    property selected_different_text: TColor read fselected_different_text
      write setselected_different_text;
    property selected_group_equal_text: TColor read fselected_group_equal_text
      write setselected_group_equal_text;
    property selectedgroup_different_text: TColor
      read fselected_group_different_text write setselected_group_different_text;

    property customfont: boolean read fcustomfont;
  end;

var
  frm_structures_config: tfrm_structures_config;

implementation

uses mainunit2;

resourcestring
  rs_normal = 'Normal';
  rs_highlighted = 'Highlighted';

procedure tfrm_structures_config.setdefaultText(x: TColor);
begin
  fdefaultText := x;
  if combo_background.ItemIndex = 0 then
    label1.Font.Color := x;
end;

procedure tfrm_structures_config.setequal_text(x: TColor);
begin
  fequal_text := x;
  if combo_background.ItemIndex = 0 then
    label7.Font.Color := x;
end;

procedure tfrm_structures_config.setdifferent_text(x: TColor);
begin
  fdifferent_text := x;
  if combo_background.ItemIndex = 0 then
    label2.Font.Color := x;
end;

procedure tfrm_structures_config.setgroupequal_text(x: TColor);
begin
  fgroupequal_text := x;
  if combo_background.ItemIndex = 0 then
    label3.Font.Color := x;
end;

procedure tfrm_structures_config.setgroupdifferent_text(x: TColor);
begin
  fgroupdifferent_text := x;
  if combo_background.ItemIndex = 0 then
    label9.Font.Color := x;
end;

procedure tfrm_structures_config.setselected_default_text(x: TColor);
begin
  fselected_default_text := x;
  if combo_background.ItemIndex = 1 then
    label1.font.color := x;
end;

procedure tfrm_structures_config.setselected_equal_text(x: TColor);
begin
  fselected_equal_text := x;
  if combo_background.ItemIndex = 1 then
    label7.font.color := x;
end;

procedure tfrm_structures_config.setselected_different_text(x: TColor);
begin
  fselected_different_text := x;
  if combo_background.ItemIndex = 1 then
    label2.font.color := x;
end;

procedure tfrm_structures_config.setselected_group_equal_text(x: TColor);
begin
  fselected_group_equal_text := x;
  if combo_background.ItemIndex = 1 then
    label3.font.color := x;
end;

procedure tfrm_structures_config.setselected_group_different_text(x: TColor);
begin
  fselected_group_different_text := x;
  if combo_background.ItemIndex = 1 then
    label9.font.color := x;
end;

function tfrm_structures_config.Get_Color(tag: integer): TColor;
begin
  case tag of
    1: Result := defaulttext;
    2: Result := equal_text;
    3: Result := different_text;
    4: Result := groupequal_text;
    5: Result := group_different_text;
    6: Result := selected_default_text;
    7: Result := selected_equal_text;
    8: Result := selected_different_text;
    9: Result := selected_group_equal_text;
    10: Result := selectedgroup_different_text;
    else
      Result := defaulttext;
  end;
end;

procedure tfrm_structures_config.Set_Color(tag: integer; color: TColor);
begin
  case tag of
    1: defaulttext := color;
    2: equal_text := color;
    3: different_text := color;
    4: groupequal_text := color;
    5: group_different_text := color;
    6: selected_default_text := color;
    7: selected_equal_text := color;
    8: selected_different_text := color;
    9: selected_group_equal_text := color;
    10: selectedgroup_different_text := color;
  end;
end;

procedure tfrm_structures_config.color_click_old(Sender: TObject);
begin
  ColorDialog1.Color := Get_Color(TControl(Sender).tag);
  if ColorDialog1.Execute then
    Set_Color(TControl(Sender).tag, ColorDialog1.Color);
end;

procedure tfrm_structures_config.combo_background_change(Sender: TObject);
begin
  if combo_background.ItemIndex = 0 then
  begin

    Label1.Font.color := fdefaultText;
    Label7.font.color := fequal_text;
    Label2.font.color := fdifferent_text;
    label3.font.color := fgroupequal_text;
    Label9.font.color := fgroupdifferent_text;
    groupbox1.Color := clWindow;
  end
  else
  begin

    Label1.Font.color := fselected_default_text;
    Label7.font.color := fselected_equal_text;
    Label2.font.color := fselected_different_text;
    label3.font.color := fselected_group_equal_text;
    Label9.font.color := fselected_group_different_text;
    groupbox1.color := clHighlight;
  end;
end;

procedure tfrm_structures_config.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin

end;

procedure tfrm_structures_config.Button1Click(Sender: TObject);
var
  reg: TRegistry;
  autosize: integer;
begin
  autosize := StrToInt(edt_autostructsize.Text);
  maxautoexpandlevel := StrToInt(edt_max_auto_expand_level.Text);

  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData', True) then
    begin

      reg.WriteInteger('Default Color', defaultText);
      reg.WriteInteger('Match Color', equal_text);
      reg.WriteInteger('No Match Color', different_text);
      reg.WriteInteger('All Match Color Same', groupequal_text);
      reg.WriteInteger('All Match Color Diff', group_different_text);

      reg.WriteInteger('Selected Default Color', selected_default_text);
      reg.WriteInteger('Selected Match Color', selected_equal_text);
      reg.WriteInteger('Selected No Match Color', selected_different_text);
      reg.WriteInteger('Selected All Match Color Same', selected_group_equal_text);
      reg.WriteInteger('Selected All Match Color Diff', selectedgroup_different_text);

      reg.WriteBool('Autocreate', cb_auto_create.Checked);
      reg.WriteInteger('Autocreate Size', autosize);
      reg.WriteBool('Autodestroy', cb_auto_destroy_local.Checked);
      reg.WriteBool('Don''t save local', cb_do_not_save_local.Checked);
      reg.WriteBool('Autofill', cb_auto_fill_gaps.Checked);
      reg.WriteBool('DefaultHex', cb_default_hex.Checked);

      reg.writeBool('Autoguess Custom Types', cb_auto_guess_custom_types.Checked);
      reg.WriteInteger('Max Auto-Expand Level', maxautoexpandlevel);
      reg.writeBool('Position Addresses Over Columns',
        self.cb_position_addresses_over_columns.Checked);

      if customfont then
      begin
        if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData\Font' + darkmodestring, True) then
          save_font_to_registry(groupbox1.Font, reg);
      end;
    end;
  finally
    reg.Free;
  end;

  modalresult := mrOk;

end;

procedure tfrm_structures_config.Button3Click(Sender: TObject);
var
  i: integer;
  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
begin
  font_dialog1.font.Assign(groupbox1.Font);
  if font_dialog1.Execute then
  begin
    groupbox1.font.Assign(font_dialog1.font);

    groupbox1.AutoSize := False;
    groupbox1.AutoSize := True;

    autosize := False;
    autosize := True;

    {$ifdef windows}
    cbi.cbSize:=sizeof(cbi);
    if GetComboBoxInfo(combo_background.Handle, @cbi) then
    begin
      i:=cbi.rcButton.Bottom-cbi.rcButton.Top;
      panel5.autosize:=false;
      panel5.clientheight:=i;
    end;
    {$endif}

    fcustomfont := True;
  end;
end;

procedure tfrm_structures_config.FormCreate(Sender: TObject);
var
  reg: tregistry;
begin

  maxautoexpandlevel := 1;
  defaultText := clWindowText;
  equal_text := clGreen;
  different_text := clRed;
  groupequal_text := clBlue;
  group_different_text := $640064;

  selected_default_text := InvertColor(defaultText);
  selected_equal_text := InvertColor(equal_text);
  selected_different_text := InvertColor(different_text);
  selected_group_equal_text := InvertColor(groupequal_text);
  selectedgroup_different_text := InvertColor(group_different_text);

  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData', False) then
    begin
      if reg.ValueExists('Default Color') then defaultText := reg.ReadInteger('Default Color');
      if reg.ValueExists('Match Color') then equal_text := reg.ReadInteger('Match Color');
      if reg.ValueExists('No Match Color') then different_text := reg.ReadInteger('No Match Color');
      if reg.ValueExists('All Match Color Same') then
        groupequal_text := reg.ReadInteger('All Match Color Same');
      if reg.ValueExists('All Match Color Diff') then
        group_different_text := reg.ReadInteger('All Match Color Diff');

      if reg.ValueExists('Selected Default Color') then
        selected_default_text := reg.ReadInteger('Selected Default Color');
      if reg.ValueExists('Selected Match Color') then
        selected_equal_text := reg.ReadInteger('Selected Match Color');
      if reg.ValueExists('Selected No Match Color') then
        selected_different_text := reg.ReadInteger('Selected No Match Color');
      if reg.ValueExists('Selected All Match Color Same') then
        selected_group_equal_text := reg.ReadInteger('Selected All Match Color Same');
      if reg.ValueExists('Selected All Match Color Diff') then
        selectedgroup_different_text := reg.ReadInteger('Selected All Match Color Diff');

      if reg.ValueExists('Autocreate') then cb_auto_create.Checked := reg.ReadBool('Autocreate');
      if reg.ValueExists('Autocreate Size') then
        edt_autostructsize.Text := IntToStr(reg.ReadInteger('Autocreate Size'));
      if reg.ValueExists('Autodestroy') then
        cb_auto_destroy_local.Checked := reg.ReadBool('Autodestroy');
      if reg.ValueExists('Don''t save local') then
        cb_do_not_save_local.Checked := reg.ReadBool('Don''t save local');
      if reg.ValueExists('Autofill') then cb_auto_fill_gaps.Checked := reg.ReadBool('Autofill');
      if reg.ValueExists('DefaultHex') then cb_default_hex.Checked := reg.ReadBool('DefaultHex');
      if reg.ValueExists('Autoguess Custom Types') then
        cb_auto_guess_custom_types.Checked := reg.ReadBool('Autoguess Custom Types');
      if reg.ValueExists('Max Auto-Expand Level') then
        maxautoexpandlevel := reg.ReadInteger('Max Auto-Expand Level');
      if reg.ValueExists('Position Addresses Over Columns') then
        cb_position_addresses_over_columns.Checked := reg.ReadBool('Position Addresses Over Columns');

      if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData\Font' + darkmodestring, False) then
      begin
        load_font_from_registry(groupbox1.Font, reg);
        fcustomfont := True;
      end;

    end;
  finally
    reg.Free;
  end;

  combo_background.Items.Clear;
  combo_background.Items.Add(rs_normal);
  combo_background.Items.Add(rs_highlighted);
  combo_background.ItemIndex := 0;

  edt_max_auto_expand_level.Text := IntToStr(maxautoexpandlevel);
end;

procedure tfrm_structures_config.color_click(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
begin
end;

procedure tfrm_structures_config.FormDestroy(Sender: TObject);
begin

end;

procedure tfrm_structures_config.color2_click(Sender: TObject);
var
  i: integer;
begin
  i := combo_background.ItemIndex * 5;
  ColorDialog1.Color := Get_Color(TControl(Sender).tag + i);
  if ColorDialog1.Execute then
    Set_Color(TControl(Sender).tag + i, ColorDialog1.Color);

  GroupBox1.ReAlign;
  groupbox1.Refresh;
end;

initialization
  {$I frmstructuresconfigunit.lrs}

end.
