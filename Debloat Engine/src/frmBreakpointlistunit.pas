unit frmBreakpointlistunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, LMessages, LCLType, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, CEDebugger, ExtCtrls, LResources, ComCtrls, Menus,
  debuggertypedefinitions, BreakpointTypeDef, betterControls;

type

  tfrm_breakpointlist = class(TForm)
    bpl_image_list: TImageList;
    ListView1: TListView;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    mi_page_wide: TMenuItem;
    mi_show_shadow: TMenuItem;
    mi_del_breakpoint: TMenuItem;
    mi_set_condition: TMenuItem;
    pm_breakpoint: TPopupMenu;
    Timer1: TTimer;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure list_box1_dbl_click(Sender: TObject);
    procedure ListView1DblClick(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure mi_page_wide_click(Sender: TObject);
    procedure mi_show_shadow_click(Sender: TObject);
    procedure mi_del_breakpoint_click(Sender: TObject);
    procedure mi_set_condition_click(Sender: TObject);
    procedure pm_breakpoint_popup(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
  public
    procedure updatebplist;
  end;

var
  frmBreakpointlist: tfrm_breakpointlist;

implementation

uses formsettingsunit, MemoryBrowserFormUnit, DebugHelper, frmBreakpointConditionunit,
  vmxfunctions;

type
  tdeengvmbpinfo = record
    VirtualAddress: ptruint;
    PhysicalAddress: ptruint;
  end;

resourcestring
  rs_bp_are_you_sure_you_wish_to_change_this_to_a_pegewide_bp =
    'Are you sure you wish to change this to a pagewide breakpoint?';

function get_deengvm_info(s: string): tdeengvmbpinfo;
var
  sva: string;
  spa: string;
begin
  sva := trim(copy(s, 6, pos('(', s) - 6));
  spa := copy(s, pos('(', s) + 1, length(s));
  spa := trim(copy(spa, 1, pos(')', spa) - 1));

  try
    Result.VirtualAddress := strtoint64('$' + sva);
  except
    Result.VirtualAddress := 0;
  end;

  try
    Result.PhysicalAddress := strtoint64('$' + spa);
  except
    Result.PhysicalAddress := 0
  end;
end;

procedure tfrm_breakpointlist.updatebplist;
var
  i: integer;
  s: pointer;
  s2: string;
  l: TStringList;
  bp: PDEENGVMBreakpoint;

  li: TListItem;
  str: string;
begin

  if listview1.Selected <> nil then
  begin
    s := listview1.selected.Data;
    s2 := listview1.Caption;
  end
  else
    s := nil;

  if debuggerthread <> nil then
    debuggerthread.updatebplist(ListView1, mi_show_shadow.Checked);

  i := 0;
  while i < listview1.items.Count do
  begin
    if listview1.items[i].Data = pointer(-1) then
      listview1.Items[i].Delete
    else
      Inc(i);
  end;

  l := TStringList.Create;
  try
    deengvm_getBreakpointList(l);
    for i := 0 to l.Count - 1 do
    begin
      li := Listview1.Items.Add;
      li.Caption := 'DEENGVM ' + l[i];
      li.Data := pointer(-1);
    end;
  finally
    l.Free;
  end;

  if s <> nil then
  begin
    for i := 0 to listview1.Items.Count - 1 do
    begin
      if ((s = pointer(-1)) and (s2 = listview1.items[i].Caption)) or (listview1.items[i].Data = s) then
      begin
        listview1.items[i].Selected := True;
        exit;
      end;
    end;
  end;

end;

procedure tfrm_breakpointlist.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
  frmBreakpointlist := nil;
end;

procedure tfrm_breakpointlist.FormCreate(Sender: TObject);
begin
  updatebplist;
  mi_show_shadow_click(mi_show_shadow);
end;

procedure tfrm_breakpointlist.list_box1_dbl_click(Sender: TObject);
begin
  if listview1.ItemIndex >= 0 then
    memory_browser.disassemblerview.selected_address :=
      StrToInt('$' + listview1.Items[listview1.ItemIndex].Caption);
end;

procedure tfrm_breakpointlist.ListView1DblClick(Sender: TObject);
var
  bp: pbreakpoint;
  address: ptruint;
  s: string;

  deengvmbpinfo: tdeengvmbpinfo;
begin
  if (listview1.selected = nil) then exit;

  bp := listview1.selected.Data;
  if bp = pointer(-1) then
  begin

    deengvmbpinfo := get_deengvm_info(listview1.selected.Caption);

    if deengvmbpinfo.virtualAddress <> 0 then
    begin
      try
        memory_browser.disassemblerview.selected_address := deengvmbpinfo.virtualAddress
      except
      end;
    end;
    exit;
  end;

  if debuggerthread <> nil then
  begin
    debuggerthread.lock_bp_list;
    try
      updatebplist;

      if listview1.Selected <> nil then
      begin
        bp := listview1.selected.Data;
        address := bp.address;
        if bp.breakpoint_trigger = bpt_execute then
        begin

          memory_browser.disassemblerview.selected_address := address;
        end
        else
        begin

          memory_browser.hexview.history.Push(pointer(memory_browser.hexview.address));
          memory_browser.hexview.address := address;
        end;

      end;
    finally
      debuggerthread.unlock_bp_list;
    end;
  end;
end;

procedure tfrm_breakpointlist.MenuItem2Click(Sender: TObject);
var
  bp: Pbreakpoint;
  i: integer;
begin
  if listview1.Selected <> nil then
  begin
    if debuggerthread <> nil then
    begin
      debuggerthread.lock_bp_list;
      try
        if listview1.Selected <> nil then
        begin
          bp := listview1.Selected.Data;
          debuggerthread.unset_breakpoint(bp);
        end;
      finally
        debuggerthread.unlock_bp_list;
      end;

    end;

  end;
end;

procedure tfrm_breakpointlist.mi_page_wide_click(Sender: TObject);
var
  bp: PBreakpoint;
begin

  if (listview1.selected <> nil) and
    (MessageDlg(rs_bp_are_you_sure_you_wish_to_change_this_to_a_pegewide_bp,
    mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
  begin
    debuggerthread.lock_bp_list;
    try
      bp := listview1.selected.Data;
      if bp.breakpoint_method = bpm_exception then
      begin
        bp.address := bp.address or (not $fff);
        bp.size := 4096;
      end;

    finally
      debuggerthread.unlock_bp_list;
    end;

    updatebplist;
  end;
end;

procedure tfrm_breakpointlist.mi_show_shadow_click(Sender: TObject);
var
  i: integer;
begin
  for i := ListView1.Columns.Count - 1 downto 5 do
    listview1.Column[i].Visible := mi_show_shadow.Checked;

  updatebplist;
end;

procedure tfrm_breakpointlist.mi_del_breakpoint_click(Sender: TObject);
var
  bp: Pbreakpoint;
  deengvmbpinfo: tdeengvmbpinfo;
begin
  if listview1.Selected <> nil then
  begin
    if listview1.selected.Data = pointer(-1) then
    begin
      deengvmbpinfo := get_deengvm_info(listview1.selected.Caption);
      deengvm_cloak_removechangeregonbp(deengvmbpinfo.PhysicalAddress);
    end
    else
    begin
      if debuggerthread <> nil then
      begin
        debuggerthread.lock_bp_list;
        try
          if listview1.Selected <> nil then
          begin
            bp := listview1.Selected.Data;

            if not bp.markedfordeletion then
              debuggerthread.remove_breakpoint(bp);
          end;
        finally
          debuggerthread.unlock_bp_list;
        end;
      end;
    end;
  end;
end;

procedure tfrm_breakpointlist.mi_set_condition_click(Sender: TObject);
var
  bp: PBreakpoint;
  script: string;
  easy: boolean;
begin
  if listview1.Selected <> nil then
  begin
    debuggerthread.lock_bp_list;
    try
      if listview1.selected <> nil then
        bp := listview1.Selected.Data;

      if bp.markedfordeletion then exit;

      Inc(bp.referencecount);

    finally
      debuggerthread.unlock_bp_list;
    end;

    try
      with tfrm_breakpoint_condition.Create(self) do
      begin
        script := debuggerthread.getbreakpointcondition(bp, easy);
        if easy then
          edt_easy.Text := script
        else
          m_complex.Text := script;

        rb_easy.Checked := easy;
        rb_complex.Checked := not easy;

        if showmodal = mrOk then
        begin
          easy := rb_easy.Checked;
          if easy then
            script := edt_easy.Text
          else
            script := m_complex.Text;

          debuggerthread.setbreakpointcondition(bp, easy, script);
        end;
        Free;
      end;
    finally
      Dec(bp.referencecount);
    end;

  end;

end;

procedure tfrm_breakpointlist.pm_breakpoint_popup(Sender: TObject);
var
  bp: Pbreakpoint;
begin
  if listview1.selected <> nil then
  begin
    mi_del_breakpoint.Enabled := True;

    bp := listview1.selected.Data;
    if bp = pointer(-1) then
    begin
      mi_set_condition.Enabled := False;
      mi_page_wide.Visible := False;
    end
    else
    begin
      mi_set_condition.Enabled := True;

      if debuggerthread <> nil then
      begin
        debuggerthread.lock_bp_list;
        try
          if bp.breakpoint_method = bpm_exception then
            mi_page_wide.Visible := True;

        finally
          debuggerthread.unlock_bp_list;
        end;
      end;
    end;
  end
  else
  begin
    mi_del_breakpoint.Enabled := False;
    mi_set_condition.Enabled := False;
    mi_page_wide.Visible := False;
  end;
end;

procedure tfrm_breakpointlist.Timer1Timer(Sender: TObject);
begin
  updatebplist;
end;

initialization
  {$i frmBreakpointlistunit.lrs}

end.
