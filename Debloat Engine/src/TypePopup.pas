unit TypePopup;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, LResources, MemoryRecordUnit, CEFuncProc, CustomTypeHandler,
  commonTypeDefs, betterControls;

type

  t_type_form = class(TForm)
    bit_panel: TPanel;
    ButtonOK: TButton;
    ButtonCancel: TButton;
    cb_hex: TCheckBox;
    cb_signed: TCheckBox;
    cb_unicode: TCheckBox;
    cbCodePage: TCheckBox;
    length_edit: TEdit;
    bit_length_edit: TEdit;
    Label1: TLabel;
    label_bit6: TLabel;
    label_bit7: TLabel;
    label_bit_length: TLabel;
    label_bit0: TLabel;
    label_bit1: TLabel;
    label_bit2: TLabel;
    label_bit3: TLabel;
    label_bit4: TLabel;
    label_bit5: TLabel;
    label_length: TLabel;
    length_panel: TPanel;
    hex_and_signed_panel: TPanel;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    bit_radio_button0: TRadioButton;
    bit_radio_button1: TRadioButton;
    bit_radio_button2: TRadioButton;
    bit_radio_button3: TRadioButton;
    bit_radio_button4: TRadioButton;
    bit_radio_button5: TRadioButton;
    bit_radio_button6: TRadioButton;
    bit_radio_button7: TRadioButton;
    VarType: TComboBox;
    procedure button_cancel_click(Sender: TObject);
    procedure button_ok_click(Sender: TObject);
    procedure cb_code_page_change(Sender: TObject);
    procedure cb_unicode_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure var_type_change(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    procedure update_type_form;
  public
    nrofrecord: integer;
    memory_record: t_memory_record;
    procedure refresh_custom_types;
    procedure refresh_fields_by_memory_record(memrec: t_memory_record);
  end;

var
  type_form: t_type_form;

implementation

{$ifdef net}
uses Unit2;
{$else}

uses MainUnit, vartypestrings;
{$endif}

resourcestring
  rs_invalid_length = 'Invalid length';

procedure t_type_form.refresh_custom_types;
var
  old: TNotifyEvent;
  i: integer;

  oldtype: string;
begin
  old := VarType.OnChange;
  VarType.OnChange := nil;

  oldtype := vartype.Text;

  i := 0;

  while i < vartype.Items.Count do
  begin
    if vartype.Items.Objects[i] <> nil then
      vartype.Items.Delete(i)
    else
      Inc(i);
  end;

  for i := 0 to custom_types.Count - 1 do
    vartype.Items.AddObject(t_custom_type(custom_types[i]).Name, custom_types[i]);

  i := vartype.Items.IndexOf(oldtype);
  if i <> -1 then
    vartype.ItemIndex := i
  else
    vartype.ItemIndex := 3;

  VarType.OnChange := old;
end;

procedure t_type_form.refresh_fields_by_memory_record(memrec: t_memory_record);
begin

  case memrec.vartype of
    vt_custom: VarType.ItemIndex := VarType.Items.IndexOf(memrec.custom_type_name);

    vt_binary:
    begin
      type_form.VarType.ItemIndex := 0;
      type_form.bit_length_edit.Text := IntToStr(memrec.extra.bit_data.bitlength);

      case memrec.extra.bit_data.Bit of
        0: bit_radio_button0.Checked := True;
        1: bit_radio_button1.Checked := True;
        2: bit_radio_button2.Checked := True;
        3: bit_radio_button3.Checked := True;
        4: bit_radio_button4.Checked := True;
        5: bit_radio_button5.Checked := True;
        6: bit_radio_button6.Checked := True;
        7: bit_radio_button7.Checked := True;
      end;
    end;

    vt_byte: VarType.ItemIndex := 1;
    vt_word: VarType.ItemIndex := 2;
    vt_dword: VarType.ItemIndex := 3;
    vtQword: VarType.ItemIndex := 4;
    vt_single: VarType.ItemIndex := 5;
    vt_double: VarType.ItemIndex := 6;

    vtString:
    begin
      VarType.ItemIndex := 7;
      length_edit.Text := IntToStr(memrec.Extra.stringData.length);
      cb_unicode.Checked := memrec.Extra.stringData.unicode;
      cbCodePage.Checked := memrec.Extra.stringData.codepage;
    end;

    vt_byte_array:
    begin
      length_edit.Text := IntToStr(memrec.Extra.byteData.bytelength);
      VarType.ItemIndex := 8;
      cb_unicode.Visible := False;
      cbCodePage.Visible := False;
    end;
  end;

  if (memrec.vartype = vt_byte) or (memrec.vartype = vt_word) or
    (memrec.vartype = vt_dword) or (memrec.vartype = vtQword) or
    (memrec.vartype = vt_single) or (memrec.vartype = vt_double) or
    (memrec.vartype = vt_byte_array) or ((memrec.VarType = vt_custom) and
    (not memrec.CustomType.script_uses_string)) then
  begin
    cb_hex.Checked := memrec.show_as_hex;
    cb_signed.Checked := memrec.show_as_signed;
  end
  else
  begin
    cb_hex.Checked := False;
    cb_signed.Checked := False;
  end;

end;

procedure t_type_form.update_type_form;
begin

  cb_hex.Enabled := False;
  cb_signed.Enabled := False;

  if Vartype.ItemIndex = 0 then
  begin
    bit_panel.Visible := True;
    length_panel.Visible := False;
    label_length.Visible := False;
    label_bit_length.Visible := True;
    bit_length_edit.Visible := True;
    clientwidth := bit_panel.left + bit_panel.Width + vartype.left;
  end

  else if vartype.ItemIndex in [7, 8] then
  begin
    bit_panel.Visible := False;
    length_panel.Visible := True;
    label_length.Visible := True;
    clientwidth := length_panel.left + length_panel.Width;
    cb_unicode.Visible := vartype.ItemIndex = 7;
    cbCodePage.Visible := cb_unicode.Visible;
    cb_hex.Enabled := vartype.ItemIndex = 8;
  end

  else
  begin
    bit_panel.Visible := False;
    length_panel.Visible := False;
    label_length.Visible := False;

    type_form.Width := vartype.Left + vartype.Width + vartype.left;

    cb_hex.Enabled := True;
    cb_signed.Enabled := True;

  end;
end;

procedure t_type_form.button_cancel_click(Sender: TObject);
begin
  modalresult := mrNo;
end;

procedure t_type_form.button_ok_click(Sender: TObject);
var
  bit, bitl: byte;
  err: integer;
  ct: t_custom_type;
  was_not_aob: boolean;
begin
  err := 0;
  bitl := 0;

  was_not_aob := memory_record.Vartype <> vt_byte_array;

  case Vartype.ItemIndex of
    0: memory_record.VarType := vt_binary;
    1: memory_record.Vartype := vt_byte;
    2: memory_record.Vartype := vt_word;
    3: memory_record.Vartype := vt_dword;
    4: memory_record.Vartype := vtQword;
    5: memory_record.Vartype := vt_single;
    6: memory_record.VarType := vt_double;
    7: memory_record.Vartype := vtString;
    8: memory_record.VarType := vt_byte_array;
    else
    begin
      if Vartype.ItemIndex <> -1 then
      begin
        ct := t_custom_type(vartype.Items.Objects[Vartype.ItemIndex]);
        if ct <> nil then
        begin
          memory_record.VarType := vt_custom;
          memory_record.custom_type_name := ct.Name;
        end;
      end;
    end;
  end;

  err := 0;
  if Vartype.ItemIndex < 7 then
  begin
    if bit_radio_button0.Checked then bit := 0
    else
    if bit_radio_button1.Checked then bit := 1
    else
    if bit_radio_button2.Checked then Bit := 2
    else
    if bit_radio_button3.Checked then Bit := 3
    else
    if bit_radio_button4.Checked then Bit := 4
    else
    if bit_radio_button5.Checked then Bit := 5
    else
    if bit_radio_button6.Checked then Bit := 6
    else
      Bit := 7;
  end
  else
    val(length_edit.Text, bit, err);

  if vartype.ItemIndex = 0 then
    val(bit_length_edit.Text, bitl, err);

  if err > 0 then
    raise Exception.Create(rs_invalid_length);

  if (memory_record.vartype <> vtString) and (memory_record.vartype <> vt_binary) then
  begin
    memory_record.show_as_hex := cb_hex.Checked;
    memory_record.show_as_signed := cb_signed.Checked;
  end
  else
  begin
    memory_record.show_as_hex := False;
    memory_record.show_as_signed := False;
  end;

  if memory_record.vartype = vt_binary then
  begin
    memory_record.Extra.bit_data.Bit := bit;
    memory_record.Extra.bit_data.bitlength := bitl;
  end;

  if memory_record.vartype = vtString then
  begin
    val(length_edit.Text, memory_record.Extra.stringData.length, err);

    memory_record.Extra.stringData.unicode := cb_unicode.Checked;
    memory_record.Extra.stringData.codepage := cbCodePage.Checked;
  end;

  if memory_record.vartype = vt_byte_array then
  begin
    val(length_edit.Text, memory_record.Extra.byteData.bytelength, err);

    if was_not_aob then
      memory_record.show_as_hex := True;
  end;

  modalresult := mrYes;
end;

procedure t_type_form.cb_code_page_change(Sender: TObject);
begin
  if cbCodePage.Checked then cb_unicode.Checked := False;
end;

procedure t_type_form.cb_unicode_change(Sender: TObject);
begin
  if cb_unicode.Checked then cbCodePage.Checked := False;
end;

procedure t_type_form.FormCreate(Sender: TObject);
begin
  VarType.Items.Clear;
  vartype.items.add(rs_vt_binary);
  vartype.items.add(rs_vt_byte);
  vartype.items.add(rs_vt_word);
  vartype.items.add(rs_vt_dword);
  vartype.items.add(rs_vt_qword);
  vartype.items.add(rs_vt_single);
  vartype.items.add(rs_vt_double);
  vartype.items.add(rs_vt_string);
  vartype.items.add(rs_vt_byte_array);
end;

procedure t_type_form.var_type_change(Sender: TObject);
begin
  update_type_form;
end;

procedure t_type_form.FormShow(Sender: TObject);
begin
  length_edit.Constraints.MinWidth := label_length.Width;
  bit_length_edit.Width := length_edit.Width;
  update_type_form;
end;

initialization
  {$i TypePopup.lrs}

end.
