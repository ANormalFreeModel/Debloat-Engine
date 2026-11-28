unit CEListviewItemEditor;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, ExtCtrls, propedits, Math, betterControls;

type

  tfrm_ce_listview_item_editor = class(TForm)
    btnDelete: TButton;
    btnCancel: TButton;
    btnOk: TButton;
    btn_add_item: TButton;
    btn_add_sub_item: TButton;
    edtText: TEdit;
    lblText: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    TreeView1: TTreeView;
    procedure btn_add_item_click(Sender: TObject);
    procedure btn_add_sub_item_click(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnOkClick(Sender: TObject);
    procedure edt_text_change(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure TreeView1Change(Sender: TObject; Node: TTreeNode);
    procedure TreeView1SelectionChanged(Sender: TObject);
  private
    c: TWinControl;
  public
    procedure setControl(wc: TWincontrol);
  end;

  tce_list_view_items_property_editor = class(TClassPropertyEditor)
  public
    procedure Edit; override;
    function GetAttributes: TPropertyAttributes; override;
  end;

implementation

{$R *.lfm}

uses ceguicomponents;

procedure tfrm_ce_listview_item_editor.btnOkClick(Sender: TObject);
var
  lv: tce_list_view;
  lvi: Tlistitem;
  i: integer;

  tn: TTreenode;
begin

  lv := tce_list_view(c);

  lv.Items.Clear;

  tn := treeview1.Items.GetFirstNode;
  while tn <> nil do
  begin
    lvi := lv.items.add;
    lvi.Caption := tn.Text;

    i := 0;
    for i := 0 to tn.Count - 1 do
      lvi.SubItems.Add(tn[i].Text);

    tn := tn.GetNextSibling;
  end;

  modalresult := mrOk;
end;

procedure tfrm_ce_listview_item_editor.edt_text_change(Sender: TObject);
begin
  if treeview1.selected <> nil then
    treeview1.Selected.Text := edtText.Text;
end;

procedure tfrm_ce_listview_item_editor.FormShow(Sender: TObject);
var
  i: integer;
begin
  i := max(btnOk.Width, btnCancel.Width);
  btnok.Width := i;
  btnCancel.Width := i;
end;

procedure tfrm_ce_listview_item_editor.TreeView1Change(Sender: TObject; Node: TTreeNode);
begin

end;

procedure tfrm_ce_listview_item_editor.TreeView1SelectionChanged(Sender: TObject);
begin
  btn_add_sub_item.Enabled := treeview1.selected <> nil;
  btnDelete.Enabled := treeview1.selected <> nil;
end;

procedure tfrm_ce_listview_item_editor.btn_add_item_click(Sender: TObject);
var
  tn: TTreeNode;
begin
  tn := treeview1.items.Add(nil, edtText.Text);
  tn.selected := True;
  treeview1.MakeSelectionVisible;
end;

procedure tfrm_ce_listview_item_editor.btn_add_sub_item_click(Sender: TObject);
var
  tn: TTreeNode;
begin
  tn := treeview1.selected;

  if tn <> nil then
  begin
    while tn.Parent <> nil do
      tn := tn.parent;

    tn := treeview1.items.AddChild(tn, edtText.Text);
    tn.selected := True;
    treeview1.MakeSelectionVisible;
  end;
end;

procedure tfrm_ce_listview_item_editor.btnDeleteClick(Sender: TObject);
begin
  if treeview1.selected <> nil then
    treeview1.Selected.Delete;
end;

procedure tfrm_ce_listview_item_editor.setControl(wc: twincontrol);
var
  lv: tce_list_view;
  i, j: integer;

  tn: TTreeNode;
begin
  c := wc;

  lv := tce_list_view(wc);

  treeview1.Items.Clear;

  for i := 0 to lv.items.Count - 1 do
  begin
    tn := treeview1.items.Add(nil, lv.Items[i].Caption);
    for j := 0 to lv.items[i].SubItems.Count - 1 do
      treeview1.Items.AddChild(tn, lv.items[i].SubItems[j]);
  end;
end;

procedure tce_list_view_items_property_editor.Edit;
var
  lv: tce_list_view;
begin
  lv := tce_list_view(GetComponent(0));

  with tfrm_ce_listview_item_editor.Create(application) do
  begin
    setControl(lv);
    if showmodal = mrOk then
      modified;

    Free;
  end;
end;

function tce_list_view_items_property_editor.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paReadOnly, paRevertable];
end;

end.
