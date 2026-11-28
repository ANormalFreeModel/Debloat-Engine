unit frmSelectionlistunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, betterControls;

type

  t_selection_to_text_event = function(index: integer; list_text: string): string of object;

  tfrm_selection_list = class(TForm)
    Edit1: TEdit;
    ListBox1: TListBox;
    Panel1: TPanel;
    btnOK: TButton;
    Label1: TLabel;
    procedure Edit1Change(Sender: TObject);
    procedure Edit1KeyPress(Sender: TObject; var Key: char);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure list_box1_dbl_click(Sender: TObject);
    procedure list_box1_selection_change(Sender: TObject; User: boolean);
  private
    fcustom_input: boolean;
    f_selection_to_text: t_selection_to_text_event;
    fsearchbox: boolean;

    originalList: TStringList;
    procedure setsearchbox(state: boolean);
    procedure set_custom_input(state: boolean);
    function getSelectedIndex: integer;
    procedure setSelectedIndex(i: integer);
    function getItem(index: integer): string;
    function getSelection: string;
  public
    constructor Create(AOwner: TComponent; function_list: TStrings); overload;
    property ItemIndex: integer read getselectedindex write setSelectedIndex;
    property items[index: integer]: string read getItem;
    property selected: string read getSelection;
    property searchbox: boolean read fsearchbox write setSearchBox;
    property custom_input: boolean read fcustom_input write set_custom_input;
    property selection_to_text: t_selection_to_text_event
      read f_selection_to_text write f_selection_to_text;
  end;

function show_selection_list(owner: TComponent; title, Caption: string;
  list: TStrings; var output: string; allow_custom_input: boolean = False;
  selection_to_text: t_selection_to_text_event = nil; formname: string = ''): integer;

implementation

uses Math, CEFuncProc;

function show_selection_list(owner: TComponent; title, Caption: string;
  list: TStrings; var output: string; allow_custom_input: boolean = False;
  selection_to_text: t_selection_to_text_event = nil; formname: string = ''): integer;
var
  sl: tfrm_selection_list;
begin
  sl := tfrm_selection_list.Create(owner, list);
  sl.Caption := title;
  sl.label1.Caption := Caption;

  if formname <> '' then
    sl.Name := formname;

  sl.searchbox := True;
  sl.custom_input := allow_custom_input;
  sl.selection_to_text := selection_to_text;
  if output <> '' then
    sl.edit1.Text := output;

  Result := -1;
  if sl.ShowModal = mrOk then
  begin
    Result := sl.ListBox1.ItemIndex;

    if allow_custom_input then
      output := sl.Edit1.Text
    else
    begin
      if Result <> -1 then
        output := sl.ListBox1.Items[Result];
    end;

    if Result <> -1 then
      Result := list.IndexOf(output);
  end;

  FreeAndNil(sl);
end;

constructor tfrm_selection_list.Create(AOwner: TComponent; function_list: TStrings);
begin
  inherited Create(AOwner);

  if function_list <> nil then
  begin
    listbox1.Items.AddStrings(function_list);
    originallist := TStringList.Create;
    originallist.AddStrings(function_list);
  end;

  clientwidth := max(clientwidth, canvas.TextWidth('XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX'));
end;

function tfrm_selection_list.getSelection: string;
begin
  Result := '';
  if fcustom_input then
    Result := edit1.Text
  else
  begin
    if listbox1.ItemIndex <> -1 then
      Result := listbox1.items[listbox1.ItemIndex];
  end;
end;

function tfrm_selection_list.getItem(index: integer): string;
begin
  if (index < 0) or (index >= listbox1.Count) then
  begin
    Result := '';
    exit;
  end else
    Result := listbox1.Items[index];

end;

function tfrm_selection_list.getSelectedIndex: integer;
begin
  Result := listbox1.ItemIndex;
end;

procedure tfrm_selection_list.setSelectedIndex(i: integer);
begin
  if i < listbox1.items.Count then
    listbox1.ItemIndex := i;
end;

procedure tfrm_selection_list.list_box1_dbl_click(Sender: TObject);
begin
  if (listbox1.ItemIndex = -1) and (listbox1.items.Count > 0) then
    listbox1.ItemIndex := 0;

  if custom_input or (listbox1.ItemIndex <> -1) then
    modalresult := mrOk;
end;

procedure tfrm_selection_list.Edit1KeyPress(Sender: TObject; var Key: char);
begin
  listbox1.OnSelectionChange := nil;
  listbox1.ItemIndex := -1;
  listbox1.OnSelectionChange := list_box1_selection_change;
end;

procedure tfrm_selection_list.FormCreate(Sender: TObject);
begin

end;

procedure tfrm_selection_list.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_selection_list.FormShow(Sender: TObject);
begin
  if fsearchbox then
    edit1.SetFocus;

  if listbox1.Height < listbox1.ItemHeight * 4 then
    Height := Height + (listbox1.ItemHeight * 4) - listbox1.Height;

  load_form_position(self);
end;

procedure tfrm_selection_list.Edit1Change(Sender: TObject);
var
  i: integer;
  s: integer;
begin
  if edit1.Focused then
  begin
    listbox1.OnSelectionChange := nil;

    if edit1.Text = '' then
    begin
      listbox1.Items.Text := originalList.Text;
      exit;
    end;

    listbox1.Items.BeginUpdate;
    listbox1.Items.Clear;
    s := -1;
    for i := 0 to originalList.Count - 1 do
    begin
      if pos(lowercase(edit1.Text), lowercase(originallist[i])) > 0 then
      begin
        listbox1.items.add(originallist[i]);
        if lowercase(originallist[i]) = lowercase(edit1.Text) then
          s := listbox1.items.Count - 1;
      end;
    end;
    listbox1.Items.EndUpdate;

    listbox1.ItemIndex := s;

    btnok.Enabled := custom_input or (listbox1.ItemIndex <> -1);

    listbox1.OnSelectionChange := list_box1_selection_change;
  end;
end;

procedure tfrm_selection_list.list_box1_selection_change(Sender: TObject; User: boolean);
begin
  if edit1.Focused then exit;

  edit1.OnChange := nil;
  if listbox1.ItemIndex >= 0 then
  begin
    if assigned(f_selection_to_text) then
    begin
      edit1.Text := f_selection_to_text(originalList.indexof(listbox1.Items[listbox1.ItemIndex]),
        listbox1.Items[listbox1.ItemIndex]);
    end
    else
      edit1.Text := listbox1.Items[listbox1.ItemIndex];
  end;
  edit1.OnChange := Edit1Change;

  btnok.Enabled := custom_input or (listbox1.ItemIndex <> -1);
end;

procedure tfrm_selection_list.setsearchbox(state: boolean);
begin
  edit1.Visible := state;
  fsearchbox := state;
end;

procedure tfrm_selection_list.set_custom_input(state: boolean);
begin
  searchbox := True;
  fcustom_input := state;
end;

initialization
  {$i frmselectionlistunit.lrs}

end.
