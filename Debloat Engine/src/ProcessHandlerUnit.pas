unit ProcessHandlerUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  {$ifndef jni}LCLIntf, {$endif}
  newkernelhandler, Classes, SysUtils;

type
  t_system_architecture = (arch_x86 = 0, arch_arm = 1);
  t_operatingsystem_abi = (abi_windows = 0, abi_system_v = 1);

type
  t_process_handler = class
  private
    f_is64bit: boolean;
    f_is_android: boolean;
    fprocesshandle: THandle;
    fpointersize: integer;
    f_system_architecture: t_system_architecture;
    f_osabi: t_operatingsystem_abi;
    f_hex_digit_preference: integer;
    procedure set_is64bit(state: boolean);
    procedure setProcessHandle(processhandle: THandle);
  public
    processid: dword;

    procedure Open;
    function is_network: boolean;
    procedure override_pointer_size(newsize: integer);

    property is64Bit: boolean read f_is64bit write set_is64bit;
    property is_android: boolean read f_is_android;
    property pointersize: integer read fPointersize;
    property processhandle: THandle read fProcessHandle write setProcessHandle;
    property system_architecture: t_system_architecture
      read f_system_architecture write f_system_architecture;
    property OSABI: t_operatingsystem_abi read f_osabi;
    property hexdigitpreference: integer read f_hex_digit_preference;
  end;

var
  processhandler: t_process_handler;

function processhandle: THandle; inline;
function processid: dword; inline;

implementation

{$ifdef jni}
uses networkinterface, networkInterfaceApi;
{$else}

uses LuaHandler, mainunit, networkInterface, networkInterfaceApi, ProcessList, lua,
  FileUtil, globals;
{$endif}

procedure t_process_handler.override_pointer_size(newsize: integer);
begin
  fpointersize := newsize;
end;

function t_process_handler.is_network: boolean;
begin
  Result := (((processhandle shr 24) and $ff) = $ce) and (getConnection <> nil);
end;

procedure t_process_handler.set_is64bit(state: boolean);
begin
  f_is64bit := state;
  if state then
    fpointersize := 8
  else
    fpointersize := 4;

  f_hex_digit_preference := fpointersize * 2;
end;

procedure t_process_handler.setProcessHandle(processhandle: THandle);
var
  c: tce_connection;
  arch: integer;
  abi: integer;
begin

  if (fprocesshandle <> 0) and (fprocesshandle <> getcurrentprocess) and
    (processhandle <> getcurrentprocess) then
  begin
    try
      closehandle(fprocesshandle);
    except
    end;
    fprocesshandle := 0;
  end;

  fprocesshandle := processhandle;

  c := getConnection;
  if c <> nil then
  begin
    f_is_android := c.is_android;
    arch := c.get_architecture(fprocesshandle);
    case arch of
      0:
      begin
        f_system_architecture := arch_x86;
        set_is64bit(False);
      end;

      1:
      begin
        f_system_architecture := arch_x86;
        set_is64bit(True);
      end;

      2:
      begin
        f_system_architecture := arch_arm;
        set_is64bit(False);
      end;

      3:
      begin
        f_system_architecture := arch_arm;
        set_is64bit(True);
      end;
    end;

    abi := c.get_abi;
    case abi of
      0: f_osabi := abi_windows;
      1: f_osabi := abi_system_v;
    end;

  end
  else
  begin
    f_is_android := False;

    {$ifdef darwin}
    outputdebugstring('setProcessHandle');
    if MacIsArm64 then
    begin
      if isProcessTranslated(processid) then
      begin
        outputdebugstring('rosetta. So x86');
        f_system_architecture:=arch_x86;
        globals.system_supports_writable_executable_memory:=true;
      end
      else
      begin
        outputdebugstring('not rosetta. So pure ARM');
        f_system_architecture:=arch_arm;
        globals.system_supports_writable_executable_memory:=false;
      end;
    end;
    {$else}
    f_system_architecture := arch_x86;
    {$endif}
    {$ifdef windows}
    f_osabi:=abi_windows;
    {$else}
    f_osabi := abi_system_v;
    {$endif}

    set_is64bit(newkernelhandler.is64_bit_process(fProcessHandle));
  end;

  {$ifdef ARMTEST}
  f_system_architecture:=arch_arm;
  f_osabi:=abi_system_v;
  set_is64bit(false);
  {$endif}

  if processhandle <> 0 then
  begin
    outputdebugstring('calling open');
    Open;
  end;

end;

procedure t_process_handler.Open;
var
  mn: string;
begin

  {$ifndef jni}

  if processid <> 0 then
  begin
    mn := get_first_module_name(processid);

    lua_pushstring(lua_vm, PChar(extractfilename(mn)));
    lua_setglobal(lua_vm, 'process');
  end;

  LUA_functioncall('onOpenProcess', [ptruint(processid)]);
  {$endif}
end;

function processhandle: THandle; inline;
begin
  Result := processhandler.processhandle;
end;

function processid: dword; inline;
begin
  Result := processhandler.processid;
end;

initialization
  processhandler := t_process_handler.Create;

end.
