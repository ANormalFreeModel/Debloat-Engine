unit frmReferencedFunctionsUnit;

{$mode delphi}

interface

uses
  LCLProc, Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ComCtrls,
  StdCtrls, ExtCtrls, Menus, symbolhandler, Clipbrd, betterControls;

type

  tfrm_referenced_functions = class(TForm)
    find_dialog1: TFindDialog;
    mi_find: TMenuItem;
    N1: TMenuItem;
    mi_sort: TMenuItem;
    mi_filter: TMenuItem;
    pm_function_list: TPopupMenu;
    rf_image_list: TImageList;
    lb_reflist: TListBox;
    lv_call_list: TListView;
    MenuItem1: TMenuItem;
    PopupMenu1: TPopupMenu;
    Splitter1: TSplitter;
    procedure find_dialog1_find(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lb_reflist_dbl_click(Sender: TObject);
    procedure lv_call_list_column_click(Sender: TObject; Column: TListColumn);
    procedure lv_call_list_data(Sender: TObject; Item: TListItem);
    procedure lv_call_list_dbl_click(Sender: TObject);
    procedure lv_call_list_select_item(Sender: TObject; Item: TListItem; Selected: boolean);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_find_click(Sender: TObject);
    procedure mi_filter_click(Sender: TObject);
    procedure mi_sort_click(Sender: TObject);
  private
    orig_call_list: TList;

    current_filter: string;
    filteredList: TList;
    procedure load_functionlist;
    function getList: TList;
    property callList: TList read getList;
  public
  end;

var
  frm_referenced_functions: tfrm_referenced_functions;

implementation

{$R *.lfm}

uses DissectCodeThread, MemoryBrowserFormUnit, CEFuncProc;

function tfrm_referenced_functions.getList: TList;
begin
  if filteredList <> nil then
    Result := filteredList
  else
    Result := orig_call_list;
end;

procedure tfrm_referenced_functions.FormShow(Sender: TObject);
begin

  lb_reflist.items.Clear;
  lv_call_list.Items.Clear;
  lv_call_list.Items.Count := 0;

  if dissectcode <> nil then
    load_functionlist;
end;

procedure tfrm_referenced_functions.FormCreate(Sender: TObject);
var
  x: array of integer;
begin
  setlength(x, 0);
  if load_form_position(self, x) then
  begin
    lv_call_list.Width := x[0];
    lv_call_list.Column[0].Width := x[1];
    lv_call_list.Column[1].Width := x[2];
  end;

  {$ifdef darwin}
  mi_find.Shortcut:=TextToShortCut('Meta+F');
  {$endif}
end;

procedure tfrm_referenced_functions.FormDestroy(Sender: TObject);
var
  x: array of integer;
begin
  setlength(x, 3);
  x[0] := lv_call_list.Width;
  x[1] := lv_call_list.Column[0].Width;
  x[2] := lv_call_list.Column[1].Width;
  saveformposition(self, x);
end;

procedure tfrm_referenced_functions.lb_reflist_dbl_click(Sender: TObject);
var
  x: t_dissect_reference;
begin
  if (lb_reflist.ItemIndex <> -1) and (lv_call_list.Selected <> nil) and
    (lv_call_list.Selected.Index < callList.Count) then
  begin
    x := t_dissect_reference(callList[lv_call_list.Selected.index]);

    if lb_reflist.ItemIndex < length(x.references) then
      memory_browser.disassemblerview.selected_address := x.references[lb_reflist.ItemIndex].address;
  end;
end;

function SortByAddress(Item1, Item2: pointer): integer;
begin
  Result := t_dissect_reference(item1).address - t_dissect_reference(item2).address;
end;

function sort_by_reference(Item1, Item2: pointer): integer;
begin
  Result := length(t_dissect_reference(item1).references) - length(
    t_dissect_reference(item2).references);

  if Result = 0 then Result := SortByAddress(Item1, Item2);
end;

procedure tfrm_referenced_functions.lv_call_list_column_click(Sender: TObject;
  Column: TListColumn);
var
  i, j: integer;
begin

  if Column.Index = 0 then
    callList.Sort(SortByAddress)
  else
    callList.Sort(sort_by_reference);

  lv_call_list.Refresh;
end;

procedure tfrm_referenced_functions.lv_call_list_data(Sender: TObject; Item: TListItem);
var
  x: t_dissect_reference;
begin
  if item.index < callList.Count then
  begin
    x := callList[item.index];

    if x.addressname = '' then
      x.addressname := symhandler.get_name_from_address(x.address);

    item.Caption := x.addressname;
    item.SubItems.add(IntToStr(length(x.references)));
  end;
end;

procedure tfrm_referenced_functions.lv_call_list_dbl_click(Sender: TObject);
var
  x: t_dissect_reference;
begin
  if lv_call_list.Selected <> nil then
  begin
    if lv_call_list.Selected.Index < callList.Count then
    begin
      x := t_dissect_reference(callList.Items[lv_call_list.Selected.Index]);
      memory_browser.disassemblerview.selected_address := x.address;
    end;
  end;
end;

procedure tfrm_referenced_functions.lv_call_list_select_item(Sender: TObject;
  Item: TListItem; Selected: boolean);
var
  x: t_dissect_reference;
  i: integer;
begin
  if selected then
  begin
    lb_reflist.Clear;

    if item.index < callList.Count then
    begin
      x := t_dissect_reference(callList.Items[item.index]);
      for i := 0 to length(x.references) - 1 do
      begin
        if x.references[i].addressname = '' then
          x.references[i].addressname := symhandler.get_name_from_address(x.references[i].address);

        lb_reflist.items.add(x.references[i].addressname);
      end;
    end;
  end;
end;

procedure tfrm_referenced_functions.MenuItem1Click(Sender: TObject);
begin
  clipboard.AsText := lb_reflist.Items.Text;
end;

procedure tfrm_referenced_functions.mi_find_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_referenced_functions.mi_filter_click(Sender: TObject);
var
  i: integer;
  item: t_dissect_reference;
begin
  if InputQuery('Referenced functions', 'Filter', current_filter) then
  begin
    if filteredList <> nil then
      FreeAndNil(filteredList);

    if current_filter = '' then
    begin
      lv_call_list.items.Count := callList.Count;
      lv_call_list.refresh;
      exit;
    end;

    filteredlist := TList.Create;
    lv_call_list.items.Count := 0;
    for i := 0 to orig_call_list.Count - 1 do
    begin
      item := t_dissect_reference(orig_call_list.Items[i]);
      if item.addressname = '' then
        item.addressname := symhandler.get_name_from_address(item.address);

      if pos(current_filter, item.addressname) > 0 then
        filteredlist.Add(item);
    end;

    lv_call_list.items.Count := filteredlist.Count;

    lv_call_list.refresh;
  end;

end;

procedure tfrm_referenced_functions.find_dialog1_find(Sender: TObject);
var
  i: integer;
  start: integer;
  item: t_dissect_reference;
begin
  start := lv_call_list.ItemIndex;
  if start = -1 then
    start := 0;

  for i := start to callList.Count - 1 do
  begin
    item := t_dissect_reference(callList[i]);
    if item.addressname = '' then
      item.addressname := symhandler.get_name_from_address(item.address);

    if pos(find_dialog1.FindText, item.addressname) > 0 then
    begin
      lv_call_list.ItemIndex := i;
      lv_call_list.items[i].MakeVisible(False);
      exit;
    end;

  end;

end;

function callist_sort(Item1, Item2: Pointer): integer;
var
  i1, i2: t_dissect_reference;
begin
  i1 := t_dissect_reference(Item1);
  i2 := t_dissect_reference(Item2);

  if i1.addressname = '' then
    i1.addressname := symhandler.get_name_from_address(i1.address);

  if i2.addressname = '' then
    i2.addressname := symhandler.get_name_from_address(i2.address);

  Result := CompareStr(i1.addressname, i2.addressname);
end;

procedure tfrm_referenced_functions.mi_sort_click(Sender: TObject);
begin
  callList.Sort(callist_sort);

  lv_call_list.Refresh;
end;

procedure tfrm_referenced_functions.load_functionlist;
var
  i: integer;
begin
  if filteredList <> nil then
    FreeAndNil(filteredList);

  if orig_call_list <> nil then
  begin

    for i := 0 to orig_call_list.Count - 1 do
      t_dissect_reference(orig_call_list[i]).Free;

    orig_call_list.Clear;
  end
  else
    orig_call_list := TList.Create;

  dissectcode.get_call_list(orig_call_list);
  lv_call_list.Items.Count := orig_call_list.Count;
end;

end.
