unit pluginconfig;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

interface

uses Windows, SysUtils, cepluginsdk, Contnrs, syncobjs, StrUtils,
  Classes, lua, lauxlib, lualib;

function CEPlugin_GetVersion(var plugin_version: t_plugin_version;
  sizeofpluginversion: integer): BOOL; stdcall;
function CEPlugin_InitializePlugin(exported_functions: p_exported_functions;
  pluginid: dword): BOOL; stdcall;
function CEPlugin_DisablePlugin: BOOL; stdcall;

function GetModuleFileNameEx(hProcess: HANDLE; hModule: HMODULE; lpFilename: pchar;
  nSize: DWORD): DWORD; stdcall; external 'psapi.dll' name 'GetModuleFileNameExA';

type
  PHModule = ^HModule;

type
  t_create_remote_thread = function(hProcess: THandle; lpThreadAttributes: Pointer;
    dwStackSize: DWORD; lpStartAddress: TFNThreadStartRoutine; lpParameter: Pointer;
    dwCreationFlags: DWORD; var lpThreadId: DWORD): THandle; stdcall;

type
  TVirtualAllocEx = function(hProcess: THandle; lpAddress: Pointer;
    dwSize, flAllocationType: DWORD; flProtect: DWORD): Pointer; stdcall;

var
  versionname: pchar;
  ce_exported: t_exported_functions;
  lua_vm: Plua_State;
  thispluginid: integer;

  original_crt: t_create_remote_thread;
  original_vae: TVirtualAllocEx;
  ModuleBase: pointer;

  isWow64Process: function(processhandle: THandle; var isWow: BOOL): BOOL; stdcall;

function force_module(path: string): boolean;

implementation

function my_virtual_alloc_ex(hProcess: THandle; lpAddress: Pointer;
  dwSize, flAllocationType: DWORD; flProtect: DWORD): Pointer; stdcall;
begin
  Result := original_vae(hProcess, lpAddress, dwSize, flAllocationType, flProtect);

  if (ModuleBase = nil) and (dwSize > 4096) and (hProcess <> -1) then
    modulebase := Result;
end;

function my_create_remote_thread(hProcess: THandle; lpThreadAttributes: Pointer;
  dwStackSize: DWORD; lpStartAddress: TFNThreadStartRoutine; lpParameter: Pointer;
  dwCreationFlags: DWORD; var lpThreadId: DWORD): THandle; stdcall;
var
  base: PtrUInt;
  path: pchar;
  br: ptruint;
  script: TStringList;
  success: boolean;

  header: PImageDosHeader;
  ImageNTHeader: PImageNtHeaders;

  entrypoint: ptruint;
begin

  base := ptruint(lpStartAddress) and $fffffffffffff000;

  getmem(path, MAX_PATH);

  if ReadProcessMemory(ce_exported.opened_process_handle^, pointer(base), path, MAX_PATH, br) then
  begin
    if FileExists(path) then
    begin

      ModuleBase := nil;

      original_vae := TVirtualAllocEx(ce_exported.VirtualAllocEx^);
      TVirtualAllocEx(ce_exported.VirtualAllocEx^) := @my_virtual_alloc_ex;

      success := force_module(path);

      TVirtualAllocEx(ce_exported.VirtualAllocEx^) := original_vae;

      if success and (modulebase <> nil) then
      begin

        getmem(header, 4096);
        if ReadProcessMemory(ce_exported.opened_process_handle^, modulebase, header, 4096, br) then
        begin
          if header.e_magic = IMAGE_DOS_SIGNATURE then
          begin
            if header._lfanew < 4096 then
            begin
              ImageNTHeader := PImageNtHeaders(ptruint(header) + header._lfanew);

              entrypoint := ptruint(modulebase) + ImageNTHeader.OptionalHeader.AddressOfEntryPoint;
              if entrypoint > base then
              begin

                script := TStringList.Create;
                script.add('alloc(dllentry,1024)');
                script.Add('createThread(dllentry)');
                script.add('');
                script.add('dllentry:');
                script.add('push 0');
                script.add('push 1');
                script.add('push ' + inttohex(ptruint(modulebase), 8));
                script.add('call ' + inttohex(entrypoint, 8));
                script.add('ret');

                ce_exported.auto_assemble(PChar(script.Text));

                script.Free;
              end;
            end;

          end;
        end;
      end;

      script := TStringList.Create;
      script.Add(IntToHex(ptruint(lpStartAddress), 8) + ':');
      if success then
        script.add('mov eax,1')
      else
        script.add('mov eax,2');

      script.add('ret');
      ce_exported.auto_assemble(PChar(script.Text));

      script.Free;
    end;
  end;

  freemem(path);

  Result := original_crt(hProcess, lpThreadAttributes, dwStackSize, lpStartAddress,
    lpParameter, dwCreationFlags, lpThreadId);

end;

function force_module(path: string): boolean;
var
  exportlist: pchar;
  i, j: integer;
  maxsize: integer;

  exlist: TStringList;
  r: TStringList;
  symbolname, address: string;
  s: string;
  mname: string;
  is64bit: boolean;
begin
  Result := False;

  mname := ExtractFileName(path);
  maxsize := 64 * 1024;
  getmem(exportlist, maxsize);
  if ce_exported.loadModule(PChar(path), exportlist, @maxsize) then
  begin

    exportlist[maxsize] := #0;

    exlist := TStringList.Create;
    exlist.Text := exportlist;

    r := TStringList.Create;

    for i := 0 to exlist.Count - 1 do
    begin
      s := exlist[i];

      j := Pos(' - ', s);
      if j <> 0 then
      begin
        address := '0x' + copy(s, 1, j);
        symbolname := copy(s, j + 3, length(s));

        r.Add('unregisterSymbol([[' + symbolname + ']])');
        r.Add('unregisterSymbol([[' + mname + '!' + symbolname + ']])');
        r.Add('unregisterSymbol([[' + ChangeFileExt(mname, '') + '.' + symbolname + ']])');

        r.Add('registerSymbol([[' + symbolname + ']], ' + address + ')');
        r.Add('registerSymbol([[' + mname + '!' + symbolname + ']], ' + address + ')');
        r.Add('registerSymbol([[' + ChangeFileExt(mname, '') + '.' + symbolname + ']], ' + address + ')');
      end;

    end;

    s := r.Text;

    lua_dostring(lua_vm, PChar(s));

    Result := True;

    r.Free;
    exlist.Free;

  end
  else
    ce_exported.ShowMessage(PChar('Failure loading module: ' + path));

  freemem(exportlist);
end;

function lua_force_module(L: PLua_State): integer; cdecl;
var
  parameters: Qword;
  p: string;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 1 then
    begin
      p := lua_tostring(L, 1);
      lua_pop(L, parameters);

      lua_pushboolean(L, force_module(p));

      Result := 1;
    end;
  except

    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function CEPlugin_GetVersion(var plugin_version: t_plugin_version;
  sizeofpluginversion: integer): BOOL; stdcall;
var
  s: string;
begin
  Result := False;
  if sizeofpluginversion <> sizeof(t_plugin_version) then exit;

  s := 'Forced Injection: Replaces the normal dll injector with a manual load version';

  getmem(versionname, length(s) + 1);
  copymemory(versionname, @s[1], length(s));
  versionname[length(s)] := #0;

  plugin_version.version := plugin_version_sdk;
  plugin_version.pluginname := VersionName;

  Result := True;
end;

function CEPlugin_InitializePlugin(exported_functions: p_exported_functions;
  pluginid: dword): BOOL; stdcall;
var
  script: TStringList;
  originalpid: dword;
  s: pchar;
  s2: string;
  z: pointer;
  z2: ptruint;
begin
  ce_exported := exported_functions^;
  thispluginid := pluginid;

  lua_vm := ce_exported.get_lua_state();

  IsWow64Process := GetProcAddress(GetModuleHandle('kernel32.dll'), 'IsWow64Process');

  lua_register(lua_vm, 'forceModule', lua_force_module);

  original_crt := t_create_remote_thread(ce_exported.CreateRemoteThread^);
  t_create_remote_thread(ce_exported.CreateRemoteThread^) := @my_create_remote_thread;

  lua_dostring(lua_vm, 'reinitializeSymbolhandler()');

  Result := True;
end;

function CEPlugin_DisablePlugin: BOOL; stdcall;
begin
  Result := True;
end;

end.
