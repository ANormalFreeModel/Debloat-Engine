unit networkInterfaceApi;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  Classes, SysUtils, networkInterface, NewKernelHandler, CEFuncProc
  {$ifdef JNI}
  , unixporthelper, newkernelhandler;
  {$else}
  {$ifdef darwin}
  , mactypes, macport, macportdefines, dialogs;
  {$endif}
  {$ifdef windows}
  , dialogs;
  {$endif}

  {$endif}

const TH32CS_SNAPFIRSTMODULE = $40000000;

procedure initialize_network_interface;
function getConnection: tce_connection;
procedure disconnect;

function network_version(var name: string): integer;

function network_read_process_memory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesRead: ptruint): BOOL; stdcall;
function network_write_process_memory(hProcess: THandle; const lpBaseAddress: Pointer; lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesWritten: ptruint): BOOL; stdcall;

function network_virtual_query_ex(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
function network_virtual_protect_ex(hProcess: THandle; lpAddress: Pointer; dwSize, flNewProtect: DWORD; var OldProtect: DWORD): BOOL; stdcall;

function network_open_process(dwDesiredAccess:DWORD; bInheritHandle:WINBOOL; dwProcessId:DWORD):HANDLE; stdcall;
function network_create_toolhelp32_snapshot(dwFlags, th32ProcessID: DWORD): HANDLE; stdcall;
function network_process32_first(hSnapshot: HANDLE; var lppe: PROCESSENTRY32): BOOL; stdcall;
function network_process32_next(hSnapshot: HANDLE; var lppe: PROCESSENTRY32): BOOL; stdcall;

function network_module32_first(hSnapshot: HANDLE; var lpme: MODULEENTRY32): BOOL; stdcall;
function network_module32_next(hSnapshot: HANDLE; var lpme: MODULEENTRY32): BOOL; stdcall;

function network_close_handle(handle: THandle):WINBOOL; stdcall;
function network_set_breakpoint(handle: THandle; threadid: integer; debug_register: integer; address: PtrUInt; bptype: integer; bpsize: integer): boolean;
function network_remove_breakpoint(handle: THandle; threadid: integer; debug_register: integer; was_watchpoint: boolean): boolean;

function network_get_region_info(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD; var mapsline: string): DWORD; stdcall;

implementation

{$ifndef jni}
uses networkConfig, syncobjs2, plugin, controls;
{$endif}

resourcestring
  rs_no_connection = 'No connection';
  rs_invalid_ceserver_version = 'Invalid ceserver version. ( %s)';

threadvar connection: tce_connection;

var thread_manager_is_hooked: boolean = false;
    oldendthread: TEndThreadHandler;
    quit_question_active: boolean;

function getConnection: tce_connection;
var s: string;
begin

  result := nil;
  if quit_question_active then exit(nil);

  if {$ifndef jni}networkconfig.{$endif}host.s_addr <> 0 then
  begin

    if (connection = nil) or (not connection.connected) then
    begin
      OutputDebugString('connection=nil. creating');
      disconnect;

      connection := tce_connection.create;
      if connection.connected then
      begin
        result := connection;

        {$ifdef THREADNAMESUPPORT}
        if connection <> nil then
        begin
          s := getthreadname;
          if s <> '' then
            connection.set_connection_name(s);
        end;
        {$endif}
      end
      else
      begin

        if MainThreadID = GetCurrentThreadId then
        begin

          quit_question_active := true;
          if MessageDlg('The ceserver seems to be gone. Stop trying to reconnect?', mtConfirmation, [mbyes, mbno], 0) = mryes then
            networkconfig.host.s_addr := 0;

          quit_question_active := false;

        end;

        OutputDebugString('connection.connected=false');
      end;

    end
    else
    begin

      result := connection;
    end;

  end;
end;

procedure disconnect;
begin
  if connection <> nil then
    freeandnil(connection);
end;

function network_close_handle(handle: THandle):WINBOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.CloseHandle(handle)
  else
    result := false;
end;

function network_virtual_query_ex_start_cache(hProcess: THandle; flags: dword): boolean;
begin
  if getConnection <> nil then
    result := connection.virtual_query_ex_start_cache(hProcess, flags)
  else
    result := false;
end;

procedure network_virtual_query_ex_end_cache(hProcess: THandle);
begin
  if getConnection <> nil then
    connection.virtual_query_ex_end_cache(hProcess);
end;

function network_process32_next(hSnapshot: HANDLE; var lppe: PROCESSENTRY32): BOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.Process32Next(hSnapshot, lppe)
  else
    result := FALSE;
end;

function network_process32_first(hSnapshot: HANDLE; var lppe: PROCESSENTRY32): BOOL; stdcall;
begin

  if getConnection <> nil then
    result := connection.Process32First(hSnapshot, lppe)
  else
    result := FALSE;
end;

function network_module32_next(hSnapshot: HANDLE; var lpme: MODULEENTRY32): BOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.Module32Next(hSnapshot, lpme)
  else
    result := FALSE;
end;

function network_module32_first(hSnapshot: HANDLE; var lpme: MODULEENTRY32): BOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.Module32First(hSnapshot, lpme)
  else
    result := FALSE;
end;

function network_thread32_next(hSnapshot: HANDLE; var lpte: THREADENTRY32): BOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.Thread32Next(hSnapshot, lpte)
  else
    result := FALSE;
end;

function network_thread32_first(hSnapshot: HANDLE; var lpte: THREADENTRY32): BOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.Thread32First(hSnapshot, lpte)
  else
    result := FALSE;
end;

function network_create_toolhelp32_snapshot(dwFlags, th32ProcessID: DWORD): HANDLE; stdcall;
begin
  if getConnection <> nil then
    result := connection.CreateToolhelp32Snapshot(dwflags, th32ProcessId)
  else
    result := INVALID_HANDLE_VALUE;
end;

function network_set_breakpoint(handle: THandle; threadid: integer; debug_register: integer; address: PtrUInt; bptype: integer; bpsize: integer): boolean;
begin
  if getConnection <> nil then
    result := connection.SetBreakpoint(handle, threadid, debug_register, address, bptype, bpsize)
  else
    result := FALSE;
end;

function network_remove_breakpoint(handle: THandle; threadid: integer; debug_register: integer; was_watchpoint: boolean): boolean;
begin
  if getConnection <> nil then
    result := connection.remove_breakpoint(handle, threadid, debug_register, was_watchpoint)
  else
    result := FALSE;
end;

function network_read_process_memory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesRead: ptruint): BOOL; stdcall;
var a, b: dword;
    c, d: ptruint;
begin

  if getConnection <> nil then
  begin

    result := connection.readProcessMemory(hProcess, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesRead);
    if (not result) and (not connection.connected) and (getConnection <> nil) then
    begin

      a := nsize div 2;
      b := nsize-a;
      c := 0;
      d := 0;

      result := connection.readProcessMemory(hProcess, lpBaseAddress, lpBuffer, a, c);

      if result and (b>0) and (c>0) then
      begin
        result := connection.readProcessMemory(hProcess, pointer(ptruint(lpBaseAddress)+a), pointer(ptruint(lpBuffer)+a), b, d);

      end;

      if @lpNumberOfBytesRead <> nil then
        lpNumberOfBytesRead := c+d;
    end;

  end
  else
    result := false;

end;

function network_write_process_memory(hProcess: THandle; const lpBaseAddress: Pointer; lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesWritten: ptruint): BOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.writeProcessMemory(hProcess, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesWritten)
  else
    result := false;
end;

function network_get_region_info(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD; var mapsline: string): DWORD; stdcall;
begin
  if getConnection <> nil then
    result := connection.get_region_info(hProcess, lpAddress, lpBuffer, dwLength, mapsline)
  else
    result := 0;
end;

function network_virtual_query_ex(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
begin
  if getConnection <> nil then
    result := connection.VirtualQueryEx(hProcess, lpAddress, lpBuffer, dwLength)
  else
    result := 0;
end;

function network_virtual_alloc_ex(hProcess: THandle; lpAddress: Pointer; dwSize, flAllocationType: DWORD; flProtect: DWORD): Pointer; stdcall;
begin
  if getconnection <> nil then
    result := connection.VirtualAllocEx(hProcess, lpAddress, dwSize, flAllocationType, flProtect)
  else
    result := nil;
end;

function network_virtual_free_ex(hProcess: HANDLE; lpAddress: LPVOID; dwSize: SIZE_T; dwFreeType: DWORD): BOOL; stdcall;
begin
  if getconnection <> nil then
    result := connection.VirtualFreeEx(hProcess, lpAddress, dwSize, dwFreeType)
  else
    result := FALSE;
end;

function network_create_remote_thread(hProcess: THandle; lpThreadAttributes: Pointer; dwStackSize: DWORD; lpStartAddress: TFNThreadStartRoutine; lpParameter: Pointer;  dwCreationFlags: DWORD; var lpThreadId: DWORD): THandle; stdcall;
begin
  if getconnection <> nil then
    result := connection.CreateRemoteThread(hProcess, lpThreadAttributes, dwStackSize, lpStartAddress, lpParameter, dwCreationFlags, lpThreadId)
  else
    result := 0;
end;

function network_open_process(dwDesiredAccess:DWORD; bInheritHandle:WINBOOL; dwProcessId:DWORD):HANDLE; stdcall;
begin
  if getConnection <> nil then
    result := connection.OpenProcess(dwDesiredAccess, bInheritHandle, dwProcessId)
  else
    result := 0;
end;

function network_version(var name: string): integer;
begin
  if getConnection <> nil then
    result := connection.getVersion(name)
  else
  begin
    result := -1;
    name := rs_no_connection;
  end;
end;

procedure EndThread(ExitCode : DWord);
begin
  if connection <> nil then
    freeandnil(connection);

  oldendthread(ExitCode);
end;

function network_virtual_protect_ex(hProcess: THandle; lpAddress: Pointer; dwSize, flNewProtect: DWORD; var OldProtect: DWORD): BOOL; stdcall;
begin
  if getConnection <> nil then
    result := connection.VirtualProtectEx(hProcess, lpAddress, dwSize, flNewProtect, oldprotect)
  else
    result := false;
end;

procedure apply_network_api_pointers;
begin
  newkernelhandler.OpenProcess := @network_open_process;
  newkernelhandler.read_process_memory_actual := @network_read_process_memory;
  newkernelhandler.write_process_memory_actual := @network_write_process_memory;
  newkernelhandler.VirtualProtectEx := @network_virtual_protect_ex;
  newkernelhandler.virtual_query_ex_actual := @network_virtual_query_ex;
  newkernelhandler.CreateToolhelp32Snapshot := @network_create_toolhelp32_snapshot;
  newkernelhandler.Process32First := @network_process32_first;
  newkernelhandler.Process32Next := @network_process32_next;
  newkernelhandler.Module32First := @network_module32_first;
  newkernelhandler.Module32Next := @network_module32_next;
  newkernelhandler.Thread32First := @network_thread32_first;
  newkernelhandler.Thread32Next := @network_thread32_next;
  newkernelhandler.closehandle := @network_close_handle;

  newkernelhandler.VirtualAllocEx := @network_virtual_alloc_ex;
  newkernelhandler.VirtualFreeEx := @network_virtual_free_ex;
  newkernelhandler.CreateRemoteThread := @network_create_remote_thread;

  newkernelhandler.get_region_info := @network_get_region_info;

  newkernelhandler.virtual_query_ex_start_cache := @network_virtual_query_ex_start_cache;
  newkernelhandler.virtual_query_ex_end_cache := @network_virtual_query_ex_end_cache;
end;

var old_api_pointer_change: TNotifyEvent;
procedure network_api_pointer_change(sender: TObject);
begin
  apply_network_api_pointers;
end;

procedure initialize_network_interface;
var tm: TThreadManager;
    versionname: string;

    m: TMethod;
begin

  OutputDebugString('InitializeNetworkInterface');

  if network_version(versionname)<6 then
  begin
    if MainThreadID = GetCurrentThreadId then
      messageDlg(format(rs_invalid_ceserver_version, [versionname]), mterror, [mbok], 0);

    exit;
  end;

  if not thread_manager_is_hooked then
  begin
    GetThreadManager(tm);

    oldendthread := tm.EndThread;
    tm.EndThread := @EndThread;

    SetThreadManager(tm);

    thread_manager_is_hooked := true;
  end;

  apply_network_api_pointers;
  old_api_pointer_change := on_api_pointer_change;

  m.Code := @network_api_pointer_change;
  m.Data := nil;
  on_api_pointer_change := tnotifyevent(m);

end;

end.
