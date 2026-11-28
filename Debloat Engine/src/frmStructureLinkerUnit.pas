unit frmStructureLinkerUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  Grids, ExtCtrls, symbolhandler, StructuresFrm2, cefuncproc, newkernelhandler, betterControls;

type

  Tstructinfo = record
    s: t_dissected_struct;
    address: ptruint;
  end;

  pstructinfo = ^Tstructinfo;

  tfrm_structure_linker = class(TForm)
    btnCancel: TButton;
    btn_link: TButton;
    cb_no_exact_matches: TCheckBox;
    cb_override_local: TCheckBox;
    cb_fill_local: TCheckBox;
    Label1: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    sg_structure_address: TStringGrid;
    procedure btn_link_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
  private
    struct: array of Tstructinfo;
    function find_struct_with_address(address: ptruint): pstructinfo;
    procedure fill_in_struct(s: Tstructinfo);
  public
  end;

implementation

{$R *.lfm}

uses ProcessHandlerUnit{$ifdef darwin},macport{$endif};

resourcestring
  str_is_not_a_valid_address = '%s is not a valid address';

procedure tfrm_structure_linker.panel1_resize(Sender: TObject);
begin
  btn_link.left := (panel1.ClientWidth div 2) - (btn_link.Width - 2);
  btnCancel.left := (panel1.ClientWidth div 2) + 2;
end;

procedure tfrm_structure_linker.FormCreate(Sender: TObject);
var
  i, j: integer;
begin

  setlength(struct, dissected_structs.Count);

  sg_structure_address.RowCount := dissected_structs.Count + 1;
  for i := 0 to dissected_structs.Count - 1 do
  begin
    struct[i].s := t_dissected_struct(dissected_structs[i]);
    sg_structure_address.Cells[0, i + 1] := t_dissected_struct(dissected_structs[i]).Name;

    for j := 0 to frm_structures2.Count - 1 do
      if tfrm_structures2(frm_structures2[j]).main_struct = t_dissected_struct(
        dissected_structs[i]) then
      begin

        if tfrm_structures2(frm_structures2[j]).columnCount > 0 then
        begin
          sg_structure_address.Cells[1, i + 1] :=
            IntToHex(tfrm_structures2(frm_structures2[j]).columns[0].Address, 8);
          break;
        end;
      end;
  end;

end;

procedure tfrm_structure_linker.FormShow(Sender: TObject);
begin
  sg_structure_address.Update;
end;

procedure tfrm_structure_linker.btn_link_click(Sender: TObject);
var
  i: integer;
  e: boolean;
  Value: string;
begin
  for i := 0 to length(struct) - 1 do
  begin
    Value := sg_structure_address.Cells[1, i + 1];
    if Value <> '' then
    begin
      struct[i].address := symhandler.get_address_from_name(Value, False, e);
      if e then raise Exception.Create(format(str_is_not_a_valid_address,
          [struct[i].s.Name + ' : ' + sg_structure_address.Cells[1, i + 1]]));
    end
    else
      struct[i].address := 0;
  end;

  for i := 0 to length(struct) - 1 do
    fill_in_struct(struct[i]);

  modalresult := mrOk;
end;

function tfrm_structure_linker.find_struct_with_address(address: ptruint): pstructinfo;
var
  i: integer;
begin
  Result := nil;
  for i := 0 to length(struct) - 1 do
  begin
    if (struct[i].s.Count > 0) then
    begin
      if ((not cb_no_exact_matches.Checked) and (address = struct[i].address)) or
        (InRangeX(address, struct[i].address, struct[i].address + struct[i].s[struct[i].s.Count - 1].Offset))
      then
      begin
        Result := @struct[i];
        exit;
      end;
    end;
  end;
end;

procedure tfrm_structure_linker.fill_in_struct(s: Tstructinfo);
var
  i: integer;
  new_struct: pstructinfo;

  temps: Tstructinfo;
  pvalue: ptruint;
  x: ptruint;
begin
  s.s.beginUpdate;
  try

    for i := 0 to s.s.Count - 1 do
    begin
      if s.s.element[i].is_pointer then
      begin
        pvalue := 0;
        if ReadProcessMemory(processhandle, pointer(s.address + s.s.element[i].Offset),
          @pvalue, processhandler.pointersize, x) then
        begin
          if s.s.element[i].child_struct <> nil then
          begin

            if s.s.element[i].child_struct.is_in_global_struct_list then continue;

            if cb_override_local.Checked then
            begin

              new_struct := find_struct_with_address(pvalue);
              if new_struct <> nil then
              begin
                s.s.element[i].child_struct := new_struct.s;
                s.s.element[i].child_struct_start := pvalue - new_struct.address;
                continue;
              end;
            end;

            if cb_fill_local.Checked then
            begin
              temps.s := s.s.element[i].child_struct;
              temps.address := s.address + s.s.element[i].Offset;
              if ReadProcessMemory(processhandle, pointer(temps.address),
                @temps.address, processhandler.pointersize, x) then
                fill_in_struct(temps);
            end;
          end
          else
          begin
            new_struct := find_struct_with_address(pvalue);

            if new_struct <> nil then
            begin
              s.s.element[i].child_struct := new_struct.s;
              s.s.element[i].child_struct_start := pvalue - new_struct.address;
            end;
          end;

        end;

      end;
    end;

  finally
    s.s.endUpdate;
  end;
end;

end.
