unit DriverList;

{$MODE Delphi}

interface

uses
  {$ifdef windows}
  jwaWindows, windows, imagehlp,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics,
  Controls, Forms, Dialogs, StdCtrls, Menus, CEFuncProc,
  NewKernelHandler, LREsources, ComCtrls, registry, betterControls;

resourcestring
  rs_dl_nothing_found = 'nothing found';

type

  tfrm_driverlist = class(TForm)
    Button1: TButton;
    find_dialog1: TFindDialog;
    find_dialog2: TFindDialog;
    dl_image_list: TImageList;
    MenuItem1: TMenuItem;
    PopupMenu1: TPopupMenu;
    Find1: TMenuItem;
    tv_driver_list: TTreeView;
    procedure find_dialog2_find(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure find_dialog1_find(Sender: TObject);
    procedure find1_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure tv_driver_list_dbl_click(Sender: TObject);
    procedure tv_driver_list_expanding(Sender: TObject; Node: TTreeNode;
      var AllowExpansion: boolean);
  private

  public
  end;

function systemroot: string;

var
  frm_driverlist: tfrm_driverlist;

implementation

uses MemoryBrowserFormUnit, PEInfoFunctions;

var
  _systemroot: string;

function systemroot: string;
var
  reg: tregistry;
begin
  if _systemroot = '' then
  begin
    reg := tregistry.Create;
    reg.RootKey := HKEY_LOCAL_MACHINE;
    if reg.OpenKey('\SOFTWARE\Microsoft\Windows NT\CurrentVersion', False) then
    begin
      if reg.ValueExists('SystemRoot') then
        _systemroot := reg.ReadString('SystemRoot');
    end;

    if _systemroot = '' then _systemroot := 'c:\windows\';

    if _systemroot[length(systemroot)] <> '\' then
      _systemroot := systemroot + '\';

    reg.Free;
  end;

  Result := _systemroot;
end;

procedure tfrm_driverlist.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_driverlist.FormCreate(Sender: TObject);
var
  list: TStringList;
  i: integer;
  tn: TTreeNode;
begin
  list := TStringList.Create;
  getDriverList(list);
  list.Sorted := True;
  for i := 0 to list.Count - 1 do
  begin
    tn := tv_driver_list.Items.add(nil, list[i]);
    tn.Data := pointer(list.Objects[i]);
    tn.HasChildren := True;
  end;

end;

procedure tfrm_driverlist.find_dialog2_find(Sender: TObject);
var
  i, j: integer;
  n: TTreenode;
  wasexpanded: boolean;
begin
  tv_driver_list.BeginUpdate;
  try
    n := tv_driver_list.Selected;
    if n = nil then
      n := tv_driver_list.Items.GetFirstNode
    else
    begin
      if pos(uppercase(find_dialog2.FindText), uppercase(n.Text)) > 0 then
        n := n.GetNext;
    end;

    while n <> nil do
    begin
      if n.level = 1 then
      begin
        if pos(uppercase(find_dialog2.FindText), uppercase(n.Text)) > 0 then
        begin
          n.Selected := True;
          n.MakeVisible;
          exit;
        end;
      end;

      if n.HasChildren then
      begin
        if n.Count = 0 then
        begin
          n.Expand(False);
          n.Collapse(False);
        end;
      end;

      n := n.GetNext;
    end;
    ShowMessage(rs_dl_nothing_found);

  finally
    tv_driver_list.EndUpdate;
  end;
end;

procedure tfrm_driverlist.find_dialog1_find(Sender: TObject);
var
  i, j: integer;
  n: TTreenode;
begin
  n := tv_driver_list.Selected;
  if n = nil then
    n := tv_driver_list.Items.GetFirstNode;

  while n.Parent <> nil do
    n := n.parent;

  while n <> nil do
  begin
    if pos(uppercase(find_dialog1.FindText), uppercase(n.Text)) > 0 then
    begin
      n.Selected := True;
      n.MakeVisible;
      exit;
    end;
    n := n.GetNextSibling;
  end;

  ShowMessage(rs_dl_nothing_found);
end;

procedure tfrm_driverlist.find1_click(Sender: TObject);
begin
  find_dialog1.Execute;
end;

procedure tfrm_driverlist.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_driverlist.MenuItem1Click(Sender: TObject);
begin
  find_dialog2.Execute;
end;

procedure tfrm_driverlist.tv_driver_list_dbl_click(Sender: TObject);
begin
  if (tv_driver_list.Selected <> nil) and (tv_driver_list.Selected.Data <> nil) then
    memory_browser.disassemblerview.selected_address := ptruint(tv_driver_list.Selected.Data);
end;

procedure tfrm_driverlist.tv_driver_list_expanding(Sender: TObject; Node: TTreeNode;
  var AllowExpansion: boolean);
var
  exportlist: TStringList;
  p: pchar;
  driverpath: string;
  r: integer;
  i: integer;
  tn: TTreenode;
begin

  {$ifdef windows}
  if (node.level=0) and (node.count=0) then
  begin
    tv_driver_list.BeginUpdate;

    getmem(p,256);
    r:=GetDeviceDriverFileNameA(node.data, p,255);
    p[r]:=#0;

    driverpath:=p;
    driverpath:=StringReplace(driverpath,'\??\','',[]);
    driverpath:=StringReplace(driverpath,'\SystemRoot\',systemroot,[rfIgnoreCase]);

    if r<>0 then
    begin
      tv_driver_list.Items.AddChild(node,driverpath+':');
      exportlist:=TStringList.create;
      try
        peinfo_getExportList(driverpath,exportlist);
      except
      end;
      for i:=0 to exportlist.count-1 do
      begin
        tn:=tv_driver_list.Items.AddChild(node, inttohex(ptruint(node.data)+ptruint(exportlist.Objects[i]),8)+' - '+exportlist[i]);
        tn.data:=pointer(ptruint(node.data)+ptruint(exportlist.Objects[i]));
      end;

      exportlist.free;
    end
    else
      node.HasChildren:=false;

    freemem(p);

    tv_driver_list.EndUpdate;
  end;
  {$endif}
end;

initialization
  {$i DriverList.lrs}

finalization

end.
