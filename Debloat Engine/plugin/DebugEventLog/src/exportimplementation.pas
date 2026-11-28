unit exportimplementation;

{$MODE Delphi}

interface

uses Windows, SysUtils, Forms, ExtCtrls, cepluginsdk;

function GetVersion(var plugin_version: t_plugin_version; sizeofpluginversion: integer): BOOL;
  stdcall;
function InitializePlugin(exported_functions: p_exported_functions; pluginid: dword): BOOL; stdcall;
function DisablePlugin: BOOL; stdcall;

var
  versionname: pchar;
  ce_exported: t_exported_functions;
  thispluginid: integer;

implementation

uses frmEventLogUnit;

function Menuitemclick(disassembleraddress: Pptruint; selected_disassembler_address: Pptruint;
  hexviewaddress: pptruint): BOOL; stdcall;
begin
  if frm_event_log = nil then
  begin
    t_controlwindow_thread.Create(False);
  end
  else
  begin
    SetForegroundWindow(frm_event_log.Handle);
  end;

  Result := False;
end;

function menuitemclick_from_disassembler(selected_address: pptruint): BOOL; stdcall;
begin
  Result := Menuitemclick(0, selected_address, selected_address);
end;

function GetVersion(var plugin_version: t_plugin_version; sizeofpluginversion: integer): BOOL;
  stdcall;
var
  s: string;
begin
  Result := False;
  if sizeofpluginversion <> sizeof(t_plugin_version) then exit;

  s := 'Basic debug event list for CE v6.0+';
  getmem(versionname, length(s) + 1);
  copymemory(versionname, @s[1], length(s));
  versionname[length(s)] := #0;

  plugin_version.version := plugin_version_sdk;
  plugin_version.pluginname := VersionName;

  Result := True;
end;

function InitializePlugin(exported_functions: p_exported_functions; pluginid: dword): BOOL; stdcall;
var
  init, init2: Tfunction1;
begin
  ce_exported := exported_functions^;
  thispluginid := pluginid;

  init.callbackroutine := @Menuitemclick;
  init.Name := 'View debug events';
  init.shortcut := 'Shift+Ctrl+D';

  init2.callbackroutine := @menuitemclick_from_disassembler;
  init2.Name := 'View debug events';
  init2.shortcut := nil;
  ce_exported.registerfunction(thispluginid, pt_memory_view, @init);
  ce_exported.registerfunction(thispluginid, pt_disassembler_context, @init2);

  Result := True;
end;

function DisablePlugin: BOOL; stdcall;
begin
  if frm_event_log <> nil then frm_event_log.Close;
  Result := True;
end;

end.
