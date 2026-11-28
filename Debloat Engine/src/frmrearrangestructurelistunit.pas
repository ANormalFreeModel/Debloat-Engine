unit frmRearrangeStructureListUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  Buttons, StdCtrls, Menus, betterControls;

type

  tfrm_rearrange_structure_list = class(TForm)
    lb_structlist: TListBox;
    MenuItem1: TMenuItem;
    Panel4: TPanel;
    PopupMenu1: TPopupMenu;
    spb_down: TSpeedButton;
    spb_up: TSpeedButton;
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormShow(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure spb_down_click(Sender: TObject);
    procedure spb_up_click(Sender: TObject);
  private
  public
    procedure updateList;
  end;

implementation

{$R *.lfm}

uses StructuresFrm2;

procedure tfrm_rearrange_structure_list.updatelist;
var
  i: integer;
begin
  for i := 0 to dissected_structs.Count - 1 do
    lb_structlist.Items.AddObject(t_dissected_struct(dissected_structs[i]).Name,
      dissected_structs[i]);
end;

procedure tfrm_rearrange_structure_list.FormShow(Sender: TObject);
begin
  updatelist;
end;

procedure tfrm_rearrange_structure_list.MenuItem1Click(Sender: TObject);
var
  s: t_dissected_struct;
  i: integer;
begin
  if MessageDlg('are you sure you wish to delete the selection?', mtConfirmation,
    [mbYes, mbNo], 0) = mrYes then
  begin
    for i := dissected_structs.Count - 1 downto 0 do
      if lb_structlist.Selected[i] then
      begin
        s := t_dissected_struct(lb_structlist.Items.Objects[i]);
        s.Free;
      end;

    lb_structlist.DeleteSelected;
  end;
end;

procedure tfrm_rearrange_structure_list.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var
  i: integer;
begin
  if lb_structlist.Count <> dissected_structs.Count then exit;

  for i := 0 to dissected_structs.Count - 1 do
    dissected_structs[i] := lb_structlist.Items.Objects[i];

  for i := 0 to frm_structures2.Count - 1 do
    tfrm_structures2(frm_structures2[i]).on_struct_list_change;
end;

procedure tfrm_rearrange_structure_list.spb_down_click(Sender: TObject);
var
  i: integer;
begin
  for i := lb_structlist.items.Count - 2 downto 0 do
  begin
    if lb_structlist.Selected[i] then
    begin
      lb_structlist.selected[i] := False;
      lb_structlist.Items.Exchange(i, i + 1);
      lb_structlist.selected[i + 1] := True;
    end;

  end;

end;

procedure tfrm_rearrange_structure_list.spb_up_click(Sender: TObject);
var
  i: integer;
begin
  for i := 1 to lb_structlist.items.Count - 1 do
  begin
    if lb_structlist.Selected[i] then
    begin
      lb_structlist.selected[i] := False;
      lb_structlist.Items.Exchange(i, i - 1);
      lb_structlist.selected[i - 1] := True;
    end;

  end;

end;

end.
