unit frmStructuresNewStructureUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  Registry, LCLType, ExtCtrls, betterControls;

type

  tfrm_structures_new_structure = class(TForm)
    btnCancel: TButton;
    btnOk: TButton;
    cb_use_auto_types: TCheckBox;
    cb_guess_field_types: TCheckBox;
    edt_guess_size: TEdit;
    edt_struct_name: TEdit;
    label_structure_size: TLabel;
    label_structure_name: TLabel;
    Panel1: TPanel;
    procedure btnOkClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);

    function get_struct_name: string;
    procedure set_struct_name(v: string);
    function get_use_auto_types: boolean;
    function get_guess_field_types: boolean;
    function get_guess_size: integer;
    procedure set_guess_size(v: integer);
  private
  public
    property struct_name: string read get_struct_name write set_struct_name;
    property use_auto_types: boolean read get_use_auto_types;
    property guess_field_types: boolean read get_guess_field_types;
    property guess_size: integer read get_guess_size write set_guess_size;
  end;

implementation

uses mainunit2;

resourcestring
  rs_window_title = 'New Structure';
  rs_use_auto_types_if_available = 'Use Auto Types If Available';
  rs_guess_field_types = 'Guess Field Types';
  rs_structure_name = 'Structure Name:';
  rsSize = 'Size:';

  {$R *.lfm}

procedure tfrm_structures_new_structure.set_struct_name(v: string);
begin
  self.edt_struct_name.Text := v;
end;

function tfrm_structures_new_structure.get_struct_name: string;
begin
  Result := self.edt_struct_name.Text;
end;

function tfrm_structures_new_structure.get_use_auto_types: boolean;
begin
  Result := self.cb_use_auto_types.Checked;
end;

function tfrm_structures_new_structure.get_guess_field_types: boolean;
begin
  Result := self.cb_guess_field_types.Checked;
end;

function tfrm_structures_new_structure.get_guess_size: integer;
begin
  try
    Result := StrToInt(self.edt_guess_size.Text);
  except
    On E: EConvertError do
      Result := -1;
  end;
end;

procedure tfrm_structures_new_structure.set_guess_size(v: integer);
begin
  self.edt_guess_size.Text := Format('%d', [v]);
end;

procedure tfrm_structures_new_structure.btnOkClick(Sender: TObject);
var
  reg: TRegistry;
begin
  reg := tregistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData', True) then
    begin
      reg.WriteBool('Use Auto Types', use_auto_types);
      reg.WriteBool('Guess Field Types', guess_field_types);
      reg.WriteInteger('Guess Size', guess_size);
    end;
  finally
    reg.Free;
  end;

  modalresult := mrOk;
end;

procedure tfrm_structures_new_structure.FormCreate(Sender: TObject);
var
  reg: TRegistry;
begin
  reg := TRegistry.Create;
  try
    self.Caption := rs_window_title;
    self.label_structure_name.Caption := rs_structure_name;
    self.label_structure_size.Caption := rsSize;
    self.cb_use_auto_types.Caption := rs_use_auto_types_if_available;
    self.cb_guess_field_types.Caption := rs_guess_field_types;

    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKey('\Software\' + strDebloatEngine + '\DissectData', False) then
    begin
      if reg.ValueExists('Use Auto Types') then self.cb_use_auto_types.Checked :=
          reg.ReadBool('Use Auto Types')
      else
        self.cb_use_auto_types.Checked := True;
      if reg.ValueExists('Guess Field Types') then
        self.cb_guess_field_types.Checked := reg.ReadBool('Guess Field Types')
      else
        self.cb_guess_field_types.Checked := True;
      if reg.ValueExists('Guess Size') then self.edt_guess_size.Text :=
          Format('%d', [reg.ReadInteger('Guess Size')])
      else
        guess_size := 4096;
      if (guess_size <= 0) then guess_size := 4096;
    end;
  finally
    reg.Free;
  end;
end;

procedure tfrm_structures_new_structure.FormShow(Sender: TObject);
begin
  self.edt_struct_name.SelectAll;
  self.ActiveControl := self.edt_struct_name;
end;

end.
