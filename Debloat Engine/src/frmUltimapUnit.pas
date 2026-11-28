unit frmUltimapUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
{$endif}
  {$ifdef windows}
  windows,
{$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  DBK32functions, NewKernelHandler, cefuncproc, AvgLvlTree, ExtCtrls, ComCtrls,
  Math, symbolhandler, maps, Menus, disassembler, multicpuexecution, syncobjs,
  genericHotkey, HotKeys, frmHotkeyExUnit, frmSelectionlistunit, commonTypeDefs,
  betterControls, Clipbrd;

type
  p_branchdata = ^t_branch_data;

  t_branch_data = record
    to_address: PtrUInt;
    last_from_address: ptruint;
    Count: integer;
    {$ifdef predictlog}
    predicted: boolean;
{$endif}
    is_called: boolean;
    wrong: boolean;

    Previous: p_branchdata;
    Next: p_branchdata;
  end;

  TBTS = packed record
    last_branch_from: QWord;
    last_branch_to: QWord;
    Predicted: QWord;
  end;
  PBTS = ^TBTS;
  tbts_array = array [0..0] of TBTS;
  pbts_array = ^tbts_array;

type
  t_ultimap_data_handler_thread = class(TThread)
  private
    procedure update_branch_data(branchdata: p_branchdata; BTS: PBTS);
    procedure map(buf: pbts_array; size: integer);
  public
    workerid: integer;
    branchtree: TAvgLvlTree;
    branchtree_cs: TCriticalSection;
    procedure Execute; override;
  end;

type

  tfrm_ultimap = class(TForm)
    btn_executed: TButton;
    btn_filter_call_count: TButton;
    btn_filter_module: TButton;
    btn_not_called: TButton;
    btn_not_executed: TButton;
    btn_pause: TButton;
    btn_reset_count: TButton;
    btn_ret: TButton;
    btn_start: TButton;
    btn_stop: TButton;
    Button5: TButton;
    Button6: TButton;
    cb_filter_future_paths: TCheckBox;
    cbfilter_out_new_entries: TCheckBox;
    cb_log_to_file: TRadioButton;
    cb_parse_data: TRadioButton;
    cb_preemptive_flush: TCheckBox;
    Edit1: TEdit;
    edt_buf_size: TEdit;
    edtFilename: TEdit;
    edt_worker_count: TEdit;
    Flusher: TTimer;
    mi_copy_to_clipboard: TMenuItem;
    um_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    lbl_lastfilterresult: TLabel;
    ListView1: TListView;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    mi_remove_hotkey: TMenuItem;
    mi_set_hotkey: TMenuItem;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    Panel6: TPanel;
    pm_set_hotkey: TPopupMenu;
    PopupMenu1: TPopupMenu;
    Timer1: TTimer;
    procedure btn_start_click(Sender: TObject);
    procedure btn_stop_click(Sender: TObject);
    procedure btn_pause_click(Sender: TObject);
    procedure btn_filter_module_click(Sender: TObject);
    procedure btn_reset_count_click(Sender: TObject);
    procedure btn_executed_click(Sender: TObject);
    procedure btn_not_executed_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure Button5Click(Sender: TObject);
    procedure Button6Click(Sender: TObject);
    procedure btn_not_called_click(Sender: TObject);
    procedure btn_ret_click(Sender: TObject);
    procedure cb_preemptive_flush_change(Sender: TObject);
    procedure cbfilter_out_new_entries_change(Sender: TObject);
    procedure Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure filter_click(Sender: TObject);
    procedure flusher_timer(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure label7_click(Sender: TObject);
    procedure list_view1_data(Sender: TObject; Item: TListItem);
    procedure ListView1DblClick(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_copy_to_clipboard_click(Sender: TObject);
    procedure mi_set_hotkey_click(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure mi_remove_hotkey_click(Sender: TObject);
    procedure pm_set_hotkey_popup(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    branchtree: TAvgLvlTree;
    branchtree_cs: syncobjs.TCriticalSection;
    workers: array of t_ultimap_data_handler_thread;

    valid_list: array of p_branchdata;
    userdefinedpos: boolean;

    call_table: TMap;
    ret_table: TMap;
    iscalldisassembler: t_disassembler;
    isretdisassembler: t_disassembler;

    filter_hotkey: array [0..2] of t_generic_hotkey;
    paused: boolean;

    target_cr3: qword;
    bufsize: dword;
    function branchcompare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
    procedure ApplyFilter(f: integer);
    function iscall(address: ptruint): boolean;
    function isret(address: ptruint): boolean;

    procedure flush;
  public
  end;

var
  frm_ultimap: tfrm_ultimap;

  total_branches: system.dword;
  is_flushing: boolean;
  cpulist: TIntegerSet;
  workdone: integer;
  workercount: integer;
  hashandled: THandle;
  flushcs: TCriticalSection;

  filteroutnewentries: boolean;

resourcestring
  rs_remove_hotkey = 'Remove hotkey (%s)';

implementation

{$R *.lfm}

uses MemoryBrowserFormUnit, vmxfunctions, ProcessHandlerUnit, AdvancedOptionsUnit, mainunit2;

resourcestring
  rs_uu_old = 'old=';
  rs_uu_new = ' new=';
  rs_uu_error_during_map = 'Error during map';
  rs_uu_sorry_but_this_feature_is_only_available_on_intel_cpus =
    'Sorry, but this feature is only available on intel cpu''s';
  rs_uu_please_run_the64bit_version_of_debloat_engine_to_make_use_of_this_feature =
    'Please run the 64-bit version of ' + strDebloatEngine + ' to make use of this feature';
  rs_uu_this_function_needs_at_least200_bytes_for_the_header_of_the_buffer =
    'This function needs at least 200 bytes for the header of the buffer';
  rs_uu_the_maximum_number_of_workers_is64 = 'The maximum number of workers is 64';
  rs_uu_pause = 'Pause';
  rs_uu_resume = 'Resume';
  rs_uu_this_will_reset_the_callcountof_function_backto0 =
    'This will reset the callcount of functions back to 0. This can not be undone. Continue?';
  rs_uu_this_will_bring_back_all_found_instructions =
    'This will bring back all found instructions. Continue?';
  rs_uu_last_filter_results = 'Last filter results: filtered out %d left: %d';

  {$ifdef cpu64}
const kernelbase=QWORD($800000000000);
{$else}

const
  kernelbase = DWORD($80000000);
  {$endif}

procedure t_ultimap_data_handler_thread.update_branch_data(branchdata: p_branchdata; BTS: PBTS);
begin
  InterLockedIncrement(branchdata.Count);

  branchdata.last_from_address := BTS.last_branch_from;
  {$ifdef predictlog}
  if bts.Predicted=1 then
    branchdata.predicted:=true;
{$endif}

  branchdata.is_called := True;
end;

procedure t_ultimap_data_handler_thread.map(buf: pbts_array; size: integer);
var
  i: integer;
  lbt: ptruint;

  temp: t_branch_data;
  tn: TAvgLvlTreeNode;

  haslock: boolean;

  newbranchdata: p_branchdata;
  prev, Next: TAvgLvlTreeNode;

  new, old: integer;
begin
  haslock := False;
  old := 0;
  new := 0;
  for i := 0 to size - 1 do
  begin
    if (buf[i].last_branch_from >= kernelbase) then
      continue;

    lbt := buf[i].last_branch_to;

    temp.to_address := lbt;
    tn := branchtree.Find(@temp);

    if tn <> nil then
    begin
      update_branch_data(tn.Data, @buf[i]);
      Inc(old);
    end
    else
    begin

      if not haslock then
      begin
        branchtree_cs.Enter;

        haslock := True;

        tn := branchtree.Find(@temp);
        if tn <> nil then
          update_branch_data(tn.Data, @buf[i]);
      end
      else
      begin
        Inc(new);
        getmem(newbranchdata, sizeof(t_branch_data));
        newbranchdata.Count := 1;
        newbranchdata.to_address := lbt;
        newbranchdata.is_called := True;
        newbranchdata.wrong := filteroutnewentries;
        newbranchdata.last_from_address := buf[i].last_branch_from;
        {$ifdef predictlog}
        newbranchdata.predicted:=buf[i].Predicted<>0;
{$endif}

        tn := branchtree.Add(newbranchdata);
        prev := branchtree.FindPrecessor(tn);
        Next := branchtree.FindSuccessor(tn);

        if prev = nil then
          newbranchdata.previous := nil
        else
        begin
          newbranchdata.previous := prev.Data;
          p_branchdata(prev.Data).Next := newbranchdata;
        end;

        if Next = nil then
          newbranchdata.Next := nil
        else
        begin
          newbranchdata.Next := Next.Data;
          p_branchdata(Next.Data).previous := newbranchdata;
        end;

        system.InterLockedIncrement(total_branches);
      end;

    end;

  end;

  if haslock then
    branchtree_cs.Leave;

  OutputDebugString(rs_uu_old + IntToStr(old) + rs_uu_new + IntToStr(new));
end;

procedure t_ultimap_data_handler_thread.Execute;
var
  ultimap_data_event: TUltimapDataEvent;
  buf: pbts_array;
  i: integer;
  z: qword;
begin
  {$ifdef windows}
  while not terminated do
  begin
    if ultimap_waitForData(1000, @ultimap_data_event) then
    begin
      try

        OutputDebugString('UltimapDataEvent.BlockID='+inttostr(ultimap_data_event.BlockID));
        OutputDebugString('UltimapDataEvent.CpuID='+inttostr(ultimap_data_event.CpuID));
        OutputDebugString('UltimapDataEvent.Address='+inttohex(ultimap_data_event.Address,8));
        OutputDebugString('UltimapDataEvent.Size='+inttostr(ultimap_data_event.Size));

        buf:=pointer(ultimap_data_event.Address);
        try
          map(buf, ultimap_data_event.Size div sizeof(TBTS));
        except
          OutputDebugString(rs_uu_error_during_map);
        end;

      finally
        ultimap_continue(@ultimap_data_event);

        if is_flushing then
        begin
          flushcs.enter;

          if is_flushing then
          begin

            if not (integer(ultimap_data_event.CpuID) in cpulist) then
            begin
              cpulist:=cpulist+[integer(ultimap_data_event.CpuID)];

              inc(workdone);
              if workdone>=workercount then
                setevent(hashandled);
            end;

          end;

          flushcs.leave;
        end;

      end;
    end;

  end;

  while ultimap_waitForData(10, @ultimap_data_event) do
    ultimap_continue(@ultimap_data_event);

{$endif}
end;

function tfrm_ultimap.branchcompare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
begin
  Result := CompareValue(p_branchdata(Data1).to_address, p_branchdata(Data2).to_address);
end;

procedure tfrm_ultimap.btn_start_click(Sender: TObject);
var

  filename: widestring;

  i: integer;
begin
  if isAMD then
    raise Exception.Create(rs_uu_sorry_but_this_feature_is_only_available_on_intel_cpus);

  {$ifdef cpu32}
  if Is64bitOS then raise exception.create(rs_uu_please_run_the64bit_version_of_debloat_engine_to_make_use_of_this_feature);
{$endif}

  total_branches := 0;

  {$ifdef windows}

  LoadDBK32;

  {$ifndef NOVMX}
  needs_deengvm;
  {$endif}

  GetCR3FromPID(processid, target_cr3);
  OutputDebugString('CR3='+inttohex(target_cr3,8));

  bufsize:=strtoint(edt_buf_size.text);
  filename:=edtFilename.text;
  workercount:=strtoint(edt_worker_count.text);

  if bufsize<2000 then
    raise exception.create(rs_uu_this_function_needs_at_least200_bytes_for_the_header_of_the_buffer);

  if workercount>64 then
    raise exception.create(rs_uu_the_maximum_number_of_workers_is64);

  branchtree:=TAvgLvlTree.CreateObjectCompare(branchcompare);
  branchtree_cs:=TCriticalSection.Create;

  if ultimap(target_cr3, (1 shl 6) or (1 shl 7) or (1 shl 9) or (1 shl 8), bufsize, cb_log_to_file.checked, pwidechar(filename), workercount) then
  begin
    hashandled:=CreateEvent(nil, true, false, nil);
    setlength(workers, workercount);
    for i:=0 to workercount-1 do
    begin

      workers[i]:=t_ultimap_data_handler_thread.Create(true);
      workers[i].branchtree:=branchtree;
      workers[i].branchtree_cs:=branchtree_cs;
      workers[i].workerid:=i;
      workers[i].Start;
    end;
  end;

  paused:=false;
  btn_pause.caption:=rs_uu_pause;
  btn_pause.enabled:=true;
  btn_stop.enabled:=true;
  btn_start.enabled:=false;

  beep;
{$endif}
end;

procedure tfrm_ultimap.btn_stop_click(Sender: TObject);
var
  i: integer;
begin
  {$ifdef windows}
  ultimap_disable();

  for i:=0 to length(workers)-1 do
    workers[i].Terminate;

  for i:=0 to length(workers)-1 do
  begin
    workers[i].WaitFor;
    workers[i].free;
    workers[i]:=nil;
  end;

  setlength(workers,0);
  workercount:=0;

  paused:=false;

  btn_stop.enabled:=false;
  btn_pause.enabled:=false;
  btn_start.enabled:=true;

  errorbeep;
{$endif}
end;

procedure tfrm_ultimap.btn_pause_click(Sender: TObject);
begin
  {$ifdef windows}
  if not paused then
  begin
    ultimap_pause;
    paused:=true;
    btn_pause.caption:=rs_uu_resume;
  end
  else
  begin
    ultimap_resume;
    paused:=false;
    btn_pause.caption:=rs_uu_pause;
  end;
  beep;
{$endif}
end;

procedure tfrm_ultimap.btn_filter_module_click(Sender: TObject);
begin
  ApplyFilter(4);
end;

procedure tfrm_ultimap.btn_reset_count_click(Sender: TObject);
var
  n: TAvgLvlTreeNode;
  d: p_branchdata;
  Count: integer;
begin
  flush;

  if (branchtree <> nil) and (messagedlg(rs_uu_this_will_reset_the_callcountof_function_backto0,
    mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
  begin
    branchtree_cs.Enter;
    try
      n := branchtree.FindLowest;

      if n = nil then exit;

      d := p_branchdata(n.Data);
      while d <> nil do
      begin
        d.Count := 0;
        d := d.Next;
      end;

    finally
      branchtree_cs.leave;
    end;
  end;

  listview1.Refresh;
end;

procedure tfrm_ultimap.btn_executed_click(Sender: TObject);
begin
  ApplyFilter(0);
  if cb_filter_future_paths.Checked then
    cbfilter_out_new_entries.Checked := True;
end;

procedure tfrm_ultimap.btn_not_executed_click(Sender: TObject);
begin
  ApplyFilter(1);
end;

procedure tfrm_ultimap.Button1Click(Sender: TObject);
begin

end;

procedure tfrm_ultimap.btn_not_called_click(Sender: TObject);
begin
  ApplyFilter(2);
end;

procedure tfrm_ultimap.Button5Click(Sender: TObject);
var
  n: TAvgLvlTreeNode;
  d: p_branchdata;
  Count: integer;
  maxvalidlist: integer;
begin
  if branchtree = nil then exit;

  Count := 0;

  if length(valid_list) = 0 then
    setlength(valid_list, 1024);

  maxvalidlist := length(valid_list);

  n := branchtree.FindLowest;
  if n <> nil then
  begin

    d := p_branchdata(n.Data);
    while d <> nil do
    begin
      if not d.wrong then
      begin
        Inc(Count);

        if Count >= maxvalidlist then
        begin
          maxvalidlist := maxvalidlist * 4;
          setlength(valid_list, maxvalidlist);
        end;

        valid_list[Count - 1] := d;

      end;
      d := d.Next;
    end;

  end;

  listview1.Items.Count := Count;
end;

procedure tfrm_ultimap.Button6Click(Sender: TObject);
var
  n: TAvgLvlTreeNode;
  d: p_branchdata;
  Count: integer;
begin
  flush;

  branchtree_cs.enter;
  try
    if (branchtree <> nil) and (messagedlg(rs_uu_this_will_bring_back_all_found_instructions,
      mtConfirmation, [mbYes, mbNo], 0) = mrYes) then
    begin
      n := branchtree.FindLowest;
      if n = nil then exit;

      d := p_branchdata(n.Data);
      while d <> nil do
      begin
        d.wrong := False;
        d := d.Next;
      end;
    end;

  finally
    branchtree_cs.leave;
  end;
end;

procedure tfrm_ultimap.btn_ret_click(Sender: TObject);
begin
  applyfilter(5);
end;

procedure tfrm_ultimap.cb_preemptive_flush_change(Sender: TObject);
begin
  flusher.Enabled := cb_preemptive_flush.Checked;
end;

procedure tfrm_ultimap.cbfilter_out_new_entries_change(Sender: TObject);
begin
  filteroutnewentries := cbfilter_out_new_entries.Checked;
end;

procedure tfrm_ultimap.Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
begin
  {$ifdef windows}
  if key=VK_RETURN then
    btn_filter_call_count.click;
{$endif}
end;

function tfrm_ultimap.iscall(address: ptruint): boolean;
var
  iscall: boolean;
  x: string;
  a: ptruint;
begin
  if call_table = nil then
  begin
    call_table := TMap.Create(ituPtrSize, sizeof(boolean));
    iscalldisassembler := t_disassembler.Create;
  end;

  if not call_table.GetData(address, iscall) then
  begin
    a := address;
    iscalldisassembler.disassemble(a, x);
    iscall := iscalldisassembler.LastDisassembleData.iscall;

    call_table.Add(address, iscall);
  end;

  Result := iscall;
end;

function tfrm_ultimap.isret(address: ptruint): boolean;
var
  isret: boolean;
  x: string;
  a: ptruint;
begin
  if ret_table = nil then
  begin
    ret_table := TMap.Create(ituPtrSize, sizeof(boolean));
    isretdisassembler := t_disassembler.Create;
  end;

  if not ret_table.GetData(address, isret) then
  begin
    a := address;
    isretdisassembler.disassemble(a, x);
    isret := iscalldisassembler.LastDisassembleData.isret;

    ret_table.Add(address, isret);
  end;

  Result := isret;
end;

procedure tfrm_ultimap.ApplyFilter(f: integer);
var
  n: TAvgLvlTreeNode;
  d: p_branchdata;
  wrongcount: integer;
  notwrong: integer;

  countvalue: integer;
  list: TStringList;

  startaddress, stop_address: PtrUInt;

  r: TModalResult;
begin
  if branchtree = nil then
  begin
    errorbeep;
    exit;
  end;

  flush;

  if f = 3 then
    countvalue := StrToInt(edit1.Text);

  if f = 4 then
  begin
    list := TStringList.Create;
    get_module_list(list, True);
    try

      with tfrm_selection_list.Create(self, list) do
      begin
        r := showmodal;

        if r <> mrOk then exit;

        if ItemIndex = -1 then exit;

        startaddress := tmoduledata(list.objects[ItemIndex]).moduleaddress;
        stop_address := tmoduledata(list.objects[ItemIndex]).moduleaddress +
          tmoduledata(list.objects[ItemIndex]).modulesize;

      end;

    finally
      clean_module_list(list);
      list.Free;
    end;

  end;

  wrongcount := 0;
  notwrong := 0;

  branchtree_cs.enter;

  try

    n := branchtree.FindLowest;
    if n <> nil then
    begin

      d := p_branchdata(n.Data);
      while d <> nil do
      begin
        if not d.wrong then
        begin
          case f of
            0: if not d.is_called then d.wrong := True;
            1: if d.is_called then d.wrong := True;
            2: if not iscall(d.last_from_address) then d.wrong := True;
            3: if d.Count <> countvalue then d.wrong := True;
            4: if not in_range_q(d.to_address, startaddress, stop_address) then d.wrong := True;
            5: if isret(d.last_from_address) then d.wrong := True;
          end;

          if d.wrong then Inc(wrongcount)
          else
            Inc(notwrong);
        end;

        d.is_called := False;
        d := d.Next;
      end;
    end;

  finally
    branchtree_cs.Leave;
  end;

  lbl_lastfilterresult.Caption := format(rs_uu_last_filter_results, [wrongcount, notwrong]);
  beep;
end;

procedure tfrm_ultimap.filter_click(Sender: TObject);
var
  i, f: integer;
begin
  f := (Sender as TButton).tag;

  ApplyFilter(f);
end;

procedure tfrm_ultimap.flusher_timer(Sender: TObject);
begin
  {$ifdef windows}
  if btn_stop.enabled then
    ultimap_flush;
{$endif}
end;

procedure tfrm_ultimap.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var
  i: integer;
begin
  if btn_stop.Enabled then
    btn_stop.click;

  for i := 0 to 2 do
    if filter_hotkey[i] <> nil then
      FreeAndNil(filter_hotkey[i]);

  CloseAction := cafree;
  frm_ultimap := nil;
end;

procedure tfrm_ultimap.FormCreate(Sender: TObject);
var
  x: t_window_pos_array;
  i: integer;
  kc: t_key_combo;
  ne: TNotifyEvent;
begin
  filteroutnewentries := False;
  edt_worker_count.Text := IntToStr(GetCPUCount);
  label4.Caption := IntToStr(sizeof(TBTS));

  flushcs := TCriticalSection.Create;

  setlength(x, 0);
  ne := nil;

  userdefinedpos := load_form_position(self, x);

  if length(x) >= 3 * 6 then
  begin
    for i := 0 to 2 do
    begin
      if x[6 * i + 0] = 1 then
      begin
        case i of
          0: ne := btn_executed.onclick;
          1: ne := btn_not_executed.onclick;
          2: ne := btn_pause.onclick;
        end;

        kc[0] := x[6 * i + 1];
        kc[1] := x[6 * i + 2];
        kc[2] := x[6 * i + 3];
        kc[3] := x[6 * i + 4];
        kc[4] := x[6 * i + 5];

        filter_hotkey[i] := t_generic_hotkey.Create(ne, kc);
      end;

    end;

  end;

end;

procedure tfrm_ultimap.FormDestroy(Sender: TObject);
var
  x: array of integer;
  i: integer;
begin
  setlength(x, 3 * 6);
  for i := 0 to length(x) - 1 do
    x[i] := 0;

  for i := 0 to 2 do
  begin
    if filter_hotkey[i] <> nil then
    begin
      x[6 * i + 0] := 1;
      x[6 * i + 1] := filter_hotkey[i].keys[0];
      x[6 * i + 2] := filter_hotkey[i].keys[1];
      x[6 * i + 3] := filter_hotkey[i].keys[2];
      x[6 * i + 4] := filter_hotkey[i].keys[3];
      x[6 * i + 5] := filter_hotkey[i].keys[4];
    end;
  end;

  saveformposition(self, x);
end;

procedure tfrm_ultimap.FormShow(Sender: TObject);
begin
  autosize := False;
  constraints.MinWidth := panel4.Width + panel6.Width;
  if not userdefinedpos then
    Width := constraints.MinWidth;

end;

procedure tfrm_ultimap.label7_click(Sender: TObject);
begin

end;

procedure tfrm_ultimap.list_view1_data(Sender: TObject; Item: TListItem);
begin
  item.Caption := symhandler.get_name_from_address(valid_list[item.Index].to_address,
    True, True, False);
  item.SubItems.Add(symhandler.get_name_from_address(valid_list[item.Index].last_from_address,
    True, True, False));
  item.SubItems.Add(IntToStr(valid_list[item.Index].Count));

  {$ifdef predictlog}
  if valid_list[item.Index].predicted then
    item.subitems.add('X');
{$endif}

end;

procedure tfrm_ultimap.ListView1DblClick(Sender: TObject);
var
  x: integer;
begin
  if listview1.selected <> nil then
  begin
    x := listview1.ScreenToClient(mouse.CursorPos).x;
    if x > listview1.Column[0].Width then
      memory_browser.disassemblerview.selected_address :=
        valid_list[listview1.selected.Index].last_from_address
    else
      memory_browser.disassemblerview.selected_address :=
        valid_list[listview1.selected.Index].to_address;

    if not memory_browser.Visible then
      memory_browser.Show;
  end;
end;

procedure tfrm_ultimap.MenuItem1Click(Sender: TObject);
var
  i: integer;
  p: tpoint;
  a, a2: ptruint;
  size: integer;
begin
  p := PopupMenu1.PopupPoint;
  for i := 0 to listview1.Items.Count - 1 do
  begin
    if listview1.Items[i].Selected then
    begin
      if p.x > listview1.Column[0].Width then
        a := valid_list[i].last_from_address
      else
        a := valid_list[i].to_address;

      a2 := a;
      disassemble(a2);

      advanced_options.add_to_code_list(a, a2 - a, False, True);
    end;
  end;
end;

procedure tfrm_ultimap.mi_copy_to_clipboard_click(Sender: TObject);
var
  i: integer;
  a, a2: ptruint;
  size: integer;

  r: TStringList;
  s: string;
begin
  r := TStringList.Create;

  for i := 0 to listview1.Items.Count - 1 do
  begin
    if listview1.Items[i].Selected then
    begin
      s := listview1.Items[i].Caption;
      s := s + '-' + listview1.Items[i].SubItems[0];
      s := s + '-' + listview1.Items[i].SubItems[1];
      r.add(s);
    end;
  end;

  Clipboard.AsText := r.Text;
  r.Free;
end;

procedure tfrm_ultimap.mi_set_hotkey_click(Sender: TObject);
var
  f: tfrm_hotkey_ex;
  i: integer;
begin
  if pm_set_hotkey.PopupComponent <> nil then
  begin
    i := pm_set_hotkey.PopupComponent.Tag;

    f := tfrm_hotkey_ex.Create(self);

    if filter_hotkey[i] <> nil then
    begin
      f.newhotkey := filter_hotkey[i].keys;
      f.edt_hotkey.Text := convert_key_combo_to_string(f.newhotkey);
    end;

    if (f.showmodal = mrOk) and (f.newhotkey[0] <> 0) then
    begin
      if filter_hotkey[i] = nil then
        filter_hotkey[i] := t_generic_hotkey.Create(TButton(pm_set_hotkey.PopupComponent).OnClick,
          f.newhotkey)
      else
        filter_hotkey[i].keys := f.newhotkey;
    end;

    f.Free;
  end;
end;

procedure tfrm_ultimap.MenuItem2Click(Sender: TObject);
begin
  flush;
  listview1.Refresh;
end;

procedure tfrm_ultimap.mi_remove_hotkey_click(Sender: TObject);
var
  i: integer;
begin
  if pm_set_hotkey.PopupComponent <> nil then
  begin
    i := pm_set_hotkey.PopupComponent.Tag;
    if filter_hotkey[i] <> nil then
      FreeAndNil(filter_hotkey[i]);
  end;
end;

procedure tfrm_ultimap.pm_set_hotkey_popup(Sender: TObject);
var
  i: integer;
begin
  if pm_set_hotkey.PopupComponent <> nil then
  begin
    i := pm_set_hotkey.PopupComponent.Tag;

    mi_set_hotkey.Enabled := filter_hotkey[i] = nil;
    mi_remove_hotkey.Enabled := not mi_set_hotkey.Enabled;

    if mi_remove_hotkey.Enabled then
      mi_remove_hotkey.Caption := Format(rs_remove_hotkey,
        [convert_key_combo_to_string(filter_hotkey[i].keys)]);
  end
  else
  begin
    mi_set_hotkey.Enabled := False;
    mi_remove_hotkey.Enabled := False;
  end;
end;

procedure tfrm_ultimap.Timer1Timer(Sender: TObject);
begin
  label3.Caption := IntToStr(total_branches);
  listview1.Refresh;
end;

procedure tfrm_ultimap.flush;
var
  i: integer;
begin
  if workercount = 0 then exit;

  {$ifdef windows}

  is_flushing:=false;

  flushcs.enter;
  try
    cpulist:=[];
    ResetEvent(hashandled);
    workdone:=0;
    is_flushing:=true;
  finally
    flushcs.leave;
  end;

  ultimap_flush;
  WaitForSingleObject(hashandled, 5000);

  is_flushing:=false;

  flushcs.enter;
  try
    cpulist:=[];
    ResetEvent(hashandled);
    workdone:=0;
    is_flushing:=true;
  finally
    flushcs.leave;
  end;
  ultimap_flush;
  WaitForSingleObject(hashandled, 5000);

  is_flushing:=false;

{$endif}
end;

initialization

end.
