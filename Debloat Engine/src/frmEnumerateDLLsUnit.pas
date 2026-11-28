unit frmEnumerateDLLsUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, lclproc,
  {$endif}
  {$ifdef windows}
  windows, imagehlp,
  {$endif}

  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, CEFuncProc, StdCtrls, ComCtrls, ExtCtrls, ActnList,
  Menus, LResources, symbolhandler, symbolhandlerstructs, FindDialogFix,
  commonTypeDefs, strutils, ProcessHandlerUnit, Clipbrd, betterControls;

type
  tenumthread = class(tthread)
  public
    symbolcount: integer;
    moduletext: string;
    symbolname: array [1..25] of string;
    x: TTreenode;
    procedure AddModule;
    procedure AddSymbol;
    procedure Done;
    procedure Execute; override;
  end;

type

  tfrm_enumerate_dl_ls = class(TForm)
    copy_symbol_name: TAction;
    ed_image_list: TImageList;
    Label2: TLabel;
    copy_symbol_name1: TMenuItem;
    mi_find_next: TMenuItem;
    TreeView1: TTreeView;
    Panel1: TPanel;
    Button1: TButton;
    Button2: TButton;
    find_dialog1: TFindDialog;
    ActionList1: TActionList;
    Find: TAction;
    pmSymbol: TPopupMenu;
    Find1: TMenuItem;
    procedure copy_symbol_name_execute(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure find_dialog1_close(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure mi_find_next_click(Sender: TObject);
    procedure tree_view1_custom_draw_item(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: boolean);
    procedure tree_view1_dbl_click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure find_execute(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
  private
    enumthread: tenumthread;
    findpos: tpoint;

  public

    procedure Enumerate;

  end;

var
  frm_enumerate_dl_ls: tfrm_enumerate_dl_ls;

implementation

uses MemoryBrowserFormUnit, Parsers;

resourcestring
  rs_nothing_found = 'nothing found';

var
  canceled: boolean;

procedure tenumthread.Done;
begin
  if frm_enumerate_dl_ls <> nil then
  begin
    frm_enumerate_dl_ls.button2.Visible := False;
    if x <> nil then frm_enumerate_dl_ls.treeview1.EndUpdate;
  end
  else
    canceled := True;

end;

procedure tenumthread.addsymbol;
var
  i: integer;
begin
  if terminated then exit;

  if frm_enumerate_dl_ls <> nil then
  begin
    for i := 1 to symbolcount do
      frm_enumerate_dl_ls.treeview1.items.addchild(x, symbolname[i]);
  end else
    canceled := True;

  symbolcount := 0;
end;

procedure tenumthread.AddModule;
begin
  if terminated then exit;

  if frm_enumerate_dl_ls <> nil then
  begin
    if x <> nil then frm_enumerate_dl_ls.treeview1.EndUpdate;

    x := frm_enumerate_dl_ls.treeview1.items.add(nil, moduletext);
    frm_enumerate_dl_ls.treeview1.BeginUpdate;
  end else
    canceled := True;
end;

procedure tenumthread.Execute;
var
  ml: TStringList;
  i, j: integer;
  mi: TModuleInfo;
  sl: TStringList;
begin
  freeonterminate := True;
  symbolcount := 0;
  Priority := tpLower;

  if not canceled then
  begin
    sl := TStringList.Create;
    ml := TStringList.Create;
    try
      symhandler.get_module_list(ml);
      for i := 0 to ml.Count - 1 do
      begin
        if symhandler.get_module_by_address(ptruint(ml.Objects[i]), mi) then
        begin
          moduletext := IntToHex(mi.baseaddress, 8) + ' - ' + mi.modulename;
          Synchronize(addmodule);
        end;

        sl.Clear;
        symhandler.get_symbol_list(mi.baseaddress, sl);
        for j := 0 to sl.Count - 1 do
        begin
          Inc(symbolcount);
          symbolname[symbolcount] := IntToHex(ptruint(sl.objects[j]), 8) + ' - ' + sl[j];

          if canceled then break;

          if symbolcount = 25 then
            Synchronize(addsymbol);
        end;

        if canceled then break;

        if symbolcount > 0 then
          synchronize(addsymbol);
      end;

    finally
      ml.Free;
      sl.Free;
    end;

  end;

  if symbolcount > 0 then
    synchronize(addsymbol);

  synchronize(done);
end;

procedure tfrm_enumerate_dl_ls.Enumerate;
var
  crashcount: integer;
begin
  treeview1.items.Clear;

  canceled := False;
  enumthread := tenumthread.Create(False);

  frm_enumerate_dl_ls.TreeView1.SortType := stText;
end;

procedure tfrm_enumerate_dl_ls.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_enumerate_dl_ls.copy_symbol_name_execute(Sender: TObject);
begin
  if Treeview1.Selected <> nil then
    Clipboard.AsText := TreeView1.Selected.Text;
end;

procedure tfrm_enumerate_dl_ls.find_dialog1_close(Sender: TObject);
begin
  findpos.x := find_dialog1.left;
  findpos.y := find_dialog1.top;
end;

procedure tfrm_enumerate_dl_ls.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  canceled := True;
  action := cafree;
  frm_enumerate_dl_ls := nil;
end;

procedure tfrm_enumerate_dl_ls.FormCreate(Sender: TObject);
var
  x: t_window_pos_array;
begin
  load_form_position(self, x);
  if length(x) >= 2 then
  begin
    findpos.x := x[0];
    findpos.y := x[1];
  end;

  {$ifdef darwin}
  Find.Shortcut:=TextToShortCut('Meta+F');
  copy_symbol_name.Shortcut:=TextToShortCut('Meta+C');
  {$endif}
end;

procedure tfrm_enumerate_dl_ls.FormDestroy(Sender: TObject);
var
  x: t_window_pos_array;
begin
  setlength(x, 2);
  x[0] := findpos.x;
  x[1] := findpos.y;
  SaveFormPosition(self, x);
end;

procedure tfrm_enumerate_dl_ls.FormShow(Sender: TObject);
begin
  button2.autosize := True;
  button2.Height := canvas.TextHeight(button2.Caption) + 4;
  treeview1.font.Height := GetFontData(font.Handle).Height;

end;

procedure tfrm_enumerate_dl_ls.mi_find_next_click(Sender: TObject);
begin
  find_dialog1_find(Find1);
end;

procedure tfrm_enumerate_dl_ls.tree_view1_custom_draw_item(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; var DefaultDraw: boolean);
var
  i, j: integer;
  s: string;
  a: ptruint;
  p: pchar;
  x: ptruint;
begin
  defaultdraw := True;
  s := node.Text;
  i := RPos(' --> ', s);
  j := length(s);

  if (i = j - 4) then
  begin
    i := pos(' - ', s);
    s := copy(s, 1, i);
    try
      a := str_to_q_word_ex('$' + s);

      if i > 0 then
      begin
        getmem(p, 128);
        x := 0;
        readprocessmemory(processhandle, pointer(a), p, 127, x);
        p[x] := #0;
        node.Text := node.Text + p;
        freememandnil(p);
      end;

    except
    end;
  end;
end;

procedure tfrm_enumerate_dl_ls.tree_view1_dbl_click(Sender: TObject);
var
  address: ptrUint;
  i: integer;
  s: string;
begin
  if Treeview1.Selected <> nil then
  begin
    if treeview1.Selected.Level = 1 then
    begin

      s := '';
      for i := 1 to length(treeview1.Selected.Text) - 1 do
        if not (treeview1.Selected.Text[i] in ['0'..'9', 'a'..'f', 'A'..'F']) then
        begin
          s := copy(treeview1.Selected.Text, 1, i - 1);
          break;
        end;

      if s = '' then
        s := treeview1.Selected.Text;

      address := str_to_q_word_ex('$' + s);

      i := pos(' --> ', treeview1.Selected.Text);
      if i > 0 then
      begin
        memory_browser.hexview.Address := address;
        s := copy(treeview1.Selected.Text, i + 5, length(treeview1.Selected.Text));

        try
          memory_browser.disassemblerview.selected_address := symhandler.get_address_from_name(s);
        except
        end;
      end
      else
        memory_browser.disassemblerview.selected_address := address;

    end;
  end;
end;

procedure tfrm_enumerate_dl_ls.button2_click(Sender: TObject);
begin
  canceled := True;
end;

procedure tfrm_enumerate_dl_ls.find_execute(Sender: TObject);
var
  p: TPoint;
begin
  find_dialog1.Execute;

  if (findpos.x <> 0) or (findpos.y <> 0) then
  begin
    find_dialog1.left := findpos.x;
    find_dialog1.top := findpos.y;
  end
  else
  begin
    find_dialog1.Left := left + ((Width div 2) - (find_dialog1.Width div 2));
    find_dialog1.Top := top + ((Height div 2) - (find_dialog1.Height div 2));
  end;

end;

procedure tfrm_enumerate_dl_ls.find_dialog1_find(Sender: TObject);
var
  current: ttreenode;
  i, j: integer;
begin
  mi_find_next.Enabled := True;
  if treeview1.Selected = nil then
    current := treeview1.Items.GetFirstNode
  else
    current := treeview1.Selected;

  i := current.AbsoluteIndex;
  if frFindNext in find_dialog1.Options then
    Inc(i);

  for j := i to treeview1.Items.Count - 1 do
  begin
    if pos(uppercase(find_dialog1.FindText), uppercase(treeview1.Items[j].Text)) > 0 then
    begin
      treeview1.Selected := treeview1.Items[j];
      exit;
    end;
  end;

  errorbeep;

end;

initialization
  {$i frmEnumerateDLLsUnit.lrs}

end.
