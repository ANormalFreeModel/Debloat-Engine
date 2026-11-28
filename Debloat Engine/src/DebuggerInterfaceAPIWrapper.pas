unit DebuggerInterfaceAPIWrapper;

{$mode delphi}

interface

uses
  Classes, SysUtils, {$ifdef windows}windows,{$endif} debuggerinterface, newkernelhandler{$ifdef darwin}, macport, macportdefines{$endif};

function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
function SetThreadContext(hThread: THandle; const lpContext: TContext;
  is_frozen_thread: boolean = False): BOOL; overload;
function SetThreadContext(hThread: THandle; const lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL; overload;
function SetThreadContext(hThread: THandle; const lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL; overload;
function SetThreadContext(hThread: THandle; lpContext: pointer;
  is_frozen_thread: boolean = False): BOOL; overload;
function GetThreadContext(hThread: THandle; var lpContext: TContext;
  is_frozen_thread: boolean = False): BOOL; overload;
function GetThreadContext(hThread: THandle; var lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL; overload;
function GetThreadContext(hThread: THandle; var lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL; overload;
function GetThreadContext(hThread: THandle; lpContext: pointer;
  is_frozen_thread: boolean = False): BOOL; overload;
function get_thread_context_arm(hThread: THandle; var lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL;
function set_thread_context_arm(hThread: THandle; const lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL;
function get_thread_context_arm64(hThread: THandle; var lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL;
function set_thread_context_arm64(hThread: THandle; const lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL;

function DebugActiveProcess(dwProcessId: DWORD): WINBOOL;
function DebugActiveProcessStop(dwProcessID: DWORD): WINBOOL;

var
  current_debugger_interface: t_debugger_interface;

implementation

uses CEDebugger;

function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.WaitForDebugEvent(lpDebugEvent, dwMilliseconds)
  else
    Result := False;
end;

function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.ContinueDebugEvent(dwProcessID, dwThreadID,
      dwContinueStatus)
  else
    Result := False;
end;

function SetThreadContext(hThread: THandle; const lpContext: TContext;
  is_frozen_thread: boolean = False): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.SetThreadContext(hThread, lpContext, is_frozen_thread)
  else
    Result := NewKernelHandler.SetThreadContext(hThread, lpcontext);
end;

function SetThreadContext(hThread: THandle; lpContext: pointer;
  is_frozen_thread: boolean = False): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.SetThreadContext(hThread, lpContext, is_frozen_thread)
  else
    Result := NewKernelHandler.SetThreadContext(hThread, PContext(lpcontext)^);

end;

function SetThreadContext(hThread: THandle; const lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL;
begin
  Result := set_thread_context_arm(hThread, lpContext, is_frozen_thread);
end;

function SetThreadContext(hThread: THandle; const lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL;
begin
  Result := set_thread_context_arm64(hThread, lpContext, is_frozen_thread);
end;

function get_thread_context_arm(hThread: THandle; var lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.get_thread_context_arm(hThread, lpContext, is_frozen_thread)
  else
    Result := False;
end;

function set_thread_context_arm(hThread: THandle; const lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.set_thread_context_arm(hThread, lpContext, is_frozen_thread)
  else
    Result := False;
end;

function get_thread_context_arm64(hThread: THandle; var lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.get_thread_context_arm64(hThread,
      lpContext, is_frozen_thread)
  else
  begin
    {$ifdef darwin}
    result:=macport.get_thread_context_arm64(hThread, lpContext);
    {$else}
    Result := False;
    {$endif}

  end;
end;

function set_thread_context_arm64(hThread: THandle; const lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.set_thread_context_arm64(hThread,
      lpContext, is_frozen_thread)
  else
  begin
    {$ifdef darwin}
    result:=macport.set_thread_context_arm64(hThread, lpContext);
    {$else}
    Result := False;
    {$endif}
  end;
end;

function GetThreadContext(hThread: THandle; var lpContext: TContext;
  is_frozen_thread: boolean = False): BOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.GetThreadContext(hThread, lpContext, is_frozen_thread)
  else
    Result := NewKernelHandler.GetThreadContext(hThread, lpContext);
end;

function GetThreadContext(hThread: THandle; lpContext: pointer;
  is_frozen_thread: boolean = False): BOOL; overload;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.GetThreadContext(hThread, lpContext, is_frozen_thread)
  else
    Result := NewKernelHandler.GetThreadContext(hThread, PContext(lpContext)^);
end;

function GetThreadContext(hThread: THandle; var lpContext: TARMCONTEXT;
  is_frozen_thread: boolean = False): BOOL; overload;
begin
  Result := get_thread_context_arm(hThread, lpContext, is_frozen_thread);
end;

function GetThreadContext(hThread: THandle; var lpContext: TARM64CONTEXT;
  is_frozen_thread: boolean = False): BOOL; overload;
begin
  Result := get_thread_context_arm64(hThread, lpContext, is_frozen_thread);
end;

function DebugActiveProcess(dwProcessId: DWORD): WINBOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.DebugActiveProcess(dwProcessID)
  else
    Result := False;
end;

function DebugActiveProcessStop(dwProcessID: DWORD): WINBOOL;
begin
  if current_debugger_interface <> nil then
    Result := current_debugger_interface.DebugActiveProcessStop(dwProcessID)
  else
  {$ifdef windows}
    result:=cedebugger.DebugActiveProcessStop(dwProcessID);
    {$else}
    Result := False;
  {$endif}
end;

end.
