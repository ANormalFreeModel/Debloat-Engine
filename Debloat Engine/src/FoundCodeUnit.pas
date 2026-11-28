unit FoundCodeUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, math,
{$endif}
  {$ifdef windows}
  windows,
{$endif}
  LCLIntf, LResources, Messages, SysUtils, Variants, Classes, Graphics,
  Controls, Forms, Dialogs, StdCtrls, disassembler, ExtCtrls, Menus,
  NewKernelHandler, clipbrd, ComCtrls, fgl, formChangedAddresses, LastDisassembleData,
  vmxfunctions, betterControls, Maps, syncobjs, contexthandler;

type
  Tcoderecord = class
  private
    fhitcount: integer;
    fcontext: pointer;
    contexthandler: t_context_info;
    function getContext: pointer;
    procedure setContext(ctx: Pointer);

    procedure setHitcount(c: integer);
  public
    first_seen: TDateTime;
    last_seen: TDateTime;
    addressString: string;
    address: ptrUint;
    size: integer;
    opcode: string;
    description: string;

    stack: record
      savedsize: ptruint;
      stack: pbyte;
      end;

    ipt: record
      log: pointer;
      size: integer;
      end;

    deengvmcontextbasic: PPageEventBasic;

    diffcount: integer;
    LastDisassembleData: t_last_disassemble_data;

    formChangedAddresses: tfrm_changed_addresses;

    property hitcount: integer read fhitcount write setHitcount;
    property context: pointer read getContext write setContext;
    procedure savestack;
    constructor Create;
    destructor Destroy; override;
  end;

type

  t_found_code_dialog = class;

  {$ifdef windows}
  tdeengvm_watch_poll_thread=class(TThread)
  private
    results: PPageEventListDescriptor;
    resultsize: integer;

    cr3disassembler: Tcr3Disassembler;
    procedure add_entries_to_list;
  public
    id: integer;
    fcd: t_found_code_dialog;
    procedure execute; override;
  end;
{$endif}

  t_found_code_dialog = class(TForm)
    found_code_list: TListView;
    fcd_image_list: TImageList;
    deengvm_missed_entries: TLabel;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    mi_find_what_code_accesses: TMenuItem;
    MenuItem4: TMenuItem;
    mi_find_what_accesses: TMenuItem;
    miSaveTofile: TMenuItem;
    mInfo: TMemo;
    Panel1: TPanel;
    Description: TLabel;
    Panel4: TPanel;
    pm_options: TPopupMenu;
    replacewithcodethatdoesnothing_nop1: TMenuItem;
    SaveDialog1: TSaveDialog;
    Showthisaddressinthedisassembler1: TMenuItem;
    Addtothecodelist1: TMenuItem;
    more_info1: TMenuItem;
    Panel2: TPanel;
    btnOK: TButton;
    Panel3: TPanel;
    btn_extra_info: TButton;
    btn_add_to_code_list: TButton;
    btn_open_disassembler: TButton;
    btn_replacewithnops: TButton;
    N1: TMenuItem;
    Copyselectiontoclipboard1: TMenuItem;
    Splitter1: TSplitter;
    timer_entry_info_update: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure found_code_list_change(Sender: TObject; Item: TListItem; Change: TItemChange);
    procedure foundcode_list_click(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure btn_replacewithnops_click(Sender: TObject);
    procedure btn_open_disassembler_click(Sender: TObject);
    procedure btn_add_to_code_list_click(Sender: TObject);
    procedure found_code_list_column_click(Sender: TObject; Column: TListColumn);
    procedure foundcode_list_dbl_click(Sender: TObject);
    procedure btn_extra_info_click(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure found_code_list_select_item(Sender: TObject; Item: TListItem;
      Selected: boolean);
    procedure MenuItem1Click(Sender: TObject);
    procedure mi_find_what_accesses_click(Sender: TObject);
    procedure mi_find_what_code_accesses_click(Sender: TObject);
    procedure miSaveTofileClick(Sender: TObject);
    procedure pm_options_popup(Sender: TObject);
    procedure copyselectiontoclipboard1_click(Sender: TObject);
    procedure timer_entry_info_update_timer(Sender: TObject);
  private
    loaded_position: boolean;
    setcountwidth: boolean;
    fdebuggerinterfacewatchid: integer;
    {$ifdef windows}
    deengvmwatchpollthread: tdeengvm_watch_poll_thread;
{$endif}

    usedmi_find_what_accesses: boolean;

    countsortdirection: integer;
    addresssortdirection: integer;
    procedure stopdeengvmwatch;
    procedure addInfo(code_record: TCoderecord);
    procedure moreinfo;
    function getSelection: string;
    procedure setdebuggerinterfacewatchid(id: integer);
    procedure changed_address_close(Sender: TObject; var CloseAction: TCloseAction);
  public
    addresswatched: ptruint;
    useexceptions: boolean;
    useanormalregs: boolean;
    multiplerip: boolean;

    deengvmwatch_unlock: qword;

    add_record_address: ptruint;
    iptlog: pointer;
    iptlogsize: integer;
    breakpoint: pointer;

    seen_address_list_cs: TCriticalSection;
    seen_address_list: TMap;

    procedure AddRecord;
    procedure add_stealth_hit(rip: ptruint; const ctx: TContext);
    procedure set_changed_address_count(address: ptruint);
    property debuggerinterfacewatchid: integer read fdebuggerinterfacewatchid
      write setdebuggerinterfacewatchid;
  end;

resourcestring
  str_close = 'Close';
  rs_fc_thes_will_set_a_siftware_breakpoint_int3_on_every_single_opcode_etc =
    'This will set a Software Breakpoint (int3) on every single opcode that will be reported here. Are you sure ?';

implementation

uses CEFuncProc, CEDebugger, debughelper, debugeventhandler, MemoryBrowserFormUnit,
  MainUnit, AdvancedOptionsUnit, formFoundcodeListExtraUnit,
  MainUnit2, ProcessHandlerUnit, Globals, Parsers, DBK32functions, symbolhandler,
  DebuggerInterfaceAPIWrapper, DEENGVMDebuggerInterface, breakpointtypedef,
  anormalusermodedebuggerinterface;

{$IFDEF windows}
procedure tdeengvm_watch_poll_thread.execute;
var
  i: integer;
  size: integer;
begin
  cr3disassembler:=TCR3Disassembler.create;
  getmem(results,4096);
  resultsize:=4096;
  zeromemory(results,resultsize);

  try
    while not terminated do
    begin
      size:=resultsize;
      i:=deengvm_watch_retrievelog(id, results, size);
      if i=0 then
      begin

        if results^.numberOfEntries>0 then
        begin
          synchronize(add_entries_to_list);
          sleep(10);
        end
        else
          sleep(50);
      end
      else
      if i=2 then
      begin
        freememandnil(results);

        resultsize:=size*2;
        getmem(results, resultsize);
        zeromemory(results,resultsize);

        continue;
      end else
      begin
        outputdebugstring('deengvm_watch_retrievelog returned '+inttostr(i)+' which is not supported');
        exit;
      end;
    end;

  except
    on e: exception do
      outputdebugstring('TDEENGVMWatchPollThread crash:'+e.Message);
  end;

  freememandnil(results);
  freeandnil(cr3disassembler);
end;
{$ENDIF}

destructor TCodeRecord.Destroy;
begin
  if stack.stack <> nil then
    freememandnil(stack.stack);

  if ipt.log <> nil then
    freememandnil(ipt.log);

  if fcontext <> nil then
    freememandnil(fcontext);

  inherited Destroy;
end;

constructor TCodeRecord.Create;
begin
  formChangedAddresses := nil;
  first_seen := now;
end;

{$IFDEF windows}
procedure tdeengvm_watch_poll_thread.add_entries_to_list;
var
  code_record: TCodeRecord;
  c: pcontext;
  i,j: integer;
  opcode,desc: string;
  li: TListItem;
  ldi: t_last_disassemble_data;

  basicinfo: TPageEventBasic;

  basic: PPageEventBasicArray;
  extended: PPageEventExtendedArray absolute basic;
  basics: PPageEventBasicWithStackArray absolute basic;
  extendeds: PPageEventExtendedWithStackArray absolute basic;

  address, address2: ptruint;

  skip: boolean;

  debug,debug2: pointer;

begin
  outputdebugstring('addEntriesToList');

  if results^.missedEntries>0 then
  begin
    fcd.deengvm_missed_entries.caption:=string.format(rs_deengvm_missed_entries, [results^.missedEntries]);
    if not fcd.deengvm_missed_entries.visible then
      fcd.deengvm_missed_entries.visible:=true;
  end;

  try
    basic:=PPageEventBasicArray(ptruint(results)+sizeof(TPageEventListDescriptor));

    for i:=0 to results^.numberOfEntries-1 do
    begin

      case results^.entryType of
        0: basicinfo:=basic^[i];
        1: basicinfo:=extended^[i].basic;
        2: basicinfo:=basics^[i].basic;
        3: basicinfo:=extendeds^[i].basic;
      end;
      address:=basicinfo.RIP;
      outputdebugstring('testing entry '+inttostr(i)+'('+inttohex(address,8)+') - basicinfo.Count='+inttostr(basicinfo.Count+1));

      skip:=false;
      for j:=0 to fcd.found_code_list.Items.Count-1 do
      begin
        if TCodeRecord(fcd.found_code_list.Items[j].data).address=address then
        begin
          if not fcd.multiplerip then
          begin
            OutputDebugString(inttostr(j)+':Already in the list');
            TCodeRecord(fcd.found_code_list.Items[j].data).hitcount:=TCodeRecord(fcd.found_code_list.Items[j].data).hitcount+(basicinfo.Count+1);
            skip:=true;

            fcd.found_code_list.Items[j].caption:=inttostr(TCodeRecord(fcd.found_code_list.Items[j].data).hitcount);
            break;
          end
          else
          begin
            if (basicinfo.RAX=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RAX) and
               (basicinfo.RBX=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RBX) and
               (basicinfo.RCX=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RCX) and
               (basicinfo.RDX=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RDX) and
               (basicinfo.RSP=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RSP) and
               (basicinfo.RBP=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RBP) and
               (basicinfo.RSI=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RSI) and
               (basicinfo.RDI=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.RDI) and
               (basicinfo.R8=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R8) and
               (basicinfo.R9=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R9) and
               (basicinfo.R10=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R10) and
               (basicinfo.R11=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R11) and
               (basicinfo.R12=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R12) and
               (basicinfo.R13=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R13) and
               (basicinfo.R14=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R14) and
               (basicinfo.R15=TCodeRecord(fcd.found_code_list.Items[j].data).deengvmcontextbasic^.R15) THEN
            begin
              TCodeRecord(fcd.found_code_list.Items[j].data).hitcount:=TCodeRecord(fcd.found_code_list.Items[j].data).hitcount+basicinfo.count;

              skip:=true;
              break;
            end;
          end;
        end;
      end;

      if skip then
      begin
        OutputDebugString('Skipping entry. it''s in the list');
        continue;
      end
      else
        OutputDebugString('Not in the list yet. Adding it');

      code_record:=TCoderecord.create;
      getmem(code_record.deengvmcontextbasic, sizeof(TPageEventBasicArray));
      c:=code_record.context;

      code_record.deengvmcontextbasic^:=basicinfo;

      outputdebugstring('created coderecord and  deengvmcontextbasic');

      case results^.entryType of

        0:;

        1:
        begin
          copymemory(@c^.{$ifdef cpu64}FltSave{$else}ext{$endif}, @extended^[i].fpudata, sizeof(c^.{$ifdef cpu64}FltSave{$else}ext{$endif}));

        end;

        2:
        begin
          code_record.stack.savedsize:=4096;
          getmem(code_record.stack.stack, 4096);

          copymemory(code_record.stack.stack, @basics^[i].stack[0], 4096);
        end;

        3:
        begin
          copymemory(@c^.{$ifdef cpu64}FltSave{$else}ext{$endif}, @extendeds^[i].fpudata, sizeof(c^.{$ifdef cpu64}FltSave{$else}ext{$endif}));
          code_record.stack.savedsize:=4096;
          getmem(code_record.stack.stack, 4096);

          copymemory(code_record.stack.stack, @basics^[i].stack[0], 4096);
        end;

        else
        begin
          outputdebugstring('unexpected type');
          freememandnil(code_record.deengvmcontextbasic);
          freeandnil(code_record);
          exit;
        end;
      end;

      address:=code_record.deengvmcontextbasic^.RIP;
      address2:=address;

      cr3disassembler.cr3:=code_record.deengvmcontextbasic^.CR3;
      outputdebugstring(format('disassembling %.8x with CR3 %.8x: ',[address, cr3disassembler.cr3]));

      opcode:=cr3disassembler.disassemble(address2,desc);
      ldi:=cr3disassembler.LastDisassembleData;

      outputdebugstring('opcode='+opcode);

      code_record.address:=address;
      code_record.size:=address2-address;
      code_record.opcode:=opcode;
      code_record.description:=desc;
      code_record.LastDisassembleData:=ldi;
      code_record.hitcount:=code_record.deengvmcontextbasic^.Count;

      OutputDebugString('setting up compatibility context');

      c^.{$ifdef cpu64}Rax{$else}Eax{$endif}:=code_record.deengvmcontextbasic^.RAX;
      c^.{$ifdef cpu64}Rbx{$else}Ebx{$endif}:=code_record.deengvmcontextbasic^.RBX;
      c^.{$ifdef cpu64}Rcx{$else}Ecx{$endif}:=code_record.deengvmcontextbasic^.RCX;
      c^.{$ifdef cpu64}Rdx{$else}Edx{$endif}:=code_record.deengvmcontextbasic^.RDX;
      c^.{$ifdef cpu64}Rsi{$else}Esi{$endif}:=code_record.deengvmcontextbasic^.RSI;
      c^.{$ifdef cpu64}Rdi{$else}Edi{$endif}:=code_record.deengvmcontextbasic^.RDI;
      c^.{$ifdef cpu64}Rbp{$else}Ebp{$endif}:=code_record.deengvmcontextbasic^.RBP;
      c^.{$ifdef cpu64}Rsp{$else}Esp{$endif}:=code_record.deengvmcontextbasic^.Rsp;
      c^.{$ifdef cpu64}Rip{$else}Eip{$endif}:=code_record.deengvmcontextbasic^.Rip;
      {$ifdef cpu64}
      c^.R8:=code_record.deengvmcontextbasic^.R8;
      c^.R9:=code_record.deengvmcontextbasic^.R9;
      c^.R10:=code_record.deengvmcontextbasic^.R10;
      c^.R11:=code_record.deengvmcontextbasic^.R11;
      c^.R12:=code_record.deengvmcontextbasic^.R12;
      c^.R13:=code_record.deengvmcontextbasic^.R13;
      c^.R14:=code_record.deengvmcontextbasic^.R14;
      c^.R15:=code_record.deengvmcontextbasic^.R15;
      {$endif}
      c^.EFlags:=code_record.deengvmcontextbasic^.FLAGS;
      c^.SegCs:=code_record.deengvmcontextbasic^.CS;
      c^.SegSs:=code_record.deengvmcontextbasic^.SS;
      c^.SegDs:=code_record.deengvmcontextbasic^.DS;
      c^.SegEs:=code_record.deengvmcontextbasic^.ES;
      c^.SegFs:=code_record.deengvmcontextbasic^.FS;
      c^.SegGs:=code_record.deengvmcontextbasic^.GS;

      code_record.hitcount:=code_record.deengvmcontextbasic^.Count+1;
      code_record.diffcount:=0;

      OutputDebugString('adding to the foundlist');
      li:=fcd.found_code_list.Items.Add;
      li.caption:='1';
      li.SubItems.add(opcode);
      li.data:=code_record;

      OutputDebugString('done with no errors');
    end;

  except
    on e: exception do
      outputdebugstring('TDEENGVMWatchPollThread.addEntriesToList error: '+e.message);
  end;
end;
{$ENDIF}

procedure TCodeRecord.setHitcount(c: integer);
begin
  fHitcount := c;
  last_seen := now;
end;

function TCodeRecord.getContext: pointer;
begin
  if fcontext = nil then
  begin
    outputdebugstring('TCodeRecord.getContext: fContext was nil. Allocating it');
    contexthandler := get_best_context_handler;
    fcontext := getmem(contexthandler.ContextSize);
    ZeroMemory(fcontext, contexthandler.ContextSize);
  end;

  Result := fcontext;
end;

procedure TCodeRecord.setContext(ctx: Pointer);
begin
  contexthandler := get_best_context_handler;
  fcontext := contexthandler.getCopy(ctx);
end;

procedure TCodeRecord.savestack;
var
  base: qword;
begin
  getmem(stack.stack, saved_stack_size);
  base := contexthandler.stack_pointer_register^.getValue(context);

  if not ReadProcessMemory(processhandle, pointer(base), stack.stack,
    saved_stack_size, stack.savedsize) then
  begin
    stack.savedsize := 4096 - (base mod 4096);
    ReadProcessMemory(processhandle, pointer(base), stack.stack, stack.savedsize, stack.savedsize);
  end;
end;

procedure t_found_code_dialog.AddRecord;
var
  currentthread: t_debug_thread_handler;
  opcode: string;
  ldi: t_last_disassemble_data;
  address, address2: ptrUint;
  desc: string;

  code_record: TCodeRecord;
  i: integer;

  li: tlistitem;
  f: tfrm_changed_addresses;

  d: t_disassembler;
begin
  currentthread := debuggerthread.CurrentThread;
  address := add_record_address;

  address2 := address;
  d := t_disassembler.Create;
  opcode := d.disassemble(address2, desc);
  ldi := d.LastDisassembleData;
  FreeAndNil(d);

  code_record := TCoderecord.Create;
  code_record.address := address;
  code_record.size := address2 - address;
  code_record.opcode := opcode;
  code_record.description := desc;
  code_record.context := currentthread.context;
  code_record.LastDisassembleData := ldi;
  code_record.savestack;
  code_record.hitcount := 1;
  code_record.diffcount := 0;

  if iptlogsize <> 0 then
  begin
    getmem(code_record.ipt.log, iptlogsize);
    copymemory(code_record.ipt.log, iptlog, iptlogsize);
  end
  else
    code_record.ipt.log := nil;

  code_record.ipt.size := iptlogsize;

  seen_address_list_cs.Enter;
  try
    seen_address_list.Add(address, code_record);
  except
  end;
  seen_address_list_cs.Leave;

  li := found_code_list.Items.Add;
  li.Caption := '1';
  li.SubItems.add(opcode);
  li.Data := code_record;

  if mi_find_what_accesses.Checked then
    code_record.formChangedAddresses := debuggerthread.find_what_code_accesses(address, self);

  debuggerthread.guiupdate := True;
end;

procedure t_found_code_dialog.add_stealth_hit(rip: ptruint; const ctx: TContext);
var
  opcode, desc: string;
  ldi: t_last_disassemble_data;
  address, address2: ptruint;
  code_record: TCodeRecord;
  existing: TCodeRecord;
  li: TListItem;
  d: t_disassembler;
  i: integer;
begin
  address := rip;

  seen_address_list_cs.Enter;
  try
    if seen_address_list.GetData(address, existing) then
    begin
      existing.hitcount := existing.hitcount + 1;
      existing.last_seen := Now;
      for i := 0 to found_code_list.Items.Count - 1 do
        if TCodeRecord(found_code_list.Items[i].Data) = existing then
        begin
          found_code_list.Items[i].Caption := IntToStr(existing.hitcount);
          Break;
        end;
      Exit;
    end;
  finally
    seen_address_list_cs.Leave;
  end;

  address2 := address;
  d := t_disassembler.Create;
  try
    opcode := d.disassemble(address2, desc);
    ldi := d.LastDisassembleData;
  finally
    d.Free;
  end;

  code_record := TCoderecord.Create;
  code_record.address := address;
  code_record.size := address2 - address;
  code_record.opcode := opcode;
  code_record.description := desc;
  code_record.context := @ctx;
  code_record.LastDisassembleData := ldi;
  code_record.hitcount := 1;
  code_record.diffcount := 0;
  code_record.ipt.log := nil;
  code_record.ipt.size := 0;

  seen_address_list_cs.Enter;
  try
    seen_address_list.Add(address, code_record);
  except
  end;
  seen_address_list_cs.Leave;

  li := found_code_list.Items.Add;
  li.Caption := '1';
  li.SubItems.Add(opcode);
  li.Data := code_record;
end;

procedure t_found_code_dialog.stopdeengvmwatch;
begin
  {$IFDEF windows}
  if deengvmwatchpollthread<>nil then
  begin
    deengvmwatchpollthread.Terminate;
    deengvmwatchpollthread.WaitFor;
    freeandnil(deengvmwatchpollthread);
  end;

  if debuggerinterfacewatchid<>-1 then
  begin
    deengvm_watch_delete(debuggerinterfacewatchid);
    debuggerinterfacewatchid:=-1;
  end;

  if deengvmwatch_unlock<>0 then
  begin
    UnlockMemory(deengvmwatch_unlock);
    deengvmwatch_unlock:=0;
  end;
{$endif}
end;

procedure t_found_code_dialog.setdebuggerinterfacewatchid(id: integer);
begin
  {$IFDEF windows}
  fdebuggerinterfacewatchid:=id;

  if id<>-1 then
  begin
    if deengvmwatchpollthread<>nil then
      freeandnil(deengvmwatchpollthread);

    deengvmwatchpollthread:=tdeengvm_watch_poll_thread.Create(true);
    deengvmwatchpollthread.id:=id;
    deengvmwatchpollthread.fcd:=self;
    deengvmwatchpollthread.Start;

    useexceptions:=true;
  end;
{$ENDIF}
end;

procedure t_found_code_dialog.set_changed_address_count(address: ptruint);
var
  i: integer;
begin
  for i := 0 to found_code_list.Items.Count - 1 do
    if TCodeRecord(found_code_list.Items[i].Data).address = address then
    begin
      Inc(TCodeRecord(found_code_list.Items[i].Data).diffcount);
      found_code_list.items[i].Caption :=
        IntToStr(TCodeRecord(found_code_list.Items[i].Data).hitcount) + ' (' + IntToStr(
        TCodeRecord(found_code_list.Items[i].Data).diffcount) + ')';
      exit;
    end;
end;

procedure t_found_code_dialog.addInfo(code_record: TCoderecord);
var
  address: ptruint;
  disassembled: array[1..5] of string;
  firstchar: char;
  hexcount: integer;
  temp: string;
  i: integer;

  gplist: p_context_element_register_list;
begin
  if processhandler.is64Bit then
    hexcount := 16
  else
    hexcount := 8;

  address := code_record.address;
  address := previous_opcode(address);
  address := previous_opcode(address);

  disassembled[1] := disassemble(address, temp);
  disassembled[2] := disassemble(address, temp);

  if address <> code_record.address then
  begin
    disassembled[1] := '';
    disassembled[2] := '';
    disassembled[3] := code_record.opcode;
    disassembled[4] := '';
    disassembled[5] := '';
  end
  else
  begin
    disassembled[3] := disassemble(address, temp);
    disassembled[4] := disassemble(address, temp);
    disassembled[5] := disassemble(address, temp);
  end;

  minfo.Lines.BeginUpdate;
  try
    if code_record.addressString <> '' then minfo.Lines.add(code_record.addressString + ':');

    minfo.Lines.Add(disassembled[1]);
    minfo.Lines.Add(disassembled[2]);
    minfo.Lines.Add(disassembled[3] + ' <<');
    minfo.Lines.Add(disassembled[4]);
    minfo.Lines.Add(disassembled[5]);
    minfo.Lines.Add('');

    gplist := code_record.contexthandler.get_general_purpose_registers;
    if gplist <> nil then
      for i := 0 to length(gplist^) - 1 do
        minfo.Lines.Add(gplist^[i].Name + '=' + gplist^[i].get_full_value_string(code_record.context));

    minfo.Lines.add('');
    minfo.Lines.add('');

    minfo.Lines.add('First seen:' + TimeToStr(code_record.first_seen));
    minfo.Lines.add('Last seen:' + TimeToStr(code_record.last_seen));

  finally
    minfo.Lines.EndUpdate;
  end;
end;

procedure t_found_code_dialog.changed_address_close(Sender: TObject;
  var CloseAction: TCloseAction);
var
  i: integer;
  code_record: Tcoderecord;
begin
  for i := 0 to found_code_list.Items.Count - 1 do
  begin
    code_record := TCodeRecord(found_code_list.items[i].Data);
    if code_record.formChangedAddresses = Sender then
      code_record.formChangedAddresses := nil;
  end;

end;

procedure t_found_code_dialog.moreinfo;
var
  disassembled: array[1..5] of record
    s: string;
    a: ptruint;
    end;

  address: ptrUint;
  ItemIndex: integer;
  temp, temp2: string;
  maxregistervalue: ptrUint;
  p: ptrUint;
  i: integer;
  code_record: TCodeRecord;
  firstchar: string;

  w: integer;

  form_found_code_list_extra: t_form_found_code_list_extra;

  ew: trect;
  cw: trect;

  offset: integer;

  lbl: TLabel;

  d: t_disassembler;

  gplist: p_context_element_register_list;
begin
  if processhandler.is64bit then
    firstchar := 'R'
  else
    firstchar := 'E';

  ItemIndex := found_code_list.ItemIndex;
  if ItemIndex <> -1 then
  begin
    form_found_code_list_extra := t_form_found_code_list_extra.Create(application);
    if useexceptions or (current_debugger_interface is tdeengvm_debug_interface) then
      form_found_code_list_extra.Label18.Visible := False
    else
      form_found_code_list_extra.Label18.Visible := True;

    code_record := TCodeRecord(found_code_list.items[ItemIndex].Data);
    if code_record.formChangedAddresses <> nil then
    begin
      if not code_record.formChangedAddresses.Visible then
      begin

      end;

      code_record.formChangedAddresses.Show;
      code_record.formChangedAddresses.AddHandlerClose(changed_address_close);
    end;

    address := code_record.address;
    {$IFDEF windows}
    if current_debugger_interface is tdeengvm_debug_interface then
    begin
      {$ifdef cpu64}
      if pcontext(code_record.context)^.P2Home<>0 then
      begin
        d:=TCR3Disassembler.Create;
        TCR3Disassembler(d).CR3:=pcontext(code_record.context)^.P2Home;
      end
      else
      {$endif}
        d:=t_disassembler.Create;
    end
    else
    if code_record.deengvmcontextbasic<>nil then
    begin
      d:=TCR3Disassembler.Create;
      TCR3Disassembler(d).CR3:=code_record.deengvmcontextbasic^.CR3;
    end
    else
{$ENDIF}
    d := t_disassembler.Create;

    address := previous_opcode(address, d);
    address := previous_opcode(address, d);

    disassembled[1].a := address;
    disassembled[1].s := d.disassemble(address, temp);

    disassembled[2].a := address;
    disassembled[2].s := d.disassemble(address, temp);

    if address <> code_record.address then
    begin
      disassembled[1].s := '';
      disassembled[2].s := '';
      disassembled[3].s := code_record.opcode;
      disassembled[4].s := '';
      disassembled[5].s := '';
    end
    else
    begin
      disassembled[3].a := address;
      disassembled[3].s := d.disassemble(address, temp);

      disassembled[4].a := address;
      disassembled[4].s := d.disassemble(address, temp);

      disassembled[5].a := address;
      disassembled[5].s := d.disassemble(address, temp);
    end;

    FreeAndNil(d);

    temp := copy(disassembled[1].s, pos('-', disassembled[1].s) + 2, length(disassembled[1].s));
    temp := copy(temp, pos('-', temp) + 2, length(temp));
    disassembled[1].s := copy(disassembled[1].s, 1, pos('-', disassembled[1].s)) + ' ' + temp;

    temp := copy(disassembled[2].s, pos('-', disassembled[2].s) + 2, length(disassembled[2].s));
    temp := copy(temp, pos('-', temp) + 2, length(temp));
    disassembled[2].s := copy(disassembled[2].s, 1, pos('-', disassembled[2].s)) + ' ' + temp;

    temp := copy(disassembled[3].s, pos('-', disassembled[3].s) + 2, length(disassembled[3].s));
    temp := copy(temp, pos('-', temp) + 2, length(temp));
    disassembled[3].s := copy(disassembled[3].s, 1, pos('-', disassembled[3].s)) + ' ' + temp;

    temp := copy(disassembled[4].s, pos('-', disassembled[4].s) + 2, length(disassembled[4].s));
    temp := copy(temp, pos('-', temp) + 2, length(temp));
    disassembled[4].s := copy(disassembled[4].s, 1, pos('-', disassembled[4].s)) + ' ' + temp;

    temp := copy(disassembled[5].s, pos('-', disassembled[5].s) + 2, length(disassembled[5].s));
    temp := copy(temp, pos('-', temp) + 2, length(temp));
    disassembled[5].s := copy(disassembled[5].s, 1, pos('-', disassembled[5].s)) + ' ' + temp;

    with form_found_code_list_extra do
    begin
      pnl_ept_watch.Visible := False;

      label1.Caption := disassembled[1].s;
      label1.tag := disassembled[1].a;

      Label2.Caption := disassembled[2].s;
      Label2.tag := disassembled[2].a;

      Label3.Caption := disassembled[3].s;
      Label3.tag := disassembled[3].a;

      Label4.Caption := disassembled[4].s;
      Label4.tag := disassembled[4].a;

      Label5.Caption := disassembled[5].s;
      Label5.tag := disassembled[5].a;

      BeginFormUpdate;
      while pnl_registers.ControlCount > 0 do
        pnl_registers.Controls[0].Destroy;

      gplist := code_record.contexthandler.get_general_purpose_registers;
      if gplist <> nil then
      begin
        pnl_registers.ChildSizing.ControlsPerLine := length(gplist^) div 3;
        for i := 0 to length(gplist^) - 1 do
        begin
          lbl := tlabel.Create(form_found_code_list_extra);
          lbl.Caption := gplist^[i].Name + '=' + gplist^[i].get_value_string(code_record.context);
          lbl.tag := ptruint(@gplist^[i]);
          lbl.parent := pnl_registers;
          lbl.OnMouseDown := register_mouse_down;
          lbl.OnDblClick := register_dbl_click;
        end;
      end;
      EndFormUpdate;

      begin

        if code_record.deengvmcontextbasic <> nil then
        begin
          pnl_ept_watch.Visible := True;
          lbl_physical_address.Caption :=
            format('Physical Address=%.8x', [code_record.deengvmcontextbasic^.PhysicalAddress]);
          lbl_virtual_address.Caption :=
            format('Virtual Address=%.8x', [code_record.deengvmcontextbasic^.VirtualAddress]);
          lbl_fs_base.Caption := format('FS Base=%.8x', [code_record.deengvmcontextbasic^.FSBASE]);
          lbl_gs_base.Caption := format('GS Base=%.8x', [code_record.deengvmcontextbasic^.GSBASE]);
          lbl_gs_base_kernel.Caption :=
            format('GS Base Kernel=%.8x', [code_record.deengvmcontextbasic^.GSBASE_KERNEL]);
          lbl_cr3.Caption := format('CR3=%.8x', [code_record.deengvmcontextbasic^.CR3]);
        end
        else
          pnl_ept_watch.Visible := False;
      end;
      label6.Caption := code_record.description;
    end;

    temp := lowercase(copy(disassembled[3].s, pos('[', disassembled[3].s) + 1,
      (pos(']', disassembled[3].s) - 1) - (pos('[', disassembled[3].s))));
    firstchar := lowercase(firstchar);

    maxregistervalue := 0;

    if temp <> '' then
    begin

      if ((code_record.LastDisassembleData.modrm_value_type = dvt_value) and
        (not code_record.LastDisassembleData.has_sib)) then
      begin

        offset := integer(code_record.LastDisassembleData.modrm_value);

        if processhandler.system_architecture = arch_x86 then
          form_found_code_list_extra.probably := addresswatched - offset;
      end
      else
      begin
        if processhandler.system_architecture = arch_x86 then
        begin
          if pos(firstchar + 'ax', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rax
              {$else}
              Eax
              {$endif}
              );
          if pos(firstchar + 'bx', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rbx
              {$else}
              Ebx
              {$endif}
              );
          if pos(firstchar + 'cx', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rcx
              {$else}
              Ecx
              {$endif}
              );
          if pos(firstchar + 'dx', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rdx
              {$else}
              Edx
              {$endif}
              );
          if pos(firstchar + 'di', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rdi
              {$else}
              Edi
              {$endif}
              );
          if pos(firstchar + 'si', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rsi
              {$else}
              Esi
              {$endif}
              );
          if pos(firstchar + 'bp', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rbp
              {$else}
              Ebp
              {$endif}
              );
          if pos(firstchar + 'sp', temp) > 0 then
            maxregistervalue := MaxX(maxregistervalue, pcontext(code_record.context)^.
              {$ifdef cpu64}
Rsp
              {$else}
              Esp
              {$endif}
              );
          {$ifdef cpu64}
          if processhandler.is64Bit then
          begin
            if pos('r8',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r8);
            if pos('r9',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r9);
            if pos('r0',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r10);
            if pos('r1',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r11);
            if pos('r2',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r12);
            if pos('r3',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r13);
            if pos('r4',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r14);
            if pos('r5',temp)>0 then maxregistervalue:=MaxX(maxregistervalue, pcontext(code_record.context)^.r15);
          end;
{$endif}

          temp2 := '';
          for i := length(temp) downto 1 do
            if temp[i] in ['0'..'9', 'a'..'f'] then temp2 := temp[i] + temp2
            else
              break;

          if temp2 <> '' then
          begin
            p := str_to_q_word_ex('$' + temp2);
            if p > maxregistervalue then maxregistervalue := p;
          end;

          form_found_code_list_extra.probably := maxregistervalue;
        end;
      end;
    end else
      form_found_code_list_extra.label17.Caption := '';

    w := form_found_code_list_extra.Width;
    w := max(w, form_found_code_list_extra.label1.Width);
    w := max(w, form_found_code_list_extra.label2.Width);
    w := max(w, form_found_code_list_extra.label3.Width);
    w := max(w, form_found_code_list_extra.label4.Width);
    w := max(w, form_found_code_list_extra.label5.Width);

    if w <> form_found_code_list_extra.Width then
      form_found_code_list_extra.Width := w + 5;

    form_found_code_list_extra.context := code_record.contexthandler.getCopy(code_record.context);

    if code_record.stack.stack <> nil then
    begin
      getmem(form_found_code_list_extra.stack.stack, code_record.stack.savedsize);
      form_found_code_list_extra.stack.savedsize := code_record.stack.savedsize;
      CopyMemory(form_found_code_list_extra.stack.stack, code_record.stack.stack,
        code_record.stack.savedsize);
    end;

    if code_record.ipt.log <> nil then
    begin
      getmem(form_found_code_list_extra.ipt.log, code_record.ipt.size);
      form_found_code_list_extra.ipt.size := code_record.ipt.size;
      copymemory(form_found_code_list_extra.ipt.log, code_record.ipt.log, code_record.ipt.size);
    end;

    form_found_code_list_extra.Show;
  end;
end;

procedure t_found_code_dialog.foundcode_list_click(Sender: TObject);
begin
end;

procedure t_found_code_dialog.FormCreate(Sender: TObject);
var
  x: array of integer;
begin
  btnOk.Caption := str_stop;

  setlength(x, 0);
  if load_form_position(self, x) then
    loaded_position := True;

  if length(x) >= 1 then
  begin
    found_code_list.Columns[0].Width := x[0];
    setcountwidth := True;
  end;

  fdebuggerinterfacewatchid := -1;

  countsortdirection := 1;
  addresssortdirection := 1;

  seen_address_list := tmap.Create(ituPtrSize, sizeof(pointer));
  seen_address_list_cs := TCriticalSection.Create;
end;

procedure t_found_code_dialog.FormDeactivate(Sender: TObject);
begin

end;

procedure t_found_code_dialog.FormDestroy(Sender: TObject);
var
  i: integer;
  cr: Tcoderecord;
  s: string;
begin
  stopDEENGVMWatch();

  for i := 0 to found_code_list.Items.Count - 1 do
  begin
    cr := Tcoderecord(found_code_list.Items[i].Data);

    if cr.formChangedAddresses <> nil then
    begin
      if not usedmi_find_what_accesses then
      begin
        MessageDlg('cr.formChangedAddresses is not nil but the function was never used. Fuck! cr.formChangedAddresses='
          + inttohex(ptruint(cr.formChangedAddresses), 8), mtError, [mbOK], 0);
        exit;
      end;
      cr.formChangedAddresses.Close;
    end;

    found_code_list.Items[i].Data := nil;
    FreeAndNil(cr);
  end;

  found_code_list.Clear;
  timer_entry_info_update.Enabled := False;

  FreeAndNil(seen_address_list);
  FreeAndNil(seen_address_list_cs);
end;

procedure t_found_code_dialog.FormShow(Sender: TObject);
begin
  if not setcountwidth then
  begin
    found_code_list.Column[0].Width :=
      max(found_code_list.Column[0].Width, found_code_list.Canvas.TextWidth('9999'));
    setcountwidth := True;
  end;

  if not loaded_position then
  begin
    Width := canvas.TextWidth('XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX');
    Height := canvas.TextHeight('Q') * 20;
    found_code_list.Columns[0].Width := canvas.TextWidth(' ' + found_code_list.Columns[0].Caption + ' ');
  end;
end;

procedure t_found_code_dialog.found_code_list_change(Sender: TObject;
  Item: TListItem; Change: TItemChange);
begin

end;

procedure t_found_code_dialog.btnOKClick(Sender: TObject);
var
  original: dword;
  i: integer;
begin
  if btnOK.Caption = str_stop then
  begin
    if debuggerthread <> nil then
      debuggerthread.code_finder_stop(self);

    btnOK.Caption := str_close;

    stopdeengvmwatch;
  end
  else
    Close;

end;

procedure t_found_code_dialog.FormClose(Sender: TObject; var Action: TCloseAction);
var
  x: array of integer;
begin
  if mi_find_what_accesses.Checked then
    mi_find_what_accesses.Click;

  if btnOK.Caption = str_stop then
    if debuggerthread <> nil then
      debuggerthread.code_finder_stop(self);

  if breakpoint <> nil then
  begin
    action := caHide;
    Dec(pbreakpoint(breakpoint)^.referencecount);
  end
  else
    action := caFree;


  setlength(x, 1);
  x[0] := found_code_list.Columns[0].Width;
  saveformposition(self, x);

  try
    self.Name := self.Name + '_tobedeleted' + inttohex(random(65535), 4) + inttohex(
      random(65535), 4) + inttohex(random(65535), 4) + inttohex(random(65535), 4) + '_' +
      inttohex(GetTickCount64, 1);
  except
  end;
end;

procedure t_found_code_dialog.btn_replacewithnops_click(Sender: TObject);
var
  codelength: dword;
  written: dword;
  i, j: integer;
  nops: array of byte;
  a: dword;
  original: dword;

  mbi: _MEMORY_BASIC_INFORMATION;

  code_record: TCodeRecord;
begin

  with found_code_list do
  begin
    for j := 0 to found_code_list.items.Count - 1 do
    begin
      if found_code_list.items[j].Selected then
      begin
        code_record := TcodeRecord(found_code_list.items[j].Data);
        codelength := code_record.size;

        try
          advanced_options.add_to_code_list(code_record.address, code_record.size, False,
            found_code_list.SelCount > 1);
        except
        end;

        for i := 0 to advanced_options.Count - 1 do
        begin
          advanced_options.lv_codelist.ClearSelection;
          if symhandler.get_address_from_name(advanced_options.entries[i].code.symbolname, False) =
            code_record.address then
          begin
            advanced_options.lv_codelist.selected := advanced_options.lv_codelist.Items[i];
            advanced_options.lv_codelist.Items[i].Selected := True;
            if advanced_options.entries[i].code.changed then
              advanced_options.mi_restore_with_original_click(
                advanced_options.mi_restore_with_original)
            else
              advanced_options.mi_replace_with_nops_click(advanced_options.mi_replace_with_nops);
          end;
        end;

      end;
    end;
  end;

end;

procedure t_found_code_dialog.btn_open_disassembler_click(Sender: TObject);
var
  code_record: TCodeRecord;
begin
  if found_code_list.ItemIndex <> -1 then
  begin
    code_record := TcodeRecord(found_code_list.items[found_code_list.ItemIndex].Data);
    memory_browser.disassemblerview.selected_address := code_record.address;
    memory_browser.panel1.Visible := True;
    memory_browser.Show;
  end;
end;

procedure t_found_code_dialog.btn_add_to_code_list_click(Sender: TObject);
var
  i: integer;
  code_record: TCodeRecord;
  added: boolean = False;
begin

  for i := 0 to found_code_list.items.Count - 1 do
  begin
    if found_code_list.items[i].Selected then
    begin
      code_record := TcodeRecord(found_code_list.items[i].Data);
      if advanced_options.add_to_code_list(code_record.address, code_record.size, False,
        found_code_list.SelCount > 1) then
        added := True;
    end;
  end;

  if added then
    advanced_options.Show;

end;

function SortByAddress(Item1, Item2: TListItem; AOptionalParam: PtrInt): integer stdcall;
begin
  Result := AOptionalParam * (TcodeRecord(Item1.Data).address - TcodeRecord(Item2.Data).address);

end;

function sort_by_count(Item1, Item2: TListItem; AOptionalParam: PtrInt): integer stdcall;
begin
  Result := AOptionalParam * (TcodeRecord(Item2.Data).hitcount - TcodeRecord(Item1.Data).hitcount);
end;

procedure t_found_code_dialog.found_code_list_column_click(Sender: TObject; Column: TListColumn);
begin
  case column.index of
    0:
    begin
      found_code_list.CustomSort(sort_by_count, countsortdirection);
      countsortdirection := countsortdirection * -1;
    end;

    1:
    begin
      found_code_list.CustomSort(SortByAddress, addresssortdirection);
      addresssortdirection := addresssortdirection * -1;
    end;
  end;
end;

procedure t_found_code_dialog.foundcode_list_dbl_click(Sender: TObject);
begin
  MoreInfo;
end;

procedure t_found_code_dialog.btn_extra_info_click(Sender: TObject);
begin
  moreinfo;
end;

procedure t_found_code_dialog.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  if btnOK.Caption = str_stop then btnOK.Click;
  CanClose := True;
end;

procedure t_found_code_dialog.found_code_list_select_item(Sender: TObject;
  Item: TListItem; Selected: boolean);
var
  code_record: TCodeRecord;
  selected_record: integer;
  i: integer;
begin
  minfo.Clear;

  if found_code_list.Selected <> nil then
  begin
    btn_replacewithnops.Enabled := True;
    btn_open_disassembler.Enabled := True;
    btn_add_to_code_list.Enabled := True;
    btn_extra_info.Enabled := True;

    code_record := TCodeRecord(found_code_list.Selected.Data);
    description.Caption := code_record.description;

    addinfo(code_record);

    minfo.SelStart := 0;
    minfo.SelLength := 0;
  end
  else
  begin
    btn_replacewithnops.Enabled := False;
    btn_open_disassembler.Enabled := False;
    btn_add_to_code_list.Enabled := False;
    btn_extra_info.Enabled := False;
    if found_code_list.Items.Count = 0 then
      description.Caption := rs_use_the_game_application_for_a_while
    else
      description.Caption := rs_select_an_item_from_the_list_for_a_small_description;

  end;
end;

procedure t_found_code_dialog.MenuItem1Click(Sender: TObject);
var
  i: integer;
begin
  found_code_list.OnSelectItem := nil;
  for i := 0 to found_code_list.items.Count - 1 do
    found_code_list.Items[i].Selected := True;

  found_code_list.OnSelectItem := found_code_list_select_item;
end;

procedure t_found_code_dialog.mi_find_what_accesses_click(Sender: TObject);
var
  i: integer;
  code_record: Tcoderecord;
  f: tfrm_changed_addresses;
begin
  usedmi_find_what_accesses := True;

  if mi_find_what_accesses.Checked then
  begin
    if MessageDlg(rs_fc_thes_will_set_a_siftware_breakpoint_int3_on_every_single_opcode_etc,
      mtWarning, [mbYes, mbNo], 0) = mrYes then
    begin
      for i := 0 to found_code_list.Items.Count - 1 do
      begin
        code_record := TCodeRecord(found_code_list.items[i].Data);
        code_record.diffcount := 0;
        code_record.formChangedAddresses :=
          debuggerthread.find_what_code_accesses(code_record.address, self);
      end;

      if found_code_list.Column[0].Width < found_code_list.Canvas.TextWidth('9999 (8)') then
        found_code_list.Column[0].Width := found_code_list.Canvas.TextWidth('9999 (8)');
    end
    else
      mi_find_what_accesses.Checked := False;
  end
  else
  begin
    for i := 0 to found_code_list.Items.Count - 1 do
    begin
      code_record := TCodeRecord(found_code_list.items[i].Data);
      if code_record.formChangedAddresses <> nil then
      begin
        code_record.formChangedAddresses.Close;
        code_record.formChangedAddresses := nil;
      end;
    end;

  end;
end;

procedure t_found_code_dialog.mi_find_what_code_accesses_click(Sender: TObject);
var
  a: ptruint;
begin
  if found_code_list.ItemIndex <> -1 then
    memory_browser.findwhat_thiscode_accesses(
      TcodeRecord(found_code_list.items[found_code_list.ItemIndex].Data).address);
end;

function t_found_code_dialog.getSelection: string;
var
  i: integer;
begin
  Result := '';
  for i := 0 to found_code_list.Items.Count - 1 do
    if found_code_list.items[i].selected then
      Result := Result + found_code_list.Items[i].subitems[0] + #13#10;
end;

procedure t_found_code_dialog.miSaveTofileClick(Sender: TObject);
var
  s: TStringList;
begin
  if savedialog1.Execute then
  begin
    s := TStringList.Create;
    s.Text := getSelection;
    try
      s.SaveToFile(savedialog1.filename);
    finally
      FreeAndNil(s);
    end;
  end;
end;

procedure t_found_code_dialog.pm_options_popup(Sender: TObject);
begin
  replacewithcodethatdoesnothing_nop1.Enabled := found_code_list.selcount > 0;
  Showthisaddressinthedisassembler1.Enabled := found_code_list.ItemIndex <> -1;
  Addtothecodelist1.Enabled := found_code_list.selcount > 0;
  more_info1.Enabled := found_code_list.ItemIndex <> -1;
  mi_find_what_code_accesses.Enabled := found_code_list.ItemIndex <> -1;

  Copyselectiontoclipboard1.Enabled := found_code_list.selcount > 0;
  miSaveTofile.Enabled := Copyselectiontoclipboard1.Enabled;
end;

procedure t_found_code_dialog.copyselectiontoclipboard1_click(Sender: TObject);
begin
  clipboard.AsText := getSelection;
end;

procedure t_found_code_dialog.timer_entry_info_update_timer(Sender: TObject);
var
  i: integer;
  starttime: qword;
  c: FoundCodeUnit.TCodeRecord;
  update_address_string: boolean;

  news: string;
begin
  starttime := GetTickCount64;
  update_address_string := True;
  for i := 0 to found_code_list.Items.Count - 1 do
  begin
    c := FoundCodeUnit.TCodeRecord(found_code_list.items[i].Data);
    if c <> nil then
    begin
      if update_address_string and (c.addressString = '') then
        c.addressString := symhandler.get_name_from_address(c.address);

      if gettickcount64 - starttime > 250 then update_address_string := False;

      if mi_find_what_accesses.Checked or
        (TCodeRecord(found_code_list.Items[i].Data).diffcount <> 0) then
        news := IntToStr(c.hitcount) + ' (' + IntToStr(
          TCodeRecord(found_code_list.Items[i].Data).diffcount) + ')'
      else
        news := IntToStr(c.hitcount);

      if found_code_list.items[i].Caption <> news then
        found_code_list.items[i].Caption := news;

    end;
  end;

end;

initialization
  {$i FoundCodeUnit.lrs}

end.
