unit frmStructures2ElementInfoUnit;

{$mode delphi}

interface

uses
  {$ifdef windows}windows,{$endif}Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, cefuncproc, StructuresFrm2, vartypestrings, Math, CustomTypeHandler,
  commonTypeDefs, betterControls;

resourcestring
  rs_s2ei_local_struct = 'Local struct:';
  rs_s2ei_if_you_continue_the_old_locally_defined_type =
    'If you continue the old locally defined type %s will be deleted. Continue? (Tip: You can make this type into a global type so it can be re-used over again)';
  rs_undefined = 'Undefined';
  rs_must_select_structure = 'For a nested structure you must select a predefined'
    + ' structure';

type

  tfrm_structures2_element_info = class(TForm)
    Button1: TButton;
    Button2: TButton;
    cb_struct_type: TComboBox;
    cbType: TComboBox;
    cb_hexadecimal: TCheckBox;
    cb_signed: TCheckBox;
    cb_expand_changes_address: TCheckBox;
    cb_nested_structure: TCheckBox;
    ColorDialog1: TColorDialog;
    edt_byte_size: TEdit;
    edt_childstart: TEdit;
    edtDescription: TEdit;
    edt_offset: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    lbl_offset_into: TLabel;
    pnl_background: TPanel;
    procedure Button1Click(Sender: TObject);
    procedure cb_hexadecimal_change(Sender: TObject);
    procedure cb_nested_structure_change(Sender: TObject);
    procedure cb_signed_change(Sender: TObject);
    procedure cb_struct_type_change(Sender: TObject);
    procedure cbTypeChange(Sender: TObject);
    procedure edt_byte_size_change(Sender: TObject);
    procedure edt_childstart_change(Sender: TObject);
    procedure edt_description_change(Sender: TObject);
    procedure edt_offset_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure pnl_background_click(Sender: TObject);
  private
    fOffset: integer;
    fbytesize: integer;
    Fchildstructstart: integer;
    local_child: t_dissected_struct;
    procedure setOffset(i: integer);
    function getOffset: integer;
    procedure setDescription(d: string);
    function getDescription: string;
    procedure set_hexadecimal(state: boolean);
    function get_hexadecimal: boolean;
    procedure setSigned(state: boolean);
    function get_signed: boolean;
    {$ifdef NESTEDSTRUCTURES}
    procedure set_nested(state: boolean);
    function getNested: boolean;
    {$endif}
    procedure setVariableType(vt: t_variable_type);
    function get_variable_type: t_variable_type;
    procedure set_custom_type(ct: t_custom_type);
    function get_custom_type: t_custom_type;
    procedure setBytesize(i: integer);
    function getBytesize: integer;
    procedure setBackgroundColor(c: TColor);
    function getBackgroundColor: TColor;
    procedure set_child_struct(s: t_dissected_struct);
    function get_child_struct: t_dissected_struct;
    procedure set_child_struct_start(o: integer);
    function get_child_struct_start: integer;

    function get_expand_changed_address: boolean;
    procedure set_expand_changedaddress(s: boolean);
    procedure fill_structure_list;
  public
    changed_description: boolean;
    changed_offset: boolean;
    changed_hexadecimal: boolean;
    changed_signed: boolean;
    changed_vartype: boolean;
    changed_byte_size: boolean;
    changed_background_color: boolean;
    changed_child_struct: boolean;
    changedchild_struct_start: boolean;

    property description: string read getDescription write setDescription;
    property offset: integer read getOffset write setOffset;
    property hexadecimal: boolean read get_hexadecimal write set_hexadecimal;
    property signed: boolean read get_signed write setsigned;
    {$ifdef NESTEDSTRUCTURES}
    property nested: boolean read getNested write set_nested;
    {$endif}
    property vartype: t_variable_type read get_variable_type write setVariableType;
    property customtype: t_custom_type read get_custom_type write set_custom_type;
    property bytesize: integer read getBytesize write setBytesize;
    property backgroundColor: TColor read getBackgroundColor write setBackgroundColor;
    property child_struct: t_dissected_struct read get_child_struct write set_child_struct;
    property child_struct_start: integer read get_child_struct_start write set_child_struct_start;
    property expand_changes_address: boolean read get_expand_changed_address
      write set_expand_changedaddress;
  end;

var
  frm_structures2_element_info: tfrm_structures2_element_info;

implementation

{$R *.lfm}

uses ProcessHandlerUnit;

const
  TYPEINDEX_BYTE = 0;
  TYPEINDEX_WORD = 1;
  TYPEINDEX_DWORD = 2;
  TYPEINDEX_QWORD = 3;
  TYPEINDEX_SINGLE = 4;
  TYPEINDEX_DOUBLE = 5;
  TYPEINDEX_STRING = 6;
  TYPEINDEX_WIDESTRING = 7;
  TYPEINDEX_AOB = 8;
  TYPEINDEX_POINTER = 9;

procedure tfrm_structures2_element_info.set_child_struct_start(o: integer);
begin
  Fchildstructstart := o;
  edt_childstart.Text := inttohex(o, 1);
end;

procedure tfrm_structures2_element_info.set_child_struct(s: t_dissected_struct);
var
  i: integer;
begin
  if s <> nil then
    cb_expand_changes_address.Enabled := True;

  fill_structure_list;
  for i := 0 to cb_struct_type.items.Count - 1 do
    if cb_struct_type.Items.Objects[i] = s then
    begin
      cb_struct_type.ItemIndex := i;
      exit;
    end;

  local_child := s;
  cb_struct_type.ItemIndex := cb_struct_type.Items.AddObject(rs_s2ei_local_struct + s.Name, s);

end;

function tfrm_structures2_element_info.get_child_struct: t_dissected_struct;
begin
  Result := t_dissected_struct(cb_struct_type.Items.Objects[cb_struct_type.ItemIndex]);
end;

function tfrm_structures2_element_info.get_expand_changed_address: boolean;
begin
  Result := cb_expand_changes_address.Checked;
end;

procedure tfrm_structures2_element_info.set_expand_changedaddress(s: boolean);
begin
  cb_expand_changes_address.Checked := s;
end;

function tfrm_structures2_element_info.get_child_struct_start: integer;
begin
  if vartype = vtPointer then
    Result := Fchildstructstart
  else
    Result := 0;
end;

procedure tfrm_structures2_element_info.setBytesize(i: integer);
begin
  if vartype in [vtString, vtUnicodeString, vt_byte_array] then
  begin
    edt_byte_size.Text := IntToStr(i);
    fbytesize := i;
  end;
end;

function tfrm_structures2_element_info.getBytesize: integer;
begin

  case vartype of
    vt_byte: Result := 1;
    vt_word: Result := 2;
    vt_dword: Result := 4;
    vtQWord: Result := 8;
    vt_single: Result := 4;
    vt_double: Result := 8;
    vtPointer: Result := processhandler.pointersize;
    else
      Result := fbytesize;
  end;

end;

procedure tfrm_structures2_element_info.setBackgroundColor(c: TColor);
begin
  pnl_background.Color := c;
end;

function tfrm_structures2_element_info.getBackgroundColor: TColor;
begin
  Result := pnl_background.color;
end;

procedure tfrm_structures2_element_info.setVariableType(vt: t_variable_type);
begin
  case vt of
    vt_byte: cbType.ItemIndex := TYPEINDEX_BYTE;
    vt_word: cbType.ItemIndex := TYPEINDEX_WORD;
    vt_dword: cbType.ItemIndex := TYPEINDEX_DWORD;
    vtQWord: cbType.ItemIndex := TYPEINDEX_QWORD;
    vt_single: cbType.ItemIndex := TYPEINDEX_SINGLE;
    vt_double: cbType.ItemIndex := TYPEINDEX_DOUBLE;
    vtString: cbType.ItemIndex := TYPEINDEX_STRING;
    vtUnicodeString: cbType.ItemIndex := TYPEINDEX_WIDESTRING;
    vt_byte_array: cbType.ItemIndex := TYPEINDEX_AOB;
    vtPointer: cbType.ItemIndex := TYPEINDEX_POINTER;
  end;

  label2.Enabled := vt in [vtString, vtUnicodeString, vt_byte_array];
  edt_byte_size.Enabled := label2.Enabled;

  cbTypeChange(cbType);
end;

function tfrm_structures2_element_info.get_variable_type: t_variable_type;
begin
  case cbType.ItemIndex of
    0: Result := vt_byte;
    1: Result := vt_word;
    2: Result := vt_dword;
    3: Result := vtQword;
    4: Result := vt_single;
    5: Result := vt_double;
    6: Result := vtString;
    7: Result := vtUnicodeString;
    8: Result := vt_byte_array;
    9: Result := vtPointer;
    else
      Result := vt_custom;
  end;
end;

procedure tfrm_structures2_element_info.set_custom_type(ct: t_custom_type);
var
  i: integer;
begin

  if ct <> nil then
  begin
    for i := 9 to cbtype.Items.Count - 1 do
      if cbType.items.Objects[i] = ct then
      begin
        cbType.ItemIndex := i;
        exit;
      end;

    setVariableType(vt_custom);
  end;

end;

function tfrm_structures2_element_info.get_custom_type: t_custom_type;
begin
  Result := nil;
  if (cbType.ItemIndex <> -1) then
    Result := t_custom_type(cbType.Items.Objects[cbType.ItemIndex]);
end;

procedure tfrm_structures2_element_info.set_hexadecimal(state: boolean);
begin
  if state then signed := False;
  cb_hexadecimal.Checked := state;
end;

function tfrm_structures2_element_info.get_hexadecimal: boolean;
begin
  Result := cb_hexadecimal.Checked;
end;

procedure tfrm_structures2_element_info.setSigned(state: boolean);
begin
  if state then hexadecimal := False;
  cb_signed.Checked := state;
end;

function tfrm_structures2_element_info.get_signed: boolean;
begin
  Result := cb_signed.Checked;
end;

{$ifdef NESTEDSTRUCTURES}
procedure tfrm_structures2_element_info.set_nested(state: boolean);
begin
  cb_nested_structure.Checked:=state;
end;

function tfrm_structures2_element_info.getNested: boolean;
begin
  result:=cb_nested_structure.Checked;
end;
{$endif}

procedure tfrm_structures2_element_info.setDescription(d: string);
begin
  edtDescription.Text := d;
end;

function tfrm_structures2_element_info.getDescription: string;
begin
  Result := edtDescription.Text;
end;

procedure tfrm_structures2_element_info.setOffset(i: integer);
begin
  edt_offset.Text := inttohex(i, 1);
  fOffset := i;
end;

function tfrm_structures2_element_info.getOffset: integer;
begin
  Result := fOffset;
end;

procedure tfrm_structures2_element_info.FormCreate(Sender: TObject);
var
  i: integer;
begin
  pnl_background.color := clWindow;

  cb_struct_type.Items.Clear;
  cb_struct_type.items.add(rs_undefined);

  cb_struct_type.ItemIndex := 0;

  cbtype.items.BeginUpdate;
  cbtype.Items.Clear;

  cbtype.items.add(rs_vt_byte);
  cbtype.items.add(rs_vt_word);
  cbtype.items.add(rs_vt_dword);
  cbtype.items.add(rs_vt_qword);
  cbtype.items.add(rs_vt_single);
  cbtype.items.add(rs_vt_double);
  cbtype.items.add(rs_vt_string);
  cbtype.items.add(rs_vt_unicode_string);
  cbtype.items.add(rs_vt_byte_array);
  {$ifdef NESTEDSTRUCTURES}
  cbtype.items.add(rs_vt_pointer_or_nested);
  {$else}
  cbtype.items.add(rs_vt_pointer);
  {$endif}

  for i := 0 to custom_types.Count - 1 do
    cbType.items.AddObject(t_custom_type(custom_types[i]).Name, custom_types[i]);

  cbtype.items.EndUpdate;

  cbType.dropdowncount := min(16, cbType.items.Count);
end;

procedure tfrm_structures2_element_info.FormShow(Sender: TObject);
{$ifdef windows}
var
  i, maxwidth: integer;
{$endif}
begin
  {$ifdef windows}
  maxwidth:=cb_struct_type.width;
  for i:=0 to cb_struct_type.items.count-1 do
    maxwidth:=max(maxwidth, cb_struct_type.Canvas.TextWidth(cb_struct_type.items[i]));

  SendMessage(cb_struct_type.Handle, CB_SETDROPPEDWIDTH, maxwidth+10, 0);
  {$endif}
end;

procedure tfrm_structures2_element_info.pnl_background_click(Sender: TObject);
begin
  if colordialog1.Execute then
  begin
    pnl_background.color := colordialog1.color;
    changed_background_color := True;
  end;
end;

procedure tfrm_structures2_element_info.fill_structure_list;
var
  i: integer;
begin
  if cb_struct_type.Items.Count = 1 then
  begin
    cb_struct_type.Items.BeginUpdate;

    for i := 0 to dissected_structs.Count - 1 do
      cb_struct_type.items.AddObject(t_dissected_struct(dissected_structs[i]).Name,
        dissected_structs[i]);

    cb_struct_type.DropDownCount := min(16, cb_struct_type.items.Count);
    cb_struct_type.items.EndUpdate;
  end;

end;

procedure tfrm_structures2_element_info.cbTypeChange(Sender: TObject);
var
  i: integer;
begin
  i := cbType.ItemIndex;

  edt_byte_size.Visible := i in [TYPEINDEX_STRING, TYPEINDEX_WIDESTRING, TYPEINDEX_AOB];
  edt_byte_size.Enabled := i in [TYPEINDEX_STRING, TYPEINDEX_WIDESTRING, TYPEINDEX_AOB];
  Label2.Visible := edt_byte_size.Visible;

  cb_hexadecimal.Enabled := i in [TYPEINDEX_BYTE, TYPEINDEX_WORD, TYPEINDEX_DWORD,
    TYPEINDEX_QWORD, TYPEINDEX_SINGLE, TYPEINDEX_DOUBLE, TYPEINDEX_AOB];
  cb_signed.Enabled := i in [TYPEINDEX_BYTE, TYPEINDEX_WORD, TYPEINDEX_DWORD,
    TYPEINDEX_QWORD, TYPEINDEX_AOB];

  label5.Enabled := i = TYPEINDEX_POINTER;
  cb_struct_type.Enabled := i = TYPEINDEX_POINTER;
  lbl_offset_into.Enabled := i = TYPEINDEX_POINTER;
  edt_childstart.Enabled := i = TYPEINDEX_POINTER;

  {$ifdef NESTEDSTRUCTURES}
  cb_nested_structure.enabled:=i=TYPEINDEX_POINTER;
  cb_nested_structure.visible:=i=TYPEINDEX_POINTER;
  {$endif}

  if i = TYPEINDEX_POINTER then
  begin
    cb_hexadecimal.Checked := False;
    cb_signed.Checked := False;
  end;

  changed_vartype := True;

  if cb_struct_type.Enabled then
    fill_structure_list;
end;

procedure tfrm_structures2_element_info.edt_byte_size_change(Sender: TObject);
begin
  try
    fbytesize := StrToInt(edt_byte_size.Text);
    edt_byte_size.Font.color := clWindowText;
  except
    edt_byte_size.Font.color := clRed;
  end;

  changed_byte_size := True;
end;

procedure tfrm_structures2_element_info.edt_childstart_change(Sender: TObject);
begin
  try
    Fchildstructstart := StrToInt('$' + edt_childstart.Text);
    edt_childstart.Font.color := clWindowText;
  except
    edt_childstart.Font.color := clRed;
  end;

  changedchild_struct_start := True;
end;

procedure tfrm_structures2_element_info.edt_description_change(Sender: TObject);
begin
  changed_description := True;
end;

procedure tfrm_structures2_element_info.cb_hexadecimal_change(Sender: TObject);
begin
  cb_hexadecimal.OnChange := nil;
  hexadecimal := cb_hexadecimal.Checked;
  cb_hexadecimal.onchange := cb_hexadecimal_change;

  changed_hexadecimal := True;
  ;
end;

procedure tfrm_structures2_element_info.cb_nested_structure_change(Sender: TObject);
var
  selected: integer;
begin
  {$ifdef NESTEDSTRUCTURES}
  changed_vartype:=true;

  if cb_nested_structure.checked then
  begin
    cb_expand_changes_address.enabled:=false;
    cb_expand_changes_address.checked:=false;

    if (cb_struct_type.Items.count>0) and (cb_struct_type.Items[0]=rs_undefined) then
    begin
      selected:=cb_struct_type.itemindex;
      cb_struct_type.Items.Delete(0);
      if selected=0 then
      begin
        cb_struct_type.itemindex:=-1;
        cb_struct_type.Refresh;
      end;
    end;
  end
  else
  begin
    if (cb_struct_type.Items.count=0) or (cb_struct_type.Items[0]<>rs_undefined) then
      cb_struct_type.Items.Insert(0, rs_undefined);

    cb_expand_changes_address.enabled:=true;
  end;

  {$endif}
end;

procedure tfrm_structures2_element_info.Button1Click(Sender: TObject);
begin
  if cb_struct_type.ItemIndex = -1 then
  begin
    MessageDlg(rs_must_select_structure, mtError, [mbOK], 0);
    exit;
  end;

  if (local_child <> nil) and (local_child <> get_child_struct) then
    if MessageDlg(format(rs_s2ei_if_you_continue_the_old_locally_defined_type, [local_child.Name]),
      mtWarning, [mbYes, mbNo], 0) <> mrYes then exit;

  modalresult := mrOk;
end;

procedure tfrm_structures2_element_info.cb_signed_change(Sender: TObject);
begin
  cb_signed.onchange := nil;
  signed := cb_signed.Checked;
  cb_signed.onchange := cb_signed_change;

  changed_signed := True;
end;

procedure tfrm_structures2_element_info.cb_struct_type_change(Sender: TObject);
begin
  changed_child_struct := True;
  cb_expand_changes_address.Enabled :=
    (not cb_nested_structure.Checked) and (cb_struct_type.ItemIndex >= 1);

  if not cb_expand_changes_address.Enabled then
    cb_expand_changes_address.Checked := False;
end;

procedure tfrm_structures2_element_info.edt_offset_change(Sender: TObject);
begin
  try
    fOffset := StrToInt('$' + edt_offset.Text);
    edt_offset.Font.color := clWindowText;
  except
    edt_offset.Font.color := clRed;
  end;

  changed_offset := True;
end;

end.
