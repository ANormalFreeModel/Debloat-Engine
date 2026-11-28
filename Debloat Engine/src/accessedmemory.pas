unit AccessedMemory;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef windows}windows, {$endif}Classes, SysUtils, FileUtil, laz.VirtualTrees, Forms, Controls, Graphics,
  Dialogs, StdCtrls, ExtCtrls, Menus, ComCtrls, genericHotkey, DBK32functions,
  commonTypeDefs, newkernelhandler, betterControls, AvgLvlTree, AVL_Tree;

resourcestring
  rs_am_error = 'Error';
  rs_am_you_cant_save_an_empty_list = 'You can''t save an empty list';

type

  tfrm_accessed_memory = class(TForm)
    btn_clear_small_snapshot: TButton;
    btn_clear_small_snapshot1: TButton;
    Button1: TButton;
    Button2: TButton;
    Button3: TButton;
    Edit1: TEdit;
    Edit2: TEdit;
    famr_image_list: TImageList;
    Label1: TLabel;
    lbl_lost: TLabel;
    Label3: TLabel;
    tReader: TTimer;
    vs_results: TLazVirtualStringTree;
    MenuItem4: TMenuItem;
    OpenDialog1: TOpenDialog;
    Panel1: TPanel;
    PopupMenu1: TPopupMenu;
    SaveDialog1: TSaveDialog;
    procedure btn_clear_small_snapshot1_click(Sender: TObject);
    procedure btn_clear_small_snapshot_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure edit2_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure list_view1_data(Sender: TObject; Item: TListItem);
    procedure MenuItem2Click(Sender: TObject);
    procedure menu_item3_click(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);

    procedure start_monitor(Sender: TObject);
    procedure stop_monitor(Sender: TObject);
    procedure t_reader_timer(Sender: TObject);
    procedure vs_results_dbl_click(Sender: TObject);
    procedure vs_results_expanding(Sender: TBaseVirtualTree; Node: PVirtualNode;
      var Allowed: boolean);
    procedure vs_results_get_text(Sender: TBaseVirtualTree; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType; var CellText: string);

  private
    startk, stopk: t_key_combo;

    hk_start: t_generic_hotkey;
    hk_stop: t_generic_hotkey;

    results: TIndexedAVLTree;
    {$ifdef windows}
    watchinfo: PPSAPI_WS_WATCH_INFORMATION;
    {$endif}
    watchinfosize: dword;

    flost: integer;
    procedure set_lost(Count: integer);
    property lost: integer read flost write set_lost;
  public

  end;

var
  frm_accessed_memory: tfrm_accessed_memory;

implementation

{$R *.lfm}

uses ProcessHandlerUnit, CEFuncProc, Math, symbolhandler, MemoryBrowserFormUnit;

type
  tp_list_descriptor = record
    address: ptruint;
    Count: dword;
    list: PUintPtr;
  end;

  pp_list_descriptor = ^tp_list_descriptor;

procedure tfrm_accessed_memory.set_lost(Count: integer);
begin
  flost := Count;
  lbl_lost.Caption := 'Lost: ' + IntToStr(Count);
  if (flost <> 0) and (not lbl_lost.Visible) then lbl_lost.Visible := True;
end;

function result_compare(Item1, Item2: Pointer): integer;
begin
  Result := CompareValue(pp_list_descriptor(Item1)^.address, pp_list_descriptor(Item2)^.address);
end;

procedure tfrm_accessed_memory.start_monitor(Sender: TObject);
begin
  {$ifdef windows}
  if results=nil then
    results:=TIndexedAVLTree.Create(@result_compare);

  if InitializeProcessForWsWatch(processhandle) then
  begin
    EmptyWorkingSet(processhandle);
    button3.enabled:=true;
    tReader.enabled:=true;
  end;
  {$endif}

end;

procedure tfrm_accessed_memory.stop_monitor(Sender: TObject);
begin
  {$ifdef windows}
  treader.enabled:=false;
  t_reader_timer(treader);
  {$endif}
end;

procedure tfrm_accessed_memory.t_reader_timer(Sender: TObject);
var
  i, j: integer;
  listcount: integer;
  plist: pp_list_descriptor;
  found: boolean;
  search: tp_list_descriptor;
  n: TAVLTreeNode;
begin
  {$ifdef windows}
  if watchinfo=nil then
  begin
    watchinfosize:=64*1024*1024;
    getmem(watchinfo, watchinfosize);
  end;

  while not GetWsChanges(processhandle, watchinfo, watchinfosize) do
  begin
    if getlasterror=ERROR_INSUFFICIENT_BUFFER then
    begin
      watchinfosize:=watchinfosize*2;
      ReAllocMem(watchinfo, watchinfosize);
    end
    else
      break;
  end;

  listcount:=watchinfosize div sizeof(PSAPI_WS_WATCH_INFORMATION);

  for i:=0 to listcount-1 do
  begin
    if watchinfo[i].FaultingPc=0 then
    begin
      lost:=lost+watchinfo[i].FaultingVa;
      break;
    end;

    watchinfo[i].FaultingVa:=watchinfo[i].FaultingVa and qword($fffffffffffff000);

    search.address:=watchinfo[i].FaultingVa;
    n:=results.Find(@search);
    if n=nil then
    begin
      getmem(plist, sizeof(tp_list_descriptor));

      plist^.address:=watchinfo[i].FaultingVa and qword($fffffffffffff000);
      plist^.Count:=1;
      plist^.list:=getmem(sizeof(pointer));
      plist^.list[0]:=watchinfo[i].FaultingPC;

      results.Add(plist);
      vs_results.AddChild(nil);
    end
    else
    begin
      found:=false;
      plist:=n.Data;
      for j:=0 to plist^.count-1 do
      begin
        if plist^.list[j]=watchinfo[i].FaultingPc then
        begin
          found:=true;
          break;
        end;
      end;

      if not found then
      begin
        inc(plist^.count);
        ReAllocMem(plist^.list, plist^.count*sizeof(pointer));
        plist^.list[plist^.count-1]:=watchinfo[i].FaultingPc;
      end;
    end;
  end;
  {$endif}
end;

procedure tfrm_accessed_memory.vs_results_dbl_click(Sender: TObject);
begin
  if vs_results.FocusedNode <> nil then
    memory_browser.disassemblerview.selected_address :=
      symhandler.get_address_from_name(vs_results.Text[vs_results.FocusedNode, 1]);
end;

procedure tfrm_accessed_memory.vs_results_expanding(Sender: TBaseVirtualTree;
  Node: PVirtualNode; var Allowed: boolean);
var
  d: pp_list_descriptor;
begin
  if vs_results.GetNodeLevel(node) = 0 then
  begin
    d := results[Node^.index];
    allowed := d^.Count > 1;

    vs_results.AddChild(node, nil);
  end;

end;

procedure tfrm_accessed_memory.vs_results_get_text(Sender: TBaseVirtualTree;
  Node: PVirtualNode; Column: TColumnIndex; TextType: TVSTTextType; var CellText: string);
var
  d: pp_list_descriptor;
begin
  if vs_results.GetNodeLevel(node) = 0 then
  begin
    d := results[Node^.index];
    if column = 0 then
      celltext := d^.address.ToHexString(8)
    else
      celltext := symhandler.get_name_from_address(d^.list[0]);

    vs_results.HasChildren[node] := d^.Count > 1;
  end
  else
  begin
    d := results[vs_results.NodeParent[node]^.Index];
    if column = 0 then
      celltext := ''
    else
      celltext := symhandler.get_name_from_address(d^.list[node^.Index + 1]);
  end;
end;

procedure tfrm_accessed_memory.FormCreate(Sender: TObject);
begin
  load_form_position(self);

end;

procedure tfrm_accessed_memory.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_accessed_memory.FormShow(Sender: TObject);
begin
  btn_clear_small_snapshot.autosize := True;
  btn_clear_small_snapshot1.autosize := True;
  btn_clear_small_snapshot.autosize := False;
  btn_clear_small_snapshot1.autosize := False;

  btn_clear_small_snapshot.ClientHeight := canvas.TextHeight(btn_clear_small_snapshot.Caption) + 3;
  btn_clear_small_snapshot1.ClientHeight := canvas.TextHeight(btn_clear_small_snapshot.Caption) + 3;

  button2.autosize := True;
  button3.autosize := True;
  button2.autosize := False;
  button3.autosize := False;

  if button2.Width > button3.Width then button3.Width := button2.Width
  else
    button2.Width := button3.Width;

end;

procedure tfrm_accessed_memory.list_view1_data(Sender: TObject; Item: TListItem);
begin

end;

procedure tfrm_accessed_memory.MenuItem2Click(Sender: TObject);
begin

end;

procedure tfrm_accessed_memory.menu_item3_click(Sender: TObject);
begin

end;

procedure tfrm_accessed_memory.MenuItem4Click(Sender: TObject);
begin

end;

procedure tfrm_accessed_memory.button2_click(Sender: TObject);
begin

end;

procedure tfrm_accessed_memory.Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  if startk[4] = 0 then
  begin
    for i := 0 to 4 do
      if startk[i] = 0 then
      begin
        startk[i] := key;
        break;
      end else
      if startk[i] = key then break;
  end;

  edit1.Text := convert_key_combo_to_string(startk);
  button1.Visible := True;
end;

procedure tfrm_accessed_memory.edit2_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  if stopk[4] = 0 then
  begin
    for i := 0 to 4 do
      if stopk[i] = 0 then
      begin
        stopk[i] := key;
        break;
      end else
      if startk[i] = key then break;
  end;

  edit2.Text := convert_key_combo_to_string(stopk);
  button2.Visible := True;
end;

procedure tfrm_accessed_memory.Button1Click(Sender: TObject);
begin
  if hk_start <> nil then
    FreeAndNil(hk_start);

  if hk_stop <> nil then
    FreeAndNil(hk_stop);

  if startk[0] <> 0 then
    hk_start := t_generic_hotkey.Create(@start_monitor, startk);

  if stopk[0] <> 0 then
    hk_stop := t_generic_hotkey.Create(@stop_monitor, stopk);

end;

procedure tfrm_accessed_memory.btn_clear_small_snapshot_click(Sender: TObject);
begin
  FillWord(startk, 5, 0);
  edit1.Text := '';
  edit1.SetFocus;
end;

procedure tfrm_accessed_memory.btn_clear_small_snapshot1_click(Sender: TObject);
begin
  FillWord(stopk, 5, 0);
  edit2.Text := '';
  edit2.SetFocus;
end;

end.
