unit symbolconfigunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, LMessages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, symbolhandler, symbolhandlerstructs, ComCtrls, ExtCtrls,
  Menus, LResources, betterControls;

type

  tfrm_symbolhandler = class(TForm)
    mi_unregister: TMenuItem;
    edt_symbolname: TEdit;
    Label4: TLabel;
    mi_unregister_all: TMenuItem;
    PopupMenu2: TPopupMenu;
    sc_image_list: TImageList;
    Label3: TLabel;
    MenuItem1: TMenuItem;
    Panel1: TPanel;
    Label2: TLabel;
    edt_address: TEdit;
    Button1: TButton;
    Panel2: TPanel;
    Label1: TLabel;
    ListView1: TListView;
    Panel3: TPanel;
    PopupMenu1: TPopupMenu;
    Delete1: TMenuItem;
    Splitter1: TSplitter;
    tv_symbol_groups: TTreeView;
    procedure edt_symbolname_change(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure ListView1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure delete1_click(Sender: TObject);
    procedure ListView1DblClick(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_unregister_all_click(Sender: TObject);
    procedure mi_unregister_click(Sender: TObject);
    procedure tv_symbol_groups_dbl_click(Sender: TObject);
    procedure tv_symbol_groups_expanding(Sender: TObject; Node: TTreeNode;
      var AllowExpansion: boolean);
  private
    updatepart: t_userdefined_symbol_callback_part;
    procedure sym_update;
  public

    procedure refreshlist;
    procedure refresh_symbol_handler_list;
  end;

var
  frm_symbolhandler: tfrm_symbolhandler;

implementation

uses MemoryBrowserFormUnit, cefuncproc, SymbolListHandler;

resourcestring
  rs_are_you_sure_you_want_to_remove_this_symbol_from_the_list =
    'Are you sure you want to remove this symbol from the list?';
  rs_are_you_sure_you_want_to_remove_all_symbols_from_the_list =
    'Are you sure you want to remove all symbols from the list?';

procedure symbol_update(item: t_userdefined_symbol_callback_part = su_userdefined_symbol);
begin

  if frm_symbolhandler <> nil then
  begin
    frm_symbolhandler.updatepart := item;
    if MainThreadID = GetCurrentThreadId then
      frm_symbolhandler.sym_update
    else
      tthread.Queue(tthread.CurrentThread, frm_symbolhandler.sym_update);
  end;
end;

procedure tfrm_symbolhandler.sym_update;
begin
  if updatepart = su_userdefined_symbol then refreshlist;
  if updatepart = su_symbol_list then refresh_symbol_handler_list;
end;

procedure tfrm_symbolhandler.refreshlist;
var
  sl: TStringList;
  i: integer;
  li: tlistitem;
  extradata: ^tuds_enum;
begin
  listview1.Items.Clear;
  sl := TStringList.Create;
  try
    symhandler.enumerate_userdefined_symbols(sl);

    for i := 0 to sl.Count - 1 do
    begin
      li := listview1.Items.Add;
      li.Caption := sl[i];
      extradata := pointer(sl.objects[i]);
      li.SubItems.Add(extradata^.addressstring);

      if not extradata^.do_not_save then
      begin
        if extradata^.allocsize > 0 then
          li.SubItems.Add(inttohex(dword(extradata^.allocsize), 8));
      end;

      freememandnil(extradata);
    end;
  finally
    sl.Free;
  end;
end;

procedure tfrm_symbolhandler.refresh_symbol_handler_list;
var
  sll: TList;
  i: integer;
  sl: t_symbol_list_handler;
  Name: string;
  tn: TTreenode;
begin
  sll := TList.Create;
  symhandler.get_symbol_lists(sll);

  tv_symbol_groups.BeginUpdate;
  tv_symbol_groups.Items.Clear;

  for i := 0 to sll.Count - 1 do
  begin
    sl := sll[i];
    Name := sl.Name;
    if Name = '' then
      Name := 'Unnamed ' + inttohex(ptruint(sl), 8);

    tn := tv_symbol_groups.Items.Add(nil, Name);
    tn.HasChildren := sl.Count > 0;
    tn.Data := sl;
  end;
  tv_symbol_groups.EndUpdate;

  sll.Free;
end;

procedure tfrm_symbolhandler.FormShow(Sender: TObject);
begin
  refreshlist;
  refresh_symbol_handler_list;
  panel2.Width := listview1.Column[0].Width + listview1.Column[1].Width + listview1.Column[2].Width;
end;

procedure tfrm_symbolhandler.edt_symbolname_change(Sender: TObject);
begin

end;

procedure tfrm_symbolhandler.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
  frm_symbolhandler := nil;
end;

procedure tfrm_symbolhandler.Button1Click(Sender: TObject);
var
  symbolname: string;
  address: dword;
  li: tlistitem;
begin
  symbolname := edt_symbolname.Text;

  symhandler.delete_userdefined_symbol(symbolname);
  symhandler.add_userdefined_symbol(edt_address.Text, symbolname);

  edt_symbolname.SetFocus;
  edt_symbolname.SelectAll;
end;

procedure tfrm_symbolhandler.ListView1Click(Sender: TObject);
var
  li: tlistitem;
begin
  if listview1.ItemIndex <> -1 then
  begin
    li := listview1.Items[listview1.ItemIndex];

    edt_symbolname.Text := li.Caption;
    if li.SubItems.Count > 0 then
      edt_address.Text := li.SubItems[0]
    else
      edt_address.Text := '';

  end;
end;

procedure tfrm_symbolhandler.FormCreate(Sender: TObject);
begin
  symhandler.register_userdefined_symbol_callback(@symbol_update);
  load_form_position(self);
end;

procedure tfrm_symbolhandler.delete1_click(Sender: TObject);
begin
  if listview1.ItemIndex <> -1 then
  begin
    if messagedlg(rs_are_you_sure_you_want_to_remove_this_symbol_from_the_list,
      mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      symhandler.delete_userdefined_symbol(listview1.Items[listview1.ItemIndex].Caption);
  end;
end;

procedure tfrm_symbolhandler.ListView1DblClick(Sender: TObject);
begin

  if listview1.ItemIndex <> -1 then
    memory_browser.disassemblerview.top_address :=
      symhandler.get_userdefined_symbol_by_name(listview1.Items[listview1.ItemIndex].Caption);
end;

procedure tfrm_symbolhandler.MenuItem1Click(Sender: TObject);
var
  i: integer;
  list: TStringList;
begin
  if messagedlg(rs_are_you_sure_you_want_to_remove_all_symbols_from_the_list,
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    list := TStringList.Create;
    for i := 0 to ListView1.items.Count - 1 do
      list.add(listview1.items[i].Caption);

    for i := 0 to list.Count - 1 do
      symhandler.delete_userdefined_symbol(list[i]);

    list.Free;

    refreshlist;
  end;
end;

procedure tfrm_symbolhandler.mi_unregister_all_click(Sender: TObject);
var
  i: integer;
  list: TList;
  n: TTreenode;
begin
  list := TList.Create;

  n := tv_symbol_groups.items.GetFirstNode;
  while n <> nil do
  begin
    if n.Data <> nil then
      list.add(n.Data);

    n := n.GetNextSibling;
  end;

  tv_symbol_groups.BeginUpdate;

  for i := 0 to list.Count - 1 do
  begin
    t_symbol_list_handler(list[i]).unregister_list;
    if t_symbol_list_handler(list[i]).refcount = 0 then
      t_symbol_list_handler(list[i]).Free;

  end;

  tv_symbol_groups.EndUpdate;

  list.Free;
end;

procedure tfrm_symbolhandler.mi_unregister_click(Sender: TObject);
var
  n: TTreenode;
  l: t_symbol_list_handler;
begin
  if tv_symbol_groups.Selected <> nil then
  begin
    n := tv_symbol_groups.Selected;
    while n.level > 0 do n := n.Parent;
    if n.Data <> nil then
    begin
      l := t_symbol_list_handler(n.Data);
      l.unregister_list;
      if l.refcount = 0 then
        l.Free;
    end;
  end;
end;

procedure tfrm_symbolhandler.tv_symbol_groups_dbl_click(Sender: TObject);
begin
  if (tv_symbol_groups.Selected <> nil) and (tv_symbol_groups.Selected.level = 1) then
    memory_browser.disassemblerview.top_address := ptruint(tv_symbol_groups.Selected.Data);
end;

procedure tfrm_symbolhandler.tv_symbol_groups_expanding(Sender: TObject;
  Node: TTreeNode; var AllowExpansion: boolean);
var
  l: TStringList;
  sl: t_symbol_list_handler;
  i: integer;

  n: TTreenode;
  address: ptruint;
begin
  if node.Data <> nil then
  begin
    sl := t_symbol_list_handler(node.Data);
    AllowExpansion := True;

    if node.Count = 0 then
    begin

      l := TStringList.Create;
      sl.get_symbol_list(l);

      for i := 0 to l.Count - 1 do
      begin
        address := ptruint(l.objects[i]);
        n := tv_symbol_groups.Items.AddChild(node, inttohex(address, 8) + '-' + l[i]);
        n.Data := pointer(address);
      end;

      l.Free;
    end;

  end;
end;

initialization
  {$i symbolconfigunit.lrs}

end.
