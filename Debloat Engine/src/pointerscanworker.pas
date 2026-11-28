unit PointerscanWorker;

{$mode delphi}

interface

{$ifdef darwin}
uses
  macport, Classes, SysUtils, syncobjs, PointerscanStructures, ProcessHandlerUnit, pointervaluelist,
  pointeraddresslist, NewKernelHandler, zstream, zstreamext, macportdefines, SyncObjs2, math;
{$endif}

{$ifdef windows}
uses
  windows, Classes, SysUtils, syncobjs, PointerscanStructures, ProcessHandlerUnit, pointervaluelist,
  pointeraddresslist, NewKernelHandler, zstream, zstreamext;
{$endif}

type
  t_pointerscan_worker = class(tthread)
  private

    pointersize: integer;
    fOnException: TNotifyEvent;

    temppathqueue: t_path_queue_element;

    procedure rscan(valuetofind: ptrUint; level: valSint);
    procedure store_path(level: valSint; moduleid: integer; offset: ptruint);
    function do_rescan(level: valSint; moduleid: integer; offset: ptruint): boolean;
  protected
    fhasresults: boolean;
    results: tstream;
    procedure Initialize; virtual; abstract;
    procedure flush_results; virtual; abstract;
    procedure flush_if_needed; virtual;
  public
    pointerlisthandler: t_reverse_pointer_list_handler;
    {$ifdef windows}
    pathqueue_semaphore: THandle;
    {$else}
    pathqueue_semaphore: TSemaphore;
    {$endif}
    pathqueuelength: ^integer;
    pathqueue_cs: TCriticalSection;
    path_queue: p_main_path_queue;

    out_of_disk_space: ^boolean;

    must_end_with_specific_offset: boolean;
    must_end_with_specific_offset_max_deviation: dword;
    mustendwithoffsetlist: array of dword;

    use_heap_data: boolean;
    use_only_heap_data: boolean;

    only_one_static_in_path: boolean;

    valuetofind: ptrUint;
    maxlevel: integer;
    structsize: integer;

    startlevel: integer;
    alligned: boolean;
    staticonly: boolean;
    no_loop: boolean;

    limit_to_max_offsets_per_node: boolean;
    max_offsets_per_node: integer;

    is_flushing: boolean;
    time_spent_writing: qword;
    currentwritestart: qword;

    isdone: boolean;
    has_terminated: boolean;

    stop: boolean;

    tempresults: array of dword;
    valuelist: array of ptruint;

    currentaddress: pointer;
    currentlevel: integer;
    looking_for_min: ptrUint;
    looking_for_max: ptrUint;

    haserror: boolean;
    errorstring: string;

    paths_evaluated: qword;
    pointersfound: qword;

    negative_offsets: boolean;
    compressedptr: boolean;
    max_bit_count_module_index: dword;
    max_bit_count_module_offset: dword;
    max_bit_count_level: dword;
    max_bit_count_offset: dword;

    mask_module_index: dword;
    mask_level: dword;
    mask_offset: dword;

    compressed_entry: pbytearray;
    compressed_entry_size: integer;

    mustendwithoffsetlistlength: integer;

    instantrescan: boolean;
    instantrescanlistcount: integer;
    instantrescanlist: array of t_pointer_list_handler;
    instantrescanaddress: array of ptruint;

    savestate: boolean;
    overflow_queue_writer: t_queue_writer_method;

    function has_results_pending: boolean;

    procedure save_state_and_terminate;

    procedure Execute; override;
    constructor Create(suspended: boolean);
    destructor Destroy; override;

    property OnException: TNotifyEvent read fOnException write fOnException;
  end;

  t_flush_results_event = function(size: integer; m: TMemoryStream): boolean of object;

  t_pointerscan_worker_network = class(t_pointerscan_worker)
  private
    f_flush_size: integer;
    f_on_flush_results: t_flush_results_event;
    resultscs: t_compressionstream_with_position_support;
    resultsms: TMemorystream;
    procedure set_flush_size(size: integer);
  protected
    procedure Initialize; override;
    procedure flush_results; override;
    procedure flush_if_needed; override;
  public
    destructor Destroy; override;

    property on_flush_results: t_flush_results_event read f_on_flush_results
      write f_on_flush_results;
    property FlushSize: integer read f_flush_size write set_flush_size;
  end;

  t_pointerscan_worker_local = class(t_pointerscan_worker)
  private
    ffilename: string;
    resultsfile: tfilestream;
    resultsms: TMemorystream;
  protected
    procedure Initialize; override;
    procedure flush_results; override;
  public
    constructor Create(suspended: boolean; filename: string);
    destructor Destroy; override;

    property filename: string read ffilename;
  end;

implementation

uses {$ifdef windows}frmMemoryAllocHandlerUnit,{$endif} pointerscancontroller;

procedure t_pointerscan_worker_network.Initialize;
begin

  resultsms := tmemorystream.Create;
  resultscs := t_compressionstream_with_position_support.Create(cldefault, resultsms);

  results := resultscs;
end;

procedure t_pointerscan_worker_network.set_flush_size(size: integer);
begin
  f_flush_size := max(4096, min(size, 15 * 1024 * 1024));

end;

procedure t_pointerscan_worker_network.flush_if_needed;
begin

  if (resultscs.Position > f_flush_size) or (resultsms.position > f_flush_size) then
    flush_results;
end;

procedure t_pointerscan_worker_network.flush_results;
var
  size: integer;
begin
  if not haserror then
  begin
    currentwritestart := gettickcount64;
    is_flushing := True;

    size := resultscs.Position;

    resultscs.Free;
    resultsms.position := 0;

    if assigned(f_on_flush_results) then
    begin
      while not f_on_flush_results(size, resultsms) do
      begin
        if terminated then break;
        sleep(10 + random(500));
      end;
    end;

    resultsms.position := 0;
    resultscs := t_compressionstream_with_position_support.Create(cldefault, resultsms);

    results := resultscs;

    is_flushing := False;
    Inc(time_spent_writing, gettickcount64 - currentwritestart);

    fHasResults := False;
  end;
end;

destructor t_pointerscan_worker_network.Destroy;
begin
  if resultscs <> nil then
    resultscs.Free;

  if resultsms <> nil then
    resultsms.Free;

  inherited Destroy;
end;

procedure t_pointerscan_worker_local.Initialize;
begin
  resultsms := tmemorystream.Create;
  resultsms.SetSize(16 * 1024 * 1024);

  results := resultsms;

  if fileexists(filename) then
  begin

    resultsfile := tfilestream.Create(filename, fmOpenWrite or fmShareDenyNone);
    resultsfile.Seek(0, soEnd);
  end
  else
  begin

    resultsfile := tfilestream.Create(filename, fmcreate);
    resultsfile.Free;
    resultsfile := tfilestream.Create(filename, fmOpenWrite or fmShareDenyNone);
  end;
end;

procedure t_pointerscan_worker_local.flush_results;
begin
  if not haserror then
  begin
    currentwritestart := gettickcount64;
    is_flushing := True;

    resultsfile.WriteBuffer(resultsms.Memory^, resultsms.Position);
    results.Seek(0, sofrombeginning);

    is_flushing := False;
    Inc(time_spent_writing, gettickcount64 - currentwritestart);
  end;
end;

constructor t_pointerscan_worker_local.Create(suspended: boolean; filename: string);
begin
  self.ffilename := filename;

  inherited Create(suspended);
end;

destructor t_pointerscan_worker_local.Destroy;
begin
  if resultsfile <> nil then
    FreeAndNil(resultsfile);

  if resultsms <> nil then
    resultsms.Free;

  inherited Destroy;
end;

procedure t_pointerscan_worker.save_state_and_terminate;
begin
  savestate := True;
  Terminate;
end;

function t_pointerscan_worker.has_results_pending: boolean;
begin
  Result := fHasResults;
end;

constructor t_pointerscan_worker.Create(suspended: boolean);
begin
  isdone := True;

  pointersize := processhandler.pointersize;

  inherited Create(suspended);
end;

destructor t_pointerscan_worker.Destroy;
begin
  if compressed_entry <> nil then
    FreeMemAndNil(compressed_entry);

  inherited Destroy;
end;

procedure t_pointerscan_worker.Execute;
var
  wr: dword;
  i: integer;
begin

  self.NameThreadForDebugging('Worker thread');
  try
    try
      Initialize;

      if must_end_with_specific_offset_max_deviation = 0 then
        compressed_entry_size := max_bit_count_module_offset + max_bit_count_module_index +
          max_bit_count_level + max_bit_count_offset * (maxlevel - mustendwithoffsetlistlength)
      else
        compressed_entry_size := max_bit_count_module_offset + max_bit_count_module_index +
          max_bit_count_level + max_bit_count_offset * maxlevel;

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

      while (not terminated) do
      begin
        {$ifdef windows}
        wr:=WaitForSingleObject(pathqueue_semaphore, 500);
        if wr=WAIT_OBJECT_0 then
        {$else}
        if pathqueue_semaphore.TryAcquire(500) then
        {$endif}
        begin
          if stop or terminated then
          begin
            {$ifdef windows}
            ReleaseSemaphore(pathqueue_semaphore, 1, nil);
            {$else}
            pathqueue_semaphore.Release;
            {$endif}
            exit;
          end;

          if out_of_disk_space^ then
          begin
            {$ifdef windows}
            ReleaseSemaphore(pathqueue_semaphore, 1, nil);
            {$else}
            pathqueue_semaphore.Release;
            {$endif}

            sleep(2000);
            continue;
          end;

          pathqueue_cs.Enter;
          if pathqueuelength^ > 0 then
          begin
            Dec(pathqueuelength^);
            i := pathqueuelength^;

            valuetofind := path_queue[i].valuetofind;
            startlevel := path_queue[i].startlevel;

            CopyMemory(@tempresults[0], @path_queue[i].tempresults[0], maxlevel * sizeof(dword));
            if no_loop then
              CopyMemory(@valuelist[0], @path_queue[i].valuelist[0], maxlevel * sizeof(ptruint));
          end;

          isdone := False;
          pathqueue_cs.Leave;

          try
            rscan(valuetofind, startlevel);
          finally
            isdone := True;
          end;
        end;

        if stop or terminated then exit;
      end;

    except
      on e: Exception do
      begin
        OutputDebugString('ScanWorker has error');
        haserror := True;
        errorstring := 'ReverseScanWorker:' + e.message;

        if assigned(fOnException) then
          fOnException(self);

        terminate;
      end;
    end;
  finally
    isdone := True;
    has_terminated := True;

    flush_results;

    OutputDebugString('Scanworker is done');
  end;

end;

function t_pointerscan_worker.do_rescan(level: valSint; moduleid: integer;
  offset: ptruint): boolean;
var
  i, j: integer;
  a: ptruint;
begin
  Result := False;
  for i := 0 to instantrescanlistcount - 1 do
  begin
    a := instantrescanlist[i].get_address_from_module_index_plus_offset(moduleid, offset);

    for j := level downto 0 do
    begin
      a := instantrescanlist[i].getPointer(a);
      if a = 0 then exit;
      a := a + tempresults[j];
    end;

    if a <> instantrescanaddress[i] then exit;
  end;

  Result := True;
end;

procedure t_pointerscan_worker.store_path(level: valSint; moduleid: integer; offset: ptruint);
var
  i: integer;

  bd8, bm8: dword;

  bit: integer;
  endlevel: integer;
begin
  if instantrescan and (not do_rescan(level, moduleid, offset)) then exit;

  Inc(pointersfound);

  if compressedptr then
  begin

    if (must_end_with_specific_offset_max_deviation = 0) and (level < (mustendwithoffsetlistlength - 1))
    then exit;

    bit := 0;

    pqword(compressed_entry)^ := offset;
    bit := bit + max_bit_count_module_offset;

    bd8 := bit shr 3;
    pdword(@compressed_entry[bd8])^ := moduleid;
    bit := bit + max_bit_count_module_index;

    bd8 := bit shr 3;
    bm8 := bit and $7;

    if must_end_with_specific_offset_max_deviation = 0 then
      pdword(@compressed_entry[bd8])^ := pdword(@compressed_entry[bd8])^ and
        (not (mask_level shl bm8)) or ((1 + (level - mustendwithoffsetlistlength)) shl bm8)
    else
      pdword(@compressed_entry[bd8])^ := pdword(@compressed_entry[bd8])^ and
        (not (mask_level shl bm8)) or ((1 + (level)) shl bm8);

    bit := bit + max_bit_count_level;

    if must_end_with_specific_offset_max_deviation = 0 then
      endlevel := mustendwithoffsetlistlength
    else
      endlevel := 0;

    for i := endlevel to level do
    begin
      bd8 := bit shr 3;
      bm8 := bit and $7;

      if alligned then
        pdword(@compressed_entry[bd8])^ := pdword(@compressed_entry[bd8])^ and
          (not (mask_offset shl bm8)) or ((tempresults[i] shr 2) shl bm8)
      else
        pdword(@compressed_entry[bd8])^ := pdword(@compressed_entry[bd8])^ and
          (not (mask_offset shl bm8)) or ((tempresults[i]) shl bm8);

      bit := bit + max_bit_count_offset;
    end;

    results.WriteBuffer(compressed_entry^, compressed_entry_size);

  end
  else
  begin
    results.WriteDword(moduleid);
    results.WriteQword(offset);

    i := level + 1;
    results.WriteDword(i);
    results.WriteBuffer(tempresults[0], maxlevel * sizeof(tempresults[0]));
  end;

  fhasresults := True;
  flush_if_needed;
end;

procedure t_pointerscan_worker.flush_if_needed;
begin

  if results.position > 15 * 1024 * 1024 then
    flush_results;
end;

procedure t_pointerscan_worker.rscan(valuetofind: ptrUint; level: valSint);
var
  p: ^byte;
  pd: ^dword absolute p;
  pq: ^qword absolute p;

  i, j: valSint;
  added_to_queue: boolean;

  exact_offset: boolean;
  {$ifdef windows}
    mae: tmemory_allocevent;
  {$endif}

  ev: ptruint;
  startvalue: ptrUint;
  stopvalue: ptrUint;
  plist: PPointerlist;

  nostatic: t_static_data;
  dont_go_deeper: boolean;
  different_offsets_in_this_node: integer;
  locked: boolean;
begin
  if (level >= maxlevel) or (terminated and (not savestate)) then
    exit;

  currentlevel := level;
  different_offsets_in_this_node := 0;

  exact_offset := must_end_with_specific_offset and (length(mustendwithoffsetlist) - 1 >= level);

  if exact_offset then
  begin
    ev := valuetofind - mustendwithoffsetlist[level];

    startvalue := ev - must_end_with_specific_offset_max_deviation;
    stopvalue := ev + must_end_with_specific_offset_max_deviation;
    if stopvalue > valuetofind then
      stopvalue := valuetofind;
  end
  else
  begin
    startvalue := valuetofind - structsize;
    stopvalue := valuetofind;
    if negative_offsets then Inc(stopvalue, structsize);

    if startvalue > stopvalue then startvalue := 0;

    {$ifdef windows}
    if use_heap_data then
    begin
      mae:=frm_memory_alloc_handler.FindAddress(@frm_memory_alloc_handler.heap_baselevel, valuetofind);
      if mae<>nil then
      begin
        exact_offset:=true;
        startvalue:=mae.BaseAddress;
        stopvalue:=startvalue;
      end
      else
       if use_only_heap_data then
         exit;
    end;
    {$endif}
  end;

  if no_loop then
  begin

    for i := 0 to level - 1 do
      if valuelist[i] = valuetofind then
      begin
        exit;
      end;

    valuelist[level] := valuetofind;
  end;

  looking_for_min := startvalue;
  looking_for_max := stopvalue;

  dont_go_deeper := False;
  plist := nil;
  while stopvalue >= startvalue do
  begin
    if plist = nil then
      plist := pointerlisthandler.find_pointer_value(startvalue, stopvalue);

    if plist <> nil then
    begin
      tempresults[level] := valuetofind - stopvalue;

      for j := 0 to plist.pos - 1 do
      begin
        {$ifdef benchmarkps}
        inc(paths_evaluated);
        {$endif}

        if (plist.list[j].staticdata = nil) then
        begin
          if (not dont_go_deeper) then
          begin

            if (level + 1) < maxlevel then
            begin
              added_to_queue := False;

              if (not terminated) and (not out_of_disk_space^) then
              begin

                if ((level + 3 < maxlevel) and
                  (((pathqueuelength^ < MAXQUEUESIZE -
                  (MAXQUEUESIZE div 3))) or ((level <= 2) and
                  (pathqueuelength^ < MAXQUEUESIZE - (MAXQUEUESIZE div 8))) or
                  ((level <= 1) and (pathqueuelength^ < MAXQUEUESIZE - (MAXQUEUESIZE div 16))) or
                  ((level = 0) and (pathqueuelength^ < MAXQUEUESIZE - 1)))) or
                  (pathqueuelength^ = 0) then
                begin
                  if (not Terminated) or savestate then
                  begin

                    locked := pathqueue_cs.tryEnter;
                    if not locked and (level <= 2) then locked := pathqueue_cs.tryEnter;
                    if not locked and (level <= 1) then
                    begin

                      sleep(0);
                      locked := pathqueue_cs.tryEnter;
                      if not locked then
                      begin

                        sleep(0);
                        locked := pathqueue_cs.tryEnter;
                      end;
                    end;

                    if not locked and (level = 0) then
                    begin

                      pathqueue_cs.Enter;
                      locked := True;
                    end;

                    if locked then
                    begin
                      if pathqueuelength^ < MAXQUEUESIZE - 1 then
                      begin

                        CopyMemory(@path_queue[pathqueuelength^].tempresults[0],
                          @tempresults[0], maxlevel * sizeof(dword));
                        if no_loop then
                          CopyMemory(@path_queue[pathqueuelength^].valuelist[0],
                            @valuelist[0], maxlevel * sizeof(ptruint));

                        path_queue[pathqueuelength^].startlevel := level + 1;
                        path_queue[pathqueuelength^].valuetofind := plist.list[j].address;

                        Inc(pathqueuelength^);
                        {$ifdef windows}
                        ReleaseSemaphore(pathqueue_semaphore, 1, nil);
                        {$else}
                        pathqueue_semaphore.Release;
                        {$endif}

                        added_to_queue := True;
                      end;
                      pathqueue_cs.Leave;
                    end;
                  end
                  else
                    exit;
                end;

                if not added_to_queue then
                begin

                  rscan(plist.list[j].address, level + 1);

                end;

              end
              else
              begin

                if out_of_disk_space^ or savestate then
                begin

                  temppathqueue.startlevel := level + 1;
                  temppathqueue.valuetofind := plist.list[j].address;

                  if length(temppathqueue.tempresults) < length(tempresults) then
                    setlength(temppathqueue.tempresults, length(tempresults));

                  CopyMemory(@temppathqueue.tempresults[0], @tempresults[0],
                    maxlevel * sizeof(dword));

                  if length(temppathqueue.valuelist) < length(valuelist) then
                    setlength(temppathqueue.valuelist, length(valuelist));

                  CopyMemory(@temppathqueue.valuelist[0], @valuelist[0], maxlevel * sizeof(PtrUInt));

                  overflow_queue_writer(self, temppathqueue);
                end
                else
                  exit;

              end;

              if (not staticonly) then
              begin
                nostatic.moduleindex := $FFFFFFFF;
                nostatic.offset := plist.list[j].address;
                store_path(level, -1, plist.list[j].address);
              end;

            end
            else
            begin

              if (not staticonly) then
              begin
                nostatic.moduleindex := $FFFFFFFF;
                nostatic.offset := plist.list[j].address;
                store_path(level, -1, plist.list[j].address);
              end;
            end;

          end;
        end
        else
        begin

          store_path(level, plist.list[j].staticdata.moduleindex, plist.list[j].staticdata.offset);

          if only_one_static_in_path then dont_go_deeper := True;
        end;
      end;

      if limit_to_max_offsets_per_node then
      begin
        if level > 0 then
          Inc(different_offsets_in_this_node);

        if (different_offsets_in_this_node >= max_offsets_per_node) then
          exit;
      end;

      plist := plist.previous;
      if plist <> nil then
        stopvalue := plist.pointervalue
      else
        exit;

    end else
    begin
      {$ifdef benchmarkps}
      inc(paths_evaluated);
      {$endif}
      exit;
    end;

  end;
end;

end.
