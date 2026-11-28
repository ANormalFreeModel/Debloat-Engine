unit networkInterface;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef JNI}
  Classes, SysUtils, Sockets, resolve, ctypes,syncobjs, math, zstream,
  newkernelhandler, unixporthelper, processhandlerunit, gutil, gmap,VirtualQueryExCache;
{$else}
  {$ifdef darwin}
  lcltype, MacTypes,macport,
{$endif}
  {$ifdef windows}
  jwawindows, windows,
{$endif}
  Classes, SysUtils, Sockets, resolve, ctypes, networkconfig,
  cefuncproc, newkernelhandler, Math, zstream, syncobjs, ProcessHandlerUnit,
  VirtualQueryExCache, gutil, gmap;
  {$endif}

  {$ifdef jni}
const networkcompression=0;
{$endif}

type

  t_network_debug_event = packed record
    signal: integer;
    threadid: qword;
    case integer of
      -2: (
        createProcess: packed record
          maxBreakpointCount: uint8;
          max_watchpoint_count: uint8;
          max_shared_breakpoints: uint8;
          end;);
      5: (address: qword;);
  end;

  t_network_enum_sym_callback = function(modulename: string; symbolname: string;
    address: ptruint; size: integer; secondary: boolean): boolean of object;

  tvqe_map_cmp = specialize TLess<PtrUInt>;
  tvqe_map = specialize TMap<PtrUInt, t_virtual_query_ex_cache, tvqe_map_cmp>;

  tce_server_option_type = (net_parent = 0,
    net_boolean = 1, net_integer = 2, net_float = 3, net_double = 4, net_text = 5);

  tce_server_option = record
    optname: string;
    parentoptname: string;
    optdescription: string;
    acceptablevalues: string;
    currentvalue: string;
    optiontype: tce_server_option_type;
  end;

  tce_server_options = array of tce_server_option;

  tce_connection = class
  private
    socket: cint;
    fConnected: boolean;

    version: integer;

    executes_inside_target: boolean;

    rpmcache: array [0..15] of record
      lastupdate: TLargeInteger;
      baseaddress: PtrUInt;
      memory: array [0..4095] of byte;
      end;

    write_process_memory_buffer_count: integer;
    write_process_memory_buffer: array of record
      processhandle: thandle;
      baseaddress: PtrUInt;
      memory: array of byte;
      end;
    write_process_memory_buffer_cs: TCriticalSection;

    virtual_query_ex_cache_map: tvqe_map;
    virtual_query_ex_cache_map_cs: TCriticalSection;

    function receive_string16: string;

    function receive(buffer: pointer; size: integer): integer;
    function send(buffer: pointer; size: integer): integer;

    function c_read_process_memory(hProcess: THandle; lpBaseAddress: Pointer;
      lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL;
    function n_read_process_memory(hProcess: THandle; lpBaseAddress: Pointer;
      lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL;
  public
    function is_network_handle(handle: THandle): boolean;

    function Module32Next(hSnapshot: HANDLE; var lpme: MODULEENTRY32;
      isfirst: boolean = False): BOOL;
    function Module32First(hSnapshot: HANDLE; var lpme: MODULEENTRY32): BOOL;

    function Thread32Next(hSnapshot: HANDLE; var lpte: THREADENTRY32;
      isfirst: boolean = False): BOOL;
    function Thread32First(hSnapshot: HANDLE; var lpte: THREADENTRY32): BOOL;

    function Process32Next(hSnapshot: HANDLE; var lppe: PROCESSENTRY32;
      isfirst: boolean = False): BOOL;
    function Process32First(hSnapshot: HANDLE; var lppe: PROCESSENTRY32): BOOL;
    function CreateToolhelp32Snapshot(dwFlags, th32ProcessID: DWORD): HANDLE;
    function CloseHandle(handle: THandle): WINBOOL;
    function OpenProcess(dwDesiredAccess: DWORD; bInheritHandle: WINBOOL; dwProcessId: DWORD): HANDLE;
    function CreateRemoteThread(hProcess: THandle; lpThreadAttributes: Pointer;
      dwStackSize: DWORD; lpStartAddress: TFNThreadStartRoutine; lpParameter: Pointer;
      dwCreationFlags: DWORD; var lpThreadId: DWORD): THandle;
    function VirtualAllocEx(hProcess: THandle; lpAddress: Pointer;
      dwSize, flAllocationType: DWORD; flProtect: DWORD): Pointer;
    function VirtualFreeEx(hProcess: HANDLE; lpAddress: LPVOID; dwSize: SIZE_T;
      dwFreeType: DWORD): BOOL;
    function VirtualQueryEx(hProcess: THandle; lpAddress: Pointer;
      var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD;
    function virtual_query_ex_start_cache(hProcess: THandle; flags: DWORD): boolean;
    procedure virtual_query_ex_end_cache(hProcess: THandle);
    function VirtualProtectEx(hProcess: THandle; lpAddress: Pointer;
      dwSize, flNewProtect: DWORD; var OldProtect: DWORD): BOOL;

    function get_region_info(hProcess: THandle; lpAddress: Pointer;
      var lpBuffer: TMemoryBasicInformation; dwLength: DWORD; var mapsline: string): DWORD;

    function ReadProcessMemory(hProcess: THandle; lpBaseAddress: Pointer;
      lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL;
    function WriteProcessMemory(hProcess: THandle; const lpBaseAddress: Pointer;
      lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL;
    procedure begin_write_process_memory;
    function end_write_process_memory: boolean;

    function start_debug(hProcess: THandle): BOOL;
    function WaitForDebugEvent(hProcess: THandle; timeout: integer;
      var devent: t_network_debug_event): BOOL;
    function ContinueDebugEvent(hProcess: THandle; threadid: dword; continuemethod: integer): BOOL;
    function SetBreakpoint(hProcess: THandle; threadid: integer;
      debug_register: integer; address: PtrUInt; bptype: integer; bpsize: integer): boolean;
    function remove_breakpoint(hProcess: THandle; threadid: integer;
      debug_register: integer; was_watchpoint: boolean): boolean;
    function allocate_and_get_context(hProcess: Thandle; threadid: integer): Pointer;
    function setContext(hProcess: Thandle; threadid: integer; context: pointer;
      contextsize: integer): boolean;
    function getVersion(var Name: string): integer;
    function get_architecture(hProcess: THandle): integer;
    function get_abi: integer;
    function enum_symbols_from_file(modulepath: string; fileoffset: dword;
      modulebase: ptruint; callback: t_network_enum_sym_callback; nameaddendum: string = ''): boolean;
    function loadModule(hProcess: THandle; modulepath: string): boolean;
    function loadModuleEx(hProcess: THandle; dlopenaddress: ptruint; modulepath: string): boolean;
    function loadExtension(hProcess: Thandle): boolean;
    function speedhack_set_speed(hProcess: THandle; speed: single): boolean;
    procedure set_connection_name(Name: string);

    procedure getOptions(var options: tce_server_options);
    function getOption(Name: string): string;
    procedure setOption(Name: string; Value: string);

    function connectNamedPipe(Name: string; timeout: integer = 0): HANDLE;
    function read_pipe(h: THandle; destination: pointer; size: integer;
      timeout: integer = 0): boolean;
    function write_pipe(h: THandle; Source: pointer; size: integer; timeout: integer = 0): boolean;

    function get_server_path: string;

    function is_android: boolean;

    function set_current_path(path: string): boolean;
    function get_current_path: string;
    procedure enumfiles(path: string; list: TStrings);
    function get_file_permissions(path: string; out perms: uint32): boolean;
    function set_file_permissions(path: string; perms: uint32): boolean;

    function getFile(path: string; s: tstream): boolean;
    function put_file(path: string; s: tstream): boolean;

    function createDir(path: string): boolean;
    function deleteFile(path: string): boolean;

    procedure terminate_server;

    constructor Create;
    destructor Destroy; override;
  published
    property connected: boolean read fConnected;
    property path: string read get_server_path;
  end;

  {$ifdef jni}
var
  host: THostAddr;
  port: integer;

{$endif}

implementation

uses elfsymbols, Globals, maps;

const
  CMD_GETVERSION = 0;
  CMD_CLOSECONNECTION = 1;
  CMD_TERMINATESERVER = 2;
  CMD_OPENPROCESS = 3;
  CMD_CREATETOOLHELP32SNAPSHOT = 4;
  CMD_PROCESS32FIRST = 5;
  CMD_PROCESS32NEXT = 6;
  CMD_CLOSEHANDLE = 7;
  CMD_VIRTUALQUERYEX = 8;
  CMD_READPROCESSMEMORY = 9;
  CMD_WRITEPROCESSMEMORY = 10;
  CMD_STARTDEBUG = 11;
  CMD_STOPDEBUG = 12;
  CMD_WAITFORDEBUGEVENT = 13;
  CMD_CONTINUEFROMDEBUGEVENT = 14;
  CMD_SETBREAKPOINT = 15;
  CMD_REMOVEBREAKPOINT = 16;
  CMD_SUSPENDTHREAD = 17;
  CMD_RESUMETHREAD = 18;
  CMD_GETTHREADCONTEXT = 19;
  CMD_SETTHREADCONTEXT = 20;
  CMD_GETARCHITECTURE = 21;
  CMD_MODULE32FIRST = 22;
  CMD_MODULE32NEXT = 23;

  CMD_GETSYMBOLLISTFROMFILE = 24;

  CMD_LOADEXTENSION = 25;
  CMD_ALLOC = 26;
  CMD_FREE = 27;
  CMD_CREATETHREAD = 28;
  CMD_LOADMODULE = 29;
  CMD_SPEEDHACK_SETSPEED = 30;

  CMD_VIRTUALQUERYEXFULL = 31;
  CMD_GETREGIONINFO = 32;
  CMD_GETABI = 33;

  CMD_SET_CONNECTION_NAME = 34;
  CMD_CREATETOOLHELP32SNAPSHOTEX = 35;

  CMD_CHANGEMEMORYPROTECTION = 36;
  CMD_GETOPTIONS = 37;
  CMD_GETOPTION = 38;
  CMD_SETOPTION = 39;

  CMD_PTRACE_MMAP = 40;

  CMD_OPENNAMEDPIPE = 41;
  CMD_PIPEREAD = 42;
  CMD_PIPEWRITE = 43;

  CMD_GETCESERVERPATH = 44;
  CMD_ISANDROID = 45;

  CMD_LOADMODULEEX = 46;

  CMD_SETCURRENTPATH = 47;
  CMD_GETCURRENTPATH = 48;
  CMD_ENUMFILES = 49;
  CMD_GETFILEPERMISSIONS = 50;
  CMD_SETFILEPERMISSIONS = 51;
  CMD_GETFILE = 52;
  CMD_PUTFILE = 53;
  CMD_CREATEDIR = 54;
  CMD_DELETEFILE = 55;

type
  t_local_module_list_entry = class
    baseaddress: ptruint;
    fileoffset: dword;
    size: dword;
    part: integer;
    Name: string;
  end;

  t_local_thread_list_entry = class
    threadid: dword;
    ownerprocessid: dword;
  end;

  t_toolhelp32_snapshot_info = class
    handle: dword;
    snapshottype: dword;
    list: tfplist;

  public
    constructor Create;
    destructor Destroy; override;
  end;

var
  local_toolhelp_snapshots_cs: TCriticalSection;
  local_toolhelp_snapshots: array of t_toolhelp32_snapshot_info;

constructor t_toolhelp32_snapshot_info.Create;
begin
  list := tfplist.Create;
end;

destructor t_toolhelp32_snapshot_info.Destroy;
var
  i: integer;
begin
  for i := 0 to list.Count - 1 do
    TObject(list[i]).Destroy;

  list.Free;
  list := nil;

  inherited Destroy;
end;

procedure tce_connection.terminate_server;
var
  command: byte;
begin
  command := CMD_TERMINATESERVER;
  send(@command, sizeof(command));
end;

function tce_connection.CloseHandle(handle: THandle): WINBOOL;
var
  close_handle_command: packed record
    command: byte;
    handle: dword;
    end;

  r: integer;
  ths: t_toolhelp32_snapshot_info;
begin
  if ((handle shr 24) and $ff) = $cd then
  begin
    try
      local_toolhelp_snapshots_cs.enter;
      try
        ths := local_toolhelp_snapshots[handle and $ffffff];
        local_toolhelp_snapshots[handle and $ffffff] := nil;
      finally
        local_toolhelp_snapshots_cs.Leave;
      end;

      if ths = nil then
      begin
        OutputDebugString('Tried to close invalid fake handle');
        exit(False);
      end;

      ths.Free;
      Result := True;

    except
      Result := False;
    end;
  end
  else
  if ((handle shr 24) and $ff) = $ce then
  begin
    close_handle_command.command := CMD_CLOSEHANDLE;
    close_handle_command.handle := handle and $ffffff;
    send(@close_handle_command, sizeof(close_handle_command));

    receive(@r, sizeof(r));
    Result := True;
  end
  {$ifdef windows}
  else
    result:=windows.CloseHandle(handle)
{$endif}
  ;
end;

function tce_connection.Module32Next(hSnapshot: HANDLE; var lpme: MODULEENTRY32;
  isfirst: boolean = False): BOOL;
var
  modulelist_command: packed record
    command: byte;
    handle: dword;
    end;

  r: packed record
    Result: integer;
    modulebase: qword;
    modulepart: dword;
    modulesize: dword;
    modulefileoffset: dword;
    stringlength: dword;
    end;

  mname: pchar;
  mnames: string;
  ths: t_toolhelp32_snapshot_info;
  index: integer;
  mle: t_local_module_list_entry;
begin

  Result := False;

  if ((hSnapshot shr 24) and $ff) = $cd then
  begin
    local_toolhelp_snapshots_cs.Enter;
    try
      ths := local_toolhelp_snapshots[hSnapshot and $ffffff];
    finally
      local_toolhelp_snapshots_cs.Leave;
    end;

    if ths = nil then
    begin
      OutputDebugString('Module32First/Next on an invalid toolhelp handle');
      exit;
    end;

    if ths.snapshottype <> TH32CS_SNAPMODULE then exit;

    if isfirst then
      lpme.th32ModuleID := 0;

    if lpme.th32ModuleID >= ths.list.Count then exit(False);

    mle := t_local_module_list_entry(ths.list[lpme.th32ModuleID]);
    lpme.hModule := mle.baseaddress;
    lpme.modBaseAddr := pointer(mle.baseaddress);
    lpme.modBaseSize := mle.size;
    lpme.GlblcntUsage := mle.part;
    lpme.ProccntUsage := mle.fileoffset;

    mnames := mle.Name;

    if mle.part > 0 then
      asm
        NOP
      end;

    copymemory(@lpme.szExePath[0], @mnames[1], min(length(mnames) + 1, MAX_PATH));
    lpme.szExePath[MAX_PATH - 1] := #0;

    if mle.part <> 0 then
      mnames := mnames + '.' + IntToStr(mle.part);

    copymemory(@lpme.szModule[0], @mnames[1], min(length(mnames) + 1, MAX_MODULE_NAME32));
    lpme.szModule[MAX_MODULE_NAME32 - 1] := #0;

    Inc(lpme.th32ModuleID);
    exit(True);
  end;

  if ((hSnapshot shr 24) and $ff) = $ce then
  begin
    if isfirst then
      modulelist_command.command := CMD_MODULE32FIRST
    else
      modulelist_command.command := CMD_MODULE32NEXT;

    modulelist_command.handle := hSnapshot and $ffffff;
    if send(@modulelist_command, sizeof(modulelist_command)) > 0 then
    begin
      ZeroMemory(@r, sizeof(r));
      if receive(@r, sizeof(r)) > 0 then
      begin
        Result := r.Result <> 0;

        if Result then
        begin
          getmem(mname, r.stringlength + 1);
          receive(mname, r.stringlength);
          mname[r.stringlength] := #0;

          mnames := mname;

          if mname <> nil then
            FreeMemAndNil(mname);

          ZeroMemory(@lpme, sizeof(lpme));
          lpme.hModule := r.modulebase;
          lpme.modBaseAddr := pointer(r.modulebase);
          lpme.modBaseSize := r.modulesize;
          lpme.GlblcntUsage := r.modulepart;
          lpme.ProccntUsage := r.modulefileoffset;
          {$ifdef darwin}
          lpme.is64bit:=processhandler.is64Bit;
{$endif}

          if r.modulepart > 0 then
            asm
              NOP
            end;

          copymemory(@lpme.szExePath[0], @mnames[1], min(length(mnames) + 1, MAX_PATH));
          lpme.szExePath[MAX_PATH - 1] := #0;

          if r.modulepart <> 0 then
            mnames := mnames + '.' + IntToStr(mle.part);

          copymemory(@lpme.szModule[0], @mnames[1], min(length(mnames) + 1, MAX_MODULE_NAME32));
          lpme.szModule[MAX_MODULE_NAME32 - 1] := #0;
        end;

      end;
    end;
  end;

end;

function tce_connection.Module32First(hSnapshot: HANDLE; var lpme: MODULEENTRY32): BOOL;
begin
  Result := module32next(hSnapshot, lpme, True);
end;

function tce_connection.Thread32Next(hSnapshot: HANDLE; var lpte: THREADENTRY32;
  isfirst: boolean = False): BOOL;
var
  ths: t_toolhelp32_snapshot_info;
  index: integer;
  tle: t_local_thread_list_entry;
begin
  Result := False;

  if ((hSnapshot shr 24) and $ff) = $cd then
  begin
    local_toolhelp_snapshots_cs.Enter;
    try
      ths := local_toolhelp_snapshots[hSnapshot and $ffffff];
    finally
      local_toolhelp_snapshots_cs.Leave;
    end;

    if ths = nil then
    begin
      OutputDebugString('Module32First/Next on an invalid toolhelp handle');
      exit;
    end;

    if ths.snapshottype <> TH32CS_SNAPTHREAD then exit;

    if isfirst then
      lpte.dwFlags := 0;

    if lpte.dwFlags >= ths.list.Count then exit(False);

    tle := t_local_thread_list_entry(ths.list[lpte.dwFlags]);
    lpte.cntUsage := 0;
    lpte.tpDeltaPri := 0;
    lpte.tpBasePri := 0;
    lpte.th32OwnerProcessID := tle.ownerprocessid;
    lpte.th32ThreadID := tle.ThreadID;
    Inc(lpte.dwFlags);
    exit(True);
  end;

end;

function tce_connection.Thread32First(hSnapshot: HANDLE; var lpte: THREADENTRY32): BOOL;
begin
  exit(thread32next(hSnapshot, lpte, True));
end;

function tce_connection.Process32Next(hSnapshot: HANDLE; var lppe: PROCESSENTRY32;
  isfirst: boolean = False): BOOL;
var
  processlist_command: packed record
    command: byte;
    handle: dword;
    end;

  r: packed record
    Result: integer;
    pid: dword;
    stringlength: dword;
    end;

  pname: pchar;
begin
  Result := False;

  if ((hSnapshot shr 24) and $ff) = $ce then
  begin

    if isfirst then
      processlist_command.command := CMD_PROCESS32FIRST
    else
      processlist_command.command := CMD_PROCESS32NEXT;

    processlist_command.handle := hSnapshot and $ffffff;
    if send(@processlist_command, sizeof(processlist_command)) > 0 then
    begin
      if receive(@r, sizeof(r)) > 0 then
      begin
        Result := r.Result <> 0;

        if Result then
        begin
          getmem(pname, r.stringlength + 1);
          receive(pname, r.stringlength);
          pname[r.stringlength] := #0;

          ZeroMemory(@lppe, sizeof(lppe));
          lppe.th32ProcessID := r.pid;

          CopyMemory(@lppe.szExeFile[0], pname, min(r.stringlength + 1, MAX_PATH));
          lppe.szExeFile[MAX_PATH - 1] := #0;

          FreeMemAndNil(pname);
        end;

      end;
    end;
  end;
end;

function tce_connection.Process32First(hSnapshot: HANDLE; var lppe: PROCESSENTRY32): BOOL;
begin
  OutputDebugString('TCEConnection.Process32First');
  Result := process32next(hSnapshot, lppe, True);
end;

function tce_connection.CreateToolhelp32Snapshot(dwFlags, th32ProcessID: DWORD): HANDLE;
var
  cts_command: packed record
    command: byte;
    dwFlags: dword;
    th32ProcessID: dword;
    end;

  r: integer;
  r2: packed record
    Result: integer;
    modulebase: qword;
    modulepart: dword;
    modulesize: dword;
    modulefileoffset: dword;
    stringlength: dword;
    end;

  eol: boolean;

  mname: pchar;
  mnamesize: integer;

  ths: t_toolhelp32_snapshot_info;
  mle: t_local_module_list_entry;
  tle: t_local_thread_list_entry;
  i: integer;

  threadlist: array of integer;
begin
  Result := 0;

  OutputDebugString('TCEConnection.CreateToolhelp32Snapshot()');
  cts_command.command := CMD_CREATETOOLHELP32SNAPSHOTEX;
  cts_command.dwFlags := dwFlags;
  cts_command.th32ProcessID := th32ProcessID;

  r := 0;
  if send(@cts_command, sizeof(cts_command)) > 0 then
  begin
    if (dwFlags and TH32CS_SNAPTHREAD) = TH32CS_SNAPTHREAD then
    begin
      ths := t_toolhelp32_snapshot_info.Create;
      ths.handle := 0;
      ths.snapshottype := TH32CS_SNAPTHREAD;

      local_toolhelp_snapshots_cs.enter;
      try
        for i := 0 to length(local_toolhelp_snapshots) - 1 do
        begin
          if local_toolhelp_snapshots[i] = nil then
          begin
            local_toolhelp_snapshots[i] := ths;
            ths.handle := $cd000000 or i;
            break;
          end;
        end;

        if ths.handle = 0 then
        begin
          i := length(local_toolhelp_snapshots);

          setlength(local_toolhelp_snapshots, length(local_toolhelp_snapshots) + 1);
          local_toolhelp_snapshots[i] := ths;
          ths.handle := $cd000000 or i;
        end;
      finally
        local_toolhelp_snapshots_cs.leave;
      end;

      Result := ths.handle;

      if receive(@r, sizeof(r)) > 0 then
      begin
        setlength(threadlist, r);
        if receive(@threadlist[0], sizeof(integer) * r) > 0 then
        begin
          for i := 0 to length(threadlist) - 1 do
          begin
            tle := t_local_thread_list_entry.Create;
            tle.ownerprocessid := th32processid;
            tle.threadid := threadlist[i];
            ths.list.add(tle);
          end;
        end;
      end;

    end
    else
    if (dwFlags and TH32CS_SNAPMODULE) = TH32CS_SNAPMODULE then
    begin

      ths := t_toolhelp32_snapshot_info.Create;
      ths.handle := 0;
      ths.snapshottype := TH32CS_SNAPMODULE;

      local_toolhelp_snapshots_cs.enter;
      try
        for i := 0 to length(local_toolhelp_snapshots) - 1 do
        begin
          if local_toolhelp_snapshots[i] = nil then
          begin
            local_toolhelp_snapshots[i] := ths;
            ths.handle := $cd000000 or i;
            break;
          end;
        end;

        if ths.handle = 0 then
        begin
          i := length(local_toolhelp_snapshots);

          setlength(local_toolhelp_snapshots, length(local_toolhelp_snapshots) + 1);
          local_toolhelp_snapshots[i] := ths;
          ths.handle := $cd000000 or i;
        end;
      finally
        local_toolhelp_snapshots_cs.leave;
      end;

      Result := ths.handle;

      eol := False;
      mnamesize := 512;
      getmem(mname, mnamesize);
      while not eol do
      begin
        if receive(@r2, sizeof(r2)) > 0 then
        begin
          if r2.stringlength > mnamesize then
          begin
            freemem(mname);
            mnamesize := r2.stringlength;
            getmem(mname, mnamesize);
          end;

          receive(mname, r2.stringlength);
          mname[r2.stringlength] := #0;

          eol := r2.Result <> 1;

          if not eol then
          begin
            mle := t_local_module_list_entry.Create;
            mle.baseaddress := r2.modulebase;
            mle.part := r2.modulepart;
            mle.size := r2.modulesize;
            mle.fileoffset := r2.modulefileoffset;
            mle.Name := mname;
            ths.list.add(mle);
          end;
        end;

      end;
    end
    else
    if receive(@r, sizeof(r)) > 0 then
    begin
      if (r > 0) then
        r := r or $ce000000;

      Result := r;
    end;
  end;
end;

function tce_connection.c_read_process_memory(hProcess: THandle; lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL;
type
  TPageInfo = record
    startaddress: ptruint;
    memory: pbyte;
  end;
var
  pages: array of TPageInfo;
  pagecount: ptruint;
  i, j: integer;

  oldest: integer;

  freq: tlargeinteger;
  currenttime: tlargeinteger;

  x: ptruint;
  blockoffset, blocksize: dword;
  current_base: ptruint;
  currenttarget: ptruint;

  m: pbyte;
begin

  Result := False;
  lpNumberOfBytesRead := 0;

  currenttarget := ptruint(lpBaseAddress) + nsize - 1;
  if currenttarget < ptruint(lpBaseAddress) then
  begin
    pagecount := 2 + (currenttarget shr 12);
  end
  else
    pagecount := 1 + ((ptruint(lpBaseAddress) + nSize - 1) shr 12) - (ptruint(lpBaseAddress) shr 12);

  setlength(pages, pagecount);

  {$ifdef windows}
  QueryPerformanceFrequency(freq);
  QueryPerformanceCounter(currenttime);
{$else}
  currenttime := gettickcount64;
  {$endif}

  for i := 0 to pagecount - 1 do
  begin
    pages[i].startaddress := (ptruint(lpBaseAddress) and ptruint(not $fff)) + (i * 4096);
    pages[i].memory := nil;

    oldest := 0;

    for j := 0 to 15 do
    begin
      if rpmcache[j].baseaddress = pages[i].startaddress then
      begin

        if ((currenttime - rpmcache[j].lastupdate)
          {$ifdef windows}
/ freq
          {$endif}
          ) > network_rpm_cache_timeout then
          oldest := i
        else
          pages[i].memory := @rpmcache[j].memory[0];

        break;
      end;

      if (rpmcache[j].lastupdate < rpmcache[oldest].lastupdate) then
        oldest := j;
    end;

    if pages[i].memory = nil then
    begin
      pages[i].memory := @(rpmcache[oldest].memory[0]);
      if not n_read_process_memory(hProcess, pointer(pages[i].startaddress),
        pages[i].memory, 4096, x) then
      begin
        if i = 0 then exit;
        pages[i].memory := nil;
      end
      else
      begin
        rpmcache[oldest].lastupdate := currenttime;
        rpmcache[oldest].baseaddress := pages[i].startaddress;
      end;
    end;
  end;

  current_base := ptruint(lpbaseaddress);
  currenttarget := ptruint(lpBuffer);
  for i := 0 to pagecount - 1 do
  begin
    if pages[i].memory = nil then exit;

    m := pbyte(pages[i].memory);

    blockoffset := current_base and $fff;
    blocksize := min(nsize, 4096 - blockoffset);

    CopyMemory(pointer(currenttarget), @m[blockoffset], blocksize);

    current_base := current_base + blocksize;
    currenttarget := currenttarget + blocksize;
    lpNumberOfBytesRead := lpNumberOfBytesRead + blocksize;

    nsize := nsize - blocksize;
  end;

  Result := True;

end;

function tce_connection.n_read_process_memory(hProcess: THandle; lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL;
var
  input: packed record
    command: byte;
    handle: uint32;
    baseaddress: uint64;
    size: uint32;
    compressed: uint8;
    end;

  output: packed record
    bytesread: integer;
    end;

  compressedresult: packed record
    uncompressedsize: uint32;
    compressedsize: uint32;
    end;

  compressedbuffer: tmemorystream;
  d: Tdecompressionstream;
begin
  Result := False;
  lpNumberOfBytesRead := 0;

  input.command := CMD_READPROCESSMEMORY;
  input.handle := hProcess;
  input.baseaddress := ptruint(lpBaseAddress);
  input.size := nSize;
  if nsize > 128 then
    input.compressed := networkcompression
  else
    input.compressed := 0;

  if send(@input, sizeof(input)) > 0 then
  begin
    if input.compressed <> 0 then
    begin
      if receive(@compressedresult, sizeof(compressedresult)) > 0 then
      begin
        compressedbuffer := tmemorystream.Create;
        try
          compressedbuffer.Size := compressedresult.compressedsize;
          if receive(compressedbuffer.Memory, compressedresult.compressedsize) > 0 then
          begin
            d := Tdecompressionstream.Create(compressedbuffer, False);
            try
              d.ReadBuffer(lpbuffer^, compressedresult.uncompressedsize);
              Result := compressedresult.uncompressedsize > 0;
              lpNumberOfBytesRead := compressedresult.uncompressedsize;
            finally
              d.Free;
            end;

          end;

        finally
          compressedbuffer.Free;
        end;
      end;
    end
    else
    begin
      if receive(@output, sizeof(output)) > 0 then
      begin
        if output.bytesread > 0 then
        begin
          if receive(lpBuffer, output.bytesread) > 0 then
          begin
            Result := True;
            lpNumberOfBytesRead := output.bytesread;
          end;

        end;
      end;
    end;
  end;
end;

function tce_connection.ReadProcessMemory(hProcess: THandle; lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL;
begin

  if ((hProcess shr 24) and $ff) = $ce then
  begin

    Result := False;
    lpNumberOfBytesRead := 0;

    hProcess := hProcess and $ffffff;

    if nsize = 0 then exit;

    if (nsize <= 8192) then
    begin
      Result := c_read_process_memory(hProcess, lpBaseAddress, lpBuffer, nsize, lpNumberOfBytesRead);
    end
    else
    begin
      Result := n_read_process_memory(hProcess, lpBaseaddress, lpbuffer, nsize, lpNumberOfBytesRead);
    end;

  end
  {$ifdef windows}
  else
    result:=windows.ReadProcessMemory(hProcess, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesRead)
{$endif}
  ;
end;

function tce_connection.WriteProcessMemory(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL;
type
  twpm_record = packed record
    command: byte;
    handle: integer;
    baseaddress: qword;
    size: integer;
  end;
  pwpm_record = ^twpm_record;
var
  input: pwpm_record;
  i: pbyte;

  output: packed record
    byteswritten: integer;
    end;

  j, k: integer;

  b: ptruint;
begin
  write_process_memory_buffer_cs.enter;
  try

    if write_process_memory_buffer_count = 0 then
    begin
      if ((hProcess shr 24) and $ff) = $ce then
      begin
        Result := False;
        lpNumberOfBytesWritten := 0;

        input := getmem(sizeof(twpm_record) + nSize);

        input^.command := CMD_WRITEPROCESSMEMORY;
        input^.handle := hProcess and $ffffff;
        input^.baseaddress := ptruint(lpBaseAddress);
        input^.size := nSize;

        CopyMemory(@input[1], lpBuffer, nSize);

        if send(input, sizeof(twpm_record) + nSize) > 0 then
        begin
          if receive(@output, sizeof(output)) > 0 then
          begin
            if output.byteswritten > 0 then
            begin
              Result := True;
              lpNumberOfBytesWritten := output.byteswritten;

              if (lpNumberOfBytesWritten > 0) then
              begin

                b := ptruint(lpBaseAddress) and (not $fff);
                for j := 0 to 15 do
                  if rpmcache[j].baseaddress = b then
                    rpmcache[j].lastupdate := 0;
              end;
            end;
          end;
        end;

        FreeMemAndNil(input);
      end
      {$ifdef windows}
      else
        result:=windows.WriteProcessMemory(hProcess, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesWritten)
{$endif}
      ;

    end
    else
    begin
      Result := True;
      lpNumberOfBytesWritten := nsize;

      k := length(write_process_memory_buffer);
      setlength(write_process_memory_buffer, k + 1);

      write_process_memory_buffer[k].processhandle := ProcessHandle;
      write_process_memory_buffer[k].baseaddress := ptruint(lpBaseAddress);
      setlength(write_process_memory_buffer[k].memory, nsize);
      CopyMemory(@write_process_memory_buffer[k].memory[0], lpBuffer, nsize);
    end;

  finally
    write_process_memory_buffer_cs.leave;
  end;
end;

procedure tce_connection.begin_write_process_memory;
begin
  write_process_memory_buffer_cs.Enter;
  Inc(write_process_memory_buffer_count);

end;

function tce_connection.end_write_process_memory: boolean;
var
  i, j, k: integer;
  x: ptruint;

  grouped: boolean;
begin
  Result := True;
  Dec(write_process_memory_buffer_count);

  if write_process_memory_buffer_count = 0 then
  begin
    i := 0;

    while i < length(write_process_memory_buffer) - 1 do
    begin
      grouped := False;

      j := i + 1;

      while j <= length(write_process_memory_buffer) - 1 do
      begin
        if InRangeX(write_process_memory_buffer[i].baseaddress,
          write_process_memory_buffer[j].baseaddress, write_process_memory_buffer[j].baseaddress +
          length(write_process_memory_buffer[j].memory)) or
          InRangeX(write_process_memory_buffer[j].baseaddress,
          write_process_memory_buffer[i].baseaddress, write_process_memory_buffer[i].baseaddress +
          length(write_process_memory_buffer[i].memory)) then
        begin
          k := write_process_memory_buffer[i].baseaddress - write_process_memory_buffer[j].baseaddress;
          if k > 0 then
          begin
            setlength(write_process_memory_buffer[i].memory,
              length(write_process_memory_buffer[i].memory) + k);
            MoveMemory(@write_process_memory_buffer[i].memory[k],
              @write_process_memory_buffer[i].memory[0], k);

            write_process_memory_buffer[i].baseaddress := write_process_memory_buffer[j].baseaddress;
          end;

          k := (write_process_memory_buffer[j].baseaddress + length(
            write_process_memory_buffer[j].memory)) -
            (write_process_memory_buffer[i].baseaddress + length(write_process_memory_buffer[i].memory));
          if k > 0 then
            setlength(write_process_memory_buffer[i].memory,
              length(write_process_memory_buffer[i].memory) + k);

          k := write_process_memory_buffer[j].baseaddress - write_process_memory_buffer[i].baseaddress;
          copymemory(@write_process_memory_buffer[i].memory[k],
            @write_process_memory_buffer[j].memory[0], length(write_process_memory_buffer[j].memory));

          grouped := True;

          for k := j to length(write_process_memory_buffer) - 2 do
            write_process_memory_buffer[k] := write_process_memory_buffer[k + 1];

          setlength(write_process_memory_buffer, length(write_process_memory_buffer) - 1);
        end
        else
          Inc(j);
      end;

      if not grouped then
        Inc(i);
    end;

    for i := 0 to length(write_process_memory_buffer) - 1 do
    begin
      if not WriteProcessMemory(write_process_memory_buffer[i].processhandle,
        pointer(write_process_memory_buffer[i].baseaddress), @write_process_memory_buffer[i].memory[0],
        length(write_process_memory_buffer[i].memory), x) then
        Result := False;
    end;

  end;

  write_process_memory_buffer_cs.Leave;
end;

function tce_connection.CreateRemoteThread(hProcess: THandle; lpThreadAttributes: Pointer;
  dwStackSize: DWORD; lpStartAddress: TFNThreadStartRoutine; lpParameter: Pointer;
  dwCreationFlags: DWORD; var lpThreadId: DWORD): THandle;
var
  input: packed record
    command: byte;
    hProcess: integer;
    startaddress: qword;
    parameter: qword;
    end;
  output: integer;
begin
  if is_network_handle(hProcess) then
  begin
    Result := 0;
    input.command := CMD_CREATETHREAD;
    input.hProcess := hProcess and $ffffff;
    input.startaddress := ptruint(lpStartAddress);
    input.parameter := ptruint(lpParameter);

    if send(@input, sizeof(input)) > 0 then
    begin
      output := 0;
      receive(@output, sizeof(output));
      Result := output;

      if (Result > 0) then
        Result := Result or $ce000000;

      lpThreadId := Result;
    end;

  end
  {$ifdef windows}
  else
    result:=windows.CreateRemoteThread(hProcess, lpThreadAttributes, dwStackSize, lpStartAddress, lpParameter, dwCreationFlags, lpThreadId);
{$endif}
end;

function tce_connection.VirtualAllocEx(hProcess: THandle; lpAddress: Pointer;
  dwSize, flAllocationType: DWORD; flProtect: DWORD): pointer;
var
  input: packed record
    command: byte;
    hProcess: integer;
    prefered_base: qword;
    size: integer;
    windowsprotection: integer;
    end;

  output: uint64;
begin
  Result := nil;

  if is_network_handle(hProcess) then
  begin
    input.command := CMD_ALLOC;
    input.hProcess := hProcess and $ffffff;
    input.prefered_base := ptruint(lpAddress);
    input.windowsprotection := flProtect;
    input.size := dwsize;

    if send(@input, sizeof(input)) > 0 then
    begin
      output := 0;
      receive(@output, sizeof(output));
      Result := pointer(output);
    end;

  end
  {$ifdef windows}
  else
    result:=windows.VirtualAllocEx(hProcess, lpAddress, dwSize, flAllocationType, flProtect);
{$endif}
end;

function tce_connection.VirtualFreeEx(hProcess: HANDLE; lpAddress: LPVOID;
  dwSize: SIZE_T; dwFreeType: DWORD): BOOL;
var
  input: packed record
    command: byte;
    hProcess: integer;
    address: qword;
    size: integer;
    end;

  r: uint32;
begin
  r := 0;

  if is_network_handle(hProcess) then
  begin
    Result := False;
    input.command := CMD_FREE;
    input.hProcess := hProcess and $ffffff;
    input.address := ptruint(lpAddress);
    input.size := dwsize;

    if send(@input, sizeof(input)) > 0 then
    begin
      r := 0;
      receive(@r, sizeof(r));
      Result := r <> 0;
    end;

  end
  {$ifdef windows}
  else
    result:=windows.VirtualFreeEx(hProcess, lpAddress, dwSize, dwFreeType);
{$endif}
end;

function tce_connection.virtual_query_ex_start_cache(hProcess: THandle; flags: DWORD): boolean;
var
  vqec: t_virtual_query_ex_cache;
  input: packed record
    command: byte;
    handle: integer;
    flags: byte;
    end;

  vqe_entry: packed record
    baseaddress: qword;
    size: qword;
    protection: dword;
    _type: dword;
    end;

  mbi: TMEMORYBASICINFORMATION;

  Count: uint32;
  i: uint32;

  nextAddress: qword;
begin
  Result := False;

  virtual_query_ex_end_cache(hProcess);

  if is_network_handle(hProcess) then
  begin
    vqec := t_virtual_query_ex_cache.Create(hProcess);

    input.command := CMD_VIRTUALQUERYEXFULL;
    input.handle := hProcess and $ffffff;
    input.flags := flags;

    if send(@input, sizeof(input)) > 0 then
    begin
      nextAddress := 0;

      receive(@Count, sizeof(Count));

      for i := 0 to Count - 1 do
      begin
        receive(@vqe_entry, sizeof(vqe_entry));

        if (vqe_entry.baseaddress <> nextAddress) then
        begin
          mbi.baseaddress := pointer(nextAddress);
          mbi.allocationbase := mbi.BaseAddress;
          mbi.AllocationProtect := PAGE_NOACCESS;
          mbi.protect := PAGE_NOACCESS;
          mbi.State := MEM_FREE;
          mbi._Type := 0;
          mbi.RegionSize := vqe_entry.baseaddress - nextaddress;
          vqec.add_region(mbi);
        end;

        mbi.BaseAddress := pointer(vqe_entry.baseaddress);
        mbi.AllocationBase := mbi.BaseAddress;
        mbi.AllocationProtect := PAGE_EXECUTE_READWRITE;
        mbi.Protect := vqe_entry.protection;

        if vqe_entry.protection = PAGE_NOACCESS then
        begin
          mbi.State := MEM_FREE;
          mbi._Type := 0;
        end
        else
        begin
          mbi.State := MEM_COMMIT;
          mbi._Type := vqe_entry._type;
        end;

        mbi.RegionSize := vqe_entry.size;
        vqec.add_region(mbi);

        nextaddress := vqe_entry.baseaddress + vqe_entry.size;
      end;

    end
    else
      exit;

    virtual_query_ex_cache_map_cs.enter;
    try
      virtual_query_ex_cache_map.insert(hProcess, vqec);
    finally
      virtual_query_ex_cache_map_cs.Leave;
    end;
  end;

end;

procedure tce_connection.virtual_query_ex_end_cache(hProcess: THandle);
var
  vqecache: t_virtual_query_ex_cache;
begin
  virtual_query_ex_cache_map_cs.enter;
  try
    if virtual_query_ex_cache_map.TryGetValue(hProcess, vqecache) then
    begin
      virtual_query_ex_cache_map.Delete(hProcess);
      vqecache.Free;
    end;
  finally
    virtual_query_ex_cache_map_cs.leave;
  end;
end;

function tce_connection.VirtualQueryEx(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD;
var
  input: packed record
    command: byte;
    handle: integer;
    baseaddress: qword;
    end;

  output: packed record
    Result: byte;
    protection: dword;
    _type: dword;
    baseaddress: qword;
    size: qword;
    end;

  vqecache: t_virtual_query_ex_cache;
begin
  Result := 0;

  if virtual_query_ex_cache_map.TryGetValue(hProcess, vqecache) then
  begin
    if vqecache.getRegion(ptruint(lpAddress), lpBuffer) then
      Result := sizeof(lpBuffer)
    else
      Result := 0;
  end
  else
  begin
    if is_network_handle(hProcess) then
    begin
      Result := 0;
      input.command := CMD_VIRTUALQUERYEX;
      input.handle := hProcess and $ffffff;
      input.baseaddress := qword(lpAddress);
      if send(@input, sizeof(input)) > 0 then
      begin
        if receive(@output, sizeof(output)) > 0 then
        begin
          if output.Result > 0 then
          begin
            lpBuffer.BaseAddress := pointer(output.baseaddress);
            lpBuffer.AllocationBase := lpBuffer.BaseAddress;
            lpbuffer.AllocationProtect := PAGE_NOACCESS;
            lpbuffer.Protect := output.protection;

            if output.protection = PAGE_NOACCESS then
            begin
              lpbuffer.State := MEM_FREE;
              lpbuffer._Type := 0;
            end
            else
            begin
              lpbuffer.State := MEM_COMMIT;
              lpbuffer._Type := output._type;
            end;

            lpbuffer.RegionSize := output.size;

            Result := dwlength;
          end
          else
            Result := 0;
        end;
      end;

    end
    {$ifdef windows}
    else
      result:=windows.VirtualQueryEx(hProcess, lpAddress, lpBuffer, dwLength)
{$endif}
    ;
  end;
end;

function tce_connection.VirtualProtectEx(hProcess: THandle; lpAddress: Pointer;
  dwSize, flNewProtect: DWORD; var OldProtect: DWORD): BOOL;
var
  input: packed record
    command: byte;
    handle: integer;
    address: qword;
    size: uint32;
    newprotect: uint32;

    end;

  output: packed record
    Result: uint32;
    oldprotection: uint32;
    end;
begin
  Result := False;

  if is_network_handle(hProcess) then
  begin
    input.command := CMD_CHANGEMEMORYPROTECTION;
    input.handle := hProcess and $ffffff;
    input.address := qword(lpAddress);
    input.size := dwsize;
    input.newprotect := flNewProtect;
    if send(@input, sizeof(input)) > 0 then
    begin
      if receive(@output, sizeof(output)) > 0 then
      begin
        if output.Result = 0 then
        begin
          oldprotect := output.oldprotection;
          exit(True);
        end
        else
          exit(False);
      end
      else
      begin
        OutputDebugString('CMD_CHANGEMEMORYPROTECTION failed');
      end;
    end;

  end
  {$ifdef windows}
  else
    result:=windows.VirtualProtectEx(hProcess, lpAddress, dwSize, flNewProtect, @OldProtect);
{$endif}
  ;

end;

function tce_connection.get_region_info(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD; var mapsline: string): DWORD;
var
  input: packed record
    command: byte;
    handle: integer;
    baseaddress: qword;
    end;

  output: packed record
    Result: byte;
    protection: dword;
    _type: dword;
    baseaddress: qword;
    size: qword;
    end;

  mapslinesize: byte;

  ml: pchar;
begin
  Result := 0;

  log('TCEConnection.GetRegionInfo');

  if is_network_handle(hProcess) then
  begin
    log('valid handle');
    Result := 0;
    input.command := CMD_GETREGIONINFO;
    input.handle := hProcess and $ffffff;
    input.baseaddress := qword(lpAddress);
    if send(@input, sizeof(input)) > 0 then
    begin
      if receive(@output, sizeof(output)) > 0 then
      begin
        if output.Result > 0 then
        begin
          lpBuffer.BaseAddress := pointer(output.baseaddress);
          lpBuffer.AllocationBase := lpBuffer.BaseAddress;
          lpbuffer.AllocationProtect := PAGE_NOACCESS;
          lpbuffer.Protect := output.protection;

          if output.protection = PAGE_NOACCESS then
          begin
            lpbuffer.State := MEM_FREE;
            lpbuffer._Type := 0;
          end
          else
          begin
            lpbuffer.State := MEM_COMMIT;
            lpbuffer._Type := output._type;
          end;

          lpbuffer.RegionSize := output.size;

          Result := dwlength;
        end
        else
          Result := 0;
      end;

      log('receiving extended state');
      if receive(@mapslinesize, sizeof(mapslinesize)) > 0 then
      begin
        log('received extended state');
        log('mapelinesize=' + IntToStr(mapslinesize));

        getmem(ml, mapslinesize + 1);
        if (ml <> nil) then
        begin
          receive(ml, mapslinesize);
          ml[mapslinesize] := #0;

          mapsline := ml;
          FreeMemAndNil(ml);
        end;
      end;

    end;

  end;
end;

function tce_connection.OpenProcess(dwDesiredAccess: DWORD; bInheritHandle: WINBOOL;
  dwProcessId: DWORD): HANDLE;
var
  open_process_command: packed record
    command: byte;
    pid: integer;
    end;
var
  h: integer;
begin
  Result := 0;
  h := 0;
  open_process_command.command := CMD_OPENPROCESS;
  open_process_command.pid := dwProcessID;
  if send(@open_process_command, sizeof(open_process_command)) > 0 then
    if receive(@h, sizeof(h)) > 0 then
    begin
      if (h > 0) then
        h := h or $ce000000;
      Result := h;
    end;
end;

function tce_connection.start_debug(hProcess: THandle): BOOL;
var
  Input: packed record
    command: byte;
    handle: integer;
    end;
var
  Output: packed record
    Result: integer;
    end;
begin
  Result := False;
  if ((hProcess shr 24) and $ff) = $ce then
  begin
    input.command := CMD_STARTDEBUG;
    input.handle := hProcess and $ffffff;
    if send(@input, sizeof(input)) > 0 then
    begin
      if receive(@output, sizeof(output)) > 0 then
      begin
        Result := output.Result <> 0;
      end;
    end;
  end;

end;

function tce_connection.ContinueDebugEvent(hProcess: THandle; threadid: dword;
  continuemethod: integer): BOOL;
var
  input: packed record
    command: byte;
    handle: integer;
    threadid: dword;
    continuemethod: integer;
    end;
  r: integer;
begin

  Result := False;

  if ((hProcess shr 24) and $ff) = $ce then
  begin
    input.command := CMD_CONTINUEFROMDEBUGEVENT;
    input.handle := hProcess and $ffffff;
    input.threadid := threadid;
    input.continuemethod := continuemethod;
    if send(@input, sizeof(input)) > 0 then
    begin
      if receive(@r, sizeof(r)) > 0 then
        Result := r <> 0;
    end;

  end;

end;

function tce_connection.WaitForDebugEvent(hProcess: THandle; timeout: integer;
  var devent: t_network_debug_event): BOOL;
var
  Input: packed record
    command: byte;
    handle: integer;
    timeout: integer;
    end;

  r: integer;
begin
  Result := False;

  if ((hProcess shr 24) and $ff) = $ce then
  begin
    input.command := CMD_WAITFORDEBUGEVENT;
    input.handle := hProcess and $ffffff;
    input.timeout := timeout;
    if send(@input, sizeof(input)) > 0 then
    begin
      if receive(@r, sizeof(r)) > 0 then
      begin
        Result := r <> 0;
        if Result then
          Result := receive(@devent, sizeof(t_network_debug_event)) > 0;

      end;

    end;
  end;

end;

function tce_connection.SetBreakpoint(hProcess: THandle; threadid: integer;
  debug_register: integer; address: PtrUInt; bptype: integer; bpsize: integer): boolean;
var
  input: packed record
    command: byte;
    handle: integer;
    tid: integer;
    debug_register: integer;
    address: qword;
    bptype: integer;
    bpsize: integer;
    end;

  r: integer;
begin
  Result := False;

  if ((hProcess shr 24) and $ff) = $ce then
  begin
    input.command := CMD_SETBREAKPOINT;
    input.handle := hProcess and $ffffff;
    input.tid := threadid;
    input.debug_register := debug_register;

    input.address := address;
    input.bptype := bptype;
    input.bpsize := bpsize;

    if send(@input, sizeof(input)) > 0 then
    begin
      if receive(@r, sizeof(r)) > 0 then
        Result := r <> 0;
    end;
  end;

end;

function tce_connection.remove_breakpoint(hProcess: THandle; threadid: integer;
  debug_register: integer; was_watchpoint: boolean): boolean;
var
  input: packed record
    command: byte;
    handle: integer;
    tid: integer;
    debug_register: integer;
    was_watchpoint: integer;
    end;

  r: integer;
begin
  Result := False;

  if ((hProcess shr 24) and $ff) = $ce then
  begin
    input.command := CMD_REMOVEBREAKPOINT;
    input.handle := hProcess and $ffffff;
    input.tid := threadid;
    input.debug_register := debug_register;
    if was_watchpoint then
      input.was_watchpoint := 1
    else
      input.was_watchpoint := 0;

    if send(@input, sizeof(input)) > 0 then
    begin
      if receive(@r, sizeof(r)) > 0 then
        Result := r <> 0;
    end;
  end;

end;

function tce_connection.setContext(hProcess: Thandle; threadid: integer;
  context: pointer; contextsize: integer): boolean;
var
  input: packed record
    command: uint8;
    hProcess: uint32;
    threadid: uint32;
    contextsize: uint32;
    end;
  r: uint32;
begin
  Result := False;
  input.command := CMD_SETTHREADCONTEXT;
  input.hProcess := hProcess and $ffffff;
  input.threadid := threadid;
  input.contextsize := ContextSize;

  if send(@input, sizeof(input)) > 0 then
  begin
    if send(context, contextsize) > 0 then
    begin
      if receive(@r, sizeof(r)) > 0 then
        Result := r <> 0;
    end;
  end;
end;

function tce_connection.allocate_and_get_context(hProcess: Thandle; threadid: integer): pointer;
var
  Input: packed record
    command: uint8;
    hprocess: uint32;
    threadid: uint32;
    end;

  contextsize: uint32;
  r: integer;
begin
  Result := nil;
  input.command := CMD_GETTHREADCONTEXT;
  input.hprocess := hProcess and $ffffff;
  input.threadid := threadid;

  if send(@input, sizeof(input)) > 0 then
  begin
    if receive(@r, sizeof(r)) > 0 then
    begin
      if (r <> 0) and (receive(@contextsize, sizeof(contextsize)) > 0) then
      begin
        getmem(Result, contextsize);
        if receive(Result, contextsize) = 0 then
        begin
          FreeMemAndNil(Result);
          Result := nil;
        end;
      end;
    end;
  end;
end;

function tce_connection.getVersion(var Name: string): integer;
var
  ce_version: packed record
    version: integer;
    stringsize: byte;
    end;
  _name: pchar;

  command: byte;
begin
  Result := 0;
  command := CMD_GETVERSION;
  if send(@command, 1) > 0 then
  begin
    if receive(@ce_version, sizeof(ce_version)) > 0 then
    begin
      getmem(_name, ce_version.stringsize + 1);
      receive(_name, ce_version.stringsize);
      _name[ce_version.stringsize] := #0;

      Name := _name;
      FreeMemAndNil(_name);

      Result := ce_version.version;

      if copy(_name, 1, 3) = 'lib' then
        executes_inside_target := True;

      self.version := Result;
    end;
  end;
end;

function tce_connection.get_architecture(hProcess: THandle): integer;
var
  input: packed record
    command: byte;
    hprocess: uint32;
    end;
  r: byte;
begin
  Result := 0;
  input.command := CMD_GETARCHITECTURE;
  input.hprocess := hProcess and $ffffff;
  if send(@input, sizeof(input)) > 0 then
    if receive(@r, 1) > 0 then
      Result := r;
end;

function tce_connection.get_abi: integer;
var
  command: byte;
  r: byte;
begin
  Result := 0;
  command := CMD_GETABI;
  if send(@command, 1) > 0 then
    if receive(@r, 1) > 0 then
      Result := r;
end;

function shorten_linux_module_name(modulename: string): string;
var
  i: integer;
begin

  for i := 1 to length(modulename) - 1 do
  begin
    case modulename[i] of
      '-':
      begin
        if (length(modulename) >= i + 1) and (modulename[i + 1] in ['0'..'9']) then
        begin
          Result := copy(modulename, 1, i - 1);
          exit;
        end;

      end;

      '.':
      begin
        if (length(modulename) >= i + 2) and (uppercase(modulename[i + 1]) = 'S') and
          (uppercase(modulename[i + 2]) = 'O') then
        begin
          Result := copy(modulename, 1, i - 1);
          exit;
        end;
      end;
    end;
  end;

  Result := modulename;

end;

function tce_connection.enum_symbols_from_file(modulepath: string; fileoffset: dword;
  modulebase: ptruint; callback: t_network_enum_sym_callback; nameaddendum: string = ''): boolean;
type
  t_ce_get_symbol_list = packed record
    command: byte;
    fileoffset: uint32;
    symbolpathsize: uint32;
    path: array [0..0] of char;
  end;

  p_ce_get_symbol_list = ^t_ce_get_symbol_list;

  t_network_symbol_info = packed record
    address: uint64;
    size: int32;
    _type: int32;
    namelength: uint8;
  end;

  p_network_symbol_info = ^t_network_symbol_info;
var
  msg: p_ce_get_symbol_list;
  msgsize: integer;

  compressedsize: uint32;
  decompressedsize: uint32;

  d: Tdecompressionstream;
  compressedbuffer: TMemorystream;

  decompressed: pbyte;

  currentsymbol: p_network_symbol_info;

  modulename: string;
  pos: integer;

  symname: pchar;
  maxsymname: integer;

  isexe: uint32;
  shortenedmodulename: string = '';
  i: integer;
begin
  Result := True;

  if modulepath = '[vdso]' then
  begin
    Result := enum_elf_symbols('vdso', modulebase, callback);
    exit;
  end;

  msgsize := 1 + 4 + 4 + length(modulepath);
  getmem(msg, msgsize);

  msg^.command := CMD_GETSYMBOLLISTFROMFILE;
  msg^.fileoffset := fileoffset;
  msg^.symbolpathsize := length(modulepath);
  CopyMemory(@msg^.path, @modulepath[1], length(modulepath));

  if fileoffset <> 0 then
    asm
      NOP
    end;

  if send(msg, msgsize) > 0 then
  begin
    if receive(@isexe, sizeof(isexe)) > 0 then
    begin
      if receive(@compressedsize, sizeof(compressedsize)) > 0 then
      begin
        if compressedsize > 0 then
        begin
          if receive(@decompressedsize, sizeof(decompressedsize)) > 0 then
          begin
            compressedbuffer := tmemorystream.Create;
            compressedbuffer.Size := compressedsize - 3 * sizeof(uint32);

            if receive(compressedbuffer.Memory, compressedbuffer.size) > 0 then
            begin
              d := Tdecompressionstream.Create(compressedbuffer, False);
              getmem(decompressed, decompressedsize);
              d.ReadBuffer(decompressed^, decompressedsize);
              d.Free;

              if copy(modulepath, 1, 1) <> '[' then
              begin
                modulename := extractfilename(modulepath);

                shortenedmodulename := shorten_linux_module_name(modulename);

              end
              else
                modulename := modulepath;

              pos := 0;

              maxsymname := 256;
              getmem(symname, maxsymname);

              while pos < decompressedsize do
              begin
                currentsymbol := @decompressed[pos];
                Inc(pos, sizeof(t_network_symbol_info));

                if currentsymbol^.namelength >= maxsymname then
                begin
                  maxsymname := currentsymbol^.namelength + 1;

                  FreeMemAndNil(symname);
                  getmem(symname, maxsymname);
                end;

                CopyMemory(symname, @decompressed[pos], currentsymbol^.namelength);
                symname[currentsymbol^.namelength] := #0;

                Inc(pos, currentsymbol^.namelength);

                if currentsymbol^.namelength > 0 then
                begin
                  if isexe <> 0 then
                  begin
                    if not callback(modulename, symname, currentsymbol^.address,
                      currentsymbol^.size, False) then
                      break;
                  end
                  else
                  begin
                    if (callback(shortenedmodulename + nameaddendum, symname,
                      modulebase + currentsymbol^.address, currentsymbol^.size, False) and
                      callback(modulename + nameaddendum, symname,
                      modulebase + currentsymbol^.address, currentsymbol^.size, True)) = False then
                      break;
                  end;
                end;
              end;

              FreeMemAndNil(symname);

              FreeMemAndNil(decompressed);

            end;

            compressedbuffer.Free;
          end;
        end;
      end;

    end;
  end;

end;

function tce_connection.loadModuleEx(hProcess: THandle; dlopenaddress: ptruint;
  modulepath: string): boolean;
type
  TInput = packed record
    command: uint8;
    handle: uint32;
    dlopenaddress: uint64;
    modulepathlength: uint32;
    modulename: packed record
      end;
  end;
  PInput = ^TInput;
var
  input: Pinput;
  r: uint64;
begin
  Result := False;
  if is_network_handle(hProcess) then
  begin
    getmem(input, sizeof(TInput) + length(modulepath));

    input^.command := CMD_LOADMODULEEX;
    input^.handle := hProcess and $ffffff;
    input^.dlopenaddress := dlopenaddress;
    input^.modulepathlength := Length(modulepath);
    CopyMemory(@input^.modulename, @modulepath[1], length(modulepath));

    if send(input, sizeof(TInput) + length(modulepath)) > 0 then
    begin
      receive(@r, sizeof(r));
      Result := r <> 0;
    end;

    FreeMemAndNil(input);

  end;
end;

function tce_connection.loadModule(hProcess: THandle; modulepath: string): boolean;
type
  TInput = packed record
    command: uint8;
    handle: uint32;
    modulepathlength: uint32;
    modulename: packed record
      end;
  end;
  PInput = ^TInput;
var
  input: Pinput;
  r: uint64;
begin
  OutputDebugString('TCEConnection.loadModule(' + modulepath + ')');
  Result := False;
  if is_network_handle(hProcess) then
  begin
    getmem(input, sizeof(TInput) + length(modulepath) + 1);

    input^.command := CMD_LOADMODULE;
    input^.handle := hProcess and $ffffff;
    input^.modulepathlength := Length(modulepath) + 1;
    CopyMemory(@input^.modulename, @modulepath[1], length(modulepath) + 1);

    if send(input, sizeof(TInput) + length(modulepath) + 1) > 0 then
    begin
      receive(@r, sizeof(r));

      OutputDebugString('CMD_LOADMODULE returned ' + r.ToString);
      Result := r <> 0;
    end;

    FreeMemAndNil(input);

  end;
end;

function tce_connection.loadExtension(hProcess: THandle): boolean;
var
  load_extension_command: packed record
    command: byte;
    handle: uint32;
    end;

  r: uint32;
begin
  Result := False;

  if is_network_handle(hProcess) then
  begin
    load_extension_command.command := CMD_LOADEXTENSION;
    load_extension_command.handle := hProcess and $ffffff;

    if send(@load_extension_command, sizeof(load_extension_command)) > 0 then
    begin
      receive(@r, sizeof(r));
      Result := r <> 0;
    end;
  end;

end;

function tce_connection.speedhack_set_speed(hProcess: THandle; speed: single): boolean;
var
  speedhack_set_speed_command: packed record
    command: byte;
    handle: uint32;
    speed: single;
    end;

  r: uint32;
begin
  Result := False;

  if is_network_handle(hProcess) then
  begin
    speedhack_set_speed_command.command := CMD_SPEEDHACK_SETSPEED;
    speedhack_set_speed_command.handle := hProcess and $ffffff;
    speedhack_set_speed_command.speed := speed;

    if send(@speedhack_set_speed_command, sizeof(speedhack_set_speed_command)) > 0 then
    begin
      receive(@r, sizeof(r));
      Result := r <> 0;
    end;
  end;
end;

procedure tce_connection.set_connection_name(Name: string);
type
  TInput = packed record
    command: uint8;
    namelength: uint32;
    Name: packed record
      end;
  end;
  PInput = ^TInput;
var
  input: Pinput;
  ignored: string;
begin
  if (getVersion(ignored) >= 4) then
  begin
    getmem(input, sizeof(TInput) + length(Name));
    input^.command := CMD_SET_CONNECTION_NAME;
    input^.namelength := length(Name);
    copymemory(@input^.Name, @Name[1], length(Name));

    send(input, sizeof(TInput) + length(Name));
  end;
end;

procedure tce_connection.getOptions(var options: tce_server_options);
var
  command: uint8;
  optioncount: uint16;
  i: integer;

  b: byte;
  t: integer;
begin
  command := CMD_GETOPTIONS;
  send(@command, 1);
  receive(@optioncount, sizeof(optioncount));

  setlength(options, optioncount);
  for i := 0 to optioncount - 1 do
  begin
    options[i].optname := receive_string16;
    options[i].parentoptname := receive_string16;
    options[i].optdescription := receive_string16;
    options[i].acceptablevalues := receive_string16;
    options[i].currentvalue := receive_string16;

    receive(@t, sizeof(t));
    options[i].optiontype := tce_server_option_type(t);
  end;
end;

function tce_connection.getOption(Name: string): string;
var
  buf: tmemorystream;
begin
  buf := tmemorystream.Create;
  buf.WriteByte(CMD_GETOPTION);
  buf.WriteWord(length(Name));
  buf.WriteBuffer(Name[1], length(Name));

  send(buf.Memory, buf.Size);
  buf.Free;

  Result := receive_string16;
end;

procedure tce_connection.setOption(Name: string; Value: string);
var
  buf: tmemorystream;
begin
  buf := tmemorystream.Create;
  buf.WriteByte(CMD_SETOPTION);
  buf.WriteWord(length(Name));
  buf.WriteBuffer(Name[1], length(Name));
  buf.WriteWord(length(Value));
  if length(Value) > 0 then
    buf.WriteBuffer(Value[1], length(Value));

  send(buf.Memory, buf.Size);
  buf.Free;
end;

function tce_connection.connectNamedPipe(Name: string; timeout: integer = 0): HANDLE;
var
  buf: tmemorystream;
  r: uint32;
begin
  buf := tmemorystream.Create;
  buf.WriteByte(CMD_OPENNAMEDPIPE);
  buf.WriteWord(length(Name));
  buf.WriteBuffer(Name[1], length(Name));
  buf.WriteDWord(timeout);
  send(buf.memory, buf.size);
  buf.Free;

  receive(@r, sizeof(r));

  if r <> 0 then
    Result := $ce000000 or r
  else
    Result := INVALID_HANDLE_VALUE;
end;

function tce_connection.read_pipe(h: THandle; destination: pointer; size: integer;
  timeout: integer = 0): boolean;
var
  input: packed record
    command: byte;
    h: uint32;
    size: uint32;
    timeout: uint32;
    end;

  actualsize: int32;
begin
  if is_network_handle(h) then
  begin
    h := h and $ffffff;

    input.command := CMD_PIPEREAD;
    input.h := h;
    input.size := size;
    input.timeout := timeout;
    send(@input, sizeof(input));

    receive(@actualsize, sizeof(actualsize));
    if actualsize > size then
    begin
      fConnected := False;
      if socket <> 0 then
        CloseSocket(socket);

      socket := 0;

      exit(False);
    end;

    receive(destination, actualsize);

    Result := actualsize = size;
  end
  else
    Result := False;
end;

function tce_connection.write_pipe(h: THandle; Source: pointer; size: integer;
  timeout: integer = 0): boolean;
var
  buf: tmemorystream;
  c: int32;
begin
  if is_network_handle(h) then
  begin
    h := h and $ffffff;

    buf := tmemorystream.Create;
    buf.WriteByte(CMD_PIPEWRITE);
    buf.WriteDWord(h);
    buf.writeDword(size);
    buf.writeDword(timeout);
    buf.WriteBuffer(Source^, size);
    send(buf.memory, buf.size);
    buf.Free;

    receive(@c, sizeof(c));

    Result := c = size;

  end
  else
    Result := False;
end;

function tce_connection.get_server_path: string;
var
  c: byte;
begin
  c := CMD_GETCESERVERPATH;
  send(@c, 1);
  Result := receive_string16;
end;

function tce_connection.is_android: boolean;
var
  command, r: byte;
begin
  command := CMD_ISANDROID;
  send(@command, 1);
  receive(@r, 1);
  Result := r <> 0;
end;

function tce_connection.set_current_path(path: string): boolean;
var
  buf: Tmemorystream;
  r: byte;
begin
  buf := tmemorystream.Create;
  buf.writebyte(CMD_SETCURRENTPATH);
  buf.WriteWord(length(path));
  buf.WriteBuffer(path[1], word(length(path)));
  send(buf.Memory, buf.Size);

  buf.Free;
  receive(@r, 1);

  Result := r <> 0;
end;

function tce_connection.get_current_path: string;
var
  command: byte;
begin
  command := CMD_GETCURRENTPATH;
  send(@command, 1);
  Result := receive_string16;
end;

procedure tce_connection.enumfiles(path: string; list: TStrings);
var
  buf: tmemorystream;
  filecount: uint32;
  i: uint32;
  s: string;
  t: byte;
begin
  buf := tmemorystream.Create;
  buf.WriteByte(CMD_ENUMFILES);
  buf.writeword(length(path));
  buf.writebuffer(path[1], word(length(path)));
  send(buf.memory, buf.size);
  buf.Free;

  list.Clear;
  repeat
    s := receive_string16;

    if s <> '' then
    begin
      receive(@t, 1);
      list.AddObject(s, TObject(pointer(t)));
    end;
  until s = '';
end;

function tce_connection.get_file_permissions(path: string; out perms: uint32): boolean;
var
  buf: tmemorystream;
  r: byte;
begin
  buf := tmemorystream.Create;
  buf.Writebyte(CMD_GETFILEPERMISSIONS);
  buf.writeword(length(path));
  buf.writebuffer(path[1], word(length(path)));
  send(buf.memory, buf.size);
  buf.Free;

  receive(@r, 1);
  if r <> 0 then
    receive(@perms, sizeof(perms));

  Result := r <> 0;
end;

function tce_connection.set_file_permissions(path: string; perms: uint32): boolean;
var
  buf: tmemorystream;
  r: byte;
begin
  buf := tmemorystream.Create;
  buf.Writebyte(CMD_SETFILEPERMISSIONS);
  buf.writeword(length(path));
  buf.writebuffer(path[1], word(length(path)));
  buf.writedword(perms);
  send(buf.memory, buf.size);
  buf.Free;

  receive(@r, 1);
  Result := r <> 0;
end;

function tce_connection.getFile(path: string; s: tstream): boolean;
var
  buf: tmemorystream;
  filelength: uint32;
  f: pointer;
begin
  buf := tmemorystream.Create;
  buf.writeByte(CMD_GETFILE);
  buf.writeword(length(path));
  buf.writebuffer(path[1], word(length(path)));
  send(buf.memory, buf.size);
  buf.Free;

  receive(@filelength, sizeof(filelength));
  if filelength <> $ffffffff then
  begin
    getmem(f, filelength);
    receive(f, filelength);
    s.Position := 0;
    s.Size := 0;
    s.WriteBuffer(f^, filelength);
    freemem(f);
  end;

  Result := filelength <> $ffffffff;
end;

function tce_connection.put_file(path: string; s: tstream): boolean;
var
  buf: tmemorystream;
  r: byte;
begin
  buf := tmemorystream.Create;
  buf.WriteByte(CMD_PUTFILE);
  buf.WriteWord(length(path));
  buf.writebuffer(path[1], word(length(path)));
  buf.WriteDWord(s.Size);
  buf.CopyFrom(s, 0);
  send(buf.Memory, buf.size);

  receive(@r, 1);
  Result := r <> 0;
end;

function tce_connection.createDir(path: string): boolean;
var
  buf: tmemorystream;
  r: byte;
begin
  buf := tmemorystream.Create;
  buf.WriteByte(CMD_CREATEDIR);
  buf.WriteWord(length(path));
  buf.writebuffer(path[1], word(length(path)));
  send(buf.Memory, buf.size);
  receive(@r, 1);
  Result := r <> 0;
end;

function tce_connection.deleteFile(path: string): boolean;
var
  buf: tmemorystream;
  r: byte;
begin
  buf := tmemorystream.Create;
  buf.WriteByte(CMD_DELETEFILE);
  buf.WriteWord(length(path));
  buf.writebuffer(path[1], word(length(path)));
  send(buf.Memory, buf.size);
  receive(@r, 1);
  Result := r <> 0;
end;

function tce_connection.is_network_handle(handle: THandle): boolean;
begin
  Result := ((handle shr 24) and $ff) = $ce;
end;

function tce_connection.send(buffer: pointer; size: integer): integer;
var
  i: integer;
  B: BOOL = True;
begin
  Result := 0;

  while (Result < size) do
  begin
    i := fpsend(socket, pointer(ptruint(buffer) + Result), size - Result, 0);
    if i <= 0 then
    begin
      OutputDebugString('Error during send');
      fConnected := False;
      if socket <> 0 then
        CloseSocket(socket);

      socket := 0;
      Result := i;
      exit;
    end;

    Inc(Result, i);
  end;
end;

function tce_connection.receive(buffer: pointer; size: integer): integer;
var
  i: integer;
begin

  Result := 0;
  while (Result < size) do
  begin
    i := fprecv(socket, pointer(ptruint(buffer) + Result), size - Result, 0);
    if i <= 0 then
    begin
      fConnected := False;
      if socket <> 0 then
        CloseSocket(socket);

      socket := 0;
      Result := i;

      OutputDebugString('Error during receive');
      exit;
    end;

    Inc(Result, i);

  end;

end;

function tce_connection.receive_string16: string;
var
  l: uint16;
  r: pchar;
begin
  receive(@l, sizeof(l));
  if l = 0 then exit('');

  getmem(r, l);
  receive(r, l);
  r[l] := #0;
  Result := r;
  freemem(r);
end;

constructor tce_connection.Create;
var
  SockAddr: TInetSockAddr;
  retry: integer;
  B: BOOL;
begin
  OutputDebugString('Inside TCEConnection.create');
  write_process_memory_buffer_cs := TCriticalSection.Create;

  virtual_query_ex_cache_map_cs := TCriticalSection.Create;
  virtual_query_ex_cache_map := tvqe_map.Create;

  socket := cint(INVALID_SOCKET);

  if (host.s_addr = 0) or (port = 0) then exit;

  socket := FPSocket(AF_INET, SOCK_STREAM, 0);
  if (socket = cint(INVALID_SOCKET)) then
  begin
    OutputDebugString('Socket creation failed. Check permissions');
    exit;
  end;

  OutputDebugString('socket=' + IntToStr(socket));

  SockAddr.sin_family := AF_INET;
  SockAddr.sin_port := port;
  SockAddr.sin_addr.s_addr := host.s_addr;

  B := True;

  fpsetsockopt(socket, IPPROTO_TCP, TCP_NODELAY, @B, sizeof(B));

  retry := 0;
  while not (fConnected) and (retry < 5) do
  begin
    if fpconnect(socket, @SockAddr, sizeof(SockAddr)) >= 0 then
    begin
      b := True;
      fpsetsockopt(socket, IPPROTO_TCP, TCP_NODELAY, @B, sizeof(B));
      fConnected := True;
    end
    else
    begin
      Inc(retry);
    end;
  end;

  if not fconnected then
    OutputDebugString('Connection failure');
end;

destructor tce_connection.Destroy;
begin
  if not ((socket = cint(INVALID_SOCKET)) or (socket = 0)) then
    CloseSocket(socket);

  if virtual_query_ex_cache_map <> nil then
    virtual_query_ex_cache_map.Free;

  if virtual_query_ex_cache_map_cs <> nil then
    virtual_query_ex_cache_map_cs.Free;

  if write_process_memory_buffer_cs <> nil then
    write_process_memory_buffer_cs.Free;

end;

initialization
  local_toolhelp_snapshots_cs := TCriticalSection.Create;

finalization
  local_toolhelp_snapshots_cs.Free;

end.
