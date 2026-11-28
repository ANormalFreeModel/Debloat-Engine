unit frmUltimap2Unit;

{$mode OBJFPC}{$H+}

interface

uses
  {$ifdef darwin}
  macport, mactypes,
  {$endif}
  {$ifdef windows}
  jwawindows, win32proc,  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs,
  ExtCtrls, StdCtrls, ComCtrls, EditBtn, Menus, iptnative, libipt, ProcessHandlerUnit,
  DBK32functions, commonTypeDefs, MemFuncs, AvgLvlTree, Math, FileMapping,
  syncobjs, CEFuncProc, registry, NewKernelHandler, LazFileUtils, disassembler,
  strutils, Clipbrd, lua, lualib, lauxlib, luaform, LuaClass, frmUltimapUnit,
  genericHotkey, Contnrs, maps, betterControls, DPIHelper;

const
  bif_invalidated = 1;
  bif_executed = 2;
  bif_is_call = 4;

type
  TRecordState = (rs_stopped, rs_processing, rs_recording);
  TFilterOption = (fo_none, fo_executed, fo_not_executed, fo_non_call_instructions,
    fo_execute_count_not_equal, fo_not_in_range, fo_reset_count, fo_reset_all);

  t_byte_info = packed record
    flags: byte;
    Count: byte;
  end;
  p_byte_info = ^t_byte_info;

  t_valid_entry = record
    address: ptruint;
    byte_info: p_byte_info;
  end;
  p_valid_entry = ^t_valid_entry;

  t_region_info = record
    address: ptruint;
    memory: pbyte;
    size: integer;

    info: p_byte_info;

  end;
  p_region_info = ^t_region_info;

  tfrm_ultimap2 = class;

  t_ultimap2_worker_command = (uwc_process_data, uwc_process_data_combined, uwc_terminate);

  t_ultimap2_worker_command_data = record
    command: t_ultimap2_worker_command;

    case t_ultimap2_worker_command of
      uwc_process_data: (Data: record
          oncompletion: PAPCFUNC;
          workers_active: plongint;
          Data: pointer;
          size: dword;
          end);

      uwc_process_data_combined: (datacombined: record
          oncompletion: PAPCFUNC;
          workers_active: plongint;
          data1: pointer;
          size1: dword;
          data2: pointer;
          size2: dword;
          end);
  end;

  p_ultimap2_worker_command_data = ^t_ultimap2_worker_command_data;

  t_ultimap2_worker = class(TThread)
  private
    commands: TQueue;
    commands_cs: TcriticalSection;

    has_command_event: TEvent;

    localregiontree: TAvgLvlTree;
    last_region: p_region_info;
    filecount: integer;

    filemap: t_file_mapping;

    disassembler: t_disassembler;

    ipt_config: pt_config;
    decoder: ppt_insn_decoder;
    callback_image: PPT_Image;

    rolloverhelper: pointer;
    rolloverhelpersize: integer;

    function region_compare(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;

    function add_ip_page_to_region_tree(IP: QWORD): p_region_info;
    function add_ip_block_to_region_tree(IP: QWORD): p_region_info;
    procedure handle_ip(ip: QWORD; c: pt_insn_class);
    procedure handle_ip_for_region(ip: qword; c: pt_insn_class; region: p_region_info);

    function waitForData(timeout: dword; var e: TUltimap2DataEvent): boolean;
    procedure continue_from_data(e: TUltimap2DataEvent);

    procedure parse_to_stringlist(insn: pt_insn; output: TStrings);

    procedure process_windows_ipt_data_with_roll_over_implementation(data1: pointer;
      datasize1: dword; data2: pointer; datasize2: dword; oncompletion: PAPCFUNC;
      workers_active: plongint);
    procedure process_windows_ipt_data_implementation(Data: pointer; datasize: dword;
      oncompletion: PAPCFUNC; workers_active: plongint);
  protected
    procedure TerminatedSet; override;
  public
    id: qword;
    owner_thread_handle: thandle;
    keep_trace_files: boolean;
    filename: string;
    fromFile: boolean;
    processFile: TEvent;
    done: boolean;
    ownerForm: tfrm_ultimap2;

    processed: qword;
    totalsize: qword;

    parse_as_text: boolean;
    text_folder: string;
    ts: TStringList;
    windows_based_ipt: boolean;

    procedure process_windows_ipt_data_with_roll_over(data1: pointer;
      datasize1: dword; data2: pointer; datasize2: dword; oncompletion: PAPCFUNC;
      workers_active: plongint);
    procedure process_windows_ipt_data(Data: pointer; datasize: dword;
      oncompletion: PAPCFUNC; workers_active: plongint);

    procedure processData(e: TUltimap2DataEvent);
    procedure Execute; override;

    constructor Create(CreateSuspended: boolean; cpuid: integer; owner: tfrm_ultimap2);
    constructor Create(CreateSuspended: boolean; tid: qword; owner: tfrm_ultimap2;
      ownerthread: TThreadID);
    destructor Destroy; override;
  end;

  t_ultimap2_filter_worker = class(tthread)
  private
    procedure filter_executed(ri: t_region_info);
    procedure filter_not_executed(ri: t_region_info);
    procedure filter_non_call_instruction(ri: t_region_info);
    procedure filter_execution_count_no_equal(ri: t_region_info);
    procedure filter_not_in_range(ri: t_region_info);
    procedure filter_reset_count(ri: t_region_info);
    procedure filter_reset_all(ri: t_region_info);
  public
    invalidated: integer;
    filter_option: TfilterOption;
    callcount: integer;
    rangestart, rangestop: qword;
    exclude_future_paths: boolean;

    filter_semaphore: THandle;
    queuepos: pinteger;
    workqueue: ^p_region_info;
    queue_cs: TCriticalSection;

    done: boolean;

    procedure Execute; override;
  end;

  t_ultimap2_filter_thread = class(tthread)
  private
    filter_semaphore: THandle;
    workqueue: ^p_region_info;
    queue_cs: TCriticalSection;
    queuepos: integer;

    workers: array of t_ultimap2_filter_worker;

    procedure enable_gui;
  public
    ownerform: tfrm_ultimap2;
    regiontree: TAvgLvlTree;
    regiontree_mrew: TMultiReadExclusiveWriteSynchronizer;

    filter_option: TfilterOption;
    callcount: integer;
    rangestart, rangestop: qword;
    exclude_future_paths: boolean;

    procedure Execute; override;
  end;

  t_data_dispatcher_event = (dde_start_processing_data, dde_stop_processing_data,
    dde_suspend_processing_of_thread, dde_resume_processing_of_thread, dde_flush,
    dde_start_file_processing);

  t_data_dispatcher_event_data = record
    event: t_data_dispatcher_event;
    case t_data_dispatcher_event of
      dde_resume_processing_of_thread, dde_resume_processing_of_thread: (threadhandle: thandle);

      dde_flush, dde_start_file_processing: (done: TEvent);
  end;
  p_data_dispatcher_event_data = ^t_data_dispatcher_event_data;

  t_ultimap2_thread_info = record
    threadid: qword;
    appliedranges: boolean;
    paused: boolean;
    pausecount: integer;
    waspaused: boolean;
    lastoffset: dword;
    overflowsseen: dword;
    totaldata: qword;
    first_seen: qword;
    last_seen: qword;
    lastbytes: qword;

    timesseen: integer;
    lostdata: integer;
    filename: pchar;
    filehandle: thandle;
    overlapped: OVERLAPPED;

    write_complete_data_part1: record
      h: PIPT_TRACE_HEADER;
      datastartpart2: pointer;
      lengthpart2: dword;
      workers_active: plongint;
      end;

    worker: t_ultimap2_worker;
  end;

  p_ultimap2_thread_info = ^t_ultimap2_thread_info;

  tipt_data_dispatcher = class(TThread)
  private
    error: string;

    do_not_process_new_threads: boolean;
    logtofolder: boolean;
    outputfolder: string;

    events_cs: TcriticalSection;
    events: TQueue;

    has_event: TEvent;

    paused: boolean;

    trace: PIPT_TRACE_DATA;
    tracesize: dword;

    threadlist_mrew: TMultiReadExclusiveWriteSynchronizer;
    threadlist: tmap;

    ownerform: tfrm_ultimap2;

    waspaused: boolean;

    ranges: TURangeArray;

    procedure showError;
    function processData: boolean;
    procedure decrease_ipt_size;
    procedure start_file_processing_internal;
    procedure addEvent(e: t_data_dispatcher_event_data);

  protected
    procedure TerminatedSet; override;
  public
    keep_trace_files: boolean;
    parse_as_text: boolean;
    text_folder: string;
    procedure resume_processing;
    procedure pause_processing;
    procedure suspend_thread_processing(threadHandle: THandle);
    procedure resume_thread_processing(threadhandle: THandle);
    procedure flush_and_wait;
    procedure flush;
    procedure start_file_processing;
    function get_total_data_collected: qword;
    procedure Execute; override;

    constructor Create(CreateSuspended: boolean; const StackSize: SizeUInt = DefaultStackSize);
    destructor Destroy; override;
  end;

  tfrm_ultimap2 = class(TForm)
    btn_add_range: TButton;
    btn_executed: TButton;
    btn_filter_call_count: TButton;
    btn_filter_module: TButton;
    btn_not_called: TButton;
    btn_not_executed: TButton;
    btn_record_pause: TButton;
    btn_reset_count: TButton;
    btn_cancel_filter: TButton;
    btn_show_results: TButton;
    btn_reset: TButton;
    cb_filter_future_paths: TCheckBox;
    cbfilter_out_new_entries: TCheckBox;
    cb_dont_delete_trace_files: TCheckBox;
    cb_parse_to_textfile: TCheckBox;
    cb_auto_process: TCheckBox;
    cb_pause_target_while_processing: TCheckBox;
    cb_no_interrupts: TCheckBox;
    cb_trace_all_processes: TCheckBox;
    cb_usermode: TCheckBox;
    cb_kernelmode: TCheckBox;
    cb_windows_based_ipt: TCheckBox;
    cb_win_ipt_buffer_size: TComboBox;
    cb_ipt_do_not_process_new_threads: TCheckBox;
    de_target_folder: TDirectoryEdit;
    de_text_out: TDirectoryEdit;
    edt_flush_interval: TEdit;
    edt_max_filesize: TEdit;
    edt_buf_size: TEdit;
    edt_call_count: TEdit;
    gb_range: TGroupBox;
    gb_threads: TGroupBox;
    lbl_buffer_size_per_thread: TLabel;
    lv_threads: TListView;
    MainMenu1: TMainMenu;
    MenuItem2: TMenuItem;
    MenuItem3: TMenuItem;
    MenuItem4: TMenuItem;
    MenuItem5: TMenuItem;
    mi_get_range_config: TMenuItem;
    mi_remove_hotkey: TMenuItem;
    mi_set_hotkey: TMenuItem;
    OpenDialog1: TOpenDialog;
    pm_set_hotkey: TPopupMenu;
    pm_threadlist: TPopupMenu;
    Splitter1: TSplitter;
    t_threadlist_updater: TTimer;
    um2_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Label4: TLabel;
    lbl_buffers_per_cpu: TLabel;
    lbl_ip_count: TLabel;
    lbl_kb: TLabel;
    lbl_lastfilterresult: TLabel;
    lb_range: TListBox;
    MenuItem1: TMenuItem;
    mi_range_delete_selected: TMenuItem;
    mi_range_delete_all: TMenuItem;
    Panel1: TPanel;
    Panel4: TPanel;
    Panel6: TPanel;
    pm_range_options: TPopupMenu;
    Label3: TLabel;
    ListView1: TListView;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel5: TPanel;
    PopupMenu1: TPopupMenu;
    cb_when_filesize_above: TCheckBox;
    cb_trace_interval: TCheckBox;
    rb_log_to_folder: TRadioButton;
    rb_runtime_parsing: TRadioButton;
    t_activator: TTimer;
    t_processor: TTimer;
    procedure btn_add_range_click(Sender: TObject);
    procedure btn_executed_click(Sender: TObject);
    procedure btn_filter_call_count_click(Sender: TObject);
    procedure btn_filter_module_click(Sender: TObject);
    procedure btn_not_called_click(Sender: TObject);
    procedure btn_not_executed_click(Sender: TObject);
    procedure btn_cancel_filter_click(Sender: TObject);
    procedure btn_reset_click(Sender: TObject);
    procedure btn_reset_count_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure btn_show_results_click(Sender: TObject);
    procedure cbfilter_out_new_entries_change(Sender: TObject);
    procedure cb_parse_to_textfile_change(Sender: TObject);
    procedure cb_trace_all_processes_change(Sender: TObject);
    procedure cb_trace_interval_change(Sender: TObject);
    procedure cb_when_filesize_above_change(Sender: TObject);
    procedure cb_windows_based_ipt_change(Sender: TObject);
    procedure cb_win_ipt_buffer_size_drop_down(Sender: TObject);
    procedure edt_flush_interval_change(Sender: TObject);
    procedure edt_max_filesize_change(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure list_view1_data(Sender: TObject; Item: TListItem);
    procedure ListView1DblClick(Sender: TObject);
    procedure lv_threads_dbl_click(Sender: TObject);
    procedure lv_threads_item_checked(Sender: TObject; Item: TListItem);
    procedure MenuItem1Click(Sender: TObject);
    procedure MenuItem4Click(Sender: TObject);
    procedure menu_item5_click(Sender: TObject);
    procedure mi_close_click(Sender: TObject);
    procedure mi_get_range_config_click(Sender: TObject);
    procedure mi_range_delete_selected_click(Sender: TObject);
    procedure mi_range_delete_all_click(Sender: TObject);
    procedure mi_remove_hotkey_click(Sender: TObject);
    procedure mi_set_hotkey_click(Sender: TObject);
    procedure panel5_click(Sender: TObject);
    procedure pm_range_options_popup(Sender: TObject);
    procedure pm_set_hotkey_popup(Sender: TObject);
    procedure pm_threadlist_popup(Sender: TObject);
    procedure rb_log_to_folder_change(Sender: TObject);
    procedure t_activator_timer(Sender: TObject);
    procedure tb_record_pause_change(Sender: TObject);
    procedure t_processor_timer(Sender: TObject);
    procedure t_threadlist_updater_timer(Sender: TObject);
  private
    debugmode: boolean;

    ranges: TURangeArray;

    ModuleList: TStringList;
    ultimap2_initialized: dword;

    regiontree: TAvgLvlTree;
    regiontree_mrew: TMultiReadExclusiveWriteSynchronizer;

    workers: array of t_ultimap2_worker;

    fstate: TRecordState;
    post_processing_filter: TFilterOption;
    Filtercount: byte;
    filter_range_from, filter_range_to: qword;

    filter_thread: t_ultimap2_filter_thread;

    filter_exclude_future_paths: boolean;

    valid_list: TIndexedAVLTree;

    maxrangecount: integer;

    ticks: integer;
    flush_interval: integer;
    maxfilesize: integer;
    last_total_data_collected: qword;

    filter_hotkey: array [-1..1] of t_generic_hotkey;

    iptdatadispatcher: tipt_data_dispatcher;

    procedure start_windows_based_ipt;

    function region_compare(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;

    function valid_list_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
    procedure free_valid_list;
    procedure free_region(r: p_region_info);
    procedure cleanup;
    procedure set_config_gui_state(state: boolean);
    procedure enable_config_gui;
    procedure disable_config_gui;

    procedure filter_gui(state: boolean; show_cancel: boolean = True);
    procedure Filter(filter_option: TFilterOption);
    procedure flush_results(f: TFilterOption = fo_none);

    procedure setState(state: TRecordState);
    function module_select_event(index: integer; list_text: string): string;
    function getMatchCount: integer;

    property state: TRecordState read fstate write setState;
  public
    all_new_are_invalid: boolean;

    function is_matching_address(address: ptruint; Count: pinteger = nil): boolean;
    procedure lower_ipt_size;
  published
    property Count: integer read getMatchCount;
  end;

procedure initialize_lua_ultimap2;

var
  frm_ultimap2: tfrm_ultimap2;

implementation

{$R *.lfm}

uses symbolhandler, symbolhandlerstructs, frmSelectionlistunit, cpuidUnit, MemoryBrowserFormUnit,
  AdvancedOptionsUnit, vmxfunctions, LuaHandler, frmHotkeyExUnit, mainunit2, debughelper, globals;

resourcestring
  rs_recording2 = 'Recording';
  rs_paused = 'Paused';
  rs_processing_data = 'Processing'#13#10'Data';
  rs_only_for_intel_cp_us = 'Sorry, but Ultimap2 only works on Intel CPU''s';
  rs_sorry_but_your_cpu_seems_to_be_leacking_ipt_feature =
    'Sorry, but your CPU seems to be lacking the Intel Processor Trace feature which Ultimap2 makes use of';
  rs_sorry_but_your_cp_us_implementation_of_the_ipt_feature_is_too_old =
    'Sorry, but your CPU''s implementation of the Intel Processor Trace feature is too old. Ultimap uses multiple ToPA entries';
  rs_sorry_but_your_cpu_doesnt_seem_to_be_able_to_set_a_target_process =
    'Sorry, but your CPU doesn''t seem to be able to set a target PROCESS';
  rs_first_open_a_process = 'First open a process';
  rs_target_a_different_process =
    'Target a different process. Ultimap2 will suspend the target when the buffer is full, and suspending the thing that empties the buffer is not a good idea';
  rs_the_size_has_to_be12_kb_or_higher = 'The size has to be 12KB or higher';
  rs_for_some_weird_reason = 'For some weird reason "';
  rs_cant_be_parsed = '" can''t be parsed';
  rs_doesnt_exist_and_cant_be_created = ' does not exist and can not be created';
  rs_cpu = 'CPU';
  rs_thread = 'Thread';
  rs_failure_loading_libipt = 'Failure loading libipt';
  rs_closing_will_free_all_collected_data =
    'Closing will free all collected data. Continue? (Tip: You can minimize this window instead)';
  rs_ranges_empty_for_all_max = 'Ranges: (Empty for all) (Max %d)';
  rs_dash_error = ' -error';
  rs_max_amount_of_ranges_reached_for_your_cpu =
    'Max amount of ranges reached for your CPU. Clear one first';
  rs_module_list = 'Module list';
  rs_select_a_module_or_give_your_own_range = 'Select a module or give your own range';
  rs_put_between_to_mars_as_an_auto_stop_range = '(Put between *''s to mark as an auto stop range)';
  rs_the_range_you_have_provided_is_an_exit_range_be_aware =
    'The range you have provided is an ''Exit'' range. Be aware that this doesn''t mean it will always stop at that range, or that the result is what you expect. A context switch to another thread between the start and stop can add a lot of other data';
  rs_is_an_invalid_range = ' is an invalid range';
  rs_instruction_pointer_list_size = 'Instruction Pointer List Size:';
  rs_ranges_need_deengvm_in_windows10 =
    'To use ranges with Ultimap2 in windows 10, you ' +
    'must hide the fact that you use ranges from it. To be able to do that ' +
    'DEENGVM needs to be running. There is a chance running DEENGVM can crash your '
    + 'system and make you lose your data(So don''t forget to save first). Do you'
    + ' want to run DEENGVM?';
  rs_you_must_select_a_buffersize = 'You must select a buffersize';

function ipt_read_memory(buffer: pbyte; size: SIZE_T; asid: PPT_ASID; ip: uint64;
  context: pointer): integer; cdecl;
var
  worker: t_ultimap2_worker;
  n: TAvgLvlTreeNode;
  e: t_region_info;

  s: integer;
begin
  Result := 0;

  worker := t_ultimap2_worker(context);

  if (worker.last_region = nil) or (ip < worker.last_region^.address) or
    (ip >= (worker.last_region^.address + worker.last_region^.size)) then
  begin
    e.address := ip;

    n := worker.localregiontree.Find(@e);
    if n = nil then
    begin
      worker.ownerForm.regiontree_mrew.Beginread;
      n := worker.ownerForm.regiontree.Find(@e);
      worker.ownerForm.regiontree_mrew.endRead;

      if n <> nil then
        worker.localregiontree.add(n.Data);
    end;

    if n <> nil then
      worker.last_region := p_region_info(n.Data)
    else
    begin

      worker.last_region := worker.add_ip_block_to_region_tree(ip);
      if worker.last_region = nil then
        exit(-integer(pte_nomap))
      else
        worker.localregiontree.add(worker.last_region);
    end;
  end;

  if worker.last_region <> nil then
  begin
    s := (worker.last_region^.address + worker.last_region^.size) - ip;
    if s > size then s := size;
    CopyMemory(buffer, @worker.last_region^.memory[ip - worker.last_region^.address], s);

    size := size - s;
    if size > 0 then
    begin
      ip := ip + s;
      s := s + ipt_read_memory(@buffer[s], size, asid, ip, context);
    end
    else
      Result := s;
  end;

end;

procedure tipt_data_dispatcher.showError;
begin
  MessageDlg('IPTDataDispatcher error: ' + error, mtError, [mbOK], 0);
end;

procedure tipt_data_dispatcher.decrease_ipt_size;
begin
  try
    ownerform.lower_ipt_size;
  except
    on e: Exception do
    begin
      terminate;
      OutputDebugString('Failure lowering the ipt size: ' + e.message);
    end;
  end;
end;

procedure tipt_data_dispatcher.resume_processing;
var
  e: t_data_dispatcher_event_data;
begin
  e.event := dde_start_processing_data;
  addEvent(e);
end;

procedure tipt_data_dispatcher.pause_processing;
var
  e: t_data_dispatcher_event_data;
begin
  e.event := dde_stop_processing_data;
  addEvent(e);
end;

procedure tipt_data_dispatcher.suspend_thread_processing(threadHandle: THandle);
var
  e: t_data_dispatcher_event_data;
begin
  e.event := dde_suspend_processing_of_thread;
  e.threadhandle := threadhandle;
  addEvent(e);
end;

procedure tipt_data_dispatcher.resume_thread_processing(threadhandle: THandle);
var
  e: t_data_dispatcher_event_data;
begin
  e.event := dde_resume_processing_of_thread;
  e.threadhandle := threadhandle;
  addEvent(e);
end;

procedure tipt_data_dispatcher.flush_and_wait;
var
  e: t_data_dispatcher_event_data;
  done: Tevent;
begin
  e.event := dde_flush;

  done := tevent.Create(nil, False, False, '');
  e.done := done;
  addEvent(e);

  if GetCurrentThreadId = MainThreadID then
  begin
    while done.WaitFor(25) = wrTimeout do
      CheckSynchronize;
  end
  else
    done.WaitFor(INFINITE);

  done.Free;
end;

procedure tipt_data_dispatcher.flush;
var
  e: t_data_dispatcher_event_data;
begin
  e.event := dde_flush;
  e.done := nil;
  addEvent(e);
end;

procedure tipt_data_dispatcher.start_file_processing;
var
  e: t_data_dispatcher_event_data;
  done: TEvent;
begin
  e.event := dde_start_file_processing;

  done := tevent.Create(nil, False, False, '');
  e.done := done;
  addEvent(e);

  if GetCurrentThreadId = MainThreadID then
  begin
    while done.WaitFor(25) = wrTimeout do
      CheckSynchronize;
  end
  else
    done.WaitFor(INFINITE);

  done.Free;
end;

procedure tipt_data_dispatcher.addEvent(e: t_data_dispatcher_event_data);
var
  pe: p_data_dispatcher_event_data;
begin
  getmem(pe, sizeof(t_data_dispatcher_event_data));
  pe^ := e;

  events_cs.Enter;
  events.Push(pe);
  events_cs.Leave;

  has_event.SetEvent;
end;

function tipt_data_dispatcher.get_total_data_collected: qword;
var
  mi: TMapIterator;
  ti: p_ultimap2_thread_info;
begin
  Result := 0;
  threadlist_mrew.Beginread;
  mi := tmapiterator.Create(threadlist);
  mi.First;
  while not mi.eom do
  begin
    mi.GetData(ti);
    Result := Result + ti^.totaldata;
    mi.Next;
  end;

  threadlist_mrew.Endread;
end;

procedure tipt_data_dispatcher.start_file_processing_internal;
var
  mi: TMapIterator;
  ti: p_ultimap2_thread_info;
  e: TUltimap2DataEvent;
begin
  threadlist_mrew.beginread;

  mi := TMapIterator.Create(threadlist);
  mi.First;
  while not mi.eom do
  begin
    mi.GetData(ti);

    if ti^.worker.filemap <> nil then
      FreeAndNil(ti^.worker.filemap);

    closehandle(ti^.filehandle);
    RenameFile(ti^.filename, ti^.filename + '.processing');

    ti^.filehandle := CreateFile(PChar(ti^.filename), GENERIC_WRITE, FILE_SHARE_READ,
      nil, CREATE_ALWAYS, FILE_FLAG_OVERLAPPED, 0);

    try
      ti^.worker.filemap := t_file_mapping.Create(ti^.filename + '.processing');
      ti^.worker.totalsize := 0;
      ti^.worker.done := False;
      ti^.worker.process_windows_ipt_data(ti^.worker.filemap.fileContent,
        ti^.worker.filemap.filesize, nil, nil);

    except
      ti^.worker.filemap := nil;
      ti^.worker.done := True;
    end;

    mi.Next;
  end;
  mi.Free;

  threadlist_mrew.Endread;

end;

procedure processing_complete(pworkers_active: plongint); stdcall;
begin
  InterLockedDecrement(pworkers_active^);
end;

procedure write_complete_part2(errorcode: DWORD; dwNumberOfBytesTransfered: DWORD;
  overlapped: LPOVERLAPPED); stdcall;
var
  e: plongint;
  h: HANDLE;
begin
  {$IFDEF WINDOWS}
  h:=overlapped^.hEvent;

  e:=plongint(h);

  InterLockedDecrement(e^);
  {$ENDIF}
end;

procedure write_complete_part1(errorcode: DWORD; dwNumberOfBytesTransfered: DWORD;
  overlapped: LPOVERLAPPED); stdcall;
var
  ti: p_ultimap2_thread_info;
  workers_active: plongint;
  h: PIPT_TRACE_HEADER;
begin
  {$IFDEF WINDOWS}

  ti:=p_ultimap2_thread_info(overlapped^.hevent);
  h:=ti^.write_complete_data_part1.h;

  if ti^.write_complete_data_part1.lengthpart2>0 then
  begin
    overlapped^.hEvent:=handle(ti^.write_complete_data_part1.workers_active);
    overlapped^.Offset:=$ffffffff;
    overlapped^.OffsetHigh:=$ffffffff;

    WriteFileEx(ti^.filehandle, ti^.write_complete_data_part1.datastartpart2,ti^.write_complete_data_part1.lengthpart2, overlapped,@write_complete_part2);
  end
  else
    InterLockedDecrement(ti^.write_complete_data_part1.workers_active^);
  {$ENDIF}
end;

function tipt_data_dispatcher.processData: boolean;
var
  s: dword;
  last: ptruint;

  h: PIPT_TRACE_HEADER;
  ti: ^t_ultimap2_thread_info;

  i: integer;
  lastbytes: qword;

  workers_active: longint;

  firsttime: boolean;
  th: thandle;
begin
  Result := False;

  {$IFDEF WINDOWS}

  if not get_process_ipt_trace_size(processhandle, s) then
  begin
    outputdebugstring('GetProcessIptTraceSize failed');
    synchronize(@decrease_ipt_size);
    exit;
  end;

  if (tracesize=0) or (tracesize<s) then
  begin
    if trace<>nil then
      freemem(trace);

    getmem(trace,s);
    if trace=nil then exit;
    tracesize:=s;
  end;

  if not get_process_ipt_trace(processhandle,trace,s) then exit;

  last:=ptruint(@trace^.trace_data[0])+trace^.TraceSize;
  h:=@trace^.trace_data[0];

  firsttime:=threadlist.Count=0;
  workers_active:=0;
  while ptruint(h)<last do
  begin
    if not threadlist.GetData(h^.ThreadId, ti) then
    begin
      ti:=getmem(sizeof(t_ultimap2_thread_info));
      ti^.threadid:=h^.threadid;
      ti^.lastoffset:=0;
      ti^.totaldata:=0;
      ti^.first_seen:=gettickcount64;
      ti^.lostdata:=0;
      ti^.timesseen:=0;
      ti^.overflowsseen:=0;
      ti^.waspaused:=false;
      ti^.paused:=(not firsttime) and do_not_process_new_threads;
      ti^.appliedranges:=false;

      if length(ranges)>0 then
      begin

        th:=OpenThread(THREAD_ALL_ACCESS,false, h^.threadid);
        if th<>0 then
        begin
          for i:=0 to length(ranges)-1 do
          begin
            if ranges[i].isStopRange=0 then
              ti^.appliedranges:=configure_thread_address_filter_range(th, i, ipt_filter_range_ip, ranges[i].startAddress, ranges[i].endaddress)
            else
              ti^.appliedranges:=configure_thread_address_filter_range(th, i, ipt_filter_range_trace_stop, ranges[i].startAddress, ranges[i].endaddress);
          end;
          closehandle(th);
        end;

        if not ti^.paused then
        begin
          ti^.paused:=true;
          ti^.pausecount:=2;
        end;
      end;

      threadlist_mrew.Beginwrite;
      threadlist.Add(h^.threadid, ti);
      threadlist_mrew.Endwrite;

      ti^.worker:=t_ultimap2_worker.create(false, ti^.threadid, ownerform, Handle);

      if logtofolder then
      begin
        ti^.filename:=strnew(pchar(outputfolder+rs_thread+inttohex(ti^.threadid,1)+'.trace'));
        ti^.filehandle:=CreateFile(ti^.filename,GENERIC_WRITE, FILE_SHARE_READ, nil,CREATE_ALWAYS, FILE_FLAG_OVERLAPPED,0);

        if (ti^.filehandle=0) or (ti^.filehandle=INVALID_HANDLE_VALUE) then
        begin
          error:='Failure creating file '+ti^.filename;
          synchronize(@showerror);
          terminate;
          exit;
        end;

        ti^.worker.fromFile:=logtofolder;
        ti^.worker.Filename:=ti^.filename;
        ti^.worker.keep_trace_files:=keep_trace_files;
        ti^.worker.parse_as_text:=parse_as_text;
        ti^.worker.text_folder:=text_folder;

      end
      else
        ti^.filehandle:=0;
    end;

    if (not ti^.paused) then
    begin

      ti^.last_seen:=gettickcount64;
      inc(ti^.timesseen);

      if ti^.lastoffset>=8 then
        lastbytes:=pqword(@h^.trace[ti^.lastoffset-8])^
      else
        for i:=0 to 7 do
          pbyte(@lastbytes)[i]:=h^.Trace[(h^.TraceSize+(ti^.lastoffset-8+i)) mod h^.TraceSize];

      if (ti^.totaldata<>0) and (ti^.lastbytes<>lastbytes) then
      begin
        if not (waspaused or ti^.waspaused) then
          inc(ti^.lostData);
      end;

      if h^.ring_buffer_offset>0 then
        dec(h^.ring_buffer_offset);
      while (h^.ring_buffer_offset>0) and (h^.Trace[h^.ring_buffer_offset]=0) do
        dec(h^.ring_buffer_offset);

      inc(h^.ring_buffer_offset);

      InterLockedIncrement(workers_active);

      if h^.ring_buffer_offset<ti^.lastoffset then
      begin
        inc(ti^.overflowsseen);

        if logtofolder then
        begin

          ti^.overlapped.hEvent:=thandle(ti);
          ti^.overlapped.Offset:=$ffffffff;
          ti^.overlapped.OffsetHigh:=$ffffffff;
          ti^.write_complete_data_part1.h:=h;
          ti^.write_complete_data_part1.workers_active:=@workers_active;
          ti^.write_complete_data_part1.datastartpart2:=@h^.Trace[0];
          ti^.write_complete_data_part1.lengthpart2:=h^.ring_buffer_offset;

          WriteFileEx(ti^.filehandle, @h^.Trace[ti^.lastoffset],h^.TraceSize-ti^.lastoffset, ti^.overlapped,@write_complete_part1);

        end
        else
        begin

          ti^.worker.process_windows_ipt_data_with_roll_over(@h^.Trace[ti^.lastoffset], h^.TraceSize-ti^.lastoffset, @h^.Trace[0], h^.ring_buffer_offset, PAPCFUNC(@processing_complete), @workers_active);

        end;

        inc(ti^.totaldata, h^.TraceSize-ti^.lastoffset);
        ti^.lastoffset:=0;
      end
      else
      begin

        if logtofolder then
        begin

          ti^.overlapped.hEvent:=thandle(@workers_active);
          ti^.overlapped.Offset:=$ffffffff;
          ti^.overlapped.OffsetHigh:=$ffffffff;
          WriteFileEx(ti^.filehandle, @h^.Trace[ti^.lastoffset],h^.ring_buffer_offset-ti^.lastoffset, ti^.overlapped,@write_complete_part2);
        end
        else
        begin

          ti^.worker.process_windows_ipt_data(@h^.Trace[ti^.lastoffset], h^.ring_buffer_offset-ti^.lastoffset, PAPCFUNC(@processing_complete), @workers_active);

        end;

      end;

      inc(ti^.totaldata,h^.ring_buffer_offset-ti^.lastoffset);

      ti^.lastoffset:=h^.ring_buffer_offset;

      lastbytes:=0;
      if ti^.lastoffset>=8 then
        lastbytes:=pqword(@h^.trace[ti^.lastoffset-8])^
      else
        for i:=0 to 7 do
          pbyte(@lastbytes)[i]:=h^.Trace[(h^.TraceSize+(ti^.lastoffset-8+i)) mod h^.TraceSize];

      ti^.lastbytes:=lastbytes;

      ti^.waspaused:=false;
    end
    else
    begin
      ti^.waspaused:=true;
      ti^.lastoffset:=h^.ring_buffer_offset;

      if ti^.pausecount>0 then
      begin
        dec(ti^.pausecount);
        if ti^.pausecount=0 then
          ti^.paused:=false
      end;
    end;
    if h^.tracesize=0 then break;
    h:=PIPT_TRACE_HEADER(ptruint(@h^.Trace[0])+h^.tracesize);
  end;

  while (workers_active>0) and (not terminated) do
    SleepEx(2000,true);

  exit(true);
  {$ENDIF}
end;

procedure tipt_data_dispatcher.Execute;
var
  wr: TWaitResult;
  dde: p_data_dispatcher_event_data;
  r: boolean;
  i: integer;
begin
  while not terminated do
  begin
    if paused then
      wr := has_event.WaitFor(2000);

    if terminated then exit;

    repeat
      events_cs.Enter;
      dde := events.Pop;
      events_cs.Leave;

      if terminated then exit;

      if dde <> nil then
      begin
        case dde^.event of
          dde_start_processing_data:
          begin
            paused := False;
          end;

          dde_stop_processing_data:
          begin
            paused := True;
            waspaused := True;
          end;

          {$IFDEF WINDOWS}
          dde_suspend_processing_of_thread: pause_thread_ipt_tracing(dde^.threadhandle, r);
          dde_resume_processing_of_thread: resume_thread_ipt_tracing(dde^.threadhandle, r);
          {$ENDIF}
          dde_flush:
          begin
            if not processData then
              if not processData then
                processData;

            waspaused := paused;
            if dde^.done <> nil then
              dde^.done.SetEvent;
          end;

          dde_start_file_processing:
          begin
            start_file_processing_internal;
            if dde^.done <> nil then
              dde^.done.SetEvent;
          end;
        end;
        freemem(dde);
      end;

      if not (paused or terminated) then
      begin
        processData;
        waspaused := False;
      end;

    until (dde = nil) or terminated;
  end;
end;

procedure tipt_data_dispatcher.TerminatedSet;
begin
  if has_event <> nil then
    has_event.SetEvent;
end;

destructor tipt_data_dispatcher.Destroy;
var
  i: TMapIterator;
  d: p_ultimap2_thread_info;
begin
  terminate;
  waitfor;

  if has_event <> nil then
    FreeAndNil(has_event);

  if events_cs <> nil then
    FreeAndNil(events_cs);

  if events <> nil then
    FreeAndNil(events);

  i := TMapIterator.Create(threadlist);
  i.First;
  while not i.eom do
  begin
    i.GetData(d);

    if (d^.filehandle <> 0) and (d^.filehandle <> INVALID_HANDLE_VALUE) then
      closehandle(d^.filehandle);

    if d^.worker <> nil then
    begin
      d^.worker.Terminate;
      d^.worker.WaitFor;
      d^.worker.Free;
      d^.worker := nil;
    end;

    strdispose(d^.filename);

    freemem(d);
    i.Next;
  end;
  FreeAndNil(threadlist);

  threadlist_mrew.Free;

  inherited Destroy;
end;

constructor tipt_data_dispatcher.Create(CreateSuspended: boolean;
  const StackSize: SizeUInt = DefaultStackSize);
begin
  events := TQueue.Create;
  events_cs := TCriticalSection.Create;
  has_event := tevent.Create(nil, False, False, '');

  threadlist_mrew := TMultiReadExclusiveWriteSynchronizer.Create;
  threadlist := TMap.Create(itu8, sizeof(pointer));
  paused := True;

  inherited Create(CreateSuspended, StackSize);
end;

function t_ultimap2_worker.add_ip_page_to_region_tree(IP: QWORD): p_region_info;
var
  page: pbyte;
  baseaddress: ptruint;
  br: ptruint;

  p: p_region_info;
begin
  Result := nil;
  baseaddress := ip and (not qword($fff));

  getmem(page, 4096);
  if ReadProcessMemory(processhandle, pointer(baseaddress), page, 4096, br) then
  begin

    getmem(p, sizeof(t_region_info));
    p^.address := baseaddress;
    p^.size := br;
    p^.memory := page;
    getmem(p^.info, 4096 * sizeof(t_byte_info));

    if ownerform.all_new_are_invalid then
      FillMemory(p^.info, p^.size, $ff)
    else
      zeromemory(p^.info, p^.size * sizeof(t_byte_info));

    ownerForm.regiontree.Add(p);
    Result := p;
  end
  else
    FreeMemAndNil(page);
end;

function t_ultimap2_worker.add_ip_block_to_region_tree(IP: QWORD): p_region_info;
var
  e: t_region_info;
  p: p_region_info;
  baseaddress: ptruint;
  currentAddress, endaddress: ptruint;
  mbi: TMemoryBasicInformation;
  i: integer;
  br: ptruint;
begin

  Result := nil;

  ownerForm.regiontree_mrew.Beginwrite;
  endaddress := $fffffffffffffff;

  try
    e.address := ip;
    if ownerForm.regiontree.Find(@e) <> nil then exit;

    baseaddress := ip and (not qword($fff));

    if VirtualQueryEx(processhandle, pointer(baseaddress), mbi, sizeof(mbi)) = sizeof(mbi) then
    begin
      if mbi.State = MEM_COMMIT then
      begin
        currentAddress := baseaddress + 4096;
        while currentAddress < endaddress do
        begin
          e.address := currentAddress;

          if ownerForm.regiontree.Find(@e) <> nil then
            break;

          Inc(currentAddress, 4096);
        end;

        endaddress := currentAddress;

        i := 0;
        currentaddress := baseaddress - 4096;
        while (VirtualQueryEx(processhandle, pointer(baseaddress), mbi,
            sizeof(mbi)) = sizeof(mbi)) and (i < 16) do
        begin
          if mbi.State <> MEM_COMMIT then
            break;

          e.address := currentAddress;
          if ownerForm.regiontree.Find(@e) <> nil then
            break;

          Dec(currentAddress, 4096);
          Inc(i);
        end;

        baseaddress := currentaddress + 4096;

        getmem(p, sizeof(t_region_info));
        p^.address := baseaddress;
        p^.size := endaddress - baseaddress;
        getmem(p^.memory, p^.size);
        getmem(p^.info, p^.size * sizeof(t_byte_info));

        br := 0;
        ReadProcessMemory(processhandle, pointer(baseaddress), p^.memory, p^.size, br);
        if br < endaddress - baseaddress then
        begin
          p^.size := br;

          if (br = 0) or (ip > (baseaddress + br)) then
          begin
            ownerForm.free_region(p);
            exit(add_ip_page_to_region_tree(IP));
          end;
        end;

        if ownerform.all_new_are_invalid then
          FillMemory(p^.info, p^.size, $ff)
        else
          zeromemory(p^.info, p^.size * sizeof(t_byte_info));

        ownerForm.regiontree.Add(p);

        Result := p;

      end
      else
        exit;
    end;

  finally
    ownerform.regiontree_mrew.Endwrite;
  end;
end;

procedure t_ultimap2_worker.handle_ip_for_region(ip: qword; c: pt_insn_class;
  region: p_region_info);
var
  index: integer;
begin

  index := ip - region^.address;

  if (region^.info[index].flags = bif_invalidated) then exit;

  if (region^.info[index].Count = 0) then
  begin
    if ownerForm.all_new_are_invalid then
    begin
      region^.info[index].flags := bif_invalidated;
      exit;
    end;

    region^.info[index].Count := 1;

    if c in [ptic_call, ptic_far_call] then
      region^.info[index].flags := region^.info[index].flags or bif_is_call;
  end
  else
  if region^.info[index].Count < 255 then
    Inc(region^.info[index].Count);

  region^.info[index].flags := region^.info[index].flags or bif_executed;
end;

function t_ultimap2_worker.region_compare(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
var
  d1, d2: p_region_info;
begin
  d1 := data1;
  d2 := data2;

  if (d1^.address >= d2^.address) and (d1^.address < d2^.address + d2^.size) then
    Result := 0
  else
    Result := CompareValue(d2^.address, d1^.address);
end;

procedure t_ultimap2_worker.handle_ip(ip: QWORD; c: pt_insn_class);
var
  e: t_region_info;
  n: TAvgLvlTreeNode;
begin
  if (last_region <> nil) and ((ip >= last_region^.address) and
    (ip < last_region^.address + last_region^.size)) then
  begin
    handle_ip_for_region(ip, c, last_region);
    exit;
  end;
  last_region := nil;

  e.address := ip;
  n := localregiontree.find(@e);
  if n <> nil then
  begin
    last_region := n.Data;
    handle_ip_for_region(ip, c, last_region);
  end
  else
  begin

    ownerform.regiontree_mrew.Beginread;
    n := ownerform.regiontree.Find(@e);
    if n <> nil then
      last_region := n.Data;

    ownerform.regiontree_mrew.Endread;

    if last_region = nil then
      last_region := add_ip_block_to_region_tree(ip);

    if last_region <> nil then
    begin
      localregiontree.Add(last_region);
      handle_ip_for_region(ip, c, last_region);
    end;
  end;
end;

function t_ultimap2_worker.waitForData(timeout: dword; var e: TUltimap2DataEvent): boolean;
begin
  {$ifdef windows}
  result:=false;
  if fromfile then
  begin

    if (id=qword(-1)) or (processFile.WaitFor(timeout)=wrSignaled) then
    begin
      if id<>qword(-1) then
        ultimap2_lockfile(id);

      if fileexists(filename) then
      begin
        if fileexists(filename+'.processing') then
          deletefile(filename+'.processing');

        if id=qword(-1) then
          copyfile(filename, filename+'.processing')
        else
          renamefile(filename, filename+'.processing');

        if id<>qword(-1) then
          ultimap2_releasefile(id);

        if filemap<>nil then
          freeandnil(filemap);

        try
          filemap:=t_file_mapping.create(filename+'.processing');
          e.Address:=ptruint(filemap.fileContent);
          e.Size:=filemap.filesize;
          e.Cpunr:=id;
          result:=true;
        except
          filemap:=nil;
        end;

      end;
    end
    else
      done:=true;
  end
  else
  begin
    result:=ultimap2_waitForData(timeout, e);
    if result then
    begin
      OutputDebugString('ultimap2_waitForData returned true for cpu '+inttostr(e.Cpunr));
    end;
  end;
  {$endif}
end;

procedure t_ultimap2_worker.continue_from_data(e: TUltimap2DataEvent);
var
  fn: string;
begin
  {$ifdef windows}
  if fromfile then
  begin
    OutputDebugString(inttostr(e.cpunr)+' continueFromData for file');
    if filemap<>nil then
    begin
      fn:=filemap.filename;
      freeandnil(filemap);

      if keep_trace_files then
      begin
        RenameFile(fn, filename+'.processed'+inttostr(filecount));
        inc(filecount);
      end
      else
        deletefile(fn);
    end;

    done:=true;
  end
  else
  begin
    if not windows_based_ipt then
    begin
      outputdebugstring('Calling ultimap2_continue for cpu '+inttostr(e.cpunr));
      ultimap2_continue(e.Cpunr);
    end;
  end;
  {$endif}
end;

procedure t_ultimap2_worker.parse_to_stringlist(insn: pt_insn; output: TStrings);
var
  s: string;
  desc: string;
  ip: ptruint;
  i: integer;
begin
  if insn.iclass = ptic_error then
  begin
    output.add('');
    output.Add('<???>');
    output.add('');
  end;
  ip := insn.ip;

  disassembler.is64bitOverride := True;
  disassembler.is64BitOverrideState := insn.mode = ptem_64bit;
  disassembler.disassemble(ip, desc);

  s := inttohex(insn.ip, 8);
  while length(s) < 11 do
    s := s + ' ';

  s := s + ' - ';

  for i := 0 to insn.size - 1 do
    s := s + inttohex(insn.raw[i], 2) + ' ';

  while length(s) < 35 do
    s := s + ' ';

  s := s + ' - ';

  s := s + disassembler.LastDisassembleData.opcode + ' ' + disassembler.LastDisassembleData.parameters;

  if (insn.flag0 and 1) = 1 then
    s := '*';

  if (insn.flag0 and (1 shl 4)) = (1 shl 4) then
  begin
    output.add('');
    output.add('-------Start of new block-------');
  end;

  if (insn.flag0 and (1 shl 5)) = (1 shl 5) then
  begin
    output.add('');
    output.add('-------Resume of current block-------');
  end;

  output.Add(s);

  if (insn.flag0 and (1 shl 1)) = (1 shl 1) then
  begin
    output.add('-------Aborted-------');
    output.add('');
  end;

  if (insn.flag0 and (1 shl 2)) = (1 shl 2) then
  begin
    output.add('-------Commited-------');
    output.add('');
  end;

  if (insn.flag0 and (1 shl 3)) = (1 shl 3) then
  begin
    output.add('');
    output.add('-------End of block-------');
  end;

  if (insn.flag0 and (1 shl 6)) = (1 shl 6) then
  begin
    output.add('-------Interrupted-------');
    output.add('');
  end;

  if (insn.flag0 and (1 shl 7)) = (1 shl 7) then
  begin
    output.add('-------Resynced-------');
    output.add('');
  end;

  if (insn.flag0 and (1 shl 8)) = (1 shl 8) then
  begin
    output.add('');
    output.add('-------Stopped-------');
    output.add('');
  end;
end;

procedure t_ultimap2_worker.processData(e: TUltimap2DataEvent);
var
  insn: pt_insn;
  tf: TFileStream = nil;
  i: integer;
  Name: string;
begin
  OutputDebugString(format('%d: Ultimap2Worker data available. Size=%d', [id, e.size]));
  try
    try

      totalsize := e.Size;
      ipt_config.beginaddress := pointer(e.Address);
      ipt_config.endaddress := pointer(e.Address + e.Size);

      decoder := pt_insn_alloc_decoder(@ipt_config);
      if decoder <> nil then
      begin
        try
          pt_insn_set_image(decoder, callback_image);

          if parse_as_text then
          begin
            if windows_based_ipt then
              Name := 'thread' + inttohex(e.Cpunr, 4) + '_trace.txt'
            else
              Name := 'cpu' + IntToStr(e.cpunr) + '_trace.txt';

            try
              if FileExists(text_folder + Name) then
                tf := TFileStream.Create(text_folder + Name, fmOpenReadWrite or fmShareDenyNone)
              else
                tf := TFileStream.Create(text_folder + Name, fmCreate or fmShareDenyNone)
            except
              OutputDebugString('failed creating or opening ' + text_folder + Name);
              tf := nil
            end;
          end;

          i := 0;
          while (pt_insn_sync_forward(decoder) >= 0) and (not terminated) do
          begin
            zeromemory(@insn, sizeof(insn));
            while (pt_insn_next(decoder, @insn, sizeof(insn)) >= 0) and (not terminated) do
            begin
              if parse_as_text then
                parse_to_stringlist(insn, ts);

              if insn.iclass = ptic_error then
              begin
                break;
              end;

              handle_ip(insn.ip, insn.iclass);

              Inc(i);
              if i > 512 then
              begin
                pt_insn_get_offset(decoder, @processed);

                i := 0;

                if parse_as_text and (tf <> nil) then
                begin
                  ts.SaveToStream(tf);
                  ts.Clear;
                end;
              end;

            end;

            if parse_as_text then
            begin
              ts.add('');
              ts.add('-----New block-----');
              ts.add('');
            end;
          end;
        finally
          pt_insn_free_decoder(decoder);

          if parse_as_text and (tf <> nil) then
          begin
            if ts.Count > 0 then
            begin
              ts.SaveToStream(tf);
              ts.Clear;
            end;

            FreeAndNil(tf);
          end;
        end;
      end;

    finally
      processed := totalsize;
      done := True;
      continue_from_data(e);
    end;

    OutputDebugString(format('%d: Ultimap2Worker data processed successfully', [id]));
  except
    on e: Exception do
    begin
      OutputDebugString(format('%d: Ultimap2Worker exception during processing data : %s', [id,
        e.Message]));
    end;
  end;
end;

procedure t_ultimap2_worker.process_windows_ipt_data_with_roll_over_implementation(data1: pointer;
  datasize1: dword; data2: pointer; datasize2: dword; oncompletion: PAPCFUNC;
  workers_active: plongint);
begin
  if rolloverhelpersize < datasize1 + datasize2 then
  begin
    freemem(rolloverhelper);
    getmem(rolloverhelper, datasize1 + datasize2);
  end;

  copymemory(rolloverhelper, data1, datasize1);
  copymemory(pointer(ptruint(rolloverhelper + datasize1)), data2, datasize2);
  process_windows_ipt_data_implementation(rolloverhelper, datasize1 + datasize2,
    oncompletion, workers_active);

end;

procedure t_ultimap2_worker.process_windows_ipt_data_implementation(Data: pointer;
  datasize: dword; oncompletion: PAPCFUNC; workers_active: plongint);
var
  e: TUltimap2DataEvent;
begin
  {$IFDEF WINDOWS}
  e.Address:=qword(data);
  e.Size:=datasize;
  e.Cpunr:=id;
  try
    processData(e);
  except
    on x: exception do
    begin
      OutputDebugString(x.message);
    end;
  end;

  if assigned(oncompletion) and (workers_active<>nil) then
    QueueUserAPC(oncompletion, owner_thread_handle, qword(workers_active));
  {$ENDIF}

end;

procedure t_ultimap2_worker.process_windows_ipt_data_with_roll_over(data1: pointer;
  datasize1: dword; data2: pointer; datasize2: dword; oncompletion: PAPCFUNC;
  workers_active: plongint);
var
  command: p_ultimap2_worker_command_data;
begin
  command := getmem(sizeof(t_ultimap2_worker_command_data));
  command^.command := uwc_process_data_combined;
  command^.datacombined.workers_active := workers_active;
  command^.datacombined.oncompletion := oncompletion;
  command^.datacombined.data1 := data1;
  command^.datacombined.size1 := datasize1;
  command^.datacombined.data2 := data2;
  command^.datacombined.size2 := datasize2;

  commands_cs.enter;
  commands.Push(command);
  commands_cs.leave;

  has_command_event.SetEvent;
end;

procedure t_ultimap2_worker.process_windows_ipt_data(Data: pointer; datasize: dword;
  oncompletion: PAPCFUNC; workers_active: plongint);
var
  command: p_ultimap2_worker_command_data;
begin
  command := getmem(sizeof(t_ultimap2_worker_command_data));

  command^.command := uwc_process_data;
  command^.Data.workers_active := workers_active;
  command^.Data.oncompletion := oncompletion;
  command^.Data.Data := Data;
  command^.Data.size := datasize;

  commands_cs.enter;
  commands.Push(command);
  commands_cs.leave;

  has_command_event.SetEvent;
end;

procedure t_ultimap2_worker.Execute;
var
  e: TUltimap2DataEvent;
  command: p_ultimap2_worker_command_data;
  i: integer;
begin
  OutputDebugString(format('%d: Ultimap2Worker launched', [id]));

  if parse_as_text then
  begin
    ts := TStringList.Create;
    disassembler := t_disassembler.Create;
    disassembler.showmodules := True;
    disassembler.showsymbols := True;
    disassembler.showsections := False;
    disassembler.dataOnly := True;
  end
  else
    ts := nil;

  while not terminated do
  begin
    if windows_based_ipt then
    begin

      has_command_event.WaitFor(
        {$ifdef XDEBUG}
1000
        {$else}
        INFINITE
        {$endif}
        );

      repeat
        commands_cs.enter;
        command := Commands.pop;
        commands_cs.leave;

        if not terminated and (command <> nil) then
        begin
          case command^.command of
            uwc_terminate: terminate;
            uwc_process_data_combined: process_windows_ipt_data_with_roll_over_implementation(
                command^.datacombined.data1, command^.datacombined.size1, command^.datacombined.data2,
                command^.datacombined.size2, command^.datacombined.oncompletion,
                command^.datacombined.workers_active);
            uwc_process_data: process_windows_ipt_data_implementation(
                command^.Data.Data, command^.Data.size, command^.Data.oncompletion, command^.Data.workers_active);
          end;
        end;

        freemem(command);

      until terminated or (command = nil);

    end
    else
    begin
      if waitForData(250, e) then
      begin
        if terminated then break;
        processData(e);

        OutputDebugString(format('%d: Ultimap2Worker waiting for new data', [id]));
      end else
        sleep(1);
    end;
  end;

  done := True;
end;

procedure t_ultimap2_worker.TerminatedSet;
begin
  inherited TerminatedSet;

  if has_command_event <> nil then
    has_command_event.SetEvent;

  if processFile <> nil then
    processFile.SetEvent;
end;

destructor t_ultimap2_worker.Destroy;
begin
  terminate;
  if has_command_event <> nil then
    has_command_event.SetEvent;

  if processFile <> nil then
    processFile.SetEvent;

  waitFor;

  if commands_cs <> nil then
    FreeAndNil(commands_cs);

  if commands <> nil then
    FreeAndNil(commands);

  if has_command_event <> nil then
    FreeAndNil(has_command_event);

  if callback_image <> nil then
    pt_image_free(callback_image);

  if ts <> nil then
    FreeAndNil(ts);

  if disassembler <> nil then
    FreeAndNil(disassembler);

  if rolloverhelper <> nil then
    freememandnil(rolloverhelper);

  if localregiontree <> nil then
  begin
    localregiontree.Clear;
    FreeAndNil(localregiontree);
  end;

  inherited Destroy;
end;

constructor t_ultimap2_worker.Create(CreateSuspended: boolean; cpuid: integer;
  owner: tfrm_ultimap2);
begin
  inherited Create(True);
  id := cpuid;
  ownerform := owner;

  processFile := TEvent.Create(nil, False, False, '');

  callback_image := pt_image_alloc(PChar('cpu' + IntToStr(id)));
  pt_image_set_callback(callback_image, @ipt_read_memory, self);

  pt_config_init(@ipt_config);
  pt_cpu_read(@ipt_config.cpu);
  pt_cpu_errata(@ipt_config.errata, @ipt_config.cpu);

  if not CreateSuspended then start;
end;

constructor t_ultimap2_worker.Create(CreateSuspended: boolean; tid: qword;
  owner: tfrm_ultimap2; ownerthread: TThreadID);
begin
  {$IFDEF WINDOWS}
  windows_based_ipt:=true;

  id:=tid;
  callback_image:=pt_image_alloc(pchar('threadid'+inttostr(id)));
  pt_image_set_callback(callback_image,@ipt_read_memory,self);

  pt_config_init(@ipt_config);
  pt_cpu_read(@ipt_config.cpu);
  pt_cpu_errata(@ipt_config.errata, @ipt_config.cpu);

  commands:=TQueue.Create;
  commands_cs:=TcriticalSection.Create;

  has_command_event:=Tevent.Create(nil,false,true,'');

  owner_thread_handle:=ownerthread;
  ownerForm:=owner;

  localregiontree:=TAvgLvlTree.CreateObjectCompare(@region_compare);

  inherited create(createsuspended);
  {$ENDIF}
end;

procedure t_ultimap2_filter_worker.filter_executed(ri: t_region_info);
var
  i: integer;
  bi: p_byte_info;
  w: pword absolute bi;
begin
  bi := ri.info;
  for i := 0 to ri.size - 1 do
  begin
    if (w[i] > 0) and ((w[i] and 1) = 0) then
    begin
      if (bi[i].flags and bif_executed) <> 0 then
      begin
        w[i] := 1;
        Inc(invalidated);
      end;
    end;
  end;
end;

procedure t_ultimap2_filter_worker.filter_not_executed(ri: t_region_info);
var
  i: integer;
  bi: p_byte_info;
  w: pword absolute bi;
begin
  bi := ri.info;
  for i := 0 to ri.size - 1 do
  begin
    if (w[i] > 0) and ((w[i] and 1) = 0) then
    begin
      if (bi[i].flags and bif_executed) = 0 then
      begin
        w[i] := 1;
        Inc(invalidated);
      end
      else
        bi[i].flags := bi[i].flags xor bif_executed;

    end;
  end;
end;

procedure t_ultimap2_filter_worker.filter_non_call_instruction(ri: t_region_info);
var
  i: integer;
  bi: p_byte_info;
  w: pword absolute bi;
begin
  bi := ri.info;
  for i := 0 to ri.size - 1 do
  begin
    if (w[i] > 0) and ((w[i] and 1) = 0) then
    begin
      if (bi[i].flags and bif_is_call) = 0 then
      begin
        w[i] := 1;
        Inc(invalidated);
      end
      else
        bi[i].flags := bi[i].flags and (not bif_executed);
    end;
  end;
end;

procedure t_ultimap2_filter_worker.filter_execution_count_no_equal(ri: t_region_info);
var
  i: integer;
  bi: p_byte_info;
  w: pword absolute bi;
begin
  bi := ri.info;
  for i := 0 to ri.size - 1 do
  begin
    if (w[i] > 0) and ((w[i] and 1) = 0) then
    begin
      if bi[i].Count <> callcount then
      begin
        w[i] := 1;
        Inc(invalidated);
      end
      else
        bi[i].flags := bi[i].flags and (not bif_executed);
    end;
  end;
end;

procedure t_ultimap2_filter_worker.filter_not_in_range(ri: t_region_info);
var
  i: integer;
  bi: p_byte_info;
  w: pword absolute bi;

  startindex, stopindex: integer;
begin
  bi := ri.info;

  if (ri.address > rangestop) or (ri.address + ri.size < rangestart) then
    FillMemory(ri.info, sizeof(t_byte_info) * ri.size, $ff)
  else
  begin
    startindex := rangestart - ri.address;

    if startindex > 0 then
      FillMemory(ri.info, sizeof(t_byte_info) * startindex, $ff);

    stopindex := startindex + (rangestop - rangestart);

    if stopindex < ri.size then
      FillMemory(@ri.info[stopindex], sizeof(t_byte_info) * (ri.size - stopindex), $ff);
  end;
end;

procedure t_ultimap2_filter_worker.filter_reset_count(ri: t_region_info);
var
  i: integer;
  bi: p_byte_info;
  w: pword absolute bi;
begin
  bi := ri.info;
  for i := 0 to ri.size - 1 do
    if (w[i] > 0) and ((w[i] and 1) = 0) then
      bi[i].Count := 0;
end;

procedure t_ultimap2_filter_worker.filter_reset_all(ri: t_region_info);
begin
  zeromemory(ri.info, sizeof(t_byte_info) * ri.size);
end;

procedure t_ultimap2_filter_worker.Execute;
var
  ri: t_region_info;
  i: integer;
  filter_routine: procedure(ri: t_region_info) of object;
begin
  OutputDebugString(format('%d: FilterWorker alive', [GetCurrentThreadId]));
  done := True;

  {$ifdef windows}

  case filter_option of
    fo_executed: filter_routine:=@filter_executed;
    fo_not_executed: filter_routine:=@filter_not_executed;
    fo_non_call_instructions: filter_routine:=@filter_non_call_instruction;
    fo_execute_count_not_equal: filter_routine:=@filter_execution_count_no_equal;
    fo_not_in_range: filter_routine:=@filter_not_in_range;
    fo_reset_count: filter_routine:=@filter_reset_count;
    fo_reset_all: filter_routine:=@filter_reset_all;
    else
      exit;
  end;

  while not terminated do
  begin
    if WaitForSingleObject(filter_semaphore, 500)=WAIT_OBJECT_0 then
    begin
      if terminated then exit;

      OutputDebugString(format('%d: FilterWorker woke up',[GetCurrentThreadId]));

      queue_cs.Enter;
      dec(queuepos^);
      if queuepos^<0 then
      begin
        OutputDebugString('error: queuepos<0');
        queue_cs.Leave;
        exit;
      end;
      ri:=workqueue[queuepos^]^;
      done:=false;
      queue_cs.Leave;

      filter_routine(ri);

      done:=true;

      OutputDebugString(format('%d: FilterWorker returned properly. back to sleep',[GetCurrentThreadId]));
    end;
  end;
  {$endif}
end;

procedure t_ultimap2_filter_thread.enable_gui;
begin
  ownerform.filter_thread := nil;
  ownerform.filter_gui(True);

  if exclude_future_paths and (not ownerform.cbfilter_out_new_entries.Checked) then
    ownerform.cbfilter_out_new_entries.Checked := True;

  ownerform.ListView1.Refresh;
  beep;
end;

procedure t_ultimap2_filter_thread.Execute;
var
  e: TAvgLvlTreeNodeEnumerator;
  ri: p_region_info;
  added: boolean;
  alldone: boolean;
  i: integer;
  Count: integer;
begin
  {$ifdef windows}
  freeOnTerminate:=true;

  OutputDebugString('Filter thread alive. Spawning workers');
  count:=cpucount;
  queue_cs:=TCriticalSection.Create;
  getmem(workqueue, sizeof(p_region_info)*count);
  filter_semaphore:=CreateSemaphore(nil, 0, count, nil);

  setlength(workers, cpucount);
  for i:=0 to length(workers)-1 do
  begin
    workers[i]:=t_ultimap2_filter_worker.create(true);
    workers[i].filter_option:=filter_option;
    workers[i].callcount:=callcount;
    workers[i].rangestart:=rangestart;
    workers[i].rangestop:=rangestop;
    workers[i].exclude_future_paths:=exclude_future_paths;
    workers[i].queuepos:=@queuepos;
    workers[i].workqueue:=workqueue;
    workers[i].queue_cs:=queue_cs;
    workers[i].filter_semaphore:=filter_semaphore;
    workers[i].start;
  end;

  try

    regiontree_mrew.Beginread;
    try
      e:=TAvgLvlTreeNodeEnumerator.Create(regiontree);

      while e.MoveNext do
      begin
        ri:=e.Current.data;
        if ri<>nil then
        begin
          added:=false;
          repeat
            queue_cs.enter;
            if queuepos<count then
            begin
              workqueue[queuepos]:=ri;
              inc(queuepos);
              ReleaseSemaphore(filter_semaphore, 1,nil);

              added:=true;
            end;
            queue_cs.Leave;

            if not added then sleep(50);
          until added or terminated;
        end;
      end;

      freeandnil(e);
    finally
      regiontree_mrew.Endread;
    end;

    if terminated then
      for i:=0 to length(workers)-1 do
        workers[i].Terminate;

    while (queuepos>0) and (not terminated) do
      sleep(50);

    if not terminated then
    begin
      alldone:=false;
      while not alldone do
      begin
        alldone:=true;

        for i:=0 to length(workers)-1 do
          if not workers[i].done then
          begin
            alldone:=false;
            break;
          end;

        sleep(50);
      end;
    end;

    OutputDebugString('Filter thread normal end');
  finally
    OutputDebugString('Filter thread cleanup');
    for i:=0 to length(workers)-1 do
      workers[i].Terminate;

    ReleaseSemaphore(filter_semaphore, CPUCount, nil);

    for i:=0 to length(workers)-1 do
    begin
      workers[i].WaitFor;
      workers[i].Free;
    end;
    setlength(workers,0);

    Synchronize(@enable_gui);

    closehandle(filter_semaphore);
    freeandnil(queue_cs);
    FreeMemAndNil(workqueue);
    OutputDebugString('Filter thread cleanup done');
  end;

  {$endif}
end;

function tfrm_ultimap2.region_compare(Tree: TAvgLvlTree; Data1, Data2: pointer): integer;
var
  d1, d2: p_region_info;
  start, stop: ptruint;
  a: ptruint;
begin
  d1 := data1;
  d2 := data2;

  if (d1^.address >= d2^.address) and (d1^.address < d2^.address + d2^.size) then
  begin
    Result := 0;
  end
  else
    Result := CompareValue(d2^.address, d1^.address);
end;

procedure tfrm_ultimap2.free_region(r: p_region_info);
begin
  if r <> nil then
  begin
    if r^.info <> nil then
    begin
      FreeMemAndNil(r^.info);

    end;

    if r^.memory <> nil then
    begin
      FreeMemAndNil(r^.memory);

    end;

    FreeMemAndNil(r);
  end;
end;

procedure tfrm_ultimap2.filter_gui(state: boolean; show_cancel: boolean = True);
begin
  btn_reset.Enabled := state;
  btn_not_executed.Enabled := state;
  btn_executed.Enabled := state;
  cb_filter_future_paths.Enabled := state;
  btn_not_called.Enabled := state;
  btn_filter_call_count.Enabled := state;
  edt_call_count.Enabled := state;
  btn_reset_count.Enabled := state;
  btn_filter_module.Enabled := state;
  cbfilter_out_new_entries.Enabled := state;
  btn_cancel_filter.Visible := (not state) and show_cancel;
end;

procedure tfrm_ultimap2.set_config_gui_state(state: boolean);
begin
  cb_windows_based_ipt.Enabled := state;
  lbl_buffer_size_per_thread.Enabled := state;
  cb_win_ipt_buffer_size.Enabled := state;

  lbl_buffers_per_cpu.Enabled := state;
  edt_buf_size.Enabled := state;
  lbl_kb.Enabled := state;
  rb_log_to_folder.Enabled := state;

  if state then
  begin
    de_target_folder.Enabled := rb_log_to_folder.Checked;
    cb_dont_delete_trace_files.Enabled := rb_log_to_folder.Checked;
  end
  else
  begin
    de_target_folder.Enabled := False;
    cb_dont_delete_trace_files.Enabled := False;
  end;

  rb_runtime_parsing.Enabled := state;

  lb_range.Enabled := (maxrangecount > 0) and state;
  btn_add_range.Enabled := (maxrangecount > 0) and state;
  gb_range.Enabled := (maxrangecount > 0) and state;

end;

procedure tfrm_ultimap2.enable_config_gui;
begin
  set_config_gui_state(True);
end;

procedure tfrm_ultimap2.disable_config_gui;
begin
  set_config_gui_state(False);
end;

procedure tfrm_ultimap2.flush_results(f: TFilterOption = fo_none);
var
  i: integer;
begin
  {$ifdef windows}

  if not cb_windows_based_ipt.checked then
  begin
    ultimap2_resetTraceSize;

    ultimap2_flush;

  end;

  if rb_log_to_folder.checked and (state=rs_recording) then
  begin

    if cb_pause_target_while_processing.checked then
    begin
      advanced_options.Pausebutton.down := True;
      advanced_options.Pausebutton.Click;
    end;

    if cb_windows_based_ipt.checked then
    begin
      iptdatadispatcher.flush_and_wait;
      iptdatadispatcher.start_file_processing;
      lv_threads.Columns[3].Visible:=true;
    end
    else
    begin

      for i:=0 to length(workers)-1 do
      begin
        workers[i].totalsize:=0;
        workers[i].done:=false;
        workers[i].processFile.SetEvent;
      end;
    end;
    t_activator.enabled:=true;

    btn_show_results.enabled:=false;
    btn_record_pause.enabled:=false;

    post_processing_filter:=f;
    state:=rs_processing;

    if f<>fo_none then
    begin

      filter_gui(false);

    end;

  end
  else
  begin

    if f<>fo_none then
    begin

      Filter(f);

    end;

  end;
  {$endif}
end;

procedure tfrm_ultimap2.setState(state: TRecordState);
var
  boxsize: integer;
begin
  t_processor.Enabled := False;

  fstate := state;
  case state of
    rs_recording:
    begin
      label1.Caption := rs_recording2;
      panel1.color := clRed;

      if rb_log_to_folder.Checked then
      begin
        if cb_auto_process.Checked then
          t_processor.Enabled := True;
      end;
    end;

    rs_stopped:
    begin
      label1.Caption := rs_paused;
      panel1.Color := clGreen;
    end;

    rs_processing:
    begin
      label1.Caption := rs_processing_data;
      panel1.color := $ff9900;
    end;
  end;

  boxsize := 64;
  boxsize := max(boxsize, label1.Width + 4);
  boxsize := max(boxsize, label1.Height + 4);

  panel1.Width := boxsize;
  panel1.Height := boxsize;
end;

procedure tfrm_ultimap2.cleanup;
var
  i: integer;
  options: IPT_OPTIONS;
begin
  {$ifdef windows}
  if iptdatadispatcher<>nil then
  begin
    iptdatadispatcher.Terminate;
    iptdatadispatcher.WaitFor;
    freeandnil(iptdatadispatcher);

    stop_process_ipt_tracing(processhandle);
  end;

  free_valid_list;

  for i:=0 to length(workers)-1 do
    workers[i].Terminate;

  for i:=0 to length(workers)-1 do
  begin
    workers[i].Free;
    workers[i]:=nil;
  end;
  setlength(workers,0);

  if regiontree<>nil then
  begin
    while regiontree.root<>nil do
    begin
      free_region(p_region_info(regiontree.root.Data));
      regiontree.Delete(regiontree.root);
    end;

    regiontree.FreeAndClear;

    freeandnil(regiontree);
  end;

  enable_config_gui;

  if (debuggerthread<>nil) and (not useintelptfordebug) then
    debuggerthread.init_intel_pt_tracing;

  ultimap2_disable;
  ultimap2_initialized:=0;

  {$endif}
end;

procedure tfrm_ultimap2.lower_ipt_size;
begin

  if cb_win_ipt_buffer_size.ItemIndex > 0 then
    cb_win_ipt_buffer_size.ItemIndex := cb_win_ipt_buffer_size.ItemIndex - 1
  else
    raise Exception.Create('Minimum size reached');

  start_windows_based_ipt;
end;

procedure tfrm_ultimap2.start_windows_based_ipt;
var
  options: IPT_OPTIONS;
  i, j: integer;
  range_config: IPT_FILTER_RANGE_SETTINGS;
  tl: TStringList;
  confresult: boolean;
  errors: integer = 0;
  th: thandle;
  tid: dword;
begin
  {$IFDEF WINDOWS}
  options.as_ulong_long:=0;
  options.flags.OptionVersion:=1;
  options.flags.topa_pages_pow2:=cb_win_ipt_buffer_size.itemindex;

  if length(ranges)>0 then
    NtSuspendProcess(processhandle);

  if not start_process_ipt_tracing(processhandle, options) then
  begin

    stop_process_ipt_tracing(processhandle);
    if not start_process_ipt_tracing(processhandle, options) then
      raise exception.create('Failure starting windows based IPT session: '+getlasterror.ToString);
  end;

  if length(ranges)>0 then
  begin
    confresult:=true;
    tl:=tstringlist.create;
    get_thread_list(tl);

    for i:=0 to length(ranges)-1 do
    begin
      if ranges[i].isStopRange<>0 then
        range_config:=ipt_filter_range_trace_stop
      else
        range_config:=ipt_filter_range_ip;

      for j:=0 to tl.count-1 do
      begin
        tid:=ptruint(tl.Objects[j]);
        th:=OpenThread(THREAD_ALL_ACCESS,false,tid);
        if th<>0 then
        begin
          confresult:=configure_thread_address_filter_range(th,i,range_config,ranges[i].startAddress,ranges[i].endaddress);
          if not confresult then inc(errors);
        end;
      end;
    end;

    tl.free;

    NtResumeProcess(processhandle);
  end;
  {$ENDIF}

end;

procedure tfrm_ultimap2.tb_record_pause_change(Sender: TObject);
var
  bsize: dword;
  s: string;

  r: tcpuid_result;
  i: integer;

  regions: t_memory_regions;

  p: p_region_info;
  br: ptruint;

  n: TAvgLvlTreeNode;
  e: t_region_info;

  cpuid14_0: tcpuid_result;
  cpuid14_1: tcpuid_result;

  initial_workercount: integer;
begin
  initial_workercount := cpucount;
  {$ifdef windows}
  OutputDebugString('tbRecordPauseChange click');
  if state=rs_processing then exit;
  try

    if ((ultimap2_initialized=0) or (processid<>ultimap2_initialized)) then
    begin

      if ultimap2_initialized<>0 then
        cleanup;

      if not debugmode then
      begin

        r:=CPUID(0);
        if (r.ebx<>1970169159) or (r.ecx<>1818588270) or (r.edx<>1231384169) then
          raise exception.create(rs_only_for_intel_cp_us);

        if (CPUID(7,0).ebx shr 25) and 1=0 then
          raise exception.create(rs_sorry_but_your_cpu_seems_to_be_leacking_ipt_feature);

        cpuid14_0:=CPUID($14,0);

        if (cpuid14_0.ebx and 1)=0 then
          raise exception.create(rs_sorry_but_your_cpu_doesnt_seem_to_be_able_to_set_a_target_process);

        if processid=0 then
          raise exception.create(rs_first_open_a_process);

        if processid=GetCurrentProcessId then
          raise exception.create(rs_target_a_different_process);

        if cb_windows_based_ipt.checked then
        begin
          if cb_win_ipt_buffer_size.ItemIndex=-1 then
            raise exception.create(rs_you_must_select_a_buffersize);
        end
        else
        begin
          bsize:=strtoint(edt_buf_size.text)*1024;
          if bsize<12*1024 then
            raise exception.create(rs_the_size_has_to_be12_kb_or_higher);
        end;

        setlength(ranges,lb_range.count);
        for i:=0 to lb_range.Count-1 do
        begin
          s:=lb_range.Items[i];

          if length(s)>=2 then
          begin
            if (s[1]='*') and (s[length(s)]='*') then
            begin
              s:=copy(s,2,length(s)-2);
              ranges[i].isStopRange:=1;
            end;
          end;

          if not symhandler.parse_range(s, ranges[i].startAddress, ranges[i].endaddress) then
            raise exception.create(rs_for_some_weird_reason+lb_range.Items[i]+rs_cant_be_parsed);
        end;
      end;

      if rb_log_to_folder.Checked then
      begin
        if not DirectoryExistsUTF8(de_target_folder.Directory) then
        begin
          if not ForceDirectoriesUTF8(de_target_folder.Directory) then
            raise exception.create(de_target_folder.Directory+rs_doesnt_exist_and_cant_be_created);
        end;

        if cb_auto_process.Checked then
        begin
          if cb_trace_interval.checked then
            flush_interval:=strtoint(edt_flush_interval.Text);

          if cb_when_filesize_above.checked then
            maxfilesize:=strtoint(edt_max_filesize.Text)*4096*4096;
        end;

      end;

      OutputDebugString('Disabling config gui');

      disable_config_gui;

      ultimap2_initialized:=processid;

      OutputDebugString('Initializing libIptInit');
      if not lib_ipt_init then raise exception.create(rs_failure_loading_libipt);

      if cb_windows_based_ipt.checked then
      begin
        if iptdatadispatcher<>nil then
          freeandnil(iptdatadispatcher);

        iptdatadispatcher:=tipt_data_dispatcher.Create(true);
        iptdatadispatcher.logtofolder:=rb_log_to_folder.Checked;
        iptdatadispatcher.outputfolder:=Utf8ToAnsi(de_target_folder.Directory);
        iptdatadispatcher.do_not_process_new_threads:=cb_ipt_do_not_process_new_threads.checked;
        iptdatadispatcher.ownerform:=self;
        iptdatadispatcher.ranges:=ranges;
        if iptdatadispatcher.outputfolder[length(iptdatadispatcher.outputfolder)]<>PathDelim then
          iptdatadispatcher.outputfolder:=iptdatadispatcher.outputfolder+PathDelim;

        iptdatadispatcher.keep_trace_files:=cb_dont_delete_trace_files.checked;

        iptdatadispatcher.parse_as_text:=cb_parse_to_textfile.Checked;
        iptdatadispatcher.text_folder:=Utf8ToAnsi(de_text_out.Directory);
        if (iptdatadispatcher.text_folder<>'') and (iptdatadispatcher.text_folder[length(iptdatadispatcher.text_folder)]<>PathDelim) then
          iptdatadispatcher.text_folder:=iptdatadispatcher.text_folder+PathDelim;

        setlength(workers,0);
      end
      else
      begin

        OutputDebugString('Creating '+inttostr(initial_workercount)+' workers');

        setlength(workers, initial_workercount);
        for i:=0 to length(workers)-1 do
        begin
          OutputDebugString('Creating worker '+inttostr(i));

          workers[i]:=t_ultimap2_worker.Create(true, i, self);
          workers[i].windows_based_ipt:=cb_windows_based_ipt.checked;
          workers[i].fromFile:=rb_log_to_folder.Checked;
          workers[i].Filename:=Utf8ToAnsi(de_target_folder.Directory);
          if workers[i].Filename<>'' then
          begin
            if workers[i].Filename[length(workers[i].Filename)]<>PathDelim then
              workers[i].Filename:=workers[i].Filename+PathDelim;

            workers[i].Filename:=workers[i].Filename+rs_cpu+inttostr(i)+'.trace';
          end;
          workers[i].keep_trace_files:=cb_dont_delete_trace_files.checked;

          workers[i].parse_as_text:=cb_parse_to_textfile.Checked;
          workers[i].text_folder:=Utf8ToAnsi(de_text_out.Directory);
          if (workers[i].text_folder<>'') and (workers[i].text_folder[length(workers[i].text_folder)]<>PathDelim) then
            workers[i].text_folder:=workers[i].text_folder+PathDelim;

          OutputDebugString('Done creating worker '+inttostr(i));
        end;
      end;

      if length(ranges)>0 then
      begin
        OutputDebugString('Reading the range memory');
        for i:=0 to length(ranges)-1 do
        begin
          getmem(p, sizeof(t_region_info));
          p^.address:=ranges[i].startAddress and not qword($fff);
          p^.size:=ranges[i].endaddress-p^.address;

          if (p^.size mod 4096)>0 then
            inc(p^.size, 4096-p^.size);

          getmem(p^.memory, p^.size);
          getmem(p^.info, p^.size*sizeof(t_byte_info));
          ReadProcessMemory(processhandle, pointer(p^.address), p^.memory, p^.size, br);
          if br=0 then
            free_region(p)
          else
          begin
            p^.size:=br;
            zeromemory(p^.info, p^.size*sizeof(t_byte_info));
            regiontree.Add(p);
          end;
        end;
      end
      else
      begin
        OutputDebugString('Reading the executable memory');

        getexecutablememoryregionsfromregion(0, qword($7fffffffffffffff), regions);
        for i:=0 to length(regions)-1 do
        begin
          getmem(p, sizeof(t_region_info));

          p^.address:=regions[i].BaseAddress;
          p^.size:=regions[i].MemorySize;
          getmem(p^.memory, p^.size);
          getmem(p^.info, p^.size*sizeof(t_byte_info));
          ReadProcessMemory(processhandle, pointer(p^.address), p^.memory, p^.size, br);
          if br=0 then
            free_region(p)
          else
          begin
            p^.size:=br;
            zeromemory(p^.info, p^.size*sizeof(t_byte_info));
            regiontree.Add(p);
          end;
        end;
      end;

      if cb_windows_based_ipt.checked then
      begin
        OutputDebugString('Initializing IPT.SYS and starting processtrace');
        start_windows_based_ipt;

        iptdatadispatcher.Start;
      end
      else
      begin
        OutputDebugString('Initializing DBK32');
        DBK32Initialize;

        if not debugmode then
        begin

          if (length(ranges)>0) and (WindowsVersion>=wv10) and (not cb_no_interrupts.checked) then
          begin
            {$ifndef NOVMX}
            needs_deengvm(rs_ranges_need_deengvm_in_windows10);
            deengvm_ultimap2_hideRangeUsage;
            {$else}
            if messagedlg('It is recommended to build in release mode or with NOVMX disabled so that DEENGVM can be launched at this point. '+
                       'Not doing so will almost surely BSOD you as soon as a performance monitor interrupt triggers(buffer full).'+#13#10+
                       'Alternatively, you could find hal!KdDebuggerNotPresent (NOT nt!KdDebuggerNotPresent which is what hal!KdDebuggerNotPresent points at) and NULL it'#13#10+
                       'Continue?', mtWarning, [mbyes,mbno],0)<>mryes then exit;
            {$endif}
          end;

          OutputDebugString('calling ultimap2()');
          if rb_log_to_folder.Checked then
            ultimap2(ifthen(cb_trace_all_processes.checked,0,processid), bsize, de_target_folder.Directory, ranges, cb_no_interrupts.checked, cb_usermode.checked, cb_kernelmode.checked)
          else
            ultimap2(ifthen(cb_trace_all_processes.checked,0,processid), bsize, '', ranges, cb_no_interrupts.checked, cb_usermode.checked, cb_kernelmode.checked);
        end;
      end;
      if cb_trace_all_processes.checked then
        filter_gui(false)
      else
        filter_gui(true);

      outputdebugstring('Starting the workers');

      if cb_windows_based_ipt.checked then
        iptdatadispatcher.resume_processing
      else
      begin
        for i:=0 to length(workers)-1 do
          workers[i].start;
      end;

      state:=rs_recording;
    end
    else
    begin

      if state=rs_stopped then
      begin
        if cb_windows_based_ipt.checked then
          iptdatadispatcher.resume_processing
        else
          ultimap2_resume;

        state:=rs_recording;
      end
      else
      if state=rs_recording then
      begin
        if cb_windows_based_ipt.checked then
        begin
          iptdatadispatcher.pause_processing;
          flush_results(fo_none);
        end
        else
        begin
          ultimap2_pause;

          if cb_trace_all_processes.checked then
          begin
            ultimap2_resetTraceSize;
            ultimap2_flush;
          end
          else
            flush_results(fo_none);
        end;

        if rb_runtime_parsing.checked then
          state:=rs_stopped;
      end;
    end;

  except
    on e: exception do
      messagedlg(e.message,mtError,[mbOK],0);
  end;
  {$endif}
end;

procedure tfrm_ultimap2.t_processor_timer(Sender: TObject);
var
  d: qword;
begin

  {$ifdef windows}
  inc(ticks);

  if cb_trace_interval.checked then
  begin

    if (flush_interval>0) and (ticks mod flush_interval=0) then
      flush_results;
  end;

  if cb_when_filesize_above.checked then
  begin

    if cb_windows_based_ipt.checked then
    begin
      d:=iptdatadispatcher.get_total_data_collected;
      if d>last_total_data_collected+MaxFileSize then
      begin
        flush_results;
        last_total_data_collected:=d;
      end;
    end
    else
    begin
      if ultimap2_getTraceSize>MaxFileSize then
        flush_results;
    end;
  end;

  {$endif}
end;

procedure tfrm_ultimap2.t_threadlist_updater_timer(Sender: TObject);
var
  results: TFPList;
  mi: TMapIterator;
  ti: p_ultimap2_thread_info;

  lvti: p_ultimap2_thread_info;

  tl: TStringList;
  tid: qword;
  i, j: integer;
  li: Tlistitem;

  totalprocessed: qword;
  totalsize: qword;
begin
  totalprocessed := 0;
  totalsize := 0;

  tl := TStringList.Create;
  get_thread_list(tl);

  if iptdatadispatcher <> nil then
  begin
    results := TFPList.Create;
    results.Capacity := max(32, tl.Count * 2);

    iptdatadispatcher.threadlist_mrew.Beginread;
    mi := TMapIterator.Create(iptdatadispatcher.threadlist);
    mi.First;
    while not mi.eom do
    begin
      mi.GetData(ti);
      results.Add(ti);
      mi.Next;
    end;
    iptdatadispatcher.threadlist_mrew.endread;

    mi.Free;

    for i := 0 to tl.Count - 1 do
    begin
      tid := ptruint(tl.Objects[i]);

      for j := i to results.Count - 1 do
      begin
        ti := p_ultimap2_thread_info(results[j]);
        if tid = ti^.threadid then
        begin
          results.Move(j, i);
          break;
        end;
      end;
    end;

    while lv_threads.items.Count > results.Count do
      lv_threads.items[lv_threads.items.Count - 1].Delete;

    lv_threads.OnSelectItem := nil;
    for i := 0 to results.Count - 1 do
    begin
      ti := p_ultimap2_thread_info(results[i]);

      if i < lv_threads.items.Count then
      begin
        li := lv_threads.items[i];
        lvti := p_ultimap2_thread_info(li.Data);
        if lvti <> ti then
        begin
          li.Data := ti;
          li.Caption := inttohex(ti^.threadid, 4);
        end;
      end
      else
      begin
        li := lv_threads.items.Add;
        li.Caption := inttohex(ti^.threadid, 4);
        li.subitems.add('');
        li.subitems.add('');
        li.subitems.add('');
        li.Data := ti;
        li.Checked := True;
      end;

      li.subitems[0] := format('%.0n', [double(ti^.totaldata)]);
      li.subitems[1] := format('%d/%d (%.2f %%)', [ti^.lostdata, ti^.timesseen,
        ti^.lostdata / ti^.timesseen * 100]);

      if state = rs_processing then
      begin
        totalprocessed := totalprocessed + ti^.worker.processed;
        totalsize := totalsize + ti^.worker.totalsize;

        li.subitems[2] := format('%.2f %%', [ti^.worker.processed / ti^.worker.totalsize * 100]);
      end
      else
        li.subitems[2] := '';

      li.Checked := not ti^.paused;
    end;

    lv_threads.OnItemChecked := @lv_threads_item_checked;

    results.Free;
  end;

  tl.Free;
end;

procedure tfrm_ultimap2.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  canclose := MessageDlg(rs_closing_will_free_all_collected_data, mtConfirmation, [mbYes, mbNo],
    0, mbNo) = mrYes;
end;

procedure tfrm_ultimap2.FormDestroy(Sender: TObject);
var
  reg: tregistry;
begin
  SaveFormPosition(self);

  reg := TRegistry.Create;
  try
    if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
    begin
      Reg.WriteString('Ultimap2 Folder', de_target_folder.Directory);
      Reg.WriteBool('Ultimap2 Keep Trace Files', cb_dont_delete_trace_files.Checked);
      Reg.WriteBool('Ultimap2 Use Disk', rb_log_to_folder.Checked);
      Reg.WriteBool('Ultimap2 Auto Process', cb_auto_process.Checked);
      Reg.WriteBool('Ultimap2 Auto Process Every Interval', cb_trace_interval.Checked);
      Reg.WriteString('Ultimap2 Auto Process Interval', edt_flush_interval.Text);
      Reg.WriteBool('Ultimap2 Auto Process When Filesize Above', cb_when_filesize_above.Checked);
      Reg.WriteString('Ultimap2 Auto Process Max Filesize', edt_max_filesize.Text);
      Reg.WriteBool('Ultimap2 Pause while processing', cb_pause_target_while_processing.Checked);
      Reg.WriteBool('Ultimap2 Don''t delete tracefiles', cb_dont_delete_trace_files.Checked);

      Reg.WriteBool('Ultimap2 Parse Trace As Text', cb_parse_to_textfile.Checked);
      Reg.WriteString('Ultimap2 TextTrace Folder', de_text_out.Directory);

      Reg.WriteBool('Ultimap2 Use built-in windows IPT support', cb_windows_based_ipt.Checked);
    end;

  finally
    FreeAndNil(reg);
  end;

  cleanup;
  frm_ultimap2 := nil;
end;

procedure tfrm_ultimap2.FormShow(Sender: TObject);
var
  i, minwidth: integer;
begin
  {$ifdef windows}
  if WindowsVersion>=wvVista then
  begin
    i:=sendmessage(edt_buf_size.Handle, EM_GETMARGINS, 0,0);
    i:=(i shr 16)+(i and $ffff);
  end
  else
  {$endif}
  i := 8;

  minwidth := i + canvas.GetTextWidth(edt_buf_size.Text);
  if edt_buf_size.ClientWidth < minwidth then
    edt_buf_size.ClientWidth := minwidth;

  minwidth := i + canvas.GetTextWidth('XXXXX');
  if edt_max_filesize.ClientWidth < minwidth then
    edt_max_filesize.ClientWidth := minwidth;

  minwidth := i + canvas.GetTextWidth('XXXX');
  if edt_flush_interval.ClientWidth < minwidth then
    edt_flush_interval.ClientWidth := minwidth;

  if label1.Width + 4 > panel1.Height then
  begin
    panel1.Width := label1.Width + 4;
    panel1.Height := panel1.Width;
  end;

  btn_reset.Height := canvas.TextHeight(btn_reset.Caption) + 3;

  DPIHelper.adjust_combobox_size(cb_win_ipt_buffer_size, self.canvas);

  gb_threads.Constraints.MinHeight := canvas.TextHeight('X') * 8;
end;

procedure tfrm_ultimap2.list_view1_data(Sender: TObject; Item: TListItem);
var
  Data: p_valid_entry;
begin
  if valid_list <> nil then
  begin
    Data := valid_list[item.index];
    item.Caption := symhandler.get_name_from_address(Data^.address);

    if Data^.byte_info^.Count = 255 then
      item.SubItems.Add('>=255')
    else
      item.SubItems.Add(IntToStr(Data^.byte_info^.Count));

    if (Data^.byte_info^.flags and bif_invalidated) <> 0 then
      item.SubItems.Add('X')
    else
      item.SubItems.Add('');
  end;
end;

procedure tfrm_ultimap2.FormCreate(Sender: TObject);
var
  x: t_window_pos_array;
  reg: tregistry;

  r: tcpuid_result;
  cpuid14_0: tcpuid_result;
  cpuid14_1: tcpuid_result;
  d: boolean;
begin
  OutputDebugString('Ultimap 2 window created');
  regiontree := TAvgLvlTree.CreateObjectCompare(@region_compare);
  regiontree_mrew := TMultiReadExclusiveWriteSynchronizer.Create;

  maxrangecount := 0;

  r := CPUID(0);
  if (r.ebx = 1970169159) and (r.ecx = 1818588270) and (r.edx = 1231384169) and
    (r.eax >= $14) and (((CPUID(7, 0).ebx shr 25) and 1) = 1) then
  begin
    cpuid14_0 := CPUID($14, 0);
    if (((cpuid14_0.ecx shr 2) and 1) = 1) and (cpuid14_0.eax >= 1) then
    begin
      cpuid14_1 := CPUID($14, 1);

      maxrangecount := cpuid14_1.eax and 7;
    end;

  end;

  gb_range.Caption := format(rs_ranges_empty_for_all_max, [maxrangecount]);

  if maxrangecount = 0 then
  begin
    lb_range.Enabled := False;
    btn_add_range.Enabled := False;
    gb_range.Enabled := False;
    ;
    gb_range.Visible := False;
  end;

  state := rs_stopped;
  load_form_position(self, x);
  if load_form_position(self, x) then
    AutoSize := False;

  reg := TRegistry.Create;
  try
    if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
    begin
      if Reg.ValueExists('Ultimap2 Folder') then
        de_target_folder.Directory := Reg.ReadString('Ultimap2 Folder');

      if Reg.ValueExists('Ultimap2 Keep Trace Files') then
        cb_dont_delete_trace_files.Checked := Reg.ReadBool('Ultimap2 Keep Trace Files');

      if Reg.ValueExists('Ultimap2 Use Disk') then
      begin
        if Reg.ReadBool('Ultimap2 Use Disk') then
          rb_log_to_folder.Checked := True
        else
          rb_runtime_parsing.Checked := True;
      end;

      if Reg.ValueExists('Ultimap2 Auto Process') then
        cb_auto_process.Checked := Reg.ReadBool('Ultimap2 Use Disk');

      if Reg.ValueExists('Ultimap2 Auto Process Every Interval') then
        cb_trace_interval.Checked := Reg.ReadBool('Ultimap2 Auto Process Every Interval');

      if Reg.ValueExists('Ultimap2 Auto Process Interval') then
        edt_flush_interval.Text := Reg.ReadString('Ultimap2 Auto Process Interval');

      if Reg.ValueExists('Ultimap2 Auto Process When Filesize Above') then
        cb_when_filesize_above.Checked := Reg.ReadBool('Ultimap2 Auto Process When Filesize Above');

      if Reg.ValueExists('Ultimap2 Auto Process Max Filesize') then
        edt_max_filesize.Text := Reg.ReadString('Ultimap2 Auto Process Max Filesize');

      if Reg.ValueExists('Ultimap2 Pause while processing') then
        cb_pause_target_while_processing.Checked := Reg.ReadBool('Ultimap2 Pause while processing');

      if Reg.ValueExists('Ultimap2 Don''t delete tracefiles') then
        cb_dont_delete_trace_files.Checked := Reg.ReadBool('Ultimap2 Don''t delete tracefiles');

      if Reg.ValueExists('Ultimap2 Parse Trace As Text') then
        cb_parse_to_textfile.Checked := reg.ReadBool('Ultimap2 Parse Trace As Text');

      if Reg.ValueExists('Ultimap2 TextTrace Folder') then
        de_text_out.Directory := reg.ReadString('Ultimap2 TextTrace Folder');

      if reg.ValueExists('Ultimap2 Use built-in windows IPT support') then
        cb_windows_based_ipt.Checked := reg.ReadBool('Ultimap2 Use built-in windows IPT support')
      else
        cb_windows_based_ipt.Checked := True;

    end;
  finally
    FreeAndNil(reg);
  end;

  filter_gui(False, False);
end;

function tfrm_ultimap2.module_select_event(index: integer; list_text: string): string;
var
  mi: TModuleInfo;
  address: ptruint;
begin
  if (index <> -1) and (ModuleList <> nil) then
  begin
    address := ptruint(ModuleList.Objects[index]);
    if symhandler.get_module_by_address(address, mi) then
      exit(inttohex(mi.baseaddress, 8) + '-' + inttohex(mi.baseaddress + mi.basesize, 8));
  end;

  Result := list_text + rs_dash_error;
end;

procedure tfrm_ultimap2.btn_add_range_click(Sender: TObject);
var
  r: string;
  output: string;
  start, stop: QWORD;
  stoprange: boolean;
begin
  if Sender = lb_range then
  begin
    if lb_range.ItemIndex = -1 then exit;
    output := lb_range.items[lb_range.ItemIndex];
  end
  else
    output := '';

  if (Sender = btn_add_range) and (lb_range.Items.Count >= maxrangecount) then
  begin
    MessageDlg(rs_max_amount_of_ranges_reached_for_your_cpu, mtError, [mbOK], 0);
    exit;
  end;

  if ModuleList = nil then
    ModuleList := TStringList.Create;

  symhandler.get_module_list(ModuleList);

  show_selection_list(self, rs_module_list, rs_select_a_module_or_give_your_own_range +
    #13#10 + rs_put_between_to_mars_as_an_auto_stop_range, ModuleList, output, True,
    @module_select_event);
  if output <> '' then
  begin

    output := trim(output);
    stoprange := False;

    if length(output) > 2 then
    begin
      if (output[1] = '*') and (output[length(output)] = '*') then
      begin
        stoprange := True;
        messagedlg(rs_the_range_you_have_provided_is_an_exit_range_be_aware,
          mtInformation, [mbOK], 0);
      end;
    end;

    if symhandler.parse_range(output, start, stop) then
    begin

      if stoprange then
        r := '*' + inttohex(start, 8) + '-' + inttohex(stop, 8) + '*'
      else
        r := inttohex(start, 8) + '-' + inttohex(stop, 8);

      if Sender = lb_range then
        lb_range.items[lb_range.ItemIndex] := r
      else
        lb_range.Items.Add(r);
    end;
  end;

  FreeAndNil(ModuleList);
end;

procedure tfrm_ultimap2.Filter(filter_option: TFilterOption);
begin
  if filter_thread <> nil then
  begin
    OutputDebugString('Filter operation canceled. A filter operation was still going on');
    exit;
  end;

  filter_gui(False);

  filter_thread := t_ultimap2_filter_thread.Create(True);
  filter_thread.ownerform := self;
  filter_thread.regiontree := regiontree;
  filter_thread.regiontree_mrew := regiontree_mrew;
  filter_thread.filter_option := filter_option;
  filter_thread.callcount := Filtercount;
  filter_thread.rangestart := filter_range_from;
  filter_thread.rangestop := filter_range_to;
  filter_thread.exclude_future_paths := filter_exclude_future_paths;
  filter_thread.start;

end;

procedure tfrm_ultimap2.btn_executed_click(Sender: TObject);
begin
  flush_results(fo_not_executed);
  filter_exclude_future_paths := cb_filter_future_paths.Checked;
end;

procedure tfrm_ultimap2.btn_filter_call_count_click(Sender: TObject);
begin
  Filtercount := StrToInt(edt_call_count.Text);
  flush_results(fo_execute_count_not_equal);
end;

procedure tfrm_ultimap2.btn_filter_module_click(Sender: TObject);
var
  r: string;
  output: string;
begin
  if ModuleList = nil then
    ModuleList := TStringList.Create;

  symhandler.get_module_list(ModuleList);
  output := '';
  show_selection_list(self, rs_module_list, rs_select_a_module_or_give_your_own_range,
    ModuleList, output, True, @module_select_event);
  if output <> '' then
  begin

    if not symhandler.parse_range(output, filter_range_from, filter_range_to) then
    begin
      MessageDlg(output + rs_is_an_invalid_range, mtError, [mbOK], 0);
      exit;
    end;

  end;

  FreeAndNil(ModuleList);
  flush_results(fo_not_in_range);
end;

procedure tfrm_ultimap2.btn_not_called_click(Sender: TObject);
begin
  flush_results(fo_non_call_instructions);
end;

procedure tfrm_ultimap2.btn_not_executed_click(Sender: TObject);
begin
  flush_results(fo_executed);
end;

procedure tfrm_ultimap2.btn_reset_count_click(Sender: TObject);
begin
  flush_results(fo_reset_count);
end;

procedure tfrm_ultimap2.btn_cancel_filter_click(Sender: TObject);
begin
  if filter_thread <> nil then
  begin
    filter_thread.Terminate;
    btn_cancel_filter.Enabled := False;
  end;
end;

procedure tfrm_ultimap2.btn_reset_click(Sender: TObject);
begin
  flush_results(fo_reset_all);
  cbfilter_out_new_entries.Checked := False;
end;

procedure tfrm_ultimap2.Button1Click(Sender: TObject);
begin

end;

procedure tfrm_ultimap2.button2_click(Sender: TObject);
begin

end;

procedure tfrm_ultimap2.ListView1DblClick(Sender: TObject);
var
  entry: p_valid_entry;
begin
  if (valid_list <> nil) and (listview1.Selected <> nil) then
  begin
    entry := valid_list[listview1.selected.Index];
    memory_browser.disassemblerview.selected_address := entry^.address;
    memory_browser.Show;
  end;
end;

procedure tfrm_ultimap2.lv_threads_dbl_click(Sender: TObject);
begin

end;

procedure tfrm_ultimap2.lv_threads_item_checked(Sender: TObject; Item: TListItem);
var
  ti: p_ultimap2_thread_info;
begin
  ti := p_ultimap2_thread_info(item.Data);
  ti^.paused := not item.Checked;
end;

procedure tfrm_ultimap2.MenuItem1Click(Sender: TObject);
var
  i: integer;
  sl: TStringList;
  s: string;
begin
  sl := TStringList.Create;

  for i := 0 to listview1.Items.Count - 1 do
    if listview1.Items[i].Selected then
    begin
      s := listview1.Items[i].Caption + ' - ' + listview1.Items[i].SubItems[0] + ' - ' +
        listview1.Items[i].SubItems[1];
      sl.add(s);
    end;

  Clipboard.AsText := sl.Text;
  sl.Free;
end;

procedure tfrm_ultimap2.MenuItem4Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_ultimap2.menu_item5_click(Sender: TObject);
var
  worker: t_ultimap2_worker;
  e: TUltimap2DataEvent;
begin
  if not lib_ipt_init then raise Exception.Create(rs_failure_loading_libipt);

  if OpenDialog1.Execute then
  begin
    worker := t_ultimap2_worker.Create(True, -1, self);
    worker.Filename := opendialog1.filename;
    worker.fromFile := True;
    worker.waitForData(0, e);
    worker.processData(e);
  end;
end;

procedure tfrm_ultimap2.mi_close_click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_ultimap2.mi_get_range_config_click(Sender: TObject);
var
  ti: p_ultimap2_thread_info;
  th: thandle;
  rc: IPT_FILTER_RANGE_SETTINGS;
  startAddress: qword;
  endaddress: qword;
begin
  {$ifdef windows}
  if lv_threads.Selected<>nil then
  begin
    ti:=p_ultimap2_thread_info(lv_threads.selected.data);
    if ti<>nil then
    begin
      th:=openthread(THREAD_ALL_ACCESS, false, ti^.threadid);
      if th<>0 then
      begin

        if query_thread_address_filter_range(th, 0,rc, startAddress, endAddress) then
          if rc=ipt_filter_range_disable then
            showmessage('disabled')
          else
          if rc=ipt_filter_range_ip then
            showmessage('IptFilterRangeIp :'+inttohex(startAddress,8)+' - '+ inttohex(endAddress,8))
          else
          if rc=ipt_filter_range_trace_stop then
            showmessage('IptFilterRangeTraceStop :'+inttohex(startAddress,8)+' - '+ inttohex(endAddress,8))
          else
            showmessage('?'+ord(rc).ToString+'? :'+inttohex(startAddress,8)+' - '+ inttohex(endAddress,8));

        closehandle(th);
      end;
    end;
  end;
  {$endif}
end;

function tfrm_ultimap2.valid_list_compare(Tree: TAvgLvlTree; Data1, Data2: Pointer): integer;
begin
  Result := CompareValue(p_valid_entry(Data1)^.address, p_valid_entry(Data2)^.address);
end;

procedure tfrm_ultimap2.free_valid_list;
var
  i: integer;
  n: TIndexedAVLTreeNode;
begin
  listview1.Items.Count := 0;
  if valid_list <> nil then
  begin
    for i := 0 to valid_list.Count - 1 do
    begin
      n := valid_list.GetNodeAtIndex(i);
      if (n <> nil) and (n.Data <> nil) then
      begin
        FreeMemAndNil(n.Data);

      end;
    end;
    valid_list.Clear;
    FreeAndNil(valid_list);
  end;
end;

function tfrm_ultimap2.getMatchCount: integer;
begin
  Result := 0;
  if (self <> nil) and (regiontree_mrew <> nil) then
  begin
    regiontree_mrew.Beginread;
    try
      if valid_list <> nil then
      begin
        Result := valid_list.Count;
      end;
    finally
      regiontree_mrew.Endread;
    end;
  end;
end;

function tfrm_ultimap2.is_matching_address(address: ptruint; Count: pinteger = nil): boolean;
var
  s: t_valid_entry;
  r: p_valid_entry;
  n: TAvgLvlTreeNode;
begin
  Result := False;
  if self <> nil then
  begin
    if regiontree_mrew <> nil then
    begin
      regiontree_mrew.Beginread;
      try
        if valid_list <> nil then
        begin
          s.address := address;

          n := valid_list.find(@s);
          if n <> nil then
          begin
            r := n.Data;
            Result := (r^.byte_info^.flags and bif_invalidated) = 0;

            if Result and (Count <> nil) then
              Count^ := r^.byte_info^.Count;
          end;
        end;
      finally
        regiontree_mrew.Endread;
      end;
    end;
  end;
end;

procedure tfrm_ultimap2.btn_show_results_click(Sender: TObject);
var
  e: TAvgLvlTreeNodeEnumerator;
  entry: p_valid_entry;
  ri: p_region_info;

  i: integer;
  n: TAvgLvlTreeNode;
begin

  if regiontree_mrew <> nil then
  begin

    free_valid_list;
    valid_list := TIndexedAVLTree.CreateObjectCompare(@valid_list_compare);

    regiontree_mrew.Beginread;
    try
      e := TAvgLvlTreeNodeEnumerator.Create(regiontree);
      while e.MoveNext do
      begin
        ri := e.Current.Data;
        if ri <> nil then
        begin
          for i := 0 to ri^.size - 1 do
          begin
            if (ri^.info[i].Count > 0) and ((ri^.info[i].flags and bif_invalidated) = 0) then
            begin
              getmem(entry, sizeof(t_valid_entry));
              entry^.address := ri^.address + i;
              entry^.byte_info := @ri^.info[i];

              valid_list.Add(entry);
            end;
          end;
        end;
      end;
    finally
      regiontree_mrew.Endread;
    end;

    listview1.Items.Count := valid_list.Count;
    lbl_ip_count.Caption := rs_instruction_pointer_list_size + IntToStr(valid_list.Count);
  end;
end;

procedure tfrm_ultimap2.cbfilter_out_new_entries_change(Sender: TObject);
begin
  all_new_are_invalid := cbfilter_out_new_entries.Checked;
end;

procedure tfrm_ultimap2.cb_parse_to_textfile_change(Sender: TObject);
begin
  de_text_out.Visible := cb_parse_to_textfile.Checked;
  de_text_out.Update;
  de_text_out.Refresh;
  de_text_out.Repaint;

  de_text_out.ButtonOnlyWhenFocused := True;
  de_text_out.ButtonOnlyWhenFocused := False;
end;

procedure tfrm_ultimap2.cb_trace_all_processes_change(Sender: TObject);
begin
  if cb_trace_all_processes.Checked then
  begin
    rb_log_to_folder.Checked := True;
    rb_runtime_parsing.Enabled := False;
    cb_auto_process.Checked := False;
    cb_auto_process.Enabled := False;
    cb_pause_target_while_processing.Enabled := False;
    cb_pause_target_while_processing.Checked := False;
    cb_dont_delete_trace_files.Checked := True;

  end
  else
  begin
    rb_runtime_parsing.Enabled := True;
    cb_auto_process.Enabled := True;
  end;
end;

procedure tfrm_ultimap2.cb_trace_interval_change(Sender: TObject);
begin
  if cb_trace_interval.Checked then
  begin
    edt_flush_interval.Enabled := True;
    edt_flush_interval_change(Sender);
  end
  else
    edt_flush_interval.Enabled := False;

end;

procedure tfrm_ultimap2.cb_when_filesize_above_change(Sender: TObject);
begin
  if cb_when_filesize_above.Checked then
  begin
    edt_max_filesize.Enabled := True;
    edt_max_filesize_change(Sender);
  end
  else
    edt_max_filesize.Enabled := False;
end;

procedure tfrm_ultimap2.cb_windows_based_ipt_change(Sender: TObject);
var
  c: boolean;
begin
  c := cb_windows_based_ipt.Checked;
  BeginFormUpdate;
  lbl_buffer_size_per_thread.Visible := c;
  ;
  cb_win_ipt_buffer_size.Visible := c;
  gb_threads.Visible := c;
  cb_ipt_do_not_process_new_threads.Visible := c;
  lbl_buffers_per_cpu.Visible := not c;
  edt_buf_size.Visible := not c;
  lbl_kb.Visible := not c;
  cb_trace_all_processes.Visible := not c;
  cb_usermode.Visible := not c;
  cb_kernelmode.Visible := not c;
  cb_no_interrupts.Visible := not c;

  cb_win_ipt_buffer_size_drop_down(nil);
  cb_win_ipt_buffer_size.ItemIndex := cb_win_ipt_buffer_size.items.Count - 1;

  EndFormUpdate;
end;

procedure tfrm_ultimap2.cb_win_ipt_buffer_size_drop_down(Sender: TObject);
var

  tc: integer;
  maxsize: dword;

  sizelist: TStringList;
  oldii: integer;
begin
  tc := getthreadcount(processid);

  if tc = 0 then tc := 1;

  maxsize := $ffff0000 div tc;

  sizelist := TStringList.Create;
  if maxsize >= 4096 then
    sizelist.add('4KB');

  if maxsize >= 8 * 1024 then
    sizelist.add('8KB');

  if maxsize >= 16 * 1024 then
    sizelist.add('16KB');

  if maxsize >= 32 * 1024 then
    sizelist.add('32KB');

  if maxsize >= 64 * 1024 then
    sizelist.add('64KB');

  if maxsize >= 128 * 1024 then
    sizelist.add('128KB');

  if maxsize >= 256 * 1024 then
    sizelist.add('256KB');

  if maxsize >= 512 * 1024 then
    sizelist.add('512KB');

  if maxsize >= 1 * 1024 * 1024 then
    sizelist.add('1MB');

  if maxsize >= 2 * 1024 * 1024 then
    sizelist.add('2MB');

  if maxsize >= 4 * 1024 * 1024 then
    sizelist.add('4MB');

  if maxsize >= 8 * 1024 * 1024 then
    sizelist.add('8MB');

  if maxsize >= 16 * 1024 * 1024 then
    sizelist.add('16MB');

  if maxsize >= 32 * 1024 * 1024 then
    sizelist.add('32MB');

  if maxsize >= 64 * 1024 * 1024 then
    sizelist.add('64MB');

  if maxsize >= 128 * 1024 * 1024 then
    sizelist.add('128MB');

  oldii := cb_win_ipt_buffer_size.ItemIndex;
  cb_win_ipt_buffer_size.Items.Clear;
  cb_win_ipt_buffer_size.Items.Assign(sizelist);

  if sizelist.Count > oldii then
    cb_win_ipt_buffer_size.ItemIndex := oldii;
end;

procedure tfrm_ultimap2.edt_flush_interval_change(Sender: TObject);
begin
  try
    flush_interval := StrToInt(edt_flush_interval.Text);
    if flush_interval = 0 then
      flush_interval := 1;

    edt_flush_interval.Font.Color := clDefault;
  except
    edt_flush_interval.Font.Color := clRed;
  end;
end;

procedure tfrm_ultimap2.edt_max_filesize_change(Sender: TObject);
begin
  try
    maxfilesize := StrToInt(edt_max_filesize.Text) * 4096 * 4096;
    edt_max_filesize.Font.Color := clDefault;
  except
    edt_max_filesize.Font.Color := clRed;
  end;
end;

procedure tfrm_ultimap2.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  CloseAction := caFree;
end;

procedure tfrm_ultimap2.mi_range_delete_selected_click(Sender: TObject);
var
  i: integer;
begin
  for i := lb_range.Items.Count - 1 downto 0 do
    if lb_range.Selected[i] then
      lb_range.Items.Delete(i);
end;

procedure tfrm_ultimap2.mi_range_delete_all_click(Sender: TObject);
begin
  lb_range.Clear;
end;

procedure tfrm_ultimap2.mi_remove_hotkey_click(Sender: TObject);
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

procedure tfrm_ultimap2.mi_set_hotkey_click(Sender: TObject);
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

procedure tfrm_ultimap2.panel5_click(Sender: TObject);
begin

end;

procedure tfrm_ultimap2.pm_range_options_popup(Sender: TObject);
begin
  mi_range_delete_selected.Enabled := lb_range.SelCount > 0;
  mi_range_delete_all.Enabled := lb_range.Count > 0;
end;

procedure tfrm_ultimap2.pm_set_hotkey_popup(Sender: TObject);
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

procedure tfrm_ultimap2.pm_threadlist_popup(Sender: TObject);
begin
  mi_get_range_config.Visible := lv_threads.Selected <> nil;
end;

procedure tfrm_ultimap2.rb_log_to_folder_change(Sender: TObject);
begin
  BeginFormUpdate;
  de_target_folder.Visible := rb_log_to_folder.Checked;
  cb_dont_delete_trace_files.Visible := rb_log_to_folder.Checked;

  cb_auto_process.Visible := rb_log_to_folder.Checked;
  cb_trace_interval.Visible := rb_log_to_folder.Checked;
  edt_flush_interval.Visible := rb_log_to_folder.Checked;
  Label4.Visible := rb_log_to_folder.Checked;
  cb_when_filesize_above.Visible := rb_log_to_folder.Checked;
  cb_dont_delete_trace_files.Visible := rb_log_to_folder.Checked;
  EndFormUpdate;
end;

procedure tfrm_ultimap2.t_activator_timer(Sender: TObject);
var
  done: boolean;
  i: integer;
  totalprocessed, totalsize: qword;
  mi: TMapIterator;
  ti: p_ultimap2_thread_info;
begin
  done := True;
  totalprocessed := 0;
  totalsize := 0;
  if cb_windows_based_ipt.Checked then
  begin
    iptdatadispatcher.threadlist_mrew.Beginread;
    mi := TMapIterator.Create(iptdatadispatcher.threadlist);
    mi.First;
    while not mi.eom do
    begin
      mi.GetData(ti);
      totalprocessed := totalprocessed + ti^.worker.processed;
      totalsize := totalsize + ti^.worker.totalsize;
      if not ti^.worker.done then
        done := False;

      mi.Next;
    end;
    iptdatadispatcher.threadlist_mrew.endread;
  end
  else
  begin
    for i := 0 to length(workers) - 1 do
    begin
      if not workers[i].done then
        done := False;

      if workers[i].totalsize <> 0 then
      begin
        totalprocessed := totalprocessed + workers[i].processed;
        totalsize := totalsize + workers[i].totalsize;
      end
      else
        totalsize := totalsize * 2;
    end;

  end;

  if not done then
  begin
    if totalsize > 0 then
      label1.Caption := rs_processing_data + #13#10 + format('%.2f',
        [(totalprocessed / totalsize) * 100]) + '%'
    else
      label1.Caption := rs_processing_data + #13#10'0%';

    exit;
  end;

  t_activator.Enabled := False;

  lv_threads.Columns[3].Visible := False;

  if cb_pause_target_while_processing.Checked then
  begin
    advanced_options.Pausebutton.down := False;
    advanced_options.Pausebutton.Click;
  end;

  btn_show_results.Enabled := True;
  btn_record_pause.Enabled := True;

  if post_processing_filter <> fo_none then
  begin
    Filter(post_processing_filter);
    state := rs_recording;
  end
  else
    state := rs_stopped;
end;

function frm_ultimap2_is_matching_address(L: PLua_state): integer; cdecl;
var
  f: tfrm_ultimap2;
  r: boolean;
  Count: integer;
begin
  Result := 0;
  f := tfrm_ultimap2(luaclass_get_class_object(L));
  if lua_gettop(L) >= 1 then
  begin
    r := f.is_matching_address(lua_tointeger(L, 1), @Count);
    lua_pushboolean(L, r);

    if r then
    begin
      lua_pushinteger(L, Count);
      Result := 2;
    end
    else
      Result := 1;
  end;
end;

function lua_get_ultimap2(L: PLua_state): integer; cdecl;
begin
  luaclass_new_class(L, frm_ultimap2);
  Result := 1;
end;

procedure frm_ultimap2_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  custom_form_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'isMatchingAddress',
    @frm_ultimap2_is_matching_address);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'isInList',
    @frm_ultimap2_is_matching_address);

end;

procedure initialize_lua_ultimap2;
begin
  lua_register(lua_vm, 'getUltimap2', @lua_get_ultimap2);
end;

initialization
  registerclass(tfrm_ultimap2);

  luaclass_register(tfrm_ultimap2, @frm_ultimap2_add_meta_data);

end.
