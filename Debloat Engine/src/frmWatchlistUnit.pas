unit frmWatchlistUnit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ValEdit,
  ExtCtrls, ComCtrls, Menus, Clipbrd, NewKernelHandler, commonTypeDefs, strutils,
  ProcessHandlerUnit, byteinterpreter{$ifdef darwin},macport, mactypes{$endif},
  betterControls;

type

  tfrm_watchlist = class(TForm)
    wl_image_list: TImageList;
    lv_watchlist: TListView;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    MenuItem4: TMenuItem;
    miRefresh: TMenuItem;
    MenuItem3: TMenuItem;
    mi_paste_from_clipboard: TMenuItem;
    mi_copy_to_clipboard: TMenuItem;
    mi_copy_to_clipboard_ex: TMenuItem;
    mi_delete_items: TMenuItem;
    mi_edit_item: TMenuItem;
    mi_add_item: TMenuItem;
    pm_watchlist: TPopupMenu;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_watchlist_dbl_click(Sender: TObject);
    procedure menu_item3_click(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);
    procedure mi_delete_items_click(Sender: TObject);
    procedure mi_paste_from_clipboard_click(Sender: TObject);
    procedure mi_copy_to_clipboard_click(Sender: TObject);
    procedure mi_copy_to_clipboard_ex_click(Sender: TObject);
    procedure mi_add_item_click(Sender: TObject);
    procedure mi_edit_item_click(Sender: TObject);
    procedure pm_watchlist_popup(Sender: TObject);
  private
    context: PContext;
  public
    procedure update_context(c: PContext);
    procedure refresh_values;
  end;

var
  frm_watchlist: tfrm_watchlist;

implementation

{$R *.lfm}

uses frmWatchListAddEntryUnit, CEFuncProc, symbolhandler, MemoryBrowserFormUnit;

resourcestring
  rs_unparsable = '<Unparsable>';
  rs_unreadable = '<Unreadable>';

procedure tfrm_watchlist.update_context(c: PContext);
begin
  if processhandler.system_architecture = arch_x86 then
  begin
    context := c;
    refresh_values;
  end;
end;

procedure tfrm_watchlist.refresh_values;
var
  i: integer;
  e: boolean;
  a: ptruint;
  t: integer;

  buf: array [0..511] of byte;
  br: SIZE_T;

  vt: t_variable_type;
begin
  for i := 0 to lv_watchlist.Items.Count - 1 do
  begin

    a := symhandler.get_address_from_name(lv_watchlist.items[i].Caption, False, e, context);

    if e then
      lv_watchlist.Items[i].subitems[0] := rs_unparsable
    else
    begin
      br := 0;
      ReadProcessMemory(processhandle, pointer(a), @buf[0], 512, br);
      if br > 0 then
      begin

        t := integer(ptruint(lv_watchlist.items[i].Data));
        case t of
          1: vt := vt_byte;
          2: vt := vt_word;
          3: vt := vt_dword;
          4: vt := vtQword;
          5: vt := vt_single;
          6: vt := vt_double;
          7: vt := vtString;
          8: vt := vtUnicodeString;
          else
            vt := find_type_of_data(a, @buf[0], 512);
        end;

        lv_watchlist.Items[i].subitems[0] :=
          '<' + inttohex(a, 8) + '>' + DataToString(@buf[0], 512, vt, True);
      end
      else
        lv_watchlist.Items[i].subitems[0] := '<' + inttohex(a, 8) + '>' + rs_unreadable;
    end;
  end;

end;

procedure tfrm_watchlist.mi_edit_item_click(Sender: TObject);
var
  li: TListItem;
begin
  if lv_watchlist.ItemIndex <> -1 then
  begin
    li := lv_watchlist.Items[lv_watchlist.ItemIndex];

    if frm_watch_list_add_entry = nil then
      frm_watch_list_add_entry := tfrm_watch_list_add_entry.Create(self);

    frm_watch_list_add_entry.edt_expression.Text := li.Caption;
    frm_watch_list_add_entry.rg_type.ItemIndex := integer(ptruint(li.Data));

    if frm_watch_list_add_entry.Showmodal = mrOk then
    begin
      li.Caption := frm_watch_list_add_entry.edt_expression.Text;
      li.Data := pointer(ptruint(frm_watch_list_add_entry.rg_type.ItemIndex));
    end;

    refresh_values;
  end;
end;

procedure tfrm_watchlist.mi_add_item_click(Sender: TObject);
var
  li: TListItem;
begin
  if frm_watch_list_add_entry = nil then
    frm_watch_list_add_entry := tfrm_watch_list_add_entry.Create(self);

  if frm_watch_list_add_entry.Showmodal = mrOk then
  begin
    li := lv_watchlist.items.add;
    li.Caption := frm_watch_list_add_entry.edt_expression.Text;
    li.Data := pointer(ptruint(frm_watch_list_add_entry.rg_type.ItemIndex));
    li.SubItems.add('');
  end;

  refresh_values;
end;

procedure tfrm_watchlist.lv_watchlist_dbl_click(Sender: TObject);
begin
  if lv_watchlist.ItemIndex = -1 then
    mi_add_item.click
  else
    mi_edit_item.click;
end;

procedure tfrm_watchlist.menu_item3_click(Sender: TObject);
begin
  refresh_values;
end;

procedure tfrm_watchlist.MenuItem4Click(Sender: TObject);
var
  a: ptruint;
  e: boolean;
begin
  if lv_watchlist.ItemIndex <> -1 then
  begin
    a := symhandler.get_address_from_name(lv_watchlist.items[lv_watchlist.ItemIndex].Caption,
      False, e, context);
    if not e then
    begin
      memory_browser.hexview.Address := a;
      memory_browser.Show;
    end;
  end;
end;

procedure tfrm_watchlist.mi_delete_items_click(Sender: TObject);
var
  i: integer;
begin
  for i := lv_watchlist.items.Count - 1 downto 0 do
    if lv_watchlist.items[i].Selected then
      lv_watchlist.Items[i].Delete;
end;

procedure tfrm_watchlist.mi_paste_from_clipboard_click(Sender: TObject);
var
  i: integer;
  s: TStringList;
  li: TListItem;
  t: string;
  tp: integer;
begin
  s := TStringList.Create;
  s.Text := Clipboard.AsText;

  for i := 0 to s.Count - 1 do
  begin
    t := copy(s[i], rpos(':', s[i]), length(s[i]));
    try
      tp := StrToInt(t);

      li := lv_watchlist.Items.Add;
      li.Caption := copy(s[i], 1, rpos(':', s[i]) - 1);
      li.Data := pointer(ptruint(tp));
      li.SubItems.add('');
    except
    end;
  end;

  s.Free;

  refresh_values;
end;

procedure tfrm_watchlist.mi_copy_to_clipboard_click(Sender: TObject);
var
  i: integer;
  s: TStringList;
begin
  s := TStringList.Create;
  for i := 0 to lv_watchlist.Items.Count - 1 do
    if lv_watchlist.Items[i].Selected then
      s.add(lv_watchlist.items[i].Caption + ':' + IntToStr(ptruint(lv_watchlist.items[i].Data)));

  clipboard.astext := s.Text;
  s.Free;

end;

procedure tfrm_watchlist.mi_copy_to_clipboard_ex_click(Sender: TObject);
var
  i: integer;
  s: TStringList;
begin
  s := TStringList.Create;
  for i := 0 to lv_watchlist.Items.Count - 1 do
    if lv_watchlist.Items[i].Selected then
      s.add(lv_watchlist.items[i].Caption + ' - ' + lv_watchlist.items[i].SubItems[0]);

  clipboard.astext := s.Text;
  s.Free;
end;

procedure tfrm_watchlist.FormCreate(Sender: TObject);
begin
  load_form_position(self);
end;

procedure tfrm_watchlist.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_watchlist.FormShow(Sender: TObject);
begin
  lv_watchlist.Column[0].AutoSize := True;
  lv_watchlist.Column[0].AutoSize := False;
end;

procedure tfrm_watchlist.pm_watchlist_popup(Sender: TObject);
begin
  mi_edit_item.Enabled := lv_watchlist.ItemIndex <> -1;
  mi_delete_items.Enabled := lv_watchlist.SelCount > 0;
end;

end.
