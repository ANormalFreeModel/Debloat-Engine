unit WindowsDebugger;

{$mode delphi}

interface

{$ifdef windows}

uses
  Classes, SysUtils, DebuggerInterface, windows, cefuncproc,newkernelhandler,
  symbolhandler, dialogs;

type
  t_windows_debugger_interface=class(t_debugger_interface)
  public

    function WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL; override;
    function ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL; override;
    function SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean=false): BOOL; override;
    function GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean=false): BOOL; override;
    function DebugActiveProcess(dwProcessId: DWORD): WINBOOL; override;
    function DebugActiveProcessStop(dwProcessID: DWORD): BOOL; override;
    function can_use_ipt: boolean; override;
    constructor create;
end;

{$endif}

implementation

{$ifdef windows}
uses autoassembler, pluginexports, CEDebugger, DebugHelper, processhandlerunit;

resourcestring
  rs_error_attaching_the_windows_debugger = 'Error attaching the windows debugger: '
    +'%s';

constructor t_windows_debugger_interface.create;
begin
  inherited create;
  f_debugger_capabilities:=f_debugger_capabilities+[dbc_software_breakpoint, dbc_hardware_breakpoint, dbc_exception_breakpoint, dbc_break_on_entry];
  name:='Windows Debugger';

  fmax_shared_breakpoint_count:=4;
end;

function t_windows_debugger_interface.WaitForDebugEvent(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL;
begin
  result:=newkernelhandler.WaitForDebugEvent(lpDebugEvent, dwMilliseconds);
end;

function t_windows_debugger_interface.ContinueDebugEvent(dwProcessId: DWORD; dwThreadId: DWORD; dwContinueStatus: DWORD): BOOL;
begin
  result:=newkernelhandler.ContinueDebugEvent(dwProcessId, dwThreadId, dwContinueStatus);
end;

function t_windows_debugger_interface.SetThreadContext(hThread: THandle; const lpContext: TContext; is_frozen_thread: Boolean=false): BOOL;
begin
  result:=newkernelhandler.SetThreadContext(hThread, lpContext);
end;

function t_windows_debugger_interface.GetThreadContext(hThread: THandle; var lpContext: TContext; is_frozen_thread: Boolean=false):BOOL;
begin
  result:=newkernelhandler.GetThreadContext(hThread, lpContext);
end;

function t_windows_debugger_interface.can_use_ipt: boolean;
begin
  result:=true;
end;

function t_windows_debugger_interface.DebugActiveProcessStop(dwProcessID: DWORD): BOOL;
begin
  if assigned(CEDebugger.DebugActiveProcessStop) then
    result:=CEDebugger.DebugActiveProcessStop(dwProcessID)
  else
    result:=false;
end;

function t_windows_debugger_interface.DebugActiveProcess(dwProcessId: DWORD): WINBOOL;
var d: tstringlist;
begin

  if processhandler.processid<>dwProcessId then
  begin
    processhandler.processid:=dwProcessID;
    Open_Process;

    symhandler.reinitialize;
    symhandler.waitforsymbolsloaded(true);
  end;

  if prevent_debugger_detection then
  begin
    d:=tstringlist.create;
    try
      d.Add('IsDebuggerPresent:');
      d.add('xor eax,eax');
      d.add('ret');
      try
        auto_assemble(d,false);
      except
      end;

    finally
      d.free;
    end;
  end;

  result:=newkernelhandler.DebugActiveProcess(dwProcessId);

  if not result then
    f_error_string:=Format(rs_error_attaching_the_windows_debugger, [inttostr(
      getlasterror)])
  else
    symhandler.reinitialize;

end;

{$endif}

end.
