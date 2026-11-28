unit frmcodefilterunit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, ExtCtrls, maps, Menus, syncobjs, newkernelhandler,
  ProcessHandlerUnit, CodeFilterCallOrAllDialog, PEInfoFunctions, PEInfounit,
  lua, lualib, lauxlib, LuaForm, LuaClass{$ifdef darwin},macport{$endif}, betterControls;

type

  tfrm_code_filter = class(TForm)
    btnCancel: TButton;
    btn_filter_out_executed_addresses: TButton;
    btn_filter_out_non_executed_addresses: TButton;
    btn_load_addresses_by_disassembling: TButton;
    btn_load_addresses_from_file: TButton;
    btn_load_addresses_from_trace: TButton;
    btn_show_list: TButton;
    btn_start: TButton;
    btn_stop: TButton;
    btn_from_unwind_info: TButton;
    frm_launch_branch_mapper: TButton;
    GroupBox1: TGroupBox;
    cf_image_list: TImageList;
    Label1: TLabel;
    Label3: TLabel;
    lbl_execute_count: TLabel;
    lblStatus: TLabel;
    lbl_address_list: TLabel;
    lv_results: TListView;
    mi_save_address_list: TMenuItem;
    mi_clear_list: TMenuItem;
    mi_delete_selected_items: TMenuItem;
    MenuItem4: TMenuItem;
    OpenDialog: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    pnlStatus: TPanel;
    Panel4: TPanel;
    Panel5: TPanel;
    pb_progress: TProgressBar;
    pmResults: TPopupMenu;
    SaveDialog: TSaveDialog;
    Timer1: TTimer;
    procedure btn_cancel_click(Sender: TObject);
    procedure btn_load_addresses_by_disassembling_click(Sender: TObject);
    procedure btn_load_addresses_from_file_click(Sender: TObject);
    procedure btn_load_addresses_from_trace_click(Sender: TObject);
    procedure btn_show_list_click(Sender: TObject);
    procedure btn_start_click(Sender: TObject);
    procedure btn_stop_click(Sender: TObject);
    procedure btn_from_unwind_info_click(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure frm_launch_branch_mapper_click(Sender: TObject);
    procedure button7_click(Sender: TObject);
    procedure filter_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure lv_results_data(Sender: TObject; Item: TListItem);
    procedure lv_results_dbl_click(Sender: TObject);
    procedure mi_save_address_list_click(Sender: TObject);
    procedure mi_delete_selected_items_click(Sender: TObject);
    procedure mi_clear_list_click(Sender: TObject);
    procedure panel2_click(Sender: TObject);
    procedure panel3_click(Sender: TObject);
    procedure pm_results_popup(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    call_map_mrew: TMultiReadExclusiveWriteSynchronizer;
    call_map: TMap;

    addressList: TList;
    address_list_cs: TCriticalSection;

    Count: integer;

    worker: TThread;
    address_list_builder: TThread;
    fgui: boolean;
    nextfilter: (f_no_filter, f_has_been_executed, fHasNotBeenExecuted);

    ModuleList: TStringList;
    breakpoints_set: boolean;

    procedure addAddress(address: ptruint);
    procedure enable_all_breakpoints;
    procedure disable_all_breakpoints(wait: boolean = False);

    procedure done;

    procedure dofilter;

    procedure set_gui(state: boolean);
    property gui: boolean read fgui write set_gui;

    function module_list_selection_list_sel_to_text(index: integer; list_text: string): string;

    procedure assembly_scan_result_found(address: ptruint; s: string);
    procedure assembly_scan_done(Sender: TObject);
    procedure assembly_scan_destroyed(Sender: TObject);
  public
    function is_in_list(address: ptruint): boolean;
    function is_breakpoint(address: ptruint; var originalbyte: byte): boolean;
    function handle_breakpoint(address: ptruint): boolean;
    property has_breakpoints_set: boolean read breakpoints_set;
  end;

procedure initialize_lua_code_filter;

var
  frm_code_filter: tfrm_code_filter;

implementation

{$R *.lfm}

uses CEFuncProc, DissectCodeunit, DissectCodeThread, frmDisassemblyscanunit,
  frmSelectionlistunit, commonTypeDefs, symbolhandler, MemoryBrowserFormUnit,
  CEDebugger, frmBranchMapperUnit, symbolhandlerstructs, LuaHandler;

type
  tbp_info = record
    address: ptruint;
    has_been_executed: boolean;
    originalByte: byte;
  end;
  pbp_info = ^tbp_info;

  t_worker_type = (wt_set_breakpoints, wt_remove_breakpoints, wt_filter_out_executed_addresses,
    wt_filter_out_non_executed_addresses);

  TWorker = class(TThread)
  private
    position: integer;
    workertype: t_worker_type;
    procedure done;
  public
    procedure filter(wanted_has_been_executed_state: boolean);
    procedure enable_all_breakpoints;
    procedure disable_all_breakpoints;
    procedure Execute; override;
    constructor create_enabler;
    constructor create_disabler;
    constructor create_has_been_executed_filter;
    constructor create_has_not_been_executed_filter;
  end;

  taddresslist_builder = class(TThread)
  private
    procedure done;
  public
    procedure Execute; override;
    constructor Create;
  end;

resourcestring
  rs_open_an_address_file = 'Open an address file';
  rs_save_an_address_file = 'Save an address file';
  rs_address_list = 'Address List (%d)';
  rs_code_filter = 'Code Filter';
  rs_x_is_an_invalid_range = '%s is an invalid range (xxxx-xxxx)';
  rs_setting_breakpoints = 'Setting breakpoints';
  rs_filtering_addresses = 'Filtering addresses';
  rsCancel = 'Cancel List Refresh';
  rs_yes = 'Yes';
  rs_no = 'No';
  rs_show_refresh_list = 'Refresh list';
  rs_assembly_scan_please_wait = 'Assembly Scan. Please wait';

procedure taddresslist_builder.done;
begin
  frm_code_filter.btn_show_list.Caption := rs_show_refresh_list;
  frm_code_filter.btn_show_list.Enabled := True;
end;

procedure taddresslist_builder.Execute;
var
  mi: TMapIterator;
  cs: TCriticalSection;
  al: TList;
  bpinfo: pbp_info;
begin
  frm_code_filter.call_map_mrew.Beginread;
  al := frm_code_filter.addressList;
  cs := frm_code_filter.address_list_cs;
  try
    mi := TMapIterator.Create(frm_code_filter.call_map);

    cs.Enter;
    try
      al.Clear;
      al.Capacity := frm_code_filter.call_map.Count;
    finally
      cs.leave;
    end;

    mi.First;
    while (not mi.EOM) and (not terminated) do
    begin
      mi.GetData(bpinfo);
      cs.enter;
      al.Add(bpinfo);
      cs.leave;

      mi.Next;
    end;
    mi.Free;
  finally
    frm_code_filter.call_map_mrew.Endread;
    queue(done);
  end;
end;

constructor taddresslist_builder.Create;
begin
  inherited Create(False);
end;

procedure TWorker.done;
begin

  frm_code_filter.done;
end;

procedure TWorker.filter(wanted_has_been_executed_state: boolean);
var
  mi: TMapIterator;
  bpinfo: pbp_info;
  address: ptruint;
  cc: byte = $cc;
  x: ptruint;
begin
  frm_code_filter.call_map_mrew.Beginwrite;
  try
    mi := TMapIterator.Create(frm_code_filter.call_map);
    mi.First;
    while (mi.valid and (not (mi.EOM or terminated))) do
    begin
      mi.GetData(bpinfo);
      address := bpinfo^.address;

      mi.Next;

      if bpinfo^.has_been_executed <> wanted_has_been_executed_state then
      begin
        frm_code_filter.call_map.Delete(address);

        if frm_code_filter.breakpoints_set and (not bpinfo^.has_been_executed) then
          WriteProcessMemory(processhandle, pointer(address), @bpinfo^.originalByte, 1, x);

        freemem(bpinfo);
      end
      else
      begin

        if frm_code_filter.breakpoints_set and bpinfo^.has_been_executed then
        begin
          WriteProcessMemory(processhandle, pointer(address), @cc, 1, x);
          bpinfo^.has_been_executed := False;
        end;

      end;
    end;

    mi.Free;
  finally
    frm_code_filter.call_map_mrew.Endwrite;
  end;
end;

procedure TWorker.enable_all_breakpoints;
var
  mi: TMapIterator;
  bpinfo: pbp_info;
  address: ptruint;

  cc: byte = $cc;
  x: ptruint;
begin
  position := 0;
  frm_code_filter.Count := 0;
  frm_code_filter.call_map_mrew.Beginread;
  mi := TMapIterator.Create(frm_code_filter.call_map);
  mi.First;
  while (not mi.EOM or terminated) do
  begin
    mi.GetID(address);
    mi.GetData(bpinfo);
    ReadProcessMemory(processhandle, pointer(address), @bpinfo^.originalByte, 1, x);
    bpinfo^.has_been_executed := False;

    WriteProcessMemory(processhandle, pointer(address), @cc, 1, x);
    Inc(position);

    mi.Next;
  end;
  mi.Free;
  frm_code_filter.call_map_mrew.Endread;
end;

procedure TWorker.disable_all_breakpoints;
var
  mi: TMapIterator;
  bpinfo: pbp_info;
  address: ptruint;

  oldcount: integer;
  x: ptruint;
begin
  position := 0;
  frm_code_filter.call_map_mrew.Beginread;

  mi := TMapIterator.Create(frm_code_filter.call_map);
  mi.First;
  while not mi.EOM do
  begin
    mi.GetID(address);
    mi.GetData(bpinfo);
    if not bpinfo^.has_been_executed then
      WriteProcessMemory(processhandle, pointer(address), @bpinfo^.originalByte, 1, x);

    Inc(position);

    mi.Next;
  end;
  mi.Free;
  frm_code_filter.call_map_mrew.Endread;

  sleep(50);
  oldcount := frm_code_filter.Count;
  while oldcount <> frm_code_filter.Count do
  begin
    oldcount := frm_code_filter.Count;
    sleep(500);
  end;
end;

procedure TWorker.Execute;
begin
  case workertype of
    wt_set_breakpoints: enable_all_breakpoints;
    wt_remove_breakpoints: disable_all_breakpoints;
    wt_filter_out_executed_addresses: filter(False);
    wt_filter_out_non_executed_addresses: filter(True);
  end;

  queue(done);
end;

constructor TWorker.create_has_been_executed_filter;
begin
  workertype := wt_filter_out_non_executed_addresses;
  inherited Create(False);
end;

constructor TWorker.create_has_not_been_executed_filter;
begin
  workertype := wt_filter_out_executed_addresses;
  inherited Create(False);
end;

constructor Tworker.create_disabler;
begin
  workertype := wt_remove_breakpoints;
  inherited Create(False);
end;

constructor Tworker.create_enabler;
begin
  workertype := wt_set_breakpoints;
  inherited Create(False);
end;

procedure tfrm_code_filter.panel2_click(Sender: TObject);
begin

end;

procedure tfrm_code_filter.panel3_click(Sender: TObject);
begin

end;

procedure tfrm_code_filter.pm_results_popup(Sender: TObject);
begin
  mi_save_address_list.Enabled := lv_results.items.Count > 0;
  mi_clear_list.Enabled := lv_results.items.Count > 0;
  mi_delete_selected_items.Enabled := lv_results.selected <> nil;
end;

procedure tfrm_code_filter.Timer1Timer(Sender: TObject);
var
  oldc, newc: integer;
begin
  lbl_execute_count.Caption := IntToStr(Count);

  if worker <> nil then
    pb_progress.position := trunc((Tworker(worker).position / call_map.Count) * 100);

  address_list_cs.enter;
  try
    oldc := lv_results.Items.Count;
    newc := addresslist.Count;
    if oldc <> newc then
      lv_results.Items.Count := newc;
  finally
    address_list_cs.Leave;
  end;

  lv_results.Refresh;
end;

procedure tfrm_code_filter.done;
begin
  pnlStatus.Visible := False;
  gui := True;
  btnCancel.Visible := False;

  if Tworker(worker).workertype = wt_remove_breakpoints then
    breakpoints_set := False;

  btn_start.Enabled := breakpoints_set = False;
  btn_stop.Enabled := breakpoints_set;

  if (Tworker(worker).workertype = wt_remove_breakpoints) and (nextfilter <> f_no_filter) then dofilter
  else
  begin
    btn_show_list.Enabled := True;
    btn_show_list.Click;
  end;

  lbl_address_list.Caption := format(rs_address_list, [call_map.Count]);
end;

procedure tfrm_code_filter.dofilter;
begin
  if nextfilter = f_no_filter then exit;

  if worker <> nil then
    FreeAndNil(worker);

  lblStatus.Caption := rs_filtering_addresses;
  pnlStatus.Visible := True;

  gui := False;
  if nextfilter = f_has_been_executed then
    worker := TWorker.create_has_been_executed_filter
  else
  if nextfilter = fHasNotBeenExecuted then
    worker := TWorker.create_has_not_been_executed_filter;

  btn_show_list.Enabled := False;

  nextfilter := f_no_filter;
end;

procedure tfrm_code_filter.set_gui(state: boolean);
begin
  btn_filter_out_non_executed_addresses.Enabled := state;
  btn_filter_out_executed_addresses.Enabled := state;
  btn_start.Enabled := state;
  btn_load_addresses_from_trace.Enabled := state;
  btn_load_addresses_by_disassembling.Enabled := state;
  btn_load_addresses_from_file.Enabled := state;

  btn_stop.Enabled := state;
end;

procedure tfrm_code_filter.enable_all_breakpoints;
begin
  if not startdebuggerifneeded then exit;

  if worker <> nil then
  begin
    worker.Free;
    worker := nil;
  end;

  breakpoints_set := True;

  gui := False;
  lblStatus.Caption := rs_setting_breakpoints;
  pnlStatus.Visible := True;
  worker := tworker.create_enabler;

  btnCancel.Visible := True;
  btnCancel.Enabled := True;
  btn_stop.Enabled := False;
end;

procedure tfrm_code_filter.disable_all_breakpoints(wait: boolean = False);
begin
  if worker <> nil then
  begin
    worker.Free;
    worker := nil;
  end;

  gui := False;
  lblStatus.Caption := 'Removing breakpoints';
  pnlStatus.Visible := True;
  worker := tworker.create_disabler;

  if wait then
  begin
    worker.WaitFor;
    FreeAndNil(worker);
    breakpoints_set := False;
  end
  else
  begin
    btn_start.Enabled := False;
    btn_stop.Enabled := False;
  end;

end;

procedure tfrm_code_filter.addAddress(address: ptruint);
var
  ob: byte;
  x: ptruint;
  bpinfo: pbp_info;
begin
  if readprocessmemory(processhandle, pointer(address), @ob, 1, x) then
  begin
    getmem(bpinfo, sizeof(tbp_info));
    bpinfo^.address := address;
    bpinfo^.originalByte := ob;
    bpinfo^.has_been_executed := False;

    call_map_mrew.Beginwrite;
    try
      if not call_map.HasId(address) then
        call_map.Add(address, bpinfo);
    finally
      call_map_mrew.Endwrite;
    end;

  end;
end;

function tfrm_code_filter.is_in_list(address: ptruint): boolean;
var
  bpinfo: pbp_info;
begin
  call_map_mrew.Beginread;
  Result := call_map.HasId(address);
  call_map_mrew.Endread;
end;

function tfrm_code_filter.is_breakpoint(address: ptruint; var originalbyte: byte): boolean;
var
  bpinfo: pbp_info;
begin
  call_map_mrew.Beginread;

  if call_map.GetData(address, bpinfo) then
  begin
    originalbyte := bpinfo^.originalByte;
    Result := bpinfo^.has_been_executed;
  end
  else
    Result := False;

  call_map_mrew.Endread;
end;

function tfrm_code_filter.handle_breakpoint(address: ptruint): boolean;
var
  bpinfo: pbp_info;
  x: ptruint;
begin
  call_map_mrew.Beginread;
  if call_map.GetData(address, bpinfo) then
  begin
    WriteProcessMemory(processhandle, pointer(address), @bpinfo^.originalByte, 1, x);
    bpinfo^.has_been_executed := True;
    Result := True;

    Inc(Count);
  end
  else
    Result := False;

  call_map_mrew.Endread;
end;

procedure tfrm_code_filter.FormCreate(Sender: TObject);
begin
  call_map_mrew := TMultiReadExclusiveWriteSynchronizer.Create;
  call_map := TMap.Create(ituPtrSize, sizeof(pbp_info));

  addresslist := TList.Create;
  address_list_cs := TCriticalSection.Create;

  nextfilter := f_no_filter;

  load_form_position(self);
end;

procedure tfrm_code_filter.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_code_filter.btn_load_addresses_from_trace_click(Sender: TObject);
var
  tv: TTreeview = nil;
  temp: dword;
  f: tfilestream = nil;
  m: tmemorystream = nil;
  d: TForm;

  callorall: t_call_or_all_dialog = nil;

  callonly: boolean;

  i, sep: integer;

  s: string;
  a: ptruint;
begin
  OpenDialog.Filter := 'CE Trace (*.cetrace)|*.cetrace|All file (*.*)|*.*';
  OpenDialog.Title := 'Open a CE Trace file';

  if opendialog.Execute then
  begin
    f := TFileStream.Create(opendialog.filename, fmOpenRead or fmShareDenyNone);
    try
      f.ReadBuffer(temp, sizeof(temp));
      f.readbuffer(temp, sizeof(temp));

      m := TMemoryStream.Create;
      if temp > 0 then
        m.CopyFrom(f, temp);

      m.Position := 0;
      tv := TTreeView.Create(self);
      tv.LoadFromStream(m);

      callorall := t_call_or_all_dialog.Create(self);
      case callorall.showmodal of
        mrCancel: exit;
        mrNoToAll: callonly := True;
        mrAll: callonly := False;
      end;

      for i := 0 to tv.Items.Count - 1 do
      begin
        s := tv.items[i].Text;
        if (not callonly) or (pos('call ', s) > 0) then
        begin
          sep := pos('-', s);
          if sep > 0 then
          begin
            s := trim(copy(s, 1, sep - 1));
            a := strtoint64('$' + s);
            addAddress(a);
          end;
        end;
      end;

    finally
      if callorall <> nil then
        callorall.Free;

      if m <> nil then
        m.Free;

      if tv <> nil then
        tv.Free;

      f.Free;

      lbl_address_list.Caption := format(rs_address_list, [call_map.Count]);
      btn_show_list.Click;

      btn_start.Enabled := call_map.Count > 0;
    end;
  end;
end;

procedure tfrm_code_filter.btn_show_list_click(Sender: TObject);
var
  mi: TMapIterator;
  starttime: qword;
begin
  if (address_list_builder = nil) or (address_list_builder.Finished) then
  begin
    if address_list_builder <> nil then
      FreeAndNil(address_list_builder);

    address_list_builder := taddresslist_builder.Create;
    btn_show_list.Caption := rsCancel;
  end
  else
  begin
    address_list_builder.terminate;
    btn_show_list.Enabled := False;
  end;
end;

procedure tfrm_code_filter.btn_cancel_click(Sender: TObject);
begin
  if worker <> nil then
  begin
    worker.Terminate;
    worker.WaitFor;
  end;

  btnCancel.Enabled := False;
  disable_all_breakpoints;
end;

procedure tfrm_code_filter.assembly_scan_result_found(address: ptruint; s: string);
begin
  addAddress(address);
end;

procedure tfrm_code_filter.assembly_scan_done(Sender: TObject);
begin
  tfrm_disassemblyscan(Sender).Close;
end;

procedure tfrm_code_filter.assembly_scan_destroyed(Sender: TObject);
begin
  btn_load_addresses_by_disassembling.Enabled := True;

  lbl_address_list.Caption := format(rs_address_list, [call_map.Count]);
  btn_show_list.Click;

  btn_start.Enabled := call_map.Count > 0;
end;

function tfrm_code_filter.module_list_selection_list_sel_to_text(index: integer;
  list_text: string): string;
begin
  if ModuleList <> nil then
    Result := inttohex(tmoduledata(ModuleList.Objects[index]).moduleaddress, 8) +
      '-' + inttohex(tmoduledata(ModuleList.Objects[index]).moduleaddress + tmoduledata(
      ModuleList.Objects[index]).modulesize, 8)
  else
    Result := '';
end;

procedure tfrm_code_filter.btn_load_addresses_by_disassembling_click(Sender: TObject);
var
  sellist: tfrm_selection_list;
  s: TStringList;
  scanner: tfrm_disassemblyscan;

  rangetext: string;
  i: integer;

  startstr, stopstr: string;
  start, stop: ptruint;

  md: tmoduledata;

  buf: array [0..4096] of byte;
  x: ptruint;

  base: ptruint;
  codebase: ptruint;
  codesize: integer;
begin
  if ModuleList <> nil then
    clean_module_list(ModuleList);

  ModuleList := TStringList.Create;
  get_module_list(ModuleList, True);

  for i := 0 to ModuleList.Count - 1 do
  begin
    md := tmoduledata(ModuleList.Objects[i]);
    base := md.moduleaddress;

    if ReadProcessMemory(processhandle, pointer(base), @buf[0], 4096, x) then
    begin
      codebase := peinfo_getcodebase(@buf[0], 4096);
      codesize := peinfo_getcodesize(@buf[0], 4096);

      if (codebase > 0) and (codesize > 0) then
      begin
        md.moduleaddress := base + codebase;
        md.modulesize := codesize;
      end;
    end;
  end;

  sellist := tfrm_selection_list.Create(self, ModuleList);
  sellist.Caption := rs_code_filter;
  sellist.selection_to_text := module_list_selection_list_sel_to_text;
  sellist.custom_input := True;

  if sellist.ShowModal = mrOk then
  begin
    rangetext := sellist.selected;
    i := pos('-', rangetext);
    if i = 0 then raise Exception(format(rs_x_is_an_invalid_range, [rangetext]));

    startstr := copy(rangetext, 1, i - 1);
    stopstr := copy(rangetext, i + 1, length(rangetext));

    start := symhandler.get_address_from_name(startstr);
    stop := symhandler.get_address_from_name(stopstr);

    scanner := tfrm_disassemblyscan.Create(self);
    s := TStringList.Create;
    s.add('call *');

    scanner.stringstofind := s;
    scanner.on_result_found := assembly_scan_result_found;
    scanner.on_scan_done := assembly_scan_done;
    scanner.OnDestroy := assembly_scan_destroyed;
    scanner.startaddress := start;
    scanner.stop_address := stop;

    scanner.Caption := rs_assembly_scan_please_wait;

    s.Free;

    scanner.Show;
    btn_load_addresses_by_disassembling.Enabled := False;
  end;

  FreeAndNil(sellist);
end;

procedure tfrm_code_filter.btn_load_addresses_from_file_click(Sender: TObject);
var
  l: TStringList;
  i: integer;
  ext: string;

  Count: integer;
  x: word;
  f: tfilestream;

  s: string;
  ml: TStringList;
  baseaddresses: array of ptruint;
  modinfo: TModuleInfo;
  address: ptruint;
begin
  OpenDialog.Filter := 'Address files (*.txt;*.ceaddress)|*.ceaddress;*.txt|All file (*.*)|*.*';
  OpenDialog.Title := rs_open_an_address_file;

  if OpenDialog.Execute then
  begin
    ext := ExtractFileExt(opendialog.filename);
    if ext = '.txt' then
    begin
      l := TStringList.Create;
      l.LoadFromFile(opendialog.FileName
        {$if FPC_FULLVERSION>=030200}
        , True
        {$endif}
        );
      for i := 0 to l.Count - 1 do
        addAddress(symhandler.get_address_from_name(trim(l[i])));

      l.Free;
    end
    else
    if ext = '.ceaddress' then
    begin
      f := tfilestream.Create(opendialog.filename, fmOpenRead or fmShareDenyNone);
      try
        Count := f.ReadWord;

        ml := TStringList.Create;

        setlength(baseaddresses, Count);
        for i := 0 to Count - 1 do
        begin
          s := f.ReadAnsiString;
          ml.add(s);
          if symhandler.getmodulebyname(s, modinfo) then
            baseaddresses[i] := modinfo.baseaddress
          else
            baseaddresses[i] := 0;
        end;

        while f.Position < f.Size do
        begin
          x := f.ReadWord;
          if x = $ffff then
            addAddress(f.ReadQWord)
          else
          begin
            address := f.ReadQWord;
            if baseaddresses[x] <> 0 then
              addAddress(baseaddresses[x] + address);
          end;
        end;
      finally
        f.Free;
      end;
    end;

    lbl_address_list.Caption := format(rs_address_list, [call_map.Count]);
    btn_show_list.Click;

    btn_start.Enabled := call_map.Count > 0;
  end;
end;

procedure tfrm_code_filter.btn_start_click(Sender: TObject);
begin
  enable_all_breakpoints;
end;

procedure tfrm_code_filter.btn_stop_click(Sender: TObject);
begin
  nextfilter := f_no_filter;
  disable_all_breakpoints;
end;

procedure tfrm_code_filter.btn_from_unwind_info_click(Sender: TObject);
{$ifdef windows}
type
  UNWIND_INFO=bitpacked record
    version: 0..7;
    flags: 0..31;
    size_of_prolog: byte;
    count_of_unwind_codes: byte;
    frameregister: 0..15;
    frameregisteroffset: 0..15;
  end;

  PUNWIND_INFO=^UNWIND_INFO;

var
  sellist: tfrm_selection_list;
  md: tmoduledata;

  el: t_exception_list;
  i: integer;

  rte: t_run_time_entry;

  modulemem: PBytearray=nil;
  br: ptruint;

  pui: PUNWIND_INFO;

{$endif}
begin
  {$ifdef windows}
  if ModuleList<>nil then
    clean_module_list(ModuleList);

  ModuleList:=tstringlist.create;
  get_module_list(ModuleList,true);

  sellist:=tfrm_selection_list.Create(self, ModuleList);
  sellist.Caption:=rs_code_filter;
  sellist.selection_to_text:=module_list_selection_list_sel_to_text;

  if sellist.ShowModal=mrok then
  begin
    if sellist.itemindex<>-1 then
    begin
      md:=tmoduledata(ModuleList.objects[sellist.itemindex]);
      el:=peinfo_get_exception_list(md.moduleaddress);
      if el<>nil then
      begin
        getmem(modulemem, md.modulesize);
        try
          if (modulemem<>nil) and (not readprocessmemory(processhandle, pointer(md.moduleaddress), modulemem,md.modulesize,br)) then
            freememandnil(modulemem);

          for i:=0 to el.Count-1 do
          begin
            rte:=el[i];

            if (modulemem<>nil) then
            begin
              pui:=@modulemem[rte.unwind];
              if ((pui^.version<>1) or (pui^.flags=4)) then

              begin
                continue;
              end;

            end;

            addAddress(md.moduleaddress+rte.start);
          end;

        finally
          if (modulemem<>nil) then
            freememandnil(modulemem);
        end;
      end;

      el.free;
    end;

    lbl_address_list.caption:=format(rs_address_list, [call_map.Count]);
    btn_show_list.Click;

    btn_start.enabled:=call_map.count>0;
  end;
  {$else}
  MessageDlg('Only for windows', mtError, [mbOK], 0);
  {$endif}
end;

procedure tfrm_code_filter.FormShow(Sender: TObject);
begin
  btn_from_unwind_info.Visible := processhandler.is64Bit;

end;

procedure tfrm_code_filter.frm_launch_branch_mapper_click(Sender: TObject);
begin
  if frm_branch_mapper = nil then
    frm_branch_mapper := tfrm_branch_mapper.Create(application);

  frm_branch_mapper.Show;
end;

procedure tfrm_code_filter.button7_click(Sender: TObject);
begin

end;

procedure tfrm_code_filter.filter_click(Sender: TObject);
var
  has_been_executed: boolean;
begin
  if address_list_builder <> nil then
  begin
    address_list_builder.Terminate;
    address_list_builder.WaitFor;
    FreeAndNil(address_list_builder);
  end;

  addressList.Clear;
  lv_results.Items.Count := 0;

  case TButton(Sender).tag of
    0: nextfilter := f_has_been_executed;
    1: nextfilter := fHasNotBeenExecuted;
  end;

  dofilter;
  Count := 0;
end;

procedure tfrm_code_filter.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  if btnCancel.Enabled then
    btncancel.Click;

  if worker <> nil then
    worker.WaitFor;

  FreeAndNil(worker);
end;

procedure tfrm_code_filter.lv_results_data(Sender: TObject; Item: TListItem);
var
  i: TMapIterator;
  bpinfo: pbp_info;
begin
  address_list_cs.enter;
  if item.index < addresslist.Count then
  begin
    bpinfo := addresslist.Items[item.index];
    item.Caption := symhandler.get_name_from_address(bpinfo^.address);

    if bpinfo^.has_been_executed then
      item.SubItems.add(rs_yes)
    else
      item.SubItems.add(rs_no);
  end;

  address_list_cs.leave;
end;

procedure tfrm_code_filter.lv_results_dbl_click(Sender: TObject);
var
  bpinfo: pbp_info;
begin
  if lv_results.ItemIndex <> -1 then
  begin
    address_list_cs.enter;
    try
      bpinfo := addressList[lv_results.ItemIndex];
      memory_browser.disassemblerview.selected_address := bpinfo^.address;

    finally
      address_list_cs.leave;
    end;
  end;
end;

procedure tfrm_code_filter.mi_save_address_list_click(Sender: TObject);
var
  list: TStringList;
  i: integer;
begin
  savedialog.Filter := 'Address text file (*.txt)|*.txt|All file (*.*)|*.*';
  savedialog.Title := rs_save_an_address_file;
  savedialog.DefaultExt := '.txt';

  if savedialog.Execute then
  begin
    list := TStringList.Create;
    address_list_cs.enter;
    try
      list.Capacity := addresslist.Count;

      for i := 0 to addresslist.Count - 1 do
        list.add(symhandler.get_name_from_address(pbp_info(addresslist.Items[i])^.address));

      list.SaveToFile(savedialog.filename);
    finally
      address_list_cs.leave;
      list.Free;
    end;
  end;
end;

procedure tfrm_code_filter.mi_delete_selected_items_click(Sender: TObject);
var
  bpinfo: pbp_info;
  i: integer;

  delcount: integer;
  ItemIndex: integer;
begin
  if worker <> nil then
    worker.WaitFor;

  if btn_stop.Enabled then
    disable_all_breakpoints(True);

  delcount := 0;

  call_map_mrew.Beginwrite;
  address_list_cs.enter;

  for i := lv_results.items.Count - 1 downto 0 do
  begin
    if lv_results.items[i].Selected then
    begin
      bpinfo := addresslist.items[i];
      addresslist.Delete(i);
      call_map.Delete(bpinfo^.address);
      freemem(bpinfo);

      Inc(delcount);
    end;
  end;

  address_list_cs.leave;
  call_map_mrew.endwrite;

  lv_results.Items.Count := lv_results.Items.Count - delcount;
end;

procedure tfrm_code_filter.mi_clear_list_click(Sender: TObject);
var
  mi: TMapIterator;
  bpinfo: pbp_info;
begin
  if worker <> nil then
    worker.WaitFor;

  if btn_stop.Enabled then
    disable_all_breakpoints(True);

  call_map_mrew.Beginwrite;
  mi := TMapIterator.Create(call_map);

  while not mi.eom do
  begin
    mi.GetData(bpinfo);
    freemem(bpinfo);
    mi.Next;
  end;

  call_map.Clear;
  call_map_mrew.endwrite;

  addresslist.Clear;
  lv_results.items.Count := 0;
end;

function frm_code_filter_is_in_list(L: PLua_state): integer; cdecl;
var
  f: tfrm_code_filter;
  r: boolean;
  Count: integer;
begin
  Result := 0;
  f := tfrm_code_filter(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    lua_pushboolean(L, f.is_in_list(lua_tointeger(L, 1)));
    Result := 1;
  end;
end;

function lua_get_ultimap2(L: PLua_state): integer; cdecl;
begin
  luaclass_new_class(L, frm_code_filter);
  Result := 1;
end;

procedure frm_code_filter_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  custom_form_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'isInList',
    @frm_code_filter_is_in_list);
end;

procedure initialize_lua_code_filter;
begin
  lua_register(lua_vm, 'getCodeFilter', @lua_get_ultimap2);
end;

initialization
  registerclass(tfrm_code_filter);

  luaclass_register(tfrm_code_filter, @frm_code_filter_add_meta_data);

end.
end.
