unit anormalusermodedebuggerinterface;

{$MODE Delphi}

interface

{$ifdef windows}

uses
  Classes, SysUtils, Windows, Generics.Collections, SyncObjs,
  DebuggerInterface, NewKernelHandler;

type

  t_stealth_hit = record
    rip: UInt64;
    ctx: TContext;
  end;
  t_stealth_hit_array = array of t_stealth_hit;

const
  ANORMAL_STATUS_BREAKPOINT     = DWORD($80000003);
  ANORMAL_STATUS_SINGLE_STEP    = DWORD($80000004);
  ANORMAL_STATUS_INVALID_HANDLE = DWORD($C0000008);

  ANORMAL_TRAP_FLAG             = DWORD($100);
  ANORMAL_INT3_BYTE             = Byte($CC);

function DebugSetProcessKillOnExit(KillOnExit: BOOL): BOOL; stdcall;
  external 'kernel32.dll' name 'DebugSetProcessKillOnExit';

function WinDebugActiveProcessStop(dwProcessId: DWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'DebugActiveProcessStop';
function DebugBreakProcess(Process: THandle): BOOL; stdcall;
  external 'kernel32.dll' name 'DebugBreakProcess';

type
  t_anormal_usermode_debugger_interface = class(t_debugger_interface)
  private
    f_process_handle: THandle;
    f_process_id: DWORD;
    f_image_base: UInt64;
    f_current_tid: DWORD;

    f_initial_bp_seen: Boolean;

    f_pending_bp_address: UInt64;

    f_tf_reinsert: TDictionary<DWORD, UInt64>;

    f_sw_bps: TDictionary<UInt64, Byte>;

    f_hide_debugger: Boolean;

    f_stealth_mode: Boolean;

    f_last_poll_log: DWORD;

    f_synth_done: Boolean;
    f_synth_tids: array of DWORD;
    f_synth_index: Integer;

    f_watch_list: array of UInt64;
    f_watch_thread: TThread;
    f_watch_stop: Boolean;

    f_stealth_dialog: TObject;

    f_stealth_hits: t_stealth_hit_array;
    f_stealth_hits_count: Integer;
    f_stealth_hits_cs: TCriticalSection;

    f_hook_shim:       UInt64;
    f_hook_ntqip:      UInt64;
    f_hook_original:   array[0..13] of Byte;

    function write_byte(address: UInt64; value: Byte): Boolean;
    function read_byte(address: UInt64; out value: Byte): Boolean;
    function read_ptr(address: UInt64; out value: UInt64): Boolean;
    procedure restore_all_int3s;
    procedure close_event_handles(const ev: TDebugEvent);
    procedure reset_state;

    function hide_from_target: Boolean;

    function install_ntdll_hook: Boolean;
    procedure uninstall_ntdll_hook;

    procedure kill_dbg_ui_remote_breakin_thread;

    function poll_hw_breakpoints(var lpDebugEvent: TDebugEvent): Boolean;

    function synthesize_initial_events(var lpDebugEvent: TDebugEvent): Boolean;

    procedure load_stealth_watch_list;

    procedure start_stealth_watch;
    procedure stop_stealth_watch;

    procedure sync_add_stealth_hit;
  public
    constructor Create;
    destructor Destroy; override;

    function DebugActiveProcess(dwProcessId: DWORD): BOOL; override;
    function DebugActiveProcessStop(dwProcessID: DWORD): BOOL; override;
    function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL; override;
    function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL; override;
    function GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean = False): BOOL; override;
    function SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean = False): BOOL; override;
    function needs_to_attach: boolean; override;

    function arm_int3(address: UInt64; originalByte: Byte): Boolean;
    function disarm_int3(address: UInt64): Boolean;
    function break_process: Boolean;
    function terminate_target: Boolean;

    procedure stealth_find_what_writes(address: UInt64; dialog: TObject);

    procedure unbind_stealth_dialog(dialog: TObject);

    property stealth_mode: Boolean read f_stealth_mode;

    property hide_debugger_from_target: Boolean read f_hide_debugger write f_hide_debugger;

    property processHandle: THandle read f_process_handle;
    property processId: DWORD read f_process_id;
    property imageBase: UInt64 read f_image_base;
    property current_tid: DWORD read f_current_tid;
  end;

function create_anormal_debugger: t_debugger_interface;

var
  anormal_hide_debugger: Boolean = True;

  anormal_stealth_mode: Boolean = False;

var
  anormal_show_ntdll_noise: Boolean = False;

{$endif}

implementation

uses
  LazLoggerBase, Registry, FoundCodeUnit;

{$ifdef windows}

type
  t_an_thread_entry32 = record
    dwSize:             DWORD;
    cntUsage:           DWORD;
    th32ThreadID:       DWORD;
    th32OwnerProcessID: DWORD;
    tpBasePri:          LONG;
    tpDeltaPri:         LONG;
    dwFlags:            DWORD;
  end;

const
  AN_TH32CS_SNAPTHREAD = DWORD($00000004);
  AN_TH32CS_SNAPMODULE = DWORD($00000008);
  AN_INVALID_HANDLE    = THandle(-1);

type

  t_an_module_entry32w = record
    dwSize:         DWORD;
    th32ModuleID:   DWORD;
    th32ProcessID:  DWORD;
    GlblcntUsage:   DWORD;
    ProccntUsage:   DWORD;
    modBaseAddr:    PByte;
    modBaseSize:    DWORD;
    hModule:        HMODULE;
    szModule:       array[0..255] of WideChar;
    szExePath:      array[0..259] of WideChar;
  end;

function AnCreateToolhelp32Snapshot(dwFlags: DWORD; th32ProcessID: DWORD): THandle; stdcall;
  external 'kernel32.dll' name 'CreateToolhelp32Snapshot';
function AnThread32First(hSnapshot: THandle; var lpte: t_an_thread_entry32): BOOL; stdcall;
  external 'kernel32.dll' name 'Thread32First';
function AnThread32Next(hSnapshot: THandle; var lpte: t_an_thread_entry32): BOOL; stdcall;
  external 'kernel32.dll' name 'Thread32Next';
function AnModule32FirstW(hSnapshot: THandle; var lpme: t_an_module_entry32w): BOOL; stdcall;
  external 'kernel32.dll' name 'Module32FirstW';
function AnModule32NextW(hSnapshot: THandle; var lpme: t_an_module_entry32w): BOOL; stdcall;
  external 'kernel32.dll' name 'Module32NextW';

procedure get_ntdll_range(pid: DWORD; out lo_addr, hi_addr: UInt64);
var
  snap: THandle;
  me: t_an_module_entry32w;
  nm: WideString;
begin
  lo_addr := 0; hi_addr := 0;
  snap := AnCreateToolhelp32Snapshot(AN_TH32CS_SNAPMODULE, pid);
  if snap = AN_INVALID_HANDLE then Exit;
  try
    FillChar(me, SizeOf(me), 0);
    me.dwSize := SizeOf(me);
    if AnModule32FirstW(snap, me) then
    repeat
      nm := WideString(PWideChar(@me.szModule[0]));
      if (LowerCase(string(nm)) = 'ntdll.dll') then
      begin
        lo_addr := UInt64(PtrUInt(me.modBaseAddr));
        hi_addr := lo_addr + me.modBaseSize;
        Break;
      end;
      me.dwSize := SizeOf(me);
    until not AnModule32NextW(snap, me);
  finally
    CloseHandle(snap);
  end;
end;

type
  t_anormal_pbi = record
    ExitStatus:                   LONG;
    PebBaseAddress:               Pointer;
    AffinityMask:                 ULONG_PTR;
    BasePriority:                 LONG;
    UniqueProcessId:              ULONG_PTR;
    inherited_from_unique_process_id: ULONG_PTR;
  end;

const
  AN_PBI_CLASS                 = 0;
  AN_PROCESS_WOW64_INFORMATION = $1A;

  AN_NT_HEAP_SIGNATURE         = DWORD($EEFFEEFF);

{$ifdef CPU64}
  an_peb_being_debugged_off     = $02;
  an_peb_process_heap_off       = $30;
  an_peb_nt_global_flag_off      = $BC;
  AN_HEAP_Flags_Off            = $70;
  an_heap_force_flags_off       = $74;
  an_heap_segment_sig_off       = $10;
{$else}
  an_peb_being_debugged_off     = $02;
  an_peb_process_heap_off       = $18;
  an_peb_nt_global_flag_off      = $68;
  AN_HEAP_Flags_Off            = $40;
  an_heap_force_flags_off       = $44;
  an_heap_segment_sig_off       = $08;
{$endif}

  an_peb32_being_debugged_off   = $02;
  an_peb32_nt_global_flag_off    = $68;
  an_peb32_process_heap_off     = $18;
  AN_HEAP32_Flags_Off          = $40;
  an_heap32_force_flags_off     = $44;
  an_heap32_segment_sig_off     = $08;

function AnNtQueryInformationProcess(ProcessHandle: THandle;
  ProcessInformationClass: ULONG; ProcessInformation: Pointer;
  ProcessInformationLength: ULONG; ReturnLength: PULONG): LONG; stdcall;
  external 'ntdll.dll' name 'NtQueryInformationProcess';

function AnNtQueryInformationThread(ThreadHandle: THandle;
  ThreadInformationClass: ULONG; ThreadInformation: Pointer;
  ThreadInformationLength: ULONG; ReturnLength: PULONG): LONG; stdcall;
  external 'ntdll.dll' name 'NtQueryInformationThread';

const
  AN_THREAD_WIN32_START_ADDRESS = 9;

function AnNtSuspendProcess(ProcessHandle: THandle): LONG; stdcall;
  external 'ntdll.dll' name 'NtSuspendProcess';

function AnNtResumeProcess(ProcessHandle: THandle): LONG; stdcall;
  external 'ntdll.dll' name 'NtResumeProcess';

constructor t_anormal_usermode_debugger_interface.Create;
var
  read_reg_stealth, reg_override: Boolean;
  hKey: THandle;
  valType, valData, dataSize: DWORD;
begin
  inherited Create;
  name := 'Anormal Usermode Debugger';

  f_debugger_capabilities := f_debugger_capabilities + [dbc_software_breakpoint, dbc_hardware_breakpoint];
  fmax_instruction_breakpoint_count := 4;
  fmax_watchpoint_breakpoint_count := 4;
  fmax_shared_breakpoint_count := 4;
  f_sw_bps := TDictionary<UInt64, Byte>.Create;
  f_tf_reinsert := TDictionary<DWORD, UInt64>.Create;
  f_hide_debugger := anormal_hide_debugger;
  f_hook_shim := 0;
  f_hook_ntqip := 0;
  f_stealth_hits_cs := TCriticalSection.Create;
  f_stealth_hits_count := 0;
  SetLength(f_stealth_hits, 0);

  f_stealth_mode := anormal_stealth_mode;
  DebugLn('[anormal] ctor: start, default stealth=' + BoolToStr(f_stealth_mode, True));

  read_reg_stealth := False;
  reg_override   := False;
  hKey := 0;
  if RegOpenKeyExW(HKEY_CURRENT_USER, PWideChar(WideString('Software\Debloat Engine')),
       0, KEY_QUERY_VALUE, @hKey) = ERROR_SUCCESS then
  begin
    valType := 0;
    valData := 0;
    dataSize := SizeOf(valData);
    if (RegQueryValueExW(hKey, PWideChar(WideString('Use Anormal Stealth Mode')), nil,
         @valType, @valData, @dataSize) = ERROR_SUCCESS) then
    begin
      read_reg_stealth := valData <> 0;
      reg_override := True;
    end;
    RegCloseKey(hKey);
  end;

  if reg_override then
    f_stealth_mode := read_reg_stealth
  else
    f_stealth_mode := True;
  DebugLn('[anormal] ctor: final stealth=' + BoolToStr(f_stealth_mode, True));
  if f_stealth_mode then
    name := 'Anormal Usermode Debugger (stealth: no debug port)';

  reset_state;
end;

destructor t_anormal_usermode_debugger_interface.Destroy;
begin

  restore_all_int3s;
  stop_stealth_watch;
  f_stealth_dialog := nil;
  if f_process_handle <> 0 then
  begin
    CloseHandle(f_process_handle);
    f_process_handle := 0;
  end;
  if f_sw_bps <> nil then
    FreeAndNil(f_sw_bps);
  if f_tf_reinsert <> nil then
    FreeAndNil(f_tf_reinsert);
  if f_stealth_hits_cs <> nil then
    FreeAndNil(f_stealth_hits_cs);
  inherited Destroy;
end;

procedure t_anormal_usermode_debugger_interface.reset_state;
begin
  f_process_handle := 0;
  f_process_id := 0;
  f_image_base := 0;
  f_current_tid := 0;
  f_initial_bp_seen := False;
  f_pending_bp_address := 0;
  if f_tf_reinsert <> nil then
    f_tf_reinsert.Clear;
end;

function t_anormal_usermode_debugger_interface.needs_to_attach: boolean;
begin

  Result := False;
end;

function t_anormal_usermode_debugger_interface.write_byte(address: UInt64; value: Byte): Boolean;
var
  written: SIZE_T;
  oldProt: DWORD;
  prot: DWORD;
  ok_protect: BOOL;
begin
  Result := False;
  if f_process_handle = 0 then Exit;

  oldProt := 0;

  ok_protect := Windows.VirtualProtectEx(f_process_handle, Pointer(address), 1, PAGE_EXECUTE_READWRITE, @oldProt);
  written := 0;
  Result := Windows.WriteProcessMemory(f_process_handle, Pointer(address), @value, 1, written) and (written = 1);
  if ok_protect then
  begin
    prot := 0;
    Windows.VirtualProtectEx(f_process_handle, Pointer(address), 1, oldProt, @prot);
  end;
  if Result then
    Windows.FlushInstructionCache(f_process_handle, Pointer(address), 1);
end;

function t_anormal_usermode_debugger_interface.read_byte(address: UInt64; out value: Byte): Boolean;
var
  bytesRead: SIZE_T;
begin
  value := 0;
  Result := False;
  if f_process_handle = 0 then Exit;
  bytesRead := 0;
  Result := Windows.ReadProcessMemory(f_process_handle, Pointer(address), @value, 1, bytesRead) and (bytesRead = 1);
end;

function t_anormal_usermode_debugger_interface.read_ptr(address: UInt64; out value: UInt64): Boolean;
var
  bytesRead: SIZE_T;
begin
  value := 0;
  Result := False;
  if f_process_handle = 0 then Exit;
  bytesRead := 0;
  Result := Windows.ReadProcessMemory(f_process_handle, Pointer(address), @value, SizeOf(UInt64), bytesRead)
    and (bytesRead = SizeOf(UInt64));
end;

function t_anormal_usermode_debugger_interface.hide_from_target: Boolean;
var
  pbi: t_anormal_pbi;
  ret_len: ULONG;
  st: LONG;
  peb_addr, heap_addr: UInt64;
  zero_byte: Byte;
  zero_dword: DWORD;
  bytesWritten, sig_read: SIZE_T;
  patches: Integer;
  heap_sig: DWORD;
{$ifdef CPU64}
  peb32_addr: UInt64;
  heap32: DWORD;
{$endif}
begin
  Result := False;
  patches := 0;
  if f_process_handle = 0 then Exit;

  FillChar(pbi, SizeOf(pbi), 0);
  ret_len := 0;
  st := AnNtQueryInformationProcess(f_process_handle, AN_PBI_CLASS, @pbi, SizeOf(pbi), @ret_len);
  if (st < 0) or (pbi.PebBaseAddress = nil) then
  begin
    f_error_string := 'hide_from_target: NtQueryInformationProcess failed, status 0x' + IntToHex(st, 8);
    Exit;
  end;
  peb_addr := UInt64(pbi.PebBaseAddress);

  zero_byte := 0;
  bytesWritten := 0;
  if Windows.WriteProcessMemory(f_process_handle, Pointer(peb_addr + an_peb_being_debugged_off),
       @zero_byte, 1, bytesWritten) and (bytesWritten = 1) then
    Inc(patches);

  zero_dword := 0;
  bytesWritten := 0;
  if Windows.WriteProcessMemory(f_process_handle, Pointer(peb_addr + an_peb_nt_global_flag_off),
       @zero_dword, SizeOf(DWORD), bytesWritten) and (bytesWritten = SizeOf(DWORD)) then
    Inc(patches);

  if read_ptr(peb_addr + an_peb_process_heap_off, heap_addr) and (heap_addr <> 0) then
  begin
    heap_sig := 0;
    sig_read := 0;
    if Windows.ReadProcessMemory(f_process_handle, Pointer(heap_addr + an_heap_segment_sig_off),
         @heap_sig, SizeOf(DWORD), sig_read) and (sig_read = SizeOf(DWORD)) and
       (heap_sig = AN_NT_HEAP_SIGNATURE) then
    begin
      zero_dword := 2;
      bytesWritten := 0;
      if Windows.WriteProcessMemory(f_process_handle, Pointer(heap_addr + AN_HEAP_Flags_Off),
           @zero_dword, SizeOf(DWORD), bytesWritten) and (bytesWritten = SizeOf(DWORD)) then
      begin
        zero_dword := 0;
        bytesWritten := 0;
        if Windows.WriteProcessMemory(f_process_handle, Pointer(heap_addr + an_heap_force_flags_off),
             @zero_dword, SizeOf(DWORD), bytesWritten) and (bytesWritten = SizeOf(DWORD)) then
          Inc(patches);
      end;
    end
    else
      f_error_string := 'hide_from_target: heap scrub skipped (not classic NT Heap; sig=0x' +
                      IntToHex(heap_sig, 8) + ', target may be using Segment Heap on Win10 20H1+/Win11)';
  end;

{$ifdef CPU64}

  peb32_addr := 0;
  ret_len := 0;
  st := AnNtQueryInformationProcess(f_process_handle, AN_PROCESS_WOW64_INFORMATION,
          @peb32_addr, SizeOf(peb32_addr), @ret_len);
  if (st >= 0) and (peb32_addr <> 0) then
  begin

    zero_byte := 0;
    bytesWritten := 0;
    if Windows.WriteProcessMemory(f_process_handle,
         Pointer(peb32_addr + an_peb32_being_debugged_off),
         @zero_byte, 1, bytesWritten) and (bytesWritten = 1) then
      Inc(patches);

    zero_dword := 0;
    bytesWritten := 0;
    if Windows.WriteProcessMemory(f_process_handle,
         Pointer(peb32_addr + an_peb32_nt_global_flag_off),
         @zero_dword, SizeOf(DWORD), bytesWritten)
       and (bytesWritten = SizeOf(DWORD)) then
      Inc(patches);

    heap32 := 0;
    bytesWritten := 0;
    if Windows.ReadProcessMemory(f_process_handle,
         Pointer(peb32_addr + an_peb32_process_heap_off),
         @heap32, SizeOf(DWORD), bytesWritten)
       and (bytesWritten = SizeOf(DWORD)) and (heap32 <> 0) then
    begin
      heap_sig := 0;
      sig_read := 0;
      if Windows.ReadProcessMemory(f_process_handle,
           Pointer(UInt64(heap32) + an_heap32_segment_sig_off),
           @heap_sig, SizeOf(DWORD), sig_read) and (sig_read = SizeOf(DWORD)) and
         (heap_sig = AN_NT_HEAP_SIGNATURE) then
      begin
        zero_dword := 2;
        bytesWritten := 0;
        if Windows.WriteProcessMemory(f_process_handle,
             Pointer(UInt64(heap32) + AN_HEAP32_Flags_Off),
             @zero_dword, SizeOf(DWORD), bytesWritten)
           and (bytesWritten = SizeOf(DWORD)) then
        begin
          zero_dword := 0;
          bytesWritten := 0;
          if Windows.WriteProcessMemory(f_process_handle,
               Pointer(UInt64(heap32) + an_heap32_force_flags_off),
               @zero_dword, SizeOf(DWORD), bytesWritten)
             and (bytesWritten = SizeOf(DWORD)) then
            Inc(patches);
        end;
      end;
    end;
  end;
{$endif}

  Result := patches > 0;
end;

{$ifdef CPU64}

const
  shim_bytes: array[0..62] of Byte = (
    $83,$FA,$07, $74,$15,
    $83,$FA,$1E, $74,$10,
    $83,$FA,$1F, $74,$0B,
    $4C,$8B,$D1,
    $B8, $00,$00,$00,$00,
    $0F,$05,
    $C3,
    $4D,$85,$C0, $74,$10,
    $49,$89,$FB,
    $4C,$89,$C7,
    $44,$89,$C9,
    $31,$C0,
    $F3,$AA,
    $4C,$89,$DF,
    $48,$8B,$44,$24,$28,
    $48,$85,$C0, $74,$03,
    $44,$89,$08,
    $31,$C0,
    $C3
  );
{$endif}

function t_anormal_usermode_debugger_interface.install_ntdll_hook: Boolean;
{$ifdef CPU64}
var
  ntdll: HMODULE;
  ntqip: Pointer;
  syscall_num: DWORD;
  shim: array[0..62] of Byte;
  jmp_patch: array[0..13] of Byte;
  shim_addr: Pointer;
  oldProt: DWORD;
  bytesRead, bytesWritten: SIZE_T;
  i: Integer;
{$endif}
begin
  Result := False;
{$ifdef CPU64}
  if f_process_handle = 0 then Exit;
  if f_hook_shim <> 0 then Exit;

  ntdll := GetModuleHandleA('ntdll.dll');
  if ntdll = 0 then
  begin
    DebugLn('[anormal] install_ntdll_hook: GetModuleHandleA(ntdll) returned 0');
    Exit;
  end;
  ntqip := GetProcAddress(ntdll, 'NtQueryInformationProcess');
  if ntqip = nil then
  begin
    DebugLn('[anormal] install_ntdll_hook: GetProcAddress(NtQueryInformationProcess) returned nil');
    Exit;
  end;
  DebugLn('[anormal] install_ntdll_hook: ntqip=0x' + IntToHex(UInt64(ntqip), 16));

  Move((PByte(ntqip) + 4)^, syscall_num, SizeOf(syscall_num));

  bytesRead := 0;
  if not Windows.ReadProcessMemory(f_process_handle, ntqip, @f_hook_original[0], 14, bytesRead) or
     (bytesRead <> 14) then
  begin
    f_error_string := 'install_ntdll_hook: ReadProcessMemory on NtQueryInformationProcess failed';
    Exit;
  end;

  if (f_hook_original[0] <> $4C) or (f_hook_original[1] <> $8B) or
     (f_hook_original[2] <> $D1) or (f_hook_original[3] <> $B8) or
     (f_hook_original[8] <> $F6) or (f_hook_original[9] <> $04) or
     (f_hook_original[10] <> $25) then
  begin
    f_error_string := 'install_ntdll_hook: NtQueryInformationProcess already hooked by another component (ScyllaHide/EDR/anti-cheat); refusing to stack hooks';
    DebugLn('[anormal] install_ntdll_hook: target ntqip prologue not canonical, bailing. First 14 bytes: ' +
            IntToHex(f_hook_original[0], 2) + ' ' + IntToHex(f_hook_original[1], 2) + ' ' +
            IntToHex(f_hook_original[2], 2) + ' ' + IntToHex(f_hook_original[3], 2) + ' ' +
            IntToHex(f_hook_original[4], 2) + ' ' + IntToHex(f_hook_original[5], 2) + ' ' +
            IntToHex(f_hook_original[6], 2) + ' ' + IntToHex(f_hook_original[7], 2) + ' ' +
            IntToHex(f_hook_original[8], 2) + ' ' + IntToHex(f_hook_original[9], 2) + ' ' +
            IntToHex(f_hook_original[10], 2) + ' ' + IntToHex(f_hook_original[11], 2) + ' ' +
            IntToHex(f_hook_original[12], 2) + ' ' + IntToHex(f_hook_original[13], 2));
    FillChar(f_hook_original[0], SizeOf(f_hook_original), 0);
    Exit;
  end;

  f_hook_ntqip := UInt64(ntqip);

  shim_addr := VirtualAllocEx(f_process_handle, nil, 4096,
                             MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE);
  if shim_addr = nil then
  begin
    f_error_string := 'install_ntdll_hook: VirtualAllocEx failed';
    f_hook_ntqip := 0;
    Exit;
  end;

  for i := 0 to 62 do
    shim[i] := shim_bytes[i];
  shim[$13] := Byte(syscall_num);
  shim[$14] := Byte(syscall_num shr 8);
  shim[$15] := Byte(syscall_num shr 16);
  shim[$16] := Byte(syscall_num shr 24);

  bytesWritten := 0;
  if not Windows.WriteProcessMemory(f_process_handle, shim_addr, @shim[0], SizeOf(shim), bytesWritten) or
     (bytesWritten <> SizeOf(shim)) then
  begin
    VirtualFreeEx(f_process_handle, shim_addr, 0, MEM_RELEASE);
    f_error_string := 'install_ntdll_hook: WriteProcessMemory shim failed';
    f_hook_ntqip := 0;
    Exit;
  end;
  Windows.FlushInstructionCache(f_process_handle, shim_addr, SizeOf(shim));

  jmp_patch[0] := $FF;
  jmp_patch[1] := $25;
  jmp_patch[2] := 0; jmp_patch[3] := 0; jmp_patch[4] := 0; jmp_patch[5] := 0;
  PUInt64(@jmp_patch[6])^ := UInt64(shim_addr);

  oldProt := 0;
  if not Windows.VirtualProtectEx(f_process_handle, ntqip, 14, PAGE_EXECUTE_READWRITE, @oldProt) then
  begin
    VirtualFreeEx(f_process_handle, shim_addr, 0, MEM_RELEASE);

    f_error_string := 'install_ntdll_hook: VirtualProtectEx failed (kernel blocks write to ntdll — ' +
                    'ObRegisterCallbacks / HVCI); hook skipped';
    DebugLn('[anormal] install_ntdll_hook: VirtualProtectEx failed - kernel blocks write to ntdll');
    f_hook_ntqip := 0;
    Exit;
  end;
  bytesWritten := 0;
  Result := Windows.WriteProcessMemory(f_process_handle, ntqip, @jmp_patch[0], 14, bytesWritten) and
            (bytesWritten = 14);
  if Result then
  begin
    Windows.VirtualProtectEx(f_process_handle, ntqip, 14, oldProt, @oldProt);
    Windows.FlushInstructionCache(f_process_handle, ntqip, 14);
    f_hook_shim := UInt64(shim_addr);

    DebugLn('[anormal] install_ntdll_hook: JMP patch installed, shim=0x' + IntToHex(f_hook_shim, 16));
  end
  else
  begin

    bytesWritten := 0;
    Windows.WriteProcessMemory(f_process_handle, ntqip, @f_hook_original[0], 14, bytesWritten);
    Windows.FlushInstructionCache(f_process_handle, ntqip, 14);
    Windows.VirtualProtectEx(f_process_handle, ntqip, 14, oldProt, @oldProt);
    VirtualFreeEx(f_process_handle, shim_addr, 0, MEM_RELEASE);
    f_error_string := 'install_ntdll_hook: WriteProcessMemory JMP patch failed';
    DebugLn('[anormal] install_ntdll_hook: JMP patch WriteProcessMemory failed');
    f_hook_ntqip := 0;
  end;
{$else}

{$endif}
end;

procedure t_anormal_usermode_debugger_interface.kill_dbg_ui_remote_breakin_thread;
var
  ntdll: HMODULE;
  breakin_addr: UInt64;
  snap: THandle;
  te: t_an_thread_entry32;
  hThread: THandle;
  startAddr: UInt64;
  ret_len: ULONG;
  killed: Integer;
begin

  ntdll := GetModuleHandleA('ntdll.dll');
  if ntdll = 0 then Exit;
  breakin_addr := UInt64(GetProcAddress(ntdll, 'DbgUiRemoteBreakin'));
  if breakin_addr = 0 then
  begin
    DebugLn('[anormal] kill_dbg_ui_remote_breakin_thread: DbgUiRemoteBreakin not exported?');
    Exit;
  end;
  DebugLn('[anormal] DbgUiRemoteBreakin = 0x' + IntToHex(breakin_addr, 16));
  killed := 0;

  snap := AnCreateToolhelp32Snapshot(AN_TH32CS_SNAPTHREAD, 0);
  if snap = AN_INVALID_HANDLE then
  begin
    DebugLn('[anormal] kill_dbg_ui_remote_breakin_thread: CreateToolhelp32Snapshot failed');
    Exit;
  end;
  try
    FillChar(te, SizeOf(te), 0);
    te.dwSize := SizeOf(te);
    if AnThread32First(snap, te) then
    repeat
      if te.th32OwnerProcessID = f_process_id then
      begin
        hThread := OpenThread(THREAD_TERMINATE or THREAD_SUSPEND_RESUME or THREAD_QUERY_INFORMATION,
                              False, te.th32ThreadID);
        if hThread <> 0 then
        try
          startAddr := 0;
          ret_len := 0;

          if (AnNtQueryInformationThread(hThread, AN_THREAD_WIN32_START_ADDRESS,
                @startAddr, SizeOf(startAddr), @ret_len) >= 0) and
             (startAddr = breakin_addr) then
          begin
            SuspendThread(hThread);
            Windows.TerminateThread(hThread, 0);
            Inc(killed);
            DebugLn('[anormal] killed DbgUiRemoteBreakin tid=' + IntToStr(te.th32ThreadID));
          end;
        finally
          CloseHandle(hThread);
        end;
      end;
      te.dwSize := SizeOf(te);
    until not AnThread32Next(snap, te);
  finally
    CloseHandle(snap);
  end;
  DebugLn('[anormal] kill_dbg_ui_remote_breakin_thread: killed=' + IntToStr(killed));
end;

type
  t_stealth_watch_thread = class(TThread)
  private
    fOwner: t_anormal_usermode_debugger_interface;
  protected
    procedure Execute; override;
  public
    constructor Create(AOwner: t_anormal_usermode_debugger_interface);
  end;

constructor t_stealth_watch_thread.Create(AOwner: t_anormal_usermode_debugger_interface);
begin
  FreeOnTerminate := False;
  fOwner := AOwner;
  inherited Create(False);
end;

procedure t_stealth_watch_thread.Execute;
var
  i, j: Integer;
  last_val, curVal: array of UInt64;
  bytesRead: SIZE_T;

  tids: array of DWORD;
  snap: THandle;
  te: t_an_thread_entry32;
  hThread: THandle;
  ctx: TContext;
  rips: string;
  rip_count: Integer;
  total_scanned: Integer;

  ntdll_lo, ntdll_hi: UInt64;
  rip: UInt64;

  procedure refresh_tids;
  begin
    SetLength(tids, 0);
    total_scanned := 0;
    snap := AnCreateToolhelp32Snapshot(AN_TH32CS_SNAPTHREAD, 0);
    if snap = AN_INVALID_HANDLE then
    begin
      DebugLn('[anormal] stealthWatch: CreateToolhelp32Snapshot failed, GetLastError=' + IntToStr(GetLastError));
      Exit;
    end;
    try
      FillChar(te, SizeOf(te), 0);
      te.dwSize := SizeOf(te);
      if not AnThread32First(snap, te) then
      begin
        DebugLn('[anormal] stealthWatch: Thread32First failed, GetLastError=' + IntToStr(GetLastError));
        Exit;
      end;
      repeat
        Inc(total_scanned);
        if te.th32OwnerProcessID = fOwner.f_process_id then
        begin
          SetLength(tids, Length(tids) + 1);
          tids[High(tids)] := te.th32ThreadID;
        end;
        te.dwSize := SizeOf(te);
      until not AnThread32Next(snap, te);
    finally
      CloseHandle(snap);
    end;
    DebugLn('[anormal] stealthWatch: enumerated ' + IntToStr(total_scanned) + ' system threads total, ' +
            IntToStr(Length(tids)) + ' matching pid=' + IntToStr(fOwner.f_process_id));
  end;

begin
  SetLength(last_val, Length(fOwner.f_watch_list));
  SetLength(curVal,  Length(fOwner.f_watch_list));

  refresh_tids;

  get_ntdll_range(fOwner.f_process_id, ntdll_lo, ntdll_hi);

  for i := 0 to High(fOwner.f_watch_list) do
  begin
    bytesRead := 0;
    last_val[i] := 0;
    if fOwner.f_process_handle <> 0 then
      Windows.ReadProcessMemory(fOwner.f_process_handle, Pointer(fOwner.f_watch_list[i]),
        @last_val[i], SizeOf(UInt64), bytesRead);
  end;

  while (not fOwner.f_watch_stop) and (not Terminated) do
  begin
    for i := 0 to High(fOwner.f_watch_list) do
    begin
      bytesRead := 0;
      curVal[i] := 0;
      if fOwner.f_process_handle = 0 then Continue;
      if not Windows.ReadProcessMemory(fOwner.f_process_handle, Pointer(fOwner.f_watch_list[i]),
           @curVal[i], SizeOf(UInt64), bytesRead) then Continue;

      if curVal[i] <> last_val[i] then
      begin

        rips := '';
        rip_count := 0;
        for j := 0 to High(tids) do
        begin
          hThread := OpenThread(THREAD_GET_CONTEXT or THREAD_QUERY_INFORMATION, False, tids[j]);
          if hThread <> 0 then
          try
            FillChar(ctx, SizeOf(ctx), 0);
            ctx.ContextFlags := CONTEXT_CONTROL;
            if NewKernelHandler.GetThreadContext(hThread, ctx) then
            begin
              rip := {$ifdef CPU64}ctx.Rip{$else}ctx.Eip{$endif};

              if anormal_show_ntdll_noise or (ntdll_hi = 0) or (rip < ntdll_lo) or (rip >= ntdll_hi) then
              begin
                if rip_count > 0 then rips := rips + ',';
                rips := rips + 'tid=' + IntToStr(tids[j]) +
                        ':rip=0x' + IntToHex(rip, 16);
                Inc(rip_count);

                if fOwner.f_stealth_dialog <> nil then
                begin
                  fOwner.f_stealth_hits_cs.Enter;
                  try
                    if fOwner.f_stealth_hits_count >= Length(fOwner.f_stealth_hits) then
                      SetLength(fOwner.f_stealth_hits, 32 + Length(fOwner.f_stealth_hits) * 2);
                    fOwner.f_stealth_hits[fOwner.f_stealth_hits_count].rip := rip;
                    fOwner.f_stealth_hits[fOwner.f_stealth_hits_count].ctx := ctx;
                    Inc(fOwner.f_stealth_hits_count);
                  finally
                    fOwner.f_stealth_hits_cs.Leave;
                  end;
                  Queue(fOwner.sync_add_stealth_hit);
                end;
              end;
            end;
          finally
            CloseHandle(hThread);
          end;
        end;

        DebugLn('[stealthWatch] CHANGE addr=0x' + IntToHex(fOwner.f_watch_list[i], 16) +
                ', old=0x' + IntToHex(last_val[i], 16) +
                ', new=0x' + IntToHex(curVal[i], 16) +
                ', threads=' + IntToStr(rip_count) +
                ', rips=[' + rips + ']');
        last_val[i] := curVal[i];
      end;
    end;
    Sleep(1);
  end;
  DebugLn('[anormal] stealthWatch thread exited');
end;

procedure t_anormal_usermode_debugger_interface.load_stealth_watch_list;
var
  f: TextFile;
  line, path: string;
  addr: UInt64;
  err: Integer;
begin
  SetLength(f_watch_list, 0);
  path := ExtractFilePath(ParamStr(0)) + 'stealth_watch.txt';
  if not FileExists(path) then
  begin
    DebugLn('[anormal] stealth watch: file not found at ' + path + ' — watch inactive');
    Exit;
  end;
  AssignFile(f, path);
  try
    Reset(f);
    while not Eof(f) do
    begin
      ReadLn(f, line);
      line := Trim(line);
      if (line = '') or (line[1] = '#') or (line[1] = ';') then Continue;

      if (Length(line) >= 2) and (line[1] = '0') and ((line[2] = 'x') or (line[2] = 'X')) then
        line := Copy(line, 3, MaxInt);
      Val('$' + line, addr, err);
      if err = 0 then
      begin
        SetLength(f_watch_list, Length(f_watch_list) + 1);
        f_watch_list[High(f_watch_list)] := addr;
        DebugLn('[anormal] stealth watch: added addr=0x' + IntToHex(addr, 16));
      end
      else
        DebugLn('[anormal] stealth watch: bad address "' + line + '", skipped');
    end;
  finally
    CloseFile(f);
  end;
  DebugLn('[anormal] stealth watch: loaded ' + IntToStr(Length(f_watch_list)) + ' address(es) from ' + path);
end;

procedure t_anormal_usermode_debugger_interface.start_stealth_watch;
begin
  if f_watch_thread <> nil then
  begin
    DebugLn('[anormal] stealth watch: already started, ignoring second start');
    Exit;
  end;
  if Length(f_watch_list) = 0 then
  begin
    DebugLn('[anormal] stealth watch: NOT started — watch list is empty.' +
            ' Add hex addresses (one per line, NO leading #) to stealth_watch.txt and reattach.');
    Exit;
  end;
  f_watch_stop := False;
  f_watch_thread := t_stealth_watch_thread.Create(Self);
  DebugLn('[anormal] stealth watch: polling thread launched, watching ' + IntToStr(Length(f_watch_list)) + ' address(es)');
end;

procedure t_anormal_usermode_debugger_interface.stop_stealth_watch;
begin
  if f_watch_thread = nil then Exit;
  f_watch_stop := True;
  f_watch_thread.WaitFor;
  FreeAndNil(f_watch_thread);
end;

procedure t_anormal_usermode_debugger_interface.sync_add_stealth_hit;

var
  pending: t_stealth_hit_array;
  i, n: Integer;
begin
  if f_stealth_hits_cs = nil then Exit;

  f_stealth_hits_cs.Enter;
  try
    n := f_stealth_hits_count;
    if n = 0 then Exit;
    SetLength(pending, n);
    for i := 0 to n - 1 do
      pending[i] := f_stealth_hits[i];
    f_stealth_hits_count := 0;
  finally
    f_stealth_hits_cs.Leave;
  end;

  if f_stealth_dialog = nil then Exit;
  for i := 0 to High(pending) do
  begin
    try
      t_found_code_dialog(f_stealth_dialog).add_stealth_hit(PtrUInt(pending[i].rip), pending[i].ctx);
    except
      on e: Exception do
        DebugLn('[anormal] sync_add_stealth_hit raised: ' + e.Message);
    end;
  end;
end;

procedure t_anormal_usermode_debugger_interface.stealth_find_what_writes(address: UInt64; dialog: TObject);

var
  i: Integer;
  already: Boolean;
begin
  if dialog = nil then Exit;

  already := False;
  for i := 0 to High(f_watch_list) do
    if f_watch_list[i] = address then begin already := True; Break; end;
  if not already then
  begin
    SetLength(f_watch_list, Length(f_watch_list) + 1);
    f_watch_list[High(f_watch_list)] := address;
    DebugLn('[anormal] stealth_find_what_writes: watching 0x' + IntToHex(address, 16));
  end;

  f_stealth_dialog := dialog;

  if (not already) and (f_watch_thread <> nil) then
    stop_stealth_watch;
  start_stealth_watch;
end;

procedure t_anormal_usermode_debugger_interface.unbind_stealth_dialog(dialog: TObject);
begin
  if f_stealth_dialog <> dialog then Exit;
  DebugLn('[anormal] unbind_stealth_dialog: stealth Find-what-writes dialog closed, stopping watch');
  f_stealth_dialog := nil;
  stop_stealth_watch;
end;

function t_anormal_usermode_debugger_interface.synthesize_initial_events(var lpDebugEvent: TDebugEvent): Boolean;
var
  snap: THandle;
  te: t_an_thread_entry32;
  main_tid, tid: DWORD;
  hThread: THandle;
  startAddr: UInt64;
  ret_len: ULONG;
begin
  Result := False;

  if Length(f_synth_tids) = 0 then
  begin
    SetLength(f_synth_tids, 0);
    snap := AnCreateToolhelp32Snapshot(AN_TH32CS_SNAPTHREAD, 0);
    if snap = AN_INVALID_HANDLE then Exit;
    try
      FillChar(te, SizeOf(te), 0);
      te.dwSize := SizeOf(te);
      if AnThread32First(snap, te) then
      repeat
        if te.th32OwnerProcessID = f_process_id then
        begin
          SetLength(f_synth_tids, Length(f_synth_tids) + 1);
          f_synth_tids[High(f_synth_tids)] := te.th32ThreadID;
        end;
        te.dwSize := SizeOf(te);
      until not AnThread32Next(snap, te);
    finally
      CloseHandle(snap);
    end;

    if Length(f_synth_tids) = 0 then
    begin

      f_synth_done := True;
      Exit;
    end;

    main_tid := f_synth_tids[0];
    hThread := OpenThread(THREAD_ALL_ACCESS, False, main_tid);
    startAddr := 0;
    if hThread <> 0 then
    begin
      ret_len := 0;
      AnNtQueryInformationThread(hThread, AN_THREAD_WIN32_START_ADDRESS,
        @startAddr, SizeOf(startAddr), @ret_len);
    end;

    FillChar(lpDebugEvent, SizeOf(lpDebugEvent), 0);
    lpDebugEvent.dwDebugEventCode := CREATE_PROCESS_DEBUG_EVENT;
    lpDebugEvent.dwProcessId      := f_process_id;
    lpDebugEvent.dwThreadId       := main_tid;
    lpDebugEvent.CreateProcessInfo.hFile          := 0;
    lpDebugEvent.CreateProcessInfo.hProcess       := f_process_handle;
    lpDebugEvent.CreateProcessInfo.hThread        := hThread;
    lpDebugEvent.CreateProcessInfo.lpBaseOfImage  := Pointer(f_image_base);
    lpDebugEvent.CreateProcessInfo.lpStartAddress := Pointer(startAddr);
    f_current_tid := main_tid;
    f_synth_index := 1;
    DebugLn('[anormal] stealth: synthesized CREATE_PROCESS, mainTid=' + IntToStr(main_tid) +
            ', totalThreads=' + IntToStr(Length(f_synth_tids)));
    Result := True;
    Exit;
  end;

  if f_synth_index < Length(f_synth_tids) then
  begin
    tid := f_synth_tids[f_synth_index];
    Inc(f_synth_index);

    hThread := OpenThread(THREAD_ALL_ACCESS, False, tid);
    startAddr := 0;
    if hThread <> 0 then
    begin
      ret_len := 0;
      AnNtQueryInformationThread(hThread, AN_THREAD_WIN32_START_ADDRESS,
        @startAddr, SizeOf(startAddr), @ret_len);
    end;

    FillChar(lpDebugEvent, SizeOf(lpDebugEvent), 0);
    lpDebugEvent.dwDebugEventCode := CREATE_THREAD_DEBUG_EVENT;
    lpDebugEvent.dwProcessId      := f_process_id;
    lpDebugEvent.dwThreadId       := tid;
    lpDebugEvent.CreateThread.hThread        := hThread;
    lpDebugEvent.CreateThread.lpStartAddress := Pointer(startAddr);
    f_current_tid := tid;
    Result := True;
    Exit;
  end;

  f_synth_done := True;
  DebugLn('[anormal] stealth: synth events done, ' +
          IntToStr(Length(f_synth_tids)) + ' CREATE_THREADs delivered; polling live from now on');
end;

function t_anormal_usermode_debugger_interface.poll_hw_breakpoints(var lpDebugEvent: TDebugEvent): Boolean;
var
  snap: THandle;
  te: t_an_thread_entry32;
  hThread: THandle;
  ctx: TContext;
  slot: Integer;
  slot_addr: UInt64;
  rip: UInt64;
  old_suspend: DWORD;
  total_threads, armed_threads: Integer;
  diag: string;
begin
  Result := False;
  total_threads := 0;
  armed_threads := 0;
  snap := AnCreateToolhelp32Snapshot(AN_TH32CS_SNAPTHREAD, 0);
  if snap = AN_INVALID_HANDLE then Exit;
  try
    FillChar(te, SizeOf(te), 0);
    te.dwSize := SizeOf(te);
    if AnThread32First(snap, te) then
    repeat
      if te.th32OwnerProcessID = f_process_id then
      begin
        Inc(total_threads);
        hThread := OpenThread(THREAD_GET_CONTEXT or THREAD_SET_CONTEXT or THREAD_SUSPEND_RESUME or
                              THREAD_QUERY_INFORMATION, False, te.th32ThreadID);
        if hThread <> 0 then
        try

          old_suspend := SuspendThread(hThread);
          try
            FillChar(ctx, SizeOf(ctx), 0);
            ctx.ContextFlags := CONTEXT_FULL or CONTEXT_DEBUG_REGISTERS;
            if NewKernelHandler.GetThreadContext(hThread, ctx) then
            begin

              if ctx.Dr7 <> 0 then
              begin
                Inc(armed_threads);

                if armed_threads = 1 then
                  DebugLn('[anormal] stealth poll: armed tid=' + IntToStr(te.th32ThreadID) +
                          ', DR0=0x' + IntToHex(ctx.Dr0, 16) +
                          ', DR1=0x' + IntToHex(ctx.Dr1, 16) +
                          ', DR6=0x' + IntToHex(ctx.Dr6, 16) +
                          ', DR7=0x' + IntToHex(ctx.Dr7, 16));
              end;

              slot := -1;
              if (ctx.Dr6 and $01) <> 0 then slot := 0
              else if (ctx.Dr6 and $02) <> 0 then slot := 1
              else if (ctx.Dr6 and $04) <> 0 then slot := 2
              else if (ctx.Dr6 and $08) <> 0 then slot := 3;

              if slot >= 0 then
              begin
                case slot of
                  0: slot_addr := ctx.Dr0;
                  1: slot_addr := ctx.Dr1;
                  2: slot_addr := ctx.Dr2;
                else slot_addr := ctx.Dr3;
                end;
{$ifdef CPU64}
                rip := ctx.Rip;
{$else}
                rip := ctx.Eip;
{$endif}

                ctx.Dr6 := ctx.Dr6 and not (UInt64($F));
                ctx.ContextFlags := CONTEXT_DEBUG_REGISTERS;
                NewKernelHandler.SetThreadContext(hThread, ctx);

                FillChar(lpDebugEvent, SizeOf(lpDebugEvent), 0);
                lpDebugEvent.dwDebugEventCode := EXCEPTION_DEBUG_EVENT;
                lpDebugEvent.dwProcessId      := f_process_id;
                lpDebugEvent.dwThreadId       := te.th32ThreadID;
                lpDebugEvent.Exception.ExceptionRecord.ExceptionCode    := DWORD(ANORMAL_STATUS_SINGLE_STEP);
                lpDebugEvent.Exception.ExceptionRecord.ExceptionAddress := Pointer(rip);
                lpDebugEvent.Exception.dwFirstChance := 1;

                f_current_tid := te.th32ThreadID;
                Result := True;

                DebugLn('[anormal] stealth poll: HW BP hit, tid=' + IntToStr(te.th32ThreadID) +
                        ', slot=' + IntToStr(slot) +
                        ', slotAddr=0x' + IntToHex(slot_addr, 16) +
                        ', rip=0x' + IntToHex(rip, 16));
              end;
            end;
          finally
            if old_suspend <> DWORD(-1) then
              ResumeThread(hThread);
          end;
        finally
          CloseHandle(hThread);
        end;
        if Result then Break;
      end;
      te.dwSize := SizeOf(te);
    until not AnThread32Next(snap, te);
  finally
    CloseHandle(snap);
  end;

  if (not Result) and (total_threads > 0) then
  begin
    diag := '[anormal] stealth poll summary: totalThreads=' + IntToStr(total_threads) +
            ', armed(DR7<>0)=' + IntToStr(armed_threads);

    if (GetTickCount - f_last_poll_log) > 1000 then
    begin
      DebugLn(diag);
      f_last_poll_log := GetTickCount;
    end;
  end;
end;

procedure t_anormal_usermode_debugger_interface.uninstall_ntdll_hook;
var
  oldProt: DWORD;
  bytesWritten: SIZE_T;
  restore_ok: Boolean;
  suspended: Boolean;
begin
  if f_process_handle = 0 then Exit;
  if (f_hook_ntqip = 0) and (f_hook_shim = 0) then Exit;

  restore_ok := (f_hook_ntqip = 0);

  suspended := AnNtSuspendProcess(f_process_handle) >= 0;
  try
    if f_hook_ntqip <> 0 then
    begin
      oldProt := 0;
      if Windows.VirtualProtectEx(f_process_handle, Pointer(f_hook_ntqip), 14, PAGE_EXECUTE_READWRITE, @oldProt) then
      begin
        bytesWritten := 0;
        restore_ok := Windows.WriteProcessMemory(f_process_handle, Pointer(f_hook_ntqip),
                       @f_hook_original[0], 14, bytesWritten) and (bytesWritten = 14);
        Windows.VirtualProtectEx(f_process_handle, Pointer(f_hook_ntqip), 14, oldProt, @oldProt);
        if restore_ok then
          Windows.FlushInstructionCache(f_process_handle, Pointer(f_hook_ntqip), 14)
        else
          f_error_string := 'uninstall_ntdll_hook: WriteProcessMemory restore failed; leaking shim at 0x' +
                          IntToHex(f_hook_shim, 16);
      end
      else
        f_error_string := 'uninstall_ntdll_hook: VirtualProtectEx(RWX) failed; leaking shim at 0x' +
                        IntToHex(f_hook_shim, 16);
      f_hook_ntqip := 0;
    end;
  finally
    if suspended then
      AnNtResumeProcess(f_process_handle);
  end;

  if restore_ok and (f_hook_shim <> 0) then
  begin
    VirtualFreeEx(f_process_handle, Pointer(f_hook_shim), 0, MEM_RELEASE);
    f_hook_shim := 0;
  end;
end;

procedure t_anormal_usermode_debugger_interface.restore_all_int3s;
var
  kv: TPair<UInt64, Byte>;
begin
  if (f_sw_bps = nil) or (f_process_handle = 0) then Exit;
  for kv in f_sw_bps do
    write_byte(kv.Key, kv.Value);
  f_sw_bps.Clear;
end;

function t_anormal_usermode_debugger_interface.arm_int3(address: UInt64; originalByte: Byte): Boolean;
var
  existing, current: Byte;
begin
  Result := False;
  if f_process_handle = 0 then Exit;
  if not f_sw_bps.TryGetValue(address, existing) then
  begin

    if read_byte(address, current) then
      f_sw_bps.AddOrSetValue(address, current)
    else
      f_sw_bps.AddOrSetValue(address, originalByte);
  end;
  Result := write_byte(address, ANORMAL_INT3_BYTE);
end;

function t_anormal_usermode_debugger_interface.disarm_int3(address: UInt64): Boolean;
var
  orig: Byte;
begin
  Result := False;
  if f_process_handle = 0 then Exit;
  if not f_sw_bps.TryGetValue(address, orig) then Exit;
  Result := write_byte(address, orig);
  if Result then
    f_sw_bps.Remove(address);
end;

procedure t_anormal_usermode_debugger_interface.close_event_handles(const ev: TDebugEvent);
begin

  case ev.dwDebugEventCode of
    CREATE_PROCESS_DEBUG_EVENT:
    begin
      if ev.CreateProcessInfo.hFile <> 0 then
        CloseHandle(ev.CreateProcessInfo.hFile);
      if ev.CreateProcessInfo.hThread <> 0 then
        CloseHandle(ev.CreateProcessInfo.hThread);
      if ev.CreateProcessInfo.hProcess <> 0 then
        CloseHandle(ev.CreateProcessInfo.hProcess);
    end;
    CREATE_THREAD_DEBUG_EVENT:
    begin
      if ev.CreateThread.hThread <> 0 then
        CloseHandle(ev.CreateThread.hThread);
    end;
    LOAD_DLL_DEBUG_EVENT:
    begin
      if ev.LoadDll.hFile <> 0 then
        CloseHandle(ev.LoadDll.hFile);
    end;
  end;
end;

function t_anormal_usermode_debugger_interface.DebugActiveProcess(dwProcessId: DWORD): BOOL;
var
  attached: BOOL;
  pre_suspended: Boolean;
begin
  Result := False;

  restore_all_int3s;
  if f_process_handle <> 0 then
  begin
    CloseHandle(f_process_handle);
    f_process_handle := 0;
  end;

  if f_stealth_mode then
  begin
    f_process_handle := OpenProcess(PROCESS_ALL_ACCESS, False, dwProcessId);
    if f_process_handle = 0 then
      f_process_handle := OpenProcess(
        PROCESS_VM_READ or PROCESS_VM_WRITE or PROCESS_VM_OPERATION or
        PROCESS_QUERY_INFORMATION or PROCESS_SUSPEND_RESUME, False, dwProcessId);
    if f_process_handle = 0 then
    begin
      f_error_string := 'Stealth OpenProcess failed: ' + IntToStr(GetLastError);
      DebugLn('[anormal] stealth: OpenProcess failed, GetLastError=' + IntToStr(GetLastError));
      Exit;
    end;
    f_process_id := dwProcessId;
    f_image_base := 0;
    f_current_tid := 0;
    f_initial_bp_seen := True;
    f_pending_bp_address := 0;
    f_tf_reinsert.Clear;

    SetLength(f_synth_tids, 0);
    f_synth_index := 0;
    f_synth_done := False;
    DebugLn('[anormal] stealth: attached without debug port, pid=' + IntToStr(dwProcessId) +
            ', handle=0x' + IntToHex(f_process_handle, 16));

    load_stealth_watch_list;
    start_stealth_watch;
    Result := True;
    Exit;
  end;

  f_process_handle := OpenProcess(PROCESS_ALL_ACCESS, False, dwProcessId);
  if f_process_handle = 0 then

    f_process_handle := OpenProcess(
      PROCESS_VM_READ or PROCESS_VM_WRITE or PROCESS_VM_OPERATION or
      PROCESS_QUERY_INFORMATION or PROCESS_SET_INFORMATION or
      PROCESS_SUSPEND_RESUME, False, dwProcessId);

  if f_process_handle = 0 then
  begin
    f_error_string := 'OpenProcess failed: ' + IntToStr(GetLastError);
    Exit;
  end;

  pre_suspended := False;
  if f_hide_debugger then
    pre_suspended := AnNtSuspendProcess(f_process_handle) >= 0;

  attached := Windows.DebugActiveProcess(dwProcessId);
  if not attached then
  begin
    f_error_string := 'DebugActiveProcess failed: ' + IntToStr(GetLastError);
    if pre_suspended then
      AnNtResumeProcess(f_process_handle);
    CloseHandle(f_process_handle);
    f_process_handle := 0;
    Exit;
  end;

  DebugSetProcessKillOnExit(False);

  f_process_id := dwProcessId;
  f_image_base := 0;
  f_current_tid := 0;
  f_initial_bp_seen := False;
  f_pending_bp_address := 0;
  f_tf_reinsert.Clear;

  if f_hide_debugger then
  begin
    if pre_suspended then
    begin
      try

        kill_dbg_ui_remote_breakin_thread;

        hide_from_target;

        install_ntdll_hook;
      finally
        AnNtResumeProcess(f_process_handle);
      end;
    end
    else
    begin
      f_error_string := 'NtSuspendProcess failed before DebugActiveProcess; ' +
                      'skipping PEB scrub + ntdll hook (likely a protected / anti-cheat target)';
      DebugLn('[anormal] NtSuspendProcess failed - target may be PPL/anti-cheat protected');
    end;
  end;

  DebugLn('[anormal] attach complete, pid=' + IntToStr(dwProcessId) +
          ', hookShim=0x' + IntToHex(f_hook_shim, 16) +
          ', hookNtqip=0x' + IntToHex(f_hook_ntqip, 16) +
          ', preSuspended=' + IntToStr(Ord(pre_suspended)) +
          ', errorString="' + f_error_string + '"');

  Result := True;
end;

function t_anormal_usermode_debugger_interface.DebugActiveProcessStop(dwProcessID: DWORD): BOOL;
begin

  if f_stealth_mode then
  begin
    stop_stealth_watch;
    if f_process_handle <> 0 then
    begin
      CloseHandle(f_process_handle);
      f_process_handle := 0;
    end;
    reset_state;
    DebugLn('[anormal] stealth: detached, pid=' + IntToStr(dwProcessID));
    Result := True;
    Exit;
  end;

  uninstall_ntdll_hook;
  restore_all_int3s;

  Result := WinDebugActiveProcessStop(dwProcessID);

  if f_process_handle <> 0 then
  begin
    CloseHandle(f_process_handle);
    f_process_handle := 0;
  end;
  reset_state;
end;

function t_anormal_usermode_debugger_interface.WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
var
  exCode: DWORD;
  exAddr: UInt64;
  reinsert_addr: UInt64;
  startTick, elapsed, wait_window: DWORD;
begin

  if f_stealth_mode then
  begin

    if dwMilliseconds > 0 then
    begin
      if dwMilliseconds > 100 then
        Sleep(100)
      else
        Sleep(dwMilliseconds);
    end;
    Result := False;
    Exit;
  end;

  Result := False;
  f_pending_bp_address := 0;
  startTick := GetTickCount;

  while True do
  begin
    if dwMilliseconds = INFINITE then
      wait_window := INFINITE
    else
    begin
      elapsed := GetTickCount - startTick;
      if elapsed >= dwMilliseconds then Exit(False);
      wait_window := dwMilliseconds - elapsed;
    end;

    if not Windows.WaitForDebugEvent(lpDebugEvent, wait_window) then
      Exit(False);

    f_current_tid := lpDebugEvent.dwThreadId;

    case lpDebugEvent.dwDebugEventCode of
      CREATE_PROCESS_DEBUG_EVENT:
      begin
        if f_image_base = 0 then
          f_image_base := UInt64(lpDebugEvent.CreateProcessInfo.lpBaseOfImage);
        Exit(True);
      end;

      EXCEPTION_DEBUG_EVENT:
      begin
        exCode := lpDebugEvent.Exception.ExceptionRecord.ExceptionCode;
        exAddr := UInt64(lpDebugEvent.Exception.ExceptionRecord.ExceptionAddress);

        if (exCode = ANORMAL_STATUS_BREAKPOINT) and (not f_initial_bp_seen) then
        begin
          f_initial_bp_seen := True;
          Windows.ContinueDebugEvent(lpDebugEvent.dwProcessId, lpDebugEvent.dwThreadId, DBG_CONTINUE);
          continue;
        end;

        if f_hide_debugger and
           (exCode = ANORMAL_STATUS_INVALID_HANDLE) and
           (lpDebugEvent.Exception.dwFirstChance <> 0) then
        begin
          Windows.ContinueDebugEvent(lpDebugEvent.dwProcessId, lpDebugEvent.dwThreadId, DBG_CONTINUE);
          continue;
        end;

        if (exCode = ANORMAL_STATUS_SINGLE_STEP) and
           f_tf_reinsert.TryGetValue(lpDebugEvent.dwThreadId, reinsert_addr) then
        begin
          f_tf_reinsert.Remove(lpDebugEvent.dwThreadId);
          if reinsert_addr <> 0 then
            write_byte(reinsert_addr, ANORMAL_INT3_BYTE);
          Windows.ContinueDebugEvent(lpDebugEvent.dwProcessId, lpDebugEvent.dwThreadId, DBG_CONTINUE);
          continue;
        end;

        if (exCode = ANORMAL_STATUS_BREAKPOINT) and f_sw_bps.ContainsKey(exAddr) then
          f_pending_bp_address := exAddr;

        Exit(True);
      end;

      EXIT_PROCESS_DEBUG_EVENT,
      LOAD_DLL_DEBUG_EVENT,
      UNLOAD_DLL_DEBUG_EVENT,
      CREATE_THREAD_DEBUG_EVENT,
      EXIT_THREAD_DEBUG_EVENT,
      OUTPUT_DEBUG_STRING_EVENT,
      RIP_EVENT:
        Exit(True);
    else
      Exit(True);
    end;
  end;
end;

function t_anormal_usermode_debugger_interface.ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
var
  ctx: TContext;
  hThread: THandle;
  orig_byte: Byte;
  bp_addr: UInt64;
begin

  if f_stealth_mode then
  begin
    Result := True;
    Exit;
  end;

  bp_addr := f_pending_bp_address;
  f_pending_bp_address := 0;

  if (bp_addr <> 0) and f_sw_bps.TryGetValue(bp_addr, orig_byte) then
  begin
    hThread := OpenThread(THREAD_GET_CONTEXT or THREAD_SET_CONTEXT or THREAD_QUERY_INFORMATION, False, dwThreadId);
    if hThread = 0 then
    begin
      f_error_string := 'Step-off OpenThread failed: ' + IntToStr(GetLastError);
      Exit(False);
    end;

    FillChar(ctx, SizeOf(ctx), 0);
    ctx.ContextFlags := CONTEXT_FULL or CONTEXT_DEBUG_REGISTERS;

    if not NewKernelHandler.GetThreadContext(hThread, ctx) then
    begin
      f_error_string := 'Step-off GetThreadContext failed: ' + IntToStr(GetLastError);
      CloseHandle(hThread);
      Exit(False);
    end;

    write_byte(bp_addr, orig_byte);

{$ifdef CPU64}
    ctx.Rip := bp_addr;
{$else}
    ctx.Eip := DWORD(bp_addr);
{$endif}
    ctx.EFlags := ctx.EFlags or ANORMAL_TRAP_FLAG;

    if not NewKernelHandler.SetThreadContext(hThread, ctx) then
    begin

      write_byte(bp_addr, ANORMAL_INT3_BYTE);
      CloseHandle(hThread);
      f_error_string := 'Step-off SetThreadContext failed: ' + IntToStr(GetLastError);
      Exit(False);
    end;

    CloseHandle(hThread);
    f_tf_reinsert.AddOrSetValue(dwThreadId, bp_addr);
  end;

  Result := Windows.ContinueDebugEvent(dwProcessId, dwThreadId, dwContinueStatus);
end;

function t_anormal_usermode_debugger_interface.GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean = False): BOOL;
begin
  Result := NewKernelHandler.GetThreadContext(hThread, lpContext);
end;

function t_anormal_usermode_debugger_interface.SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean = False): BOOL;
begin
  Result := NewKernelHandler.SetThreadContext(hThread, lpContext);
end;

function t_anormal_usermode_debugger_interface.break_process: Boolean;
begin
  Result := False;
  if f_process_handle = 0 then Exit;
  Result := DebugBreakProcess(f_process_handle);
end;

function t_anormal_usermode_debugger_interface.terminate_target: Boolean;
begin
  Result := False;
  if f_process_handle = 0 then Exit;
  Result := Windows.TerminateProcess(f_process_handle, 0);
end;

function create_anormal_debugger: t_debugger_interface;
begin
  Result := t_anormal_usermode_debugger_interface.Create;
end;

{$else}

function create_anormal_debugger: t_debugger_interface;
begin
  Result := nil;
end;

{$endif}

end.
