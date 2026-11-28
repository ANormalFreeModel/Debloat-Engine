unit frmMemoryAllocHandlerUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, symbolhandler, symbolhandlerstructs, CEFuncProc, NewKernelHandler,
  autoassembler, ExtCtrls, ComCtrls, stacktrace2, Math, Menus, syncobjs, Contnrs, circularbuffer,
  LResources, commonTypeDefs, betterControls;

const
  HOOKEVENT_ALLOC = 0;
  HOOKEVENT_FREE = 1;
  HOOKEVENT_HEAPALLOC = 2;
  HOOKEVENT_HEAPFREE = 3;
  HOOKEVENT_HEAPDESTROY = 4;

type
  t_alloc_data = record
    handle: qword;
    baseaddress: qword;
    allocationType: dword;
    protect: dword;
    size: dword;
    esp: qword;
  end;

  t_free_data = record
    handle: qword;
    baseaddress: qword;
    size: dword;
    FreeType: dword;
  end;

  t_heap_alloc_data = record
    HeapHandle: qword;
    Flags: DWORD;
    Size: dword;
    esp: qword;
    address: qword;
  end;

  t_heap_free_data = record
    HeapHandle: qword;
    Flags: dword;
    HeapBase: qword;
  end;

  t_heap_destroy_data = record
    HeapHandle: qword;
  end;

  t_hook_event = record
    eventtype: integer;
    case integer of
      HOOKEVENT_ALLOC: (alloc_event: t_alloc_data);
      HOOKEVENT_FREE: (free_event: t_free_data);
      HOOKEVENT_HEAPALLOC: (heap_alloc_event: t_heap_alloc_data);
      HOOKEVENT_HEAPFREE: (heap_free_event: t_heap_free_data);
      HOOKEVENT_HEAPDESTROY: (heap_destroy_event: t_heap_destroy_data);
  end;

type
  tmemory_allocevent = class
  private
  public
    hook_event: t_hook_event;

    BaseAddress: ptrUint;

    procedure Assign(o: tmemory_allocevent);
  end;

type
  p_mem_rec_table = ^t_mem_rec_table;
  p_mem_rec_table_array = ^t_mem_rec_table_array;
  t_mem_rec_table = record
    case integer of
      1: (memallocevent: tmemory_allocevent);
      2: (memrec_array: p_mem_rec_table_array);
  end;
  t_mem_rec_table_array = array [0..15] of t_mem_rec_table;

type
  t_display_thread = class(tthread)
  private
    maxlevel: integer;
    procedure AddAddress(addresslist: p_mem_rec_table_array; memallocevent: tmemory_allocevent);
    procedure removeaddress(addresslist: p_mem_rec_table_array;
      memallocevent: tmemory_allocevent);
  public
    cs_object_list: TCriticalSection;
    object_queue: t_circular_object_buffer;
    list_contains_entries: TEvent;

    errorcount: dword;
    heapcount: integer;

    procedure add_object_free(o: tmemory_allocevent);
    procedure add_object_alloc(o: tmemory_allocevent);
    procedure add_object_heap_alloc(o: tmemory_allocevent);
    procedure add_object_heap_free(o: tmemory_allocevent);
    procedure add_object_heap_destroy(o: tmemory_allocevent);
    procedure add_object_heap_destroy2(a: p_mem_rec_table_array; level: integer;
      heaphandle: qword);
    procedure addobject(objecttoadd: tmemory_allocevent);
    procedure Execute; override;
    constructor Create(suspended: boolean);
    destructor Destroy; override;
  end;

type
  t_alloc_watcher = class(TThread)
  private
    HasSetupDataEvent: THandle;
    CEHasHandledItEvent: THandle;
    hook_event_data_address: ptrUint;

    errorcount: dword;

    hook_event: t_hook_event;
    maxlevel: integer;
    procedure alloc_event;
    procedure free_event;
    procedure heap_alloc_event;
    procedure heap_free_event;
    procedure headp_destroy_event;

    procedure add_object_to_list(o: tmemory_allocevent);
  public
    procedure Execute; override;
    constructor Create(suspended: boolean; HasSetupDataEvent: THandle;
      CEHasHandledItEvent: THandle; hook_event_data_address: ptrUint);
  end;

type

  tfrm_memory_alloc_handler = class(TForm)
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    lbl_base_address: TLabel;
    lbl_flags: TLabel;
    lbl_heap_handle: TLabel;
    lblSize: TLabel;
    Panel2: TPanel;
    StatusBar1: TStatusBar;
    Timer1: TTimer;
    GroupBox1: TGroupBox;
    Panel1: TPanel;
    Edit1: TEdit;
    Button1: TButton;
    lbl_err: TLabel;
    btnReload: TButton;
    cb_hook_allocs: TCheckBox;
    procedure cb_hook_allocs_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure group_box1_click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure btnReloadClick(Sender: TObject);
    procedure cb_hook_allocs_click(Sender: TObject);
  private
    HasSetupDataEvent: THandle;
    CEHasHandledItEvent: THandle;
    CEInitializationFinished: THandle;
    watcher: t_alloc_watcher;
    hook_event_data_address: ptrUint;

    hookscript: TStringList;

    disableinfo: t_disable_info;

    maxlevel: integer;
    pointermask: integer;
  public

    memrec_cs: TCriticalSection;
    heap_baselevel: t_mem_rec_table_array;
    alloc_base_level: t_mem_rec_table_array;

    hookedprocessid: dword;
    displaythread: t_display_thread;

    function FindAddress(addresslist: p_mem_rec_table_array; address: ptrUint): tmemory_allocevent;
    function wait_for_initialization_to_finish: boolean;
  end;

var
  frm_memory_alloc_handler: tfrm_memory_alloc_handler;

implementation

uses frmautoinjectunit, MemoryBrowserFormUnit, processhandlerunit, Globals;

resourcestring
  rs_queued_memory_events_waiting = 'Queued memory events waiting: %s';
  rs_heapcount = 'Heapcount=%s';
  rs_failure_to_initialize = 'Failure to initialize';
  rs_failure_to_hook = 'Failure to hook';
  rs_event1_failure = 'Event1 failure:';
  rs_event2_failure = 'Event2 failure:';
  rs_event3_failure = 'Event3 failure:';

procedure t_display_thread.removeaddress(addresslist: p_mem_rec_table_array;
  memallocevent: tmemory_allocevent);
var
  level: integer;
  entrynr: integer;
  currentarray: p_mem_rec_table_array;
  i: integer;
  temp: tmemory_allocevent;
begin
  level := 0;
  currentarray := addresslist;
  while level < maxlevel do
  begin
    entrynr := memallocevent.baseaddress shr ((maxlevel - level) * 4) and $f;
    if currentarray[entrynr].memrec_array = nil then
      exit;

    currentarray := currentarray[entrynr].memrec_array;

    Inc(level);
  end;

  entrynr := memallocevent.baseaddress shr ((maxlevel - level) * 4) and $f;
  if currentarray[entrynr].memallocevent <> nil then
  begin

    temp := currentarray[entrynr].memallocevent;
    currentarray[entrynr].memallocevent := nil;

    if addresslist = @frm_memory_alloc_handler.heap_baselevel then
      Dec(heapcount);

    temp.Free;
  end;
end;

procedure t_display_thread.AddAddress(addresslist: p_mem_rec_table_array;
  memallocevent: tmemory_allocevent);
var
  level: integer;
  entrynr: integer;
  temp, currentarray: p_mem_rec_table_array;
  temp2: tmemory_allocevent;
  i: integer;
begin
  level := 0;
  currentarray := addresslist;
  while level < maxlevel do
  begin

    entrynr := memallocevent.baseaddress shr ((maxlevel - level) * 4) and $f;
    if currentarray[entrynr].memrec_array = nil then
    begin
      GetMem(temp, sizeof(t_mem_rec_table_array));
      ZeroMemory(temp, sizeof(t_mem_rec_table_array));
      currentarray[entrynr].memrec_array := temp;
    end;

    currentarray := currentarray[entrynr].memrec_array;

    Inc(level);
  end;

  entrynr := memallocevent.baseaddress shr ((maxlevel - level) * 4) and $f;
  if currentarray[entrynr].memallocevent <> nil then
  begin
    temp2 := currentarray[entrynr].memallocevent;
    currentarray[entrynr].memallocevent := nil;
    temp2.Free;
  end;

  currentarray[entrynr].memallocevent := memallocevent;

  if addresslist = @frm_memory_alloc_handler.heap_baselevel then
    Inc(heapcount);

end;

procedure t_display_thread.add_object_heap_alloc(o: tmemory_allocevent);
begin
  addaddress(@frm_memory_alloc_handler.heap_baselevel, o);
end;

procedure t_display_thread.add_object_heap_free(o: tmemory_allocevent);
var
  First, last: integer;
  j, k: integer;
  x: integer;
  temp: dword;
begin
  removeaddress(@frm_memory_alloc_handler.heap_baselevel, o);
  o.Free;
end;

procedure t_display_thread.add_object_heap_destroy2(a: p_mem_rec_table_array;
  level: integer; heaphandle: qword);
var
  i: integer;
  temp: tmemory_allocevent;
begin
  if level = maxlevel then
  begin
    for i := 0 to 15 do
      if (a[i].memallocevent <> nil) and
        (a[i].memallocevent.hook_event.heap_alloc_event.HeapHandle = heaphandle) then
      begin

        temp := a[i].memallocevent;
        a[i].memallocevent := nil;
        Dec(heapcount);
        temp.Free;
      end;
  end
  else
    for i := 0 to 15 do
    begin
      if a[i].memrec_array <> nil then
        add_object_heap_destroy2(a[i].memrec_array, level + 1, heaphandle);
    end;

end;

procedure t_display_thread.add_object_heap_destroy(o: tmemory_allocevent);
var
  i: integer;
  level: integer;
  destroyed_handle: pointer;
begin
  add_object_heap_destroy2(@frm_memory_alloc_handler.heap_baselevel, 0,
    o.hook_event.heap_destroy_event.HeapHandle);
end;

procedure t_display_thread.add_object_alloc(o: tmemory_allocevent);
var
  s: string;
  First, last: integer;
  x, i, j, k, l: integer;
  temp: dword;
  insert: boolean;
begin
  addaddress(@frm_memory_alloc_handler.alloc_base_level, o);
end;

procedure t_display_thread.add_object_free(o: tmemory_allocevent);
var
  First, last: integer;
  x, j, k: integer;
  temp: dword;
begin
  removeaddress(@frm_memory_alloc_handler.alloc_base_level, o);
  o.Free;
end;

procedure t_display_thread.addobject(objecttoadd: tmemory_allocevent);
begin
  try
    case objecttoadd.hook_event.eventtype of
      HOOKEVENT_FREE: add_object_free(objecttoadd);
      HOOKEVENT_ALLOC: add_object_alloc(objecttoadd);
      HOOKEVENT_HEAPALLOC: add_object_heap_alloc(objecttoadd);
      HOOKEVENT_HEAPFREE: add_object_heap_free(objecttoadd);
      HOOKEVENT_HEAPDESTROY: add_object_heap_destroy(objecttoadd);
    end;
  except
    Inc(errorcount);
    OutputDebugString('Exception in TDisplayThread.addobject2. objecttoadd=' +
      inttohex(ptrUint(objecttoadd), 8));
  end;
end;

procedure t_display_thread.Execute;
var
  o: tmemory_allocevent;
begin
  while not terminated do
  begin
    try
      o := nil;
      cs_object_list.Enter;
      try
        if object_queue.Count > 0 then
          o := tmemory_allocevent(object_queue.Read);
      finally
        cs_object_list.Leave;
      end;

      if o <> nil then
      begin
        frm_memory_alloc_handler.memrec_cs.enter;
        try
          addobject(o)
        finally
          frm_memory_alloc_handler.memrec_cs.leave;
        end;
      end
      else
        list_contains_entries.WaitFor(1000);

    except
      Inc(errorcount);
      OutputDebugString('Error in TDisplayThread.execute');
    end;
  end;
end;

constructor t_display_thread.Create(suspended: boolean);
begin
  cs_object_list := TCriticalSection.Create;
  object_queue := t_circular_object_buffer.Create(5000000, 1000);

  list_contains_entries := TEvent.Create(nil, False, False, '');

  if processhandler.is64Bit then
    maxlevel := 15
  else
    maxlevel := 7;

  inherited Create(suspended);
end;

destructor t_display_thread.Destroy;
begin
  if cs_object_list <> nil then
    FreeAndNil(cs_object_list);

  if list_contains_entries <> nil then
    FreeAndNil(list_contains_entries);

  if object_queue <> nil then
    FreeAndNil(object_queue);

  inherited Destroy;
end;

procedure t_alloc_watcher.add_object_to_list(o: tmemory_allocevent);
begin
  frm_memory_alloc_handler.displaythread.cs_object_list.Enter;
  try
    frm_memory_alloc_handler.displaythread.object_queue.Write(o)
  finally
    frm_memory_alloc_handler.displaythread.cs_object_list.Leave;
  end;
  frm_memory_alloc_handler.displaythread.list_contains_entries.SetEvent;
end;

procedure tmemory_allocevent.Assign(o: tmemory_allocevent);
var
  i: integer;
begin
  self.hook_event := o.hook_event;

end;

procedure t_alloc_watcher.alloc_event;
var
  s: integer;
  o: tmemory_allocevent;
begin
  {$IFDEF windows}
  o:=tmemory_allocevent.create;
  o.hook_event:=hook_event;
  o.BaseAddress:=hook_event.alloc_event.baseaddress;

  setevent(CEHasHandledItEvent);
  add_object_to_list(o);
  {$ENDIF}
end;

procedure t_alloc_watcher.free_event;
var
  o: tmemory_allocevent;
begin
  {$IFDEF windows}
  o:=tmemory_allocevent.create;
  o.hook_event:=hook_event;
  o.BaseAddress:=hook_event.free_event.baseaddress;

  setevent(CEHasHandledItEvent);
  add_object_to_list(o);
  {$ENDIF}
end;

procedure t_alloc_watcher.heap_alloc_event;
var
  o: tmemory_allocevent;
var
  s: integer;
begin
  {$IFDEF windows}
  o:=tmemory_allocevent.create;
  o.hook_event:=hook_event;
  o.BaseAddress:=ptrUint(hook_event.heap_alloc_event.address);

  setevent(CEHasHandledItEvent);
  add_object_to_list(o);
  {$ENDIF}
end;

procedure t_alloc_watcher.heap_free_event;
var
  o: tmemory_allocevent;
begin
  {$IFDEF windows}
  o:=tmemory_allocevent.create;
  o.hook_event:=hook_event;
  o.BaseAddress:=ptrUint(hook_event.heap_free_event.HeapBase);
  setevent(CEHasHandledItEvent);
  add_object_to_list(o);
  {$ENDIF}
end;

procedure t_alloc_watcher.headp_destroy_event;
var
  o: tmemory_allocevent;
begin
  {$IFDEF windows}
  o:=tmemory_allocevent.create;
  o.hook_event:=hook_event;
  o.BaseAddress:=$0;

  setevent(CEHasHandledItEvent);
  add_object_to_list(o);
  {$ENDIF}
end;

procedure t_alloc_watcher.Execute;
var
  x: PtrUInt;
begin
  {$IFDEF windows}
  while not terminated do
  begin
    try
      if waitforsingleobject(HasSetupDataEvent,500)=WAIT_OBJECT_0 then
      begin
        if readprocessmemory(processhandle, pointer(hook_event_data_address),@hook_event,sizeof(hook_event),x) then
        begin
          case hook_event.eventtype of
            HOOKEVENT_ALLOC : alloc_event;
            HOOKEVENT_FREE  : free_event;
            HOOKEVENT_HEAPALLOC : heap_alloc_event;
            HOOKEVENT_HEAPFREE  : heap_free_event;
            HOOKEVENT_HEAPDESTROY : headp_destroy_event;
          end;
        end;

      end;
    except
      inc(errorcount);
      OutputDebugString('Error in TAllocWatcher.execute');
    end;
  end;
  {$ENDIF}
end;

constructor t_alloc_watcher.Create(suspended: boolean; HasSetupDataEvent: THandle;
  CEHasHandledItEvent: THandle; hook_event_data_address: ptrUint);
begin
  self.HasSetupDataEvent := HasSetupDataEvent;
  self.CeHasHandledItEvent := CeHasHandledItEvent;

  self.hook_event_data_address := hook_event_data_address;

  if processhandler.is64Bit then
    maxlevel := 15
  else
    maxlevel := 7;

  inherited Create(suspended);
end;

procedure tfrm_memory_alloc_handler.FormCreate(Sender: TObject);
var
  injectionscript: TStringList;
  x, y, z: THandle;
  mi: tmoduleinfo;
  mname: string;
begin
  {$ifdef windows}

  if processhandler.is64Bit then
  begin
    maxlevel:=15;
    pointermask:=7;
  end
  else
  begin
    maxlevel:=7;
    pointermask:=3;
  end;

  memrec_cs:=TCriticalSection.Create;
  displaythread:=t_display_thread.create(false);
  injectionscript:=tstringlist.Create;
  try

    if processhandler.is64bit then
      mname:='allochook-x86_64.dll'
    else
      mname:='allochook-i386.dll';

    if not symhandler.getmodulebyname(mname,mi) then
    begin
      inject_dll(debloat_engine_dir+mname);
      symhandler.reinitialize(True);
    end;

    HasSetupDataEvent:=CreateEvent(nil, false, false, nil);
    CEHasHandledItEvent:=CreateEvent(nil,false,false,nil);
    CEInitializationFinished:=CreateEvent(nil,true,false,nil);

    x:=0;
    if not DuplicateHandle(GetCurrentProcess, HasSetupDataEvent, processhandle, @x, 0, false, DUPLICATE_SAME_ACCESS	) then
      raise exception.Create(rs_event1_failure+inttostr(getlasterror));

    y:=0;
    if not DuplicateHandle(GetCurrentProcess, CEHasHandledItEvent, processhandle, @y, 0, false, DUPLICATE_SAME_ACCESS	) then
      raise exception.Create(rs_event2_failure+inttostr(getlasterror));

    z:=0;
    if not DuplicateHandle(GetCurrentProcess, CEInitializationFinished, processhandle, @z, 0, false, DUPLICATE_SAME_ACCESS	) then
      raise exception.Create(rs_event3_failure+inttostr(getlasterror));

    injectionscript.Add('HasSetupDataEvent:');
    injectionscript.Add('DQ '+inttohex(x,8));
    injectionscript.Add('CEHasHandledItEvent:');
    injectionscript.Add('DQ '+inttohex(y,8));
    injectionscript.Add('CEInitializationFinished:');
    injectionscript.Add('DQ '+inttohex(z,8));

    if not auto_assemble(injectionscript,false) then raise exception.Create(rs_failure_to_hook);

    hook_event_data_address:=symhandler.get_address_from_name('HookEventData');

    watcher:=t_alloc_watcher.create(false, HasSetupDataEvent, CEHasHandledItEvent, hook_event_data_address);

    hookedprocessid:=processid;

    injectionscript.Clear;
    injectionscript.Add('CreateThread(CeInitializeAllocHook)');
    if not auto_assemble(injectionscript,false) then raise exception.Create(rs_failure_to_initialize);

  finally
    injectionscript.Free;
  end;

  {$endif}
end;

procedure tfrm_memory_alloc_handler.cb_hook_allocs_change(Sender: TObject);
begin

end;

procedure tfrm_memory_alloc_handler.FormDestroy(Sender: TObject);
begin
  if watcher <> nil then
    FreeAndNil(watcher);

  if HasSetupDataEvent > 0 then
    closehandle(HasSetupDataEvent);

  if CEHasHandledItEvent > 0 then
    closehandle(CEHasHandledItEvent);

end;

procedure tfrm_memory_alloc_handler.FormShow(Sender: TObject);
begin
  if processhandler.is64Bit then
    edit1.ClientWidth := canvas.TextWidth(' DDDDDDDD ')
  else
    edit1.ClientWidth := canvas.TextWidth(' DDDDDDDDDDDDD ');
end;

procedure tfrm_memory_alloc_handler.group_box1_click(Sender: TObject);
begin

end;

procedure tfrm_memory_alloc_handler.Timer1Timer(Sender: TObject);
begin
  StatusBar1.Panels[0].Text := Format(rs_queued_memory_events_waiting,
    [IntToStr(displaythread.object_queue.Count)]);
  Statusbar1.Panels[1].Text := Format(rs_heapcount, [IntToStr(displaythread.heapcount)]);
end;

procedure tfrm_memory_alloc_handler.Button1Click(Sender: TObject);
var
  Result: tmemory_allocevent;
begin
  Result := FindAddress(@heap_baselevel, StrToInt('$' + edit1.Text));

  if Result <> nil then
  begin
    lbl_heap_handle.Caption := inttohex(ptrUint(Result.hook_event.heap_alloc_event.HeapHandle), 8);
    lbl_flags.Caption := heapflagstostring(Result.hook_event.heap_alloc_event.Flags);
    lbl_base_address.Caption := inttohex(ptrUint(Result.hook_event.heap_alloc_event.address), 8);
    lblsize.Caption := IntToStr(Result.hook_event.heap_alloc_event.Size);
    if lbl_err.Visible then
      lbl_err.Visible := False;
  end else
  begin
    lbl_heap_handle.Caption := '-';
    lbl_flags.Caption := '-';

    if FindAddress(@alloc_base_level, StrToInt('$' + edit1.Text)) <> nil then
    begin
      lbl_base_address.Caption := inttohex(ptrUint(Result.hook_event.heap_alloc_event.address), 8);
      lblsize.Caption := IntToStr(Result.hook_event.heap_alloc_event.Size);
      lbl_err.Visible := True;
    end
    else
    begin
      lbl_base_address.Caption := '-';
      lblsize.Caption := '-';
      if lbl_err.Visible then
        lbl_err.Visible := False;
    end;
  end;
end;

type
  t_memrectablearraylist = array [0..15] of record
    arr: p_mem_rec_table_array;
    entrynr: integer;
    end;

function find_max_of_path(a: p_mem_rec_table_array; level: integer;
  maxlevel: integer): tmemory_allocevent;
var
  i: integer;
begin
  Result := nil;
  if level = maxlevel then
  begin
    for i := 15 downto 0 do
    begin
      if a[i].memallocevent <> nil then
      begin
        Result := a[i].memallocevent;
        exit;
      end;
    end;
  end
  else
  begin
    for i := 15 downto 0 do
    begin
      if a[i].memrec_array <> nil then
      begin
        Result := find_max_of_path(a[i].memrec_array, level + 1, maxlevel);
        if Result <> nil then exit;
      end;
    end;
  end;
end;

function findprevious(lvl: t_memrectablearraylist; level: integer;
  maxlevel: integer): tmemory_allocevent;
var
  i: integer;
  currentarray: p_mem_rec_table_array;
begin
  Result := nil;
  if level = maxlevel then
  begin
    currentarray := lvl[level].arr;
    for i := lvl[level].entrynr - 1 downto 0 do
    begin
      if currentarray[i].memallocevent <> nil then
      begin
        Result := currentarray[i].memallocevent;
        exit;
      end;
    end;

  end
  else
  begin
    currentarray := lvl[level].arr;
    for i := lvl[level].entrynr - 1 downto 0 do
    begin
      if currentarray[i].memrec_array <> nil then
      begin
        Result := find_max_of_path(currentarray[i].memrec_array, level + 1, maxlevel);
        if Result <> nil then exit;
      end;
    end;

  end;

  if level > 0 then
  begin
    lvl[level].entrynr := $f;
    Result := findprevious(lvl, level - 1, maxlevel);
  end;
end;

function tfrm_memory_alloc_handler.wait_for_initialization_to_finish: boolean;
begin
  {$IFDEF windows}
    result:=WaitForSingleObject(CEInitializationFinished,5000)=WAIT_OBJECT_0;
  {$ENDIF}
end;

function tfrm_memory_alloc_handler.FindAddress(addresslist: p_mem_rec_table_array;
  address: ptrUint): tmemory_allocevent;
var
  level: integer;
  entrynr: integer;
  currentarray: p_mem_rec_table_array;

  lvl: t_memrectablearraylist;
  i: integer;
begin
  zeromemory(@lvl, sizeof(t_memrectablearraylist));

  Result := nil;

  level := 0;
  currentarray := addresslist;

  while level < maxlevel do
  begin
    entrynr := address shr ((7 - level) * 4) and $f;
    lvl[level].arr := currentarray;
    lvl[level].entrynr := entrynr;

    if currentarray[entrynr].memrec_array = nil then
    begin

      Result := findprevious(lvl, level, maxlevel);
      if (Result <> nil) and (not InRangeX(address, Result.BaseAddress,
        Result.BaseAddress + Result.hook_event.heap_alloc_event.Size)) then
        Result := nil;

      exit;
    end;

    currentarray := currentarray[entrynr].memrec_array;

    Inc(level);
  end;

  entrynr := address shr ((maxlevel - level) * 4) and $f;
  lvl[level].arr := currentarray;
  lvl[level].entrynr := entrynr;

  if currentarray[entrynr].memallocevent <> nil then
    Result := currentarray[entrynr].memallocevent
  else
  begin

    Result := findprevious(lvl, level, maxlevel);
  end;

  if (Result <> nil) and (not InRangeX(address, Result.BaseAddress, Result.BaseAddress +
    Result.hook_event.heap_alloc_event.Size)) then
    Result := nil;
end;

procedure DeletePath(addresslist: p_mem_rec_table_array; level: integer; maxlevel: integer);
var
  i: integer;
begin
  if level = maxlevel then
  begin
    for i := 0 to 15 do
    begin
      if addresslist[i].memallocevent <> nil then
        FreeAndNil(addresslist[i].memallocevent);
    end;
  end
  else
  begin
    for i := 0 to 15 do
    begin
      if addresslist[i].memrec_array <> nil then
      begin
        deletepath(addresslist[i].memrec_array, level + 1, maxlevel);
        freememandnil(addresslist[i].memrec_array);

      end;
    end;

  end;

end;

procedure tfrm_memory_alloc_handler.btnReloadClick(Sender: TObject);
var
  injectionscript: TStringList;
  i: integer;
begin
  {$IFDEF windows}
  wait_for_initialization_to_finish;

  injectionscript:=TStringList.Create;
  memrec_cs.Enter;
  displaythread.cs_object_list.Enter;
  try

    DeletePath(@heap_baselevel, 0, maxlevel);
    displaythread.heapcount:=0;

    injectionscript.Add('CreateThread(CeInitializeAllocHook)');
    ResetEvent(CEInitializationFinished);
    if not auto_assemble(injectionscript, false) then raise exception.Create(rs_failure_to_initialize);
  finally
    displaythread.cs_object_list.Leave;
    memrec_cs.Leave;
    injectionscript.Free;
  end;
  {$ENDIF}

end;

procedure tfrm_memory_alloc_handler.cb_hook_allocs_click(Sender: TObject);
begin
  {$ifdef windows}
  if cb_hook_allocs.Checked then
  begin

    if hookscript=nil then
      hookscript:=tstringlist.Create;

    hookscript.Clear;
    hookscript.Add('[Enable]');
    hookscript.Add('');
    hookscript.Add('[Disable]');
    hookscript.Add('');

    generate_api_hook_script(hookscript,'NtAllocateVirtualMemory','CeAllocateVirtualMemory', 'NtAllocateVirtualMemoryOrig','0');
    generate_api_hook_script(hookscript,'NtFreeVirtualMemory','CeFreeVirtualMemory', 'NtFreeVirtualMemoryOrig','1');
    generate_api_hook_script(hookscript,'RtlAllocateHeap','CeRtlAllocateHeap', 'RtlAllocateHeapOrig','2');
    generate_api_hook_script(hookscript,'RtlFreeHeap','CeRtlFreeHeap', 'RtlFreeHeapOrig','3');
    generate_api_hook_script(hookscript,'RtlDestroyHeap','CeRtlDestroyHeap', 'RtlDestroyHeapOrig','4');

    if not auto_assemble(hookscript,false,true,false,false,disableinfo) then raise exception.Create(rs_failure_to_hook);
  end
  else
  begin

    if hookscript=nil then exit;

    if not auto_assemble(hookscript,false,false,false,false,disableinfo) then raise exception.Create(rs_failure_to_hook);

    freeandnil(hookscript);
  end;
  {$endif}

end;

initialization
  {$i frmMemoryAllocHandlerUnit.lrs}

end.
