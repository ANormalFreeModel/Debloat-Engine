unit PointerscanController;

{$mode delphi}

interface

uses
  {$ifdef darwin}macport,{$endif}
  {$ifdef windows}windows,{$endif}
  LCLIntf, LCLType, Classes, SysUtils, StdCtrls, ComCtrls, Sockets, syncobjs,
  resolve, Math, pointervaluelist, PointerscanWorker, PointerscanStructures,
  pointeraddresslist, PointerscanresultReader, cefuncproc, NewKernelHandler,
  zstream, PointerscanConnector, PointerscanNetworkStructures, {$ifdef windows}WinSock2,{$endif}
  CELazySocket, AsyncTimer, MemoryStreamReader, commonTypeDefs, NullStream, SyncObjs2;

type
  t_get_scan_parameters_out = packed record
    your_id: int32;
    maxlevel: uint32;
    structsize: uint32;
    compressedptr: byte;
    staticonly: byte;
    no_loop: byte;
    limit_to_max_offsets_per_node: byte;
    Alligned: byte;
    download_port: word;
    max_offsets_per_node: uint16;
    FilenameSize: uint16;
    Filename: packed record
      end;
  end;
  p_get_scan_parameters_out = ^t_get_scan_parameters_out;

  t_pointerscan_controller = class;

  t_pointerlistloader = class(tthread)
  private
  public
    filename: string;
    memoryfilestream: TMemoryStream;

    progressbar: TProgressbar;
    pointerlisthandler: t_pointer_list_handler;
    procedure Execute; override;
  end;

  t_scan_result_downloader = class(TThread)
  private
    fcontroller: t_pointerscan_controller;
    fChildID: integer;
  public
    procedure Execute; override;
    constructor Create(controller: t_pointerscan_controller; childid: integer);
  end;

  t_scan_data_uploader = class(TThread)
  private
    fcontroller: t_pointerscan_controller;
    fchildid: integer;
    starttime: integer;
    procedure update_child_progress(sent: qword; total: qword);
  public
    procedure Execute; override;
    constructor Create(controller: t_pointerscan_controller; childid: integer);
  end;

  t_pointerscan_done_event = procedure(Sender: TObject; hasError: boolean;
    errorstring: string) of object;

  t_pointerscan_controller = class(TThread)
  private
    f_terminated_scan: boolean;

    f_on_scan_done: t_pointerscan_done_event;
    f_on_start_scan: TNotifyEvent;

    localscanners: array of t_pointerscan_worker;
    localscanners_cs: TCriticalSection;

    currentscanid: integer;
    scannerid: integer;

    nextscanfileid: integer;
    nextchildid: integer;

    pointerlisthandler: t_reverse_pointer_list_handler;
    pointerlisthandlerfile: Tmemorystream;

    pointersize: integer;

    listensocket: THandle;

    parentcs: TCriticalSection;
    parent: t_pointerscan_controller_parent;
    parentqueue: array of t_pointerscan_controller_parent;

    orphaned_since: qword;

    childnodescs: tcriticalsection;
    childnodes: array of t_pointerscancontrollerchild;

    parent_updater: TAsyncTimer;
    last_update_sent: qword;

    last_path_check: qword;
    last_path_check_min_path: array of dword;
    last_path_check_max_path: array of dword;

    connector: t_pointerscan_connector;
    connectorcs: TCriticalSection;

    savestate: boolean;
    currentscanhasended: boolean;

    resume_ptr_file_reader: t_pointerscanresult_reader;

    fstarttime: qword;
    f_total_results_received: qword;
    f_total_paths_evaluated_by_erased_children: qword;

    wasidle: boolean;

    new_progressbar_label: string;

    f_should_quit: boolean;
    procedure update_progressbar_label;

    procedure initialize_compressed_ptr_variables;
    procedure initialize_empty_path_queue;

    procedure notify_start_scan;
    function get_max_bit_count(absolutemaxvalue: dword; Signed: boolean): dword;

    procedure eat_from_overflow_queue_if_needed;

    function children_done: boolean;
    function local_scanners_done: boolean;

    procedure get_queue_statistics_check_path(path: t_path_queue_element);
    procedure get_queue_statistics;
    function get_path_queue_element_size: integer;
    function get_total_paths_evaluatedby_children: qword;

    procedure write_path_queue_element_to_stream(s: Tstream; element: p_path_queue_element);
    procedure load_path_queue_element_from_stream(s: Tstream; element: p_path_queue_element);

    procedure append_dynamic_path_queue_to_overflow_queue(paths: t_dyn_path_queue);
    procedure build_path_list_for_transmission(var paths: t_dyn_path_queue;
      Count: integer; include_very_good_path: boolean);

    function is_match_to_value(p: pointer): boolean;
    procedure save_and_clear_queue(s: TStream);
    procedure setup_queue_for_resume;
    procedure reversescan;

    procedure handle_parent_exception(error: string);
    procedure handle_child_exception(index: integer; error: string);
    procedure handle_parent_queue_exception(index: integer; error: string);
    procedure setup_listener_socket;

    procedure wait_for_hello(sockethandle: Tsocket; var msg: tps_hello_msg);
    procedure say_hello(potentialparent: p_pointerscan_controller_parent);

    function send_paths_to_parent: integer;

    procedure handle_update_status_reply_do_new_scan;
    procedure handle_update_status_reply_give_me_your_paths;
    procedure handle_update_status_reply_here_are_some_paths;
    procedure handle_update_status_reply_current_scan_has_ended;
    procedure handle_update_status_reply_everything_ok;
    procedure handle_update_status_reply;

    procedure update_status_cleanup_scan;
    procedure UpdateStatus(Sender: TObject);

    procedure handle_goodbye_message(index: integer);
    procedure handle_queue_message(index: integer);
    procedure handle_can_upload_results_message(index: integer);
    procedure handle_upload_results_message(index: integer);
    procedure handle_send_paths_message(index: integer);

    procedure handle_update_status_message_request_paths_from_child(child:
      p_pointerscancontrollerchild; Count: integer);
    procedure handle_update_status_message_send_paths_to_child(child: p_pointerscancontrollerchild;
      Count: integer);
    procedure handle_update_status_message(index: integer);

    procedure handle_child_message(index: integer);
    procedure wait_for_and_handle_network_event;

    procedure acceptConnection;
    procedure worker_exception(Sender: TObject);
    procedure connector_connect(Sender: TObject; sockethandle: TSocket;
      i_became_a_parent: boolean; entry: p_connectentry);

    procedure overflow_queue_writer(Sender: TObject; path_queue_element: t_path_queue_element);
    function get_terminated_state: boolean;

    procedure process_scan_data_files;
  protected
    property Terminated: boolean read get_terminated_state;
  public

    initializer: boolean;

    listenport: word;
    publicname: string;

    allow_incoming_parent: boolean;
    parentpassword: string;

    allow_incoming_children: boolean;
    childpassword: string;
    auto_trust_incoming_children: boolean;

    max_results_to_find: qword;
    max_time_to_scan: qword;
    allow_temp_files: boolean;

    firstaddress: pointer;
    currentaddress: pointer;

    looking_for_min: ptrUint;
    looking_for_max: ptrUint;

    reverse_scan_cs: TCriticalSection;

    automatic: boolean;
    automaticaddress: ptrUint;

    startaddress: ptrUint;
    stop_address: ptrUint;
    progressbar: TProgressbar;
    progressbar_label: TLabel;
    sz: integer;
    maxlevel: integer;
    unalligned: boolean;

    limit_to_max_offsets_per_node: boolean;
    max_offsets_per_node: integer;
    include_system_modules: boolean;

    fast: boolean;
    psychotic: boolean;
    writableonly: boolean;
    unallignedbase: boolean;

    use_heap_data: boolean;
    use_only_heap_data: boolean;

    scan_paged_memory_only: boolean;

    find_value_instead_of_address: boolean;
    valuetype: t_variable_type;
    valuescandword: dword;
    valuescansingle: single;
    valuescandouble: double;
    valuescansinglemax: single;
    valuescandoublemax: double;

    must_start_with_base: boolean;
    BaseStart: ptruint;
    base_stop: ptruint;

    must_end_with_specific_offset: boolean;
    must_end_with_specific_offset_max_deviation: dword;
    mustendwithoffsetlist: array of dword;
    only_one_static_in_path: boolean;
    no_read_only: boolean;
    must_be_class_pointers: boolean;
    accept_non_module_classes: boolean;
    no_loop: boolean;

    use_stacks: boolean;
    stacks_as_static_only: boolean;
    thread_stacks: integer;
    stacksize: integer;

    threadcount: integer;
    scannerpriority: TThreadPriority;

    filename: string;
    phase: integer;

    generate_pointermap_only: boolean;

    negative_offsets: boolean;
    compressedptr: boolean;
    max_bit_count_module_offset: dword;
    max_bit_count_module_index: dword;
    max_bit_count_level: dword;
    max_bit_count_offset: dword;

    staticonly: boolean;

    hasError: boolean;
    errorString: string;

    region_filename: string;

    loaded_pointermap_filename: string;
    use_loaded_pointermap: boolean;

    pathqueuelength: integer;
    path_queue: t_main_path_queue;
    pathqueue_cs: TCriticalSection;
    {$ifdef windows}
    pathqueue_semaphore: THandle;
    {$else}
    pathqueue_semaphore: TSemaphore;
    {$endif}

    overflowqueuecs: Tcriticalsection;
    overflowqueue: t_dyn_path_queue;

    out_of_disk_space: boolean;

    instantrescan: boolean;
    instantrescanfiles: array of record
      filename: string;
      memoryfilestream: TMemoryStream;
      address: ptruint;
      plist: t_pointer_list_handler;
      progressbar: TProgressBar;
      progresslabel: TLabel;
      end;

    resumescan: boolean;

    downloadingscandata: boolean;
    downloadingscandata_received: qword;
    downloadingscandata_total: qword;
    downloadingscandata_starttime, downloadingscandata_stoptime: qword;

    function upload_results(decompressedsize: integer; s: tmemorystream): boolean;

    procedure become_child_of_node(ip: string; port: word; password: string);
    procedure become_parent_of_node(ip: string; port: word; password: string;
      trusted: boolean = False);

    procedure change_worker_priority(priority: TThreadPriority);
    procedure remove_worker_thread;
    procedure add_worker_thread(preferedprocessor: integer = -1);

    procedure disconnect_child(childid: integer; force: boolean);

    function has_network_responsibility: boolean;

    function isIdle: boolean;
    function isDone: boolean;
    procedure get_min_and_max_path(var minpath: t_dyn_dword_array; var maxpath: t_dyn_dword_array);
    procedure get_thread_statuses(s: TStrings);
    function get_total_time_writing: qword;
    function get_total_paths_evaluated: qword;
    function get_local_paths_evaluated: qword;
    function get_total_results_found: qword;
    function get_total_path_queue_size: integer;
    function get_pointerlist_handler_count: qword;
    function get_actual_thread_count: integer;
    function get_potential_thread_count: integer;
    procedure get_connecting_list(var l: t_connect_entry_array);
    procedure getConnectionList(var l: t_connection_entry_array);
    procedure get_parent_data(var d: t_public_parent_data);

    procedure terminate_and_save_state;
    procedure execute_non_initializer;
    procedure Execute; override;
    procedure Terminate;
    constructor Create(suspended: boolean);
    destructor Destroy; override;

    property starttime: Qword read fstarttime;
    property total_paths_evaluated: qword read get_total_paths_evaluated;
    property local_paths_evaluated: qword read get_local_paths_evaluated;
    property on_scan_done: t_pointerscan_done_event read f_on_scan_done write f_on_scan_done;
    property OnStartScan: TNotifyEvent read f_on_start_scan write f_on_start_scan;
  end;

  toffset_list = array of dword;

  TPathQueueElementArray = array[0..0] of t_path_queue_element;
  PPathQueueElementArray = ^TPathQueueElementArray;

  TTransmittedQueueMessage = packed record
    replymessage: byte;
    elementcount: byte;
    elements: packed record
      end;
  end;
  p_transmitted_queue_message = ^TTransmittedQueueMessage;

  t_transmitted_queue_message_client = packed record
    elementcount: byte;
    elements: packed record
      end;
  end;
  p_transmitted_queue_message_client = ^t_transmitted_queue_message_client;

implementation

uses PointerscanNetworkCommands, ValueFinder, ProcessHandlerUnit, Parsers;

resourcestring
  rs_failure_copying_target_process_memory = 'Failure copying target process memory';
  rs_psc_the_child_is_sending_me_results_of_a_different_scan =
    'The child is sending me results of a different scan';
  rs_psc_the_upload_was_terminated = 'The upload was terminated';
  rs_psc_impossible_error_use_loaded_pointermap_was_false_etc =
    'Impossible error: UseLoadedPointermap was false when a child message got handled';
  rs_psc_the_scan_was_terminated = 'The scan was terminated';
  rs_psc_invalid_result_received_after_uploading_the_scanresults =
    'Invalid result received after uploading the scanresults';
  rs_psc_succesfully_sent_scandata_to_child = 'Succesfully sent scandata to child';
  rs_psc_error = ' (Error: ';
  rs_psc_terminated = ':Terminated';
  rs_psc_sleeping = ':Sleeping';
  rs_psc_writing_to_disk = ':Writing to disk';
  rs_psc_working = ':Working';
  rs_psc_invalid_queue_file = 'Invalid queue file';
  rs_psc_invalid_handshake_signature = 'Invalid handshake signature';
  rs_psca_parent_tried_to_connect = 'A parent tried to connect';
  rs_psc_invalid_parent_password = 'Invalid parent password';
  rs_psca_child_tried_to_connect = 'A child tried to connect';
  rs_psc_invalid_child_password = 'Invalid child password';
  rs_psc_invalid_message = 'Invalid message';
  rs_pschello_after_initializtion = 'HELLO after initializtion';
  rs_psc_invalid_message_received = 'Invalid message received';
  rs_psc_the_child_tried_to_send_me_results_while_i_was_still_busy =
    'The child tried to send me results while I was still busy';
  rs_psc_the_child_tried_to_send_a_negative_amount = 'The child tried to send a negative amount';
  rs_psc_the_child_tried_to_send_more_paths_at_once_than_allowed =
    'The child tried to send more paths at once than allowed';
  rs_psc_the_child_tried_to_send_more_paths_than_allowed_after_a_request =
    'The child tried to send more paths than allowed after a request';
  rs_psc_invalid_result_received_from_psupdatereplycmdherearesomepaths =
    'Invalid result received from PSUPDATEREPLYCMD_HEREARESOMEPATHS';
  rs_psc_for_some_unknown_reason_the_untrusted_child_isnt_idle_anymore =
    'For some unknown reason the untrusted child isn''t idle anymore';
  rs_psc_invalid_reply_for_psupdatereplycmdcurrentscanhasended =
    'Invalid reply for PSUPDATEREPLYCMD_CURRENTSCANHASENDED';
  rs_psc_child_isnt_idle_while_previously_it_was = 'child isn''t idle while previously it was...';
  rs_psc_the_child_didnt_respond_to_psupdatereplycmdeverythingok_as_expected =
    'The child didn''t respond to PSUPDATEREPLYCMD_EVERYTHINGOK as expected';
  rs_psc_no_resume_ptr_file_reader_present = 'no resume ptr file reader present';
  rs_psc_new_scan_started_while_not_done = 'New scan started while not done';
  rs_psc_invalid_scandata_received_filecount = 'Invalid scandata received. filecount=0';
  rs_psc_the_parent_tried_to_send_me_a_negative_ammount_of_paths =
    'The parent tried to send me a negative ammount of paths';
  rs_psc_the_parent_tried_to_send_me_more_paths_than_allowed_aafter_update =
    'The parent tried to send me more paths than allowed (after update)';
  rs_psc_invalid_update_status_reply_received = 'Invalid UpdateStatus reply received';
  rs_psc_parent_didnt_respond_properly_to_pscmdprepareformytermination =
    'Parent didn''t respond properly to PSCMD_PREPAREFORMYTERMINATION';
  rs_psc_failure_creating_socket = 'Failure creating socket';
  rs_psc_failure_to_bind_port = 'Failure to bind port ';
  rs_psc_failure_to_listen = 'Failure to listen';
  rs_psc_during_scan_finishing = 'During scan finishing: ';
  rs_psc_the_pointerlisthandler_was_destroyed_without_a_good_reason =
    'The pointerlisthandler was destroyed without a good reason';
  rs_psc_invalid_command_while_waiting_for_hello = 'Invalid command while waiting for hello';
  rs_psc_alreadystill_connected_to_this_child = 'Already/still connected to this child';
  rs_invalid_data = 'invalid data:';
  rs_no_update_from_the_client_for_over120_sec = 'No update from the client for over 120 seconds';
  rs_all_paths_received = 'All paths received';
  rs_saving_pointermap = 'Saving pointermap';

procedure t_pointerlistloader.Execute;
var
  s: TStream;
  ds: Tdecompressionstream;
begin
  try
    s := memoryfilestream;
    if s = nil then
      s := tfilestream.Create(filename, fmOpenRead or fmShareDenyNone);

    s.position := 0;

    ds := Tdecompressionstream.Create(s);

    pointerlisthandler := t_pointer_list_handler.createFromStream(ds, progressbar);

    ds.Free;

    if s is TFileStream then
      s.Free;

  except
    on e: Exception do
    begin
      OutputDebugString('TPointerlistloader exception:' + e.message);
    end;
  end;
end;

procedure t_scan_result_downloader.Execute;
var
  s: TSocketStream;
  scanid: dword;
  streamSize: dword;
  decompressed_stream_size: dword;
  ms: Tmemorystream;
  ds: Tdecompressionstream;

  resultstream: Tfilestream;
  i: integer;
  EntrySize: integer;
begin

  if fcontroller.compressedptr then
  begin
    if fcontroller.must_end_with_specific_offset_max_deviation = 0 then
      EntrySize := fcontroller.max_bit_count_module_offset + fcontroller.max_bit_count_module_index +
        fcontroller.max_bit_count_level + fcontroller.max_bit_count_offset *
        (fcontroller.maxlevel - length(fcontroller.mustendwithoffsetlist))
    else
      EntrySize := fcontroller.max_bit_count_module_offset + fcontroller.max_bit_count_module_index +
        fcontroller.max_bit_count_level + fcontroller.max_bit_count_offset * (fcontroller.maxlevel);

    EntrySize := (EntrySize + 7) div 8;
  end
  else
    EntrySize := sizeof(dword) + sizeof(integer) + sizeof(integer) + fcontroller.maxlevel * sizeof(dword);

  s := nil;
  ms := nil;
  ds := nil;

  with fcontroller do
  begin
    fcontroller.childnodescs.Enter;
    try
      for i := 0 to length(fcontroller.childnodes) - 1 do
      begin
        if fcontroller.childnodes[i].childid = fchildid then
        begin
          s := fcontroller.childnodes[i].socket;
          break;
        end;
      end;
    finally
      fcontroller.childnodescs.Leave;
    end;
  end;

  if s = nil then exit;

  try

    scanid := s.ReadDWord;
    if scanid <> fcontroller.currentscanid then
      raise t_socket_exception.Create(rs_psc_the_child_is_sending_me_results_of_a_different_scan);

    streamsize := s.ReadDWord;
    decompressed_stream_size := s.ReadDword;

    ms := TMemoryStream.Create;
    ms.Size := streamsize;
    ms.CopyFrom(s, streamsize);

    s.WriteByte(0);
    s.flush_writes;
  except
    on e: Exception do
    begin
      fcontroller.childnodescs.enter;

      for i := 0 to length(fcontroller.childnodes) - 1 do
      begin
        if fcontroller.childnodes[i].childid = fchildid then
        begin
          fcontroller.handle_child_exception(i, e.message);
          break;
        end;
      end;

      fcontroller.childnodescs.leave;
    end;
  end;

  s := nil;

  try
    if ms <> nil then
    begin
      ms.position := 0;
      try
        if fcontroller.initializer then
        begin

          ds := Tdecompressionstream.Create(ms);
          try
            resultstream := nil;

            fcontroller.childnodescs.enter;
            try
              for i := 0 to length(fcontroller.childnodes) - 1 do
              begin
                if fcontroller.childnodes[i].childid = fchildid then
                begin
                  if fcontroller.childnodes[i].resultstream <> nil then
                    resultstream := fcontroller.childnodes[i].resultstream
                  else
                  begin

                    resultstream :=
                      TFileStream.Create(fcontroller.filename + '.results.child' + IntToStr(fChildID), fmCreate);
                    fcontroller.childnodes[i].resultstream := resultstream;
                  end;

                  Inc(fcontroller.childnodes[i].results_found, decompressed_stream_size div
                    EntrySize);

                  break;
                end;
              end;

            finally
              fcontroller.childnodescs.Leave;
            end;

            if resultstream <> nil then
            begin
              i := resultstream.CopyFrom(ds, 0);
              if i = 0 then
                OutputDebugString('FUUUCK');
            end;

          finally
            ds.Free;
          end;
        end
        else
        begin

          while not fcontroller.upload_results(decompressed_stream_size, ms) do
          begin
            sleep(10 + random(500));
            if terminated then exit;
          end;
        end;

      finally
        ms.Free;
      end;

    end;

  except
    on e: Exception do
    begin
      if fcontroller.initializer then
      begin

        fcontroller.errorString := e.message;
        fcontroller.terminate;
        exit;
      end
      else
      begin

        fcontroller.parentcs.enter;
        try
          fcontroller.handle_parent_exception(e.message);
        finally
          fcontroller.parentcs.Leave;
        end;
      end;
    end;

  end;
end;

constructor t_scan_result_downloader.Create(controller: t_pointerscan_controller;
  childid: integer);
begin
  fchildid := childid;
  fController := controller;

  inherited Create(False);
end;

procedure t_scan_data_uploader.update_child_progress(sent: qword; total: qword);
var
  i: integer;
begin
  fcontroller.childnodescs.Enter;
  try
    for i := 0 to length(fcontroller.childnodes) - 1 do
    begin
      if fcontroller.childnodes[i].childid = fchildid then
      begin
        fcontroller.childnodes[i].scan_data_sent := sent;
        fcontroller.childnodes[i].scan_data_total_size := total;
        break;
      end;
    end;
  finally
    fcontroller.childnodescs.Leave;
  end;
end;

procedure t_scan_data_uploader.Execute;
var
  s: TSocketStream;
  i: integer;
  found: boolean;

  f: array of TStream;

  totalsize: qword;
  sent: qword;

  Count: integer;
begin
  if terminated then exit;

  s := nil;
  with fcontroller do
  begin
    fcontroller.childnodescs.Enter;
    try
      for i := 0 to length(fcontroller.childnodes) - 1 do
      begin
        if fcontroller.childnodes[i].childid = fchildid then
        begin
          s := fcontroller.childnodes[i].socket;
          fcontroller.childnodes[i].scan_data_start_time := GetTickCount64;
          break;
        end;
      end;
    finally
      fcontroller.childnodescs.Leave;
    end;
  end;

  if s = nil then exit;
  try
    if self.terminated then raise Exception.Create(rs_psc_the_upload_was_terminated);

    s.WriteByte(PSUPDATEREPLYCMD_DONEWSCAN);
    s.WriteDWord(fchildid);

    with fcontroller do
    begin
      s.WriteDWord(currentscanid);
      s.WriteDWord(maxlevel);
      s.WriteDWord(sz);
      s.WriteByte(ifthen(compressedptr, 1, 0));
      s.WriteByte(ifthen(staticonly, 1, 0));
      s.WriteByte(ifthen(no_loop, 1, 0));
      s.WriteByte(ifthen(limit_to_max_offsets_per_node, 1, 0));
      s.WriteByte(ifthen(unalligned, 1, 0));
      s.WriteWord(max_offsets_per_node);
      s.WriteByte(ifthen(must_start_with_base, 1, 0));
      s.WriteQWord(BaseStart);
      s.WriteQWord(base_stop);
      s.WriteByte(ifthen(only_one_static_in_path, 1, 0));
      s.writebyte(ifthen(must_end_with_specific_offset, 1, 0));
      s.writeDword(must_end_with_specific_offset_max_deviation);
      s.writeWord(length(mustendwithoffsetlist));
      for i := 0 to length(mustendwithoffsetlist) - 1 do
        s.WriteDWord(mustendwithoffsetlist[i]);

      s.WriteDWord(1 + length(instantrescanfiles));

      if not use_loaded_pointermap then
        raise Exception.Create(rs_psc_impossible_error_use_loaded_pointermap_was_false_etc);

      s.flush_writes;

      if self.terminated then raise Exception.Create(rs_psc_the_scan_was_terminated);

      setlength(f, length(instantrescanfiles) + 1);
      try
        if allow_temp_files then
        begin

          f[0] := tfilestream.Create(loaded_pointermap_filename, fmOpenRead or fmShareDenyNone);
          for i := 0 to length(instantrescanfiles) - 1 do
            f[i + 1] := tfilestream.Create(instantrescanfiles[i].filename,
              fmOpenRead or fmShareDenyNone);
        end
        else
        begin

          f[0] := t_memory_stream_reader.Create(pointerlisthandlerfile);
          for i := 0 to length(instantrescanfiles) - 1 do
            f[i + 1] := t_memory_stream_reader.Create(instantrescanfiles[i].memoryfilestream);
        end;

        totalsize := 0;
        for i := 0 to length(f) - 1 do
          totalsize := totalsize + f[i].Size;

        s.WriteQWord(totalsize);

        self.starttime := GetTickCount64;

        sent := 0;
        update_child_progress(sent, totalsize);

        for i := 0 to length(f) - 1 do
        begin

          if i > 0 then
            s.WriteQword(instantrescanfiles[i - 1].address)
          else
            s.WriteQWord(0);

          s.WriteQWord(f[i].Size);

          while f[i].position < f[i].size do
          begin
            Inc(sent, s.CopyFrom(f[i], min(65536, f[i].size - f[i].position)));

            s.flush_writes;
            update_child_progress(sent, totalsize);

            if self.terminated then raise Exception.Create(rs_psc_the_scan_was_terminated);
          end;

        end;

      finally
        for i := 0 to length(f) - 1 do
          if f[i] <> nil then
            f[i].Free;

        setlength(f, 0);
      end;

      if s.ReadByte <> 0 then
      begin
        raise t_socket_exception.Create(
          rs_psc_invalid_result_received_after_uploading_the_scanresults);
      end
      else
      begin
        OutputDebugString(rs_psc_succesfully_sent_scandata_to_child);

        fcontroller.childnodescs.Enter;
        try
          for i := 0 to length(fcontroller.childnodes) - 1 do
          begin
            if fcontroller.childnodes[i].childid = fchildid then
            begin
              fcontroller.childnodes[i].has_received_scandata := True;
              break;
            end;
          end;
        finally
          fcontroller.childnodescs.Leave;
        end;

      end;

    end;

  except
    on e: Exception do
    begin
      fcontroller.childnodescs.enter;

      found := False;

      for i := 0 to length(fcontroller.childnodes) - 1 do
      begin
        if fcontroller.childnodes[i].childid = fchildid then
        begin
          found := True;
          fcontroller.handle_child_exception(i, e.message);
          break;
        end;
      end;

      fcontroller.childnodescs.leave;
    end;
  end;
end;

constructor t_scan_data_uploader.Create(controller: t_pointerscan_controller; childid: integer);
begin

  fchildid := childid;
  fController := controller;

  inherited Create(False);
end;

function t_pointerscan_controller.local_scanners_done: boolean;
var
  i: integer;
begin
  Result := True;
  pathqueue_cs.enter;
  localscanners_cs.Enter;
  try
    for i := 0 to length(localscanners) - 1 do
    begin
      if localscanners[i].Finished then continue;

      if not localscanners[i].isdone then
      begin
        Result := False;
        exit;
      end;
    end;
  finally
    localscanners_cs.Leave;
    pathqueue_cs.Leave;
  end;
end;

function t_pointerscan_controller.children_done: boolean;
var
  i: integer;
begin
  Result := True;
  childnodescs.enter;
  try
    for i := 0 to length(childnodes) - 1 do
      if childnodes[i].actualthreadcount > 0 then
      begin
        Result := False;
        exit;
      end;
  finally
    childnodescs.leave;
  end;
end;

function t_pointerscan_controller.isDone: boolean;
var
  i: integer;
begin
  if not initializer then
    Result := isidle and (get_actual_thread_count = 0)
  else
  begin
    Result := isidle;

    if Result then
      Result := children_done;

  end;
end;

function t_pointerscan_controller.isIdle: boolean;
var
  i: integer;
begin

  Result := False;

  childnodescs.enter;
  try
    for i := 0 to length(childnodes) - 1 do
    begin
      if not childnodes[i].idle then
        exit;
    end;
  finally
    childnodescs.Leave;
  end;

  overflowqueuecs.enter;
  try
    if (pathqueuelength > 0) or (length(overflowqueue) > 0) then
      exit;
  finally
    overflowqueuecs.Leave;
  end;

  if not local_scanners_done then exit;

  Result := True;
end;

procedure t_pointerscan_controller.notify_start_scan;
begin
  if assigned(f_on_start_scan) then
    f_on_start_scan(self);
end;

function t_pointerscan_controller.get_terminated_state: boolean;
begin
  Result := (inherited Terminated) or f_terminated_scan;
end;

function t_pointerscan_controller.get_actual_thread_count: integer;
var
  i: integer;
begin
  localscanners_cs.Enter;
  Result := length(localscanners);
  localscanners_cs.Leave;

  childnodescs.enter;
  try
    for i := 0 to length(childnodes) - 1 do
      Inc(Result, childnodes[i].actualthreadcount);
  finally
    childnodescs.leave;
  end;

end;

function t_pointerscan_controller.get_potential_thread_count: integer;
var
  i: integer;
begin
  Result := threadcount;

  childnodescs.enter;
  try
    for i := 0 to length(childnodes) - 1 do
      Inc(Result, childnodes[i].potentialThreadCount);
  finally
    childnodescs.leave;
  end;
end;

procedure t_pointerscan_controller.get_queue_statistics_check_path(path: t_path_queue_element);
var
  j, k: integer;
  offset: dword;
begin

  for j := 0 to length(path.tempresults) - 1 do
  begin
    offset := ifthen(j > path.startlevel, 0, path.tempresults[j]);
    if offset < last_path_check_min_path[j] then
    begin
      for k := 0 to path.startlevel do
        last_path_check_min_path[k] := path.tempresults[k];

      for k := path.startlevel + 1 to length(last_path_check_min_path) - 1 do
        last_path_check_min_path[k] := 0;

      break;
    end
    else
    if path.tempresults[j] > last_path_check_min_path[j] then
      break;

  end;

  for j := 0 to path.startlevel do
  begin
    offset := path.tempresults[j];
    if offset > last_path_check_max_path[j] then
    begin
      for k := 0 to path.startlevel do
        last_path_check_max_path[k] := path.tempresults[k];

      for k := path.startlevel + 1 to length(last_path_check_max_path) - 1 do
        last_path_check_max_path[k] := 0;

      break;
    end
    else
    if path.tempresults[j] < last_path_check_max_path[j] then
      break;

  end;

end;

procedure t_pointerscan_controller.get_queue_statistics;
var
  i: integer;
begin

  if GetTickCount64 > last_path_check + 5000 then
  begin

    setlength(last_path_check_min_path, maxlevel + 1);
    setlength(last_path_check_max_path, maxlevel + 1);

    for i := 0 to maxlevel do
      last_path_check_min_path[i] := $ffffffff;

    for i := 0 to maxlevel do
      last_path_check_max_path[i] := 0;

    pathqueue_cs.enter;

    try
      for i := 0 to pathqueuelength - 1 do
        get_queue_statistics_check_path(path_queue[i]);
    finally
      pathqueue_cs.leave;
    end;

    overflowqueuecs.enter;
    try
      for i := 0 to Length(overflowqueue) - 1 do
        get_queue_statistics_check_path(overflowqueue[i]);
    finally
      overflowqueuecs.leave;
    end;
    last_path_check := GetTickCount64;
  end;

end;

procedure t_pointerscan_controller.get_min_and_max_path(var minpath: t_dyn_dword_array;
  var maxpath: t_dyn_dword_array);
var
  i, j, k: integer;
begin

  setlength(minpath, maxlevel + 1);
  for i := 0 to maxlevel do
    minpath[i] := $ffffffff;

  setlength(maxpath, maxlevel + 1);
  for i := 0 to maxlevel do
    maxpath[i] := 0;

  localscanners_cs.enter;
  try
    for i := 0 to length(localscanners) - 1 do
    begin

      for j := 0 to maxlevel do
      begin
        if localscanners[i].tempresults[j] < minpath[j] then
        begin
          for k := 0 to maxlevel do
            minpath[k] := localscanners[i].tempresults[k];

          break;
        end
        else
        if localscanners[i].tempresults[j] > minpath[j] then
          break;
      end;

      for j := 0 to maxlevel do
      begin
        if localscanners[i].tempresults[j] > maxpath[j] then
        begin
          for k := 0 to maxlevel do
            maxpath[k] := localscanners[i].tempresults[k];

          break;
        end
        else
        if localscanners[i].tempresults[j] < maxpath[j] then
          break;
      end;

    end;
  finally
    localscanners_cs.leave;
  end;

  get_queue_statistics;

  for j := 0 to maxlevel do
  begin
    if last_path_check_min_path[j] < minpath[j] then
    begin
      for k := 0 to maxlevel do
        minpath[k] := last_path_check_min_path[k];

      break;
    end
    else
    if last_path_check_min_path[j] > minpath[j] then
      break;
  end;

  for j := 0 to maxlevel do
  begin
    if last_path_check_max_path[j] > maxpath[j] then
    begin
      for k := 0 to maxlevel do
        maxpath[k] := last_path_check_max_path[k];

      break;
    end
    else
    if last_path_check_max_path[j] > maxpath[j] then
      break;
  end;
end;

procedure t_pointerscan_controller.get_thread_statuses(s: TStrings);
var
  i: integer;
  e: string;
begin
  s.Clear;
  localscanners_cs.enter;
  try
    for i := 0 to length(localscanners) - 1 do
    begin
      if localscanners[i].haserror then
        e := rs_psc_error + localscanners[i].errorString + ')'
      else
        e := '';

      if localscanners[i].has_terminated then
        s.add(IntToStr(i) + rs_psc_terminated + e)
      else
      if localscanners[i].isdone then
        s.add(IntToStr(i) + rs_psc_sleeping + e)
      else
      if localscanners[i].is_flushing then
        s.add(IntToStr(i) + rs_psc_writing_to_disk + e)
      else
        s.add(IntToStr(i) + rs_psc_working + e);

    end;
  finally
    localscanners_cs.leave;
  end;
end;

function t_pointerscan_controller.get_total_time_writing: qword;
var
  i: integer;
begin
  Result := 0;

  localscanners_cs.enter;
  try
    for i := 0 to length(localscanners) - 1 do
      Inc(Result, localscanners[i].time_spent_writing);
  finally
    localscanners_cs.leave;
  end;
end;

function t_pointerscan_controller.get_total_paths_evaluatedby_children: qword;
var
  i: integer;
begin
  Result := f_total_paths_evaluated_by_erased_children;

  childnodescs.enter;
  try
    for i := 0 to length(childnodes) - 1 do
      Inc(Result, childnodes[i].total_paths_evaluated);
  finally
    childnodescs.leave;
  end;
end;

function t_pointerscan_controller.get_local_paths_evaluated: qword;
var
  i: integer;
begin
  Result := 0;
  localscanners_cs.enter;
  try
    for i := 0 to length(localscanners) - 1 do
      Inc(Result, localscanners[i].paths_evaluated);
  finally
    localscanners_cs.leave;
  end;
end;

function t_pointerscan_controller.get_total_paths_evaluated: qword;
begin
  Result := get_total_paths_evaluatedby_children + get_local_paths_evaluated;
end;

function t_pointerscan_controller.get_total_path_queue_size: integer;
var
  i: integer;
begin
  Result := pathqueuelength;
  overflowqueuecs.enter;
  Inc(Result, length(overflowqueue));
  overflowqueuecs.leave;

  childnodescs.enter;
  try
    for i := 0 to length(childnodes) - 1 do
      Inc(Result, childnodes[i].totalpathqueuesize);
  finally
    childnodescs.leave;
  end;
end;

function t_pointerscan_controller.get_total_results_found: qword;
var
  i: integer;
begin
  Result := f_total_results_received;
  localscanners_cs.enter;
  try
    for i := 0 to length(localscanners) - 1 do
      Inc(Result, localscanners[i].pointersfound);
  finally
    localscanners_cs.leave;
  end;

  childnodescs.enter;
  for i := 0 to length(childnodes) - 1 do
    Inc(Result, childnodes[i].results_found);
  childnodescs.leave;
end;

function t_pointerscan_controller.get_pointerlist_handler_count: qword;
begin
  if pointerlisthandler <> nil then
    Result := pointerlisthandler.Count
  else
    Result := 0;
end;

procedure t_pointerscan_controller.getConnectionList(var l: t_connection_entry_array);
var
  i: integer;
begin
  childnodescs.enter;
  try
    setlength(l, length(childnodes));
    for i := 0 to length(childnodes) - 1 do
    begin
      l[i].ip := childnodes[i].ip;
      l[i].childid := childnodes[i].childid;
      l[i].port := childnodes[i].port;
      l[i].isidle := childnodes[i].idle;
      l[i].potentialthreadcount := childnodes[i].potentialthreadcount;
      l[i].actualthreadcount := childnodes[i].actualthreadcount;
      l[i].trustedconnection := childnodes[i].trusted;
      l[i].pathquesize := childnodes[i].pathqueuesize;
      l[i].totalpathqueuesize := childnodes[i].totalpathqueuesize;
      l[i].paths_evaluated := childnodes[i].total_paths_evaluated;
      l[i].results_found := childnodes[i].results_found;
      l[i].disconnected := childnodes[i].socket = nil;
      l[i].lasterror := childnodes[i].Error;
      l[i].uploadingscandata := childnodes[i].scandatauploader <> nil;
      l[i].scan_data_sent := childnodes[i].scan_data_sent;
      l[i].scan_data_total_size := childnodes[i].scan_data_total_size;
      l[i].scan_data_start_time := childnodes[i].scan_data_start_time;
      l[i].downloading_resuls := childnodes[i].scanresult_downloader <> nil;
      l[i].last_update_received := childnodes[i].last_update_received;
    end;
  finally
    childnodescs.leave;
  end;
end;

procedure t_pointerscan_controller.get_connecting_list(var l: t_connect_entry_array);
begin
  if connector <> nil then
    connector.GetList(l)
  else
    setlength(l, 0);
end;

procedure t_pointerscan_controller.get_parent_data(var d: t_public_parent_data);
begin
  d.connected := parent.socket <> nil;
  d.Name := parent.Name;
  d.ip := parent.ip;
  d.port := parent.port;
  d.last_update_sent := last_update_sent;
  d.waitingforreconnect := orphaned_since <> 0;
end;

procedure t_pointerscan_controller.append_dynamic_path_queue_to_overflow_queue(
  paths: t_dyn_path_queue);
var
  oldstart: integer;
  i: integer;
begin
  wasidle := False;

  overflowqueuecs.Enter;
  try
    oldstart := length(overflowqueue);
    setlength(overflowqueue, length(overflowqueue) + length(paths));
    for i := 0 to length(paths) - 1 do
      overflowqueue[oldstart + i] := paths[i];
  finally
    overflowqueuecs.Leave;
  end;

  eat_from_overflow_queue_if_needed;
end;

procedure t_pointerscan_controller.write_path_queue_element_to_stream(s: Tstream;
  element: p_path_queue_element);
var
  i: integer;
begin
  s.WriteDWord(element.startlevel);
  s.WriteQWord(element.valuetofind);
  for i := 0 to maxlevel do
    s.writedword(element.tempresults[i]);

  if no_loop then
    for i := 0 to maxlevel do
      s.writeqword(element.valuelist[i]);
end;

procedure t_pointerscan_controller.load_path_queue_element_from_stream(s: Tstream;
  element: p_path_queue_element);
var
  i: integer;
begin
  element.startlevel := s.ReadDWord;
  element.valuetofind := s.ReadQWord;

  if length(element.tempresults) < maxlevel + 1 then
    setlength(element.tempresults, maxlevel + 1);

  for i := 0 to maxlevel do
    element.tempresults[i] := s.ReadDWord;

  if no_loop then
  begin
    if length(element.valuelist) < maxlevel + 1 then
      setlength(element.valuelist, maxlevel + 1);

    for i := 0 to maxlevel do
      element.valuelist[i] := s.ReadQWord;
  end;
end;

function t_pointerscan_controller.get_path_queue_element_size: integer;
begin
  if no_loop then
    Result := sizeof(dword) + sizeof(qword) + sizeof(dword) * (maxlevel + 1) + sizeof(qword) * (maxlevel + 1)
  else
    Result := sizeof(dword) + sizeof(qword) + sizeof(dword) * (maxlevel + 1);
end;

procedure t_pointerscan_controller.eat_from_overflow_queue_if_needed;
var
  i: integer;
  oi: integer;
  paths_to_copy: integer;
  listsize, valuelistsize: integer;
begin
  if (pathqueuelength = MAXQUEUESIZE) or (length(overflowqueue) = 0) then exit;

  overflowqueuecs.enter;
  try
    if (length(overflowqueue) > 0) and (pathqueuelength < MAXQUEUESIZE - 1) then
    begin
      listsize := sizeof(dword) * (maxlevel + 1);
      valuelistsize := sizeof(qword) * (maxlevel + 1);

      pathqueue_cs.enter;

      try
        paths_to_copy := min(length(overflowqueue), (MAXQUEUESIZE - pathqueuelength));
        if paths_to_copy > 0 then
        begin
          for i := pathqueuelength to pathqueuelength + paths_to_copy - 1 do
          begin

            oi := length(overflowqueue) - 1 - (i - pathqueuelength);
            path_queue[i].startlevel := overflowqueue[oi].startlevel;
            path_queue[i].valuetofind := overflowqueue[oi].valuetofind;

            copymemory(@path_queue[i].tempresults[0], @overflowqueue[oi].tempresults[0], listsize);
            if no_loop then
              copymemory(@path_queue[i].valuelist[0], @overflowqueue[oi].valuelist[0],
                valuelistsize);
          end;

          Inc(pathqueuelength, paths_to_copy);
          {$ifdef windows}
          ReleaseSemaphore(pathqueue_semaphore, paths_to_copy, nil);
          {$else}
          pathqueue_semaphore.Release(paths_to_copy);

          {$endif}

        end;

      finally
        pathqueue_cs.leave;
      end;

      setlength(overflowqueue, length(overflowqueue) - paths_to_copy);
    end;

  finally
    overflowqueuecs.leave;
  end;
end;

function t_pointerscan_controller.is_match_to_value(p: pointer): boolean;
begin
  case valuetype of
    vt_dword: Result := pdword(p)^ = valuescandword;
    vt_single: Result := (psingle(p)^ >= valuescansingle) and (psingle(p)^ <= valuescansinglemax);
    vt_double: Result := (pdouble(p)^ >= valuescandouble) and (pdouble(p)^ <= valuescandoublemax);
    else
      Result := False;
  end;
end;

type
  t_scan_data_writer = class(tthread)
  private
  public
    progressbar: TProgressbar;
    filename: string;
    pointerlisthandler: t_reverse_pointer_list_handler;
    procedure Execute; override;
  end;

procedure t_scan_data_writer.Execute;
var
  f: TFileStream;
  cs: Tcompressionstream;
begin
  f := tfilestream.Create(filename, fmCreate);
  cs := Tcompressionstream.Create(clfastest, f);
  pointerlisthandler.exportToStream(cs, progressbar);
  cs.Free;
  f.Free;
end;

procedure t_pointerscan_controller.setup_queue_for_resume;
var
  f: TFileStream;
  offsetcountperlist: integer;

  i, j, k: integer;

  added_to_queue: integer;

  tempentry: t_path_queue_element;

  tempfix: integer;
  listsize, valuelistsize: integer;

  ml: integer;
begin

  f := tfilestream.Create(filename + '.resume.queue', fmOpenRead or fmShareDenyNone);
  ml := f.ReadDWord;

  if ml <> maxlevel then raise Exception.Create(rs_psc_invalid_queue_file);

  listsize := sizeof(dword) * (maxlevel + 1);
  valuelistsize := sizeof(qword) * (maxlevel + 1);

  offsetcountperlist := maxlevel;

  overflowqueuecs.enter;
  pathqueue_cs.enter;
  try
    try

      while f.Position < f.Size do
      begin
        i := length(overflowqueue);
        setlength(overflowqueue, length(overflowqueue) + 1);
        if f.Read(overflowqueue[i].valuetofind, sizeof(overflowqueue[i].valuetofind)) > 0 then
        begin
          f.Read(overflowqueue[i].startlevel, sizeof(overflowqueue[i].startlevel));

          if overflowqueue[i].startlevel > offsetcountperlist then
          begin
            j := f.Position;
            raise Exception.Create(rs_invalid_data + IntToStr(f.position));
          end;

          setlength(overflowqueue[i].tempresults, maxlevel + 1);
          f.Read(overflowqueue[i].tempresults[0], listsize);

          if no_loop then
          begin
            setlength(overflowqueue[i].valuelist, maxlevel + 1);
            f.Read(overflowqueue[i].valuelist[0], valuelistsize);
          end;
        end;

      end;

      for i := 0 to length(overflowqueue) - 2 do
      begin
        for j := i to length(overflowqueue) - 1 do
        begin
          if overflowqueue[i].startlevel > overflowqueue[j].startlevel then
          begin
            tempentry := overflowqueue[j];
            overflowqueue[j] := overflowqueue[i];
            overflowqueue[i] := tempentry;
          end;
        end;
      end;

      added_to_queue := 0;
      try

        for i := length(overflowqueue) - 1 downto 0 do
        begin
          if pathqueuelength < MAXQUEUESIZE then
          begin
            path_queue[pathqueuelength] := overflowqueue[i];
            Inc(pathqueuelength);

            overflowqueue[i].tempresults[0] := $cece;
            Inc(added_to_queue);

          end else
            break;
        end;
      except
        on e: Exception do
        begin
          OutputDebugString('TPointerscanController.SetupQueueForResume Error:' + e.message);
          setlength(overflowqueue, 0);
          raise;
        end;
      end
    finally
      setlength(overflowqueue, length(overflowqueue) - added_to_queue);
      {$ifdef windows}
      ReleaseSemaphore(pathqueue_semaphore, added_to_queue, nil);
      {$else}
      pathqueue_semaphore.Release(added_to_queue);
      {$endif}
    end;

  finally
    pathqueue_cs.leave;
    overflowqueuecs.leave;
    f.Free;
  end;

end;

procedure t_pointerscan_controller.save_and_clear_queue(s: TStream);
var
  i: integer;
  pathslocked: boolean;

  v: qword;
  l: integer;
  listsize, valuelistsize: integer;
begin
  if s = nil then exit;

  listsize := sizeof(dword) * (maxlevel + 1);
  valuelistsize := sizeof(qword) * (maxlevel + 1);

  if pathqueuelength > 0 then
  begin
    pathqueue_cs.enter;
    try

      for i := 0 to pathqueuelength - 1 do
      begin
        v := path_queue[i].valuetofind;
        l := path_queue[i].startlevel;
        s.Write(v, sizeof(v));
        s.Write(l, sizeof(l));
        s.Write(path_queue[i].tempresults[0], listsize);

        if no_loop then
          s.Write(path_queue[i].valuelist[0], valuelistsize);
      end;

      for i := 0 to length(overflowqueue) - 1 do
      begin
        v := overflowqueue[i].valuetofind;
        l := overflowqueue[i].startlevel;
        s.Write(v, sizeof(v));
        s.Write(l, sizeof(l));
        s.Write(overflowqueue[i].tempresults[0], listsize);

        if no_loop then
          s.Write(overflowqueue[i].valuelist[0], valuelistsize);
      end;

      setlength(overflowqueue, 0);

      i := pathqueuelength;
      pathqueuelength := 0;
      {$ifdef windows}
      ReleaseSemaphore(pathqueue_semaphore, i, nil);
      {$else}
      pathqueue_semaphore.Release(i);
      {$endif}

    finally
      pathqueue_cs.Leave;
    end;

  end;

end;

procedure t_pointerscan_controller.reversescan;
var
  i, j: integer;
  alldone: boolean;

  currentaddress: ptrUint;
  added_to_queue: boolean;

  valuefinder: t_value_finder;

  savedqueue: TFilestream;
  scandatawriter: t_scan_data_writer;

  terminated_time: qword;

  cs: Tcompressionstream;
  s: TFileStream;
  overflowqueuebuffer: t_dyn_path_queue;
  overfloqeueuebufferpos: integer;
  oldstart: integer;

  procedure handle_network;
  begin
    if not use_loaded_pointermap then
    begin

      childnodescs.Enter;
      try
        loaded_pointermap_filename := self.filename + '.scandata';
        s := TFileStream.Create(loaded_pointermap_filename, fmCreate);
        try
          cs := Tcompressionstream.Create(clfastest, s);
          try
            pointerlisthandler.exportToStream(cs);
          finally
            cs.Free;
          end;
        finally
          s.Free;
        end;
      finally
        childnodescs.leave;
      end;

      use_loaded_pointermap := True;
    end;

    wait_for_and_handle_network_event;
  end;

  procedure create_writer_and_queue;
  begin
    if scandatawriter = nil then
    begin
      scandatawriter := t_scan_data_writer.Create(True);
      scandatawriter.progressbar := progressbar;
      scandatawriter.filename := filename + '.resume.scandata';
      scandatawriter.pointerlisthandler := pointerlisthandler;
      scandatawriter.Start;
    end;

    if savedqueue = nil then
    begin
      savedqueue := TFileStream.Create(filename + '.resume.queue', fmCreate);
      savedqueue.WriteDWord(maxlevel);
    end;
  end;

begin
  terminated_time := 0;

  savedqueue := nil;
  scandatawriter := nil;

  alldone := False;

  try
    if maxlevel > 0 then
    begin

      if (initializer) then
      begin

        fstarttime := gettickcount64;

        if Self.find_value_instead_of_address then
        begin
          overfloqeueuebufferpos := 0;
          setlength(overflowqueuebuffer, 128);
          for i := 0 to 127 do
          begin
            overflowqueuebuffer[i].startlevel := 0;
            setlength(overflowqueuebuffer[i].tempresults, maxlevel + 1);
            setlength(overflowqueuebuffer[i].valuelist, maxlevel + 1);
          end;

          ValueFinder := t_value_finder.Create(startaddress, stop_address);
          ValueFinder.alligned := not unalligned;
          ValueFinder.valuetype := valuetype;
          ValueFinder.valuescandword := valuescandword;
          ValueFinder.valuescansingle := valuescansingle;
          ValueFinder.valuescandouble := valuescandouble;
          ValueFinder.valuescansinglemax := valuescansinglemax;
          ValueFinder.valuescandoublemax := valuescandoublemax;

          currentaddress := ptrUint(ValueFinder.FindValue(startaddress));
          while (not terminated) and (currentaddress > 0) do
          begin

            added_to_queue := False;

            if pathqueuelength < MAXQUEUESIZE - 1 then
            begin
              pathqueue_cs.enter;

              if pathqueuelength < MAXQUEUESIZE - 1 then
              begin
                path_queue[pathqueuelength].startlevel := 0;
                path_queue[pathqueuelength].valuetofind := currentaddress;
                Inc(pathqueuelength);
                added_to_queue := True;

                {$ifdef windows}
                ReleaseSemaphore(pathqueue_semaphore, 1, nil);
                {$else}
                pathqueue_semaphore.Release;
                {$endif}
              end;

              pathqueue_cs.leave;
            end;

            if (not added_to_queue) and (not terminated) then
            begin

              overflowqueuebuffer[overfloqeueuebufferpos].valuetofind := currentaddress;
              Inc(overfloqeueuebufferpos);
              if overfloqeueuebufferpos >= 128 then
              begin
                overflowqueuecs.enter;
                oldstart := length(overflowqueue);
                setlength(overflowqueue, length(overflowqueue) + 128);
                for i := 0 to 127 do
                  overflowqueue[oldstart + i] := overflowqueuebuffer[i];

                overflowqueuecs.leave;
              end;

            end;

            if unalligned then
              currentaddress := ValueFinder.FindValue(currentaddress + 1)
            else
              currentaddress := ValueFinder.FindValue(currentaddress + 4);

          end;

          overflowqueuecs.enter;
          oldstart := length(overflowqueue);
          setlength(overflowqueue, length(overflowqueue) + length(overflowqueuebuffer));
          for i := 0 to length(overflowqueuebuffer) - 1 do
            overflowqueue[oldstart + i] := overflowqueuebuffer[i];

          overflowqueuecs.leave;

          valuefinder.Free;
        end
        else
        begin

          if resumescan then
          begin
            setup_queue_for_resume;
          end
          else
          begin

            pathqueue_cs.enter;
            path_queue[pathqueuelength].startlevel := 0;
            path_queue[pathqueuelength].valuetofind := self.automaticaddress;
            Inc(pathqueuelength);
            pathqueue_cs.Leave;
            {$ifdef windows}
            ReleaseSemaphore(pathqueue_semaphore, 1, nil);
            {$else}
            pathqueue_semaphore.Release;
            {$endif}
          end;

        end;

      end;

      while (not alldone) do
      begin
        {$ifdef windows}
        out_of_disk_space:=get_disk_free_from_path(filename)<64*1024*1024*length(localscanners);
        {$else}
        out_of_disk_space := False;
        {$endif}

        if haserror then
          break;

        if Terminated then
        begin

          for i := 0 to length(localscanners) - 1 do
          begin
            localscanners[i].savestate := savestate;
            localscanners[i].stop := True;
            localscanners[i].Terminate;
          end;

          if terminated and savestate then
            create_writer_and_queue;

          if terminated_time = 0 then
            terminated_time := GetTickCount64;

          if GetTickCount64 > terminated_time + 10000 then
          begin
            if messagebox(0, 'The pointerscanner seems to take a long time to terminate. Force it?',
              'Pointerscan Timeout', MB_YESNO) = idYes then break;

            terminated_time := GetTickCount;

          end;

        end;

        eat_from_overflow_queue_if_needed;

        if has_network_responsibility then
          handle_network
        else
        begin
          if terminated and savestate then
            sleep(10)
          else
            sleep(500);
        end;

        if ((not alldone) and (pathqueuelength = 0)) or terminated then
        begin

          eat_from_overflow_queue_if_needed;

          pathqueue_cs.Enter;
          if not terminated then
          begin
            if pathqueuelength = 0 then
              alldone := isdone
            else
              alldone := False;
          end
          else
            alldone := local_scanners_done and children_done;

          if terminated and savestate then
          begin
            create_writer_and_queue;
            save_and_clear_queue(savedqueue);
          end;

          pathqueue_cs.Leave;
        end;

      end;

    end;

    localscanners_cs.Enter;
    for i := 0 to length(localscanners) - 1 do
    begin

      localscanners[i].terminate;
      localscanners[i].stop := True;
    end;
    localscanners_cs.Leave;

    localscanners_cs.enter;
    try
      for i := 0 to length(localscanners) - 1 do
      begin
        localscanners[i].WaitFor;

        localscanners[i].Free;
        localscanners[i] := nil;
      end;

      setlength(localscanners, 0);

    finally
      localscanners_cs.Release;
    end;

    if terminated and savestate then
      save_and_clear_queue(savedqueue);

    if not savestate then
    begin

      DeleteFile(filename + '.resume.queue');
      DeleteFile(filename + '.resume.config');
      DeleteFile(filename + '.resume.scandata');
    end;

  finally
    if savedqueue <> nil then
      FreeAndNil(savedqueue);

    if scandatawriter <> nil then
    begin
      scandatawriter.WaitFor;
      FreeAndNil(scandatawriter);
    end;

    if assigned(f_on_scan_done) then
      f_on_scan_done(self, True, errorstring);

  end;

  terminate;
end;

function t_pointerscan_controller.get_max_bit_count(absolutemaxvalue: dword;
  Signed: boolean): dword;
var
  bitcount: integer;
  mask: dword;
begin
  mask := 0;
  bitcount := 0;
  while absolutemaxvalue > 0 do
  begin
    Inc(bitcount);
    mask := (mask shl 1) or 1;
    absolutemaxvalue := absolutemaxvalue shr 1;
  end;

  if Signed then
  begin
    Inc(bitcount);
    mask := (mask shl 1) or 1;
  end;

  Result := bitcount;
end;

procedure t_pointerscan_controller.worker_exception(Sender: TObject);
var
  i: integer;
begin
  if localscanners_cs.TryEnter then
  begin
    for i := 0 to length(localscanners) - 1 do
      localscanners[i].Terminate;

    if not haserror then
    begin
      haserror := True;
      errorstring := t_pointerscan_worker(Sender).errorstring;
    end;

    localscanners_cs.leave;
  end;
end;

function t_pointerscan_controller.upload_results(decompressedsize: integer;
  s: tmemorystream): boolean;
begin
  Result := False;

  if parentcs.tryEnter then
  begin
    try

      if parent.socket = nil then
      begin
        OutputDebugString('Uploadresults called but parent.socket=nil');
        if orphaned_since = 0 then
        begin
          Result := True;
          OutputDebugString('The parent has been abandoned. Discarding the results');
        end;

        exit;
      end;

      if parent.scanid <> currentscanid then
      begin
        OutputDebugString('upload results: parent.scanid<>currentscanid');
        exit;
      end;

      if currentscanhasended and (not savestate) then
      begin
        OutputDebugString('Curent scan has ended and savestate=true');
        Result := True;
        exit;
      end;

      try
        s.position := 0;
        parent.socket.WriteByte(PSCMD_CANUPLOADRESULTS);
        parent.socket.flush_writes;

        if parent.socket.ReadByte = 1 then
        begin

          parent.socket.WriteByte(PSCMD_UPLOADRESULTS);
          parent.socket.WriteDWord(currentscanid);
          parent.socket.WriteDWord(s.size);
          parent.socket.WriteDWord(decompressedsize);
          parent.socket.CopyFrom(s, s.size);
          parent.socket.flush_writes;

          if parent.socket.ReadByte <> 0 then
            raise Exception.Create('Invalid reply from PSCMD_UPLOADRESULTS');

          Result := True;

        end;
      except
        on e: Exception do
          handle_parent_exception(e.Message);
      end;

      s.position := 0;
    finally
      parentcs.leave;
    end;
  end;
end;

procedure t_pointerscan_controller.acceptConnection;
{$ifdef windows}
var
  client: TSockAddrIn;
  size: integer;
  s: Tsocket;
  es: Tsocket;
  cehandshakesignature: byte;
  passwordsize: byte;
  password: string;
  connectiontype: byte;
  nonblockingmode: u_long;

  ss: TSocketStream;
{$endif}
begin

  {$ifdef windows}
  ZeroMemory(@client, sizeof(client));
  size:=sizeof(client);
  s:=fpaccept(listensocket, @client, @size);

  OutputDebugString('Incoming connection from '+inttostr(byte(client.sin_addr.S_un_b.s_b1))
                                                +'.'+inttostr(byte(client.sin_addr.S_un_b.s_b2))
                                                +'.'+inttostr(byte(client.sin_addr.S_un_b.s_b3))
                                                +'.'+inttostr(byte(client.sin_addr.S_un_b.s_b4))
);

  if s=tsocket(SOCKET_ERROR) then
  begin
    OutputDebugString('s==INVALID_SOCKET');
    OutputDebugString('lasterror='+inttostr(socketerror));
    exit;
  end;

{$ifdef windows}
  nonblockingmode:=1;
  ioctlsocket(s, longint(FIONBIO), nonblockingmode);
{$else}
  fcntl(fSocket, F_SETFL, fcntl(socketfd, F_GETFL, 0) | O_NONBLOCK);
{$endif}

  ss:=TSocketStream.create(s, false);

  try
    try
      cehandshakesignature:=ss.ReadByte;
      if cehandshakesignature<>$ce then
        raise t_socket_exception.create(rs_psc_invalid_handshake_signature);

      password:=ss.read_ansi_string8;
      connectiontype:=ss.ReadByte;

      if connectiontype=0 then
      begin
        if not allow_incoming_parent then
          raise exception.create(rs_psca_parent_tried_to_connect);

        if parentpassword<>password then
          raise t_socket_exception.create(rs_psc_invalid_parent_password);
      end
      else
      if connectiontype=1 then
      begin
        if not allow_incoming_children then
          raise exception.create(rs_psca_child_tried_to_connect);

        if childpassword<>password then
          raise t_socket_exception.create(rs_psc_invalid_child_password);
      end
      else
        raise exception.create(rs_psc_invalid_message);

      ss.WriteByte(0);
      ss.flush_writes;
    finally
      ss.free;
    end;

    connector_connect(self, s, connectiontype=1, nil);

  except
    on e: exception do
    begin
      outputdebugstring('Error while accepting connection:'+e.message);
      closehandle(s);
    end;
  end;
  {$endif}
end;

procedure t_pointerscan_controller.disconnect_child(childid: integer; force: boolean);
var
  i: integer;
begin
  childnodescs.Enter;
  try
    for i := 0 to length(childnodes) - 1 do
      if childnodes[i].childid = childid then
      begin
        childnodes[i].i_connected_to := False;
        if force then
          handle_child_exception(i, 'forced disconnect')
        else
        begin
          childnodes[i].take_paths_and_disconnect := True;
          childnodes[i].terminating := True;
        end;

      end;

  finally
    childnodescs.leave;
  end;
end;

procedure t_pointerscan_controller.wait_for_and_handle_network_event;
{$ifdef windows}
var
  count: integer;
  i,j: integer;
  readfds: TFDSet;
  maxfd: Tsocket;
  sockets: array of Tsocket;

  timeout: TTimeVal;

  checkedallsockets: boolean;

  idle: boolean;
{$endif}
begin

  {$ifdef windows}
  eat_from_overflow_queue_if_needed;

  if not initializer then
  begin
    idle:=isIdle;
    if idle and (not wasidle) then
    begin
      wasidle:=idle;
      if parent_updater<>nil then
        parent_updater.trigger_now;
    end
    else
      wasidle:=idle;
  end;

  if (listensocket=INVALID_SOCKET) and (length(childnodes)=0) then
  begin
    sleep(500);
    exit;
  end;

  zeromemory(@readfds, sizeof(TFDSet));
  if listensocket<>INVALID_SOCKET then
  begin
    FD_SET(listensocket, readfds);
    maxfd:=listensocket;
  end
  else
    maxfd:=0;

  i:=0;
  checkedallsockets:=false;
  while not checkedallsockets do
  begin
    childnodescs.Enter;
    try
      while i<length(childnodes) do
      begin

        if (childnodes[i].scandatauploader<>nil) and (childnodes[i].scandatauploader.Finished) then
          freeandnil(childnodes[i].scandatauploader);

        if (childnodes[i].scanresult_downloader<>nil) and (childnodes[i].scanresult_downloader.Finished) then
          freeandnil(childnodes[i].scanresult_downloader);

        if (childnodes[i].socket<>nil) and (childnodes[i].scandatauploader=nil) and (childnodes[i].scanresult_downloader=nil) then
        begin

          FD_SET(childnodes[i].socket.sockethandle, readfds);
          if readfds.fd_count=FD_SETSIZE then break;

          if maxfd<childnodes[i].socket.sockethandle then
            maxfd:=childnodes[i].socket.sockethandle;
        end;
        inc(i);
      end;

      checkedallsockets:=i>=length(childnodes);
    finally
      childnodescs.leave;
    end;

    count:=readfds.fd_count;

    if count>0 then
    begin
      timeout.tv_sec:=0;
      timeout.tv_usec:=500000 div (1+(length(childnodes) div FD_SETSIZE));
      j:=select(maxfd, @readfds, nil, nil, @timeout);
    end
    else
    begin
      sleep(500);
      j:=-1;
    end;

    if j<>-1 then
    begin
      if (listensocket<>INVALID_SOCKET) and FD_ISSET(listensocket, readfds) then
        acceptConnection;

      childnodescs.Enter;
      try
        i:=0;
        while i<length(childnodes) do
        begin
          if (childnodes[i].socket<>nil) and FD_ISSET(childnodes[i].socket.sockethandle, readfds) then
          begin
            try
              handle_child_message(i);
            except
              on e:exception do
                handle_child_exception(i, e.message);
            end;
          end;

          {$ifndef DEBUGPROTOCOL}
          if (childnodes[i].socket<>nil) and (childnodes[i].scandatauploader=nil) and (childnodes[i].last_update_received<>0) and (GetTickCount64-childnodes[i].last_update_received>120000) then
            handle_child_exception(i, rs_no_update_from_the_client_for_over120_sec);
          {$endif}

          inc(i);
        end;

      finally
        childnodescs.leave;
      end;

    end;

    FD_ZERO(readfds);
    maxfd:=0;
  end;

  i:=0;
  childnodescs.enter;
  try

    while i<length(childnodes) do
    begin
      if childnodes[i].socket=nil then
      begin
        if not childnodes[i].trusted then
        begin
          if gettickcount64>childnodes[i].missing_since+30*60*1000 then
            childnodes[i].missing_since:=0;
        end
        else
        begin
          if gettickcount64>childnodes[i].missing_since+1200*60*1000 then
            childnodes[i].missing_since:=0;
        end;

        if childnodes[i].missing_since=0 then
        begin

          inc(f_total_paths_evaluated_by_erased_children,  childnodes[i].total_paths_evaluated);
          inc(f_total_results_received, childnodes[i].results_found);

          if childnodes[i].scandatauploader<>nil then
          begin
            childnodes[i].scandatauploader.Terminate;
            childnodes[i].scandatauploader.WaitFor;
            childnodes[i].scandatauploader.Free;
          end;

          if childnodes[i].scanresult_downloader<>nil then
          begin
            childnodes[i].scanresult_downloader.Terminate;
            childnodes[i].scanresult_downloader.WaitFor;
            childnodes[i].scanresult_downloader.Free;
          end;

          if not childnodes[i].trusted then
          begin

            append_dynamic_path_queue_to_overflow_queue(childnodes[i].nontrustedlastpaths);
            setlength(childnodes[i].nontrustedlastpaths,0);
          end;

          if childnodes[i].resultstream<>nil then
            freeandnil(childnodes[i].resultstream);

          for j:=i to length(childnodes)-2 do
            childnodes[j]:=childnodes[j+1];

          setlength(childnodes, length(childnodes)-1);

          continue;
        end;
      end;
      inc(i);
    end;

  finally
    childnodescs.Leave;
  end;
  {$endif}
end;

procedure t_pointerscan_controller.handle_parent_exception(error: string);
var
  shouldreconnect: boolean;
  host, password: string;
  port: word;
  i: integer;
  abandonparent: boolean;
begin
  OutputDebugString('Parent error: ' + error);
  shouldreconnect := False;
  parentcs.enter;

  try
    if parent.socket <> nil then
      FreeAndNil(parent.socket);

    if parent.i_connected_to then
    begin

      shouldreconnect := True;
      host := parent.connectdata.ip;
      password := parent.connectdata.password;
      port := parent.connectdata.port;
    end;
  finally
    parentcs.leave;
  end;

  if shouldreconnect then
  begin
    become_child_of_node(host, port, password);
    OutputDebugString('Going to reconnect to parent');
  end;

  abandonparent := currentscanhasended;
  if abandonparent then
  begin
    localscanners_cs.enter;
    try
      for i := 0 to length(localscanners) - 1 do
        if localscanners[i].has_results_pending then
        begin
          OutputDebugString('Not going to abandon the parent because a worker has results for it');
          abandonparent := False;
          break;
        end;
    finally
      localscanners_cs.leave;
    end;

  end;

  if abandonparent then
  begin
    OutputDebugString('Abandoning this parent');
    orphaned_since := 0;
  end
  else
  begin
    orphaned_since := GetTickCount64;
    OutputDebugString('Keeping this parent');
  end;

end;

procedure t_pointerscan_controller.handle_parent_queue_exception(index: integer; error: string);
var
  i: integer;
  shouldreconnect: boolean;
  host, password: string;
  port: word;
begin
  OutputDebugString('ParentQueue error: ' + error);
  shouldreconnect := False;

  parentcs.enter;
  try
    if parentqueue[index].socket <> nil then
      FreeAndNil(parentqueue[index].socket);

    if parentqueue[index].i_connected_to then
    begin
      shouldreconnect := True;
      host := parentqueue[index].connectdata.ip;
      password := parentqueue[index].connectdata.password;
      port := parentqueue[index].connectdata.port;
    end;

    for i := index + 1 to length(parentqueue) - 2 do
      parentqueue[i] := parentqueue[i + 1];

    setlength(parentqueue, length(parentqueue) - 1);
  finally
    parentcs.leave;
  end;

  if shouldreconnect then
    become_child_of_node(host, port, password);
end;

procedure t_pointerscan_controller.handle_child_exception(index: integer; error: string);
var
  shouldreconnect: boolean;
  host, password: string;
  port: word;
  trusted: boolean;
begin
  OutputDebugString('Child error: ' + error);
  shouldreconnect := False;

  childnodescs.Enter;
  try
    if childnodes[index].socket <> nil then
      FreeAndNil(childnodes[index].socket);

    if (currentscanhasended and childnodes[index].idle) or
      (not childnodes[index].has_received_scandata) then
      childnodes[index].missing_since := 0
    else
      childnodes[index].missing_since := GetTickCount64;

    childnodes[index].Error := error;

    if childnodes[index].i_connected_to then
    begin
      shouldreconnect := True;
      host := childnodes[index].connectdata.ip;
      password := childnodes[index].connectdata.password;
      port := childnodes[index].connectdata.port;
      trusted := childnodes[index].trusted;
    end;

  finally
    childnodescs.Leave;
  end;

  if shouldreconnect then
    become_parent_of_node(host, port, password, trusted);
end;

procedure t_pointerscan_controller.handle_child_message(index: integer);
var
  command: byte;
  s: TSocketStream;
  canreconnect: boolean;
begin
  s := childnodes[index].socket;
  if s <> nil then
  begin
    command := s.ReadByte;
    case command of
      PSCMD_HELLO: raise Exception.Create(rs_pschello_after_initializtion);
      PSCMD_YOUREINTHEQUEUE: handle_queue_message(index);
      PSCMD_UPDATESTATUS: handle_update_status_message(index);
      PSCMD_AMITRUSTED: s.WriteByte(ifthen(childnodes[index].trusted, 1, 0));
      PSCMD_SENDPATHS: handle_send_paths_message(index);
      PSCMD_CANUPLOADRESULTS: handle_can_upload_results_message(index);
      PSCMD_UPLOADRESULTS: handle_upload_results_message(index);
      PSCMD_PREPAREFORMYTERMINATION:
      begin
        childnodes[index].terminating := True;
        childnodes[index].socket.WriteByte(0);
        childnodes[index].socket.flush_writes;
      end;

      PSCMD_GOODBYE: handle_goodbye_message(index);
      else
        raise Exception.Create(rs_psc_invalid_message_received);
    end;
  end;
end;

procedure t_pointerscan_controller.handle_queue_message(index: integer);
var
  s: TSocketStream;
begin
  OutputDebugString(childnodes[index].ip + ' : HandleQueueMessage');

  s := childnodes[index].socket;

  childnodes[index].queued := True;
  childnodes[index].queuepos := s.ReadDWord;
  childnodes[index].queuesize := s.ReadDword;

  s.WriteByte(0);
  s.flush_writes;
end;

procedure t_pointerscan_controller.handle_goodbye_message(index: integer);
var
  canreconnect: boolean;
begin
  canreconnect := childnodes[index].socket.ReadByte = 1;
  FreeAndNil(childnodes[index].socket);
  childnodes[index].missing_since := 0;

  if (connector <> nil) and childnodes[index].i_connected_to and canreconnect then
    connector.AddConnection(childnodes[index].connectdata.ip,
      childnodes[index].connectdata.port, childnodes[index].connectdata.password,
      False, childnodes[index].trusted);
end;

procedure t_pointerscan_controller.handle_can_upload_results_message(index: integer);
begin
  OutputDebugString(childnodes[index].ip + ' : HandleCanUploadResultsMessage');

  childnodes[index].socket.WriteByte(ifthen(childnodes[index].scanresult_downloader = nil, 1, 0));
  childnodes[index].socket.flush_writes;
end;

procedure t_pointerscan_controller.handle_upload_results_message(index: integer);
begin
  OutputDebugString(childnodes[index].ip + ' : HandleCanUploadResultsMessage');

  if childnodes[index].scanresult_downloader <> nil then
    raise Exception.Create(rs_psc_the_child_tried_to_send_me_results_while_i_was_still_busy);

  childnodes[index].scanresult_downloader :=
    t_scan_result_downloader.Create(self, childnodes[index].childid);

end;

procedure t_pointerscan_controller.handle_send_paths_message(index: integer);
var
  child: p_pointerscancontrollerchild;
  Count: dword;
  paths: t_dyn_path_queue;

  ms: Tmemorystream;
  i: integer;
begin
  child := @childnodes[index];

  OutputDebugString(child.ip + ' : HandleSendPathsMessage');
  Count := child.socket.ReadDWord;

  if (currentscanhasended and savestate) or child.trusted or child.terminating then
  begin

    if integer(Count) < 0 then raise Exception.Create(
        rs_psc_the_child_tried_to_send_a_negative_amount);
    if Count > 65536 then raise Exception.Create(
        rs_psc_the_child_tried_to_send_more_paths_at_once_than_allowed);

    setlength(paths, Count);
    if Count > 0 then
    begin

      ms := TMemoryStream.Create;
      try
        ms.CopyFrom(child.socket, get_path_queue_element_size * Count);
        ms.Position := 0;
        for i := 0 to length(paths) - 1 do
          load_path_queue_element_from_stream(ms, @paths[i]);
      finally
        ms.Free;
      end;

      append_dynamic_path_queue_to_overflow_queue(paths);
    end;

    child.socket.WriteByte(0);
  end
  else
    child.socket.WriteByte(1);

  child.socket.flush_writes;
end;

procedure t_pointerscan_controller.build_path_list_for_transmission(
  var paths: t_dyn_path_queue; Count: integer; include_very_good_path: boolean);
var
  actualcount: integer;
  c: integer;
  start: integer;
  i: integer;
begin
  if Count < 0 then
    Count := 0;

  if Count > 65535 then
    Count := 65535;

  setlength(paths, Count);
  actualcount := 0;

  if include_very_good_path then
  begin
    pathqueue_cs.enter;
    try
      if (pathqueuelength > 0) then
      begin

        {$ifdef windows}
        if WaitForSingleObject(pathqueue_semaphore, 0)=WAIT_OBJECT_0 then
        {$else}
        if pathqueue_semaphore.TryAcquire then
        {$endif}
        begin
          paths[actualcount] := path_queue[0];

          for i := 0 to pathqueuelength - 2 do
            path_queue[i] := path_queue[i + 1];

          setlength(path_queue[pathqueuelength - 1].tempresults, maxlevel + 1);
          if no_loop then
            setlength(path_queue[pathqueuelength - 1].valuelist, maxlevel + 1);

          Dec(pathqueuelength);

          Inc(actualcount);
        end;

      end;

    finally
      pathqueue_cs.leave;
    end;

  end;

  if actualcount >= Count then exit;

  c := 0;
  overflowqueuecs.enter;
  try
    for i := length(overflowqueue) - 1 downto 0 do
    begin
      paths[actualcount] := overflowqueue[i];
      Inc(actualcount);
      Inc(c);

      if actualcount >= Count then break;
    end;

    setlength(overflowqueue, length(overflowqueue) - c);
    if actualcount >= Count then exit;

  finally
    overflowqueuecs.leave;
  end;

  if actualcount < Count then
  begin
    c := 0;
    pathqueue_cs.enter;
    try

      start := pathqueuelength - 1;
      for i := start downto 0 do
      begin
        {$ifdef windows}
        if WaitForSingleObject(pathqueue_semaphore, 0)=WAIT_OBJECT_0 then
        {$else}
        if pathqueue_semaphore.TryAcquire then
        {$endif}
        begin
          paths[actualcount] := path_queue[i];

          setlength(path_queue[i].tempresults, maxlevel + 1);
          if no_loop then
            setlength(path_queue[i].valuelist, maxlevel + 1);

          Inc(actualcount);
          Dec(pathqueuelength);
        end;

        if actualcount >= Count then exit;
      end;

    finally
      pathqueue_cs.Leave;
    end;
  end;

  if actualcount < Count then
    setlength(paths, actualcount);
end;

procedure t_pointerscan_controller.handle_update_status_message_request_paths_from_child(
  child: p_pointerscancontrollerchild; Count: integer);
var
  paths: t_dyn_path_queue;
  buf: Tmemorystream;
  i: integer;
begin

  with child^.socket do
  begin
    WriteByte(PSUPDATEREPLYCMD_GIVEMEYOURPATHS);
    WriteDword(Count);
    flush_writes;

    Count := ReadDWord;

    if Count > 65536 then
      raise Exception.Create(rs_psc_the_child_tried_to_send_more_paths_than_allowed_after_a_request);

    setlength(paths, Count);

    if Count > 0 then
    begin
      buf := TMemoryStream.Create;
      try
        buf.CopyFrom(child^.socket, get_path_queue_element_size * Count);

        buf.position := 0;
        for i := 0 to Count - 1 do
          load_path_queue_element_from_stream(buf, @paths[i]);
      finally
        buf.Free;
      end;

      append_dynamic_path_queue_to_overflow_queue(paths);
    end;
  end;

  eat_from_overflow_queue_if_needed;
end;

function t_pointerscan_controller.send_paths_to_parent: integer;
var
  paths: t_dyn_path_queue;
  i: integer;
begin
  Result := 0;

  if parent.socket = nil then exit;

  if (get_total_path_queue_size > 0) and (currentscanhasended or parent.knows_i_am_terminating) then
  begin
    build_path_list_for_transmission(paths, 1000, False);
    if length(paths) = 0 then exit;

    parentcs.enter;
    try
      if parent.socket <> nil then
      begin
        parent.socket.WriteByte(PSCMD_SENDPATHS);
        parent.socket.WriteDWord(length(paths));
        for i := 0 to length(paths) - 1 do
          write_path_queue_element_to_stream(parent.socket, @paths[i]);

        parent.socket.flush_writes;
        if parent.socket.ReadByte <> 0 then
          append_dynamic_path_queue_to_overflow_queue(paths)
        else
          Result := length(paths);
      end
      else
        append_dynamic_path_queue_to_overflow_queue(paths);

    finally
      parentcs.leave;
    end;

  end;

end;

procedure t_pointerscan_controller.handle_update_status_message_send_paths_to_child(
  child: p_pointerscancontrollerchild; Count: integer);
var
  paths: t_dyn_path_queue;
  i: integer;
  actualcount: integer;

  c: integer;
begin

  build_path_list_for_transmission(paths, Count, child^.trusted and (child^.totalpathqueuesize = 0));

  try

    with child^.socket do
    begin
      WriteByte(PSUPDATEREPLYCMD_HEREARESOMEPATHS);
      WriteDWord(length(paths));
      for i := 0 to length(paths) - 1 do
        write_path_queue_element_to_stream(child^.socket, @paths[i]);

      flush_writes;

      if ReadByte <> 0 then raise t_socket_exception.Create(
          rs_psc_invalid_result_received_from_psupdatereplycmdherearesomepaths);
    end;

    if not child^.trusted then
    begin
      if not child^.idle then raise Exception.Create(
          rs_psc_for_some_unknown_reason_the_untrusted_child_isnt_idle_anymore);

      child^.nontrustedlastpaths := paths;

      if child^.nontrustedlastpathstime > 0 then
      begin
        if (gettickcount64 - child^.nontrustedlastpathstime) < 1000 * 60 * 5 then
        begin

          Inc(child^.trustlevel);
        end
        else
        begin

          if child^.trustlevel > 0 then
            Dec(child^.trustlevel);
        end;

      end;

      child^.nontrustedlastpathstime := GetTickCount64;
    end;

    Inc(child^.pathqueuesize, length(paths));

    if child^.idle then
      child^.idle := child^.pathqueuesize = 0;

  except

    append_dynamic_path_queue_to_overflow_queue(paths);
    setlength(paths, 0);

    raise;
  end;

end;

procedure t_pointerscan_controller.handle_update_status_message(index: integer);
var
  child: p_pointerscancontrollerchild;
  s: TSocketStream;
  updatemsg: tps_update_status_msg;

  overflowsize: integer;
  localpathcount: integer;
  localscannercount: integer;
  childcount: integer;

  pathstosend: integer;

  saveresults: boolean;
begin

  child := @childnodes[index];
  s := child.socket;

  s.ReadBuffer(updatemsg, sizeof(updatemsg));

  child^.idle := updatemsg.isidle = 1;
  child^.potentialthreadcount := updatemsg.potentialthreadcount;
  child^.actualthreadcount := updatemsg.actualthreadcount;
  child^.total_paths_evaluated := updatemsg.paths_evaluated;
  child^.pathqueuesize := updatemsg.localpathqueuecount;
  child^.totalpathqueuesize := updatemsg.totalpath_queue_count;
  child^.queuesize := updatemsg.queuesize;

  child^.last_update_received := GetTickCount64;

  OutputDebugString(child.ip + ' : HandleUpdateStatusMessage(idle=' + IntToStr(updatemsg.isidle) + ')');

  if initializer and (isidle or terminated) then
  begin
    if not terminated then
      savestate := True;

    currentscanhasended := True;
  end;

  if currentscanhasended or ((not child^.idle) and (updatemsg.currentscanid <> currentscanid)) then
  begin
    OutputDebugString('Telling child current scan has ended.  (currentscanhasended=' +
      BoolToStr(currentscanhasended, 'true', 'false') + ' updatemsg.currentscanid=' +
      IntToStr(updatemsg.currentscanid) + ' currentscanid=' + IntToStr(currentscanid));

    child^.socket.WriteByte(PSUPDATEREPLYCMD_CURRENTSCANHASENDED);

    if currentscanhasended then
    begin
      saveresults := not (terminated and (not savestate));

      if saveresults then
        OutputDebugString('Save the results')
      else
        OutputDebugString('Discard the results');

      child^.socket.WriteByte(ifthen(saveresults, 1, 0));
    end
    else
    begin

      OutputDebugString('Discard the results');
      child^.socket.WriteByte(0);
    end;

    child^.socket.flush_writes;
    if child^.socket.ReadByte <> 0 then
      raise Exception.Create(rs_psc_invalid_reply_for_psupdatereplycmdcurrentscanhasended);

    exit;
  end;

  if (updatemsg.currentscanid <> currentscanid) then
  begin

    assert(child^.idle, rs_psc_child_isnt_idle_while_previously_it_was);
    if child^.idle then
    begin
      child^.scan_data_total_size := 0;
      child^.scan_data_sent := 0;
      child^.scan_data_start_time := 0;
      child^.scanDataUploader := t_scan_data_uploader.Create(self, child.childid);
    end;

    exit;
  end;

  if currentscanid <> 0 then
  begin

    overflowqueuecs.enter;
    overflowsize := length(overflowqueue);
    overflowqueuecs.leave;

    localpathcount := pathqueuelength + overflowsize;

    localscanners_cs.enter;
    localscannercount := length(localscanners);
    localscanners_cs.leave;

    childnodescs.enter;
    childcount := length(childnodes);
    childnodescs.leave;

    if (child^.terminating) then
    begin
      handle_update_status_message_request_paths_from_child(child, min(1000,
        updatemsg.localpathqueuecount));

      if child^.take_paths_and_disconnect and (updatemsg.localpathqueuecount = 0) then
      begin
        handle_child_exception(index, rs_all_paths_received);
      end;

      exit;
    end;

    if (updatemsg.potentialthreadcount > 0) or (updatemsg.localpathqueuecount > 0) then
    begin
      if (child^.trusted) then
      begin

        if (not child^.terminating) then
        begin
          if (updatemsg.potentialthreadcount = 0) and (updatemsg.localpathqueuecount > 0) then
          begin

            handle_update_status_message_request_paths_from_child(child,
              updatemsg.localpathqueuecount);
            exit;
          end;

          if (localscannercount = 0) and (localpathcount > 0) then
          begin

            handle_update_status_message_send_paths_to_child(child, 1 +
              (localpathcount div childcount));
            exit;
          end;

          if (overflowsize > 0) and (updatemsg.localpathqueuecount < MAXQUEUESIZE) then
          begin

            handle_update_status_message_send_paths_to_child(child,
              1 + min(overflowsize, MAXQUEUESIZE) - updatemsg.localpathqueuecount);
            exit;
          end;

          if (updatemsg.localpathqueuecount < (MAXQUEUESIZE div 2)) and
            (localpathcount > (MAXQUEUESIZE div 2)) then
          begin

            handle_update_status_message_send_paths_to_child(child, 1 +
              ((localpathcount - updatemsg.localpathqueuecount) div 2));
            exit;
          end;
        end;

        if (updatemsg.localpathqueuecount > (MAXQUEUESIZE div 2)) and
          (localpathcount < (MAXQUEUESIZE div 2)) then
        begin

          handle_update_status_message_request_paths_from_child(child, 1 +
            ((updatemsg.localpathqueuecount - localpathcount) div 2));
          exit;
        end;

        if (localpathcount = 0) and (localscannercount > 0) then
        begin

          handle_update_status_message_request_paths_from_child(child, 1 +
            (updatemsg.totalpath_queue_count div 2));
          exit;
        end;

      end
      else
      begin

        if child^.idle then
        begin
          handle_update_status_message_send_paths_to_child(child,
            1 + min(child.trustlevel, (localpathcount div 4)));
          exit;
        end;

      end;
    end;
  end;

  child^.socket.WriteByte(PSUPDATEREPLYCMD_EVERYTHINGOK);
  child^.socket.flush_writes;
  if child^.socket.ReadByte <> 0 then
    raise Exception.Create(rs_psc_the_child_didnt_respond_to_psupdatereplycmdeverythingok_as_expected);
end;

procedure t_pointerscan_controller.initialize_compressed_ptr_variables;
var
  f: Tfilestream;
  ds: Tdecompressionstream;
  tempplh: t_reverse_pointer_list_handler;
begin
  if compressedptr then
  begin

    if resumescan then
    begin
      if resume_ptr_file_reader = nil then
        raise Exception.Create(rs_psc_no_resume_ptr_file_reader_present);
      max_bit_count_module_index := resume_ptr_file_reader.max_bit_count_module_index;
      max_bit_count_module_offset := resume_ptr_file_reader.max_bit_count_module_offset;
      max_bit_count_level := resume_ptr_file_reader.max_bit_count_level;
      max_bit_count_offset := resume_ptr_file_reader.max_bit_count_offset;
    end
    else
    begin
      if pointerlisthandler = nil then
      begin

        if pointerlisthandlerfile <> nil then
        begin
          pointerlisthandlerfile.position := 0;

          ds := Tdecompressionstream.Create(pointerlisthandlerfile);
          try
            tempplh := t_reverse_pointer_list_handler.create_from_stream_header_only(ds);
          finally
            ds.Free;
            pointerlisthandlerfile.position := 0;
          end;
        end
        else
        begin
          f := TFileStream.Create(loaded_pointermap_filename, fmOpenRead or fmShareDenyNone);
          try
            ds := Tdecompressionstream.Create(f);
            try
              tempplh := t_reverse_pointer_list_handler.create_from_stream_header_only(ds);
            finally
              ds.Free;
            end;
          finally
            f.Free;
          end;
        end;
      end
      else
        tempplh := pointerlisthandler;

      max_bit_count_module_index := get_max_bit_count(tempplh.ModuleList.Count - 1, True);
      if tempplh.is64bit and ((not staticonly) or (tempplh.can_have_static)) then
        max_bit_count_module_offset := 64
      else
        max_bit_count_module_offset := 32;

      if must_end_with_specific_offset_max_deviation = 0 then
        max_bit_count_level := get_max_bit_count(maxlevel - length(mustendwithoffsetlist), False)
      else
        max_bit_count_level := get_max_bit_count(maxlevel, False);

      max_bit_count_offset := get_max_bit_count(sz, False);
      if not unalligned then max_bit_count_offset := max_bit_count_offset - 2;

      if pointerlisthandler = nil then
        tempplh.Free;
    end;
  end;

end;

procedure t_pointerscan_controller.initialize_empty_path_queue;
var
  i, j: integer;
begin
  pathqueue_cs.enter;
  try
    pathqueuelength := 0;
    for i := 0 to MAXQUEUESIZE - 1 do
    begin
      setlength(path_queue[i].tempresults, maxlevel + 2);
      for j := 0 to maxlevel + 1 do
        path_queue[i].tempresults[j] := $cececece;

      if no_loop then
      begin
        setlength(path_queue[i].valuelist, maxlevel + 2);
        for j := 0 to maxlevel + 1 do
          path_queue[i].valuelist[j] := qword($cececececececece);
      end;
    end;

  finally
    pathqueue_cs.leave;
  end;

  overflowqueuecs.enter;
  try
    setlength(overflowqueue, 0);
  finally
    overflowqueuecs.leave;
  end;

end;

procedure t_pointerscan_controller.handle_update_status_reply_do_new_scan;
var
  i: integer;
  streamsize: qword;

  tempfilename: string;
  currentstream: TStream;
  ds: Tdecompressionstream;

  files: integer;

  newscannerid: dword;
  newcurrentscanid: dword;
begin

  OutputDebugString(parent.ip + ' : HandleUpdateStatusReply_DoNewScan');
  if not isDone then
    raise Exception.Create(rs_psc_new_scan_started_while_not_done);

  update_status_cleanup_scan;

  f_total_paths_evaluated_by_erased_children := 0;
  f_total_results_received := 0;

  with parent.socket do
  begin
    newscannerid := ReadDWord;
    newcurrentscanid := ReadDWord;

    maxlevel := ReadDWord;
    sz := ReadDWord;
    compressedptr := readbyte = 1;
    staticonly := readbyte = 1;
    no_loop := readByte = 1;
    limit_to_max_offsets_per_node := readByte = 1;
    unalligned := readByte = 1;
    max_offsets_per_node := ReadWord;
    must_start_with_base := readByte = 1;
    BaseStart := ReadQWord;
    base_stop := ReadQword;
    only_one_static_in_path := readByte = 1;
    must_end_with_specific_offset := readbyte = 1;
    must_end_with_specific_offset_max_deviation := ReadDWord;
    setlength(mustendwithoffsetlist, ReadWord);
    for i := 0 to length(mustendwithoffsetlist) - 1 do
      mustendwithoffsetlist[i] := ReadDWord;

    files := readDword;

    OutputDebugString('Filecount=' + IntToStr(files));

    if files = 0 then
      raise Exception.Create(rs_psc_invalid_scandata_received_filecount);

    if length(instantrescanfiles) > 0 then
    begin
      OutputDebugString('instantrescanfiles was not empty. Cleaning it');
      for i := 0 to length(instantrescanfiles) - 1 do
      begin
        if instantrescanfiles[i].memoryfilestream <> nil then
          FreeAndNil(instantrescanfiles[i].memoryfilestream);

        if instantrescanfiles[i].plist <> nil then
          FreeAndNil(instantrescanfiles[i].plist);
      end;
    end;

    setlength(instantrescanfiles, 0);

    setlength(instantrescanfiles, files - 1);

    downloadingscandata_received := 0;
    downloadingscandata_total := ReadQWord;
    downloadingscandata_starttime := GetTickCount64;
    downloadingscandata := True;

    OutputDebugString('Start downloading files');

    for i := 0 to files - 1 do
    begin
      if i = 0 then
        ReadQword
      else
        instantrescanfiles[i - 1].address := ReadQWord;

      streamsize := ReadQWord;

      if allow_temp_files then
      begin

        tempfilename := GetTempFileName;
        currentstream := TFileStream.Create(tempfilename, fmCreate);

        if i = 0 then
          loaded_pointermap_filename := tempfilename
        else
          instantrescanfiles[i - 1].filename := tempfilename;
      end
      else
      begin
        currentstream := tmemorystream.Create;
        if i = 0 then
        begin
          if pointerlisthandlerfile <> nil then
            FreeAndNil(pointerlisthandlerfile);

          pointerlisthandlerfile := tmemorystream(currentstream);
        end
        else
          instantrescanfiles[i - 1].memoryfilestream := tmemorystream(currentstream);
      end;

      while currentstream.Position < streamsize do
      begin
        Inc(downloadingscandata_received, currentstream.CopyFrom(parent.socket,
          min(65536, streamsize - currentstream.position)));

        if self.Terminated then exit;
      end;

      if allow_temp_files then
        currentstream.Free;
    end;

    WriteByte(0);
    flush_writes;

    OutputDebugString('Done downloading files');

    OutputDebugString('Processing files');

    downloadingscandata_stoptime := GetTickCount64;
    downloadingscandata := False;

    if threadcount > 0 then
      process_scan_data_files;

    instantrescan := length(instantrescanfiles) > 0;

    OutputDebugString('Done processing files');

  end;

  currentscanhasended := False;

  initialize_empty_path_queue;
  initialize_compressed_ptr_variables;

  fstarttime := GetTickCount64;
  if assigned(f_on_start_scan) then
    synchronize(notify_start_scan);

  if threadcount > 0 then
  begin
    localscanners_cs.enter;
    try
      while length(localscanners) < threadcount do
        add_worker_thread;
    finally
      localscanners_cs.leave;
    end;
  end;

  currentscanid := newcurrentscanid;
  scannerid := newscannerid;
  parent.scanid := currentscanid;

  parent_updater.trigger_now;
end;

procedure t_pointerscan_controller.handle_update_status_reply_give_me_your_paths;
var
  maxcount: integer;
  paths: t_dyn_path_queue;
  i: integer;
begin

  maxcount := parent.socket.ReadDWord;
  if maxcount < 0 then
    maxcount := 0;

  OutputDebugString(parent.ip + ' : HandleUpdateStatusReply_GiveMeYourPaths(' +
    IntToStr(maxcount) + ')');

  build_path_list_for_transmission(paths, maxcount, True);
  try

    with parent.socket do
    begin
      WriteDWord(length(paths));
      for i := 0 to length(paths) - 1 do
        write_path_queue_element_to_stream(parent.socket, @paths[i]);

      flush_writes;
    end;
  except

    append_dynamic_path_queue_to_overflow_queue(paths);
    setlength(paths, 0);

    raise;
  end;

end;

procedure t_pointerscan_controller.handle_update_status_reply_here_are_some_paths;
var
  Count: integer;
  paths: t_dyn_path_queue;
  buf: Tmemorystream;
  i: integer;
begin

  Count := parent.socket.ReadDWord;

  OutputDebugString(parent.ip + ' : HandleUpdateStatusReply_HereAreSomePaths(' + IntToStr(Count) + ')');

  if Count < 0 then
    raise Exception.Create(rs_psc_the_parent_tried_to_send_me_a_negative_ammount_of_paths);

  if Count > 65536 then
    raise Exception.Create(rs_psc_the_parent_tried_to_send_me_more_paths_than_allowed_aafter_update);

  if Count > 0 then
  begin
    setlength(paths, Count);

    buf := TMemoryStream.Create;
    try
      buf.CopyFrom(parent.socket, get_path_queue_element_size * Count);

      buf.position := 0;
      for i := 0 to Count - 1 do
        load_path_queue_element_from_stream(buf, @paths[i]);

      append_dynamic_path_queue_to_overflow_queue(paths);
    finally
      buf.Free;
    end;

  end;

  parent.socket.WriteByte(0);
  parent.socket.flush_writes;

end;

procedure t_pointerscan_controller.handle_update_status_reply_current_scan_has_ended;
var
  i: integer;
begin

  OutputDebugString(parent.ip + ' : HandleUpdateStatusReply_CurrentScanHasEnded');

  savestate := parent.socket.ReadByte = 1;
  currentscanhasended := True;

  parent.socket.WriteByte(0);
  parent.socket.flush_writes;

end;

procedure t_pointerscan_controller.handle_update_status_reply_everything_ok;
begin
  OutputDebugString(parent.ip + ' : HandleUpdateStatusReply_EverythingOK');

  parent.socket.WriteByte(0);
  parent.socket.flush_writes;
end;

procedure t_pointerscan_controller.handle_update_status_reply;
var
  replycommand: byte;
begin
  replycommand := parent.socket.ReadByte;

  case replycommand of
    PSUPDATEREPLYCMD_DONEWSCAN: handle_update_status_reply_do_new_scan;
    PSUPDATEREPLYCMD_GIVEMEYOURPATHS: handle_update_status_reply_give_me_your_paths;
    PSUPDATEREPLYCMD_HEREARESOMEPATHS: handle_update_status_reply_here_are_some_paths;
    PSUPDATEREPLYCMD_CURRENTSCANHASENDED: handle_update_status_reply_current_scan_has_ended;
    PSUPDATEREPLYCMD_EVERYTHINGOK: handle_update_status_reply_everything_ok;
    else
      raise t_socket_exception.Create(rs_psc_invalid_update_status_reply_received);
  end;
end;

procedure t_pointerscan_controller.update_status_cleanup_scan;
var
  i: integer;
begin

  parentcs.Enter;
  try
    for i := 0 to length(instantrescanfiles) - 1 do
    begin
      if instantrescanfiles[i].memoryfilestream <> nil then
        FreeAndNil(instantrescanfiles[i].memoryfilestream);

      if instantrescanfiles[i].plist <> nil then
        FreeAndNil(instantrescanfiles[i].plist);

      if allow_temp_files then
        deletefile(instantrescanfiles[i].filename);

      if instantrescanfiles[i].memoryfilestream <> nil then
        FreeAndNil(instantrescanfiles[i].memoryfilestream);
    end;

    setlength(instantrescanfiles, 0);

    if pointerlisthandler <> nil then
      FreeAndNil(pointerlisthandler);

    if allow_temp_files then
      deletefile(loaded_pointermap_filename);

    if pointerlisthandlerfile <> nil then
      FreeAndNil(pointerlisthandlerfile);

  finally
    parentcs.Leave;
  end;
end;

procedure t_pointerscan_controller.UpdateStatus(Sender: TObject);
var
  i, j: integer;
  updatemsg: tps_update_status_msg;
  allfinished: boolean;

  phase: integer;
begin

  phase := 0;

  try
    parentcs.enter;
    try
      try
        OutputDebugString('UpdateStatus');

        if parent.socket = nil then
        begin
          OutputDebugString('Accessing queue');
          for i := 0 to length(parentqueue) - 1 do
          begin
            if parentqueue[i].scanid = currentscanid then
            begin

              OutputDebugString('Parent returned');
              parent := parentqueue[i];
              for j := i + 1 to length(parentqueue) - 2 do
                parentqueue[j] := parentqueue[j + 1];

              setlength(parentqueue, length(parentqueue) - 1);
              orphaned_since := 0;
              break;
            end;
          end;

          if (not f_terminated_scan) and (parent.socket = nil) then
          begin
            if (currentscanid = 0) or (orphaned_since = 0) then
            begin

              if length(parentqueue) > 0 then
              begin
                parent := parentqueue[0];
                parent.connecttime := GetTickCount64;

                for i := 1 to length(parentqueue) - 2 do
                  parentqueue[i] := parentqueue[i + 1];

                setlength(parentqueue, length(parentqueue) - 1);
              end;
            end
            else
            begin

              if not parent.trustsme then
              begin

                if GetTickCount64 > orphaned_since + 30 * 60 * 1000 then

                  orphaned_since := 0;

              end
              else
              begin
                if GetTickCount64 > orphaned_since + 60 * 60 * 1000 then
                  orphaned_since := 0;

              end;

              if orphaned_since = 0 then
              begin
                savestate := False;

                OutputDebugString('Giving up on parent');
                if not currentscanhasended then
                begin
                  currentscanhasended := True;
                  f_terminated_scan := True;
                end;
              end;
            end;
          end;

        end;

        if parent.socket <> nil then
        begin

          phase := 1;

          if not currentscanhasended then
          begin
            if length(parentqueue) > 0 then
            begin
              if max_time_to_scan > 0 then
              begin

                if ((GetTickCount64 - parent.connecttime) div 1000) > max_time_to_scan then
                begin
                  savestate := True;
                  f_terminated_scan := True;
                end;
              end;

              if max_results_to_find > 0 then
              begin

                if get_total_results_found > max_results_to_find then
                begin
                  savestate := True;
                  f_terminated_scan := True;
                end;
              end;
            end;

          end;

          if terminated and (not parent.knows_i_am_terminating) then
          begin

            parent.socket.WriteByte(PSCMD_PREPAREFORMYTERMINATION);
            parent.socket.flush_writes;

            parent.knows_i_am_terminating := True;
            if parent.socket.ReadByte <> 0 then
              raise Exception.Create(
                rs_psc_parent_didnt_respond_properly_to_pscmdprepareformytermination);
          end;

          OutputDebugString('Updating status');

          phase := 2;
          updatemsg.currentscanid := currentscanid;
          updatemsg.isidle := ifthen(isIdle, 1, 0);
          updatemsg.potentialthreadcount := get_potential_thread_count;
          updatemsg.actualthreadcount := get_actual_thread_count;
          updatemsg.paths_evaluated := get_total_paths_evaluated;
          overflowqueuecs.enter;
          updatemsg.localpathqueuecount := pathqueuelength + length(overflowqueue);
          overflowqueuecs.leave;

          updatemsg.totalpath_queue_count := get_total_path_queue_size;
          updatemsg.queuesize := length(parentqueue);

          parent.socket.WriteByte(PSCMD_UPDATESTATUS);
          parent.socket.WriteBuffer(updatemsg, sizeof(updatemsg));
          parent.socket.flush_writes;

          last_update_sent := GetTickCount64;

          handle_update_status_reply;
        end;

      except
        on e: Exception do
          handle_parent_exception(e.message);
      end;
    finally
      parentcs.leave;
    end;

    phase := 3;
    parentcs.enter;
    try
      i := 0;
      while i < length(parentqueue) - 1 do
      begin
        try
          with parentqueue[i].socket do
          begin
            WriteByte(PSCMD_YOUREINTHEQUEUE);
            WriteDWord(i);
            WriteDWord(length(parentqueue));
            flush_writes;
          end;

          Inc(i);
        except

          on e: Exception do
            handle_parent_queue_exception(i, e.message);
        end;
      end;
    finally
      parentcs.leave;
    end;

    phase := 4;
    if currentscanhasended then
    begin
      allfinished := True;
      localscanners_cs.enter;
      try
        for i := 0 to length(localscanners) - 1 do
        begin
          if not localscanners[i].Finished then
          begin
            allfinished := False;
            localscanners[i].save_state_and_terminate;
          end;
        end;

        if allfinished then
        begin
          for i := 0 to length(localscanners) - 1 do
            localscanners[i].Free;

          setlength(localscanners, 0);
        end;
      finally
        localscanners_cs.Leave;
      end;

      phase := 5;
      childnodescs.Enter;
      try
        for i := 0 to length(childnodes) - 1 do
          if childnodes[i].scandatauploader <> nil then
          begin
            allfinished := False;
            childnodes[i].scandatauploader.terminate;
          end;
      finally
        childnodescs.Leave;
      end;

      if allfinished then
        update_status_cleanup_scan;
    end;

  except
    on e: Exception do
    begin
      OutputDebugString('Caught an unhandled exception in UpdateStatus: ' +
        e.message + '  (' + IntToStr(phase) + ')');
    end;
  end;

end;

procedure t_pointerscan_controller.setup_listener_socket;
{$ifdef windows}
var
  B: BOOL;
  i: integer;
  sockaddr: TInetSockAddr;

  s: Tfilestream;
  cs: Tcompressionstream;
{$endif}
begin
  {$ifdef windows}

  listensocket:=socket(AF_INET, SOCK_STREAM, 0);

  if listensocket=INVALID_SOCKET then
    raise Exception.create(rs_psc_failure_creating_socket);

  B:=TRUE;
  fpsetsockopt(listensocket, SOL_SOCKET, SO_REUSEADDR, @B, sizeof(B));

  sockaddr.sin_family:=AF_INET;
  sockaddr.sin_port:=htons(listenport);
  sockaddr.sin_addr.s_addr:=INADDR_ANY;
  i:=bind(listensocket, @sockaddr, sizeof(sockaddr));

  if i=SOCKET_ERROR then
    raise exception.create(rs_psc_failure_to_bind_port+inttostr(listenport));

  i:=listen(listensocket, 32);
  if i=SOCKET_ERROR then
    raise exception.create(rs_psc_failure_to_listen);

  {$endif}
end;

function t_pointerscan_controller.has_network_responsibility: boolean;
begin
  Result := (connector <> nil) or (not initializer) or allow_incoming_parent or
    allow_incoming_children or (length(childnodes) > 0);

end;

procedure t_pointerscan_controller.execute_non_initializer;
var
  i: integer;
  devnull: TNullStream;
  alldone: boolean;
begin
  devnull := TNullStream.Create;

  currentscanhasended := True;
  use_loaded_pointermap := True;

  if parent_updater = nil then
  begin
    parent_updater := TAsyncTimer.Create(False);
    parent_updater.OnTimer := UpdateStatus;
    parent_updater.Interval := 8000 + random(4000);
    parent_updater.Enabled := True;
  end;

  while True do
  begin
    wait_for_and_handle_network_event;

    if currentscanhasended then
    begin
      if savestate then
      begin
        try
          send_paths_to_parent
        except
          on e: Exception do
            handle_parent_exception(rs_psc_during_scan_finishing + e.message);
        end;
      end
      else
        save_and_clear_queue(devnull);

      alldone := True;
      localscanners_cs.Enter;
      try
        if length(localscanners) > 0 then
        begin
          OutputDebugString('There are threads and currentscanhasended=true');
          for i := 0 to length(localscanners) - 1 do
          begin
            if not localscanners[i].Finished then alldone := False;

            localscanners[i].savestate := savestate;
            localscanners[i].stop := True;

            if (not savestate) or (not localscanners[i].has_results_pending) then
              localscanners[i].Terminate;
          end;

          if alldone then
          begin
            OutputDebugString('Not anymore');
            for i := 0 to length(localscanners) - 1 do
              localscanners[i].Free;

            setlength(localscanners, 0);
          end;
        end;

      finally
        localscanners_cs.Leave;
      end;

    end;

    if terminated then
    begin

      if f_terminated_scan then
        OutputDebugString('The current scan has been terminated')
      else
        OutputDebugString('The scanner is being terminated');

      currentscanhasended := True;

      if parent.knows_i_am_terminating then
        send_paths_to_parent
      else
      begin
        if parent_updater <> nil then
          parent_updater.trigger_now;
      end;

      parentcs.enter;
      try
        if (currentscanhasended and isDone) or (not savestate) then
        begin
          OutputDebugString('Terminated and all children are done, or terminated and no save (savestate='
            + BoolToStr(savestate) + ')');
          update_status_cleanup_scan;

          if parent.socket <> nil then
          begin
            parent.socket.WriteByte(PSCMD_GOODBYE);
            parent.socket.WriteByte(ifthen(f_terminated_scan, 1, 0));

            try
              parent.socket.flush_writes;
            except

              OutputDebugString('The parent disconnected from me before I could tell him goodbye');
            end;
            FreeAndNil(parent.socket);
          end;

          f_terminated_scan := False;

          if terminated then break;
        end
        else
          OutputDebugString('Scan not finished yet');

      finally
        parentcs.Leave;
      end;

      if (not savestate) and (not f_terminated_scan) then
      begin
        OutputDebugString('Savestate is false and it''s an actual termination. Goodbye');
        break;
      end;
    end;
  end;

  if parent_updater <> nil then
  begin
    parent_updater.Terminate;
    parent_updater.WaitFor;
    FreeAndNil(parent_updater);
  end;

  if connector <> nil then
  begin
    connector.Terminate;
    connector.WaitFor;
    FreeAndNil(connector);
  end;

  childnodescs.enter;
  try
    for i := 0 to length(childnodes) - 1 do
    begin
      if childnodes[i].scanresult_downloader <> nil then
      begin
        childnodes[i].scanresult_downloader.terminate;
        childnodes[i].scanresult_downloader.WaitFor;
        FreeAndNil(childnodes[i]);
      end;

      if childnodes[i].scanresult_downloader <> nil then
      begin
        childnodes[i].scanresult_downloader.terminate;
        childnodes[i].scanresult_downloader.waitfor;
        FreeAndNil(childnodes[i].scanresult_downloader);
      end;

      if childnodes[i].resultstream <> nil then
        FreeAndNil(childnodes[i].resultstream);

      if childnodes[i].socket <> nil then
        FreeAndNil(childnodes[i].socket);

    end;
    setlength(childnodes, 0);
  finally
    childnodescs.leave;
  end;

  if assigned(f_on_scan_done) then
    f_on_scan_done(self, hasError, errorstring);

  devnull.Free;
end;

procedure t_pointerscan_controller.update_progressbar_label;
begin
  progressbar_label.Caption := new_progressbar_label;
end;

procedure t_pointerscan_controller.Execute;
var
  i, j: integer;

  Result: tfilestream;

  temp: dword;
  tempstring: string;

  f: tfilestream;
  cs: Tcompressionstream;
  ds: Tdecompressionstream;

  {$ifdef windows}
    pa,sa: DWORD_PTR;

    new_affinity: DWORD_PTR;
  {$endif}
  prefered_processor_list: array of integer;
  currentcpu: integer;

  pointerlistloaders: array of t_pointerlistloader;

  oldfiles: TStringList;
begin
  Result := nil;
  if terminated then exit;

  try
    if allow_incoming_parent or allow_incoming_children then
      setup_listener_socket;

    if not initializer then
    begin
      execute_non_initializer;
      exit;

    end;

    allow_temp_files := True;

    currentscanid := 1 + random(MaxInt - 2);

    Result := nil;

    if resumescan then
    begin
      resume_ptr_file_reader := t_pointerscanresult_reader.Create(filename);
      resume_ptr_file_reader.release_files;
    end
    else
    begin

      oldfiles := TStringList.Create;
      find_all_result_files_for_this_ptr(filename, oldfiles);
      for i := 0 to oldfiles.Count - 1 do
        DeleteFile(oldfiles[i]);

      oldfiles.Free;
    end;

    phase := 1;

    if threadcount > 0 then
    begin
      if instantrescan then
      begin

        setlength(pointerlistloaders, length(instantrescanfiles));
        for i := 0 to length(pointerlistloaders) - 1 do
        begin
          pointerlistloaders[i] := t_pointerlistloader.Create(True);
          pointerlistloaders[i].progressbar := instantrescanfiles[i].progressbar;
          pointerlistloaders[i].filename := instantrescanfiles[i].filename;
          pointerlistloaders[i].Start;
        end;
      end;

    end;

    if use_loaded_pointermap then
    begin
      if threadcount > 0 then
      begin
        f := tfilestream.Create(loaded_pointermap_filename, fmOpenRead or fmShareDenyNone);
        try
          ds := Tdecompressionstream.Create(f);
          try
            pointerlisthandler := t_reverse_pointer_list_handler.createFromStream(ds, progressbar);
          finally
            ds.Free;
          end;
        finally
          f.Free;
        end;
      end;
    end
    else
    begin

      progressbar.Position := 0;
      try
        pointerlisthandler := t_reverse_pointer_list_handler.Create(startaddress, stop_address, not
          unalligned, progressbar, scan_paged_memory_only, no_read_only, must_be_class_pointers,
          accept_non_module_classes, use_stacks, stacks_as_static_only, thread_stacks,
          stacksize, must_start_with_base, BaseStart, base_stop, include_system_modules,
          region_filename, @f_should_quit);
        progressbar.position := 100;

        if terminated then
        begin
          f_on_scan_done(self, False, '');
          exit;
        end;
      except
        on e: Exception do
        begin
          haserror := True;
          errorString := rs_failure_copying_target_process_memory + '(' + e.message + ')';

          if assigned(f_on_scan_done) then
            f_on_scan_done(self, haserror, errorstring);

          terminate;
          exit;
        end;
      end;
    end;

    if instantrescan then
    begin
      for i := 0 to length(pointerlistloaders) - 1 do
      begin
        pointerlistloaders[i].WaitFor;
        instantrescanfiles[i].plist := pointerlistloaders[i].pointerlisthandler;

        if pointerlisthandler <> nil then
          instantrescanfiles[i].plist.reorder_module_id_list(pointerlisthandler.ModuleList);

        pointerlistloaders[i].Free;
      end;
    end;

    if ((threadcount = 0) and (not use_loaded_pointermap)) or generate_pointermap_only then
    begin
      if generate_pointermap_only then
        loaded_pointermap_filename := filename
      else
        loaded_pointermap_filename := filename + '.scandata';

      progressbar.Position := 99;
      new_progressbar_label := rs_saving_pointermap;
      synchronize(update_progressbar_label);

      f := tfilestream.Create(loaded_pointermap_filename, fmCreate);
      cs := Tcompressionstream.Create(clfastest, f);
      pointerlisthandler.exportToStream(cs);
      cs.Free;
      f.Free;

      progressbar.Position := 0;

      if generate_pointermap_only then
      begin

        if Assigned(f_on_scan_done) then
          f_on_scan_done(self, haserror, errorstring);

        filename := '';

        terminate;
        exit;
      end;

      use_loaded_pointermap := True;
    end;

    phase := 2;
    progressbar.Position := 0;

    i := 0;

    initialize_empty_path_queue;
    initialize_compressed_ptr_variables;

    reverse_scan_cs := tcriticalsection.Create;

    setlength(prefered_processor_list, 0);

    {$ifdef windows}
    PA:=0;

    GetProcessAffinityMask(GetCurrentProcess, PA, SA);
    for i:=0 to BitSizeOf(PA)-1 do
    begin
      if getbit(i, PA)=1 then
      begin
        if (i mod 2=0) or (not has_hyperthreading) then
        begin
          setlength(prefered_processor_list, length(prefered_processor_list)+1);
          prefered_processor_list[length(prefered_processor_list)-1]:=i;
        end;
      end;
    end;
    {$endif}

    for i := 0 to threadcount - 1 do
    begin
      {$ifdef windows}
      if i<length(prefered_processor_list) then
        add_worker_thread(prefered_processor_list[i])
      else
      {$endif}
      add_worker_thread;
    end;

    if assigned(f_on_start_scan) then
      synchronize(notify_start_scan);

    try
      reversescan;

      if not resumescan then
      begin
        Result := TfileStream.Create(filename, fmcreate or fmShareDenyWrite);

        Result.writeByte($ce);
        Result.writeByte(pointerscanfileversion);

        if (pointerlisthandler = nil) then
        begin
          if use_loaded_pointermap then
          begin
            f := tfilestream.Create(loaded_pointermap_filename, fmOpenRead);
            ds := Tdecompressionstream.Create(f);
            pointerlisthandler := t_reverse_pointer_list_handler.create_from_stream_header_only(ds);
            pointerlisthandler.save_module_list_to_results(Result);

            ds.Free;
            f.Free;

            FreeAndNil(pointerlisthandler);
          end
          else
            raise Exception.Create(
              rs_psc_the_pointerlisthandler_was_destroyed_without_a_good_reason);
        end
        else
          pointerlisthandler.save_module_list_to_results(Result);

        Result.Write(maxlevel, sizeof(maxlevel));

        Result.writeByte(ifthen(compressedptr, 1, 0));
        if compressedptr then
        begin
          Result.writeByte(ifthen(unalligned, 0, 1));
          Result.writeByte(max_bit_count_module_index);
          Result.writeByte(max_bit_count_module_offset);
          Result.writeByte(max_bit_count_level);
          Result.writeByte(max_bit_count_offset);

          if must_end_with_specific_offset_max_deviation = 0 then
          begin
            Result.writeByte(length(mustendwithoffsetlist));
            for i := 0 to length(mustendwithoffsetlist) - 1 do
              Result.writeDword(mustendwithoffsetlist[i]);
          end
          else
            Result.writeByte(0);
        end;

        Result.writebyte(ifthen(must_start_with_base, 1, 0));
        if must_start_with_base then
          Result.WriteQWord(BaseStart);

      end;

    finally
      if Result <> nil then
        FreeAndNil(Result);

      if reverse_scan_cs <> nil then
        FreeAndNil(reverse_scan_cs);

      if resume_ptr_file_reader <> nil then
        FreeAndNil(resume_ptr_file_reader);

      if initializer then
      begin

        if connector <> nil then
          connector.terminate;

        childnodescs.enter;
        try
          for i := 0 to length(childnodes) - 1 do
          begin
            if childnodes[i].scanresult_downloader <> nil then
            begin
              childnodes[i].scanresult_downloader.Terminate;
              childnodes[i].scanresult_downloader.WaitFor;
              FreeAndNil(childnodes[i].scanresult_downloader);
            end;

            if childnodes[i].scandatauploader <> nil then
            begin
              childnodes[i].scandatauploader.Terminate;
              childnodes[i].scandatauploader.WaitFor;
              FreeAndNil(childnodes[i].scandatauploader);
            end;

            if childnodes[i].resultstream <> nil then
              FreeAndNil(childnodes[i].resultstream);

            if childnodes[i].socket <> nil then
              FreeAndNil(childnodes[i].socket);
          end;

          if connector <> nil then
          begin
            connector.WaitFor;
            FreeAndNil(connector);
          end;

          if listensocket <> INVALID_SOCKET then
          begin
            closesocket(listensocket);
            listensocket := INVALID_SOCKET;
          end;

        finally
          childnodescs.leave;
        end;

      end;

    end;

  except
    on e: Exception do
    begin
      haserror := True;
      errorstring := 'StaticScanner:' + e.message;
      if assigned(f_on_scan_done) then
        f_on_scan_done(self, haserror, errorstring);

      terminate;
    end;
  end;

end;

procedure t_pointerscan_controller.wait_for_hello(sockethandle: Tsocket; var msg: tps_hello_msg);
var
  command: byte;
  namelength: byte;
  Name: pchar;
  Result: dword;
  i: integer;
begin
  Name := nil;

  receive(sockethandle, @command, 1);
  if command <> PSCMD_HELLO then
  begin
    OutputDebugString('WaitForHello received ' + IntToStr(command));
    raise t_socket_exception.Create(rs_psc_invalid_command_while_waiting_for_hello);
  end;

  receive(sockethandle, @namelength, 1);

  getmem(Name, namelength + 1);
  try
    receive(sockethandle, Name, namelength);
    Name[namelength] := #0;
    msg.publicname := Name;
  finally
    FreeMemAndNil(Name);
  end;

  receive(sockethandle, @msg.scannerid, sizeof(msg.scannerid));

  Result := random(MaxInt);
  msg.currentscanid := currentscanid + 1;
  childnodescs.Enter;
  try
    for i := 0 to length(childnodes) - 1 do
    begin
      if childnodes[i].childid = msg.scannerid then
      begin
        msg.currentscanid := currentscanid;
        Result := currentscanid;
        break;
      end;
    end;
  finally
    childnodescs.Leave;
  end;

  send(sockethandle, @Result, sizeof(Result));

  namelength := length(publicname);
  send(sockethandle, @namelength, sizeof(namelength));
  send(sockethandle, @publicname[1], namelength);
end;

procedure t_pointerscan_controller.say_hello(potentialparent: p_pointerscan_controller_parent);
var
  Result: byte;
begin
  with potentialparent^.socket do
  begin
    WriteByte(PSCMD_HELLO);
    write_ansi_string8(publicname);
    WriteDword(scannerid);
    flush_writes;

    potentialparent.scanid := ReadDWord;
    potentialparent.Name := read_ansi_string8;
  end;
end;

procedure t_pointerscan_controller.connector_connect(Sender: TObject;
  sockethandle: TSocket; i_became_a_parent: boolean; entry: p_connectentry);
{$ifdef windows}
var i: integer;
    hellomsg: tps_hello_msg;
    child: p_pointerscancontrollerchild;
    bm: u_long;

    ipname: TSockAddrIn;
    len: Longint;
{$endif}
begin

  {$ifdef windows}
  child:=nil;

{$ifdef windows}
  bm:=0;
  ioctlsocket(sockethandle, longint(FIONBIO), bm);
{$else}
  fcntl(fSocket, F_SETFL, fcntl(socketfd, F_GETFL, 0) | O_NONBLOCK);
{$endif}

  if i_became_a_parent then
  begin

    wait_for_hello(sockethandle, hellomsg);

    childnodescs.enter;

    if (hellomsg.currentscanid<>0) and (hellomsg.currentscanid=currentscanid) then
      for i:=0 to length(childnodes)-1 do
      begin
        if childnodes[i].childid=hellomsg.scannerid then
        begin

          if childnodes[i].socket<>nil then
            freeandnil(childnodes[i].socket);

          childnodes[i].socket:=TSocketStream.create(sockethandle);
          child:=@childnodes[i];
          break;
        end;
      end;

    if child=nil then
    begin

      SetLength(childnodes, length(childnodes)+1);
      child:=@childnodes[length(childnodes)-1];

      child.socket:=TSocketStream.create(sockethandle);
      child.childid:=nextchildid;
      child.trusted:=auto_trust_incoming_children;
      inc(nextchildid);
    end;

    if (entry<>nil) then
    begin
      child.i_connected_to:=true;
      child.connectdata.ip:=entry.ip;
      child.connectdata.port:=entry.port;
      child.connectdata.password:=entry.password;
      child.trusted:=entry.trusted;
    end;

    child.last_update_received:=GetTickCount64;

    len:=sizeof(ipname);
    if getpeername(sockethandle, ipname, len)<>SOCKET_ERROR then
    begin
      child.ip:=inttostr(byte(ipname.sin_addr.S_un_b.s_b1))+'.'+inttostr(byte(ipname.sin_addr.S_un_b.s_b2))+'.'+
                inttostr(byte(ipname.sin_addr.S_un_b.s_b3))+'.'+inttostr(byte(ipname.sin_addr.S_un_b.s_b4));

      child.port:=ntohs(ipname.sin_port);
    end;

    childnodescs.Leave;
  end
  else
  begin

    parentcs.Enter;
    try

      try

        setlength(parentqueue, length(parentqueue)+1);
        parentqueue[length(parentqueue)-1].socket:=TSocketStream.create(sockethandle);
        parentqueue[length(parentqueue)-1].socket.timeout:=60;

        if entry<>nil then
        begin
          with parentqueue[length(parentqueue)-1] do
          begin
            i_connected_to:=true;
            connectdata.ip:=entry.ip;
            connectdata.port:=entry.port;
            connectdata.password:=entry.password;
          end;
        end
        else
          parentqueue[length(parentqueue)-1].i_connected_to:=false;

        len:=sizeof(ipname);
        if getpeername(sockethandle, ipname, len)<>SOCKET_ERROR then
        begin
          parentqueue[length(parentqueue)-1].ip:=inttostr(byte(ipname.sin_addr.S_un_b.s_b1))+'.'+inttostr(byte(ipname.sin_addr.S_un_b.s_b2))+'.'+
                    inttostr(byte(ipname.sin_addr.S_un_b.s_b3))+'.'+inttostr(byte(ipname.sin_addr.S_un_b.s_b4));

          parentqueue[length(parentqueue)-1].port:=ntohs(ipname.sin_port);
        end;

        OutputDebugString('Going to say hello');
        say_hello(@parentqueue[length(parentqueue)-1]);
        OutputDebugString('said hello');

      except
        on e:exception do
        begin
          OutputDebugString('Error while accepting parent:'+e.message);
          if parentqueue[length(parentqueue)-1].socket<>nil then
            freeandnil(parentqueue[length(parentqueue)-1].socket);

          setlength(parentqueue, length(parentqueue)-1);
        end;
      end;

    finally
      parentcs.Leave;
    end;

    if parent.socket=nil then
      UpdateStatus(self);
  end;
  {$endif}
end;

procedure t_pointerscan_controller.become_child_of_node(ip: string; port: word; password: string);
begin
  connectorcs.Enter;
  try
    if connector = nil then
      connector := t_pointerscan_connector.Create(connector_connect);

    connector.AddConnection(ip, port, password, False);
  finally
    connectorcs.leave;
  end;
end;

procedure t_pointerscan_controller.become_parent_of_node(ip: string; port: word;
  password: string; trusted: boolean = False);
var
  i: integer;
  l: t_connect_entry_array;
begin
  connectorcs.Enter;
  try
    if connector = nil then
      connector := t_pointerscan_connector.Create(connector_connect);

    childnodescs.enter;
    try
      for i := 0 to length(childnodes) - 1 do
      begin
        if (childnodes[i].socket <> nil) and childnodes[i].i_connected_to and
          (uppercase(ip) = uppercase(childnodes[i].connectdata.ip)) and
          (port = childnodes[i].connectdata.port) then
          raise Exception.Create(rs_psc_alreadystill_connected_to_this_child);
      end;
    finally
      childnodescs.leave;
    end;

    connector.GetList(l);
    for i := 0 to length(l) - 1 do
    begin
      if (uppercase(ip) = uppercase(l[i].ip)) and (port = l[i].port) then
        connector.mark_entry_for_deletion(l[i].id);
    end;

    connector.AddConnection(ip, port, password, True, trusted);
  finally
    connectorcs.leave;
  end;
end;

procedure t_pointerscan_controller.process_scan_data_files;
var
  pointerlistloaders: array of t_pointerlistloader;
  currentstream: Tstream;
  ds: Tdecompressionstream;
  i: integer;
begin

  setlength(pointerlistloaders, length(instantrescanfiles));
  for i := 0 to length(pointerlistloaders) - 1 do
  begin
    pointerlistloaders[i] := t_pointerlistloader.Create(True);
    pointerlistloaders[i].progressbar := instantrescanfiles[i].progressbar;
    pointerlistloaders[i].filename := instantrescanfiles[i].filename;
    pointerlistloaders[i].memoryfilestream := instantrescanfiles[i].memoryfilestream;
    pointerlistloaders[i].Start;
  end;

  if allow_temp_files then
    currentstream := TFileStream.Create(loaded_pointermap_filename, fmOpenRead or fmShareDenyNone)
  else
    currentstream := pointerlisthandlerfile;

  currentstream.position := 0;

  ds := Tdecompressionstream.Create(currentstream);
  try
    if pointerlisthandler <> nil then
      FreeAndNil(pointerlisthandler);

    pointerlisthandler := t_reverse_pointer_list_handler.createFromStream(ds);
  finally
    ds.Free;
    if allow_temp_files then
      currentstream.Free;
  end;

  for i := 0 to length(pointerlistloaders) - 1 do
  begin
    pointerlistloaders[i].WaitFor;
    instantrescanfiles[i].plist := pointerlistloaders[i].pointerlisthandler;

    if pointerlisthandler <> nil then
      instantrescanfiles[i].plist.reorder_module_id_list(pointerlisthandler.ModuleList);

    pointerlistloaders[i].Free;
  end;

end;

procedure t_pointerscan_controller.add_worker_thread(preferedprocessor: integer = -1);
var
  scanner: t_pointerscan_worker;
  j: integer;
  {$ifdef windows}
  new_affinity: DWORD_PTR;
  {$endif}
  scanfileid: integer;
  downloadtime: qword;
begin
  if pointerlisthandler = nil then
    process_scan_data_files;

  if max_bit_count_module_index = 0 then
    initialize_compressed_ptr_variables;

  if initializer then
  begin
    localscanners_cs.enter;
    scanfileid := length(localscanners);
    localscanners_cs.leave;

    scanner := t_pointerscan_worker_local.Create(True,
      self.filename + '.results.' + IntToStr(scanfileid));
  end
  else
  begin
    scanner := t_pointerscan_worker_network.Create(True);
    t_pointerscan_worker_network(scanner).on_flush_results := upload_results;

    if downloadingscandata_stoptime <> downloadingscandata_starttime then
      t_pointerscan_worker_network(scanner).FlushSize :=
        floor((downloadingscandata_total /
        ((downloadingscandata_stoptime - downloadingscandata_starttime) / 1000)) * 5)
    else
      t_pointerscan_worker_network(scanner).FlushSize := 15 * 1024 * 1024;

  end;

  scanner.OnException := worker_exception;
  scanner.overflow_queue_writer := overflow_queue_writer;
  scanner.maxlevel := maxlevel;
  scanner.structsize := sz;
  scanner.no_loop := no_loop;
  scanner.pointerlisthandler := pointerlisthandler;
  scanner.pathqueue_semaphore := pathqueue_semaphore;
  scanner.pathqueuelength := @pathqueuelength;
  scanner.pathqueue_cs := pathqueue_cs;
  scanner.path_queue := @path_queue[0];
  scanner.out_of_disk_space := @out_of_disk_space;

  scanner.must_end_with_specific_offset := must_end_with_specific_offset;
  scanner.must_end_with_specific_offset_max_deviation := must_end_with_specific_offset_max_deviation;
  scanner.mustendwithoffsetlist := mustendwithoffsetlist;
  scanner.use_heap_data := use_heap_data;
  scanner.use_only_heap_data := use_heap_data;
  scanner.only_one_static_in_path := only_one_static_in_path;

  scanner.Priority := scannerpriority;

  setlength(scanner.tempresults, maxlevel);

  if no_loop then
    setlength(scanner.valuelist, maxlevel);

  scanner.staticonly := staticonly;
  scanner.no_loop := no_loop;

  scanner.limit_to_max_offsets_per_node := limit_to_max_offsets_per_node;
  scanner.max_offsets_per_node := max_offsets_per_node;

  scanner.alligned := not self.unalligned;

  {$ifdef windows}
  if preferedprocessor<>-1 then
  begin
    new_affinity:=1 shl preferedprocessor;
    new_affinity:=SetThreadAffinityMask(scanner.Handle, new_affinity);
  end;
  {$endif}

  scanner.negative_offsets := negative_offsets;
  scanner.compressedptr := compressedptr;
  scanner.max_bit_count_module_index := max_bit_count_module_index;
  scanner.max_bit_count_module_offset := max_bit_count_module_offset;
  scanner.max_bit_count_level := max_bit_count_level;
  scanner.max_bit_count_offset := max_bit_count_offset;

  scanner.mustendwithoffsetlistlength := length(mustendwithoffsetlist);

  scanner.instantrescan := instantrescan;
  if instantrescan then
  begin
    scanner.instantrescanlistcount := length(instantrescanfiles);
    setlength(scanner.instantrescanlist, length(instantrescanfiles));
    setlength(scanner.instantrescanaddress, length(instantrescanfiles));
    for j := 0 to length(instantrescanfiles) - 1 do
    begin
      scanner.instantrescanlist[j] := instantrescanfiles[j].plist;
      scanner.instantrescanaddress[j] := instantrescanfiles[j].address;
    end;
  end;

  localscanners_cs.enter;
  try
    setlength(localscanners, length(localscanners) + 1);
    localscanners[length(localscanners) - 1] := scanner;
  finally
    localscanners_cs.Leave;
  end;

  scanner.start;
end;

procedure t_pointerscan_controller.change_worker_priority(priority: TThreadPriority);
var
  i: integer;
begin
  localscanners_cs.enter;
  try
    for i := 0 to length(localscanners) - 1 do
      localscanners[i].Priority := priority;
  finally
    localscanners_cs.Leave;
  end;
end;

procedure t_pointerscan_controller.remove_worker_thread;
begin
  localscanners_cs.enter;
  try
    if length(localscanners) > 0 then
    begin
      localscanners[length(localscanners) - 1].save_state_and_terminate;
      localscanners[length(localscanners) - 1].WaitFor;

      Inc(f_total_paths_evaluated_by_erased_children,
        localscanners[length(localscanners) - 1].paths_evaluated);
      localscanners[length(localscanners) - 1].Free;
      setlength(localscanners, length(localscanners) - 1);
    end;
  finally
    localscanners_cs.leave;
  end;
end;

procedure t_pointerscan_controller.overflow_queue_writer(Sender: TObject;
  path_queue_element: t_path_queue_element);
var
  i: integer;
begin
  overflowqueuecs.enter;
  try
    i := length(overflowqueue);
    setlength(overflowqueue, i + 1);
    overflowqueue[i].startlevel := path_queue_element.startlevel;
    overflowqueue[i].valuetofind := path_queue_element.valuetofind;

    setlength(overflowqueue[i].tempresults, length(path_queue_element.tempresults));
    copymemory(@overflowqueue[i].tempresults[0], @path_queue_element.tempresults[0],
      sizeof(dword) * length(path_queue_element.tempresults));

    setlength(overflowqueue[i].valuelist, length(path_queue_element.valuelist));
    copymemory(@overflowqueue[i].valuelist[0], @path_queue_element.valuelist[0],
      sizeof(PtrUInt) * length(path_queue_element.valuelist));
  finally
    overflowqueuecs.leave;
  end;
end;

procedure t_pointerscan_controller.terminate_and_save_state;
var
  i: integer;
  s: tfilestream;
begin
  s := tfilestream.Create(filename + '.resume.config', fmcreate);

  s.WriteDWord(maxlevel);
  s.WriteDWord(sz);
  s.WriteQWord(total_paths_evaluated);
  s.writebyte(ifthen(compressedptr, 1, 0));
  s.writebyte(ifthen(unalligned, 1, 0));
  s.Writebyte(ifthen(staticonly, 1, 0));
  s.writebyte(ifthen(no_loop, 1, 0));
  s.writebyte(ifthen(must_start_with_base, 1, 0));
  s.writebyte(ifthen(limit_to_max_offsets_per_node, 1, 0));
  s.writebyte(ifthen(only_one_static_in_path, 1, 0));
  s.writebyte(ifthen(instantrescan, 1, 0));
  s.writebyte(ifthen(must_end_with_specific_offset, 1, 0));
  s.WriteDword(must_end_with_specific_offset_max_deviation);
  s.WriteDWord(max_offsets_per_node);
  s.WriteQWord(basestart);
  s.WriteQWord(base_stop);

  s.WriteDWord(length(mustendwithoffsetlist));
  for i := 0 to length(mustendwithoffsetlist) - 1 do
    s.WriteDword(mustendwithoffsetlist[i]);

  s.WriteDword(length(instantrescanfiles));
  for i := 0 to length(instantrescanfiles) - 1 do
  begin
    s.WriteAnsiString(instantrescanfiles[i].filename);
    s.WriteQWord(instantrescanfiles[i].address);
  end;

  s.Free;

  savestate := True;
  terminate;
end;

procedure t_pointerscan_controller.Terminate;
begin
  f_should_quit := True;
  tthread(self).Terminate;
end;

constructor t_pointerscan_controller.Create(suspended: boolean);
begin
  pointersize := processhandler.pointersize;

  listensocket := INVALID_SOCKET;
  parent.socket := nil;

  parentcs := tcriticalsection.Create;
  childnodescs := tcriticalsection.Create;

  connectorcs := TCriticalSection.Create;

  localscanners_cs := TCriticalSection.Create;

  pathqueue_cs := TCriticalSection.Create;
  {$ifdef windows}
  pathqueue_semaphore:=CreateSemaphore(nil, 0, MAXQUEUESIZE, nil);
  {$else}
  pathqueue_semaphore := TSemaphore.Create(MAXQUEUESIZE, True);
  {$endif}

  overflowqueuecs := TCriticalSection.Create;

  nextchildid := 1 + random(MaxInt);

  inherited Create(suspended);
end;

destructor t_pointerscan_controller.Destroy;
var
  i: integer;
begin
  terminate;
  waitfor;

  if connector <> nil then
  begin
    connector.Terminate;
    connector.WaitFor;
    FreeAndNil(connector);
  end;

  if connectorcs <> nil then
    FreeAndNil(connectorcs);

  if listensocket <> THandle(-1) then
  begin
    closesocket(listensocket);
    listensocket := THandle(-1);
  end;

  if instantrescan then
  begin
    for i := 0 to length(instantrescanfiles) - 1 do
    begin
      if instantrescanfiles[i].plist <> nil then
        FreeAndNil(instantrescanfiles[i].plist);

      if instantrescanfiles[i].progresslabel <> nil then
        FreeAndNil(instantrescanfiles[i].progresslabel);

      if instantrescanfiles[i].progressbar <> nil then
        FreeAndNil(instantrescanfiles[i].progressbar);
    end;

  end;

  if resume_ptr_file_reader <> nil then
    FreeAndNil(resume_ptr_file_reader);

  if parentcs <> nil then
    FreeAndNil(parentcs);

  if childnodescs <> nil then
    FreeAndNil(childnodescs);

  if localscanners_cs <> nil then
    FreeAndNil(localscanners_cs);

  if pointerlisthandler <> nil then
    FreeAndNil(pointerlisthandler);

  if overflowqueuecs <> nil then
    FreeAndNil(overflowqueuecs);

  if pathqueue_cs <> nil then
    FreeAndNil(pathqueue_cs);

  if parent_updater <> nil then
    FreeAndNil(parent_updater);

  {$ifdef windows}
  closehandle(pathqueue_semaphore);
  {$else}
  if pathqueue_semaphore <> nil then
    FreeAndNil(pathqueue_semaphore);
  {$endif}

  inherited Destroy;
end;

end.
