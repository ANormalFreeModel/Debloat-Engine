unit frmMemrecComboboxUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, MemoryRecordUnit, Math, betterControls;

type

  tfrm_memrec_combobox = class(TForm)
    btnCancel: TButton;
    btnOk: TButton;
    cb_memrec_combobox: TComboBox;
    Label1: TLabel;
    Panel1: TPanel;
    procedure btnOkClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    valuelist: TStringList;
    memrec: t_memory_record;
    function getValue: string;
  public
    constructor Create(memrec: t_memory_record);
    property Value: string read getValue;
  end;

var
  frm_memrec_combobox: tfrm_memrec_combobox;

implementation

{$R *.lfm}

procedure tfrm_memrec_combobox.FormDestroy(Sender: TObject);
begin
  if valuelist <> nil then
    FreeAndNil(valuelist);
end;

procedure tfrm_memrec_combobox.FormShow(Sender: TObject);
var
  i, maxwidth: integer;
begin
  maxwidth := clientwidth;
  for i := 0 to cb_memrec_combobox.Items.Count - 1 do
    maxwidth := max(maxwidth, cb_memrec_combobox.Canvas.TextWidth(cb_memrec_combobox.items[i]));

  if maxwidth <> clientwidth then
    Constraints.MinWidth := maxwidth + 16;
end;

procedure tfrm_memrec_combobox.btnOkClick(Sender: TObject);
begin
  if (cb_memrec_combobox.ItemIndex = -1) and memrec.drop_down_read_only then
    modalresult := mrCancel
  else
    modalresult := mrOk;
end;

function tfrm_memrec_combobox.getValue: string;
begin
  if cb_memrec_combobox.ItemIndex <> -1 then
    Result := valuelist[cb_memrec_combobox.ItemIndex]
  else
    Result := cb_memrec_combobox.Text;
end;

constructor tfrm_memrec_combobox.Create(memrec: t_memory_record);
var
  i: integer;
  maxwidth: integer;
begin
  inherited Create(application);

  if memrec.drop_down_read_only then
    cb_memrec_combobox.style := csDropDownList;

  valuelist := TStringList.Create;
  for i := 0 to memrec.DropDownCount - 1 do
  begin
    if (memrec.drop_down_value[i] = '*') and (i = memrec.DropDownCount - 1) then break;

    valuelist.add(memrec.drop_down_value[i]);
    if memrec.drop_down_description_only then
      cb_memrec_combobox.Items.Add(memrec.drop_down_description[i])
    else
      cb_memrec_combobox.Items.add(memrec.drop_down_value[i] + ' : ' +
        memrec.drop_down_description[i]);
  end;

  i := memrec.get_current_drop_down_index;
  if (i = -1) and (not memrec.drop_down_read_only) then
    cb_memrec_combobox.Text := memrec.Value
  else
    cb_memrec_combobox.ItemIndex := i;

  self.memrec := memrec;

  cb_memrec_combobox.DropDownCount := min(16, cb_memrec_combobox.items.Count);

end;

end.
