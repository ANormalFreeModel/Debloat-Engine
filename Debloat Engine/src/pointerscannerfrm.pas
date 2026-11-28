unit pointerscannerfrm;

{$MODE Delphi}

interface

{$ifdef darwin}
uses
  macport, macportdefines, LCLIntf, lmessages, LResources, Messages, SysUtils, Variants,
  Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls,
  syncobjs, syncobjs2, Menus, math, frmRescanPointerUnit, pointervaluelist,
  rescanhelper, VirtualMemory, symbolhandler, MainUnit, disassembler,
  CEFuncProc, NewKernelHandler, ValueFinder, PointerscanresultReader, maps,
  zstream, Sockets, registry, PageMap, CELazySocket,
  PointerscanNetworkCommands, resolve, pointeraddresslist, pointerscanworker,
  PointerscanStructures, PointerscanController, sqlite3conn, sqldb,
  frmSelectionlistunit, baseunix, commonTypeDefs;
{$else}

uses
  Windows, LCLIntf, LResources, Messages, SysUtils, Variants, Classes, Graphics,
  Controls, Forms, Dialogs, StdCtrls, ExtCtrls, ComCtrls, syncobjs, syncobjs2,
  Menus, Math, frmRescanPointerUnit, pointervaluelist, rescanhelper,
  virtualmemory, symbolhandler, MainUnit, disassembler, CEFuncProc,
  NewKernelHandler, valuefinder, PointerscanresultReader, maps, zstream,
  WinSock2, Sockets, registry, PageMap, CELazySocket,
  PointerscanNetworkCommands, resolve, pointeraddresslist, pointerscanworker,
  PointerscanStructures, PointerscanController, sqlite3conn, sqldb,
  frmSelectionlistunit, commonTypeDefs, betterControls;

{$endif}

const
  staticscanner_done = wm_user + 1;

const
  rescan_done = wm_user + 2;

const
  open_scanner = wm_user + 3;

type
  Tfrmpointerscanner = class;

  t_rescan_worker = class(TThread)
  private
    procedure flush_results;
    function is_match_to_value(p: pointer): boolean;
  public
    filename: string;
    tempfile: tfilestream;
    tempbuffer: TMemoryStream;

    novaluecheck: boolean;
    filter_out_accessible: boolean;
    pointer_address_to_find: ptrUint;
    forvalue: boolean;
    valuetype: t_variable_type;
    valuesize: integer;
    valuescandword: dword;
    valuescansingle: single;
    valuescandouble: double;
    valuescansinglemax: single;
    valuescandoublemax: double;

    mustbeinrange: boolean;
    baseStart: ptruint;
    base_end: ptruint;

    offset_base: ptrint;

    start_offset_values: array of dword;
    endoffsetvalues: array of dword;

    Pointerscanresults: t_pointerscanresult_reader;
    pointermap: t_pointer_list_handler;

    startentry: qword;
    entries_to_check: qword;

    rescanhelper: t_rescan_helper;

    evaluated: qword;

    useluafilter: boolean;
    luafilter: string;

    done: boolean;
    procedure Execute; override;
    destructor Destroy; override;
  end;

  Trescanpointers = class(tthread)
  private
    rescanworkercount: integer;
    rescanworkers: array of t_rescan_worker;

    rescanhelper: t_rescan_helper;
    Pointerscanresults: t_pointerscanresult_reader;

    procedure close_old_file;
  public
    ownerform: TFrmPointerScanner;
    progressbar: tprogressbar;
    filename: string;
    originalptrfile: string;

    pointermapfilename: string;
    pointermapprogressbar: tprogressbar;
    pointermapprogressbarlabel: tlabel;
    pointermap: t_pointer_list_handler;

    overwrite: boolean;
    address: ptrUint;
    forvalue: boolean;
    delay: integer;
    valuetype: t_variable_type;
    valuescandword: dword;
    valuescansingle: single;
    valuescandouble: double;
    valuescansinglemax: single;
    valuescandoublemax: double;

    mustbeinrange: boolean;
    baseStart: ptruint;
    base_end: ptruint;

    offset_base: ptrint;

    start_offset_values: array of dword;
    endoffsetvalues: array of dword;

    novaluecheck: boolean;
    filter_out_accessible: boolean;
    useluafilter: boolean;
    luafilter: string;

    waitforall: boolean;

    procedure Execute; override;
    destructor Destroy; override;
  end;

  Tfrmpointerscanner = class(TForm)
    btn_connect: TButton;
    btn_stop_rescan_loop: TButton;
    btn_stop_scan: TButton;
    btn_increase_thread_count: TButton;
    btn_decrease_thread_count: TButton;
    cb_trusted: TCheckBox;
    cb_priority: TComboBox;
    cb_test_crappy_connection: TCheckBox;
    cb_non_responsive: TCheckBox;
    edt_ip: TEdit;
    edt_password: TEdit;
    edtPort: TEdit;
    gb_network: TGroupBox;
    ps_image_list: TImageList;
    lbl_ip: TLabel;
    lblPort: TLabel;
    lbl_password: TLabel;
    lbl_thread_priority: TLabel;
    lbl_progressbar1: TLabel;
    MenuItem1: TMenuItem;
    mi_signed: TMenuItem;
    mi_hexadecimal: TMenuItem;
    mi_disconnect: TMenuItem;
    mi_force_disconnect: TMenuItem;
    mi_export_tosqlite: TMenuItem;
    MenuItem2: TMenuItem;
    mi_import_fromsqlite: TMenuItem;
    mi_create_ps_nnode: TMenuItem;
    mi_resume: TMenuItem;
    od_merge: TOpenDialog;
    od_sqlite: TOpenDialog;
    pnl_data: TPanel;
    pnl_stop: TPanel;
    pnl_control: TPanel;
    pnl_progress_name: TPanel;
    pnl_progress_bar: TPanel;
    pnl_progress: TPanel;
    Panel1: TPanel;
    MainMenu1: TMainMenu;
    File1: TMenuItem;
    New1: TMenuItem;
    N2: TMenuItem;
    Open1: TMenuItem;
    Pointerscanner1: TMenuItem;
    method3_fastspeedandaveragememoryusage1: TMenuItem;
    N1: TMenuItem;
    mi_info_popup: TPopupMenu;
    pm_type: TPopupMenu;
    ProgressBar1: TProgressBar;
    Rescanmemory1: TMenuItem;
    SaveDialog1: TSaveDialog;
    OpenDialog1: TOpenDialog;
    save_dialog2: TSaveDialog;
    sd_sqlite: TSaveDialog;
    SQLite3: TSQLite3Connection;
    SQLQuery: TSQLQuery;
    SQLTransaction: TSQLTransaction;
    Timer2: TTimer;
    lv_results: TListView;
    PopupMenu1: TPopupMenu;
    Resyncmodulelist1: TMenuItem;
    cbType: TComboBox;
    tv_info: TTreeView;
    procedure btn_stop_rescan_loop_click(Sender: TObject);
    procedure btn_connect_click(Sender: TObject);
    procedure btn_increase_thread_count_click(Sender: TObject);
    procedure btn_decrease_thread_count_click(Sender: TObject);
    procedure cb_priority_change(Sender: TObject);
    procedure cb_test_crappy_connection_change(Sender: TObject);
    procedure cb_non_responsive_change(Sender: TObject);
    procedure cb_type_drop_down(Sender: TObject);

    procedure FormDestroy(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_results_column_click(Sender: TObject; Column: TListColumn);
    procedure lv_results_resize(Sender: TObject);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_disconnect_click(Sender: TObject);
    procedure mi_force_disconnect_click(Sender: TObject);
    procedure mi_export_tosqlite_click(Sender: TObject);
    procedure mi_import_fromsqlite_click(Sender: TObject);
    procedure mi_create_ps_nnode_click(Sender: TObject);
    procedure mi_info_popup_popup(Sender: TObject);
    procedure mi_merge_pointerscan_results_click(Sender: TObject);
    procedure mi_resume_click(Sender: TObject);
    procedure mi_set_work_folder_click(Sender: TObject);
    procedure mi_join_distributed_rescan_click(Sender: TObject);
    procedure mi_join_distributed_scan_click(Sender: TObject);
    procedure method3_fastspeedandaveragememoryusage1_click(Sender: TObject);
    procedure timer2_timer(Sender: TObject);
    procedure open1_click(Sender: TObject);
    procedure rescanmemory1_click(Sender: TObject);
    procedure btn_stop_scan_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure new1_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure lv_results_data(Sender: TObject; Item: TListItem);
    procedure resyncmodulelist1_click(Sender: TObject);
    procedure lv_results_dbl_click(Sender: TObject);
    procedure cbTypeChange(Sender: TObject);
  private
    loaded_form_position: boolean;
    start: tdatetime;

    rescan: trescanpointers;
    rescanpointerform: tfrm_rescan_pointer;

    infonodes: record
      statistics: record
        node: TTreenode;
        stats: record
          total_time_scanning: TTreenode;

          local_paths_evaluated: TTreenode;
          local_paths_per_second: TTreenode;

          total_paths_evaluated: TTreenode;
          total_paths_per_second: TTreenode;

          pointers_in_map: TTreenode;
          path_queue: TTreenode;
          results_found: TTreenode;
          time_spent_writing: TTreenode;
          minpath: TTreenode;
          maxpath: TTreenode;
          end;

        end;

      localworkers: record
        node: TTreenode;
        workernodes: array of record
          node: TTreenode;
          end;
        end;

      network: record
        node: TTreenode;

        parent: TTreenode;
        parentnodes: record
          last_update_sent: TTreenode;
          end;

        connectingto: TTreenode;
        connecting_to_nodes: array of record
          Data: TTreenode;
          end;
        connected_to: TTreenode;
        connected_to_nodes: array of record
          node: TTreenode;
          Data: record
            disconnectreason: TTreenode;
            trusted: TTreenode;
            totalthreadcount: TTreenode;
            results_found: TTreenode;
            pathqueuesize: TTreenode;
            totalpathquesize: TTreenode;
            total_paths_evaluated: TTreenode;
            pathspersecond: TTreenode;
            lastupdate: TTreenode;
            end;

          end;
        end;
      end;

    procedure m_staticscanner_done(var message: tmessage); message staticscanner_done;
    procedure rescandone(var message: tmessage); message rescan_done;
    procedure openscanner(var message: tmessage); message open_scanner;
    procedure pointerscan_start(Sender: TObject);
    procedure doneui;
    procedure resyncloadedmodulelist;
    procedure open_pointerfile(filename: widestring);
    procedure stopscan(savestate: boolean);
    procedure pointerscan_done(Sender: TObject; hasError: boolean; errorstring: string);
  public
    Staticscanner: t_pointerscan_controller;

    Pointerscanresults: t_pointerscanresult_reader;

    SkipNextScanSettings: boolean;
  end;

implementation

uses PointerscannerSettingsFrm, {$ifdef windows}frmMemoryAllocHandlerUnit,frmSortPointerlistUnit, {$endif}
  LuaHandler, lauxlib, lua, {$ifdef windows}frmPointerscanConnectDialogUnit,
  frmpointerrescanconnectdialogunit, frmMergePointerscanResultSettingsUnit,  {$endif}
  ProcessHandlerUnit, {$ifdef windows}frmResumePointerscanUnit,{$endif} PointerscanConnector,
  {$ifdef windows}frmSetupPSNNodeUnit,{$endif} PointerscanNetworkStructures, parsers, byteinterpreter,
  CustomTypeHandler, ceregistry, vartypestrings, mainunit2;

resourcestring
  rs_error_during_scan = 'Error during scan';
  rs_generating_pointermap = 'Generating pointermap...';
  rs_is_not_a_valid4_byte_value = '%s is not a valid 4 byte value';
  rs_is_not_a_valid_floating_point_value = '%s is not a valid floating point value';
  rs_is_not_a_valid_double_value = '%s is not a valid double value';
  rs_address_specifiers_found_in_the_whole_process =
    'Address specifiers found in ' + 'the whole process';
  rs_pointer_paths_found = 'Pointer paths found';
  rs_threads = 'Threads';
  rs_evaluated = 'Evaluated';
  rs_time = 'Time';
  rs_thread = 'Thread';
  rs_current_level = 'Current Level';
  rs_looking_for = 'Looking for';
  rs_sleeping = 'Sleeping';
  rs_active = 'Active';
  rs_writing_to_disk = 'Writing to disk';
  rs_base_address = 'Base Address';
  rs_offset = 'Offset';
  rs_points_to = 'Points to';
  rs_pointercount = 'Pointer paths';
  rs_only_the_first1000000_entries_will_be_displayed =
    'Only the first 1000000 ' +
    'entries will be displayed. Rescan will still work with all results.  (' +
    'This is normal for a pointerscan, you MUST do a few rescans)';
  rs_pointer_scan = 'Pointer scan';
  rs_pointerscan_result = 'pointerscan result';

  rs_terminating = 'Terminating';
  rs_saving_and_terminating = 'Saving...';
  rs_stop = 'Stop';

  rs_outofdiskspace_clean_up_the_disk_or_stop =
    'OUT OF DISKSPACE! Clean up the disk ' + 'or stop';
  rs_ps_do_you_wish_to_resume_the_current_pointerscan_ata_later_time =
    'Do you wish to resume the current pointerscan at a later time?';
  rs_ps_generating_pointermap = 'Generating pointermap';
  rs_ps_export_to_database = 'Export to database';
  rs_ps_export_to_database_bigger_size_or_not =
    'Do you want "result" table with indexes and keys? It will take up additional disk space.';
  rs_ps_export_to_database_bigger_size_or_not_resultid =
    'Do you want resultid column filled? It will take up additional disk space.';
  rs_ps_givea_name_for_these_results = 'Give a name for these results';
  rs_ps_exporting = 'Exporting...';
  rs_ps_this_database_doesnt_contain_any_pointer_files =
    'This database does not contain any pointer files';
  rs_ps_invalid_database = 'Invalid database';
  rs_ps_there_is_alreadya_pointer_file_with_thsi_name_presentin_this_database =
    'There is already a pointerfile with this name present in this database. Replace it''s content with this one ?';
  rs_ps_export_aborted = 'Export aborted';
  rs_ps_importing = 'Importing...';
  rs_ps_importing_sort_or_not =
    'Do you wish to sort pointerlist by level, then module, then offsets?';
  rs_ps_importing_sort_method = 'Do you wish to use offsets sum for sorting?';
  rs_ps_statistics = 'Statistics';
  rs_ps_unique_pointervalues_in_target = 'Unique pointervalues in target:';
  rs_ps_scan_duration = 'Scan duration: ';
  rs_ps_paths_evaluated = 'Paths evaluated: ';
  rs_ps_paths_seconds = 'Paths / seconds: (%.0n / s)';
  rs_ps_total_paths_evaluater = 'Total paths evaluated: ';
  rs_ps_total_paths_seconds = 'Total paths / seconds: (%.0n / s)';
  rs_ps_static_queue_size = 'Static queue size: ';
  rs_ps_dynamicqueu_size = ' Dynamic queue size:';
  rs_ps_results_found = 'Results found: ';
  rs_ps_time_spent_writing = 'Time spent writing: ';
  rs_ps_lowest_known_path = 'Lowest known path:';
  rs_ps_threads = 'Threads';
  rs_ps_network = 'Network';
  rs_ps_connecting_to = 'Connecting to:';
  rs_ps_trusted = ' (Trusted)';
  rs_ps_parent = 'Parent: ';
  rs_ps_downloading_scan_data = 'Downloading scandata: %.1f%% (%dKB/%dKB : %d KB/sec)';
  rs_ps_last_update = 'Last update: ';
  rs_ps_seconds_ago = ' seconds ago';
  rs_ps_parent_disconnected_waiting_for_reconnect =
    'Parent: <disconnected> (Waiting for reconnect)';
  rs_ps_parent_none = 'Parent: <none>';
  rs_ps_children = 'Children:';
  rs_ps_disconnected = ' (Disconnected)';
  rs_ps_queued = ' (Queued: ';
  rs_ps_active = ' (Active)';
  rs_ps_idle = ' (Idle)';
  rs_ps_uploading_scandata = ' (Uploading scandata: %.1f%% (%dKB/%dKB : %d KB/sec)';
  rs_ps_downloading_and_handling_results = ' (Downloading and handling results)';
  rs_ps_trusted2 = 'Trusted: ';
  rs_ps_threadcount = 'Threadcount: ';
  rs_ps_queuesize = 'Queuesize: ';
  rs_ps_total_queuesize = 'Total Queuesize: ';
  rs_ps_pscangui_update_timer_error = 'pscangui update timer error: ';
  rs_psr_escanning = 'Rescanning';
  rs_ps_find_by_address_part1 = 'Find by address requires an address. "';
  rs_ps_find_by_address_part2 = '" is not a valid address';
  rs_are_you_sure_you_wish_you_force_a_disconnect =
    'Are you sure you wish you force a disconnect. The current paths will be lost';
  rs_ce_injected_pointerscan = 'CE Injected Pointerscan';

{$ifdef benchmarkps}

{$endif}

procedure TFrmpointerscanner.doneui;
begin
  progressbar1.position := 0;
  pnl_progress.Visible := False;

  pnl_data.Visible := False;
  open1.Enabled := True;
  new1.Enabled := True;
  rescanmemory1.Enabled := True;

  if (staticscanner <> nil) and (staticscanner.generate_pointermap_only) then
    new1.Click;

  if (staticscanner <> nil) and (staticscanner.filename <> '') then
    open_pointerfile(staticscanner.filename);

  if rescan <> nil then
  begin
    open_pointerfile(rescan.filename);
    FreeAndNil(rescan);
  end;

end;

procedure Tfrmpointerscanner.pointerscan_done(Sender: TObject; hasError: boolean;
  errorstring: string);
begin
  postmessage(Handle, staticscanner_done, 0, 0);
end;

procedure Tfrmpointerscanner.m_staticscanner_done(var message: tmessage);
begin
  if staticscanner = nil then exit;

  {$ifdef windows}
  if staticscanner.use_heap_data then
    frm_memory_alloc_handler.memrec_cs.leave;
  {$endif}

  if staticscanner.haserror then
    messagedlg(rs_error_during_scan + ': ' + staticscanner.errorString, mtError, [mbOK], 0);

  doneui;

  if SkipNextScanSettings then Close;
end;

procedure Tfrmpointerscanner.mi_join_distributed_scan_click(Sender: TObject);
begin

end;

procedure Tfrmpointerscanner.mi_resume_click(Sender: TObject);
{$ifdef windows}
var
  f: tfrm_resume_pointerscan;
  filename: string;

var
  threadcount: integer;

  config: Tfilestream;
  maxlevel: integer;
  structsize: integer;
  total_paths_evaluated: qword;
  compressedptr: boolean;
  unalligned: boolean;
  staticonly: boolean;
  no_loop: boolean;
  must_start_with_base: boolean;
  limit_to_max_offsets_per_node:boolean;
  only_one_static_in_path:boolean;
  instantrescan:boolean;
  must_end_with_specific_offset:boolean;
  max_offsets_per_node: integer;
  basestart: qword;
  base_stop: qword;

  mustendwithoffsetlist: array of dword;
  instantrescanentries: array of record
    filename: string;
    address: qword;
  end;

  i: integer;

  pb: TProgressbar;
  lb: TLabel;
{$endif}
begin
  {$ifdef windows}

  if (pointerscanresults<>nil) and Pointerscanresults.CanResume then
  begin
    filename:=Pointerscanresults.filename;

    try
      config:=TFileStream.Create(filename+'.resume.config', fmOpenRead or fmShareDenyNone);
    except
      exit;
    end;

    maxlevel:=config.ReadDWord;
    structsize:=config.ReadDWord;
    total_paths_evaluated:=config.ReadQWord;
    compressedptr:=config.ReadByte=1;
    unalligned:=config.ReadByte=1;
    staticonly:=config.ReadByte=1;
    no_loop:=config.ReadByte=1;
    must_start_with_base:=config.ReadByte=1;
    limit_to_max_offsets_per_node:=config.ReadByte=1;
    only_one_static_in_path:=config.ReadByte=1;
    instantrescan:=config.ReadByte=1;
    must_end_with_specific_offset:=config.ReadByte=1;

    max_offsets_per_node:=config.ReadDWord;
    basestart:=config.ReadQWord;
    base_stop:=config.ReadQWord;

    setlength(mustendwithoffsetlist, config.ReadDWord);
    config.ReadBuffer(mustendwithoffsetlist[0], sizeof(dword)*length(mustendwithoffsetlist));

    setlength(instantrescanentries, config.readdword);
    for i:=0 to length(instantrescanentries)-1 do
    begin
      instantrescanentries[i].filename:=config.ReadAnsiString;
      instantrescanentries[i].address:=config.ReadQWord;
    end;

    config.free;

    f:=tfrm_resume_pointerscan.create(self);

    if f.instantrescanfiles<>nil then
      for i:=0 to length(instantrescanentries)-1 do
        f.instantrescanfiles.AddObject(instantrescanentries[i].filename, tobject(instantrescanentries[i].address));

    new1.Click;
    if f.showmodal=mrOK then
    begin
      threadcount:=f.threadcount;

      for i:=0 to f.instantrescanfiles.Count-1 do
        instantrescanentries[i].filename:=f.instantrescanfiles[i];

      staticscanner:=t_pointerscan_controller.Create(true);

      btn_stop_scan.enabled:=true;
      btn_stop_scan.Caption:=rs_stop;

      pnl_data.Visible:=false;
      open1.Enabled:=false;
      new1.enabled:=false;
      rescanmemory1.Enabled:=false;

      cbType.Visible:=false;
      lv_results.Visible:=false;

      if lbl_progressbar1.Height>progressbar1.Height then
        ProgressBar1.Height:=lbl_progressbar1.height;

      lbl_progressbar1.Top:=progressbar1.Top+(progressbar1.height div 2)-(lbl_progressbar1.Height div 2);

      pnl_progress.Visible:=true;

      try
        staticscanner.initializer:=true;
        staticscanner.OnStartScan:=pointerscan_start;
        staticscanner.on_scan_done:=pointerscan_done;
        staticscanner.threadcount:=threadcount;
        staticscanner.resumescan:=true;
        staticscanner.maxlevel:=maxlevel;
        staticscanner.sz:=structsize;
        staticscanner.compressedptr:=compressedptr;
        staticscanner.unalligned:=unalligned;
        staticscanner.staticonly:=staticonly;
        staticscanner.no_loop:=no_loop;
        staticscanner.must_start_with_base:=must_start_with_base;
        staticscanner.limit_to_max_offsets_per_node:=limit_to_max_offsets_per_node;
        staticscanner.only_one_static_in_path:=only_one_static_in_path;
        staticscanner.instantrescan:=true;
        staticscanner.must_end_with_specific_offset:=true;
        staticscanner.max_offsets_per_node:=max_offsets_per_node;
        staticscanner.BaseStart:=basestart;
        staticscanner.BaseStart:=base_stop;
        setlength(staticscanner.mustendwithoffsetlist, length(mustendwithoffsetlist));
        for i:=0 to length(mustendwithoffsetlist)-1 do
          staticscanner.mustendwithoffsetlist[i]:=mustendwithoffsetlist[i];

        setlength(staticscanner.instantrescanfiles, length(instantrescanentries));
        for i:=0 to length(staticscanner.instantrescanfiles)-1 do
        begin
          staticscanner.instantrescanfiles[i].address:=instantrescanentries[i].address;
          staticscanner.instantrescanfiles[i].filename:=instantrescanentries[i].filename;
          staticscanner.instantrescanfiles[i].plist:=nil;

          pb:=TProgressBar.Create(self);
          pb.parent:=pnl_progress_bar;
          pb.position:=0;
          pb.Max:=100;

          if i=0 then
            pb.top:=ProgressBar1.Top+progressbar1.height
          else
            pb.Top:=staticscanner.instantrescanfiles[i-1].progressbar.Top+staticscanner.instantrescanfiles[i-1].progressbar.Height;

          pb.left:=ProgressBar1.left;
          pb.width:=ProgressBar1.width;
          pb.height:=Progressbar1.Height;
          pb.Anchors:=ProgressBar1.Anchors;

          lb:=TLabel.create(self);
          lb.caption:=extractfilename(instantrescanentries[i].filename);
          lb.Parent:=pnl_progress_name;
          lb.top:=pb.Top+(pb.Height div 2)-(lb.height div 2);
          lb.hint:=ansitoutf8(instantrescanentries[i].filename);
          lb.showhint:=true;

          staticscanner.instantrescanfiles[i].progressbar:=pb;
          staticscanner.instantrescanfiles[i].progresslabel:=lb;

          pnl_progress.ClientHeight:=pb.Top+pb.height+1;
          if pnl_progress_name.clientwidth<lb.width then
            pnl_progress_name.ClientWidth:=lb.width+10;

        end;

        staticscanner.use_loaded_pointermap:=true;
        staticscanner.loaded_pointermap_filename:=filename+'.resume.scandata';

        staticscanner.progressbar:=ProgressBar1;
        staticscanner.filename:=filename;

        staticscanner.Start;

        pnl_data.Visible:=true;

        method3_fastspeedandaveragememoryusage1.Enabled:=false;

      except
        on e: exception do
        begin
          staticscanner.Free;
          staticscanner:=nil;
          MessageDlg(e.message, mtError, [mbok], 0);
        end;
      end;

    end;
  end
  else
    mi_resume.Visible:=false;
  {$endif}
end;

procedure Tfrmpointerscanner.method3_fastspeedandaveragememoryusage1_click(Sender: TObject);
var
  i: integer;
  floataccuracy: integer;
  float_settings: TFormatSettings;
  filename: string;
  pb: TProgressBar;
  lb: TLabel;

  pfn: string;

  al: TStringList;
  skip_next_scan_settings_was_true: boolean;
begin
  skip_next_scan_settings_was_true := SkipNextScanSettings;

  float_settings := DefaultFormatSettings;

  start := now;
  if frmpointerscannersettings = nil then
    frmpointerscannersettings := tfrm_pointer_scanner_settings.Create(application);

  if frmpointerscannersettings.Visible then exit;

  if skip_next_scan_settings_was_true or (frmpointerscannersettings.Showmodal = mrOk) then
  begin
    new1.click;

    if frmpointerscannersettings.rb_generate_pointermap.Checked then
    begin
      if not save_dialog2.Execute then
      begin
        if SkipNextScanSettings then Close;
        exit;
      end;
      filename := save_dialog2.filename;
    end
    else
    begin
      if not savedialog1.Execute then exit;
      filename := savedialog1.filename;
    end;

    btn_stop_scan.Enabled := True;
    btn_stop_scan.Caption := rs_stop;

    pnl_data.Visible := False;
    open1.Enabled := False;
    new1.Enabled := False;
    rescanmemory1.Enabled := False;

    cbType.Visible := False;
    lv_results.Visible := False;

    staticscanner := t_pointerscan_controller.Create(True);

    pnl_progress.Visible := True;

    try
      staticscanner.OnStartScan := pointerscan_start;
      staticscanner.on_scan_done := pointerscan_done;

      staticscanner.allow_incoming_children :=
        frmpointerscannersettings.cb_allow_runtime_workers.Checked;
      staticscanner.listenport := frmpointerscannersettings.distributedport;
      staticscanner.childpassword := frmpointerscannersettings.edt_distributed_password.Text;

      staticscanner.initializer := True;
      staticscanner.filename := utf8toansi(fileName);
      staticscanner.generate_pointermap_only :=
        frmpointerscannersettings.rb_generate_pointermap.Checked;
      if staticscanner.generate_pointermap_only then
      begin
        al := TStringList.Create;
        MainForm.addresslist.get_address_list(al);
        al.SaveToFile(filename + '.addresslist');
        al.Free;
      end;

      staticscanner.negative_offsets := frmpointerscannersettings.cb_negative_offsets.Checked;
      staticscanner.compressedptr :=
        frmpointerscannersettings.cb_compressed_pointerscan_file.Checked;

      staticscanner.no_read_only := frmpointerscannersettings.cb_no_read_only.Checked;
      staticscanner.must_be_class_pointers :=
        frmpointerscannersettings.cb_class_pointers_only.Checked;
      staticscanner.accept_non_module_classes :=
        frmpointerscannersettings.cb_accept_non_module_vtable.Checked;

      staticscanner.use_stacks := frmpointerscannersettings.cb_static_stacks.Checked;
      staticscanner.stacks_as_static_only := frmPointerscannersettings.cb_stack_only.Checked;
      staticscanner.thread_stacks := frmPointerscannersettings.thread_stacks;
      staticscanner.stacksize := frmPointerscannersettings.stacksize;

      staticscanner.use_loaded_pointermap :=
        frmpointerscannersettings.cb_use_loaded_pointermap.Checked;
      staticscanner.loaded_pointermap_filename :=
        frmpointerscannersettings.od_load_pointermap.FileName;

      if staticscanner.use_loaded_pointermap then
        lbl_progressbar1.Caption := extractfilename(staticscanner.loaded_pointermap_filename)
      else
        lbl_progressbar1.Caption := rs_ps_generating_pointermap;

      if frmpointerscannersettings.cb_limit_scan_to_region_file.Checked then
        staticscanner.region_filename := frmpointerscannersettings.od_load_region_file.FileName
      else
        staticscanner.region_filename := '';

      staticscanner.startaddress := frmpointerscannersettings.start;
      staticscanner.stop_address := frmpointerscannersettings.Stop;

      staticscanner.unalligned := not frmpointerscannersettings.cb_alligned.Checked;
      staticscanner.staticonly := frmpointerscannersettings.cb_static_only.Checked;
      staticscanner.no_loop := frmpointerscannersettings.cb_no_loop.Checked;
      staticscanner.limit_to_max_offsets_per_node :=
        frmpointerscannersettings.cb_max_offsets_per_node.Checked;
      staticscanner.max_offsets_per_node := frmpointerscannersettings.max_offsets_per_node;

      staticscanner.include_system_modules :=
        frmpointerscannersettings.cb_include_system_modules.Checked;

      staticscanner.automatic := True;

      staticscanner.automaticaddress := frmpointerscannersettings.automaticaddress;
      staticscanner.sz := frmpointerscannersettings.structsize;
      staticscanner.maxlevel := frmpointerscannersettings.maxlevel - 1;

      staticscanner.progressbar_label := lbl_progressbar1;
      staticscanner.progressbar := progressbar1;
      staticscanner.threadcount := frmpointerscannersettings.threadcount;
      staticscanner.scannerpriority := frmpointerscannersettings.scannerpriority;

      staticscanner.must_start_with_base :=
        frmpointerscannersettings.cb_must_start_with_base.Checked;
      staticscanner.BaseStart := frmpointerscannersettings.baseStart;
      staticscanner.base_stop := frmpointerscannersettings.base_stop;

      staticscanner.must_end_with_specific_offset :=
        frmpointerscannersettings.cb_must_end_with_specific_offset.Checked;
      if staticscanner.must_end_with_specific_offset then
      begin
        setlength(staticscanner.mustendwithoffsetlist, frmpointerscannersettings.offsetlist.Count);
        for i := 0 to frmpointerscannersettings.offsetlist.Count - 1 do
          staticscanner.mustendwithoffsetlist[i] :=
            t_offset_entry(frmpointerscannersettings.offsetlist[i]).offset;

        staticscanner.must_end_with_specific_offset_max_deviation :=
          frmpointerscannersettings.max_offset_deviation;
      end;

      staticscanner.instantrescan :=
        frmpointerscannersettings.cb_compare_to_other_pointermaps.Checked;
      setlength(staticscanner.instantrescanfiles, 0);

      if staticscanner.instantrescan then
      begin
        for i := 0 to frmpointerscannersettings.pdatafilelist.Count - 1 do
        begin
          pfn := Utf8ToAnsi(frmpointerscannersettings.pdatafilelist.filenames[i]);
          if pfn <> '' then
          begin
            setlength(staticscanner.instantrescanfiles, length(staticscanner.instantrescanfiles) + 1);
            staticscanner.instantrescanfiles[length(staticscanner.instantrescanfiles) -
              1].filename := pfn;
            staticscanner.instantrescanfiles[length(staticscanner.instantrescanfiles) - 1].address :=
              frmpointerscannersettings.pdatafilelist.addresses[i];
            staticscanner.instantrescanfiles[length(staticscanner.instantrescanfiles) -
              1].plist := nil;

            pb := TProgressBar.Create(self);
            pb.parent := pnl_progress_bar;
            pb.position := 0;
            pb.Max := 100;

            if i = 0 then
              pb.top := ProgressBar1.Top + progressbar1.Height
            else
              pb.Top := staticscanner.instantrescanfiles[length(
                staticscanner.instantrescanfiles) - 2].progressbar.Top +
                staticscanner.instantrescanfiles[length(staticscanner.instantrescanfiles) - 2].progressbar.Height;

            pb.left := ProgressBar1.left;
            pb.Width := ProgressBar1.Width;
            pb.Anchors := ProgressBar1.Anchors;

            lb := TLabel.Create(self);
            lb.Caption := extractfilename(pfn);
            lb.Parent := pnl_progress_name;
            lb.top := pb.Top + (pb.Height div 2) - (lb.Height div 2);
            lb.hint := pfn;
            lb.showhint := True;

            staticscanner.instantrescanfiles[length(staticscanner.instantrescanfiles) -
              1].progressbar := pb;
            staticscanner.instantrescanfiles[length(staticscanner.instantrescanfiles) -
              1].progresslabel := lb;

            pnl_progress.ClientHeight := pb.Top + pb.Height + 1;
            if pnl_progress_name.clientwidth < lb.Width then
              pnl_progress_name.ClientWidth := lb.Width + 10;
          end;
        end;

        if length(staticscanner.instantrescanfiles) = 0 then
          staticscanner.instantrescan := False;
      end
      else
        pnl_progress.ClientHeight := ProgressBar1.Top + progressbar1.Height + 1;

      staticscanner.only_one_static_in_path := frmpointerscannersettings.cb_only_one_static.Checked;

      staticscanner.scan_paged_memory_only :=
        frmpointerscannersettings.cb_scan_resident_memory.Checked;

      staticscanner.use_heap_data := frmpointerscannersettings.cb_use_heap_data.Checked;
      staticscanner.use_only_heap_data := frmpointerscannersettings.cb_heap_only.Checked;

      {$ifdef windows}
      if staticscanner.use_heap_data then
        frm_memory_alloc_handler.memrec_cs.enter;
      {$endif}

      staticscanner.find_value_instead_of_address := frmpointerscannersettings.rb_find_value.Checked;
      if staticscanner.find_value_instead_of_address then
      begin

        floataccuracy := pos(float_settings.DecimalSeparator,
          frmpointerscannersettings.cb_address.Text);
        if floataccuracy > 0 then
          floataccuracy := length(frmpointerscannersettings.cb_address.Text) - floataccuracy;

        case frmpointerscannersettings.cb_value_type.ItemIndex of
          0:
          begin
            staticscanner.valuetype := vt_dword;
            val(frmpointerscannersettings.cb_address.Text, staticscanner.valuescandword, i);
            if i > 0 then raise Exception.Create(Format(rs_is_not_a_valid4_byte_value,
                [frmpointerscannersettings.cb_address.Text]));
          end;

          1:
          begin
            staticscanner.valuetype := vt_single;
            val(frmpointerscannersettings.cb_address.Text, staticscanner.valuescansingle, i);
            if i > 0 then raise Exception.Create(Format(rs_is_not_a_valid_floating_point_value,
                [frmpointerscannersettings.cb_address.Text]));
            staticscanner.valuescansingleMax := staticscanner.valuescansingle +
              (1 / (power(10, floataccuracy)));
          end;

          2:
          begin
            staticscanner.valuetype := vt_double;
            val(frmpointerscannersettings.cb_address.Text, staticscanner.valuescandouble, i);
            if i > 0 then raise Exception.Create(Format(rs_is_not_a_valid_double_value,
                [frmpointerscannersettings.cb_address.Text]));
            staticscanner.valuescandoubleMax := staticscanner.valuescandouble +
              (1 / (power(10, floataccuracy)));
          end;
        end;
      end;

      progressbar1.Max := staticscanner.stop_address - staticscanner.startaddress;

      open1.Enabled := False;
      staticscanner.start;

      pnl_data.Visible := True;

      method3_fastspeedandaveragememoryusage1.Enabled := False;

      if frmpointerscannersettings.cb_connect_to_node.Checked then
      begin
        for i := 0 to frmpointerscannersettings.iplist.Count - 1 do
        begin
          if frmpointerscannersettings.iplist[i].host <> '' then
            staticscanner.become_parent_of_node(frmpointerscannersettings.iplist[i].host,
              StrToInt(frmpointerscannersettings.iplist[i].port), frmpointerscannersettings.iplist[i].password,
              frmpointerscannersettings.iplist[i].stable);
        end;
      end;
    except
      on e: Exception do
      begin
        staticscanner.Free;
        staticscanner := nil;
        MessageDlg(e.message, mtError, [mbOK], 0);
      end;
    end;

  end;
end;

procedure Tfrmpointerscanner.lv_results_resize(Sender: TObject);
var
  i, l: integer;
begin
  if lv_results.Columns.Count > 0 then
  begin
    l := 0;
    for i := 0 to lv_results.columns.Count - 2 do
      Inc(l, lv_results.Columns[i].Width);

    l := lv_results.ClientWidth - l;
    l := max(120, l);
    lv_results.Columns[lv_results.columns.Count - 1].Width := l;
  end;
end;

procedure Tfrmpointerscanner.MenuItem1Click(Sender: TObject);
var
  i: integer;
  s: TStringList;
begin
  if pointerscanresults <> nil then
  begin
    s := TStringList.Create;
    for i := 0 to pointerscanresults.modulelistCount - 1 do
      s.add(inttohex(pointerscanresults.modulebase[i], 8) + ' = ' + pointerscanresults.modulename[i]);

    ShowMessage(s.Text);
    s.Free;
  end;

end;

procedure Tfrmpointerscanner.mi_disconnect_click(Sender: TObject);
var
  childid: integer;
begin
  if (tv_info.Selected <> nil) and (tv_info.Selected.Data <> nil) then
  begin
    childid := ptruint(tv_info.Selected.Data);

    if Staticscanner <> nil then
      Staticscanner.disconnect_child(childid, False);

    mi_force_disconnect.Enabled := True;
  end;
end;

procedure Tfrmpointerscanner.mi_force_disconnect_click(Sender: TObject);
var
  childid: integer;
begin

  if MessageDlg(rs_are_you_sure_you_wish_you_force_a_disconnect, mtWarning,
    [mbYes, mbNo], 0, mbNo) <> mrYes then exit;

  if (tv_info.Selected <> nil) and (tv_info.Selected.Data <> nil) then
  begin
    childid := ptruint(tv_info.Selected.Data);

    if Staticscanner <> nil then
      Staticscanner.disconnect_child(childid, True);
  end;

end;

procedure Tfrmpointerscanner.mi_export_tosqlite_click(Sender: TObject);
var
  filename: string;
  r: TModalResult;
  Name: string;
  maxlevel: string;
  compressedptr, unalligned, max_bit_count_module_index, max_bit_count_module_offset,
  max_bit_count_level, max_bit_count_offset: string;
  did_base_range_scan, base_scan_range: string;

  tablenames: TStringList;
  fieldnames: TStringList;

  offsetlist, offsetvalues: string;
  ptrid: string;
  i: integer;
  j: qword;
  resultidcolumnsave: boolean;

  p: p_pointerscan_result;
  s: string;

  pb: TProgressbar;
  pbl: TLabel;

  oldpb: string;
begin
  if (Pointerscanresults <> nil) and (sd_sqlite.Execute) then
  begin
    oldpb := lbl_progressbar1.Caption;

    filename := utf8toansi(sd_sqlite.FileName);
    Name := extractfilename(pointerscanresults.filename);

    if not InputQuery(rs_ps_export_to_database, rs_ps_givea_name_for_these_results, Name) then exit;

    SQLite3.DatabaseName := filename;
    sqlite3.Connected := True;

    SQLTransaction.active := True;

    try
      tablenames := TStringList.Create;
      sqlite3.GetTableNames(tablenames, False);

      if tablenames.IndexOf('pointerfiles') = -1 then
      begin
        sqlite3.ExecuteDirect('CREATE TABLE pointerfiles (' +
          '`ptrid`	INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,' +
          '`name`	char(256) NOT NULL,' + '`maxlevel`	INTEGER,' +
          '`compressedptr`	INTEGER,' + '`unalligned`	INTEGER,' +
          '`MaxBitCountModuleIndex`	INTEGER,' +
          '`MaxBitCountModuleOffset`	INTEGER,' +
          '`MaxBitCountLevel`	INTEGER,' +
          '`MaxBitCountOffset`	INTEGER,' +
          '`DidBaseRangeScan`	INTEGER,' +
          '`BaseScanRange`	INTEGER);');

        sqlite3.ExecuteDirect('CREATE UNIQUE INDEX "id_idx" ON pointerfiles( "ptrid");');
      end;

      if tablenames.IndexOf('pointerfiles_endwithoffsetlist') = -1 then
      begin
        sqlite3.ExecuteDirect('CREATE TABLE pointerfiles_endwithoffsetlist (' +
          '  `ptrid`	INTEGER NOT NULL,' +
          '  `offsetnr`	INTEGER NOT NULL,' +
          '  `offsetvalue`	INTEGER NOT NULL,' +
          '  PRIMARY KEY(ptrid,offsetnr)' + ');');

        sqlite3.ExecuteDirect(
          'CREATE INDEX "ptrid_idx" ON pointerfiles_endwithoffsetlist( "ptrid");');
      end;

      if tablenames.IndexOf('modules') = -1 then
      begin
        sqlite3.ExecuteDirect(
          'create table modules(ptrid integer not null, moduleid integer not null, name char(256) not null, primary key (ptrid, moduleid));');
        sqlite3.ExecuteDirect(
          'CREATE UNIQUE INDEX "ptr_mod_id_idx" ON "modules"( ptrid, moduleid);');
      end;

      if tablenames.IndexOf('results') = -1 then
      begin

        offsetlist := '';
        for i := 1 to pointerscanresults.offset_count do
          offsetlist := offsetlist + ', offset' + IntToStr(i) + ' integer';

        if messagedlg(rs_ps_export_to_database_bigger_size_or_not, mtConfirmation,
          [mbYes, mbNo], 0) = mrYes then
        begin
          sqlite3.ExecuteDirect(
            'create table results(ptrid integer not null, resultid integer, offsetcount integer, moduleid integer, moduleoffset bigint '
            +
            offsetlist + ', primary key (ptrid, resultid));');
          sqlite3.ExecuteDirect('CREATE INDEX "ptr_res_id_idx" ON "results"( ptrid, resultid);');
          sqlite3.ExecuteDirect(
            'CREATE INDEX "modid_modoff_idx" ON "results"( moduleid, moduleoffset);');
        end
        else
          sqlite3.ExecuteDirect(
            'create table results(ptrid integer not null, resultid integer, offsetcount integer, moduleid integer, moduleoffset bigint '
            +
            offsetlist + ');');
      end
      else
      begin

        fieldnames := TStringList.Create;
        sqlite3.GetFieldNames('results', fieldnames);

        for i := 1 to pointerscanresults.offset_count do
          if fieldnames.indexof('offset' + IntToStr(i)) = -1 then
            sqlite3.ExecuteDirect('ALTER TABLE results ADD COLUMN offset' + IntToStr(i) + ' integer');

        fieldnames.Free;
      end;

      tablenames.Free;

      SQLQuery.SQL.Text := 'Select ptrid from pointerfiles where name="' + Name + '"';
      SQLQuery.Active := True;

      if SQLQuery.RecordCount > 0 then
      begin
        ptrid := SQLQuery.FieldByName('ptrid').Text;
        if MessageDlg(rs_ps_export_to_database,
          rs_ps_there_is_alreadya_pointer_file_with_thsi_name_presentin_this_database,
          mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        begin
          ShowMessage(rs_ps_export_aborted);
          exit;
        end;

        cursor := crHourGlass;
        sqlite3.ExecuteDirect('delete from results where ptrid=' + ptrid);
        sqlite3.ExecuteDirect('delete from modules where ptrid=' + ptrid);
        sqlite3.ExecuteDirect('delete from pointerfiles where ptrid=' + ptrid);
        sqlite3.ExecuteDirect('delete from pointerfiles_endwithoffsetlist where ptrid=' + ptrid);
        cursor := crDefault;
      end;
      SQLQuery.Active := False;

      cursor := crHourGlass;

      lbl_progressbar1.Caption := rs_ps_exporting;
      progressbar1.position := 0;
      progressbar1.max := 100;
      if lbl_progressbar1.Height > progressbar1.Height then
        ProgressBar1.Height := lbl_progressbar1.Height;

      lbl_progressbar1.Top := progressbar1.Top + (progressbar1.Height div 2) -
        (lbl_progressbar1.Height div 2);
      pnl_progress.Visible := True;

      Update;

      maxlevel := IntToStr(pointerscanresults.offset_count);
      compressedptr := IntToStr(ifthen(Pointerscanresults.compressedptr, 1, 0));
      if Pointerscanresults.compressedptr then
      begin
        unalligned := IntToStr(ifthen(Pointerscanresults.aligned, 0, 1));
        max_bit_count_module_index := IntToStr(Pointerscanresults.max_bit_count_module_index);
        max_bit_count_module_offset := IntToStr(Pointerscanresults.max_bit_count_module_offset);
        max_bit_count_level := IntToStr(Pointerscanresults.max_bit_count_level);
        max_bit_count_offset := IntToStr(Pointerscanresults.max_bit_count_offset);
      end
      else
      begin
        unalligned := 'NULL';
        max_bit_count_module_index := 'NULL';
        max_bit_count_module_offset := 'NULL';
        max_bit_count_level := 'NULL';
        max_bit_count_offset := 'NULL';
      end;

      did_base_range_scan := IntToStr(ifthen(Pointerscanresults.did_base_range_scan, 1, 0));
      if Pointerscanresults.did_base_range_scan then
        base_scan_range := IntToStr(Pointerscanresults.base_scan_range)
      else
        base_scan_range := 'NULL';

      s := 'INSERT INTO pointerfiles (name, maxlevel, compressedptr, unalligned, MaxBitCountModuleIndex, MaxBitCountModuleOffset, MaxBitCountLevel, MaxBitCountOffset, DidBaseRangeScan, BaseScanRange) values ("' + Name + '", ' + maxlevel + ',' + compressedptr + ',' + unalligned + ',' + max_bit_count_module_index + ',' + max_bit_count_module_offset + ',' + max_bit_count_level + ',' + max_bit_count_offset + ',' + did_base_range_scan + ',' + base_scan_range + ')';
      sqlite3.ExecuteDirect(s);

      SQLQuery.SQL.Text := 'Select max(ptrid) as max from pointerfiles';
      SQLQuery.Active := True;
      ptrid := SQLQuery.FieldByName('max').AsString;
      SQLQuery.active := False;

      for i := 0 to Pointerscanresults.EndsWithOffsetListCount - 1 do
      begin
        s := 'INSERT INTO pointerfiles_endwithoffsetlist (ptrid, offsetnr, offsetvalue) values ("' +
          ptrid + '", ' + IntToStr(i) + ',' + IntToStr(Pointerscanresults.EndsWithOffsetList[i]) + ')';
        sqlite3.ExecuteDirect(s);
      end;

      for i := 0 to Pointerscanresults.modulelistCount - 1 do
        sqlite3.ExecuteDirect('INSERT INTO modules(ptrid, moduleid, name) values (' +
          ptrid + ',' + IntToStr(i) + ',"' + Pointerscanresults.getModulename(i) + '")');

      resultidcolumnsave := True;
      if messagedlg(rs_ps_export_to_database_bigger_size_or_not_resultid,
        mtConfirmation, [mbYes, mbNo], 0) = mrNo then resultidcolumnsave := False;

      j := 0;
      while j <= Pointerscanresults.Count - 1 do
      begin
        offsetlist := '';
        offsetvalues := '';
        p := Pointerscanresults.getPointer(j);

        for i := 1 to p.offset_count - Pointerscanresults.EndsWithOffsetListCount do
        begin
          offsetlist := offsetlist + ',offset' + IntToStr(i);
          offsetvalues := offsetvalues + ',' + IntToStr(
            p.offsets[i - 1 + Pointerscanresults.EndsWithOffsetListCount]);
        end;

        if resultidcolumnsave then
          s := 'INSERT INTO results(ptrid, resultid, offsetcount, moduleid, moduleoffset' +
            offsetlist + ') values (' + ptrid + ',' + IntToStr(j) + ',' + IntToStr(p.offset_count) +
            ',' + IntToStr(p.modulenr) + ',' + IntToStr(p.moduleoffset) + offsetvalues + ')'
        else
          s := 'INSERT INTO results(ptrid, offsetcount, moduleid, moduleoffset' +
            offsetlist + ') values (' + ptrid + ',' + IntToStr(p.offset_count) + ',' + IntToStr(
            p.modulenr) + ',' + IntToStr(p.moduleoffset) + offsetvalues + ')';

        sqlite3.ExecuteDirect(s);

        if j mod 50 = 0 then
        begin
          progressbar1.position := ceil(j / Pointerscanresults.Count * 100);
          application.ProcessMessages;
        end;
        Inc(j);
      end;
      progressbar1.position := 100;
      progressbar1.update;

      SQLTransaction.Commit;
      SQLTransaction.Active := False;

    finally
      sqlite3.Connected := False;

      cursor := crDefault;

      lbl_progressbar1.Caption := oldpb;
      pnl_progress.Visible := False;

      beep;
    end;
  end;
end;

procedure Tfrmpointerscanner.mi_import_fromsqlite_click(Sender: TObject);
var
  l: TStringList;
  f: tfrm_selection_list;
  Name, filename, offsetlist: string;

  query2: TSQLQuery;

  ptrfile: tfilestream;
  resultptrfile: Tfilestream;

  ptrid: string;
  i: integer;
  compressed: boolean;
  alligned: boolean;
  max_bit_count_module_index: dword;
  max_bit_count_module_offset: dword;
  max_bit_count_level: dword;
  max_bit_count_offset: dword;

  mask_module_index: dword;
  mask_level: dword;
  mask_offset: dword;

  maxlevel: integer;

  mustendwithoffsetlistlength: integer;

  compressed_entry: pbytearray;
  compressed_entry_size: integer;
  bit: integer;
  bd8, bm8: dword;

  totalcount: qword;
  importedcount: qword;

  oldpb: string;
begin
  if (od_sqlite.Execute) then
  begin
    filename := utf8toansi(od_sqlite.FileName);

    SQLite3.DatabaseName := filename;
    sqlite3.Connected := True;

    SQLQuery.SQL.Text := 'select name from pointerfiles';
    SQLQuery.Active := True;
    if SQLQuery.RecordCount > 0 then
    begin
      l := TStringList.Create;
      while not SQLQuery.EOF do
      begin
        l.add(SQLQuery.FieldByName('Name').Text);
        SQLQuery.Next;
      end;

    end;
    SQLQuery.Active := False;

    if l.Count = 0 then
    begin
      MessageDlg(rs_ps_this_database_doesnt_contain_any_pointer_files, mtError, [mbOK], 0);
      exit;
    end;

    f := tfrm_selection_list.Create(self, l);
    try
      if f.showmodal = mrOk then
        Name := f.selected
      else
        exit;
    finally
      f.Free;
      l.Free;
    end;

    savedialog1.FileName := Name;
    if not savedialog1.Execute then exit;

    filename := utf8toansi(savedialog1.filename);

    ptrfile := nil;
    query2 := nil;

    SQLQuery.SQL.Text := 'select * from pointerfiles where name="' + Name + '"';
    SQLQuery.Active := True;
    try
      if (SQLQuery.RecordCount = 0) or (SQLQuery.RecordCount > 1) then
        raise Exception.Create(rs_ps_invalid_database);

      query2 := TSQLQuery.Create(self);
      query2.DataBase := SQLite3;

      ptrfile := TFileStream.Create(filename, fmCreate);
      ptrfile.writeByte($ce);
      ptrfile.writeByte(pointerscanfileversion);

      ptrid := SQLQuery.FieldByName('ptrid').Text;

      try

        query2.sql.Text := 'Select count(*) as count from modules where ptrid=' + ptrid;
        query2.Active := True;
        ptrfile.WriteDWord(query2.FieldByName('count').AsInteger);
        query2.active := False;

        query2.sql.Text := 'Select * from modules where ptrid=' + ptrid + ' order by moduleid asc';
        query2.active := True;

        i := 0;
        while not query2.EOF do
        begin
          if query2.FieldByName('moduleid').AsInteger = i then
          begin
            Name := query2.FieldByName('name').AsString;

            ptrfile.WriteAnsiString(Name);
            ptrfile.WriteQWord(0);

            query2.Next;
          end
          else
          begin

            ptrfile.WriteAnsiString('Bogus');
            ptrfile.WriteQword(0);
          end;
          Inc(i);
        end;
      finally
        query2.active := False;
      end;

      maxlevel := SQLQuery.FieldByName('maxlevel').AsInteger;
      ptrfile.WriteDword(maxlevel);
      if SQLQuery.FieldByName('compressedptr').AsInteger = 1 then
      begin
        compressed := True;
        alligned := SQLQuery.FieldByName('unalligned').AsInteger = 0;
        max_bit_count_module_index := SQLQuery.FieldByName('MaxBitCountModuleIndex').AsInteger;
        max_bit_count_module_offset := SQLQuery.FieldByName('MaxBitCountModuleOffset').AsInteger;
        max_bit_count_level := SQLQuery.FieldByName('MaxBitCountLevel').AsInteger;
        max_bit_count_offset := SQLQuery.FieldByName('MaxBitCountOffset').AsInteger;

        ptrfile.WriteByte(1);
        ptrfile.writeByte(ifthen(alligned, 1, 0));
        ptrfile.writeByte(max_bit_count_module_index);
        ptrfile.writeByte(max_bit_count_module_offset);
        ptrfile.writeByte(max_bit_count_level);
        ptrfile.writeByte(max_bit_count_offset);

        query2.sql.Text := 'select count(*) as count from pointerfiles_endwithoffsetlist where ptrid='
          + ptrid;
        query2.active := True;

        mustendwithoffsetlistlength := query2.FieldByName('count').AsInteger;
        ptrfile.writebyte(mustendwithoffsetlistlength);
        query2.active := False;

        query2.sql.Text := 'select * from pointerfiles_endwithoffsetlist where ptrid=' + ptrid;
        query2.active := True;
        while not query2.EOF do
        begin
          ptrfile.WriteDWord(query2.FieldByName('offsetvalue').AsInteger);
          query2.Next;
        end;
        query2.active := False;
      end
      else
      begin
        compressed := False;
        ptrfile.WriteByte(0);
      end;

      l := TStringList.Create;
      sqlite3.GetFieldNames('pointerfiles', l);
      if (l.indexof('DidBaseRangeScan') <> -1) and
        (SQLQuery.FieldByName('DidBaseRangeScan').AsInteger = 1) then
      begin
        ptrfile.WriteByte(1);
        ptrfile.WriteQWord(SQLQuery.FieldByName('BaseScanRange').AsLargeInt);
      end
      else
        ptrfile.WriteByte(0);
      l.Free;

    finally
      if ptrfile <> nil then
        FreeAndNil(ptrfile);

      SQLQuery.Active := False;

      if query2 <> nil then
      begin
        query2.active := False;
        FreeAndNil(query2);
      end;
    end;

    oldpb := lbl_progressbar1.Caption;
    lbl_progressbar1.Caption := rs_ps_importing;
    progressbar1.position := 0;
    progressbar1.max := 100;

    if lbl_progressbar1.Height > progressbar1.Height then
      ProgressBar1.Height := lbl_progressbar1.Height;

    lbl_progressbar1.Top := progressbar1.Top + (progressbar1.Height div 2) -
      (lbl_progressbar1.Height div 2);

    pnl_progress.Visible := True;

    Update;

    compressed_entry := nil;
    resultptrfile := nil;

    importedcount := 0;

    sqlquery.sql.Text := 'select count(*) as count from results where ptrid=' + ptrid;
    SQLQuery.Active := True;
    totalcount := SQLQuery.FieldByName('count').AsInteger;
    sqlquery.Active := False;

    offsetlist := '';

    if messagedlg(rs_ps_importing_sort_or_not, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      if messagedlg(rs_ps_importing_sort_method, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      begin
        for i := maxlevel downto 1 do offsetlist := offsetlist + '+ coalesce(offset' + IntToStr(i) + ',0)';
        sqlquery.sql.Text := 'select *,(0' + offsetlist + ') as suma from results where ptrid=' +
          ptrid + ' order by offsetcount, suma, moduleid';
      end
      else
      begin
        for i := maxlevel downto 1 do offsetlist := offsetlist + ', offset' + IntToStr(i);
        sqlquery.sql.Text := 'select * from results where ptrid=' + ptrid +
          ' order by offsetcount, moduleid' + offsetlist;
      end
    else
      sqlquery.sql.Text := 'select * from results where ptrid=' + ptrid;

    SQLQuery.active := True;
    try
      resultptrfile := tfilestream.Create(filename + '.results.0', fmcreate);

      if compressed then
      begin
        compressed_entry_size := max_bit_count_module_offset + max_bit_count_module_index +
          max_bit_count_level + max_bit_count_offset * (maxlevel - mustendwithoffsetlistlength);
        compressed_entry_size := (compressed_entry_size + 7) div 8;

        getmem(compressed_entry, compressed_entry_size + 4);

        mask_module_index := 0;
        for i := 1 to max_bit_count_module_index do
          mask_module_index := (mask_module_index shl 1) or 1;

        mask_level := 0;
        for i := 1 to max_bit_count_level do
          mask_level := (mask_level shl 1) or 1;

        mask_offset := 0;
        for i := 1 to max_bit_count_offset do
          mask_offset := (mask_offset shl 1) or 1;

      end;

      while not SQLQuery.EOF do
      begin
        if compressed then
        begin
          ;

          bit := 0;

          pqword(compressed_entry)^ := sqlquery.FieldByName('moduleoffset').AsLargeInt;
          bit := bit + max_bit_count_module_offset;

          bd8 := bit shr 3;
          pdword(@compressed_entry[bd8])^ := sqlquery.FieldByName('moduleid').AsInteger;
          bit := bit + max_bit_count_module_index;

          bd8 := bit shr 3;
          bm8 := bit and $7;

          pdword(@compressed_entry[bd8])^ := pdword(@compressed_entry[bd8])^ and
            (not (mask_level shl bm8)) or ((sqlquery.FieldByName('offsetcount').AsInteger -
            mustendwithoffsetlistlength) shl bm8);
          bit := bit + max_bit_count_level;

          for i := 1 to sqlquery.FieldByName('offsetcount').AsInteger - mustendwithoffsetlistlength do
          begin
            bd8 := bit shr 3;
            bm8 := bit and $7;

            if alligned then
              pdword(@compressed_entry[bd8])^ := pdword(@compressed_entry[bd8])^
                and (not (mask_offset shl bm8)) or
                ((sqlquery.FieldByName('offset' + IntToStr(i)).AsInteger shr 2) shl bm8)
            else
              pdword(@compressed_entry[bd8])^ := pdword(@compressed_entry[bd8])^
                and (not (mask_offset shl bm8)) or
                ((sqlquery.FieldByName('offset' + IntToStr(i)).AsInteger) shl bm8);

            bit := bit + max_bit_count_offset;
          end;

          resultptrfile.WriteBuffer(compressed_entry^, compressed_entry_size);

        end
        else
        begin
          resultptrfile.WriteDWord(sqlquery.FieldByName('moduleid').AsInteger);
          resultptrfile.WriteQWord(sqlquery.FieldByName('moduleoffset').AsLargeInt);
          resultptrfile.WriteDWord(sqlquery.FieldByName('offsetcount').AsInteger);
          for i := 1 to maxlevel do
            resultptrfile.WriteDWord(sqlquery.FieldByName('offset' + IntToStr(i)).AsInteger);
        end;

        SQLQuery.Next;
        Inc(importedcount);

        if importedcount mod 25 = 0 then
        begin
          progressbar1.Position := ceil(importedcount / totalcount * 100);
          application.ProcessMessages;
        end;
      end;
    finally

      pnl_progress.Visible := False;
      lbl_progressbar1.Caption := oldpb;

      SQLQuery.active := False;
      if resultptrfile <> nil then
        FreeAndNil(resultptrfile);

      if compressed_entry <> nil then
        freememandnil(compressed_entry);
    end;

    open_pointerfile(filename);

  end;

end;

procedure Tfrmpointerscanner.mi_create_ps_nnode_click(Sender: TObject);
{$ifdef windows}
var f: tfrm_setup_psn_node;
{$endif}
begin
  {$ifdef windows}
  f:=tfrm_setup_psn_node.Create(self);
  if f.showmodal=mrok then
  begin
    if staticscanner<>nil then
      freeandnil(staticscanner);

    cbType.Visible:=false;
    lv_results.Visible:=false;

    staticscanner:=t_pointerscan_controller.create(true);

    staticscanner.OnStartScan:=pointerscan_start;
    staticscanner.on_scan_done:=pointerscan_done;

    staticscanner.initializer:=false;
    staticscanner.threadcount:=f.threadcount;
    staticscanner.priority:=f.priority;
    staticscanner.publicname:=f.edt_publicname.text;
    staticscanner.listenport:=f.listenport;

    staticscanner.allow_incoming_parent:=f.cb_allow_parents.checked;
    staticscanner.allow_incoming_children:=f.cb_allow_children.checked;
    staticscanner.parentpassword:=f.edt_parent_password.text;
    staticscanner.childpassword:=f.edt_child_password.text;
    staticscanner.auto_trust_incoming_children:=f.cb_auto_trust_children.checked;

    staticscanner.max_results_to_find:=f.max_results_to_find;
    staticscanner.max_time_to_scan:=f.max_time_to_scan;

    if f.cb_connect_to_other_node.checked then
    begin
      if f.rb_connect_as_parent.checked then
        staticscanner.become_parent_of_node(f.edt_connect_ip.text, f.connectport, f.edt_connect_password.text)
      else
        staticscanner.become_child_of_node(f.edt_connect_ip.text, f.connectport, f.edt_connect_password.text);
    end;

    staticscanner.allow_temp_files:=f.cb_allow_temp_files.checked;

    staticscanner.Start;

    pnl_data.Visible:=true;
    timer2.enabled:=true;
  end;

  f.free;
  {$endif}
end;

procedure Tfrmpointerscanner.mi_info_popup_popup(Sender: TObject);
begin
  mi_disconnect.Visible := (tv_info.Selected <> nil) and (tv_info.Selected.Data <> nil);
  mi_force_disconnect.Visible := (tv_info.Selected <> nil) and (tv_info.Selected.Data <> nil);
end;

procedure Tfrmpointerscanner.mi_merge_pointerscan_results_click(Sender: TObject);
begin

end;

procedure Tfrmpointerscanner.mi_set_work_folder_click(Sender: TObject);
begin

end;

procedure Tfrmpointerscanner.FormDestroy(Sender: TObject);
var
  reg: Tregistry;
begin
  SaveFormPosition(self);

  reg := tregistry.Create;
  if reg.OpenKey('\Software\' + strDebloatEngine + '\Pointerscan', True) then
  begin
    reg.writeInteger('Display Type', cbtype.ItemIndex);
    reg.writeBool('Display Signed', mi_signed.Checked);
    reg.writeBool('Display Hexadecimal', mi_hexadecimal.Checked);
  end;
  reg.Free;
end;

procedure Tfrmpointerscanner.btn_stop_rescan_loop_click(Sender: TObject);
begin
  btn_stop_rescan_loop.Visible := False;
  rescanpointerform.cb_repeat.Checked := False;
end;

procedure Tfrmpointerscanner.btn_connect_click(Sender: TObject);
begin
  if staticscanner <> nil then
    staticscanner.become_parent_of_node(edt_ip.Text, StrToInt(edtPort.Text),
      edt_password.Text, cb_trusted.Checked);
end;

procedure Tfrmpointerscanner.btn_increase_thread_count_click(Sender: TObject);
begin
  if staticscanner <> nil then
  begin
    staticscanner.add_worker_thread;
    Inc(staticscanner.threadcount);
  end;
end;

procedure Tfrmpointerscanner.btn_decrease_thread_count_click(Sender: TObject);
begin
  if staticscanner <> nil then
  begin
    staticscanner.remove_worker_thread;
    if staticscanner.threadcount > 0 then
      Dec(staticscanner.threadcount);
  end;
end;

procedure Tfrmpointerscanner.cb_priority_change(Sender: TObject);
var
  scannerpriority: TThreadPriority;
begin
  if staticscanner <> nil then
  begin
    case cb_priority.ItemIndex of
      0: scannerpriority := tpIdle;
      1: scannerpriority := tpLowest;
      2: scannerpriority := tpLower;
      3: scannerpriority := tpNormal;
      4: scannerpriority := tpHigher;
      5: scannerpriority := tpHighest;
      6: scannerpriority := tpTimeCritical;
      else
        scannerpriority := tpNormal;
    end;

    staticscanner.change_worker_priority(scannerpriority);
  end;
end;

procedure Tfrmpointerscanner.cb_test_crappy_connection_change(Sender: TObject);
begin
  debug_connectionfailure := cb_test_crappy_connection.Checked;
end;

procedure Tfrmpointerscanner.cb_non_responsive_change(Sender: TObject);
begin
  debug_nonresponsiveconnection := cb_non_responsive.Checked;
end;

procedure Tfrmpointerscanner.cb_type_drop_down(Sender: TObject);
var
  i: integer;
begin

  while cbtype.Items.Count > 8 do
  begin
    cbtype.Items.Delete(8);
  end;

  for i := 0 to custom_types.Count - 1 do
    cbtype.Items.AddObject(t_custom_type(custom_types[i]).Name, custom_types[i]);

  cbtype.DropDownCount := max(12, cbtype.Items.Count);
end;

procedure Tfrmpointerscanner.FormResize(Sender: TObject);
begin
  btn_stop_rescan_loop.Left := (clientwidth div 2) - (btn_stop_rescan_loop.Width div 2);
end;

procedure Tfrmpointerscanner.FormShow(Sender: TObject);
var
  i: integer;
begin
  btn_increase_thread_count.autosize := False;
  btn_decrease_thread_count.autosize := False;

  i := max(btn_increase_thread_count.Width, btn_decrease_thread_count.Width);
  i := max(i, pnl_control.ClientWidth - 2);
  btn_increase_thread_count.Width := i;
  btn_decrease_thread_count.Width := i;

  if not loaded_form_position then
  begin
    Width := MainForm.Width;
    Height := mainform.Height;

    loaded_form_position := True;
  end;
end;

procedure Tfrmpointerscanner.lv_results_column_click(Sender: TObject; Column: TListColumn);

{$ifdef windows}
var
  c: integer;
  frm_sort_pointerlist: tfrm_sort_pointerlist;
  tempname: string;

  oldname: string;
  oldlist: Tstringlist;
  tempfilelist: tstringlist;

  newname: string;
  i: integer;
  s: string;
{$endif}
begin

  {$ifdef windows}
  c:=column.index;
  if c=lv_results.ColumnCount-1 then exit;
  if Pointerscanresults.count<=1 then exit;

  frm_sort_pointerlist:=tfrm_sort_pointerlist.Create(self);
  oldname:=Pointerscanresults.filename;
  oldlist:=tstringlist.create;
  tempfilelist:=tstringlist.create;
  Pointerscanresults.getFileList(oldlist);

  if frm_sort_pointerlist.dowork(column.index, oldname , tempname, tempfilelist) then
  begin

    new1.Click;

    for i:=0 to oldlist.Count-1 do
    begin
      s:=oldlist[i];
      DeleteFile(s);
    end;

    for i:=0 to tempfilelist.count-1 do
    begin
      newname:=StringReplace(tempfilelist[i], tempname, oldname+'.results',[]);
      DeleteFile(newname);

      RenameFile(tempfilelist[i], newname);
    end;

    open_pointerfile(oldname);
  end;

  oldlist.free;

  frm_sort_pointerlist.free;
  {$endif}
end;

procedure Tfrmpointerscanner.timer2_timer(Sender: TObject);
var
  i, j: integer;
  s: string;

  tn, tn2: TTreenode;

  x: qword;
  tpe: qword;

  tpf: qword;

  total_time_writing: qword;
  totalTime: qword;

  percentage_spent_writing: single;

  connectinglist: t_connect_entry_array;
  connectionlist: t_connection_entry_array;
  parentdata: t_public_parent_data;

  info: TStringList;

  statistics: record
    total_time_scanning: qword;
    total_paths_evaluated: QWord;
    total_paths_per_second: double;
    local_paths_evaluated: Qword;
    local_paths_per_second: double;
    pointers_in_map: qword;
    pathqueuesize: integer;
    pathqueueoverflow: dword;
    results_found: qword;
    time_spent_writing: qword;
    percentage_time_spent_writing: single;
    minpath, maxpath: t_dyn_dword_array;
    minpaths, maxpaths: string;

    shownetwork: boolean;
    end;

  scanners: array of record
    status: string;
    end;

  sl: TStringList;
begin
  if lv_results.Visible then
  begin
    lv_results.Update;
    lv_results.repaint;
  end;

  try

    zeromemory(@statistics, sizeof(statistics));

    statistics.total_time_scanning := 0;
    statistics.local_paths_evaluated := 0;
    statistics.local_paths_per_second := 0;

    if staticscanner <> nil then
    begin
      statistics.shownetwork := staticscanner.has_network_responsibility;

      if staticscanner.starttime > 0 then
        statistics.total_time_scanning := GetTickCount64 - staticscanner.starttime;

      statistics.total_paths_evaluated := staticscanner.total_paths_evaluated;
      statistics.local_paths_evaluated := staticscanner.local_paths_evaluated;

      if statistics.total_time_scanning > 0 then
      begin
        statistics.total_paths_per_second :=
          (statistics.total_paths_evaluated / statistics.total_time_scanning) * 1000;
        statistics.local_paths_per_second :=
          (statistics.local_paths_evaluated / statistics.total_time_scanning) * 1000;
      end;

      statistics.pointers_in_map := staticscanner.get_pointerlist_handler_count;
      statistics.pathqueuesize := staticscanner.pathqueuelength;
      statistics.pathqueueoverflow := length(staticscanner.overflowqueue);
      statistics.results_found := staticscanner.get_total_results_found;
      statistics.time_spent_writing :=
        ceil((staticscanner.get_total_time_writing / 1000) / staticscanner.threadcount);
      statistics.percentage_time_spent_writing :=
        (statistics.time_spent_writing / (statistics.total_time_scanning / 1000)) * 100;

      staticscanner.get_min_and_max_path(statistics.minpath, statistics.maxpath);
      statistics.minpaths := '';
      for i := 0 to length(statistics.minpath) - 1 do
      begin
        statistics.minpaths := statistics.minpaths + inttohex(statistics.minpath[i], 1);
        if i < length(statistics.minpath) - 1 then
          statistics.minpaths := statistics.minpaths + ' - ';
      end;

      statistics.maxpaths := '';
      for i := 0 to length(statistics.maxpath) - 1 do
      begin
        statistics.maxpaths := statistics.maxpaths + inttohex(statistics.maxpath[i], 1);
        if i < length(statistics.maxpath) - 1 then
          statistics.maxpaths := statistics.maxpaths + ' - ';
      end;

      sl := TStringList.Create;
      staticscanner.get_thread_statuses(sl);
      setlength(scanners, sl.Count);
      for i := 0 to sl.Count - 1 do
        scanners[i].status := sl[i];

      sl.Free;
    end;

    with infonodes.statistics.stats do
    begin

      if infonodes.statistics.node = nil then
      begin

        infonodes.statistics.node := tv_info.Items.Add(nil, rs_ps_statistics);

        pointers_in_map := tv_info.Items.AddChild(infonodes.statistics.node, '');
        total_time_scanning := tv_info.Items.AddChild(infonodes.statistics.node, '');

        local_paths_evaluated := tv_info.Items.AddChild(infonodes.statistics.node, '');
        local_paths_per_second := tv_info.Items.AddChild(infonodes.statistics.node, '');

        total_paths_evaluated := tv_info.Items.AddChild(infonodes.statistics.node, '');
        total_paths_per_second := tv_info.Items.AddChild(infonodes.statistics.node, '');

        path_queue := tv_info.Items.AddChild(infonodes.statistics.node, '');
        results_found := tv_info.Items.AddChild(infonodes.statistics.node, '');
        time_spent_writing := tv_info.Items.AddChild(infonodes.statistics.node, '');

        minpath := tv_info.Items.AddChild(infonodes.statistics.node, '');

        infonodes.statistics.node.Expand(True);
      end;

      pointers_in_map.Text := rs_ps_unique_pointervalues_in_target + IntToStr(
        statistics.pointers_in_map);
      total_time_scanning.Text := rs_ps_scan_duration + TimeToStr(
        TimeStampToDateTime(MSecsToTimeStamp(statistics.total_time_scanning)));
      local_paths_evaluated.Text := rs_ps_paths_evaluated + IntToStr(statistics.local_paths_evaluated);
      local_paths_per_second.Text :=
        format(rs_ps_paths_seconds, [statistics.local_paths_per_second]);

      total_paths_evaluated.Text :=
        rs_ps_total_paths_evaluater + IntToStr(statistics.total_paths_evaluated);
      total_paths_per_second.Text :=
        format(rs_ps_total_paths_seconds, [statistics.total_paths_per_second]);

      path_queue.Text := rs_ps_static_queue_size + IntToStr(statistics.pathqueuesize) +
        rs_ps_dynamicqueu_size + IntToStr(statistics.pathqueueoverflow);
      results_found.Text := rs_ps_results_found + IntToStr(statistics.results_found);
      time_spent_writing.Text := rs_ps_time_spent_writing + IntToStr(
        statistics.time_spent_writing) + format(' (%.2f %%)', [statistics.percentage_time_spent_writing]);

      minpath.Text := rs_ps_lowest_known_path + statistics.minpaths;

      total_paths_evaluated.Visible := statistics.shownetwork;
      total_paths_per_second.Visible := statistics.shownetwork;
    end;

    if infonodes.localworkers.node = nil then
      infonodes.localworkers.node := tv_info.Items.Add(nil, rs_ps_threads);

    for i := length(infonodes.localworkers.workernodes) - 1 downto length(scanners) do
      if infonodes.localworkers.workernodes[i].node <> nil then
        infonodes.localworkers.workernodes[i].node.Free;

    setlength(infonodes.localworkers.workernodes, length(scanners));

    for i := 0 to length(infonodes.localworkers.workernodes) - 1 do
    begin
      if infonodes.localworkers.workernodes[i].node = nil then
        infonodes.localworkers.workernodes[i].node :=
          tv_info.Items.AddChild(infonodes.localworkers.node, '');

      infonodes.localworkers.workernodes[i].node.Text := scanners[i].status;
    end;

    if staticscanner <> nil then
    begin

      if staticscanner.has_network_responsibility then
      begin

        if infonodes.network.node = nil then
          infonodes.network.node := tv_info.Items.Add(nil, rs_ps_network);

        staticscanner.get_connecting_list(connectinglist);

        for i := length(infonodes.network.connecting_to_nodes) - 1 downto length(connectinglist) do
          infonodes.network.connecting_to_nodes[i].Data.Free;

        setlength(infonodes.network.connecting_to_nodes, length(connectinglist));

        if infonodes.network.connectingto = nil then
          infonodes.network.connectingto :=
            tv_info.Items.AddChild(infonodes.network.node, rs_ps_connecting_to);

        for i := 0 to length(connectinglist) - 1 do
        begin
          if infonodes.network.connecting_to_nodes[i].Data = nil then
            infonodes.network.connecting_to_nodes[i].Data :=
              tv_info.Items.AddChild(infonodes.network.connectingto, '');

          s := connectinglist[i].ip + ':' + IntToStr(connectinglist[i].port);
          if not connectinglist[i].becomeparent then
            s := s + BoolToStr(connectinglist[i].trusted, rs_ps_trusted, '');

          infonodes.network.connecting_to_nodes[i].Data.Text := s;
        end;

        staticscanner.getConnectionList(connectionlist);

        for i := length(infonodes.network.connected_to_nodes) - 1 downto length(connectionlist) do
          infonodes.network.connected_to_nodes[i].node.Free;

        setlength(infonodes.network.connected_to_nodes, length(connectionlist));

        if not Staticscanner.initializer then
        begin
          staticscanner.get_parent_data(parentdata);

          if infonodes.network.parent = nil then
            infonodes.network.parent := tv_info.Items.AddChild(infonodes.network.node, rs_ps_parent);

          if parentdata.connected then
          begin
            infonodes.network.parent.Text :=
              rs_ps_parent + parentdata.Name + '(' + parentdata.ip + ':' + IntToStr(parentdata.port) + ')';

            if infonodes.network.parentnodes.last_update_sent = nil then
              infonodes.network.parentnodes.last_update_sent :=
                tv_info.Items.AddChild(infonodes.network.parent, '');

            if staticscanner.downloadingscandata then
            begin
              infonodes.network.parentnodes.last_update_sent.Text :=
                format(rs_ps_downloading_scan_data,
                [staticscanner.downloadingscandata_received / staticscanner.downloadingscandata_total * 100,
                staticscanner.downloadingscandata_received div 1024, staticscanner.downloadingscandata_total div
                1024, ceil(((staticscanner.downloadingscandata_received / 1024) /
                ((GetTickCount64 - staticscanner.downloadingscandata_starttime) / 1000)))]);
            end
            else
            begin
              infonodes.network.parentnodes.last_update_sent.Text :=
                rs_ps_last_update + IntToStr((GetTickCount64 - parentdata.last_update_sent) div
                1000) + rs_ps_seconds_ago;
            end;

          end
          else
          begin

            if parentdata.waitingforreconnect then
              infonodes.network.parent.Text := rs_ps_parent_disconnected_waiting_for_reconnect
            else
              infonodes.network.parent.Text := rs_ps_parent_none;

            if infonodes.network.parentnodes.last_update_sent <> nil then
              FreeAndNil(infonodes.network.parentnodes.last_update_sent);
          end;
        end;

        if infonodes.network.connected_to = nil then
          infonodes.network.connected_to :=
            tv_info.Items.AddChild(infonodes.network.node, rs_ps_children);

        for i := 0 to length(connectionlist) - 1 do
        begin
          if infonodes.network.connected_to_nodes[i].node = nil then
          begin
            infonodes.network.connected_to_nodes[i].node :=
              tv_info.Items.AddChild(infonodes.network.connected_to, s);
            tn := infonodes.network.connected_to_nodes[i].node;

            with infonodes.network.connected_to_nodes[i].Data do
            begin
              disconnectreason := tv_info.items.AddChild(tn, '');
              trusted := tv_info.Items.AddChild(tn, '');
              totalthreadcount := tv_info.Items.AddChild(tn, '');
              results_found := tv_info.Items.AddChild(tn, '');
              pathqueuesize := tv_info.Items.AddChild(tn, '');
              totalpathquesize := tv_info.Items.AddChild(tn, '');
              total_paths_evaluated := tv_info.Items.AddChild(tn, '');
              lastUpdate := tv_info.Items.AddChild(tn, '');

            end;
          end;

          s := connectionlist[i].ip + ':' + IntToStr(connectionlist[i].port);
          if connectionlist[i].disconnected then
            s := s + rs_ps_disconnected
          else
          if connectionlist[i].queued then
            s := s + rs_ps_queued + IntToStr(connectionlist[i].queuepos) + '/' + IntToStr(
              connectionlist[i].queuesize) + ')'
          else
          begin
            if not connectionlist[i].isidle then
              s := s + rs_ps_active
            else
              s := s + rs_ps_idle;

            if connectionlist[i].uploadingscandata then
              s := s + format(rs_ps_uploading_scandata,
                [connectionlist[i].scan_data_sent / connectionlist[i].scan_data_total_size * 100,
                connectionlist[i].scan_data_sent div 1024, connectionlist[i].scan_data_total_size div
                1024, ceil(((connectionlist[i].scan_data_sent / 1024) /
                ((GetTickCount64 - connectionlist[i].scan_data_start_time) / 1000)))]);

            if connectionlist[i].downloading_resuls then
              s := s + rs_ps_downloading_and_handling_results;
          end;

          infonodes.network.connected_to_nodes[i].node.Text := s;
          infonodes.network.connected_to_nodes[i].node.Data :=
            pointer(ptruint(connectionlist[i].childid));

          with infonodes.network.connected_to_nodes[i].Data do
          begin
            disconnectreason.Visible := connectionlist[i].disconnected;
            disconnectreason.Text := connectionlist[i].lasterror;

            trusted.Text := rs_ps_trusted2 + BoolToStr(connectionlist[i].trustedconnection,
              'True', 'False');
            totalthreadcount.Text :=
              rs_ps_threadcount + IntToStr(connectionlist[i].potentialthreadcount) + ' (' + IntToStr(
              connectionlist[i].actualthreadcount) + ')';
            results_found.Text := rs_ps_results_found + IntToStr(connectionlist[i].results_found);
            pathqueuesize.Text := rs_ps_queuesize + IntToStr(connectionlist[i].pathquesize);
            totalpathquesize.Text :=
              rs_ps_total_queuesize + IntToStr(connectionlist[i].totalpathqueuesize);
            total_paths_evaluated.Text :=
              rs_ps_paths_evaluated + IntToStr(connectionlist[i].paths_evaluated);
            lastupdate.Text := rs_ps_last_update + IntToStr(
              (GetTickCount64 - connectionlist[i].last_update_received) div 1000);

          end;
        end;

      end;

    end;

  except

    on e: Exception do
    begin
      OutputDebugString(rs_ps_pscangui_update_timer_error + e.message);
    end;
  end;

end;

procedure Tfrmpointerscanner.open_pointerfile(filename: widestring);
var
  i: integer;

  col_baseaddress: TListColumn;
  col_pointsto: TListColumn;
  col_offsets: array of TListColumn;
begin
  new1.Click;

  Pointerscanresults := t_pointerscanresult_reader.Create(filename);

  lv_results.Items.BeginUpdate;
  lv_results.Columns.BeginUpdate;
  lv_results.Items.Count := 0;
  lv_results.Columns.Clear;

  col_baseaddress := lv_results.Columns.Add;
  col_baseaddress.Caption := rs_base_address;
  col_baseaddress.Width := 150;
  col_baseaddress.MinWidth := 20;

  setlength(col_offsets, Pointerscanresults.offset_count);
  for i := 0 to Pointerscanresults.offset_count - 1 do
  begin
    col_offsets[i] := lv_results.Columns.Add;
    col_offsets[i].Caption := rs_offset + ' ' + IntToStr(i);
    col_offsets[i].Width := 80;
    col_offsets[i].MinWidth := 10;
  end;

  col_pointsto := lv_results.Columns.Add;
  col_pointsto.Caption := rs_points_to + ':';
  col_pointsto.Width := 120;
  col_pointsto.MinWidth := 10;
  col_pointsto.AutoSize := True;

  panel1.Caption := rs_pointercount + ':' + IntToStr(Pointerscanresults.Count);

  if (Pointerscanresults.Count > 1000000) then
  begin
    lv_results.Items.Count := 1000000;

  end
  else
    lv_results.Items.Count := Pointerscanresults.Count;

  lv_results.Align := alClient;
  lv_results.Visible := True;

  lv_results.Columns.EndUpdate;
  lv_results.Items.EndUpdate;

  cbtype.top := 0;
  cbtype.Height := panel1.ClientHeight;
  cbtype.Visible := True;

  Rescanmemory1.Enabled := True;
  new1.Enabled := True;

  Caption := rs_pointer_scan + ' : ' + extractfilename(filename);

  mi_resume.Visible := Pointerscanresults.CanResume;
  mi_resume.Enabled := Pointerscanresults.CanResume;
end;

procedure Tfrmpointerscanner.open1_click(Sender: TObject);
begin
  if opendialog1.Execute then
    open_pointerfile(UTF8ToString(Opendialog1.filename));
end;

function t_rescan_worker.is_match_to_value(p: pointer): boolean;
begin
  case valuetype of
    vt_dword: Result := pdword(p)^ = valuescandword;
    vt_single: Result := (psingle(p)^ >= valuescansingle) and (psingle(p)^ <= valuescansinglemax);
    vt_double: Result := (pdouble(p)^ >= valuescandouble) and (pdouble(p)^ <= valuescandoublemax);
    else
      Result := False;
  end;
end;

procedure t_rescan_worker.flush_results;
begin
  tempfile.WriteBuffer(tempbuffer.Memory^, tempbuffer.Position);
  tempbuffer.Seek(0, sofrombeginning);
end;

destructor t_rescan_worker.Destroy;
begin
  if Pointerscanresults <> nil then
    Pointerscanresults.Free;

  inherited Destroy;
end;

procedure t_rescan_worker.Execute;
var
  current_entry: qword;
  i, j, k: integer;

  baseaddress, address, address2, tempaddress: ptrUint;
  pi: TPageInfo;
  x: dword;
  valid: boolean;
  range_and_start_offsets_end_offsets_valid: boolean;

  tempvalue: pointer;
  Value: pointer;

  p: p_pointerscan_result;
  pointersize: integer;

  L: Plua_State;
  lref: integer;
  lfun: integer;
  ltable: integer;

  mr: TMemoryRegion;
begin
  l := nil;

  try

    if useluafilter then
    begin

      L := get_lua_state;

      lua_getglobal(L, PChar(luafilter));
      lfun := lua_gettop(L);

      lua_createtable(L, Pointerscanresults.offset_count + 1, 0);
      ltable := lua_gettop(L);
    end;

    tempfile := nil;
    tempbuffer := nil;
    address := 0;
    address2 := 0;
    pointersize := processhandler.pointersize;

    getmem(tempvalue, valuesize);

    try
      tempfile := tfilestream.Create(self.filename, fmCreate);
      tempbuffer := TMemoryStream.Create;
      tempbuffer.SetSize(16 * 1024 * 1024);

      evaluated := 0;
      current_entry := self.startentry;

      if current_entry > Pointerscanresults.Count then exit;

      while evaluated < self.entries_to_check do
      begin
        p := Pointerscanresults.getPointer(current_entry);

        if p <> nil then
        begin
          valid := True;
          if pointermap = nil then
          begin
            if p.modulenr = -1 then
              address := p.moduleoffset
            else
              address := Pointerscanresults.get_module_base(p.modulenr) + p.moduleoffset;
          end
          else
            address := pointermap.get_address_from_module_index_plus_offset(
              p.modulenr, p.moduleoffset);

          if address > 0 then
          begin
            Inc(address, offset_base);
            baseaddress := address;

            if (not mustbeinrange) or (InRangeX(address, baseStart, base_end)) then
            begin

              if length(start_offset_values) > 0 then
              begin

                for i := 0 to length(start_offset_values) - 1 do
                  if p.offsets[p.offset_count - 1 - i] <> start_offset_values[i] then
                  begin
                    valid := False;
                    break;
                  end;
              end;

              if valid and (length(endoffsetvalues) > 0) then
              begin
                j := 0;
                for i := length(endoffsetvalues) - 1 downto 0 do
                begin
                  if p.offsets[j] <> endoffsetvalues[i] then
                  begin
                    valid := False;
                    break;
                  end;
                  Inc(j);
                end;
              end;

              range_and_start_offsets_end_offsets_valid := valid;

              if valid then
              begin

                if pointermap = nil then
                begin
                  for i := p.offset_count - 1 downto 0 do
                  begin

                    pi := rescanhelper.find_page(address shr 12);
                    if (pi.Data <> nil) then
                    begin
                      tempaddress := 0;
                      j := address and $fff;
                      k := min(pointersize, 4096 - j);

                      if (k < pointersize) then
                      begin

                        copymemory(@tempaddress, @pi.Data[j], k);

                        pi := rescanhelper.find_page((address shr 12) + 1);
                        if pi.Data <> nil then
                          copymemory(pointer(ptruint(@tempaddress) + k), @pi.Data[0], pointersize - k)
                        else
                        begin
                          valid := False;
                          break;
                        end;
                      end
                      else
                        tempaddress := pptruint(@pi.Data[j])^;

                      {$ifdef cpu64}
                      if pointersize=4 then
                        tempaddress:=tempaddress and $ffffffff;
                      {$endif}

                      address := tempaddress + p.offsets[i];
                    end
                    else
                    begin
                      valid := False;
                      break;
                    end;
                  end;
                end
                else
                begin

                  for i := p.offset_count - 1 downto 0 do
                  begin
                    address := pointermap.getPointer(address);
                    if address = 0 then
                    begin
                      valid := False;
                      break;
                    end;
                    address := address + p.offsets[i];
                  end;
                end;
              end;

              if filter_out_accessible and range_and_start_offsets_end_offsets_valid then
                valid := not valid;

              if (not filter_out_accessible) and valid then
              begin
                if pointermap = nil then
                begin
                  if novaluecheck or forvalue then
                  begin

                    if rescanhelper.is_pointer(address) then
                    begin

                      if not novaluecheck then
                      begin

                        Value := nil;
                        pi := rescanhelper.find_page(address shr 12);
                        if pi.Data <> nil then
                        begin
                          i := address and $fff;
                          j := min(valuesize, 4096 - i);

                          copymemory(tempvalue, @pi.Data[i], j);

                          if j < valuesize then
                          begin
                            pi := rescanhelper.find_page((address shr 12) + 1);
                            if pi.Data <> nil then
                              copymemory(pointer(ptruint(tempvalue) + j), @pi.Data[0], valuesize - j)
                            else
                              valid := False;
                          end;
                        end
                        else
                          valid := False;

                        Value := tempvalue;

                        if (not valid) or (Value = nil) or (not is_match_to_value(Value)) then
                          valid := False;
                      end;
                    end else
                      valid := False;
                  end
                  else
                  begin

                    if address <> pointer_address_to_find then
                      valid := False;
                  end;
                end;
              end;

              if valid and useluafilter then
              begin

                for i := 0 to p.offset_count - 1 do
                begin
                  lua_pushinteger(L, p.offsets[i]);
                  lua_rawseti(L, ltable, i + 1);
                end;

                lua_pushnil(L);
                lua_rawseti(L, ltable, p.offset_count + 1);

                lua_pushvalue(L, lfun);
                lua_pushinteger(L, baseaddress);
                lua_pushvalue(L, ltable);
                lua_pushinteger(L, address);
                lua_call(L, 3, 1);
                valid := lua_toboolean(L, -1);
                lua_pop(L, 1);
              end;

              if valid then
              begin

                if pointerscanresults.compressedptr then
                  p := pointerscanresults.LastRawPointer;

                tempbuffer.Write(p^, Pointerscanresults.entrySize);

                if tempbuffer.Position > 16 * 1024 * 1024 then flush_results;
              end;

            end;
          end;
        end;

        Inc(evaluated);
        Inc(current_entry);
      end;

      flush_results;
    finally
      freememandnil(tempvalue);

      if tempfile <> nil then
        FreeAndNil(tempfile);

      if tempbuffer <> nil then
        FreeAndNil(tempbuffer);

      if l <> nil then
        lua_settop(L, 0);

      done := True;

    end;

  except
    on e: Exception do
    begin

      MessageBox(0, 'FUU', PChar(e.message), 0);
    end;
  end;

end;

procedure TRescanpointers.close_old_file;
begin
  ownerform.new1_click(ownerform.new1);
end;

procedure TRescanpointers.Execute;
var
  tempstring: string;
  i, j: integer;

  total_pointers_to_evaluate: qword;
  pointers_evaluated: qword;

  blocksize: qword;

  threadhandles: array of TThreadID;
  Result: tfilestream;

  temp: dword;

  valuesize: integer;

  f: tfilestream;
  ds: Tdecompressionstream;

  oldptr: Tmemorystream;

  oldfiles: TStringList;

  ml: TStringList;

  alldone: boolean;
begin
  progressbar.Min := 0;
  progressbar.Max := 100;
  progressbar.Position := 0;
  Result := nil;

  sleep(delay * 1000);
  pointerscanresults := ownerform.pointerscanresults;
  pointerscanresults.resync_modulelist;

  if forvalue and (valuetype = vt_double) then valuesize := 8
  else
    valuesize := 4;

  rescanhelper := t_rescan_helper.Create;

  if pointermapfilename <> '' then
  begin
    ds := nil;
    f := tfilestream.Create(pointermapfilename, fmOpenRead or fmShareDenyNone);
    try
      ds := Tdecompressionstream.Create(f);
      pointermap := t_pointer_list_handler.createFromStream(ds, pointermapprogressbar);

      ml := TStringList.Create;
      for i := 0 to pointerscanresults.modulelistCount - 1 do
        ml.AddObject(pointerscanresults.getModulename(i),
          TObject(pointerscanresults.get_module_base(i)));

      pointermap.reorder_module_id_list(ml);
      ml.Free;

    finally
      if ds <> nil then
        FreeAndNil(ds);

      f.Free;

      pointermapprogressbar.position := 100;
    end;
  end;

  try

    total_pointers_to_evaluate := pointerscanresults.Count;

    rescanworkercount := GetCPUCount;
    if has_hyperthreading then rescanworkercount :=
        ceil((rescanworkercount / 2) + (rescanworkercount / 4));

    blocksize := total_pointers_to_evaluate div rescanworkercount;
    if blocksize < 8 then blocksize := 8;

    setlength(rescanworkers, rescanworkercount);
    setlength(threadhandles, rescanworkercount);
    for i := 0 to rescanworkercount - 1 do
    begin
      rescanworkers[i] := t_rescan_worker.Create(True);

      rescanworkers[i].Pointerscanresults :=
        t_pointerscanresult_reader.Create(originalptrfile, pointerscanresults);
      rescanworkers[i].pointermap := pointermap;
      rescanworkers[i].pointer_address_to_find := self.address;
      rescanworkers[i].novaluecheck := novaluecheck;
      rescanworkers[i].filter_out_accessible := filter_out_accessible;

      rescanworkers[i].forvalue := forvalue;
      rescanworkers[i].valuesize := valuesize;
      rescanworkers[i].valuetype := valuetype;
      rescanworkers[i].valuescandword := valuescandword;
      rescanworkers[i].valuescansingle := valuescansingle;
      rescanworkers[i].valuescandouble := valuescandouble;
      rescanworkers[i].valuescansinglemax := valuescansinglemax;
      rescanworkers[i].valuescandoublemax := valuescandoublemax;

      rescanworkers[i].rescanhelper := rescanhelper;
      rescanworkers[i].filename := self.filename + '.newresults.' + IntToStr(i);

      rescanworkers[i].startEntry := blocksize * i;
      rescanworkers[i].entries_to_check := blocksize;
      if i = rescanworkercount - 1 then
        rescanworkers[i].entries_to_check := total_pointers_to_evaluate - rescanworkers[i].startEntry;

      rescanworkers[i].mustbeinrange := mustbeinrange;
      rescanworkers[i].baseStart := baseStart;
      rescanworkers[i].base_end := base_end;
      setlength(rescanworkers[i].start_offset_values, length(start_offset_values));
      for j := 0 to length(start_offset_values) - 1 do
        rescanworkers[i].start_offset_values[j] := start_offset_values[j];

      setlength(rescanworkers[i].endoffsetvalues, length(endoffsetvalues));
      for j := 0 to length(EndOffsetValues) - 1 do
        rescanworkers[i].EndOffsetValues[j] := EndOffsetValues[j];

      rescanworkers[i].useluafilter := useluafilter;
      rescanworkers[i].luafilter := luafilter;
      rescanworkers[i].offset_base := offset_base;

      threadhandles[i] := rescanworkers[i].Handle;
      rescanworkers[i].start;
    end;

    {$ifdef windows}
    while WaitForMultipleObjects(rescanworkercount, @threadhandles[0], true, 250) = WAIT_TIMEOUT do
    begin

      pointers_evaluated:=0;
      for i:=0 to rescanworkercount-1 do
        inc(pointers_evaluated,rescanworkers[i].evaluated);

      progressbar.Position:=pointers_evaluated div (total_pointers_to_evaluate div 100);
    end;
    {$else}
    repeat
      alldone := True;
      pointers_evaluated := 0;
      for i := 0 to rescanworkercount - 1 do
      begin
        Inc(pointers_evaluated, rescanworkers[i].evaluated);
        if not rescanworkers[i].Finished then
          alldone := False;
      end;

      progressbar.Position := pointers_evaluated div (total_pointers_to_evaluate div 100);
      if not alldone then sleep(250);

    until alldone;

    {$endif}

    for i := 0 to rescanworkercount - 1 do
    begin
      rescanworkers[i].WaitFor;

      if rescanworkers[i].Pointerscanresults <> nil then
        FreeAndNil(rescanworkers[i].Pointerscanresults);

      rescanworkers[i].Free;
      rescanworkers[i] := nil;
    end;

    synchronize(close_old_file);

    oldptr := tmemorystream.Create;
    try
      oldptr.LoadFromFile(originalptrfile);
      oldptr.SaveToFile(filename);
    finally
      oldptr.Free;
    end;

    oldfiles := TStringList.Create;
    try
      find_all_result_files_for_this_ptr(filename, oldfiles);
      for i := 0 to oldfiles.Count - 1 do
        DeleteFile(oldfiles[i]);
    finally
      oldfiles.Free;
    end;

    for i := 0 to rescanworkercount - 1 do
    begin
      DeleteFile(filename + '.results.' + IntToStr(i));
      RenameFile(filename + '.newresults.' + IntToStr(i), filename + '.results.' + IntToStr(i));
    end;

    rescanworkercount := 0;
    setlength(rescanworkers, 0);

  finally
    if rescanhelper <> nil then
      FreeAndNil(rescanhelper);

    progressbar.Position := 0;
    postmessage(ownerform.Handle, rescan_done, 0, 0);
  end;

end;

destructor TRescanpointers.Destroy;
begin
  if pointermapprogressbar <> nil then
    FreeAndNil(pointermapprogressbar);

  if pointermapprogressbarlabel <> nil then
    FreeAndNil(pointermapprogressbarlabel);

  if pointermap <> nil then
    FreeAndNil(pointermap);

  inherited Destroy;
end;

procedure Tfrmpointerscanner.mi_join_distributed_rescan_click(Sender: TObject);
begin

end;

procedure Tfrmpointerscanner.rescanmemory1_click(Sender: TObject);
var
  address: ptrUint;
  float_settings: TFormatSettings;
  floataccuracy: integer;
  i: integer;
begin
  float_settings := DefaultFormatSettings;

  if rescan <> nil then
    FreeAndNil(rescan);

  try
    if rescanpointerform = nil then
      rescanpointerform := tfrm_rescan_pointer.Create(self);

    with rescanpointerform do
    begin

      cb_change_base_pointer_offset.Visible := pointerscanresults.did_base_range_scan;
      pnl_range_offset.Visible := cb_change_base_pointer_offset.Visible;

      if pointerscanresults.did_base_range_scan then
      begin
        lbl_original_base.Caption := inttohex(pointerscanresults.base_scan_range, 8);
        edt_new_base.Text := inttohex(pointerscanresults.base_scan_range, 8);
      end;

      if ((not rescanpointerform.canceled) and rescanpointerform.cb_repeat.Checked) or
        (showmodal = mrOk) then
      begin
        if ((savedialog1.filename <> '') and rescanpointerform.cb_repeat.Checked) or
          savedialog1.Execute then
        begin
          rescan := trescanpointers.Create(True);
          rescan.ownerform := self;
          rescan.progressbar := progressbar1;

          rescan.novaluecheck := cb_no_value_check.Checked;
          rescan.filter_out_accessible := cb_filter_out_accessible.Checked;

          lbl_progressbar1.Caption := rs_psr_escanning;
          if lbl_progressbar1.Height > progressbar1.Height then
            ProgressBar1.Height := lbl_progressbar1.Height;

          lbl_progressbar1.Top := progressbar1.Top + (progressbar1.Height div 2) -
            (lbl_progressbar1.Height div 2);

          pnl_progress.Visible := True;

          if cb_use_saved_pointermap.Checked then
          begin
            rescan.pointermapfilename := od_load_pointermap.filename;
            rescan.pointermapprogressbar := TProgressBar.Create(self);
            rescan.pointermapprogressbar.parent := pnl_progress_bar;
            rescan.pointermapprogressbar.position := 0;
            rescan.pointermapprogressbar.max := 100;
            rescan.pointermapprogressbar.top := progressbar1.top + progressbar1.Height;
            rescan.pointermapprogressbar.left := ProgressBar1.Left;
            rescan.pointermapprogressbar.Width := Progressbar1.Width;
            rescan.pointermapprogressbar.anchors := ProgressBar1.anchors;

            rescan.pointermapprogressbarlabel := TLabel.Create(self);
            rescan.pointermapprogressbarlabel.Caption := extractfilename(rescan.pointermapfilename);
            rescan.pointermapprogressbarlabel.parent := pnl_progress_name;
            rescan.pointermapprogressbarlabel.top :=
              rescan.pointermapprogressbar.top + (rescan.pointermapprogressbar.Height div 2) -
              (rescan.pointermapprogressbarlabel.Height div 2);
            rescan.pointermapprogressbarlabel.hint := rescan.pointermapfilename;
            rescan.pointermapprogressbarlabel.showhint := True;

            pnl_progress.ClientHeight :=
              rescan.pointermapprogressbar.Top + rescan.pointermapprogressbar.Height + 1;

            if pnl_progress_name.clientwidth < rescan.pointermapprogressbarlabel.Width then
              pnl_progress_name.ClientWidth := rescan.pointermapprogressbarlabel.Width + 10;

          end;

          if cb_repeat.Checked then
          begin

            btn_stop_rescan_loop.Visible := True;
            btn_stop_rescan_loop.BringToFront;
          end;

          rescan.filename := utf8toansi(savedialog1.filename);
          if cb_delay.Checked then
            rescan.delay := delay
          else
            rescan.delay := 0;

          rescan.mustbeinrange := cb_base_pointer_must_be_in_range.Checked;
          if rescan.mustbeinrange then
          begin
            rescan.BaseStart := baseStart;
            rescan.base_end := base_end;
          end;

          if cb_must_start_with_specific_offsets.Checked then
          begin
            setlength(rescan.start_offset_values, length(start_offset_values));
            for i := 0 to length(start_offset_values) - 1 do
              rescan.start_offset_values[i] := start_offset_values[i];
          end
          else
            setlength(rescan.start_offset_values, 0);

          if cb_must_end_with_specific_offsets.Checked then
          begin
            setlength(rescan.endOffsetValues, length(endOffsetValues));
            for i := 0 to length(endOffsetValues) - 1 do
              rescan.endOffsetValues[i] := endOffsetValues[i];
          end
          else
            setlength(rescan.endoffsetvalues, 0);

          if uppercase(rescan.filename) = uppercase(pointerscanresults.filename) then
            rescan.overwrite := True;

          Rescanmemory1.Enabled := False;
          new1.Enabled := False;

          if (not cb_no_value_check.Checked) and (not cb_filter_out_accessible.Checked) then
          begin
            if rb_find_address.Checked then
            begin
              try
                address := str_to_q_word_ex('$' + edt_address.Text);

              except
                raise Exception.Create(rs_ps_find_by_address_part1 + edt_address.Text +
                  rs_ps_find_by_address_part2);
              end;

              rescan.address := address;
              rescan.forvalue := False;

            end
            else
            begin

              floataccuracy := pos(float_settings.DecimalSeparator, edt_address.Text);
              if floataccuracy > 0 then
                floataccuracy := length(edt_address.Text) - floataccuracy;

              case cb_value_type.ItemIndex of
                0:
                begin
                  rescan.valuetype := vt_dword;
                  val(edt_address.Text, rescan.valuescandword, i);
                  if i > 0 then raise Exception.Create(Format(rs_is_not_a_valid4_byte_value,
                      [edt_address.Text]));
                end;

                1:
                begin
                  rescan.valuetype := vt_single;
                  val(edt_address.Text, rescan.valuescansingle, i);
                  if i > 0 then raise Exception.Create(
                      Format(rs_is_not_a_valid_floating_point_value, [edt_address.Text]));
                  rescan.valuescansingleMax := rescan.valuescansingle + (1 / (power(10, floataccuracy)));
                end;

                2:
                begin
                  rescan.valuetype := vt_double;
                  val(edt_address.Text, rescan.valuescandouble, i);
                  if i > 0 then raise Exception.Create(Format(
                      rs_is_not_a_valid_double_value, [edt_address.Text]));
                  rescan.valuescandoubleMax := rescan.valuescandouble + (1 / (power(10, floataccuracy)));
                end;
              end;

              rescan.forvalue := True;
            end;

          end;

          rescan.useLuaFilter := cb_lua_filter.Checked;
          rescan.LuaFilter := edt_rescan_function.Text;

          rescan.originalptrfile := Pointerscanresults.filename;

          rescan.offset_base := offset;

          rescan.start;
        end;
      end;

    end;

  except
    on e: Exception do
    begin
      Rescanmemory1.Enabled := True;
      new1.Enabled := True;

      FreeAndNil(rescan);
      raise Exception.Create(e.message);
    end;

  end;

end;

procedure tfrmpointerscanner.rescandone(var message: tmessage);
begin
  doneui;

  if rescan <> nil then
    FreeAndNil(rescan);

  if (rescanpointerform <> nil) and rescanpointerform.cb_repeat.Checked then
  begin

    Rescanmemory1.Click;
  end
  else
  begin
    Rescanmemory1.Enabled := True;
    new1.Enabled := True;
  end;
end;

procedure Tfrmpointerscanner.stopscan(savestate: boolean);
var
  i: integer;
  f: tfilestream;
begin
  if staticscanner <> nil then
  begin
    if savestate then
    begin
      btn_stop_scan.Caption := rs_saving_and_terminating;

      for i := 0 to pnl_progress.ControlCount - 1 do
      begin
        if pnl_progress.Controls[i] <> lbl_progressbar1 then
          pnl_progress.Controls[i].Visible := False;
      end;

      for i := 0 to pnl_progress_bar.ControlCount - 1 do
      begin
        if pnl_progress_bar.Controls[i] <> Progressbar1 then
          pnl_progress_bar.Controls[i].Visible := False;
      end;

      ProgressBar1.Visible := True;
      Progressbar1.Position := 0;
      progressbar1.Max := 100;

      progressbar1.top := 0;
      pnl_progress_name.Visible := True;
      pnl_progress_bar.Visible := True;
      lbl_progressbar1.Visible := True;
      pnl_progress.Visible := True;

      staticscanner.terminate_and_save_state;
    end
    else
    begin
      btn_stop_scan.Caption := rs_terminating;
      staticscanner.Terminate;
    end;

    btn_stop_scan.Enabled := False;

  end;
end;

procedure Tfrmpointerscanner.btn_stop_scan_click(Sender: TObject);
var
  c: TModalResult;
begin
  if staticscanner <> nil then
  begin
    if not staticscanner.initializer then
      c := mrYes
    else
    begin
      if not (staticscanner.use_heap_data or staticscanner.find_value_instead_of_address) then
        c := MessageDlg(rs_ps_do_you_wish_to_resume_the_current_pointerscan_ata_later_time,
          mtInformation, [mbYes, mbNo, mbCancel], 0)
      else
        c := mrNo;
    end;

    case c of
      mrYes: stopscan(True);
      mrNo: stopscan(False);
      else
        exit;
    end;
  end;
end;

procedure Tfrmpointerscanner.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if Staticscanner <> nil then
  begin
    Staticscanner.Terminate;
    Staticscanner.WaitFor;
    FreeAndNil(Staticscanner);
  end;

  new1.Click;

  action := cafree;
end;

procedure Tfrmpointerscanner.openscanner(var message: tmessage);
begin
  if frmpointerscannersettings = nil then
    frmpointerscannersettings := tfrm_pointer_scanner_settings.Create(application);

  frmpointerscannersettings.cb_address.Text := inttohex(message.WParam, 8);
  method3_fastspeedandaveragememoryusage1.Click;
end;

procedure Tfrmpointerscanner.pointerscan_start(Sender: TObject);
begin
  pnl_progress.Visible := False;
  timer2.Enabled := True;
end;

procedure Tfrmpointerscanner.new1_click(Sender: TObject);
begin
  if staticscanner <> nil then
    FreeAndNil(staticscanner);

  pnl_data.Visible := False;
  panel1.Caption := '';
  open1.Enabled := True;
  new1.Enabled := True;
  rescanmemory1.Enabled := False;
  mi_resume.Enabled := False;

  lv_results.Items.BeginUpdate;
  lv_results.columns.BeginUpdate;
  lv_results.Columns.Clear;
  lv_results.Items.Count := 0;

  lv_results.Items.EndUpdate;
  lv_results.Columns.EndUpdate;

  method3_fastspeedandaveragememoryusage1.Enabled := True;

  timer2.Enabled := False;

  if Pointerscanresults <> nil then
    FreeAndNil(Pointerscanresults);

  new1.Enabled := False;

  Caption := rs_pointer_scan;
end;

procedure Tfrmpointerscanner.FormCreate(Sender: TObject);
var
  x: array of integer;
  reg: tregistry;
begin
  cbtype.Onchange := nil;
  cbtype.Items.Clear;

  cbtype.Items.Add(rs_vt_byte);
  cbtype.Items.Add(rs_vt_word);
  cbtype.Items.Add(rs_vt_dword);
  cbtype.Items.Add(rs_vt_qword);
  cbtype.Items.Add(rs_vt_single);
  cbtype.Items.Add(rs_vt_double);
  cbtype.Items.Add(rs_vt_string);
  cbtype.Items.Add(rs_vt_widestring);

  cbtype.ItemIndex := 2;

  {$ifdef cpu64}
    SQLiteLibraryName:='.\win64\sqlite3.dll';
  {$else}
  SQLiteLibraryName := '.\win32\sqlite3.dll';
  {$endif}

  {$ifdef injectedpscan}
  caption:=rs_ce_injected_pointerscan;
  {$endif}
  lv_results.DoubleBuffered := True;

  lv_results.Align := alClient;
  lv_results.Visible := True;

  setlength(x, 1);
  loaded_form_position := load_form_position(self);

  reg := TRegistry.Create;

  if reg.OpenKey('\Software\' + strDebloatEngine + '\Pointerscan', False) then
  begin
    if reg.ValueExists('Display Type') then
      cbtype.ItemIndex := reg.ReadInteger('Display Type');

    if reg.ValueExists('Display Signed') then
      mi_signed.Checked := reg.ReadBool('Display Signed');

    if reg.ValueExists('Display Hexadecimal') then
      mi_hexadecimal.Checked := reg.readBool('Display Hexadecimal');
  end;

  reg.Free;
  cbtype.onchange := cbTypeChange;
end;

procedure Tfrmpointerscanner.lv_results_data(Sender: TObject; Item: TListItem);
var
  p: p_pointerscan_result;
  i: integer;
  s: string;
  check: boolean;
  x: ptruint;

  address: ptrUint;

  vartype: t_variable_type;
  ct: t_custom_type = nil;
begin
  if Pointerscanresults <> nil then
  begin

    p := Pointerscanresults.getPointer(item.index, address);
    if p <> nil then
    begin
      if p.modulenr = -1 then
        item.Caption := inttohex(p.moduleoffset, 8)
      else
      begin
        if p.moduleoffset >= 0 then
          item.Caption := ansitoutf8('"' + pointerscanresults.getModulename(
            p.modulenr) + '"+' + inttohex(p.moduleoffset, 8))
        else
          item.Caption := ansitoutf8('"' + pointerscanresults.getModulename(
            p.modulenr) + '"-' + inttohex(-p.moduleoffset, 8));
      end;

      for i := p.offset_count - 1 downto 0 do
      begin
        if p.offsets[i] < 0 then
          item.SubItems.Add('-' + inttohex(-p.offsets[i], 1))
        else
          item.SubItems.Add(inttohex(p.offsets[i], 1));
      end;

      for i := p.offset_count to Pointerscanresults.offset_count - 1 do
        item.SubItems.Add('');

      if address = 0 then
        item.SubItems.Add('-')
      else
      begin
        vartype := vt_dword;
        case cbtype.ItemIndex of
          0: vartype := vt_byte;
          1: vartype := vt_word;
          2: vartype := vt_dword;
          3: vartype := vtQword;
          4: vartype := vt_single;
          5: vartype := vt_double;
          6: vartype := vtString;
          7: vartype := vtUnicodeString;
        end;

        if cbtype.ItemIndex >= 8 then
        begin
          vartype := vt_custom;
          ct := t_custom_type(cbtype.Items.Objects[cbtype.ItemIndex]);
        end;

        s := inttohex(address, 8) + ' = ' + read_and_parse_address(address, vartype,
          ct, mi_hexadecimal.Checked, mi_signed.Checked, 128);

        item.SubItems.Add(s);

      end;
    end;

  end;
end;

procedure Tfrmpointerscanner.resyncloadedmodulelist;
begin
  if pointerscanresults <> nil then
    pointerscanresults.resync_modulelist;
end;

procedure Tfrmpointerscanner.resyncmodulelist1_click(Sender: TObject);
begin
  resyncloadedmodulelist;
  lv_results.Refresh;
end;

procedure Tfrmpointerscanner.lv_results_dbl_click(Sender: TObject);
var
  li: tlistitem;
  i: integer;
  offsets: array of integer;
  t: string;
  c: integer;

  vtype: t_variable_type;
  ct: t_custom_type;
  ctname: string;
begin
  if lv_results.ItemIndex <> -1 then
  begin
    li := lv_results.Items.Item[lv_results.ItemIndex];
    t := utf8toansi(li.Caption);

    try
      setlength(offsets, li.SubItems.Count);
      c := 0;

      for i := li.SubItems.Count - 2 downto 0 do
      begin
        if li.SubItems[i] = '' then continue;
        if li.SubItems[i][1] = '-' then
          offsets[c] := -StrToInt('$' + copy(li.SubItems[i], 2, length(li.SubItems[i])))
        else
          offsets[c] := StrToInt('$' + li.SubItems[i]);

        Inc(c);
      end;

      vtype := vt_dword;
      ctname := '';
      case cbtype.ItemIndex of
        0: vtype := vt_byte;
        1: vtype := vt_word;
        2: vtype := vt_dword;
        3: vtype := vtQword;
        4: vtype := vt_single;
        5: vtype := vt_double;
        6: vtype := vtString;
        7: vtype := vtUnicodeString;
      end;

      if cbtype.ItemIndex >= 8 then
      begin
        vtype := vt_custom;
        ct := t_custom_type(cbtype.Items.Objects[cbtype.ItemIndex]);
        ctname := ct.Name;
      end;

      mainform.addresslist.addaddress(rs_pointerscan_result, t, offsets, c, vtype, ctname);
    except

    end;
  end;
end;

procedure Tfrmpointerscanner.cbTypeChange(Sender: TObject);
begin
  lv_results.Refresh;

end;

initialization
  {$i pointerscannerfrm.lrs}

end.
