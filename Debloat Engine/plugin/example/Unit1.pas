unit Unit1;

{$MODE Delphi}

interface

uses Windows, SysUtils, Forms, StdCtrls, ExtCtrls;

type
  Tfunction1 = record
    Name: pchar;
    callbackroutine: pointer;
  end;

type
  t_function3 = record
    callbackroutine: pointer;
  end;

type
  p_function1 = ^TFunction1;

type
  p_function2 = ^TFunction1;

type
  p_function3 = ^t_function3;

type
  p_function4 = ^t_function3;

type
  p_function5 = ^t_function3;

type
  Tce_showmessage = procedure(s: pchar); stdcall;

type
  Tce_registerfunction = function(pluginid, functiontype: integer; init: pointer): integer; stdcall;

type
  Tce_unregisterfunction = function(pluginid, functionid: integer): boolean; stdcall;

type
  tce_auto_assembler = function(s: pchar): boolean; stdcall;

type
  tce_get_main_window_handle = function: thandle; stdcall;

type
  t_read_process_memory = function(hProcess: THandle; const lpBaseAddress: Pointer;
    lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: DWORD): BOOL; stdcall;

type
  t_write_process_memory = function(hProcess: THandle; const lpBaseAddress: Pointer;
    lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: DWORD): BOOL; stdcall;

type
  t_get_process_name_from_pe_process = function(peprocess: dword;
    buffer: pchar; buffersize: dword): integer; stdcall;

type
  t_open_process = function(dwDesiredAccess: DWORD; bInheritHandle: BOOL;
    dwProcessId: DWORD): THandle; stdcall;

type
  t_plugin_version = record
    version: integer;
    pluginname: pchar;
  end;

type
  t_exported_functions = record
    sizeof_t_exported_functions: integer;
    ShowMessage: Tce_showmessage;
    registerfunction: Tce_registerfunction;
    unregisterfunction: Tce_unregisterfunction;
    opened_process_id: ^dword;
    opened_process_handle: ^thandle;

    get_main_window_handle: pointer;
    auto_assemble: pointer;
    assembler: pointer;
    disassembler: pointer;
    change_registers_at_address: pointer;
    inject_dll: pointer;
    freeze_mem: pointer;
    unfreezemem: pointer;
    fixmem: pointer;
    processlist: pointer;
    reloadsettings: pointer;
    get_address_from_pointer: pointer;

    ReadProcessMemory: pointer;
    WriteProcessMemory: pointer;
    GetThreadContext: pointer;
    SetThreadContext: pointer;
    SuspendThread: pointer;
    ResumeThread: pointer;
    OpenProcess: pointer;
    WaitForDebugEvent: pointer;
    ContinueDebugEvent: pointer;
    DebugActiveProcess: pointer;
    stop_debugging: pointer;
    stop_register_change: pointer;
    VirtualProtect: pointer;
    VirtualProtectEx: pointer;
    VirtualQueryEx: pointer;
    VirtualAllocEx: pointer;
    CreateRemoteThread: pointer;
    OpenThread: pointer;
    GetPEProcess: pointer;
    GetPEThread: pointer;
    GetThreadsProcessOffset: pointer;
    GetThreadListEntryOffset: pointer;
    get_processname_offset: pointer;
    GetDebugportOffset: pointer;
    GetPhysicalAddress: pointer;
    protect_me: pointer;
    GetCR4: pointer;
    GetCR3: pointer;
    set_cr3: pointer;
    GetSDT: pointer;
    GetSDTShadow: pointer;
    set_alternate_debug_method: pointer;
    get_alternate_debug_method: pointer;
    DebugProcess: pointer;
    change_reg_on_bp: pointer;
    retrieve_debug_data: pointer;
    StartProcessWatch: pointer;
    WaitForProcessListData: pointer;
    GetProcessNameFromID: pointer;
    GetProcessNameFromPEProcess: pointer;
    kernel_open_process: pointer;
    kernel_read_process_memory: pointer;
    kernel_write_process_memory: pointer;
    kernel_virtual_alloc_ex: pointer;
    IsValidHandle: pointer;
    GetIDTCurrentThread: pointer;
    GetIDTs: pointer;
    MakeWritable: pointer;
    GetLoadedState: pointer;
    DBKSuspendThread: pointer;
    DBKResumeThread: pointer;
    DBKSuspendProcess: pointer;
    DBKResumeProcess: pointer;
    KernelAlloc: pointer;
    GetKProcAddress: pointer;
    CreateToolhelp32Snapshot: pointer;
    Process32First: pointer;
    Process32Next: pointer;
    Thread32First: pointer;
    Thread32Next: pointer;
    Module32First: pointer;
    Module32Next: pointer;
    Heap32ListFirst: pointer;
    Heap32ListNext: pointer;

    mainform: pointer;
    memory_browser: pointer;
  end;

type
  p_exported_functions = ^t_exported_functions;

type
  TDWordArray = array[0..0] of DWord;
  PDWordArray = ^TDWordArray;

type
  t_selected_record = record
    interpretedaddress: pchar;
    address: dword;
    is_pointer: boolean;
    countoffsets: integer;
    offsets: PDWordArray;
    description: pchar;
    valuetype: byte;
    size: byte;
  end;

type
  p_selected_record = ^t_selected_record;

function GetVersion(var plugin_version: t_plugin_version; sizeofpluginversion: integer): BOOL;
  stdcall;
function InitializePlugin(exported_functions: p_exported_functions; pluginid: dword): BOOL; stdcall;
function DisablePlugin: BOOL; stdcall;

implementation

var
  versionname: pchar;
  ce_exported: t_exported_functions;

var
  processwatchevent: integer;

procedure processwatcher_event(processid: DWORD; peprocess: DWORD); stdcall;
var
  pname: pchar;
  h: thandle;
begin
  getmem(pname, 100);
  t_get_process_name_from_pe_process(ce_exported.GetProcessNameFromPEProcess^)(peprocess, pname, 100);

  if (pname = 'winmine.exe') then
  begin
    h := t_open_process(ce_exported.OpenProcess^)(PROCESS_ALL_ACCESS, False, processid);

    ce_exported.opened_process_id^ := processid;
    ce_exported.opened_process_handle^ := h;

    messageboxa(0, pname, 'bla', mb_ok);
  end;

end;

function GetVersion(var plugin_version: t_plugin_version; sizeofpluginversion: integer): BOOL;
  stdcall;
var
  s: string;
begin
  Result := False;
  if sizeofpluginversion <> sizeof(t_plugin_version) then exit;

  s := 'Test plugin for ce';
  getmem(versionname, length(s) + 1);
  copymemory(versionname, @s[1], length(s));
  versionname[length(s)] := #0;

  plugin_version.version := 1;
  plugin_version.pluginname := VersionName;

  Result := True;
end;

function InitializePlugin(exported_functions: p_exported_functions; pluginid: dword): BOOL; stdcall;
var
  f: p_function3;
begin

  ce_exported := exported_functions^;

  ce_exported.ShowMessage(
    'test. This was called from ce''s showmessage. (Not really usefull, but it works)');

  getmem(f, sizeof(t_function3));
  f.callbackroutine := pointer(@processwatcher_event);

  processwatchevent := ce_exported.registerfunction(pluginid, 3, f);
  if processwatchevent = -1 then
    ce_exported.ShowMessage('Failed registering the processwatcher event registerfunction');

  freemem(f);
  Result := True;
end;

function DisablePlugin: BOOL; stdcall;
begin
  messagebox(0, 'DisablePlugin Called', 'Example plugin', mb_ok);
  Result := True;
end;

end.
