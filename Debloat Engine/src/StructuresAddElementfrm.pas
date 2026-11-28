unit StructuresAddElementfrm;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, betterControls;

resourcestring
  rs_sae4_bytes = '4 Bytes';
  rs_sae2_bytes = '2 Bytes';

type

  tfrm_structures_add_element = class(TForm)
    cbType: TComboBox;
    cb_pointerto: TCheckBox;
    Button1: TButton;
    Button2: TButton;
    Label1: TLabel;
    edtDescription: TEdit;
    edt_byte_size: TEdit;
    Label2: TLabel;
    edt_offset: TEdit;
    Label3: TLabel;
    procedure Button1Click(Sender: TObject);
    procedure cbTypeChange(Sender: TObject);
    procedure edt_byte_size_change(Sender: TObject);
    procedure edt_offset_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
  public
    bytesize: integer;
  end;

var
  frm_structures_add_element: tfrm_structures_add_element;

implementation

procedure tfrm_structures_add_element.cbTypeChange(Sender: TObject);
var
  s: string;
begin
  if Visible then
  begin
    s := edtDescription.Text;
    if s = 'Dword' then s := rs_sae4_bytes;
    if s = 'Word' then s := rs_sae2_bytes;
    if cbType.Items.IndexOf(s) <> -1 then
      edtDescription.Text := cbType.Items[cbType.ItemIndex];

    bytesize := integer(cbtype.Items.Objects[cbtype.ItemIndex]);
    edt_byte_size.Text := IntToStr(bytesize);
    edt_byte_size.Enabled := (cbtype.ItemIndex = 13) or (cbtype.ItemIndex = 14);
  end;
end;

procedure tfrm_structures_add_element.Button1Click(Sender: TObject);
begin

end;

procedure tfrm_structures_add_element.edt_byte_size_change(Sender: TObject);
begin
  try
    bytesize := StrToInt(edt_byte_size.Text);

    if bytesize > 0 then
      cbtype.Items.Objects[cbtype.ItemIndex] := pointer(ptrint(bytesize));
  except
  end;
end;

procedure tfrm_structures_add_element.edt_offset_change(Sender: TObject);
var
  x: integer;
begin
  button1.Enabled := TryStrToInt('$' + edt_offset.Text, x);
end;

procedure tfrm_structures_add_element.FormCreate(Sender: TObject);
begin

end;

procedure tfrm_structures_add_element.FormShow(Sender: TObject);
begin
  cbTypeChange(self);
end;

initialization
  {$i StructuresAddElementfrm.lrs}

end.
