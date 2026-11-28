unit frmDebugSymbolStructureListUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, symbolhandlerstructs, betterControls;

type

  tfrm_debug_symbol_structure_list = class(TForm)
    btn_select: TButton;
    btn_search: TButton;
    edtSearch: TEdit;
    lbl_count: TLabel;
    Label2: TLabel;
    lv_structlist: TListView;
    procedure btn_search_click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_structlist_data(Sender: TObject; Item: TListItem);
    procedure lv_structlist_dbl_click(Sender: TObject);
  private
    foriginallist: TStringList;
    fcurrentlist: TStringList;
    procedure setList(l: TStringList);
    function getList: TStringList;
    function getSelected: tdb_struct_info;
    function getSelectedText: string;
  public
    property list: TStringList read getList write setList;
    property Selected: tdb_struct_info read getSelected;
    property SelectedText: string read getSelectedText;
  end;

implementation

resourcestring
  rs_there_are_structures_in_this_list = 'There are %d structures in this list';

procedure tfrm_debug_symbol_structure_list.setList(l: TStringList);
begin
  foriginallist := l;
  lbl_count.Caption := Format(rs_there_are_structures_in_this_list, [l.Count]);
  lv_structlist.items.Count := l.Count;
end;

function tfrm_debug_symbol_structure_list.getList: TStringList;
begin
  if fcurrentlist <> nil then
    Result := fcurrentlist
  else
    Result := foriginallist;
end;

function tfrm_debug_symbol_structure_list.getSelectedText: string;
begin
  Result := '';
  if lv_structlist.ItemIndex <> -1 then
    Result := list[lv_structlist.ItemIndex];
end;

function tfrm_debug_symbol_structure_list.getSelected: tdb_struct_info;
begin
  Result := nil;
  if lv_structlist.ItemIndex <> -1 then
    Result := tdb_struct_info(list.Objects[lv_structlist.ItemIndex]);
end;

procedure tfrm_debug_symbol_structure_list.lv_structlist_data(Sender: TObject; Item: TListItem);
begin
  if list <> nil then
    item.Caption := list[item.index]
  else
    item.Caption := '?';
end;

procedure tfrm_debug_symbol_structure_list.lv_structlist_dbl_click(Sender: TObject);
begin
  if lv_structlist.ItemIndex <> -1 then
    modalresult := mrOk;
end;

procedure tfrm_debug_symbol_structure_list.FormShow(Sender: TObject);
var
  minwidth, minheight: integer;
  needed: integer;
begin
  autosize := False;
  minwidth := canvas.GetTextWidth('somemodule.someverydescriptiveclassname');

  minheight := canvas.GetTextHeight('qqWwEeRrTtYy') * 15;

  if Width < minwidth then Width := minwidth;

  if lv_structlist.Height < minheight then
  begin
    needed := minheight - lv_structlist.Height;

    Height := Height + needed;
  end;
end;

procedure tfrm_debug_symbol_structure_list.btn_search_click(Sender: TObject);
var
  i: integer;
begin
  if trim(edtSearch.Text) = '' then
  begin
    if fcurrentlist <> nil then
      FreeAndNil(fcurrentlist);

    lv_structlist.items.Count := list.Count;
    exit;
  end;

  if fcurrentlist = nil then
    fcurrentlist := TStringList.Create;

  fcurrentlist.Clear;

  for i := 0 to foriginallist.Count - 1 do
  begin
    if pos(lowercase(edtSearch.Text), lowercase(foriginallist[i])) > 0 then
      fcurrentlist.AddObject(foriginallist[i], foriginallist.Objects[i]);
  end;

  lv_structlist.items.Count := list.Count;
end;

initialization
  {$I frmDebugSymbolStructureListUnit.lrs}

end.
