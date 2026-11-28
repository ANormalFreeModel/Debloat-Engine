unit GDBServerDebuggerInterface;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, DebuggerInterface, contexthandler, ctypes, Forms, resolve,
  XMLRead, XMLwrite, DOM {$ifdef windows}, windows, WinSock2, Clipbrd{$endif}
  {$ifdef darwin} , macport,macportdefines,BaseUnix,Unix{$endif}
  , Math, syncobjs, StringHashList, Maps, sockets;

type
  tgdb_server_context_handler = class(t_context_info)
  private
    _general: array of p_context_element_register;
    _mainfpu: array of p_context_element_register;

    __general: array of t_context_element_register;
    __mainfpu: array of t_context_element_register;

    procedure set_instruction_pointer_register(reg: p_context_element_register);
    procedure set_stack_pointer_register(reg: p_context_element_register);
    procedure set_frame_pointer_register(reg: p_context_element_register);
    procedure add_general_purpose_register(reg: p_context_element_register);
    procedure add_main_fpu_register(reg: p_context_element_register);
    procedure finalize_lists;
  public
    destructor Destroy; override;
    constructor Create;
  end;

  t_gdbserver_executor = class(tthread)
    command: string;
    errormessage: string;
    procedure Execute; override;
  end;

  TDwordArray = array of dword;

  tgdb_breakpoint = record
    address: ptruint;
    bptype: integer;
    bpkind: integer;
  end;
  pgdb_breakpoint = ^tgdb_breakpoint;

  t_step_action_type = (sa_ignore, sa_reactivate_breakpoint);

  t_step_action = record
    action: t_step_action_type;
    param: integer;
  end;

  TQWordArray = array of QWord;

  tgdb_server_debugger_interface = class(t_debugger_interface)
  private
    socket: cint;
    host: THostAddr;
    port: integer;
    maxpacketsize: integer;
    packetsizeinhex: boolean;
    gdbserverprocess: thandle;
    gdbserverlaunchcommand: string;
    gdbcontext_handler: tgdb_server_context_handler;

    pointersize: integer;
    pagesize: integer;
    bigEndian: boolean;

    receive_buffer: string;
    binary_receive_buffer: pchar;
    binary_receive_buffer_max: integer;
    binary_receive_buffer_pos: integer;
    usesack: boolean;
    features: TStringArray;

    canv_cont: boolean;
    canContinue: boolean;
    can_continue_with_sig: boolean;
    can_step, can_step_with_sig: boolean;
    canStop: boolean;
    can_step_range: boolean;
    can_use_context_commands: boolean;

    cannotuse_q_save_register_state: boolean;
    thread_suffix_supported: boolean;
    thread_events: boolean;
    thread_list_when_stopped: boolean;

    gdbserver_executor: t_gdbserver_executor;

    stopped: boolean;
    stoptargetused: boolean;
    stoppacket: string;
    stoppackethl: TStringHashList;
    pid: dword;
    current_tid: dword;
    currentpc: qword;

    signal: byte;
    lock: TCriticalSection;

    breakpoints: TList;

    context: Pointer;

    next_step_actions: array of t_step_action;

    can_read_bytes_fast: boolean;
    supportsnonstop: boolean;

    queried_has_to_break_first: boolean;
    has_to_break_first: boolean;

    is_stepping: boolean;
    address_that_caused_breakpoint: qword;

    oldcontexts: TMap;

    break_if_needed_count: integer;

    saved_state_index: integer;
    savedState: pointer;

    procedure clear_old_contexts;
    procedure ack;
    procedure nack;
    function waitForData(timeout: integer): boolean;

    function sendPacket(s: string; timeout: integer = 2000): boolean;

    procedure add_step_action(satype: t_step_action_type; param: integer);
    function get_thread_from_stop_packet(p: string): dword;

    function disable_breakpoint(index: integer): boolean;
    function activate_breakpoint(index: integer): boolean;

    function stopped_due_to_manual_break: boolean;
    function break_if_needed: boolean;
    procedure continue_after_manual_stop;

    function getcurrentpc: qword;
    function find_execute_breakpoint(address: qword): integer;
    function find_watchpoint_breakpoint(address: qword): integer;

    function get_current_programcounter: ptruint;
    procedure set_current_programcounter(newpc: ptruint);

    function apply_register_changes(hThread: THandle; reglist: p_context_element_register_list;
      oldc, newc: pointer): boolean;
  public
    lastreceivedpacket: string;
    function is_stop_packet(p: string): boolean;
    function receive_packet(timeout: integer = 2000;
      watch_for_stop_packets_as_well: boolean = False): string;
    function receive_binary_packet(out Data: pchar; out datalen: integer;
      timeout: integer = 2000): boolean;

    procedure obtain_lock;
    procedure ReleaseLock;

    procedure getProcessList(list: TStrings);
    procedure get_thread_list(var tl: TDwordArray);

    function get_current_stop_packet: string;
    function debug_packet(Data: string; timeout: integer = 2000): string;
    function writeBytes(address: ptruint; Data: pointer; size: integer): boolean;
    procedure readBytes(address: ptruint; Data: pointer; size: integer; out actualread: integer);
    procedure read_bytes_fast(address: ptruint; Data: pointer; size: integer;
      out actualread: integer);

    function saveState: boolean;
    function restoreState: boolean;

    function allocateMemory(size: integer; protections: string): ptruint;
    function deallocate_memory(address: ptruint): boolean;

    function is_injected_event: boolean; override;
    function stoptarget(out was_stopped: boolean): boolean;
    function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
      override;
    function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD;
      dwContinueStatus: DWORD): BOOL; override;

    function GetThreadContext(hThread: THandle; lpContext: pointer;
      is_frozen_thread: boolean = False): BOOL; overload; override;
    function SetThreadContext(hThread: THandle; lpContext: pointer;
      is_frozen_thread: boolean = False): BOOL; overload; override;

    function suspend_process: boolean;
    procedure resume_process;

    function can_use_ipt: boolean; override;

    function set_execute_bp(address: ptruint; preferedbptype: integer = 1): integer;
    function set_write_bp(address: ptruint; size: integer = 1): integer;
    function set_access_bp(address: ptruint; size: integer = 1): integer;

    procedure delete_breakpoint(index: integer);

    function needs_to_attach: boolean; override;
    function controls_the_thread_list: boolean; override;
    function can_report_exact_debug_register_trigger: boolean; override;
    function uses_debug_registers: boolean; override;

    function isConnected: boolean;

    function DebugActiveProcess(dwProcessId: DWORD): WINBOOL; override;
    function DebugActiveProcessStop(dwProcessID: DWORD): WINBOOL; override;
    procedure add_to_no_break_list(threadid: integer); override;
    procedure remove_from_no_break_list(threadid: integer); override;
    procedure connect(ip: string; _port: word);

    procedure on_api_pointer_change(Sender: TObject);
    procedure clear_rpm_cache;
    procedure clear_rpm_cache_page(baseaddress: qword);

    destructor Destroy; override;
    constructor create_and_connect(_gdbserverlaunchcommand: string; ip: string; _port: word);
    constructor connect_to_existing_server(ip: string; _port: word);

    property isStopped: boolean read stopped;
    property currentprogramcounter: ptruint read get_current_programcounter
      write set_current_programcounter;

  end;

const
  EXCEPTION_GDB_BREAKPOINT = $CEDB0002;

implementation

uses process, Controls, StrUtils{$ifndef STANDALONEDEBUG}, symbolhandler,
  CEFuncProc, ProcessHandlerUnit, newkernelhandler, globals,
  DebuggerInterfaceAPIWrapper, PageMap, Dialogs{$endif};

threadvar
  haslock: integer;

procedure tgdb_server_context_handler.finalize_lists;
var
  i: integer;
  maxoffset: dword;
begin
  maxoffset := 0;
  f_general_purpose_register_max_char_count := 0;

  setlength(__general, length(_general));
  for i := 0 to length(_general) - 1 do
  begin
    __general[i] := _general[i]^;
    maxoffset := max(maxoffset, __general[i].context_offset + __general[i].size);

    name_to_entry_lookup.Add(__general[i].Name, @__general[i]);

    if f_frame_pointer_register = _general[i] then f_frame_pointer_register := @__general[i];
    if f_stack_pointer_register = _general[i] then f_stack_pointer_register := @__general[i];
    if f_instruction_pointer_register = _general[i] then
      f_instruction_pointer_register := @__general[i];

    _general[i]^.Name := '';
    freemem(_general[i]);

    f_general_purpose_register_max_char_count :=
      max(length(__general[i].Name), f_general_purpose_register_max_char_count);
  end;
  setlength(_general, 0);

  setlength(__mainfpu, length(_mainfpu));
  for i := 0 to length(__mainfpu) - 1 do
  begin
    __mainfpu[i] := _mainfpu[i]^;
    maxoffset := max(maxoffset, __mainfpu[i].context_offset + __mainfpu[i].size);
    name_to_entry_lookup.Add(__mainfpu[i].Name, @__mainfpu[i]);
    freemem(_mainfpu[i]);
  end;
  setlength(_mainfpu, 0);

  general := @__general;
  mainfpu := @__mainfpu;

  fcontextsize := maxoffset;
end;

procedure tgdb_server_context_handler.set_instruction_pointer_register(reg:
  p_context_element_register);
begin
  f_instruction_pointer_register := reg;
end;

procedure tgdb_server_context_handler.set_stack_pointer_register(reg: p_context_element_register);
begin
  f_stack_pointer_register := reg;
end;

procedure tgdb_server_context_handler.set_frame_pointer_register(reg: p_context_element_register);
begin
  f_frame_pointer_register := reg;
end;

procedure tgdb_server_context_handler.add_general_purpose_register(
  reg: p_context_element_register);
begin
  setlength(_general, length(_general) + 1);
  _general[length(_general) - 1] := reg;
end;

procedure tgdb_server_context_handler.add_main_fpu_register(reg: p_context_element_register);
begin
  setlength(_mainfpu, length(_mainfpu) + 1);
  _mainfpu[length(_mainfpu) - 1] := reg;
end;

procedure t_gdbserver_executor.Execute;
var
  p: TProcess;
  c: integer;
begin
  while not terminated do
  begin

    try
      p := TProcess.Create(nil);
      p.CommandLine := command;
      p.Execute;

      while (not terminated) and (not p.WaitOnExit(1000)) do ;

      if terminated then
        p.Terminate(1);

      p.Free;
    except
      on e: Exception do
      begin
        errormessage := e.message;
        exit;
      end;
    end;
    sleep(10);
  end;

end;

destructor tgdb_server_context_handler.Destroy;
begin

  set_specialized_contex_handler(nil);
  inherited Destroy;
end;

constructor tgdb_server_context_handler.Create;
begin
  inherited Create;
  general := @_general;
  set_specialized_contex_handler(self);
end;

function check_packet(s: string): boolean;
var
  checksumstr: string;
  checksum: byte;
  currentchecksum: byte;
  i: integer;
begin
  if length(s) < 4 then exit(False);
  if s[1] <> '$' then exit(False);
  if s[length(s) - 2] <> '#' then exit(False);

  checksumstr := copy(s, length(s) - 1);
  try
    checksum := StrToInt('$' + checksumstr);
  except
    exit(False);
  end;

  currentchecksum := 0;
  for i := 2 to length(s) - 3 do
    currentchecksum := currentchecksum + Ord(s[i]);

  exit(currentchecksum = checksum);
end;

function makepacket(s: string): string;
var
  sum: byte;
  i: integer;
begin
  sum := 0;
  for i := 1 to length(s) do
    sum := sum + Ord(s[i]);

  Result := '$' + s + '#' + inttohex(sum, 2);
end;

function tgdb_server_debugger_interface.waitForData(timeout: integer): boolean;
var
  sl: TFDSet;
  tv: Timeval;
  i: integer;
begin
  {$ifdef unix}
fpFD_ZERO
  {$else}
  FD_ZERO
  {$endif}
  (sl);
  {$ifdef unix}
fpFD_SET
  {$else}
  FD_SET
  {$endif}
  (socket, sl);

  tv.tv_sec := timeout div 1000;
  tv.tv_usec := (timeout mod 1000) * 1000;

  i :=
    {$ifdef windows}
winsock2.select
    {$else}
    fpselect
    {$endif}
    (socket + 1, @sl, nil, nil, @tv);
  Result := i >= 1;
end;

procedure tgdb_server_debugger_interface.nack;
var
  c: char;
begin
  c := '-';
  fpsend(socket, @c, 1, 0);
end;

procedure tgdb_server_debugger_interface.ack;
var
  c: char;
begin
  c := '+';
  fpsend(socket, @c, 1, 0);
end;

function tgdb_server_debugger_interface.receive_packet(timeout: integer = 2000;
  watch_for_stop_packets_as_well: boolean = False): string;
var
  r: string;
  i: integer;
  buf: pchar;

  sl: TFDSet;
  seta, setb: TFDSet;
  tv: Timeval;
  packetstart: integer;

  receivedData: boolean;
  fullpacket: string;
  packetdata: string;

  foundend: boolean;

  receivecount: integer;
begin

  if haslock <= 0 then raise Exception.Create('ReceivePacket without lock');

  getmem(buf, 4096);
  try
    Result := '';
    receivecount := 0;

    while receivecount < 10 do
    begin
      receivedData := False;
      Inc(receivecount);
      while True do
      begin
        if not waitForData(0) then break;
        i := fprecv(socket, buf, 4095, 0);
        buf[i] := #0;

        receive_buffer := receive_buffer + buf;

        if i > 0 then
          receivedData := True;
      end;

      packetstart := 0;
      for i := 1 to length(receive_buffer) do
        if receive_buffer[i] = '$' then
        begin
          packetstart := i;
          break;
        end;

      if packetstart = 0 then
      begin
        if not waitForData(timeout) then exit;
        continue;
      end;

      foundend := False;
      for i := packetstart to length(receive_buffer) do
      begin
        if receive_buffer[i] = '#' then
        begin
          foundend := True;
          fullpacket := copy(receive_buffer, packetstart, i + 2);
          receive_buffer := copy(receive_buffer, i + 3);

          Result := copy(fullpacket, 2, length(fullpacket) - 4);
          lastreceivedpacket := Result;

          if (lastreceivedpacket <> '') and (lastreceivedpacket[1] = 'O') and
            (lastreceivedpacket <> 'OK') then
          begin
            OutputDebugString(PChar('O->' + copy(lastreceivedpacket, 2)));
            break;
          end;

          if is_stop_packet(lastreceivedpacket) then
          begin
            stopped := True;
            stoppacket := lastreceivedpacket;
            if not watch_for_stop_packets_as_well then
            begin
              receivecount := 0;
              break;
            end;
          end;

          if not usesAck then exit;

          if not check_packet(fullpacket) then
          begin
            nack;
            break;
          end
          else
          begin
            ack;
            exit;
          end;
        end;
      end;

      if not foundend then
      begin
        if not WaitForData(timeout) then
        begin
          nack;
          if not WaitForData(timeout) then
            exit;
        end;
      end;

    end;
  finally
    freemem(buf);
  end;
end;

function tgdb_server_debugger_interface.receive_binary_packet(out Data: pchar;
  out datalen: integer; timeout: integer = 2000): boolean;
var
  r: string;
  i, j, tpos: integer;
  buf: pchar;

  sl: TFDSet;
  seta, setb: TFDSet;
  tv: Timeval;
  packetstart: integer;

  receivedData: boolean;
  fullpacket: string;
  packetdata: string;

  foundend: boolean;

  receivecount: integer;
  temp: pchar;
  ps: integer;
begin
  Result := False;
  if haslock <= 0 then raise Exception.Create('ReceivePacket (binary) without lock');

  if binary_receive_buffer = nil then
  begin
    getmem(binary_receive_buffer, 4);
    binary_receive_buffer_max := 4;
    binary_receive_buffer_pos := 0;
  end;

  getmem(buf, 4096);
  try
    receivecount := 0;

    while receivecount < 10 do
    begin
      receivedData := False;
      Inc(receivecount);
      while True do
      begin
        if not waitForData(0) then break;
        i := fprecv(socket, buf, 4096, 0);

        if binary_receive_buffer_pos + i >= binary_receive_buffer_max then
        begin
          binary_receive_buffer_max := binary_receive_buffer_pos + i + 4096;
          ReAllocMem(binary_receive_buffer, binary_receive_buffer_max);
        end;

        copymemory(@binary_receive_buffer[binary_receive_buffer_pos], buf, i);
        Inc(binary_receive_buffer_pos, i);

        if i > 0 then
          receivedData := True;
      end;

      packetstart := -1;
      for i := 0 to binary_receive_buffer_pos - 1 do
        if binary_receive_buffer[i] = '$' then
        begin
          packetstart := i;
          break;
        end;

      if packetstart = -1 then
      begin
        if not waitForData(timeout) then exit;
        continue;
      end;

      foundend := False;
      for i := packetstart to binary_receive_buffer_pos - 1 do
      begin
        if binary_receive_buffer[i] = '#' then
        begin
          foundend := True;

          ps := i + 2 - packetstart;
          getmem(temp, ps);

          tpos := 0;
          j := packetstart + 1;
          while j < i do
          begin
            if (j < i + 1) and (binary_receive_buffer[j] = '}') then
            begin
              temp[tpos] := char(pbyte(@binary_receive_buffer[j + 1])^ xor $20);
              Inc(tpos);
              Inc(j, 2);
            end
            else
            begin
              temp[tpos] := binary_receive_buffer[j];
              Inc(tpos);
              Inc(j, 1);
            end;
          end;

          Data := temp;
          datalen := tpos;

          if (datalen > 1) and (Data[0] = 'O') and (Data[1] <> 'K') then
          begin
            OutputDebugString(PChar('O->' + PChar(@Data[1])));
            break;
          end;

          if is_stop_packet(Data) then
          begin
            stopped := True;
            stoppacket := Data;
            break;
          end;

          Result := True;

          if not usesAck then exit;

          if not check_packet(PChar(@binary_receive_buffer[packetstart])) then
          begin
            nack;
            break;
          end
          else
          begin
            ack;
            exit;
          end;
        end;
      end;

      if not foundend then
      begin
        if not WaitForData(timeout) then
        begin
          nack;
          if not WaitForData(timeout) then
            exit;
        end;
      end;

    end;
  finally
    freemem(buf);
  end;
end;

function tgdb_server_debugger_interface.sendPacket(s: string; timeout: integer = 2000): boolean;
var
  i: integer;
  sent: integer;
  sl: TFDSet;
  tv: Timeval;
  ra: char;
  transmitcount: integer;
begin
  if haslock <= 0 then raise Exception.Create('sendPacket without lock');

  if (s = 'c') or (s.StartsWith('vCont;')) then
  begin
    stopped := False;
    stoptargetused := False;
    stoppacket := '';
  end;

  s := makepacket(s);

  Result := False;

  transmitcount := 0;
  while not Result and (transmitcount < 10) do
  begin
    Inc(transmitcount);
    sent := 0;

    while sent < length(s) do
    begin
      i := fpsend(socket, @s[1 + sent], length(s) - sent, 0);
      if i <= 0 then
      begin
        if socket <> 0 then
        begin
          closesocket(socket);
          socket := 0;
          exit(False);
        end;
      end
      else
        Inc(sent, i);
    end;

    if usesAck then
    begin
      if not waitForData(timeout) then continue;
      if fprecv(socket, @ra, 1, 0) = 1 then
        Result := ra = '+';

    end else
      exit(True);

  end;
end;

function tgdb_server_debugger_interface.is_injected_event: boolean;
begin
  Result := False;
end;

function tgdb_server_debugger_interface.get_current_stop_packet: string;
begin
  if stopped then
    Result := stoppacket
  else
    Result := '';
end;

function tgdb_server_debugger_interface.debug_packet(Data: string; timeout: integer = 2000): string;
begin
  obtain_lock;
  try
    break_if_needed;

    if Data <> '' then
      sendPacket(Data);

    Result := receive_packet(timeout, True);

    continue_after_manual_stop;
  finally
    ReleaseLock;
  end;

end;

function tgdb_server_debugger_interface.writeBytes(address: ptruint; Data: pointer;
  size: integer): boolean;
var
  s, r: string;
  was_stopped: boolean;
  hexstr: pchar;

  bytesleft: integer;
  blocksize: integer;
begin
  Result := False;
  obtain_lock;
  try
    break_if_needed;

    bytesleft := size;
    Result := True;
    while Result and (bytesleft > 0) do
    begin
      blocksize := min(maxpacketsize, bytesleft);
      s := 'M' + inttohex(address, 1) + ',' + inttohex(blocksize, 1) + ':';
      getmem(hexstr, blocksize * 2 + 1);
      BinToHex(Data, hexstr, size);
      hexstr[blocksize * 2] := #0;
      s := s + hexstr;

      sendPacket(s);
      r := receive_packet(1000);
      Result := r = 'OK';

      freemem(hexstr);

      Inc(address, blocksize);
      Dec(bytesleft, blocksize);
    end;

    continue_after_manual_stop;

  finally
    ReleaseLock;
  end;
end;

procedure tgdb_server_debugger_interface.readBytes(address: ptruint; Data: pointer;
  size: integer; out actualread: integer);
var
  s: string;
  was_stopped: boolean;

  bytesleft: integer;
  blocksize: integer;
begin
  obtain_lock;
  try
    break_if_needed;

    actualread := 0;

    bytesleft := size;
    while bytesleft > 0 do
    begin
      blocksize := min(maxpacketsize, bytesleft);
      sendPacket('m' + inttohex(address, 1) + ',' + inttohex(blocksize, 1));
      s := receive_packet(1000);
      size := length(s) div 2;
      if size <> blocksize then break;

      HexToBin(PChar(s), Data, size);

      Inc(actualread, size);
      Inc(Data, size);
      Dec(bytesleft, size);
    end;

    continue_after_manual_stop;

  finally
    ReleaseLock;
  end;
end;

procedure tgdb_server_debugger_interface.read_bytes_fast(address: ptruint;
  Data: pointer; size: integer; out actualread: integer);
var
  was_stopped: boolean;
  d: pointer;
begin
  obtain_lock;
  try
    break_if_needed;

    sendPacket('x' + inttohex(address, 1) + ',' + inttohex(size, 1));
    actualread := size;
    receive_binary_packet(d, actualread);
    copymemory(Data, d, actualread);

    continue_after_manual_stop;
  finally
    ReleaseLock;
  end;

end;

procedure tgdb_server_debugger_interface.obtain_lock;
begin

  lock.enter;
  Inc(haslock);
end;

procedure tgdb_server_debugger_interface.ReleaseLock;
begin
  Dec(haslock);
  lock.leave;
end;

function tgdb_server_debugger_interface.is_stop_packet(p: string): boolean;
begin
  Result := (p <> '') and (p[1] in ['S', 'T', 'W', 'X', 'w', 'N']);
end;

function tgdb_server_debugger_interface.stopped_due_to_manual_break: boolean;
begin
  Result := False;
  if stopped and stoptargetused then
  begin
    exit(stoppacket.Contains('metype:5') or stoppacket.Contains('reason:exception'));

  end;
end;

function tgdb_server_debugger_interface.suspend_process: boolean;
var
  was_stopped: boolean;
begin
  Result := stopped;
  if not stopped then
    Result := stoptarget(was_stopped);

  Inc(break_if_needed_count);
end;

procedure tgdb_server_debugger_interface.resume_process;
begin
  continue_after_manual_stop;
end;

function tgdb_server_debugger_interface.break_if_needed: boolean;
var
  was_stopped: boolean;
begin
  Result := stopped;
  if not stopped and has_to_break_first then
    Result := stoptarget(was_stopped);

  Inc(break_if_needed_count);
end;

procedure tgdb_server_debugger_interface.continue_after_manual_stop;
begin
  obtain_lock;
  if break_if_needed_count > 0 then
    Dec(break_if_needed_count);

  if stopped_due_to_manual_break and (break_if_needed_count = 0) then
  begin
    sendPacket('c');
  end;

  ReleaseLock;
end;

function tgdb_server_debugger_interface.set_write_bp(address: ptruint; size: integer = 1): integer;
var
  s: string;
  bp: pgdb_breakpoint = nil;
  i: integer;
begin
  Result := -1;
  obtain_lock;
  try
    break_if_needed;

    sendPacket('Z2,' + inttohex(address) + ',' + IntToStr(size));
    s := receive_packet(1000);
    if s <> 'OK' then
      raise Exception.Create('Failure setting write watch');

    getmem(bp, sizeof(tgdb_breakpoint));
    bp^.address := address;
    bp^.bptype := 2;
    bp^.bpkind := size;

    for i := 0 to breakpoints.Count - 1 do
      if breakpoints[i] = nil then
      begin
        breakpoints[i] := bp;
        Result := i;
      end;

    if Result = -1 then
      Result := breakpoints.add(bp);

    continue_after_manual_stop;
  finally
    ReleaseLock;
  end;

end;

function tgdb_server_debugger_interface.set_access_bp(address: ptruint; size: integer = 1): integer;
var
  s: string;
  bp: pgdb_breakpoint = nil;
  i: integer;
begin
  Result := -1;
  obtain_lock;
  try
    break_if_needed;

    sendPacket('Z4,' + inttohex(address) + ',' + IntToStr(size));
    s := receive_packet(1000);
    if s <> 'OK' then
      raise Exception.Create('Failure setting writye watch');

    getmem(bp, sizeof(tgdb_breakpoint));
    bp^.address := address;
    bp^.bptype := 4;
    bp^.bpkind := size;

    for i := 0 to breakpoints.Count - 1 do
      if breakpoints[i] = nil then
      begin
        breakpoints[i] := bp;
        Result := i;
      end;

    if Result = -1 then
      Result := breakpoints.add(bp);

    continue_after_manual_stop;

  finally
    ReleaseLock;
  end;

end;

function tgdb_server_debugger_interface.set_execute_bp(address: ptruint;
  preferedbptype: integer = 1): integer;
var
  s: string;
  bp: pgdb_breakpoint = nil;
  i: integer;
  foundslot: boolean;
begin
  Result := -1;
  preferedbptype := preferedbptype mod 2;

  obtain_lock;
  try
    break_if_needed;

    sendPacket('Z' + preferedbptype.ToString + ',' + inttohex(address) + ',1');
    s := receive_packet(1000);
    if (s <> 'OK') then
    begin
      preferedbptype := (preferedbptype + 1) mod 2;
      sendPacket('Z' + preferedbptype.ToString + ',' + inttohex(address) + ',1');
      s := receive_packet(1000);
      if s <> 'OK' then
        raise Exception.Create('Failure setting breakpoint');
    end;

    getmem(bp, sizeof(tgdb_breakpoint));
    bp^.address := address;
    bp^.bptype := preferedbptype;
    bp^.bpkind := 1;

    for i := 0 to breakpoints.Count - 1 do
      if breakpoints[i] = nil then
      begin
        breakpoints[i] := bp;
        Result := i;
      end;

    if Result = -1 then
      Result := breakpoints.add(bp);

    continue_after_manual_stop;
  finally
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.find_execute_breakpoint(address: qword): integer;
var
  i: integer;
begin
  Result := -1;
  for i := 0 to breakpoints.Count - 1 do
    if (breakpoints[i] <> nil) and (pgdb_breakpoint(breakpoints[i])^.address = address) and
      (pgdb_breakpoint(breakpoints[i])^.bptype in [0, 1]) then
      exit(i);
end;

function tgdb_server_debugger_interface.find_watchpoint_breakpoint(address: qword): integer;
var
  i: integer;
begin
  Result := -1;
  for i := 0 to breakpoints.Count - 1 do
  begin
    if (breakpoints[i] <> nil) and (pgdb_breakpoint(breakpoints[i])^.address = address) and
      (pgdb_breakpoint(breakpoints[i])^.bptype in [2..4]) then
      exit(i);
  end;
end;

procedure tgdb_server_debugger_interface.delete_breakpoint(index: integer);
var
  bp: pgdb_breakpoint;
  i: integer;
begin
  disable_breakpoint(index);
  bp := pgdb_breakpoint(breakpoints[index]);
  freemem(bp);
  breakpoints[index] := nil;

  for i := 0 to length(next_step_actions) - 1 do
  begin
    if (next_step_actions[i].action = sa_reactivate_breakpoint) and
      (next_step_actions[i].param = index) then
      next_step_actions[i].action := sa_ignore;
  end;

end;

function tgdb_server_debugger_interface.disable_breakpoint(index: integer): boolean;
var
  s: string;
  bp: pgdb_breakpoint;
begin
  if (index < 0) or (index >= breakpoints.Count) then
    raise Exception.Create('disableBreakpoint: invalid index');

  bp := pgdb_breakpoint(breakpoints[index]);

  if bp = nil then
  begin
    exit;
  end;

  obtain_lock;
  try
    sendPacket('z' + IntToStr(bp^.bptype) + ',' + inttohex(bp^.address) + ',' + IntToStr(bp^.bpkind));
    s := receive_packet;
    Result := s = 'OK';
  finally
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.activate_breakpoint(index: integer): boolean;
var
  s: string;
  bp: pgdb_breakpoint;
begin
  if (index < 0) or (index >= breakpoints.Count) then
    raise Exception.Create('activateBreakpoint: invalid index');

  bp := pgdb_breakpoint(breakpoints[index]);

  if bp = nil then raise Exception.Create('Tried activating a deleted breakpoint');

  obtain_lock;
  try
    sendPacket('Z' + IntToStr(bp^.bptype) + ',' + inttohex(bp^.address) + ',' + IntToStr(bp^.bpkind));
    s := receive_packet;
    Result := s = 'OK';

  finally
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.getcurrentpc: qword;
begin
  if currentpc = 0 then
  begin
    ZeroMemory(context, gdbcontext_handler.ContextSize);
    GetThreadContext(current_tid, context);

    currentpc := gdbcontext_handler.instruction_pointer_register^.getValue(context);
  end;

  Result := currentpc;
end;

procedure tgdb_server_debugger_interface.getProcessList(list: TStrings);
var
  i: integer;
  r: string;
  sa: TStringArray;
  pidstring: string;
  pname: string;
  s: string;
begin
  list.Clear;
  obtain_lock;
  try
    break_if_needed;

    sendPacket('qfProcessInfoInfo');
    r := receive_packet;

    if (r = '') or (r[1] = 'E') then exit;

    repeat
      sa := r.split([';']);
      pidstring := '';
      pname := '';
      for i := 0 to length(sa) - 1 do
      begin
        if sa[i].StartsWith('pid:') then
          pidstring := copy(sa[i], 5);

        if sa[i].StartsWith('name:') then
          Name := copy(sa[i], 6);
      end;

      if (pidstring <> '') and (Name <> '') and (pidstring <> '0') then
      begin
        setlength(s, length(Name) div 2);
        HexToBin(PChar(Name), PChar(@s[1]), length(s));
        list.add(inttohex(StrToInt(pidstring), 8) + '-' + s);
      end;

      sendPacket('qsProcessInfo');
      r := receive_packet;
    until (r = '') or (r[1] = 'E');

    continue_after_manual_stop;
  finally
    releaselock;
  end;
end;

procedure tgdb_server_debugger_interface.get_thread_list(var tl: TDwordArray);
var
  s: string;
  gotstopmessage: boolean;
  timeout: integer;
  was_stopped: boolean;
  tls: TStringArray;
  oldpos: integer;
  i: integer;
begin
  tl := [];
  obtain_lock;
  try

    timeout := 0;

    break_if_needed;

    sendPacket('qfThreadInfo');
    s := receive_packet(1000);
    while (s <> '') and (s <> 'l') do
    begin
      if s[1] = 'm' then
      begin
        tls := copy(s, 2).Split([',']);
        oldpos := length(tl);
        setlength(tl, length(tl) + length(tls));
        for i := 0 to length(tls) - 1 do
        begin
          tl[oldpos + i] := StrToInt('$' + tls[i]);
        end;
        sendPacket('qsThreadInfo');
        s := receive_packet(1000);
      end
      else
        break;
    end;

    continue_after_manual_stop;
  finally
    releaselock;
  end;

end;

function tgdb_server_debugger_interface.needs_to_attach: boolean;
begin
  Result := False;
end;

function tgdb_server_debugger_interface.controls_the_thread_list: boolean;
begin
  Result := True;
end;

function tgdb_server_debugger_interface.can_report_exact_debug_register_trigger: boolean;
begin
  Result := False;
end;

function tgdb_server_debugger_interface.uses_debug_registers: boolean;
begin
  Result := False;
end;

function tgdb_server_debugger_interface.stoptarget(out was_stopped: boolean): boolean;
var
  c: byte;
  i: integer;
  s: string;
  timeout: integer;
begin
  was_stopped := stopped;
  Result := stopped;

  if not stopped then
  begin
    obtain_lock;
    c := 3;
    timeout := 10;

    repeat
      fpsend(socket, @c, 1, 0);
      stoptargetused := True;
      s := receive_packet(1000, True);
      Dec(timeout);
    until stopped or (timeout = 0);

    ReleaseLock;
    Result := stopped;
  end;
end;

procedure tgdb_server_debugger_interface.add_step_action(satype: t_step_action_type;
  param: integer);
var
  e: integer;
begin
  e := length(next_step_actions);
  setlength(next_step_actions, e + 1);
  next_step_actions[e].action := satype;
  next_step_actions[e].param := param;
  ;
end;

function tgdb_server_debugger_interface.get_thread_from_stop_packet(p: string): dword;
var
  s: string;
  params: TStringArray;
  i: integer;
  kv: TStringArray;
begin
  Result := 0;
  if p[1] in ['S', 'T'] then
  begin
    s := copy(p, 4);
    params := s.Split([';']);

    for i := 0 to length(params) - 1 do
    begin
      kv := params[i].split([':']);
      if kv[0] = 'thread' then
        exit(StrToInt('$' + kv[1]));
    end;
  end;
end;

function tgdb_server_debugger_interface.WaitForDebugEvent(var lpDebugEvent: TDebugEvent;
  dwMilliseconds: DWORD): BOOL;
var
  s: string;
  s2: string;
  params: TStringArray;
  signals: string;
  keyvalue: TStringArray;
  v: string;
  i, j: integer;

  sa: TStringArray;

  currentthreadlist: array of record
    threadid: integer;
    pc: qword;
    end;

  medata: array of qword;

  handleEvent: boolean;
  breakpointid: integer;

  v2: pchar;
begin

  currentthreadlist := [];
  currentpc := 0;
  obtain_lock;
  Result := False;

  try
    if not stopped then
    begin
      s := receive_packet(dwMilliseconds, True);
      if not stopped then
      begin
        if s <> '' then
        begin
          if s[1] = 'O' then
            OutputDebugString(PChar(copy(s, 2)))
          else
            OutputDebugString(PChar('Unexpected packet received:' + s));

          exit(False);
        end
        else
        begin
          if not queried_has_to_break_first then
          begin
            sendPacket('qfThreadInfo');
            s := receive_packet(dwMilliseconds);
            if (not stopped) then
            begin
              queried_has_to_break_first := True;
              if s <> '' then
                has_to_break_first := False;

              exit(False);
            end;
          end
          else
            exit(False);

        end;

      end;
    end;

    lpDebugEvent.dwProcessId := pid;

    if stoppacket <> '' then
    begin
      {$ifdef darwin}

      outputdebugstring('waitfordebugevent received stoppacket: '+stoppacket);

{$endif}

      Result := True;
      address_that_caused_breakpoint := $ffffffffffffffff;

      case stoppacket[1] of
        'S', 'T':
        begin
          handleEvent := False;

          s2 := copy(stoppacket, 2);
          signals := copy(s2, 1, 2);
          signal := StrToInt('$' + signals);
          s2 := copy(s2, 3);
          params := s2.split(';');

          if stoppackethl = nil then
            stoppackethl := TStringHashList.Create(True);

          for i := 0 to stoppackethl.Count - 1 do
            StrDispose(stoppackethl.list[i]^.Data);

          stoppackethl.Clear;

          medata := [];
          for i := 0 to length(params) - 1 do
          begin
            keyvalue := params[i].Split([':']);
            if keyvalue[0] = 'medata' then
            begin
              keyvalue[0] := 'medata' + IntToStr(length(medata));
              setlength(medata, length(medata) + 1);
              medata[length(medata) - 1] := strtoint64('$' + keyvalue[1]);
            end;

            stoppackethl.Add(keyvalue[0], strnew(PChar(keyvalue[1])));
          end;

          v := PChar(stoppackethl['thread']);
          if v <> '' then
          begin
            lpDebugEvent.dwThreadId := StrToInt('$' + v);
            current_tid := lpDebugEvent.dwThreadId;
          end;

          v := PChar(stoppackethl['threads']);
          if v <> '' then
          begin
            sa := v.Split([',']);
            setlength(currentthreadlist, length(sa));
            for j := 0 to length(sa) - 1 do
            begin
              currentthreadlist[j].threadid := strtoint64('$' + sa[j]);
              currentthreadlist[j].pc := 0;
            end;
          end;

          v := PChar(stoppackethl['thread-pcs']);
          if v <> '' then
          begin
            sa := v.Split([',']);
            if length(sa) = length(currentthreadlist) then
            begin
              for j := 0 to length(sa) - 1 do
              begin
                currentthreadlist[j].pc := StrToInt64('$' + sa[j]);
                if current_tid = currentthreadlist[j].threadid then
                  currentpc := currentthreadlist[j].pc;
              end;
            end
            else
              setlength(currentthreadlist, 0);
          end;

          v := PChar(stoppackethl['metype']);
          if v = '6' then
          begin
            if length(medata) >= 2 then
            begin

              if (length(medata) = 2) and (medata[0] = 1) and (medata[1] = 0) then
              begin
                handleEvent := True;
                breakpointid := -1;
                is_stepping := True;
              end
              else
              if medata[0] = 1 then
              begin
                address_that_caused_breakpoint := medata[1];

                breakpointid := find_watchpoint_breakpoint(address_that_caused_breakpoint);
                if breakpointid <> -1 then
                begin
                  handleEvent := True;
                  breakpointid := breakpointid;

                  disable_breakpoint(breakpointid);
                  add_step_action(sa_reactivate_breakpoint, breakpointid);
                end;
              end
              else if medata[0] = 2 then
              begin
                currentpc := 0;
                getcurrentpc;
                address_that_caused_breakpoint := currentpc;

                breakpointid := find_execute_breakpoint(currentpc);
                if breakpointid <> -1 then
                begin
                  handleEvent := True;
                  disable_breakpoint(breakpointid);
                  add_step_action(sa_reactivate_breakpoint, breakpointid);
                end;
              end;
            end;
          end
          else
          begin
            v := PChar(stoppackethl['reason']);

            if v = 'breakpoint' then
            begin
              getcurrentpc;
              address_that_caused_breakpoint := currentpc;

              breakpointid := find_execute_breakpoint(currentpc);
              if breakpointid <> -1 then
              begin
                handleEvent := True;
                disable_breakpoint(breakpointid);
                add_step_action(sa_reactivate_breakpoint, breakpointid);
              end;
            end
            else
            if v = 'watchpoint' then
            begin
              v := PChar(stoppackethl['description']);
              i := (length(v) div 2) + 1;

              getmem(v2, i);
              i := HexToBin(PChar(v), v2, i);
              v2[i] := #0;
              v := v2;
              freemem(v2);
              sa := v.Split([' ']);
              if length(sa) >= 1 then
              begin
                address_that_caused_breakpoint := strtoint64(sa[0]);
                breakpointid := find_watchpoint_breakpoint(address_that_caused_breakpoint);
                if breakpointid <> -1 then
                begin
                  handleEvent := True;

                  if not watchpoints_trigger_after_execution then
                  begin
                    disable_breakpoint(breakpointid);
                    add_step_action(sa_reactivate_breakpoint, breakpointid);
                  end;
                end;
              end;
            end
            else
            if v = 'trace' then
            begin
              breakpointid := -1;
              address_that_caused_breakpoint := getcurrentpc;
              is_stepping := True;
              handleEvent := True;
            end;
          end;

          if handleEvent then
          begin
            lpDebugEvent.dwDebugEventCode := EXCEPTION_DEBUG_EVENT;
            lpDebugEvent.Exception.dwFirstChance := 1;
            lpDebugEvent.Exception.ExceptionRecord.ExceptionAddress := pointer(getcurrentpc);
            lpDebugEvent.Exception.ExceptionRecord.ExceptionCode := EXCEPTION_GDB_BREAKPOINT;
            lpDebugEvent.Exception.ExceptionRecord.ExceptionFlags := breakpointid;
            lpDebugEvent.Exception.ExceptionRecord.NumberParameters := 1;
            lpDebugEvent.Exception.ExceptionRecord.ExceptionInformation[0] :=
              address_that_caused_breakpoint;
            exit(True);
          end
          else
          begin
            sendPacket('c');
            exit(False);
          end;
        end;

        'W', 'X':
        begin
          lpDebugEvent.dwDebugEventCode := EXIT_PROCESS_DEBUG_EVENT;
          s2 := copy(stoppacket, 2);
          s2 := s2.Split([';'])[1];
          lpDebugEvent.ExitProcess.dwExitCode := Swap(StrToInt(copy(s2, 2)));
          exit(True);
        end;

        else
        begin
          OutputDebugString('Unhandled packet');
          sendPacket('c');
          exit(False);
        end;

      end;

      stopped := True;
    end
    else
    begin
      OutputDebugString('Stopped was true but no stoppacket set... Continuing');
      stopped := False;
      sendPacket('c');
      Result := False;
    end;

  finally
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.ContinueDebugEvent(dwProcessId: DWORD;
  dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
var
  c: string;
  s: string;
  tid: dword;
  i: integer;
  didstepalready: boolean;
  timeout: integer;
  ws: boolean;
begin
  obtain_lock;
  try
    didstepalready := False;
    if stopped then
    begin

      if length(next_step_actions) > 0 then
      begin
        c := 'vCont;s:' + current_tid.ToHexString(1);
        sendPacket(c);

        OutputDebugString('stepactionhandler: single stepping one time to do a step action');
        stoppacket := '';
        timeout := 0;
        repeat
          s := receive_packet(1000, True);
          Inc(timeout);
        until is_stop_packet(s) or (timeout > 5);

        if (timeout > 5) and (not is_stop_packet(s)) then
        begin
          outputdebugstring('stepactionhandler: Failure waiting for break after single step. Giving up');
          stoptarget(ws);
          sendPacket('c');
          exit(True);
        end;

        tid := get_thread_from_stop_packet(s);
        if tid <> current_tid then
        begin
          exit(True);
        end;
        didstepalready := True;

        for i := 0 to length(next_step_actions) - 1 do
        begin
          if next_step_actions[i].action = sa_reactivate_breakpoint then
            activate_breakpoint(next_step_actions[i].param);
        end;

        setlength(next_step_actions, 0);
      end;

      case dwContinueStatus of
        DBG_CONTINUE:
        begin
          c := 'c';
        end;

        DBG_EXCEPTION_NOT_HANDLED:
        begin
          c := 'c';
        end;

        DBG_CONTINUE_SINGLESTEP: if didstepalready then exit(True)
          else
          begin
            if canv_cont then
              c := 'vCont;s'
            else
              c := 's';
          end;
        DBG_CONTINUE_SINGLESTEP_UNHANDLED: if didstepalready then exit(True)
          else
          begin
            if canv_cont then
              c := 'vCont;S' + signal.ToHexString(2)
            else
              c := 'S' + signal.ToHexString(2);
          end;
      end;

      if c.StartsWith('vCont') then
      begin
        if dwThreadID <> $ffffffff then
        begin
          c := c + ':' + dwThreadID.ToHexString(1);
        end;
      end;

      sendPacket(c);
      stopped := False;
      stoppacket := '';
      Result := True;
    end
    else
      Result := False;

  finally
    clear_old_contexts;
    ReleaseLock;
  end;
end;

procedure tgdb_server_debugger_interface.clear_old_contexts;
var
  mi: TMapIterator;
  oldcontext: Pointer;
  k: dword;
begin
  mi := TMapIterator.Create(oldcontexts);
  mi.First;
  while not mi.EOM do
  begin
    mi.GetData(oldcontext);
    freemem(oldcontext);
    mi.Next;
  end;
  mi.Free;

  oldcontexts.Clear;
end;

function tgdb_server_debugger_interface.apply_register_changes(hThread: THandle;
  reglist: p_context_element_register_list; oldc, newc: pointer): boolean;
var
  i, j: integer;
  s, r: string;
  hexstring: pchar;
  hexstringsize: integer;
begin
  if reglist = nil then exit(False);
  hexstringsize := 2;
  getmem(hexstring, hexstringsize + 1);

  Result := True;
  for i := 0 to length(reglist^) - 1 do
  begin
    if reglist^[i].getValue(oldc) <> reglist^[i].getValue(newc) then
    begin
      if reglist^[i].size * 2 > hexstringsize then
      begin
        hexstringsize := reglist^[i].size * 2;
        ReAllocMem(hexstring, hexstringsize + 1);
      end;
      BinToHex(reglist^[i].getPointer(newc), hexstring, reglist^[i].size);
      hexstring[reglist^[i].size * 2] := #0;

      s := 'P' + reglist^[i].internalidentifier.ToHexString(1) + '=' + hexstring +
        ';thread:' + inttohex(hthread, 1);
      sendPacket(s);
      r := receive_packet;
      if r <> 'OK' then
        Result := False;
    end;

  end;
end;

function tgdb_server_debugger_interface.SetThreadContext(hThread: THandle;
  lpContext: pointer; is_frozen_thread: boolean = False): BOOL;
var
  r1, r2: boolean;
  oldc: pointer;
  d: dword;
begin
  Result := True;
  obtain_lock;
  break_if_needed;
  try
    d := hThread;
    if oldcontexts.GetData(d, oldc) then
    begin
      if gdbcontext_handler.is_different(lpContext, oldc) then
      begin

        r1 := apply_register_changes(hThread, gdbcontext_handler.get_general_purpose_registers,
          oldc, lpContext);
        r2 := apply_register_changes(hThread, gdbcontext_handler.get_floating_point_registers,
          oldc, lpContext);
        Result := r1 and r2;

        if Result then
          copymemory(oldc, lpContext, gdbcontext_handler.ContextSize);
      end;
    end;

  finally
    continue_after_manual_stop;
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.GetThreadContext(hThread: THandle;
  lpContext: pointer; is_frozen_thread: boolean = False): BOOL;
var
  r: string;

  i: integer;
  oldcontext: pbyte;
  d: dword;
  rl: p_context_element_register_list;
begin
  obtain_lock;
  break_if_needed;
  try
    if can_use_context_commands then
    begin
      sendPacket('g;thread:' + hThread.ToHexString);
      r := receive_packet;
    end
    else
    begin
      sendPacket('Hg' + hThread.ToHexString);
      r := receive_packet;

      if r <> 'OK' then
        OutputDebugString(PChar('GetThreadContext: Setting thread to ' +
          hThread.ToHexString + ' failed'));

      ZeroMemory(lpContext, gdbcontext_handler.ContextSize);
      rl := gdbcontext_handler.get_general_purpose_registers;
      for i := 0 to length(rl^) - 1 do
      begin
        sendPacket('p' + inttohex(rl^[i].internalidentifier, 2));
        r := receive_packet;
        if r <> '' then
          HexToBin(PChar(r), PChar(@rl^[i].context_offset), rl^[i].size);
      end;

      rl := gdbcontext_handler.get_floating_point_registers;
      for i := 0 to length(rl^) - 1 do
      begin
        sendPacket('p' + inttohex(rl^[i].internalidentifier, 2));
        r := receive_packet;
        if r <> '' then
          HexToBin(PChar(r), PChar(@rl^[i].context_offset), rl^[i].size);
      end;
    end;

  finally
    continue_after_manual_stop;
    ReleaseLock;
  end;

  r := StringReplace(r, 'x', '0', [rfReplaceAll]);
  i := HexToBin(PChar(r), PChar(lpcontext), gdbcontext_handler.ContextSize);

  if not oldcontexts.HasId(hthread) then
  begin
    getmem(oldcontext, gdbcontext_handler.ContextSize);
    copymemory(oldcontext, lpContext, gdbcontext_handler.ContextSize);
    d := hthread;
    oldcontexts.Add(d, oldcontext);
  end;

  Result := i = gdbcontext_handler.ContextSize;
end;

function tgdb_server_debugger_interface.allocateMemory(size: integer;
  protections: string): ptruint;
var
  r: string;
begin
  Result := 0;
  obtain_lock;
  break_if_needed;
  try
    sendPacket('_M' + size.ToHexString + ',' + protections);
    r := receive_packet;
    if (r <> '') and (r[1] <> 'E') then
    begin
      try
        Result := StrToInt64('$' + r);
      except
      end;
    end;
  finally
    continue_after_manual_stop;
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.deallocate_memory(address: ptruint): boolean;
var
  r: string;
begin
  Result := False;
  obtain_lock;
  break_if_needed;
  try
    sendpacket('_m' + address.ToHexString);
    r := receive_packet;
    Result := r = 'OK';
  finally
    continue_after_manual_stop;
    ReleaseLock;
  end;

end;

function tgdb_server_debugger_interface.saveState: boolean;
var
  tid: dword;
  r: string;
begin

  tid := get_thread_from_stop_packet(stoppacket);
  if not cannotuse_q_save_register_state then
  begin
    sendPacket('QSaveRegisterState;thread:' + tid.ToHexString);
    r := receive_packet;
    outputdebugstring('QSaveRegisterState returned ' + r);

    if (r <> '') and (r[1] <> 'E') then
    begin
      try
        saved_state_index := StrToInt(r);

        exit(True);
      except
        cannotuse_q_save_register_state := True;
      end;
    end;
  end;

  if savedState <> nil then
    freememandnil(savedState);

  getmem(savedState, gdbcontext_handler.ContextSize);
  Result := GetThreadContext(tid, savedstate);

end;

function tgdb_server_debugger_interface.restoreState: boolean;
var
  tid: dword;
begin
  tid := get_thread_from_stop_packet(stoppacket);
  if not cannotuse_q_save_register_state then
  begin
    sendpacket('QRestoreRegisterState:' + saved_state_index.ToString + ';thread:' + tid.ToHexString);
    exit(receive_packet = 'OK');
  end;

  if savedstate <> nil then
    Result := SetThreadContext(tid, savedstate);
end;

function tgdb_server_debugger_interface.can_use_ipt: boolean;
begin
  Result := False;

end;

function tgdb_server_debugger_interface.get_current_programcounter: ptruint;
var
  s: array of byte;
  thread: dword;
  r: string;
begin
  if not stopped then raise Exception.Create('ProgramCounter read while not suspended');
  obtain_lock;
  try
    setlength(s, gdbcontext_handler.instruction_pointer_register^.size);

    thread := get_thread_from_stop_packet(stoppacket);

    sendpacket('p' + inttohex(gdbcontext_handler.instruction_pointer_register^.internalidentifier, 1) +
      ';thread:' + thread.tohexstring);
    r := receive_packet;
    if r <> '' then
      HexToBin(PChar(r), @s[0], gdbcontext_handler.instruction_pointer_register^.size);

    Result := 0;
    copymemory(@Result, @s[0], min(sizeof(ptruint),
      gdbcontext_handler.instruction_pointer_register^.size));

  finally
    ReleaseLock;
  end;
end;

procedure tgdb_server_debugger_interface.set_current_programcounter(newpc: ptruint);
var
  s: string;
  thread: dword;
  r: string;
  buf: array of byte;
begin
  if not stopped then raise Exception.Create('ProgramCounter write while not suspended');
  obtain_lock;
  try

    setlength(buf, gdbcontext_handler.instruction_pointer_register^.size);
    zeromemory(@buf[0], gdbcontext_handler.instruction_pointer_register^.size);

    copymemory(@buf[0], @newpc, min(sizeof(newpc),
      gdbcontext_handler.instruction_pointer_register^.size));

    setlength(s, gdbcontext_handler.instruction_pointer_register^.size * 2);

    BinToHex(@buf[0], @s[1], gdbcontext_handler.instruction_pointer_register^.size);

    thread := get_thread_from_stop_packet(stoppacket);
    sendpacket('P' + inttohex(gdbcontext_handler.instruction_pointer_register^.internalidentifier, 1) +
      '=' + s + ';thread:' + thread.tohexstring);
    r := receive_packet;
    if r <> 'OK' then
      raise Exception.Create('Failure setting programcounter');

  finally
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.DebugActiveProcess(dwProcessId: DWORD): WINBOOL;
type
  t_reg_list = (rl_unkown, rl_gpr, rl_floats);
var
  i, j: integer;
  r, t: string;
  d: TXMLDocument;
  ss: tstringstream;

  target: string;
  position: integer;
  blocksize: integer;
  reading: boolean;
  target_xml: string;

  key, Value: string;
  reginfo: TStringArray;
  reg: p_context_element_register;
  regnr: integer;
  v: integer;

  addToList: t_reg_list;
  formatguess: t_reg_list;
  n: TDOMElement;
  nreg: TDOMElement;
  was_stopped: boolean;
  nextoffset: dword;
begin
  {$ifndef STANDALONEDEBUG}
  if (processhandler.processid = 0) or (processhandler.processid <> dwProcessId) then
  begin
    debugger_attach_status := 'DebugActiveProcess: Opening process';
    processhandler.processid := dwProcessID;
    Open_Process;
    symhandler.kernelsymbols := True;
    symhandler.reinitialize;
  end;
  {$endif}

  obtain_lock;
  try
    stopped := False;
    pid := dwProcessId;

    sendPacket('vAttach;' + dwProcessId.ToHexString);
    r := receive_packet(2000, True);
    if (r <> '') and (r[1] = 'E') then exit(False);

    if r = 'OK' then
      exit(True);

    if r = '' then
    begin
      sendPacket('?');
      r := receive_packet(2000, True);
      if (r = '') or (r[1] = 'E') then
      begin
        if not stoptarget(was_stopped) then exit(False);

      end;
    end;

    position := 0;
    blocksize := 0;
    if maxpacketsize <> 0 then
      blocksize := maxpacketsize - 1
    else
      blocksize := 256;

    reading := True;
    target_xml := '';

    while reading do
    begin
      sendPacket('qXfer:features:read:target.xml:' + position.ToHexString + ',' + inttohex(blocksize));
      r := receive_packet(2000);
      if r = '' then break;

      t := copy(r, 2);

      case r[1] of
        'm': target_xml := target_xml + t;
        'l':
        begin
          target_xml := target_xml + t;
          break;
        end;
        else
          break;
      end;

      Inc(position, length(t));
    end;

    nextoffset := 0;

    if target_xml <> '' then
    begin
      try
        ss := tstringstream.Create(target_xml);
        {$ifdef CPUFEATURESDEBUG}
        ss.SaveToFile('d:\cpufeatures-orig.xml');
{$endif}
        ReadXMLFile(d, ss);
        ss.Free;

        n := TDOMElement(d.findnode('target'));
        if n <> nil then
          n := TDOMElement(n.FindNode('feature'));

        if n <> nil then
        begin
          if gdbcontext_handler = nil then
            gdbcontext_handler := tgdb_server_context_handler.Create;

          for regnr := 0 to n.ChildNodes.Count - 1 do
          begin
            nreg := TDOMElement(n.ChildNodes[regnr]);
            if nreg <> nil then
            begin
              if nreg.TagName = 'reg' then
              begin
                addToList := rl_unkown;
                formatguess := rl_unkown;
                getmem(reg, sizeof(t_context_element_register));
                ZeroMemory(reg, sizeof(t_context_element_register));

                reg^.Name := nreg.GetAttribute('name');

                Value := nreg.GetAttribute('bitsize');
                reg^.size := StrToInt(Value) div 8;

                Value := nreg.GetAttribute('offset');
                if Value = '' then
                begin
                  can_use_context_commands := False;
                  reg^.context_offset := nextoffset;
                  nextoffset := nextoffset + reg^.size;
                end
                else
                  reg^.context_offset := StrToInt(Value);

                Value := nreg.GetAttribute('regnum');
                if Value <> '' then
                  reg^.internalidentifier := StrToInt(Value);

                Value := nreg.GetAttribute('group');

                if (Value = 'General Purpose Registers') or (Value = 'general') then
                  addToList := rl_gpr
                else if Value = 'Floating Point Registers' then
                  addToList := rl_floats
                else
                begin
                  asm
                    NOP
                  end;
                end;

                Value := nreg.GetAttribute('format');
                if (Value = 'float') or Value.StartsWith('vector-') then
                  formatguess := rl_floats
                else
                  formatguess := rl_gpr;

                Value := nreg.GetAttribute('generic');
                if Value = 'pc' then gdbcontext_handler.set_instruction_pointer_register(reg)
                else
                if Value = 'sp' then gdbcontext_handler.set_stack_pointer_register(reg)
                else
                if Value = 'fp' then gdbcontext_handler.set_frame_pointer_register(reg);

                if addToList = rl_unkown then
                  addToList := formatguess;

                case addToList of
                  rl_gpr: gdbcontext_handler.add_general_purpose_register(reg);
                  rl_floats: gdbcontext_handler.add_main_fpu_register(reg);
                end;

              end;
            end;
          end;
        end;

        {$ifdef CPUFEATURESDEBUG}
        WriteXMLFile(d,'d:\cpufeatures.xml');
{$endif}

        d.Free;
      except
      end;
    end;

    if gdbcontext_handler = nil then
    begin
      gdbcontext_handler := tgdb_server_context_handler.Create;

      for regnr := 0 to 255 do
      begin
        addToList := rl_unkown;
        formatguess := rl_unkown;

        sendPacket('qRegisterInfo' + inttohex(regnr, 2));
        r := receive_packet(2000);
        if (r = '') or (r[1] = 'E') then break;

        getmem(reg, sizeof(t_context_element_register));
        ZeroMemory(reg, sizeof(t_context_element_register));

        reg^.internalidentifier := regnr;

        reginfo := r.Split([';']);
        for i := 0 to length(reginfo) - 1 do
        begin

          j := pos(':', reginfo[i]);
          if j <> 0 then
          begin
            key := copy(reginfo[i], 1, j - 1);
            Value := copy(reginfo[i], j + 1);

            case key of
              'name':
              begin
                reg^.Name := Value;
              end;

              'offset':
              begin
                v := StrToInt(Value);
                reg^.context_offset := v;
              end;

              'bitsize':
              begin
                v := StrToInt(Value);
                begin
                  reg^.entrytype := 0;
                  reg^.size := v div 8;

                end;

              end;

              'set':
              begin
                if Value = 'General Purpose Registers' then
                  addToList := rl_gpr
                else if Value = 'Floating Point Registers' then
                  addToList := rl_floats
                else
                begin
                  asm
                    NOP
                  end;
                end;
              end;

              'format':
              begin
                if (Value = 'float') or Value.StartsWith('vector-') then
                  formatguess := rl_floats
                else
                  formatguess := rl_gpr;
              end;

              'generic':
              begin
                if Value = 'pc' then
                begin
                  gdbcontext_handler.set_instruction_pointer_register(reg);
                end;
                if Value = 'sp' then gdbcontext_handler.set_stack_pointer_register(reg);

                if Value = 'fp' then gdbcontext_handler.set_frame_pointer_register(reg);
              end;
            end;

          end;
        end;

        if addToList = rl_unkown then
          addToList := formatguess;

        case addToList of
          rl_gpr: gdbcontext_handler.add_general_purpose_register(reg);
          rl_floats: gdbcontext_handler.add_main_fpu_register(reg);
        end;
      end;

    end;

    if gdbcontext_handler <> nil then
    begin
      if gdbcontext_handler.instruction_pointer_register = nil then
      begin
        for i := 0 to length(gdbcontext_handler._general) - 1 do
        begin
          if (gdbcontext_handler._general[i]^.Name = 'rip') or
            (gdbcontext_handler._general[i]^.Name = 'eip') or
            (gdbcontext_handler._general[i]^.Name = 'ip') then
          begin
            gdbcontext_handler.set_instruction_pointer_register(gdbcontext_handler._general[i]);
            break;
          end;
        end;

        if gdbcontext_handler.instruction_pointer_register = nil then
          raise Exception.Create('No instruction pointer register found');
      end;

      if gdbcontext_handler.stack_pointer_register = nil then
      begin
        for i := 0 to length(gdbcontext_handler._general) - 1 do
        begin
          if (gdbcontext_handler._general[i]^.Name = 'rsp') or
            (gdbcontext_handler._general[i]^.Name = 'esp') or
            (gdbcontext_handler._general[i]^.Name = 'sp') then
          begin
            gdbcontext_handler.set_stack_pointer_register(gdbcontext_handler._general[i]);
            break;
          end;
        end;
        if gdbcontext_handler.stack_pointer_register = nil then
          raise Exception.Create('No stack register found');
      end;

      if gdbcontext_handler.frame_pointer_register = nil then
      begin
        for i := 0 to length(gdbcontext_handler._general) - 1 do
        begin
          if (gdbcontext_handler._general[i]^.Name = 'rbp') or
            (gdbcontext_handler._general[i]^.Name = 'ebp') or
            (gdbcontext_handler._general[i]^.Name = 'bp') then
          begin
            gdbcontext_handler.set_frame_pointer_register(gdbcontext_handler._general[i]);
            break;
          end;
        end;

        if gdbcontext_handler.frame_pointer_register = nil then
          raise Exception.Create('No framepointer register found');
      end;

      gdbcontext_handler.finalize_lists;

      getmem(context, gdbcontext_handler.ContextSize);
    end;

    has_to_break_first := True;

    {$ifndef STANDALONEDEBUG}
    if lowercase(gdbcontext_handler.instruction_pointer_register^.Name).EndsWith('ip') then
      processhandler.system_architecture := arch_x86
    else
      processhandler.system_architecture := arch_arm;
    {$endif}

    exit(True);
  finally
    ReleaseLock;
  end;
end;

function tgdb_server_debugger_interface.DebugActiveProcessStop(dwProcessID: DWORD): WINBOOL;
var
  s: string;
  was_stopped: boolean;
begin
  OutputDebugString('TGDBServerDebuggerInterface.DebugActiveProcessStop');

  obtain_lock;
  OutputDebugString('got lock');

  stoptarget(was_stopped);

  OutputDebugString('stopped target. Sending ''D''');
  sendPacket('D');

  ReleaseLock;
  OutputDebugString('released lock');
  {$ifdef windows}
  closehandle(socket);
{$else}
  fpclose(socket);
  {$endif}

  if gdbserver_executor <> nil then
  begin
    OutputDebugString('terminating gdbserverExecutor');
    gdbserver_executor.Terminate;
  end;

end;

procedure tgdb_server_debugger_interface.add_to_no_break_list(threadid: integer);
begin

end;

procedure tgdb_server_debugger_interface.remove_from_no_break_list(threadid: integer);
begin

end;

{$ifndef STANDALONEDEBUG}
var
  rpm_page_map: t_page_map;
  rpm_page_map_mrew: TMultiReadExclusiveWriteSynchronizer;

procedure _clear_rpm_cache_page(baseaddress: qword);
var
  pageinfo: PPageInfo;
begin
  if rpm_page_map <> nil then
  begin
    rpm_page_map_mrew.Beginwrite;
    rpm_page_map.Remove(baseaddress shr 12);
    rpm_page_map_mrew.Endwrite;
  end;
end;

function GDB_ReadProcessMemory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer;
  nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;
var
  s: integer;
  pageinfo: PPageInfo;
  p: ptruint;
  stopp: ptruint;
  Data: pbyte;
  op: string;
  str: string;
begin
  Result := False;
  p := ptruint(lpBaseAddress);
  stopp := ptruint(lpBaseAddress) + nsize;
  lpNumberOfBytesRead := 0;

  while p < stopp do
  begin
    rpm_page_map_mrew.Beginread;
    pageinfo := rpm_page_map.GetPageInfo(p shr 12);
    rpm_page_map_mrew.Endread;

    if pageinfo = nil then
    begin
      rpm_page_map_mrew.Beginwrite;
      pageinfo := rpm_page_map.GetPageInfo(p shr 12);

      if pageinfo = nil then
      begin
        getmem(Data, 4096);
        tgdb_server_debugger_interface(current_debugger_interface).readBytes(
          ptruint(p and qword($fffffffffffff000)), Data, 4096, s);
        if s = 4096 then
        begin
          pageinfo := rpm_page_map.Add(p shr 12, Data);
        end
        else
        begin
          freemem(Data);
          Data := nil;
          pageinfo := rpm_page_map.Add(p shr 12, nil);
        end;
      end;
      rpm_page_map_mrew.Endwrite;
    end;

    if pageinfo = nil then
    begin
      exit(lpNumberOfBytesRead <> 0);
    end;

    if pageinfo^.Data = nil then
    begin
      exit(lpNumberOfBytesRead <> 0);
    end;

    if (stopp and qword($fffffffffffff000)) = (p and qword($fffffffffffff000)) then
    begin
      s := stopp - p;
    end
    else
    begin
      s := $1000 - (p and $fff);
    end;

    Data := pbyte(pageinfo^.Data);
    copymemory(lpbuffer, @Data[p and $fff], s);

    Inc(lpbuffer, s);
    Inc(lpNumberOfBytesRead, s);

    p := (p + 4096) and qword($fffffffffffff000);
  end;

  Result := lpNumberOfBytesRead > 0;
end;

function GDB_WriteProcessMemory(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;
var
  i, last: ptruint;
begin
  Result := tgdb_server_debugger_interface(current_debugger_interface).writeBytes(
    ptruint(lpBaseAddress), lpBuffer, nsize);

  i := ptruint(lpBaseAddress);
  last := i + nsize;

  while i < last do
  begin
    _clear_rpm_cache_page(i);
    Inc(i, 4096);
  end;
end;
{$endif}

procedure tgdb_server_debugger_interface.clear_rpm_cache;
begin
  {$ifndef STANDALONEDEBUG}
  if rpm_page_map <> nil then
  begin
    rpm_page_map_mrew.Beginwrite;
    rpm_page_map.Free;
    rpm_page_map := t_page_map.Create;
    rpm_page_map_mrew.Endwrite;
  end;
  {$endif}
end;

procedure tgdb_server_debugger_interface.clear_rpm_cache_page(baseaddress: qword);
begin
  {$ifndef STANDALONEDEBUG}
  _clear_rpm_cache_page(baseaddress);
  {$endif}
end;

procedure tgdb_server_debugger_interface.on_api_pointer_change(Sender: TObject);
begin
  {$ifndef STANDALONEDEBUG}
  if rpm_page_map = nil then
  begin
    rpm_page_map := t_page_map.Create;
    rpm_page_map_mrew := TMultiReadExclusiveWriteSynchronizer.Create;
  end;

  if GDBReadProcessMemory then read_process_memory_actual :=
      t_read_process_memory(@GDB_ReadProcessMemory)
  else
    read_process_memory_actual := t_read_process_memory(default_rpm);
  if GDBWriteProcessMemory then write_process_memory_actual :=
      t_write_process_memory(@GDB_WriteProcessMemory)
  else
    write_process_memory_actual := t_write_process_memory(default_wpm);
  {$endif}
end;

destructor tgdb_server_debugger_interface.Destroy;
var
  i: integer;
begin
  if gdbserver_executor <> nil then
  begin
    gdbserver_executor.Terminate;
    gdbserver_executor.WaitFor;
    gdbserver_executor.Free;
    gdbserver_executor := nil;
  end;

  if lock <> nil then
    lock.Free;

  if breakpoints <> nil then
  begin
    for i := 0 to breakpoints.Count - 1 do
      freemem(pgdb_breakpoint(breakpoints[i]));

    breakpoints.Free;
  end;

  if context <> nil then
    FreeAndNil(context);
end;

function tgdb_server_debugger_interface.isConnected: boolean;
begin
  Result := socket <> INVALID_SOCKET;
end;

procedure tgdb_server_debugger_interface.connect(ip: string; _port: word);
var
  r: string;
  hr: THostResolver;
  sa: sockaddr;
  b: BOOL;
  i, j: integer;

  hostinfo: TStringArray;
  continue_options: TStringArray;
  starttime: qword;
  connectresult: integer;
begin
  can_use_context_commands := True;

  obtain_lock;
  try
    socket := cint(INVALID_SOCKET);
    host := StrToNetAddr(ip);

    if host.s_bytes[4] = 0 then
    begin
      hr := THostResolver.Create(nil);
      try
        if hr.NameLookup(ip) then
          host := hr.NetHostAddress
        else
          raise Exception.Create(ip + ' in not found');

      finally
        hr.Free;
      end;
    end;

    port := ShortHostToNet(_port);

    starttime := gettickcount64;

    connectresult := -1;
    while (connectresult <> 0) do
    begin
      socket := FPSocket(AF_INET, SOCK_STREAM, 0);
      if (socket = cint(INVALID_SOCKET)) then
        raise Exception.Create('Socket creation failed. Check permissions');

      ZeroMemory(@sa, sizeof(sa));
      sa.sin_family := AF_INET;
      sa.sin_port := port;
      sa.sin_addr.s_addr := host.s_addr;
      B := True;
      fpsetsockopt(socket, IPPROTO_TCP, TCP_NODELAY, @B, sizeof(B));
      connectresult := fpconnect(socket, @sa, sizeof(sa));

      if (connectresult = 0) or (gettickcount64 > starttime + 10000) then break;

      {$ifdef windows}
      closehandle(socket);
{$else}
      FpClose(socket);
      {$endif}
      socket := INVALID_SOCKET;
      sleep(10);
    end;

    if connectresult = 0 then
    begin
      usesAck := True;
      b := True;
      fpsetsockopt(socket, IPPROTO_TCP, TCP_NODELAY, @B, sizeof(B));
      sendPacket('QStartNoAckMode');
      r := receive_packet;
      if r = 'OK' then
        UsesAck := False;

      sendPacket('qSupported:xmlRegisters=i386,arm;multiprocess+');
      r := receive_packet;

      maxpacketsize := 512;
      if length(r) > 0 then
      begin
        features := r.Split([';']);

        for i := 0 to length(features) - 1 do
        begin
          if features[i].StartsWith('PacketSize=') then
          begin
            r := copy(features[i], 12);
            if r.EndsWith('000') then
            begin
              try
                maxpacketsize := StrToInt('$' + r);
                packetsizeinhex := True;
              finally
              end;
            end
            else
            begin
              try
                maxpacketsize := StrToInt(r);
              except
              end;
            end;

            break;
          end;
        end;
      end;

      sendPacket('qHostInfo');
      r := receive_packet;

      pointersize := 8;
      pagesize := 4096;
      if length(r) > 0 then
      begin
        hostinfo := r.split([';']);
        for i := 0 to length(hostinfo) - 1 do
        begin
          if hostinfo[i].StartsWith('ptrsize:') then
          begin
            r := copy(hostinfo[i], 9);
            try
              pointersize := StrToInt(r);
            except
            end;
          end;

          if hostinfo[i].StartsWith('watchpoint_exceptions_received:') then
          begin
            r := copy(hostinfo[i], 32);
            fwatchpoints_trigger_after_execution := r <> 'before';
          end;

          if hostinfo[i].StartsWith('endian:') then
          begin
            r := copy(hostinfo[i], 8);
            bigEndian := r = 'big';
          end;

          if hostinfo[i].StartsWith('vm-page-size:') then
          begin
            r := copy(hostinfo[i], 14);
            pagesize := StrToInt(r);
          end;
        end;
      end;

      sendPacket('vCont?');
      r := receive_packet;
      if r.StartsWith('vCont') then canv_cont := True;

      if canv_cont then
      begin
        continue_options := r.split(';');

        for i := 1 to length(continue_options) - 1 do
        begin
          case continue_options[i][1] of
            'c': canContinue := True;
            'C': can_continue_with_sig := True;
            's': can_step := True;
            'S': can_step_with_sig := True;
            't': canStop := True;
            'r': can_step_range := True;
          end;
        end;
      end;

      sendPacket('QNonStop:0');
      r := receive_packet;
      if r = 'OK' then supportsnonstop := True;

      sendPacket('QSetDetachOnError:1');
      r := receive_packet;
      if r <> 'OK' then
        OutputDebugString('QSetDetachOnError not supported');

      sendPacket('QThreadSuffixSupported');
      r := receive_packet;
      if r = 'OK' then
        thread_suffix_supported := True;

      sendPacket('QThreadEvents:1');
      r := receive_packet;
      if r <> 'OK' then
      begin

        OutputDebugString('QThreadEvents not supported');
        sendPacket('QListThreadsInStopReply:1');
        r := receive_packet;
        if r = 'OK' then
          thread_list_when_stopped := True
        else
        begin
          sendPacket('QListThreadsInStopReply');
          r := receive_packet;
          if r = 'OK' then
            thread_list_when_stopped := True;
        end;

      end
      else
        thread_events := True;

    end
    else
      raise Exception.Create('Failure to connect');

  finally
    ReleaseLock;
  end;
end;

constructor tgdb_server_debugger_interface.connect_to_existing_server(ip: string; _port: word);
begin
  inherited Create;
  oldcontexts := TMap.Create(itu4, sizeof(pointer));
  f_debugger_capabilities := f_debugger_capabilities - [dbc_can_use_int1_based_breakpoints];
  f_debugger_capabilities := f_debugger_capabilities +
    [dbc_deals_with_breakpoints_internally, dbc_software_breakpoint];

  lock := TCriticalSection.Create;
  breakpoints := TList.Create;

  connect(ip, _port);
end;

constructor tgdb_server_debugger_interface.create_and_connect(_gdbserverlaunchcommand: string;
  ip: string; _port: word);
begin
  inherited Create;
  oldcontexts := TMap.Create(itu4, sizeof(pointer));
  f_debugger_capabilities := f_debugger_capabilities - [dbc_can_use_int1_based_breakpoints];
  f_debugger_capabilities := f_debugger_capabilities +
    [dbc_deals_with_breakpoints_internally, dbc_software_breakpoint];

  breakpoints := TList.Create;
  lock := TCriticalSection.Create;

  gdbserverlaunchcommand := _gdbserverlaunchcommand;
  gdbserver_executor := t_gdbserver_executor.Create(True);
  gdbserver_executor.command := gdbserverlaunchcommand;
  gdbserver_executor.Start;
  sleep(10);
  try
    connect(ip, _port);
  except
    if gdbserver_executor.Finished then
    begin
      raise Exception.Create(gdbserver_executor.errormessage);
    end
    else
      raise;
  end;

end;

end.
